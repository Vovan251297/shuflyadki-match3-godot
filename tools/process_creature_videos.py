#!/usr/bin/env python3
"""Generate 8 Meadow Biome 1 creature emote animation atlases from pink-screen videos.

Outputs 2304x1920 (6x5 cells of 384x384) RGBA WebP atlases to:
  assets/meadow/creatures/<id>_emote_anim.webp
"""

from __future__ import annotations

import argparse
from pathlib import Path
import subprocess
import sys
import tempfile

import numpy as np
from PIL import Image

SCRIPT_DIR = Path(__file__).resolve().parent
PROJECT_ROOT = SCRIPT_DIR.parent
sys.path.insert(0, str(SCRIPT_DIR))

from process_assets import (  # noqa: E402
    bfs_flood_4,
    bleed_rgb_edges,
    dilate_mask_8,
    refine_alpha_edge,
    resize_premultiplied_rgba,
)

ANIMALS_DIR = PROJECT_ROOT / "animals"
OUT_DIR = PROJECT_ROOT / "assets" / "meadow" / "creatures"

FRAME_COUNT = 30
ATLAS_COLS = 6
ATLAS_ROWS = 5
CELL_SIZE = 384
INNER_SIZE = 352
CROP_PAD = 16
FLOOR_PAD = 18
MIN_MARGIN = 16

# (id, folder, front_video_glob, (emote_start_sec, emote_end_sec), ping_pong)
CREATURE_VIDEOS: list[tuple[str, str, str, tuple[float, float], bool]] = [
    ("pushelepen", "Пушелепень", "Fluffy_creature_animation*.mp4", (5.0, 6.25), True),
    ("umerchik", "Умерчик", "Animated_bumblebee*.mp4", (4.6, 7.6), False),
    ("nebus", "Небус", "Animated_cloud*.mp4", (4.8, 7.8), False),
    ("sherstehod", "Шерстеход", "Animated_blue_caterpillar*.mp4", (4.8, 7.8), False),
    ("pyltsehvost", "Пыльцехвост", "Fox_alien_animating*.mp4", (5.0, 8.0), False),
    ("sonechka", "Сапун", "Plush_creature_breathing*.mp4", (5.0, 8.0), False),
    ("fufachka", "Фуфачка", "Animated_creature_breathing*.mp4", (4.8, 7.8), False),
    ("shuflyak", "шуфляк", "Fluffy_alien_creature_marching*.mp4", (5.0, 8.0), False),
]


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
    """Attenuate magenta/pink spill on boundary pixels without harming warm colors."""
    boundary = dilate_mask_8(alpha < alpha_thresh, radius) & (alpha > 0.0)
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    spill = boundary & (r > g) & (b > g)
    if np.any(spill):
        excess = np.minimum(r[spill], b[spill]) - g[spill]
        rgb[spill, 2] = np.minimum(b[spill], g[spill] + 0.15 * np.maximum(0.0, b[spill] - g[spill]))
        rgb[spill, 0] = np.maximum(g[spill], r[spill] - 0.5 * excess)
    return rgb


