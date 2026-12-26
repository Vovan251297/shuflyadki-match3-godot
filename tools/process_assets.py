#!/usr/bin/env python3
"""Deterministic asset slicing, chroma-keying, and WebP optimization pipeline.

Reads raw Flow JPG sources from ``docs/art-direction/raw_flow/`` and writes
57 optimized WebP assets into ``assets/``. Optionally renders dark/sky QA
contact sheets for all 48 RGBA cut-out sprites via ``--qa-dir``.
"""

from __future__ import annotations

import argparse
from collections import deque
from pathlib import Path
import time

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont


PROJECT_ROOT = Path(__file__).resolve().parent.parent
RAW_DIR = PROJECT_ROOT / "docs" / "art-direction" / "raw_flow"
ASSETS_DIR = PROJECT_ROOT / "assets"


def dilate_mask_8(mask: np.ndarray, radius: int) -> np.ndarray:
    """Return morphological dilation of a 2D boolean mask using 8-connectivity."""
    cur = mask.copy()
    h, w = cur.shape
    for _ in range(radius):
        padded = np.pad(cur, 1, mode="constant", constant_values=False)
        nxt = cur.copy()
        for dy in (-1, 0, 1):
            for dx in (-1, 0, 1):
                if dy == 0 and dx == 0:
                    continue
                nxt |= padded[1 + dy : 1 + dy + h, 1 + dx : 1 + dx + w]
        cur = nxt
    return cur


def erode_mask_8(mask: np.ndarray, radius: int = 1) -> np.ndarray:
    """Return morphological erosion of a 2D boolean mask using 8-connectivity."""
    cur = mask.copy()
    h, w = cur.shape
    for _ in range(radius):
        padded = np.pad(cur, 1, mode="constant", constant_values=True)
        nxt = cur.copy()
        for dy in (-1, 0, 1):
            for dx in (-1, 0, 1):
                if dy == 0 and dx == 0:
                    continue
                nxt &= padded[1 + dy : 1 + dy + h, 1 + dx : 1 + dx + w]
        cur = nxt
    return cur


def refine_alpha_edge(
    alpha: np.ndarray,
    erode_px: int = 1,
    blur_sigma: float = 0.6,
) -> np.ndarray:
    """Trim 1px JPEG fringe via erosion + soft Gaussian smoothing (pure NumPy + Pillow)."""
    out = alpha.copy()
    if erode_px > 0:
        solid = out > 0.5
        eroded = erode_mask_8(solid, erode_px)
        out = np.where(eroded, out, out * 0.15)
    if blur_sigma > 0.0:
        a_u8 = np.clip(np.rint(out * 255.0), 0.0, 255.0).astype(np.uint8)
        blurred = Image.fromarray(a_u8, mode="L").filter(ImageFilter.GaussianBlur(radius=blur_sigma))
        out = np.asarray(blurred, dtype=np.float32) / 255.0
    if erode_px > 0:
        out = np.clip((out - 0.15) / 0.85, 0.0, 1.0)
    out[out < 0.02] = 0.0
    return out


def bfs_flood_4(seed_mask: np.ndarray, passable_mask: np.ndarray) -> np.ndarray:
    """Run 4-connected BFS from ``seed_mask`` across ``passable_mask``."""
    h, w = passable_mask.shape
    stride = w + 2
    passable_pad = np.pad(passable_mask, 1, mode="constant", constant_values=False)
    passable_flat = bytearray(passable_pad.ravel().astype(np.uint8))

    visited_pad = np.pad(seed_mask, 1, mode="constant", constant_values=False)
    visited_flat = bytearray(visited_pad.ravel().astype(np.uint8))

    seed_ys, seed_xs = np.nonzero(seed_mask)
    q = deque(((int(y) + 1) * stride + (int(x) + 1)) for y, x in zip(seed_ys, seed_xs))

    while q:
        cur = q.popleft()
        n1 = cur - 1
        if passable_flat[n1] and not visited_flat[n1]:
            visited_flat[n1] = 1
            q.append(n1)
        n2 = cur + 1
        if passable_flat[n2] and not visited_flat[n2]:
            visited_flat[n2] = 1
            q.append(n2)
        n3 = cur - stride
        if passable_flat[n3] and not visited_flat[n3]:
            visited_flat[n3] = 1
            q.append(n3)
        n4 = cur + stride
        if passable_flat[n4] and not visited_flat[n4]:
            visited_flat[n4] = 1
            q.append(n4)

    out_pad = np.frombuffer(visited_flat, dtype=np.uint8).reshape(h + 2, w + 2)
    return out_pad[1:-1, 1:-1].astype(bool)


def bleed_rgb_edges(rgba_uint8: np.ndarray, passes: int = 4) -> np.ndarray:
    """Dilate RGB into alpha==0 neighbors without altering the alpha channel."""
    out = rgba_uint8.copy()
    rgb = out[..., :3].astype(np.float32)
    filled = out[..., 3] > 0
    h, w = filled.shape

    for _ in range(passes):
        f_pad = np.pad(filled, 1, mode="constant", constant_values=False)
        r_pad = np.pad(
            rgb * filled[..., None],
            ((1, 1), (1, 1), (0, 0)),
            mode="constant",
            constant_values=0.0,
        )
        count = np.zeros((h, w), dtype=np.float32)
        acc = np.zeros((h, w, 3), dtype=np.float32)
        for dy in (-1, 0, 1):
            for dx in (-1, 0, 1):
                if dy == 0 and dx == 0:
                    continue
                ys = slice(1 + dy, 1 + dy + h)
                xs = slice(1 + dx, 1 + dx + w)
                count += f_pad[ys, xs]
                acc += r_pad[ys, xs]

        to_fill = (~filled) & (count > 0.0)
        if not np.any(to_fill):
            break
        rgb[to_fill] = acc[to_fill] / count[to_fill, None]
        filled[to_fill] = True

    out[..., :3] = np.clip(np.rint(rgb), 0.0, 255.0).astype(np.uint8)
    return out


def resize_premultiplied_rgba(rgba_uint8: np.ndarray, new_w: int, new_h: int) -> np.ndarray:
    """Resize RGBA with premultiplied Lanczos to prevent dark/magenta edge ringing."""
    h, w = rgba_uint8.shape[:2]
    if w == new_w and h == new_h:
        return rgba_uint8.copy()

    rgb = rgba_uint8[..., :3].astype(np.float32)
    alpha = rgba_uint8[..., 3].astype(np.float32) / 255.0
    rgb_pre = rgb * alpha[..., None]

    ch_resized = []
    for c in range(3):
        im_c = Image.fromarray(rgb_pre[..., c], mode="F")
        ch_resized.append(np.asarray(im_c.resize((new_w, new_h), Image.Resampling.LANCZOS), dtype=np.float32))
    rgb_pre_out = np.stack(ch_resized, axis=-1)

    im_a = Image.fromarray(alpha, mode="F")
    a_out = np.asarray(im_a.resize((new_w, new_h), Image.Resampling.LANCZOS), dtype=np.float32)
    a_out = np.clip(a_out, 0.0, 1.0)

    valid = a_out > 0.004
    rgb_out = np.zeros((new_h, new_w, 3), dtype=np.float32)
    rgb_out[valid] = np.clip(
        rgb_pre_out[valid] / np.maximum(a_out[valid, None], 1e-4),
        0.0,
        255.0,
    )
    a_out[~valid] = 0.0

    out = np.empty((new_h, new_w, 4), dtype=np.uint8)
    out[..., :3] = np.clip(np.rint(rgb_out), 0.0, 255.0).astype(np.uint8)
    out[..., 3] = np.clip(np.rint(a_out * 255.0), 0.0, 255.0).astype(np.uint8)
    return out


