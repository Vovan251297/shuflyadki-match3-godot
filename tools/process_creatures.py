#!/usr/bin/env python3
"""Slice all 8 Meadow Biome 1 creature pose sheets (2x2) and render reward cards.

Outputs to assets/meadow/creatures/:
  - <id>_idle.webp, <id>_walk.webp, <id>_back.webp, <id>_emote.webp
  - card_<id>.webp (reward showcase card on card_style.webp with grass & name)
Also writes a QA contact sheet of all 8 cards if --qa-out is provided.
"""

from __future__ import annotations

import argparse
from pathlib import Path
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

SCRIPT_DIR = Path(__file__).resolve().parent
PROJECT_ROOT = SCRIPT_DIR.parent
sys.path.insert(0, str(SCRIPT_DIR))

from process_meadow_assets import remove_magenta_bg, tight_crop_rgba  # noqa: E402

ANIMALS_DIR = PROJECT_ROOT / "animals"
OUT_DIR = PROJECT_ROOT / "assets" / "meadow" / "creatures"

# (id, display_name, folder_name, body_offset_x_px, scale_mult, feet_y_offset)
CREATURES: list[tuple[str, str, str, int, float, int]] = [
    ("pushelepen", "Пушелепень", "Пушелепень", 6, 1.0, 0),
    ("fufachka", "Фуфачка", "Фуфачка", 0, 0.96, 4),
    ("nebus", "Небус", "Небус", 0, 0.96, -10),
    ("sherstehod", "Шерстеход", "Шерстеход", 0, 1.0, 4),
    ("pyltsehvost", "Пыльцехвост", "Пыльцехвост", -42, 1.12, 2),
    ("sapun", "Сапун", "Сапун", 0, 1.0, 2),
    ("umerchik", "Умерчик", "Умерчик", 0, 0.95, -14),
    ("shuflyak", "Шуфляк", "шуфляк", -18, 1.04, 2),
]

POSE_NAMES = [
    (0, 0, "idle"),
    (1, 0, "walk"),
    (0, 1, "back"),
    (1, 1, "emote"),
]

CARD_W, CARD_H = 380, 490


def find_sheet_jpg(folder: Path) -> Path:
    jpgs = sorted(folder.glob("*.jpg"))
    if not jpgs:
        raise FileNotFoundError(f"No .jpg sprite sheet found in {folder}")
    return jpgs[0]


def make_real_grass_patch(bg_meadow: Image.Image, w: int = 290, h: int = 96) -> Image.Image:
    raw = bg_meadow.crop((140, 740, 500, 920)).resize((w, h), Image.LANCZOS)
    mask = Image.new("L", (w, h), 0)
    md = ImageDraw.Draw(mask)
    md.ellipse([14, 12, w - 14, h - 12], fill=255)
    mask = mask.filter(ImageFilter.GaussianBlur(radius=9))
    patch = raw.copy()
    patch.putalpha(mask)
    shadow = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    sd = ImageDraw.Draw(shadow)
    sd.ellipse([int(w * 0.22), int(h * 0.36), int(w * 0.78), int(h * 0.70)], fill=(45, 58, 28, 88))
    shadow = shadow.filter(ImageFilter.GaussianBlur(radius=6))
    patch.alpha_composite(shadow)
    return patch


