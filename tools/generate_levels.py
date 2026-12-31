#!/usr/bin/env python3
"""Procedural Match-3 level generator for Shuflyadki (Godot 4).

Generates JSON level files compatible with scenes/gameplay/LevelData.gd:
- Protects handcrafted levels in LOCKED_LEVELS (default: 1..5).
- Uses a library of symmetrical board masks + transforms + symmetric cutouts.
- Follows a biome progression schedule with sawtooth difficulty pacing.
- Marks every 25th level (25, 50, ..., 200) as a Boss level with 3 goals,
  elevated gem targets, larger arena, and thematic titles.
- Validates every board via BFS connectivity, obstacle accessibility, and
  goal/layout consistency before saving.
"""

from __future__ import annotations

import argparse
from collections import deque
import json
from pathlib import Path
import random
from typing import Dict, List, Optional, Sequence, Set, Tuple

ROOT_DIR = Path(__file__).resolve().parent.parent
DEFAULT_OUT_DIR = ROOT_DIR / "data" / "levels" / "biome_1"

LOCKED_LEVELS: Set[int] = {1, 2, 3, 4, 5}
BOSS_INTERVAL: int = 25

# (start_lvl, end_lvl, colors, mechanics, base_density, moves_range, grid_choices)
PROGRESSION: List[Tuple[int, int, int, List[str], float, Tuple[int, int], List[int]]] = [
    (1, 5, 4, [], 0.00, (16, 22), [6, 7]),
    (6, 11, 4, ["grass"], 0.20, (22, 28), [7, 8]),
    (12, 24, 5, ["grass", "crate_1"], 0.23, (24, 30), [8]),
    (25, 44, 5, ["grass", "crate_1", "crate_2"], 0.27, (26, 33), [8]),
    (45, 89, 5, ["grass", "crate_1", "crate_2", "vine"], 0.30, (27, 35), [8, 9]),
    (90, 149, 6, ["grass", "crate_2", "vine", "weed"], 0.33, (28, 37), [8, 9]),
    (150, 200, 6, ["grass", "crate_1", "crate_2", "vine", "weed"], 0.36, (30, 40), [8, 9]),
]

PROGRESSION_JUNGLE: List[Tuple[int, int, int, List[str], float, Tuple[int, int], List[int]]] = [
    (1, 5, 4, [], 0.00, (16, 22), [6, 7]),
    (6, 11, 4, ["grass"], 0.20, (22, 28), [7, 8]),
    (12, 24, 5, ["grass", "crate_1"], 0.23, (24, 30), [8]),
    (25, 44, 5, ["grass", "crate_1", "crate_2"], 0.27, (26, 33), [8]),
    (45, 64, 5, ["grass", "crate_1", "crate_2", "vine"], 0.30, (27, 35), [8, 9]),
    (65, 89, 5, ["grass", "crate_1", "crate_2", "vine", "totem"], 0.31, (28, 36), [8, 9]),
    (90, 149, 6, ["grass", "crate_2", "vine", "totem", "weed"], 0.33, (29, 38), [8, 9]),
    (150, 200, 6, ["grass", "crate_1", "crate_2", "vine", "totem", "weed"], 0.36, (30, 40), [8, 9]),
]

BOSS_TITLES: Dict[int, str] = {
    25: "Босс: Луговая застава",
    50: "Босс: Старая мельница",
    75: "Босс: Заросший сад",
    100: "Босс: Лозовый лабиринт",
    125: "Босс: Сорняковая чаща",
    150: "Босс: Медовый бастион",
    175: "Босс: Ягодный рубеж",
    200: "Босс: Владыка Лугов",
}

LEVEL_TITLE_ADJECTIVES: List[str] = [
    "Утренний",
    "Солнечный",
    "Медовый",
    "Росистый",
    "Зелёный",
    "Тихий",
    "Тёплый",
    "Лесной",
    "Полевой",
    "Клеверный",
    "Ромашковый",
    "Ягодный",
    "Деревянный",
    "Ветреный",
    "Пчелиный",
    "Садовый",
]

LEVEL_TITLE_NOUNS: List[str] = [
    "луг",
    "ручей",
    "мостик",
    "сад",
    "переулок",
    "дворик",
    "холм",
    "колодец",
    "огород",
    "привал",
    "склон",
    "пустырь",
    "заборчик",
    "покос",
    "уголок",
    "простор",
]