def _border_mask(h: int, w: int) -> np.ndarray:
    mask = np.zeros((h, w), dtype=bool)
    mask[0, :] = True
    mask[-1, :] = True
    mask[:, 0] = True
    mask[:, -1] = True
    return mask


def _despill_pink_boundary(
    rgb: np.ndarray,
    alpha: np.ndarray,
    radius: int = 3,
    alpha_thresh: float = 245.0 / 255.0,
) -> np.ndarray:
    """Attenuate magenta/pink spill on boundary pixels without harming warm brown ink."""
    boundary = dilate_mask_8(alpha < alpha_thresh, radius) & (alpha > 0.0)
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    spill = boundary & (r > g) & (b > g)
    if np.any(spill):
        excess = np.minimum(r[spill], b[spill]) - g[spill]
        rgb[spill, 2] = np.minimum(b[spill], g[spill] + 0.15 * np.maximum(0.0, b[spill] - g[spill]))
        rgb[spill, 0] = np.maximum(g[spill], r[spill] - 0.5 * excess)
    return rgb


def magenta_flood(
    rgb_uint8: np.ndarray,
    punch_holes: bool = False,
    soft_smoke: bool = False,
) -> np.ndarray:
    """Key out #FF00FF via exterior BFS flood-fill, optional interior holes, and smoke/edge unmix."""
    rgb = rgb_uint8.astype(np.float32)
    h, w, _ = rgb.shape
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]

    mag_excess = np.minimum(r, b) - g
    dist = np.sqrt((r - 255.0) ** 2 + g ** 2 + (b - 255.0) ** 2)

    is_core_bg = (dist < 135.0) & (mag_excess > 70.0)
    is_soft_border = (dist < 175.0) & (mag_excess > 45.0)

    seed = _border_mask(h, w) & (is_core_bg | is_soft_border)
    if punch_holes:
        seed |= (dist < 65.0) & (mag_excess > 95.0)

    bg_mask = bfs_flood_4(seed, is_core_bg)

    alpha = np.ones((h, w), dtype=np.float32)
    alpha[bg_mask] = 0.0
    fg = rgb.copy()
    key = np.array([255.0, 0.0, 255.0], dtype=np.float32)

    smoke_mask = np.zeros((h, w), dtype=bool)
    if soft_smoke:
        is_smoke_cand = (r > 165.0) & (b > 165.0) & (mag_excess > 12.0) & (g > 75.0) & (~bg_mask)
        smoke_seed = dilate_mask_8(bg_mask, 1) & is_smoke_cand
        if np.any(smoke_seed):
            smoke_mask = bfs_flood_4(smoke_seed, is_smoke_cand)
            s_alpha = np.clip(1.0 - np.maximum(0.0, mag_excess[smoke_mask]) / 255.0, 0.0, 1.0)
            s_fg = np.clip(
                (rgb[smoke_mask] - (1.0 - s_alpha[:, None]) * key) / np.maximum(s_alpha[:, None], 0.05),
                0.0,
                255.0,
            )
            s_alpha[s_alpha < 0.04] = 0.0
            alpha[smoke_mask] = s_alpha
            fg[smoke_mask] = s_fg

    near_bg = dilate_mask_8(bg_mask, 3) & (~bg_mask) & (~smoke_mask)
    edge_unmix = near_bg & ((dist < 140.0) | (mag_excess > 14.0))
    if np.any(edge_unmix):
        dist_alpha = np.clip((dist[edge_unmix] - 60.0) / (140.0 - 60.0), 0.0, 1.0)
        mag_alpha = 1.0 - np.clip((mag_excess[edge_unmix] - 8.0) / 170.0, 0.0, 1.0)
        e_alpha = np.minimum(dist_alpha, mag_alpha)
        e_fg = np.clip(
            (rgb[edge_unmix] - (1.0 - e_alpha[:, None]) * key) / np.maximum(e_alpha[:, None], 0.08),
            0.0,
            255.0,
        )
        e_alpha[e_alpha < 0.03] = 0.0
        alpha[edge_unmix] = e_alpha
        fg[edge_unmix] = e_fg

    if not soft_smoke:
        alpha = refine_alpha_edge(alpha, erode_px=1, blur_sigma=0.6)

    fg = _despill_pink_boundary(fg, alpha, radius=3)

    out = np.empty((h, w, 4), dtype=np.uint8)
    out[..., :3] = np.clip(np.rint(fg), 0.0, 255.0).astype(np.uint8)
    out[..., 3] = np.clip(np.rint(alpha * 255.0), 0.0, 255.0).astype(np.uint8)
    return bleed_rgb_edges(out, passes=4)


def magenta_soft_cloud(rgb_uint8: np.ndarray) -> np.ndarray:
    """Analytical full-crop magenta unmixing for semi-transparent soft clouds."""
    rgb = rgb_uint8.astype(np.float32)
    h, w, _ = rgb.shape
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    key = np.array([255.0, 0.0, 255.0], dtype=np.float32)

    mag = np.maximum(0.0, np.minimum(r, b) - g)
    alpha = np.clip(1.0 - mag / 255.0, 0.0, 1.0)
    alpha[alpha < 0.05] = 0.0

    fg = np.clip((rgb - (1.0 - alpha[..., None]) * key) / np.maximum(alpha[..., None], 0.04), 0.0, 255.0)
    soft_zone = (alpha < 0.95) & (alpha > 0.0) & (fg[..., 2] > fg[..., 1]) & (fg[..., 0] > fg[..., 1])
    if np.any(soft_zone):
        excess = np.minimum(fg[soft_zone, 0], fg[soft_zone, 2]) - fg[soft_zone, 1]
        fg[soft_zone, 2] = np.minimum(
            fg[soft_zone, 2],
            fg[soft_zone, 1] + 0.15 * (fg[soft_zone, 2] - fg[soft_zone, 1]),
        )
        fg[soft_zone, 0] = np.maximum(fg[soft_zone, 1], fg[soft_zone, 0] - 0.5 * excess)
    fg[alpha <= 0.0] = 0.0

    out = np.empty((h, w, 4), dtype=np.uint8)
    out[..., :3] = np.clip(np.rint(fg), 0.0, 255.0).astype(np.uint8)
    out[..., 3] = np.clip(np.rint(alpha * 255.0), 0.0, 255.0).astype(np.uint8)
    return out


