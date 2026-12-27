#!/usr/bin/env python3
"""Slice, chroma-key, and convert Meadow Biome 1 assets to optimized WebP.

Uses helpers from tools/process_assets.py for edge refinement and RGB bleeding.
Also measures exact slot centers/sizes against the reference composition.
"""

from __future__ import annotations

from pathlib import Path
import sys
import numpy as np
from PIL import Image

SCRIPT_DIR = Path(__file__).resolve().parent
PROJECT_ROOT = SCRIPT_DIR.parent
sys.path.insert(0, str(SCRIPT_DIR))

from process_assets import bfs_flood_4, bleed_rgb_edges, dilate_mask_8, refine_alpha_edge  # noqa: E402

UPLOAD_DIR = Path(
    r"C:\Users\vovan\.gemini\antigravity\brain\143766b8-4d21-4be5-9695-ce4d4c4d116e\.user_uploaded"
)
OUT_DIR = PROJECT_ROOT / "assets" / "meadow" / "biome_1"

BG_FILE = UPLOAD_DIR / "media_1798313387921_7c2c7bb6.jpg"
REF_FILE = UPLOAD_DIR / "media_1798313387903_5f4af046.jpg"

# Each entry: (slot_id, filename, grid_cols, grid_rows, allow_light_pink_bg)
SHEETS: list[tuple[str, str, int, int, bool]] = [
    ("burrow_house", "media_1798313433818_a269e7d2.jpg", 2, 2, False),
    ("cottage", "media_1798313433825_d134c7eb.jpg", 2, 2, False),
    ("cafe", "media_1798313433832_9ba7e860.jpg", 3, 1, False),
    ("tower", "media_1798313433836_2f2581c3.jpg", 2, 2, False),
    ("wonder_plaza", "media_1798313433845_07e58c42.jpg", 3, 1, False),
    ("mailbox", "media_1798313433852_c2d024e7.jpg", 2, 2, True),
    ("rest_nook", "media_1798313433859_afa4ffc7.jpg", 2, 2, False),
    ("apiary", "media_1798313433869_56625d4c.jpg", 2, 2, False),
    ("alley_pond", "media_1798313433874_18346637.jpg", 2, 2, False),
    ("bathhouse", "media_1798313433882_9c27c6cf.jpg", 3, 1, False),
    ("windmill", "media_1798313433889_b9ee4bc8.jpg", 2, 2, False),
]


def remove_magenta_bg(rgb_u8: np.ndarray, allow_light_pink: bool = False) -> np.ndarray:
    """Remove magenta chroma-key (border flood + interior pure-magenta holes) with despill."""
    r = rgb_u8[..., 0].astype(np.float32)
    g = rgb_u8[..., 1].astype(np.float32)
    b = rgb_u8[..., 2].astype(np.float32)

    # Magenta excess over green
    magenta_score = np.minimum(r, b) - g

    if allow_light_pink:
        # Image 8 (mailbox) has bright #FF00FF dividers + lighter #FF66FF card background
        bg_candidate = (magenta_score > 38.0) & (r > 180.0) & (b > 175.0)
        strict_interior = (magenta_score > 70.0) & (r > 210.0) & (b > 205.0) & (g < 145.0)
    else:
        bg_candidate = (magenta_score > 45.0) & (r > 165.0) & (b > 165.0) & (g < 150.0)
        strict_interior = (magenta_score > 110.0) & (r > 205.0) & (b > 205.0) & (g < 95.0)

    h, w = bg_candidate.shape
    seed = np.zeros((h, w), dtype=bool)
    seed[0, :] = bg_candidate[0, :]
    seed[-1, :] = bg_candidate[-1, :]
    seed[:, 0] = bg_candidate[:, 0]
    seed[:, -1] = bg_candidate[:, -1]

    outer_bg = bfs_flood_4(seed, bg_candidate)
    # Also flood interior pure magenta holes (e.g. under hammock/arch/stairs)
    hole_bg = bfs_flood_4(strict_interior, bg_candidate)
    is_bg = outer_bg | hole_bg

    # Soft alpha transition near magenta fringe
    alpha = (~is_bg).astype(np.float32)
    alpha = refine_alpha_edge(alpha, erode_px=1, blur_sigma=0.55)

    # Despill magenta tint along boundary pixels
    near_bg = dilate_mask_8(is_bg, radius=3) & (~is_bg)
    out_rgb = rgb_u8.astype(np.float32)
    spill = np.clip(np.minimum(r, b) - g, 0.0, 255.0)
    despill_mask = near_bg & (spill > 18.0)
    if np.any(despill_mask):
        # Pull excess R & B down toward G to neutralize pink halo
        excess = spill[despill_mask] * 0.85
        out_rgb[despill_mask, 0] = np.clip(out_rgb[despill_mask, 0] - excess, 0.0, 255.0)
        out_rgb[despill_mask, 2] = np.clip(out_rgb[despill_mask, 2] - excess, 0.0, 255.0)

    rgba = np.zeros((h, w, 4), dtype=np.uint8)
    rgba[..., :3] = np.clip(np.rint(out_rgb), 0.0, 255.0).astype(np.uint8)
    rgba[..., 3] = np.clip(np.rint(alpha * 255.0), 0.0, 255.0).astype(np.uint8)
    rgba = bleed_rgb_edges(rgba, passes=4)
    return rgba


def tight_crop_rgba(rgba: np.ndarray, pad: int = 8) -> np.ndarray:
    """Crop RGBA to non-transparent bounding box with small padding."""
    ys, xs = np.nonzero(rgba[..., 3] > 12)
    if ys.size == 0 or xs.size == 0:
        return rgba
    h, w = rgba.shape[:2]
    y0 = max(0, int(ys.min()) - pad)
    y1 = min(h, int(ys.max()) + 1 + pad)
    x0 = max(0, int(xs.min()) - pad)
    x1 = min(w, int(xs.max()) + 1 + pad)
    return rgba[y0:y1, x0:x1]


def main() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)

    # 1. Background
    bg_img = Image.open(BG_FILE).convert("RGB")
    bg_w, bg_h = bg_img.size
    bg_out = OUT_DIR / "bg_meadow_1.webp"
    bg_img.save(bg_out, "WEBP", quality=92, method=6)
    print(f"Saved background: {bg_out.name} ({bg_w}x{bg_h})")

    # 2. Slice all 11 sheets
    total_sprites = 0
    for slot_id, filename, cols, rows, allow_light_pink in SHEETS:
        src = Image.open(UPLOAD_DIR / filename).convert("RGB")
        sw, sh = src.size
        cell_w = sw // cols
        cell_h = sh // rows
        idx = 0
        for r_idx in range(rows):
            for c_idx in range(cols):
                x0 = c_idx * cell_w
                y0 = r_idx * cell_h
                x1 = sw if c_idx == cols - 1 else (c_idx + 1) * cell_w
                y1 = sh if r_idx == rows - 1 else (r_idx + 1) * cell_h
                crop = np.asarray(src.crop((x0, y0, x1, y1)), dtype=np.uint8)
                rgba = remove_magenta_bg(crop, allow_light_pink=allow_light_pink)
                rgba = tight_crop_rgba(rgba, pad=6)
                out_path = OUT_DIR / f"{slot_id}_{idx}.webp"
                Image.fromarray(rgba, mode="RGBA").save(out_path, "WEBP", quality=90, method=6)
                ch, cw = rgba.shape[:2]
                print(f"  {out_path.name}: {cw}x{ch}")
                idx += 1
                total_sprites += 1

    print(f"Done! Total sprites written: {total_sprites}")


if __name__ == "__main__":
    main()