def render_card(
    name: str,
    idle_sp: Image.Image,
    card_base: Image.Image,
    ornament_tex: Image.Image,
    grass_patch: Image.Image,
    font_title: ImageFont.FreeTypeFont,
    font_sub: ImageFont.FreeTypeFont,
    offset_x: int = 0,
    scale_mult: float = 1.0,
    feet_y_offset: int = 0,
) -> Image.Image:
    card = card_base.copy()
    cd = ImageDraw.Draw(card)

    # Top ornament plaque with 'НОВЫЙ ГОСТЬ'
    orn_w = 286
    orn_h = int(ornament_tex.height * (orn_w / ornament_tex.width))
    orn_s = ornament_tex.resize((orn_w, orn_h), Image.LANCZOS)
    ox = (CARD_W - orn_w) // 2
    oy = 30
    card.alpha_composite(orn_s, (ox, oy))

    sub = "НОВЫЙ ГОСТЬ"
    sb = cd.textbbox((0, 0), sub, font=font_sub)
    sub_w = sb[2] - sb[0]
    sub_h = sb[3] - sb[1]
    cd.text(((CARD_W - sub_w) // 2, oy + (orn_h - sub_h) // 2 - 2), sub, fill=(108, 66, 30, 255), font=font_sub)

    # Real meadow grass patch under feet
    gx = (CARD_W - grass_patch.width) // 2
    gy = 296
    card.alpha_composite(grass_patch, (gx, gy))

    # Scale & center creature by body (tails may extend slightly toward/past card margin)
    max_w, max_h = 266, 254
    scale = min(max_w / idle_sp.width, max_h / idle_sp.height) * scale_mult
    nw, nh = max(1, int(idle_sp.width * scale)), max(1, int(idle_sp.height * scale))
    sp_resized = idle_sp.resize((nw, nh), Image.LANCZOS)

    sx = (CARD_W - nw) // 2 + offset_x
    sy = gy + 54 + feet_y_offset - nh

    # Composite onto an inner layer clipped softly to card rounded bounds so tails don't poke outside rounded card corners
    creature_layer = Image.new("RGBA", (CARD_W, CARD_H), (0, 0, 0, 0))
    creature_layer.paste(sp_resized, (sx, sy), sp_resized)
    # Clip to card alpha (so anything overflowing outside card border is cleanly masked)
    card_alpha = np.asarray(card_base)[..., 3]
    cl_arr = np.asarray(creature_layer).copy()
    cl_arr[..., 3] = np.minimum(cl_arr[..., 3], card_alpha)
    card.alpha_composite(Image.fromarray(cl_arr, mode="RGBA"))

    # Creature name below grass
    nb = cd.textbbox((0, 0), name, font=font_title)
    nx = (CARD_W - (nb[2] - nb[0])) // 2
    ny = 400
    cd.text((nx, ny), name, fill=(66, 36, 15, 255), font=font_title)
    return card


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--qa-out", type=str, default="")
    args = parser.parse_args()

    OUT_DIR.mkdir(parents=True, exist_ok=True)

    card_tex = Image.open(PROJECT_ROOT / "assets/meadow/ui/card_style.webp").convert("RGBA")
    ornament_tex = Image.open(PROJECT_ROOT / "assets/meadow/ui/title_ornament.webp").convert("RGBA")
    bg_meadow = Image.open(PROJECT_ROOT / "assets/meadow/biome_1/bg_meadow_1.webp").convert("RGBA")
    font_path = str(PROJECT_ROOT / "assets/fonts/Nunito-Variable.ttf")

    card_base = card_tex.resize((CARD_W, CARD_H), Image.LANCZOS)
    grass_patch = make_real_grass_patch(bg_meadow)

    font_title = ImageFont.truetype(font_path, 38)
    font_sub = ImageFont.truetype(font_path, 19)
    for f, wght in [(font_title, 800), (font_sub, 800)]:
        try:
            f.set_variation_by_axes([wght])
        except Exception:
            pass

    rendered_cards: list[Image.Image] = []

    for cid, display_name, folder_name, offset_x, scale_mult, feet_y in CREATURES:
        sheet_path = find_sheet_jpg(ANIMALS_DIR / folder_name)
        src = Image.open(sheet_path).convert("RGB")
        sw, sh = src.size
        cw, ch = sw // 2, sh // 2

        idle_img: Image.Image | None = None
        for col, row, pose_name in POSE_NAMES:
            x0, y0 = col * cw, row * ch
            x1 = sw if col == 1 else (col + 1) * cw
            y1 = sh if row == 1 else (row + 1) * ch
            crop = np.asarray(src.crop((x0, y0, x1, y1)), dtype=np.uint8)
            rgba = tight_crop_rgba(remove_magenta_bg(crop, allow_light_pink=False), pad=6)
            sp = Image.fromarray(rgba, mode="RGBA")
            out_pose = OUT_DIR / f"{cid}_{pose_name}.webp"
            sp.save(out_pose, "WEBP", quality=92, method=6)
            if pose_name == "idle":
                idle_img = sp

        assert idle_img is not None
        card_img = render_card(
            display_name,
            idle_img,
            card_base,
            ornament_tex,
            grass_patch,
            font_title,
            font_sub,
            offset_x=offset_x,
            scale_mult=scale_mult,
            feet_y_offset=feet_y,
        )
        card_out = OUT_DIR / f"card_{cid}.webp"
        card_img.save(card_out, "WEBP", quality=93, method=6)
        rendered_cards.append(card_img)
        print(f"Processed {cid} ({display_name}): 4 poses + {card_out.name}")

    if args.qa_out:
        cols, rows = 4, 2
        pad = 26
        qa_w = cols * CARD_W + (cols + 1) * pad
        qa_h = rows * CARD_H + (rows + 1) * pad
        qa = Image.new("RGBA", (qa_w, qa_h), (34, 24, 16, 255))
        for i, cimg in enumerate(rendered_cards):
            r_i, c_i = divmod(i, cols)
            qa.alpha_composite(cimg, (pad + c_i * (CARD_W + pad), pad + r_i * (CARD_H + pad)))
        qa.convert("RGB").save(args.qa_out, "PNG")
        print(f"Saved QA sheet: {args.qa_out}")


if __name__ == "__main__":
    main()