def green_flood(rgb_uint8: np.ndarray) -> np.ndarray:
    """Key out #00FF00 green screen via exterior BFS flood-fill and green despill."""
    rgb = rgb_uint8.astype(np.float32)
    h, w, _ = rgb.shape
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]

    green_excess = g - np.maximum(r, b)
    dist = np.sqrt(r ** 2 + (g - 255.0) ** 2 + b ** 2)

    is_core_bg = (dist < 145.0) & (green_excess > 65.0)
    is_soft_border = (dist < 175.0) & (green_excess > 45.0)
    seed = _border_mask(h, w) & (is_core_bg | is_soft_border)
    bg_mask = bfs_flood_4(seed, is_core_bg)

    alpha = np.ones((h, w), dtype=np.float32)
    alpha[bg_mask] = 0.0
    fg = rgb.copy()
    key = np.array([0.0, 255.0, 0.0], dtype=np.float32)

    near_bg = dilate_mask_8(bg_mask, 3) & (~bg_mask)
    edge_unmix = near_bg & ((dist < 140.0) | (green_excess > 10.0))
    if np.any(edge_unmix):
        dist_alpha = np.clip((dist[edge_unmix] - 60.0) / (140.0 - 60.0), 0.0, 1.0)
        green_alpha = 1.0 - np.clip(green_excess[edge_unmix] / 210.0, 0.0, 1.0)
        e_alpha = np.minimum(dist_alpha, green_alpha)
        e_fg = np.clip(
            (rgb[edge_unmix] - (1.0 - e_alpha[:, None]) * key) / np.maximum(e_alpha[:, None], 0.08),
            0.0,
            255.0,
        )
        e_alpha[e_alpha < 0.03] = 0.0
        alpha[edge_unmix] = e_alpha
        fg[edge_unmix] = e_fg

    alpha = refine_alpha_edge(alpha, erode_px=1, blur_sigma=0.6)

    boundary = dilate_mask_8(alpha < (245.0 / 255.0), 3) & (alpha > 0.0)
    max_rb = np.maximum(fg[..., 0], fg[..., 2])
    g_spill = boundary & (fg[..., 1] > max_rb)
    if np.any(g_spill):
        fg[g_spill, 1] = max_rb[g_spill]

    out = np.empty((h, w, 4), dtype=np.uint8)
    out[..., :3] = np.clip(np.rint(fg), 0.0, 255.0).astype(np.uint8)
    out[..., 3] = np.clip(np.rint(alpha * 255.0), 0.0, 255.0).astype(np.uint8)
    return bleed_rgb_edges(out, passes=4)


def clean_white_bg(
    rgb_uint8: np.ndarray,
    extra_seeds: list[tuple[int, int]] | None = None,
    low_dist: float = 22.0,
    high_dist: float = 75.0,
    erode_px: int = 1,
    blur_sigma: float = 0.55,
) -> np.ndarray:
    """Key out white background via BFS flood-fill, soft distance alpha, 1px erode, unmix, and RGB bleed."""
    rgb = rgb_uint8.astype(np.float32)
    h, w, _ = rgb.shape
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    mn = np.minimum(np.minimum(r, g), b)
    mx = np.maximum(np.maximum(r, g), b)
    sat = mx - mn
    dist = np.sqrt((255.0 - r) ** 2 + (255.0 - g) ** 2 + (255.0 - b) ** 2)

    passable = (mn >= 230.0) & (sat <= 20.0)
    seeds = _border_mask(h, w) & passable
    if extra_seeds:
        for sx, sy in extra_seeds:
            if 0 <= sy < h and 0 <= sx < w and passable[sy, sx]:
                seeds[sy, sx] = True

    bg_mask = bfs_flood_4(seeds, passable)
    alpha = np.ones((h, w), dtype=np.float32)
    alpha[bg_mask] = 0.0

    near_bg = dilate_mask_8(bg_mask, 2) & (~bg_mask)
    soft_edge = near_bg & (dist < high_dist) & (sat <= 35.0)
    if np.any(soft_edge):
        alpha[soft_edge] = np.clip((dist[soft_edge] - low_dist) / (high_dist - low_dist), 0.0, 1.0)

    alpha = refine_alpha_edge(alpha, erode_px=erode_px, blur_sigma=blur_sigma)

    fg = rgb.copy()
    semi = (alpha > 0.02) & (alpha < 0.96) & dilate_mask_8(bg_mask, 3)
    if np.any(semi):
        a_safe = np.maximum(alpha[semi], 0.20)[:, None]
        fg[semi] = np.clip((rgb[semi] - 255.0 * (1.0 - a_safe)) / a_safe, 0.0, 255.0)

    out = np.empty((h, w, 4), dtype=np.uint8)
    out[..., :3] = np.clip(np.rint(fg), 0.0, 255.0).astype(np.uint8)
    out[..., 3] = np.clip(np.rint(alpha * 255.0), 0.0, 255.0).astype(np.uint8)
    return bleed_rgb_edges(out, passes=4)


def parchment_flood(rgb_uint8: np.ndarray) -> np.ndarray:
    """Key out parchment background via exterior BFS flood-fill and smooth fringe unmix."""
    rgb = rgb_uint8.astype(np.float32)
    h, w, _ = rgb.shape
    cs = min(16, h // 4, w // 4)
    corners = np.concatenate(
        [
            rgb[:cs, :cs].reshape(-1, 3),
            rgb[:cs, -cs:].reshape(-1, 3),
            rgb[-cs:, :cs].reshape(-1, 3),
            rgb[-cs:, -cs:].reshape(-1, 3),
        ],
        axis=0,
    )
    key_bg = np.median(corners, axis=0).astype(np.float32)
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]

    dist = np.sqrt(np.sum((rgb - key_bg) ** 2, axis=-1))
    lum = 0.299 * r + 0.587 * g + 0.114 * b
    sat = np.max(rgb, axis=-1) - np.min(rgb, axis=-1)

    is_bg = (dist < 38.0) & (lum > 205.0) & (sat < 38.0)
    seed = _border_mask(h, w) & is_bg
    bg_mask = bfs_flood_4(seed, is_bg)

    alpha = np.ones((h, w), dtype=np.float32)
    alpha[bg_mask] = 0.0
    fg = rgb.copy()

    near_bg = dilate_mask_8(bg_mask, 3) & (~bg_mask)
    edge_unmix = near_bg & (dist < 62.0) & (lum > 140.0)
    if np.any(edge_unmix):
        e_alpha = np.clip((dist[edge_unmix] - 16.0) / 46.0, 0.0, 1.0)
        e_fg = np.clip(
            (rgb[edge_unmix] - (1.0 - e_alpha[:, None]) * key_bg) / np.maximum(e_alpha[:, None], 0.08),
            0.0,
            255.0,
        )
        e_alpha[e_alpha < 0.04] = 0.0
        alpha[edge_unmix] = e_alpha
        fg[edge_unmix] = e_fg

    fg[alpha <= 0.0] = 0.0

    out = np.empty((h, w, 4), dtype=np.uint8)
    out[..., :3] = np.clip(np.rint(fg), 0.0, 255.0).astype(np.uint8)
    out[..., 3] = np.clip(np.rint(alpha * 255.0), 0.0, 255.0).astype(np.uint8)
    return out


def quadrant_auto_flood(rgb_uint8: np.ndarray, punch_holes: bool = False) -> np.ndarray:
    """Auto-detect quadrant background color from 16x16 corners and flood-fill key."""
    rgb = rgb_uint8.astype(np.float32)
    h, w, _ = rgb.shape
    cs = min(16, h // 4, w // 4)
    corners = np.concatenate(
        [
            rgb[:cs, :cs].reshape(-1, 3),
            rgb[:cs, -cs:].reshape(-1, 3),
            rgb[-cs:, :cs].reshape(-1, 3),
            rgb[-cs:, -cs:].reshape(-1, 3),
        ],
        axis=0,
    )
    key_q = np.median(corners, axis=0).astype(np.float32)
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]

    dist_q = np.sqrt(np.sum((rgb - key_q) ** 2, axis=-1))
    pink_excess = np.minimum(r, b) - g

    is_bg = ((dist_q < 80.0) & (pink_excess > 20.0)) | (dist_q < 45.0)
    seed = _border_mask(h, w) & is_bg
    passable = is_bg.copy()

    if punch_holes:
        hole_seed = (dist_q < 55.0) & (pink_excess > 30.0)
        hole_pass = (dist_q < 75.0) & (pink_excess > 22.0)
        seed |= hole_seed
        passable |= hole_pass

    bg_mask = bfs_flood_4(seed, passable)

    alpha = np.ones((h, w), dtype=np.float32)
    alpha[bg_mask] = 0.0
    fg = rgb.copy()

    near_bg = dilate_mask_8(bg_mask, 3) & (~bg_mask)
    edge_unmix = near_bg & (dist_q < 95.0) & (pink_excess > 10.0)
    if np.any(edge_unmix):
        e_alpha = np.clip(dist_q[edge_unmix] / 95.0, 0.0, 1.0)
        e_fg = np.clip(
            (rgb[edge_unmix] - (1.0 - e_alpha[:, None]) * key_q) / np.maximum(e_alpha[:, None], 0.08),
            0.0,
            255.0,
        )
        e_alpha[e_alpha < 0.03] = 0.0
        alpha[edge_unmix] = e_alpha
        fg[edge_unmix] = e_fg

    fg = _despill_pink_boundary(fg, alpha, radius=3)
    fg[alpha <= 0.0] = 0.0

    out = np.empty((h, w, 4), dtype=np.uint8)
    out[..., :3] = np.clip(np.rint(fg), 0.0, 255.0).astype(np.uint8)
    out[..., 3] = np.clip(np.rint(alpha * 255.0), 0.0, 255.0).astype(np.uint8)
    return out