def remove_video_pink_bg(rgb_uint8: np.ndarray) -> np.ndarray:
    """Key out a pink/magenta video backdrop, despill edges, and bleed RGB."""
    rgb = rgb_uint8.astype(np.float32)
    h, w, _ = rgb.shape

    cs = min(24, h // 4, w // 4)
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

    is_bg = (dist < 85.0) | (
        (r > 185.0) & (g < 135.0) & (b > 75.0) & ((r - g) > 75.0)
    )
    hole_cand = (dist < 42.0) & (r > 195.0) & (g < 105.0) & ((r - g) > 100.0)
    seed = (_border_mask(h, w) & is_bg) | hole_cand
    bg_mask = bfs_flood_4(seed, is_bg | hole_cand)

    alpha = np.ones((h, w), dtype=np.float32)
    alpha[bg_mask] = 0.0
    fg = rgb.copy()

    alpha = refine_alpha_edge(alpha, erode_px=1, blur_sigma=0.55)
    fg = _despill_pink_boundary(fg, alpha, radius=3)
    fg[alpha <= 0.0] = 0.0

    out = np.empty((h, w, 4), dtype=np.uint8)
    out[..., :3] = np.clip(np.rint(fg), 0.0, 255.0).astype(np.uint8)
    out[..., 3] = np.clip(np.rint(alpha * 255.0), 0.0, 255.0).astype(np.uint8)
    return bleed_rgb_edges(out, passes=4)


def find_front_video(folder_name: str, pattern: str) -> Path:
    folder = ANIMALS_DIR / folder_name
    matches = sorted(folder.glob(pattern))
    if not matches:
        raise FileNotFoundError(f"No video matching {pattern!r} in {folder}")
    return matches[0]


def extract_emote_frames(
    video_path: Path,
    start_sec: float,
    end_sec: float,
    frames_dir: Path,
    ping_pong: bool = False,
) -> list[np.ndarray]:
    duration = end_sec - start_sec
    extract_count = FRAME_COUNT // 2 if ping_pong else FRAME_COUNT
    fps = extract_count / duration
    out_pattern = frames_dir / "frame_%03d.png"
    cmd = [
        "ffmpeg",
        "-y",
        "-loglevel",
        "error",
        "-ss",
        f"{start_sec:.3f}",
        "-i",
        str(video_path),
        "-t",
        f"{duration:.3f}",
        "-vf",
        f"fps={fps:.6f}",
        "-frames:v",
        str(extract_count),
        str(out_pattern),
    ]
    subprocess.run(cmd, check=True)

    frame_paths = sorted(frames_dir.glob("frame_*.png"))
    if not frame_paths:
        raise RuntimeError(f"ffmpeg produced no frames for {video_path}")

    frames: list[np.ndarray] = []
    for path in frame_paths[:extract_count]:
        with Image.open(path) as im:
            frames.append(np.asarray(im.convert("RGB"), dtype=np.uint8).copy())
    while len(frames) < extract_count:
        frames.append(frames[-1].copy())
    if ping_pong:
        frames = frames + list(reversed(frames))
    while len(frames) < FRAME_COUNT:
        frames.append(frames[-1].copy())
    return frames[:FRAME_COUNT]


def build_emote_atlas(
    video_path: Path,
    start_sec: float,
    end_sec: float,
    ping_pong: bool = False,
) -> tuple[np.ndarray, tuple[int, int, int, int], tuple[int, int]]:
    with tempfile.TemporaryDirectory() as tmp:
        frames_rgb = extract_emote_frames(
            video_path, start_sec, end_sec, Path(tmp), ping_pong
        )
    frames_rgba = [remove_video_pink_bg(frame) for frame in frames_rgb]

    h, w = frames_rgba[0].shape[:2]
    union_x0, union_y0 = w, h
    union_x1, union_y1 = -1, -1
    for frame in frames_rgba:
        ys, xs = np.nonzero(frame[..., 3] > 8)
        if len(xs) == 0:
            continue
        union_x0 = min(union_x0, int(xs.min()))
        union_y0 = min(union_y0, int(ys.min()))
        union_x1 = max(union_x1, int(xs.max()) + 1)
        union_y1 = max(union_y1, int(ys.max()) + 1)
    if union_x1 <= union_x0 or union_y1 <= union_y0:
        raise RuntimeError(f"All frames empty after background removal: {video_path}")

    x0 = max(0, union_x0 - CROP_PAD)
    y0 = max(0, union_y0 - CROP_PAD)
    x1 = min(w, union_x1 + CROP_PAD)
    y1 = min(h, union_y1 + CROP_PAD)
    crop_w = x1 - x0
    crop_h = y1 - y0

    scale = min(INNER_SIZE / crop_w, INNER_SIZE / crop_h)
    new_w = max(1, int(round(crop_w * scale)))
    new_h = max(1, int(round(crop_h * scale)))
    new_w = min(new_w, INNER_SIZE)
    new_h = min(new_h, INNER_SIZE)

    cell_x = (CELL_SIZE - new_w) // 2
    cell_y = CELL_SIZE - FLOOR_PAD - new_h
    if cell_y < MIN_MARGIN:
        cell_y = MIN_MARGIN

    atlas = np.zeros((ATLAS_ROWS * CELL_SIZE, ATLAS_COLS * CELL_SIZE, 4), dtype=np.uint8)
    for idx, frame in enumerate(frames_rgba):
        crop = frame[y0:y1, x0:x1].copy()
        resized = resize_premultiplied_rgba(crop, new_w, new_h)
        resized = bleed_rgb_edges(resized, passes=3)
        row = idx // ATLAS_COLS
        col = idx % ATLAS_COLS
        cy = row * CELL_SIZE + cell_y
        cx = col * CELL_SIZE + cell_x
        atlas[cy : cy + new_h, cx : cx + new_w] = resized

    return atlas, (x0, y0, x1, y1), (new_w, new_h)


def main() -> None:
    parser = argparse.ArgumentParser(
        description="Generate Meadow Biome 1 creature emote atlases."
    )
    parser.add_argument(
        "--only",
        default="",
        help="Process only the creature with this id.",
    )
    args = parser.parse_args()
    only_id = str(args.only).strip()
    selected = [
        entry for entry in CREATURE_VIDEOS if not only_id or entry[0] == only_id
    ]
    if not selected:
        known = ", ".join(entry[0] for entry in CREATURE_VIDEOS)
        raise SystemExit(f"Unknown creature id: {only_id} (known: {known})")
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    for cid, folder_name, pattern, (start_sec, end_sec), ping_pong in selected:
        video_path = find_front_video(folder_name, pattern)
        atlas, crop_box, placed_size = build_emote_atlas(
            video_path, start_sec, end_sec, ping_pong
        )
        out_path = OUT_DIR / f"{cid}_emote_anim.webp"
        Image.fromarray(atlas, mode="RGBA").save(out_path, "WEBP", quality=84, method=6)
        print(
            f"{cid}: {video_path.name} ping_pong={ping_pong} crop={crop_box} "
            f"placed={placed_size} -> {out_path.relative_to(PROJECT_ROOT)} "
            f"({out_path.stat().st_size} bytes)"
        )


if __name__ == "__main__":
    main()