BOSS_TITLES_JUNGLE: Dict[int, str] = {
    25: "Босс: Храм мха",
    50: "Босс: Каменный алтарь",
    75: "Босс: Зал тотемов",
    100: "Босс: Паутинная чаща",
    125: "Босс: Стена плюща",
    150: "Босс: Изумрудный бастион",
    175: "Босс: Затерянная пирамида",
    200: "Босс: Владыка Джунглей",
}

JUNGLE_TITLE_ADJECTIVES: List[str] = [
    "Заросший",
    "Изумрудный",
    "Тенистый",
    "Лиановый",
    "Древний",
    "Мшистый",
    "Тропический",
    "Густой",
    "Влажный",
    "Патиновый",
    "Каменный",
    "Ползучий",
    "Солнечный",
    "Реликтовый",
]

JUNGLE_TITLE_NOUNS: List[str] = [
    "храм",
    "алтарь",
    "лианы",
    "чаща",
    "руины",
    "папоротник",
    "тотем",
    "водопад",
    "тропа",
    "плющ",
    "пирамида",
    "каньон",
    "заводь",
    "баньян",
    "джунгли",
    "мостик",
]


def is_boss_level(level_id: int) -> bool:
    return level_id > 0 and level_id % BOSS_INTERVAL == 0


def get_progression(
    level_id: int, biome: int = 1
) -> Tuple[int, List[str], float, Tuple[int, int], List[int]]:
    progression = PROGRESSION_JUNGLE if biome == 2 else PROGRESSION
    for start, end, colors, mechs, density, moves_rng, grids in progression:
        if start <= level_id <= end:
            return colors, list(mechs), density, moves_rng, list(grids)
    _, _, colors, mechs, density, moves_rng, grids = progression[-1]
    return colors, list(mechs), density, moves_rng, list(grids)