def black_flood(rgb_uint8: np.ndarray, thresh: float = 28.0) -> np.ndarray:
    """Key out near-black background via exterior BFS flood-fill with smooth edge unmix."""
    rgb = rgb_uint8.astype(np.float32)
    h, w, _ = rgb.shape
    mx = np.max(rgb, axis=-1)
    is_black = mx < thresh
    seed = _border_mask(h, w) & is_black
    bg_mask = bfs_flood_4(seed, is_black)

    alpha = np.ones((h, w), dtype=np.float32)
    alpha[bg_mask] = 0.0
    fg = rgb.copy()
    key = np.zeros(3, dtype=np.float32)

    near_bg = dilate_mask_8(bg_mask, 2) & (~bg_mask)
    edge = near_bg & (mx < (thresh + 45.0))
    if np.any(edge):
        e_alpha = np.clip((mx[edge] - (thresh - 8.0)) / 55.0, 0.0, 1.0)
        e_fg = np.clip(
            (rgb[edge] - (1.0 - e_alpha[:, None]) * key) / np.maximum(e_alpha[:, None], 0.08),
            0.0,
            255.0,
        )
        e_alpha[e_alpha < 0.03] = 0.0
        alpha[edge] = e_alpha
        fg[edge] = e_fg

    fg[alpha <= 0.0] = 0.0
    out = np.empty((h, w, 4), dtype=np.uint8)
    out[..., :3] = np.clip(np.rint(fg), 0.0, 255.0).astype(np.uint8)
    out[..., 3] = np.clip(np.rint(alpha * 255.0), 0.0, 255.0).astype(np.uint8)
    return out


def black_glow_unmix(rgb_uint8: np.ndarray) -> np.ndarray:
    """Unmix a glowing green tile from pure black: keep tile opaque, unmix soft green halo."""
    rgb = rgb_uint8.astype(np.float32)
    h, w, _ = rgb.shape
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    mx = np.max(rgb, axis=-1)

    # Expand exterior black flood threshold to catch dark outer ring (tile_current halo fix).
    near_black = mx < 58.0
    seed = _border_mask(h, w) & (mx < 12.0)
    bg_mask = bfs_flood_4(seed, near_black)

    # Soft green glow halo around the opaque tile: green-dominant, not too bright.
    glow_cand = (~bg_mask) & (g > (r + 15.0)) & (r < 170.0) & (b < 170.0) & (mx < 190.0)
    glow_seed = dilate_mask_8(bg_mask, 1) & glow_cand
    glow_mask = bfs_flood_4(glow_seed, glow_cand) if np.any(glow_seed) else np.zeros((h, w), dtype=bool)

    alpha = np.ones((h, w), dtype=np.float32)
    # Dark-black exterior pixels become fully transparent; soft 3px feathered edge removes halo.
    alpha[bg_mask] = np.clip((mx[bg_mask] - 38.0) / 40.0, 0.0, 1.0)
    fg = rgb.copy()
    key = np.zeros(3, dtype=np.float32)

    if np.any(glow_mask):
        g_alpha = np.clip((mx[glow_mask] - 10.0) / 140.0, 0.0, 0.85)
        g_fg = np.clip(
            (rgb[glow_mask] - (1.0 - g_alpha[:, None]) * key) / np.maximum(g_alpha[:, None], 0.08),
            0.0,
            255.0,
        )
        g_alpha[g_alpha < 0.03] = 0.0
        alpha[glow_mask] = g_alpha
        fg[glow_mask] = g_fg

    # Extra 3px feather on non-bg edge pixels to remove any residual dark halo on light parchment.
    edge_ring = dilate_mask_8(bg_mask, 3) & (~bg_mask) & (~glow_mask)
    if np.any(edge_ring):
        edge_alpha = np.clip((mx[edge_ring] - 38.0) / 40.0, 0.0, 1.0)
        alpha[edge_ring] = np.minimum(alpha[edge_ring], edge_alpha)

    fg[alpha <= 0.0] = 0.0
    out = np.empty((h, w, 4), dtype=np.uint8)
    out[..., :3] = np.clip(np.rint(fg), 0.0, 255.0).astype(np.uint8)
    out[..., 3] = np.clip(np.rint(alpha * 255.0), 0.0, 255.0).astype(np.uint8)
    return out


def find_gap_bands(
    rgb_uint8: np.ndarray,
    expected_rows: int,
    expected_cols: int,
    min_gap: int = 8,
    bg_threshold: float = 0.98,
) -> tuple[list[tuple[int, int]], list[tuple[int, int]]]:
    """Find sprite bounding bands along rows/cols by detecting >=98% magenta background gaps."""
    rgb = rgb_uint8.astype(np.float32)
    h, w, _ = rgb.shape
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    mag_excess = np.minimum(r, b) - g
    dist = np.sqrt((r - 255.0) ** 2 + g ** 2 + (b - 255.0) ** 2)
    is_bg = (dist < 135.0) & (mag_excess > 70.0)

    def _bands_from_frac(bg_frac: np.ndarray, expected: int, total: int) -> list[tuple[int, int]]:
        if expected == 1:
            return [(0, total)]
        non_bg = bg_frac < bg_threshold
        bands: list[tuple[int, int]] = []
        in_band = False
        start = 0
        for idx, active in enumerate(non_bg):
            if active and not in_band:
                start = idx
                in_band = True
            elif not active and in_band:
                bands.append((start, idx))
                in_band = False
        if in_band:
            bands.append((start, len(non_bg)))

        merged: list[tuple[int, int]] = []
        for s, e in bands:
            if merged and (s - merged[-1][1]) < min_gap:
                merged[-1] = (merged[-1][0], e)
            else:
                merged.append((s, e))

        if len(merged) == expected:
            # Expand each band slightly into adjacent pure-bg padding for clean flood seeding
            out: list[tuple[int, int]] = []
            for i, (s, e) in enumerate(merged):
                prev_e = 0 if i == 0 else (merged[i - 1][1] + s) // 2
                next_s = total if i == len(merged) - 1 else (e + merged[i + 1][0]) // 2
                pad_s = max(prev_e, s - 12)
                pad_e = min(next_s, e + 12)
                out.append((pad_s, pad_e))
            return out

        step = total / expected
        return [(int(round(i * step)), int(round((i + 1) * step))) for i in range(expected)]

    row_bands = _bands_from_frac(is_bg.mean(axis=1), expected_rows, h)
    col_bands = _bands_from_frac(is_bg.mean(axis=0), expected_cols, w)
    return row_bands, col_bands


def tight_crop_rgba(rgba_uint8: np.ndarray) -> np.ndarray:
    """Crop RGBA array tightly to non-zero alpha bounding box."""
    ys, xs = np.nonzero(rgba_uint8[..., 3] > 0)
    if len(ys) == 0:
        return rgba_uint8.copy()
    return rgba_uint8[ys.min() : ys.max() + 1, xs.min() : xs.max() + 1].copy()


def extract_rgba_components(
    rgba_uint8: np.ndarray,
    top_k: int = 4,
    alpha_thresh: int = 8,
) -> list[tuple[int, int, np.ndarray]]:
    """Extract largest 4-connected RGBA components, isolated from neighbors.

    Returns (cy, area, finalized_rgba) sorted by vertical center descending.
    """
    fg = rgba_uint8[..., 3] > alpha_thresh
    dilated = dilate_mask_8(fg, 3)

    h, w = dilated.shape
    stride = w + 2
    passable = bytearray(np.pad(dilated, 1, mode="constant", constant_values=False).ravel().astype(np.uint8))
    visited = bytearray((h + 2) * (w + 2))

    components: list[tuple[int, int, int, int, int, int]] = []
    # (area, sum_y, y0, y1, x0, x1) collected per component; masks stored separately
    comp_masks: list[np.ndarray] = []

    ys_all, xs_all = np.nonzero(dilated)
    for sy, sx in zip(ys_all.tolist(), xs_all.tolist()):
        start = (sy + 1) * stride + (sx + 1)
        if visited[start] or not passable[start]:
            continue

        q = deque([start])
        visited[start] = 1
        area = 0
        sum_y = 0
        y0 = h
        y1 = -1
        x0 = w
        x1 = -1
        member_ys: list[int] = []
        member_xs: list[int] = []

        while q:
            cur = q.popleft()
            cy_i = cur // stride - 1
            cx_i = cur % stride - 1
            area += 1
            sum_y += cy_i
            if cy_i < y0:
                y0 = cy_i
            if cy_i > y1:
                y1 = cy_i
            if cx_i < x0:
                x0 = cx_i
            if cx_i > x1:
                x1 = cx_i
            member_ys.append(cy_i)
            member_xs.append(cx_i)

            n1 = cur - 1
            if passable[n1] and not visited[n1]:
                visited[n1] = 1
                q.append(n1)
            n2 = cur + 1
            if passable[n2] and not visited[n2]:
                visited[n2] = 1
                q.append(n2)
            n3 = cur - stride
            if passable[n3] and not visited[n3]:
                visited[n3] = 1
                q.append(n3)
            n4 = cur + stride
            if passable[n4] and not visited[n4]:
                visited[n4] = 1
                q.append(n4)

        comp_mask = np.zeros((h, w), dtype=bool)
        comp_mask[np.array(member_ys, dtype=np.int32), np.array(member_xs, dtype=np.int32)] = True
        cy = int(round(sum_y / max(area, 1)))
        components.append((area, cy, y0, y1, x0, x1))
        comp_masks.append(comp_mask)

    ranked = sorted(range(len(components)), key=lambda i: (components[i][0], -components[i][1]), reverse=True)
    selected = ranked[:top_k]
    # Sort selected by vertical center cy descending (bottom-most first)
    selected.sort(key=lambda i: components[i][1], reverse=True)

    results: list[tuple[int, int, np.ndarray]] = []
    for idx in selected:
        area, cy, y0, y1, x0, x1 = components[idx]
        comp_mask = comp_masks[idx]
        out = rgba_uint8[y0 : y1 + 1, x0 : x1 + 1].copy()
        out[~comp_mask[y0 : y1 + 1, x0 : x1 + 1]] = 0
        finalized = finalize_max_side(out, max_width=640, pad=4)
        results.append((cy, area, finalized))
    return results


def pad_rgba(rgba_uint8: np.ndarray, pad: int) -> np.ndarray:
    """Add transparent padding around an RGBA array."""
    if pad <= 0:
        return rgba_uint8
    h, w, _ = rgba_uint8.shape
    out = np.zeros((h + 2 * pad, w + 2 * pad, 4), dtype=np.uint8)
    out[pad : pad + h, pad : pad + w] = rgba_uint8
    return out


def finalize_max_side(rgba_uint8: np.ndarray, max_side: int | None = None, max_width: int | None = None, max_height: int | None = None, pad: int = 4) -> np.ndarray:
    """Bleed edges, tight-crop, downscale to max_side/max_width/max_height if larger, pad, and bleed again."""
    bled = bleed_rgb_edges(rgba_uint8, passes=4)
    cropped = tight_crop_rgba(bled)
    ch, cw = cropped.shape[:2]

    scale = 1.0
    if max_side is not None:
        inner_max = max_side - 2 * pad
        if max(cw, ch) > inner_max:
            scale = min(scale, inner_max / max(cw, ch))
    if max_width is not None:
        inner_w = max_width - 2 * pad
        if cw > inner_w:
            scale = min(scale, inner_w / cw)
    if max_height is not None:
        inner_h = max_height - 2 * pad
        if ch > inner_h:
            scale = min(scale, inner_h / ch)

    if scale < 1.0:
        nw = max(1, int(round(cw * scale)))
        nh = max(1, int(round(ch * scale)))
        cropped = resize_premultiplied_rgba(cropped, nw, nh)

    padded = pad_rgba(cropped, pad)
    return bleed_rgb_edges(padded, passes=3)


def finalize_exact_size(rgba_uint8: np.ndarray, target_w: int, target_h: int, pad: int = 0) -> np.ndarray:
    """Bleed edges, tight-crop, optionally pad, resize via premultiplied Lanczos to target size, and bleed."""
    bled = bleed_rgb_edges(rgba_uint8, passes=4)
    cropped = tight_crop_rgba(bled)
    if pad > 0:
        cropped = pad_rgba(cropped, pad)
    resized = resize_premultiplied_rgba(cropped, target_w, target_h)
    return bleed_rgb_edges(resized, passes=3)


def finalize_centered_square(
    rgba_uint8: np.ndarray,
    canvas_size: int,
    fit_ratio: float,
    forced_scale: float | None = None,
) -> np.ndarray:
    """Bleed, tight-crop, scale via premultiplied Lanczos, center on square canvas, and bleed."""
    bled = bleed_rgb_edges(rgba_uint8, passes=4)
    cropped = tight_crop_rgba(bled)
    ch, cw = cropped.shape[:2]

    if forced_scale is not None:
        scale = forced_scale
    else:
        max_inner = canvas_size * fit_ratio
        scale = min(max_inner / cw, max_inner / ch)

    nw = max(1, int(round(cw * scale)))
    nh = max(1, int(round(ch * scale)))
    resized = resize_premultiplied_rgba(cropped, nw, nh)

    canvas = np.zeros((canvas_size, canvas_size, 4), dtype=np.uint8)
    ox = (canvas_size - nw) // 2
    oy = (canvas_size - nh) // 2
    canvas[oy : oy + nh, ox : ox + nw] = resized
    return bleed_rgb_edges(canvas, passes=3)


def load_rgb(rel_path: str) -> np.ndarray:
    with Image.open(RAW_DIR / rel_path) as im:
        return np.asarray(im.convert("RGB"), dtype=np.uint8)