def make_base_masks(size: int) -> Dict[str, List[List[bool]]]:
    """Generate ~18 symmetrical boolean masks (True = active cell) for size x size."""
    masks: Dict[str, List[List[bool]]] = {}
    mid = (size - 1) / 2.0

    def empty(val: bool = True) -> List[List[bool]]:
        return [[val for _ in range(size)] for _ in range(size)]

    # 1. Full rectangle
    masks["full"] = empty(True)

    # 2. Cut 1x1 corners (octagon)
    m = empty(True)
    for r in (0, size - 1):
        for c in (0, size - 1):
            m[r][c] = False
    masks["cut_corners_1"] = m

    # 3. Cut 2-step corners (soft octagon)
    m = empty(True)
    for r in range(size):
        for c in range(size):
            dr = min(r, size - 1 - r)
            dc = min(c, size - 1 - c)
            if dr + dc <= 1:
                m[r][c] = False
    masks["cut_corners_2"] = m

    # 4. Donut 2x2 center hole
    m = empty(True)
    c0 = size // 2 - 1
    c1 = size // 2
    if size % 2 == 1:
        c0 = size // 2
        c1 = size // 2
    for r in range(c0, c1 + 1):
        for c in range(c0, c1 + 1):
            m[r][c] = False
    masks["donut"] = m

    # 5. Hourglass (narrow horizontal waist)
    m = empty(True)
    for r in range(size):
        if abs(r - mid) <= 1.0:
            m[r][0] = False
            m[r][size - 1] = False
    masks["hourglass"] = m

    # 6. Vertical waist (pillar)
    m = empty(True)
    for c in range(size):
        if abs(c - mid) <= 1.0:
            m[0][c] = False
            m[size - 1][c] = False
    masks["pillar_waist"] = m

    # 7. Plus / Cross (2x2 corners cut)
    if size >= 8:
        m = empty(True)
        for r in (0, 1, size - 2, size - 1):
            for c in (0, 1, size - 2, size - 1):
                if (r in (0, size - 1)) or (c in (0, size - 1)):
                    m[r][c] = False
        masks["cross_soft"] = m

    # 8. Arch (bottom center cutout)
    m = empty(True)
    for c in range(size):
        if abs(c - mid) <= 1.0:
            m[size - 1][c] = False
            if abs(c - mid) <= 0.5:
                m[size - 2][c] = False
    masks["arch"] = m

    # 9. Crown (top notches)
    m = empty(True)
    m[0][1] = False
    m[0][size - 2] = False
    m[size - 1][0] = False
    m[size - 1][size - 1] = False
    masks["crown"] = m

    # 10. Twin chambers with central bridge
    m = empty(True)
    mid_c = size // 2
    m[0][mid_c] = False
    m[size - 1][mid_c] = False
    if size % 2 == 0:
        m[0][mid_c - 1] = False
        m[size - 1][mid_c - 1] = False
    masks["bridge_v"] = m

    # 11. Horizontal bridge
    m = empty(True)
    mid_r = size // 2
    m[mid_r][0] = False
    m[mid_r][size - 1] = False
    if size % 2 == 0:
        m[mid_r - 1][0] = False
        m[mid_r - 1][size - 1] = False
    masks["bridge_h"] = m

    # 12. Four side notches
    m = empty(True)
    center = size // 2
    m[0][center] = False
    m[size - 1][center] = False
    m[center][0] = False
    m[center][size - 1] = False
    masks["four_notches"] = m

    # 13. Diagonal steps (symmetrical)
    m = empty(True)
    m[0][0] = False
    m[0][1] = False
    m[1][0] = False
    m[size - 1][size - 1] = False
    m[size - 1][size - 2] = False
    m[size - 2][size - 1] = False
    masks["diag_steps"] = m

    # 14. Butterfly (side indentations + corners)
    m = empty(True)
    m[0][0] = False
    m[0][size - 1] = False
    m[size - 1][0] = False
    m[size - 1][size - 1] = False
    m[size // 2][0] = False
    m[size // 2][size - 1] = False
    masks["butterfly"] = m

    # 15. Courtyard (two small inner pillars)
    if size >= 8:
        m = empty(True)
        m[2][2] = False
        m[2][size - 3] = False
        m[size - 3][2] = False
        m[size - 3][size - 3] = False
        masks["courtyard"] = m

    # 16. Fortress (wide center, cut outer mid-edges)
    if size >= 8:
        m = empty(True)
        for idx in (2, size - 3):
            m[0][idx] = False
            m[size - 1][idx] = False
        masks["fortress"] = m

    # 17. Diamond wide
    if size >= 8:
        m = empty(True)
        for r in range(size):
            for c in range(size):
                if abs(r - mid) + abs(c - mid) > size - 2.1:
                    m[r][c] = False
        masks["diamond"] = m

    # 18. Twin holes horizontal
    if size >= 8:
        m = empty(True)
        r_mid = size // 2
        m[r_mid][2] = False
        m[r_mid][size - 3] = False
        if size % 2 == 0:
            m[r_mid - 1][2] = False
            m[r_mid - 1][size - 3] = False
        masks["twin_holes"] = m

    return masks


def transform_mask(mask: List[List[bool]], rng: random.Random) -> List[List[bool]]:
    out = [row[:] for row in mask]
    if rng.random() < 0.5:
        out = [list(reversed(row)) for row in out]
    if rng.random() < 0.5:
        out = list(reversed(out))
    if rng.random() < 0.5:
        n = len(out)
        out = [[out[n - 1 - c][r] for c in range(n)] for r in range(n)]
    return out


def nibble_mask(mask: List[List[bool]], rng: random.Random, pairs: int) -> List[List[bool]]:
    """Randomly remove 1-2 symmetrical pairs of edge/inner cells for uniqueness."""
    n = len(mask)
    out = [row[:] for row in mask]
    candidates: List[Tuple[int, int]] = []
    for r in range(n):
        for c in range(n // 2):
            if out[r][c] and out[r][n - 1 - c]:
                # Prefer border or near-border cells so we don't fragment the middle
                if r in (0, 1, n - 2, n - 1) or c in (0, 1):
                    candidates.append((r, c))
    rng.shuffle(candidates)
    removed = 0
    for r, c in candidates:
        if removed >= pairs:
            break
        out[r][c] = False
        out[r][n - 1 - c] = False
        if is_mask_valid(out):
            removed += 1
        else:
            out[r][c] = True
            out[r][n - 1 - c] = True
    return out


def is_mask_valid(mask: List[List[bool]]) -> bool:
    n = len(mask)
    active = [(r, c) for r in range(n) for c in range(n) if mask[r][c]]
    if len(active) < 36:
        return False

    # 1. BFS connectivity
    visited: Set[Tuple[int, int]] = {active[0]}
    q = deque([active[0]])
    while q:
        r, c = q.popleft()
        for dr, dc in ((-1, 0), (1, 0), (0, -1), (0, 1)):
            nr, nc = r + dr, c + dc
            if 0 <= nr < n and 0 <= nc < n and mask[nr][nc] and (nr, nc) not in visited:
                visited.add((nr, nc))
                q.append((nr, nc))
    if len(visited) != len(active):
        return False

    # 2. Every active cell must be part of a horizontal or vertical run of length >= 3
    for r, c in active:
        h_len = 1
        cc = c - 1
        while cc >= 0 and mask[r][cc]:
            h_len += 1
            cc -= 1
        cc = c + 1
        while cc < n and mask[r][cc]:
            h_len += 1
            cc += 1

        v_len = 1
        rr = r - 1
        while rr >= 0 and mask[rr][c]:
            v_len += 1
            rr -= 1
        rr = r + 1
        while rr < n and mask[rr][c]:
            v_len += 1
            rr += 1

        if h_len < 3 and v_len < 3:
            return False

    return True


def is_blocking_token(token: str) -> bool:
    parts = token.split("+")
    return any(p in ("0", "C1", "C2", "C3", "W") for p in parts)


def is_movable_token(token: str) -> bool:
    if token == "0":
        return False
    parts = token.split("+")
    return not any(p in ("C1", "C2", "C3", "W", "V") for p in parts)


def validate_layout(layout: List[List[str]]) -> bool:
    rows = len(layout)
    cols = len(layout[0])

    active_cells: List[Tuple[int, int]] = []
    playable_cells: List[Tuple[int, int]] = []
    blocking_cells: List[Tuple[int, int]] = []

    for r in range(rows):
        for c in range(cols):
            tok = layout[r][c]
            if tok == "0":
                continue
            active_cells.append((r, c))
            if is_blocking_token(tok):
                blocking_cells.append((r, c))
            else:
                playable_cells.append((r, c))

    if len(playable_cells) < 28:
        return False

    # BFS on all non-blocking playable cells so gems aren't trapped in isolated pockets
    visited: Set[Tuple[int, int]] = {playable_cells[0]}
    q = deque([playable_cells[0]])
    while q:
        r, c = q.popleft()
        for dr, dc in ((-1, 0), (1, 0), (0, -1), (0, 1)):
            nr, nc = r + dr, c + dc
            if (
                0 <= nr < rows
                and 0 <= nc < cols
                and layout[nr][nc] != "0"
                and not is_blocking_token(layout[nr][nc])
                and (nr, nc) not in visited
            ):
                visited.add((nr, nc))
                q.append((nr, nc))
    if len(visited) != len(playable_cells):
        return False

    # Check every blocking obstacle (crate/weed) has accessible playable neighbors
    for r, c in blocking_cells:
        tok = layout[r][c]
        adj_playable = 0
        for dr, dc in ((-1, 0), (1, 0), (0, -1), (0, 1)):
            nr, nc = r + dr, c + dc
            if 0 <= nr < rows and 0 <= nc < cols:
                ntok = layout[nr][nc]
                if ntok != "0" and not is_blocking_token(ntok):
                    adj_playable += 1
        min_adj = 2 if "W" in tok.split("+") else 1
        if adj_playable < min_adj:
            return False

    # Check movable cells (not vine-locked) are plentiful and can form 3-in-a-row
    movable_count = sum(1 for r, c in playable_cells if is_movable_token(layout[r][c]))
    if movable_count < 24:
        return False

    good_run_cells = 0
    for r, c in playable_cells:
        h_len = 1
        cc = c - 1
        while cc >= 0 and layout[r][cc] != "0" and not is_blocking_token(layout[r][cc]):
            h_len += 1
            cc -= 1
        cc = c + 1
        while cc < cols and layout[r][cc] != "0" and not is_blocking_token(layout[r][cc]):
            h_len += 1
            cc += 1

        v_len = 1
        rr = r - 1
        while rr >= 0 and layout[rr][c] != "0" and not is_blocking_token(layout[rr][c]):
            v_len += 1
            rr -= 1
        rr = r + 1
        while rr < rows and layout[rr][c] != "0" and not is_blocking_token(layout[rr][c]):
            v_len += 1
            rr += 1

        if h_len >= 3 or v_len >= 3:
            good_run_cells += 1

    if good_run_cells / max(1, len(playable_cells)) < 0.82:
        return False

    return True


def add_token_layer(base: str, layer: str) -> str:
    if base == "1":
        return layer
    parts = base.split("+")
    if layer in parts:
        return base
    # Obstacles replace empty/plain cells (do not stack crate/weed or crate+vine)
    if layer in ("C1", "C2", "C3", "W"):
        if any(p in ("C1", "C2", "C3", "W", "V") for p in parts):
            return base
        # Prefer clean crate/weed without grass underneath for clarity
        return layer
    if layer == "V":
        if any(p in ("C1", "C2", "C3", "W", "V") for p in parts):
            return base
        return "+".join(parts + ["V"])
    if layer == "G":
        if any(p in ("C1", "C2", "C3", "W") for p in parts):
            return base
        return "+".join(["G"] + [p for p in parts if p != "G"])
    return base


def place_symmetrical(
    layout: List[List[str]],
    positions: Sequence[Tuple[int, int]],
    layer: str,
    target_count: int,
    rng: random.Random,
    allow_overlap_grass: bool = False,
) -> int:
    """Place tokens in left-right symmetrical pairs while keeping layout valid."""
    rows = len(layout)
    cols = len(layout[0])
    placed = 0
    pool = list(positions)
    rng.shuffle(pool)
    used: Set[Tuple[int, int]] = set()

    for r, c in pool:
        if placed >= target_count:
            break
        mc = cols - 1 - c
        pair = [(r, c)] if c == mc else [(r, c), (r, mc)]
        if any(p in used for p in pair):
            continue

        # Check eligibility
        eligible = True
        for pr, pc in pair:
            cur = layout[pr][pc]
            if cur == "0":
                eligible = False
                break
            if layer in ("C1", "C2", "C3", "W") and cur != "1":
                eligible = False
                break
            if layer == "V":
                if cur not in ("1", "G") if allow_overlap_grass else cur != "1":
                    eligible = False
                    break
            if layer == "G" and cur != "1":
                eligible = False
                break
        if not eligible:
            continue

        old_vals = [layout[pr][pc] for pr, pc in pair]
        for pr, pc in pair:
            layout[pr][pc] = add_token_layer(layout[pr][pc], layer)

        if validate_layout(layout):
            for p in pair:
                used.add(p)
            placed += len(pair)
        else:
            for (pr, pc), old in zip(pair, old_vals):
                layout[pr][pc] = old

    return placed


def pick_title(level_id: int, is_boss: bool, rng: random.Random, biome: int = 1) -> str:
    if biome == 2:
        boss_titles = BOSS_TITLES_JUNGLE
        adjectives = JUNGLE_TITLE_ADJECTIVES
        nouns = JUNGLE_TITLE_NOUNS
    else:
        boss_titles = BOSS_TITLES
        adjectives = LEVEL_TITLE_ADJECTIVES
        nouns = LEVEL_TITLE_NOUNS
    if is_boss and level_id in boss_titles:
        return boss_titles[level_id]
    if is_boss:
        return f"Босс: Глава {level_id // BOSS_INTERVAL}"
    adj = adjectives[(level_id * 3 + rng.randint(0, 2)) % len(adjectives)]
    noun = nouns[(level_id * 5 + rng.randint(0, 3)) % len(nouns)]
    return f"{adj} {noun}"


def generate_level(level_id: int, biome: int, seed: int) -> Dict:
    rng = random.Random(seed * 10007 + biome * 1009 + level_id * 97)
    colors, mechs, base_density, moves_rng, grid_choices = get_progression(level_id, biome)
    boss = is_boss_level(level_id)
    breather = (level_id > 25) and (level_id % BOSS_INTERVAL == 1)
    hard_beat = (not boss) and (not breather) and (level_id % 5 == 0)

    # Determine grid size
    if boss:
        grid_size = 8 if level_id <= 50 else 9
    elif breather:
        grid_size = grid_choices[0]
    else:
        grid_size = rng.choice(grid_choices)

    # Determine colors
    gem_colors = colors
    if boss and level_id >= 50:
        gem_colors = min(6, max(5, colors))
    elif breather and colors >= 6:
        gem_colors = 5

    # Choose and diversify board shape
    all_masks = make_base_masks(grid_size)
    if boss:
        boss_mask_pool = [
            k
            for k in ("full", "cut_corners_1", "donut", "courtyard", "fortress", "butterfly", "four_notches")
            if k in all_masks
        ]
        mask_key = boss_mask_pool[(level_id // BOSS_INTERVAL - 1) % len(boss_mask_pool)]
        mask = [row[:] for row in all_masks[mask_key]]
    elif breather:
        breather_pool = [k for k in ("full", "cut_corners_1", "crown", "four_notches") if k in all_masks]
        mask = transform_mask(all_masks[rng.choice(breather_pool)], rng)
    else:
        mask_keys = list(all_masks.keys())
        # Vary mask deterministically + randomly so consecutive levels differ
        mask_key = mask_keys[(level_id + rng.randint(0, len(mask_keys) - 1)) % len(mask_keys)]
        mask = transform_mask(all_masks[mask_key], rng)
        if level_id >= 10 and rng.random() < 0.65:
            mask = nibble_mask(mask, rng, pairs=rng.randint(1, 2))

    layout: List[List[str]] = [
        ["1" if mask[r][c] else "0" for c in range(grid_size)] for r in range(grid_size)
    ]

    active_positions = [
        (r, c) for r in range(grid_size) for c in range(grid_size) if layout[r][c] == "1"
    ]
    inner_positions = [
        (r, c)
        for r, c in active_positions
        if 1 <= r <= grid_size - 2 and 1 <= c <= grid_size - 2
    ]
    if len(inner_positions) < 16:
        inner_positions = active_positions

    # Adjust density by pacing beat
    density = base_density
    if boss:
        density = min(0.50, base_density + 0.10)
    elif breather:
        density = max(0.16, base_density - 0.10)
    elif hard_beat:
        density = min(0.46, base_density + 0.05)
    density = min(0.52, density * 1.02)

    # Choose level archetype before obstacle placement
    if boss:
        archetype = "boss"
    elif level_id % 4 == 2:
        archetype = "gems_only"
    elif level_id % 4 == 3:
        archetype = "obstacles_only"
    else:
        archetype = "mixed"

    if archetype == "gems_only":
        density = max(0.08, density * 0.55)

    # Determine desired_total_goals
    if boss:
        if level_id <= 50:
            desired_total_goals = 3
        elif level_id <= 125:
            desired_total_goals = 4
        else:
            desired_total_goals = 5
    else:
        if level_id <= 24:
            desired_total_goals = 3 if hard_beat else 2
        elif level_id <= 59:
            if breather:
                desired_total_goals = 2
            elif hard_beat or level_id % 3 == 0 or archetype == "mixed":
                desired_total_goals = 3
            else:
                desired_total_goals = 2
        elif level_id <= 119:
            if breather:
                desired_total_goals = 2
            elif hard_beat:
                desired_total_goals = 4
            else:
                desired_total_goals = 3
        else:
            if breather:
                desired_total_goals = 3
            elif hard_beat or level_id % 2 == 0:
                desired_total_goals = 4
            else:
                desired_total_goals = 3

    active_count = len(active_positions)
    budget = int(round(active_count * density))

    # Select which mechanics appear on this level (2-3 mechanics on regular, 2-3 on boss)
    active_mechs = list(mechs)
    if not boss and len(active_mechs) > 2:
        # Always keep the newest mechanic of the tier with high probability
        newest = active_mechs[-1]
        others = active_mechs[:-1]
        pick_count = 2 if (hard_beat or rng.random() < 0.55) else 1
        picked = rng.sample(others, k=min(pick_count, len(others)))
        if rng.random() < 0.80:
            picked.append(newest)
        active_mechs = picked

    counts = {"grass": 0, "crate_1": 0, "crate_2": 0, "vine": 0, "weed": 0, "totem": 0}

    # Place obstacles in order: grass -> totems -> crates -> vines -> weeds
    if "grass" in active_mechs:
        share = 0.55 if len(active_mechs) == 1 else (0.45 if boss else 0.42)
        target = max(8, int(round(budget * share)))
        if boss:
            target = max(14, min(26, target))
        else:
            target = min(22, target)
        pool = inner_positions if rng.random() < 0.7 else active_positions
        counts["grass"] = place_symmetrical(layout, pool, "G", target, rng)

    if "totem" in active_mechs:
        target = max(
            2, min(8 if boss else 6, int(round(budget * (0.20 if boss else 0.16))))
        )
        counts["totem"] = place_symmetrical(layout, inner_positions, "C3", target, rng)

    if "crate_2" in active_mechs:
        share = 0.28 if boss else 0.22
        target = max(4, min(14 if boss else 10, int(round(budget * share))))
        counts["crate_2"] = place_symmetrical(layout, inner_positions, "C2", target, rng)

    if "weed" in active_mechs:
        # Weeds spread if ignored, so keep initial count controlled (4..8, boss 6..10)
        target = rng.choice([6, 8]) if boss else rng.choice([4, 6])
        counts["weed"] = place_symmetrical(layout, inner_positions, "W", target, rng)

    if "crate_1" in active_mechs:
        share = 0.25 if "crate_2" not in active_mechs else 0.16
        target = max(4, min(14 if boss else 12, int(round(budget * share))))
        counts["crate_1"] = place_symmetrical(layout, active_positions, "C1", target, rng)

    if "vine" in active_mechs:
        share = 0.24 if boss else 0.20
        target = max(4, min(12 if boss else 10, int(round(budget * share))))
        counts["vine"] = place_symmetrical(
            layout, inner_positions, "V", target, rng, allow_overlap_grass=True
        )

    # Recount actual layers placed on board for 100% goal accuracy
    actual_grass = 0
    actual_crate = 0
    actual_vine = 0
    actual_weed = 0
    actual_totem = 0
    obstacle_weight = 0.0

    for r in range(grid_size):
        for c in range(grid_size):
            parts = layout[r][c].split("+")
            if "G" in parts:
                actual_grass += 1
                obstacle_weight += 0.45
            if "C1" in parts:
                actual_crate += 1
                obstacle_weight += 0.85
            if "C2" in parts:
                actual_crate += 1
                obstacle_weight += 1.45
            if "C3" in parts:
                actual_totem += 1
                obstacle_weight += 2.10
            if "V" in parts:
                actual_vine += 1
                obstacle_weight += 1.05
            if "W" in parts:
                actual_weed += 1
                obstacle_weight += 1.85

    # Build goals
    goals: List[Dict] = []

    obstacle_goals: List[Dict] = []
    if actual_weed > 0:
        obstacle_goals.append({"type": "obstacle", "id": "weed", "count": actual_weed})
    if actual_totem > 0:
        obstacle_goals.append({"type": "obstacle", "id": "totem", "count": actual_totem})
    if actual_crate > 0:
        obstacle_goals.append({"type": "obstacle", "id": "crate", "count": actual_crate})
    if actual_vine > 0:
        obstacle_goals.append({"type": "overlay", "id": "vine", "count": actual_vine})
    if actual_grass > 0:
        obstacle_goals.append({"type": "floor", "id": "grass", "count": actual_grass})

    if archetype == "gems_only":
        goals = []
    elif archetype == "mixed":
        if desired_total_goals <= 2:
            goals = obstacle_goals[:1]
        elif desired_total_goals == 3:
            max_obs = 1 if rng.random() < 0.45 else 2
            goals = obstacle_goals[:max_obs]
        else:
            goals = obstacle_goals[:2]
    elif archetype == "obstacles_only":
        goals = obstacle_goals[:min(3, desired_total_goals)]
    else:
        max_boss_obs = 2 if desired_total_goals <= 4 else 3
        goals = obstacle_goals[:max_boss_obs]

    gem_slots = min(gem_colors, max(0, desired_total_goals - len(goals)))
    if gem_slots > 0:
        chosen_colors = rng.sample(range(gem_colors), k=gem_slots)
        if boss:
            chapter = level_id // BOSS_INTERVAL
            scale = 1.0 if gem_slots == 1 else (0.82 if gem_slots == 2 else 0.70)
            for idx, col in enumerate(chosen_colors):
                base_gem = max(12, int(round((24 + chapter * 3 - idx * 2) * scale * 1.02)))
                goals.append({"type": "gem", "color": col, "count": base_gem})
        else:
            raw_gem = 13 + (level_id // 24) * 2 + (2 if hard_beat else 0) - (3 if breather else 0)
            if archetype == "gems_only":
                raw_gem += 3
            scale = 1.0 if gem_slots == 1 else (0.85 if gem_slots == 2 else (0.72 if gem_slots == 3 else 0.62))
            for col in chosen_colors:
                gem_target = max(8, min(26, int(round(raw_gem * scale * 1.02))))
                goals.append({"type": "gem", "color": col, "count": gem_target})

    # Calculate moves from obstacle weight + gem targets + pacing modifier
    gem_counts = sorted([g["count"] for g in goals if g["type"] == "gem"], reverse=True)
    gem_weight = sum(c * (0.24 if idx == 0 else 0.14) for idx, c in enumerate(gem_counts))
    raw_moves = int(round((13.5 + obstacle_weight * 0.48 + gem_weight * 0.65) * 0.98))
    min_m, max_m = moves_rng
    if boss:
        moves = max(min_m + 2, min(max_m + 3, raw_moves + 2))
    elif breather:
        moves = max(min_m - 1, min(max_m, raw_moves + 3))
    elif hard_beat:
        moves = max(min_m - 2, min(max_m, raw_moves - 1))
    else:
        moves = max(min_m - 1, min(max_m, raw_moves))

    # Star thresholds scaled smoothly with moves & board complexity
    two_stars = int(round((2200 + moves * 140 + obstacle_weight * 90 + (1200 if boss else 0)) / 100.0)) * 100
    three_stars = int(round((two_stars * 1.55) / 100.0)) * 100

    return {
        "level_id": level_id,
        "biome": biome,
        "is_boss": boss,
        "title": pick_title(level_id, boss, rng, biome),
        "grid_size": [grid_size, grid_size],
        "moves": moves,
        "gem_colors_count": gem_colors,
        "star_thresholds": {
            "two_stars": two_stars,
            "three_stars": three_stars,
        },
        "goals": goals,
        "layout": layout,
    }


def format_level_json(level: Dict) -> str:
    """Format JSON cleanly with compact single-line layout rows."""
    lines: List[str] = [
        "{",
        f'  "level_id": {level["level_id"]},',
        f'  "biome": {level["biome"]},',
        f'  "is_boss": {"true" if level["is_boss"] else "false"},',
        f'  "title": {json.dumps(level["title"], ensure_ascii=False)},',
        f'  "grid_size": [{level["grid_size"][0]}, {level["grid_size"][1]}],',
        f'  "moves": {level["moves"]},',
        f'  "gem_colors_count": {level["gem_colors_count"]},',
        f'  "star_thresholds": {{ "two_stars": {level["star_thresholds"]["two_stars"]}, "three_stars": {level["star_thresholds"]["three_stars"]} }},',
        '  "goals": [',
    ]
    for i, g in enumerate(level["goals"]):
        comma = "," if i < len(level["goals"]) - 1 else ""
        lines.append(f"    {json.dumps(g, ensure_ascii=False)}{comma}")
    lines.append("  ],")
    lines.append('  "layout": [')
    for r_idx, row in enumerate(level["layout"]):
        comma = "," if r_idx < len(level["layout"]) - 1 else ""
        row_str = ", ".join(f'"{cell}"' for cell in row)
        lines.append(f"    [{row_str}]{comma}")
    lines.append("  ]")
    lines.append("}")
    return "\n".join(lines) + "\n"


def render_ascii(level: Dict) -> str:
    tag = " [BOSS]" if level["is_boss"] else ""
    header = (
        f"Level {level['level_id']:03d}{tag} | {level['title']} | "
        f"{level['grid_size'][0]}x{level['grid_size'][1]} | "
        f"moves={level['moves']} | colors={level['gem_colors_count']}"
    )
    goals_str = ", ".join(
        f"gem({g['color']})x{g['count']}" if g["type"] == "gem" else f"{g['id']}x{g['count']}"
        for g in level["goals"]
    )
    grid_lines = [
        " ".join(f"{tok:>3}" if tok != "0" else "  ." for tok in row)
        for row in level["layout"]
    ]
    return "\n".join([header, f"  Goals: {goals_str}", *grid_lines])


def main() -> None:
    parser = argparse.ArgumentParser(description="Generate Match-3 JSON levels for Shuflyadki.")
    parser.add_argument("--biome", type=int, default=1, help="Biome ID (default: 1)")
    parser.add_argument("--seed", type=int, default=202604, help="Random seed (default: 202604)")
    parser.add_argument("--from", dest="start_id", type=int, default=1, help="First level ID (default: 1)")
    parser.add_argument("--to", dest="end_id", type=int, default=200, help="Last level ID (default: 200)")
    parser.add_argument("--only", type=int, default=None, help="Regenerate only this single level ID")
    parser.add_argument("--out-dir", type=Path, default=None, help="Output directory override")
    parser.add_argument("--force-locked", action="store_true", help="Allow overwriting LOCKED_LEVELS")
    parser.add_argument("--dry-run", action="store_true", help="Validate without writing files")
    parser.add_argument("--preview", action="store_true", help="Print ASCII previews of generated levels")
    parser.add_argument("--preview-bosses", action="store_true", help="Print ASCII previews of boss levels only")
    args = parser.parse_args()

    out_dir = args.out_dir or (ROOT_DIR / "data" / "levels" / f"biome_{args.biome}")
    if not args.dry_run:
        out_dir.mkdir(parents=True, exist_ok=True)

    level_ids = [args.only] if args.only is not None else list(range(args.start_id, args.end_id + 1))

    generated = 0
    skipped = 0
    boss_count = 0

    for lid in level_ids:
        if args.biome == 1 and lid in LOCKED_LEVELS and not args.force_locked:
            skipped += 1
            continue
        level = generate_level(lid, args.biome, args.seed)
        if not validate_layout(level["layout"]):
            raise RuntimeError(f"Generated invalid layout for level {lid}")
        if not args.dry_run:
            target_path = out_dir / f"level_{lid:03d}.json"
            target_path.write_text(format_level_json(level), encoding="utf-8", newline="\n")
        generated += 1
        if level["is_boss"]:
            boss_count += 1
        if args.preview or (args.preview_bosses and level["is_boss"]):
            print(render_ascii(level))
            print()

    print(
        f"Done: biome={args.biome}, generated={generated}, skipped_locked={skipped}, "
        f"bosses={boss_count}, out_dir={out_dir}"
    )


if __name__ == "__main__":
    main()