def load_rgba_clean(rel_path: str) -> np.ndarray:
    """Load an RGBA PNG and zero faint alpha dust (alpha <= 8)."""
    with Image.open(RAW_DIR / rel_path) as im:
        arr = np.asarray(im.convert("RGBA"), dtype=np.uint8).copy()
    arr[arr[..., 3] <= 8] = 0
    return arr


def save_rgb_webp(rel_in: str, rel_out: str, target_w: int, target_h: int) -> Path:
    out_path = ASSETS_DIR / rel_out
    out_path.parent.mkdir(parents=True, exist_ok=True)
    with Image.open(RAW_DIR / rel_in) as im:
        rgb = im.convert("RGB")
        sw, sh = rgb.size
        if (sw, sh) != (target_w, target_h):
            scale = max(target_w / sw, target_h / sh)
            rw = int(round(sw * scale))
            rh = int(round(sh * scale))
            rgb = rgb.resize((rw, rh), Image.Resampling.LANCZOS)
            left = (rw - target_w) // 2
            top = (rh - target_h) // 2
            rgb = rgb.crop((left, top, left + target_w, top + target_h))
        rgb.save(out_path, "WEBP", quality=86, method=6)
    return out_path


def save_rgba_webp(rgba_uint8: np.ndarray, rel_out: str) -> Path:
    out_path = ASSETS_DIR / rel_out
    out_path.parent.mkdir(parents=True, exist_ok=True)
    im = Image.fromarray(rgba_uint8, mode="RGBA")
    im.save(out_path, "WEBP", quality=90, alpha_quality=100, method=6, exact=False)
    return out_path


def render_qa_contact_sheets(rgba_items: list[tuple[str, np.ndarray]], qa_dir: Path) -> None:
    """Render dark-slate and sky-blue QA contact sheets for all RGBA cut-outs."""
    if not qa_dir.exists():
        qa_dir.mkdir(parents=True, exist_ok=True)
    cols = 8
    rows = (len(rgba_items) + cols - 1) // cols
    cell_w = 220
    cell_h = 228
    thumb_box = 176
    margin = 20

    width = margin * 2 + cols * cell_w
    height = margin * 2 + rows * cell_h

    try:
        font = ImageFont.load_default(size=13)
    except TypeError:
        font = ImageFont.load_default()

    configs = [
        ("qa_contact_dark.png", (30, 36, 43), (230, 237, 243), (52, 62, 74)),
        ("qa_contact_sky.png", (124, 198, 242), (17, 24, 32), (88, 162, 208)),
    ]

    for filename, bg_rgb, text_rgb, border_rgb in configs:
        sheet = Image.new("RGB", (width, height), bg_rgb)
        draw = ImageDraw.Draw(sheet)

        for idx, (label, rgba) in enumerate(rgba_items):
            r = idx // cols
            c = idx % cols
            x0 = margin + c * cell_w
            y0 = margin + r * cell_h
            draw.rectangle([x0 + 4, y0 + 4, x0 + cell_w - 4, y0 + cell_h - 4], outline=border_rgb, width=1)

            spr = Image.fromarray(rgba, mode="RGBA")
            sw, sh = spr.size
            scale = min(thumb_box / sw, thumb_box / sh)
            tw = max(1, int(round(sw * scale)))
            th = max(1, int(round(sh * scale)))
            spr_thumb = spr.resize((tw, th), Image.Resampling.LANCZOS)

            px = x0 + (cell_w - tw) // 2
            py = y0 + 10 + (thumb_box - th) // 2
            sheet.paste(spr_thumb, (px, py), spr_thumb)

            short_name = Path(label).name
            bbox = draw.textbbox((0, 0), short_name, font=font)
            text_w = bbox[2] - bbox[0]
            tx = x0 + (cell_w - text_w) // 2
            ty = y0 + thumb_box + 18
            draw.text((tx, ty), short_name, fill=text_rgb, font=font)

        sheet.save(qa_dir / filename, "PNG", optimize=True)


def run_pipeline(qa_dir: Path | None = None) -> None:
    t0 = time.perf_counter()
    output_paths: list[Path] = []
    qa_items: list[tuple[str, np.ndarray]] = []

    def emit_rgba(rel_out: str, rgba: np.ndarray) -> None:
        output_paths.append(save_rgba_webp(rgba, rel_out))
        qa_items.append((rel_out, rgba))

    # 1. Opaque RGB Backgrounds & Biome Cards (8)
    opaque_jobs = [
        ("backgrounds/bg_menu_base.jpg", "ui/backgrounds/bg_menu_base.webp", 1080, 1920),
        ("backgrounds/bg_gameplay_meadows_day.jpg", "ui/backgrounds/bg_gameplay_meadows_day.webp", 1080, 1920),
        ("backgrounds/bg_gameplay_meadows_golden.jpg", "ui/backgrounds/bg_gameplay_meadows_golden.webp", 1080, 1920),
        ("backgrounds/bg_gameplay_meadows_sunset_boss.jpg", "ui/backgrounds/bg_gameplay_meadows_sunset_boss.webp", 1080, 1920),
        ("biom_cards/card_biome_1_meadows.jpg", "ui/backgrounds/card_biome_1_meadows.webp", 768, 1376),
        ("biom_cards/card_biome_2_jungle.jpg", "ui/backgrounds/card_biome_2_jungle.webp", 768, 1376),
        ("biom_cards/card_biome_3_winter.jpg", "ui/backgrounds/card_biome_3_winter.webp", 768, 1376),
        ("biom_cards/card_biome_4_desert.jpg", "ui/backgrounds/card_biome_4_desert.webp", 768, 1376),
    ]
    for rel_in, rel_out, tw, th in opaque_jobs:
        output_paths.append(save_rgb_webp(rel_in, rel_out, tw, th))

    # 3. UI Kit & Logo (11 RGBA)
    for rel_in, rel_out, size in [
        ("ui_kit_and_logo/panel_parchment.jpg", "ui/kit/panel_parchment.webp", 256),
    ]:
        rgba = magenta_flood(load_rgb(rel_in))
        emit_rgba(rel_out, finalize_exact_size(rgba, size, size, pad=2))

    floral_buttons_rgb = load_rgb("ui_kit_and_logo/sheet_buttons_floral.jpg")
    btn_green_rgba = parchment_flood(floral_buttons_rgb[125:595, 310:1700])
    emit_rgba("ui/kit/btn_green.webp", finalize_max_side(btn_green_rgba, max_height=172, pad=2))

    btn_cream_rgba = parchment_flood(floral_buttons_rgb[655:985, 55:1005])
    emit_rgba("ui/kit/btn_cream.webp", finalize_max_side(btn_cream_rgba, max_height=150, pad=2))

    btn_wood_short_rgba = parchment_flood(floral_buttons_rgb[1060:1380, 1000:1615])
    emit_rgba("ui/kit/btn_wood_short.webp", finalize_max_side(btn_wood_short_rgba, max_height=120, pad=2))

    btn_circle_rgba = parchment_flood(floral_buttons_rgb[1060:1380, 1615:1945])
    emit_rgba("ui/kit/btn_circle.webp", finalize_centered_square(btn_circle_rgba, canvas_size=160, fit_ratio=0.94))

    modal_wood_rgba = parchment_flood(load_rgb("ui_kit_and_logo/panel_modal_wood.jpg"))
    emit_rgba("ui/kit/panel_modal_wood.webp", finalize_max_side(modal_wood_rgba, max_width=768, pad=4))

    btn_green_wide_rgba = parchment_flood(load_rgb("ui_kit_and_logo/btn_green_wide.jpg"))
    emit_rgba("ui/kit/btn_green_wide.webp", finalize_max_side(btn_green_wide_rgba, max_width=520, pad=2))

    logo_rgba = np.asarray(
        Image.open(RAW_DIR / "ui_kit_and_logo/logo_shuflyatki.png").convert("RGBA"),
        dtype=np.uint8,
    ).copy()
    logo_rgba[logo_rgba[..., 3] <= 8] = 0
    emit_rgba("ui/kit/logo_shuflyatki.webp", finalize_max_side(logo_rgba, max_width=960, pad=4))

    icons_rgb = load_rgb("ui_kit_and_logo/sheet_ui_icons.jpg")
    i_rows, i_cols = find_gap_bands(icons_rgb, expected_rows=3, expected_cols=3)
    icon_specs = [
        (0, 0, "ui/kit/icon_star_full.webp", False, False),
        (0, 1, "ui/kit/icon_star_empty.webp", False, False),
        (0, 2, "ui/kit/icon_lock.webp", True, False),
        (1, 0, "ui/kit/icon_silver.webp", False, False),
        (1, 1, "ui/kit/icon_hammer.webp", False, False),
        (1, 2, "ui/kit/icon_glove.webp", False, False),
        (2, 0, "ui/kit/icon_meadow.webp", False, True),
    ]
    for r_idx, c_idx, rel_out, p_holes, s_smoke in icon_specs:
        y0, y1 = i_rows[r_idx]
        x0, x1 = i_cols[c_idx]
        rgba = magenta_flood(icons_rgb[y0:y1, x0:x1], punch_holes=p_holes, soft_smoke=s_smoke)
        emit_rgba(rel_out, finalize_centered_square(rgba, canvas_size=160, fit_ratio=0.88))

    # 4. Gems & Boosters (10 RGBA, all 192x192)
    gems_rgb = load_rgb("gems_and_boosters/sheet_gems_5_colors.jpg")
    g_rows, g_cols = find_gap_bands(gems_rgb, expected_rows=2, expected_cols=3)
    gem_specs = [
        (0, 0, "gems/gem_0_red_circle.webp"),
        (0, 1, "gems/gem_1_blue_drop.webp"),
        (0, 2, "gems/gem_2_yellow_hex.webp"),
        (1, 0, "gems/gem_3_green_tri.webp"),
        (1, 1, "gems/gem_5_orange_square.webp"),
    ]
    for r_idx, c_idx, rel_out in gem_specs:
        y0, y1 = g_rows[r_idx]
        x0, x1 = g_cols[c_idx]
        rgba = magenta_flood(gems_rgb[y0:y1, x0:x1], punch_holes=False)
        emit_rgba(rel_out, finalize_centered_square(rgba, canvas_size=192, fit_ratio=0.86))

    purple_rgba = green_flood(load_rgb("gems_and_boosters/gem_4_purple_diamond.jpg"))
    emit_rgba("gems/gem_4_purple_diamond.webp", finalize_centered_square(purple_rgba, canvas_size=192, fit_ratio=0.86))

    boosters_rgb = load_rgb("gems_and_boosters/sheet_boosters_meadows.jpg")
    b_rows, b_cols = find_gap_bands(boosters_rgb, expected_rows=2, expected_cols=2)
    booster_specs = [
        (0, 0, "gems/booster_rocket_h.webp"),
        (0, 1, "gems/booster_rocket_v.webp"),
        (1, 0, "gems/booster_bomb.webp"),
        (1, 1, "gems/booster_multiball_bees.webp"),
    ]
    for r_idx, c_idx, rel_out in booster_specs:
        y0, y1 = b_rows[r_idx]
        x0, x1 = b_cols[c_idx]
        rgba = magenta_flood(boosters_rgb[y0:y1, x0:x1], punch_holes=False)
        emit_rgba(rel_out, finalize_centered_square(rgba, canvas_size=192, fit_ratio=0.90))

    # 5. Board Frames (3 RGBA)
    tiles_rgb = load_rgb("board_and_obstacles/sheet_meadows_tiles.jpg")
    t_rows, t_cols = find_gap_bands(tiles_rgb, expected_rows=1, expected_cols=2)
    for c_idx, rel_out in [
        (0, "board_frames/meadows_tile_light.webp"),
        (1, "board_frames/meadows_tile_dark.webp"),
    ]:
        y0, y1 = t_rows[0]
        x0, x1 = t_cols[c_idx]
        rgba = magenta_flood(tiles_rgb[y0:y1, x0:x1])
        emit_rgba(rel_out, finalize_exact_size(rgba, 160, 160, pad=0))

    handle_rgba = magenta_flood(load_rgb("board_and_obstacles/meadows_drawer_handle.jpg"))
    emit_rgba("board_frames/meadows_drawer_handle.webp", finalize_max_side(handle_rgba, max_width=320, pad=4))

    # 6. Obstacles (6 RGBA, all 192x192)
    obs_sheet_rgb = load_rgb("board_and_obstacles/sheet_obstacles_crates_and_grass.jpg")
    o_rows, o_cols = find_gap_bands(obs_sheet_rgb, expected_rows=2, expected_cols=2)
    for r_idx, c_idx, rel_out, fit_r in [
        (0, 0, "obstacles/meadows_grass.webp", 0.98),
        (1, 0, "obstacles/meadows_crate_2_full.webp", 0.94),
        (1, 1, "obstacles/meadows_crate_2_cracked.webp", 0.96),
    ]:
        y0, y1 = o_rows[r_idx]
        x0, x1 = o_cols[c_idx]
        rgba = magenta_flood(obs_sheet_rgb[y0:y1, x0:x1])
        emit_rgba(rel_out, finalize_centered_square(rgba, canvas_size=192, fit_ratio=fit_r))

    for rel_in, rel_out, p_holes, fit_r in [
        ("board_and_obstacles/meadows_crate.jpg", "obstacles/meadows_crate_1.webp", False, 0.94),
        ("board_and_obstacles/meadows_vine.jpg", "obstacles/meadows_vine.webp", True, 0.98),
        ("board_and_obstacles/meadows_weed.jpg", "obstacles/meadows_weed.webp", True, 0.96),
    ]:
        rgba = magenta_flood(load_rgb(rel_in), punch_holes=p_holes)
        emit_rgba(rel_out, finalize_centered_square(rgba, canvas_size=192, fit_ratio=fit_r))

    # 7. Level Select Drawer (17 RGBA WebP)
    drawer_frame_rgba = load_rgba_clean("level_select/drawer_frame.png")
    emit_rgba("level_select/drawer_frame.webp", finalize_max_side(drawer_frame_rgba, max_height=1280, pad=4))

    drawer_parchment_rgba = black_flood(load_rgb("level_select/drawer_parchment.jpg"))
    emit_rgba("level_select/drawer_parchment.webp", finalize_max_side(drawer_parchment_rgba, max_height=1120, pad=4))

    drawer_vines_rgba = load_rgba_clean("level_select/drawer_vines.png")
    emit_rgba("level_select/drawer_vines.webp", finalize_max_side(drawer_vines_rgba, max_width=960, pad=4))

    banner_ribbon_rgba = load_rgba_clean("level_select/banner_ribbon.png")
    emit_rgba("level_select/banner_ribbon.webp", finalize_max_side(banner_ribbon_rgba, max_width=760, pad=4))

    ribbon_leaves_rgba = load_rgba_clean("level_select/ribbon_leaves.png")
    rl_mid = ribbon_leaves_rgba.shape[1] // 2
    emit_rgba("level_select/ribbon_leaf_l.webp", finalize_max_side(ribbon_leaves_rgba[:, :rl_mid].copy(), max_height=96, pad=2))
    emit_rgba("level_select/ribbon_leaf_r.webp", finalize_max_side(ribbon_leaves_rgba[:, rl_mid:].copy(), max_height=96, pad=2))

    btn_back_rgba = black_flood(load_rgb("level_select/btn_back_wood.jpg"))
    emit_rgba("level_select/btn_back_wood.webp", finalize_centered_square(btn_back_rgba, canvas_size=160, fit_ratio=0.94))

    tabs_pair_rgba = load_rgba_clean("level_select/tabs_pair.png")
    tp_mid = tabs_pair_rgba.shape[1] // 2
    emit_rgba("level_select/tab_active.webp", finalize_max_side(tabs_pair_rgba[:, :tp_mid].copy(), max_width=240, pad=2))
    emit_rgba("level_select/tab_inactive.webp", finalize_max_side(tabs_pair_rgba[:, tp_mid:].copy(), max_width=240, pad=2))

    tab_arrows_rgba = load_rgba_clean("level_select/tab_arrows.png")
    ta_mid = tab_arrows_rgba.shape[1] // 2
    emit_rgba("level_select/tab_arrow_l.webp", finalize_centered_square(tab_arrows_rgba[:, :ta_mid].copy(), canvas_size=128, fit_ratio=0.92))
    emit_rgba("level_select/tab_arrow_r.webp", finalize_centered_square(tab_arrows_rgba[:, ta_mid:].copy(), canvas_size=128, fit_ratio=0.92))

    tile_done_rgba = load_rgba_clean("level_select/tile_done.png")
    emit_rgba("level_select/tile_done.webp", finalize_centered_square(tile_done_rgba, canvas_size=192, fit_ratio=0.94))

    tile_locked_rgba = load_rgba_clean("level_select/tile_locked.png")
    emit_rgba("level_select/tile_locked.webp", finalize_centered_square(tile_locked_rgba, canvas_size=192, fit_ratio=0.94))

    tile_current_rgba = black_glow_unmix(load_rgb("level_select/tile_current_glow.jpg"))
    emit_rgba("level_select/tile_current.webp", finalize_centered_square(tile_current_rgba, canvas_size=224, fit_ratio=0.94))

    tile_boss_rgba = load_rgba_clean("level_select/tile_boss.png")
    emit_rgba("level_select/tile_boss.webp", finalize_centered_square(tile_boss_rgba, canvas_size=224, fit_ratio=0.94))

    stars_full_rgba = load_rgba_clean("level_select/stars_full_3.png")
    sf_w = stars_full_rgba.shape[1]
    emit_rgba("level_select/star_mini_full.webp", finalize_centered_square(stars_full_rgba[:, int(sf_w * 0.355) : int(sf_w * 0.645)].copy(), canvas_size=64, fit_ratio=0.90))

    stars_empty_rgba = load_rgba_clean("level_select/stars_empty_3.png")
    se_w = stars_empty_rgba.shape[1]
    emit_rgba("level_select/star_mini_empty.webp", finalize_centered_square(stars_empty_rgba[:, int(se_w * 0.355) : int(se_w * 0.645)].copy(), canvas_size=64, fit_ratio=0.90))

    # 8. Reward Drawers (5 RGBA WebP)
    cab_closed = bleed_rgb_edges(magenta_flood(load_rgb("reward_drawers/cabinet_closed.jpg")), passes=4)
    cab_open = bleed_rgb_edges(magenta_flood(load_rgb("reward_drawers/cabinet_open.jpg")), passes=4)
    union_fg = (cab_closed[..., 3] > 0) | (cab_open[..., 3] > 0)
    ys, xs = np.nonzero(union_fg)
    if len(ys) > 0:
        y0, y1 = int(ys.min()), int(ys.max()) + 1
        x0, x1 = int(xs.min()), int(xs.max()) + 1
        cab_closed = cab_closed[y0:y1, x0:x1].copy()
        cab_open = cab_open[y0:y1, x0:x1].copy()
    max_side = 768
    pad = 4
    inner_max = max_side - 2 * pad
    ch, cw = cab_closed.shape[:2]
    if max(cw, ch) > inner_max:
        scale = inner_max / max(cw, ch)
        nw = max(1, int(round(cw * scale)))
        nh = max(1, int(round(ch * scale)))
        cab_closed = resize_premultiplied_rgba(cab_closed, nw, nh)
        cab_open = resize_premultiplied_rgba(cab_open, nw, nh)
    cab_closed = bleed_rgb_edges(pad_rgba(cab_closed, 4), passes=3)
    cab_open = bleed_rgb_edges(pad_rgba(cab_open, 4), passes=3)
    emit_rgba("ui/drawers/cabinet_closed.webp", cab_closed)
    emit_rgba("ui/drawers/cabinet_open.webp", cab_open)

    drawers_rgb = load_rgb("reward_drawers/sheet_drawer_icons.jpg")
    d_rows, d_cols = find_gap_bands(drawers_rgb, expected_rows=1, expected_cols=3)
    for c_idx, rel_out in [
        (0, "ui/drawers/drawer_common.webp"),
        (1, "ui/drawers/drawer_star.webp"),
        (2, "ui/drawers/drawer_boss.webp"),
    ]:
        y0, y1 = d_rows[0]
        x0, x1 = d_cols[c_idx]
        rgba = magenta_flood(drawers_rgb[y0:y1, x0:x1])
        emit_rgba(rel_out, finalize_max_side(rgba, max_side=256, pad=4))

    if qa_dir is not None:
        render_qa_contact_sheets(qa_items, qa_dir)

    raw_files = sorted(list(RAW_DIR.rglob("*.jpg")) + list(RAW_DIR.rglob("*.png")))
    raw_bytes = sum(p.stat().st_size for p in raw_files)
    out_bytes = sum(p.stat().st_size for p in output_paths)
    raw_mb = raw_bytes / (1024 * 1024)
    out_mb = out_bytes / (1024 * 1024)
    ratio = raw_bytes / out_bytes if out_bytes else 0.0
    reduction_pct = (1.0 - out_bytes / raw_bytes) * 100.0 if raw_bytes else 0.0
    elapsed = time.perf_counter() - t0

    print(f"Raw JPG count:    {len(raw_files)}")
    print(f"Output WebP count:{len(output_paths)} (opaque={len(output_paths) - len(qa_items)}, rgba={len(qa_items)})")
    print(f"Raw total size:   {raw_mb:.2f} MB ({raw_bytes:,} bytes)")
    print(f"Output total size:{out_mb:.2f} MB ({out_bytes:,} bytes)")
    print(f"Reduction:        {ratio:.2f}x (-{reduction_pct:.2f}%)")
    if qa_dir is not None:
        print(f"QA sheets saved:  {qa_dir / 'qa_contact_dark.png'}, {qa_dir / 'qa_contact_sky.png'}")
    print(f"Elapsed:          {elapsed:.2f}s")


def main() -> None:
    parser = argparse.ArgumentParser(description="Process raw Flow JPG assets into optimized Godot WebP sprites.")
    parser.add_argument(
        "--qa-dir",
        type=Path,
        default=None,
        help="Optional directory to output qa_contact_dark.png and qa_contact_sky.png.",
    )
    args = parser.parse_args()
    run_pipeline(qa_dir=args.qa_dir)


if __name__ == "__main__":
    main()
