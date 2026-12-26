# 05. Детали модульной доски и препятствий «Лугов» (`#FF00FF`)

Все элементы этого раздела — модульные строительные блоки доски и препятствий биома 1 «Луга» в строгом виде спереди (`flat straight-on front view`), в едином **уютном книжном 2D-стиле** с тонким тёпло-коричневым рисованным контуром и мягкой гуашево-акварельной покраской (`panel_wood.png`, `panel_parchment.png`, `menu_tree_cottage.png`, `assets/ui/backgrounds/card_biome_2_jungle.jpg`), на сплошном пурпурном хромакее `#FF00FF` и строго **без 3D-глянца**.

---

## 1. Светлая и тёмная плитки шахматки (2 объекта в ряд)

- **Целевые файлы:** `sheet_meadows_tiles.png` -> Python-скрипт нарежет в `meadows_tile_light.png` (левая светлая плитка) и `meadows_tile_dark.png` (правая чуть более тёмная песочная плитка)
- **Формат кадра (Aspect Ratio):** `16:9`
- **Референсы (Ingredients в Google Flow):** `panel_parchment.png`, `panel_wood.png`
- **Промпт для копирования:**

```text
Cleanly aligned 2-column horizontal sprite sheet containing 2 equal-size flat square 1:1 checkerboard game board tiles side by side in strict straight-on orthographic front view, separated by a wide empty #FF00FF gap, in a cozy hand-drawn 2D storybook illustration style with delicate fine warm dark-brown ink outlines and soft matte gouache-and-watercolor brushwork matching panel_parchment.png and panel_wood.png (strictly NOT plastic 3D render, NOT airbrushed mobile art):
Left tile: warm cream-beige smooth hand-painted stone-wood square tile with a gentle subtle beveled edge.
Right tile: slightly darker warm light-sand hand-painted stone-wood square tile with the exact same subtle beveled edge.
Keep both tile surfaces calm, matte, and low-contrast so colorful gems placed on top stay crisp and readable. Strictly NO grid lines, NO gems, NO numbers, and NO borders between cells. Isolated on a flat solid pure magenta chroma-key background (#FF00FF), completely uniform #FF00FF background from edge to edge, NO checkerboard pattern, NO transparency grid, NO cast shadow on the background, generous ~15% empty #FF00FF margin around each object.
```

---

## 2. Модульная рамка доски и ручка шуфлядки (сетка 2×2)

- **Целевые файлы:** `sheet_meadows_board_frame.png` -> Python-скрипт нарежет сетку `2×2` в `meadows_frame_straight.png`, `meadows_frame_corner_outer.png`, `meadows_frame_corner_inner.png`, `meadows_drawer_handle.png`
- **Формат кадра (Aspect Ratio):** `1:1`
- **Референсы (Ingredients в Google Flow):** `panel_wood.png`, `assets/ui/backgrounds/card_biome_2_jungle.jpg`
- **Промпт для копирования:**

```text
Cleanly aligned 2x2 sprite sheet grid of 4 modular oak-wood game board frame pieces in strict straight-on orthographic front view, in a cozy hand-drawn 2D storybook illustration style with delicate fine warm dark-brown ink outlines and soft matte gouache-and-watercolor brushwork matching panel_wood.png and card_biome_2_jungle.jpg (strictly NOT plastic 3D render, NOT airbrushed mobile art), separated by wide empty #FF00FF gutters:
Top Left: seamless straight horizontal tileable segment of a chamfered warm golden-oak wood border rail with subtle ink wood-grain lines.
Top Right: outer rounded 90-degree top-left corner piece of the exact same warm oak wood border rail.
Bottom Left: inner cutout 90-degree corner piece of the exact same warm oak wood border rail for board holes and notches.
Bottom Right: carved warm oak-wood and brushed brass pull-out drawer handle ("shuflyadka" pull) for the bottom edge of the wooden board.
Strictly NO leaves, NO flowers, NO text, and NO grid lines. Isolated on a flat solid pure magenta chroma-key background (#FF00FF), completely uniform #FF00FF background from edge to edge, NO checkerboard pattern, NO transparency grid, NO cast shadow on the background, generous ~15% empty #FF00FF margin around each object.
```

---

## 3. Газон и деревянные ящики 1–2 HP (сетка 2×2)

- **Целевые файлы:** `sheet_obstacles_crates_and_grass.png` -> Python-скрипт нарежет сетку `2×2` в `meadows_grass.png`, `meadows_crate_1.png`, `meadows_crate_2_full.png`, `meadows_crate_2_cracked.png`
- **Формат кадра (Aspect Ratio):** `1:1`
- **Референсы (Ingredients в Google Flow):** `panel_wood.png`, `assets/ui/backgrounds/card_biome_2_jungle.jpg`
- **Промпт для копирования:**

```text
Cleanly aligned 2x2 sprite sheet grid of 4 Match-3 meadow board obstacle tiles in strict straight-on front view, in a cozy hand-drawn 2D storybook illustration style with delicate fine warm dark-brown ink outlines and soft matte gouache-and-watercolor brushwork matching panel_wood.png and card_biome_2_jungle.jpg (strictly NOT plastic 3D render, NOT airbrushed mobile art), separated by wide empty #FF00FF gutters:
Top Left: cozy square carpet patch of thick lush green clover and soft grass blades forming a neat flat tile underlay.
Top Right: light warm wooden crate box (1 HP) with neat plank seams, fine ink outlines, and chamfered wood corners, straight-on front view.
Bottom Left: sturdy reinforced wooden crate bound tightly in a cross-pattern with thick twisted hemp rope (2 HP), straight-on front view.
Bottom Right: the exact same reinforced wooden crate after 1 hit, showing snapped frayed rope ends and cracked splintered wood planks.
Strictly NO text, NO numbers, and NO grid lines. Isolated on a flat solid pure magenta chroma-key background (#FF00FF), completely uniform #FF00FF background from edge to edge, NO checkerboard pattern, NO transparency grid, NO cast shadow on the background, generous ~15% empty #FF00FF margin around each object.
```

---

## 4. Садовая лоза с пустой серединой и сорняк (2 объекта в ряд)

- **Целевые файлы:** `sheet_obstacles_vine_and_weed.png` -> Python-скрипт нарежет в `meadows_vine.png` (левый — рамка лозы с пустым окном `#FF00FF` в центре) и `meadows_weed.png` (правый — колючий сорняк)
- **Формат кадра (Aspect Ratio):** `16:9`
- **Референсы (Ingredients в Google Flow):** `assets/ui/backgrounds/card_biome_2_jungle.jpg`, `menu_tree_cottage.png`
- **Промпт для копирования:**

```text
Cleanly aligned 2-column horizontal sprite sheet containing 2 distinct meadow plant obstacles side by side in strict straight-on front view, in a cozy hand-drawn 2D storybook illustration style with delicate fine warm dark-brown ink outlines and soft matte gouache-and-watercolor brushwork matching card_biome_2_jungle.jpg and menu_tree_cottage.png (strictly NOT plastic 3D render, NOT airbrushed mobile art), separated by a wide empty #FF00FF gutter:
Left: square woven frame of green garden vines and small leaves arranged strictly around the outer perimeter of the square tile, with an empty hollow rounded-square center opening filled with the exact same flat solid pure magenta #FF00FF color so a trapped gem stays visible inside.
Right: mischievous spiky tuft of prickly dark-olive green weeds with wild dandelion buds clearly distinct in silhouette from peaceful clover grass.
Strictly NO gems inside the vine, NO text, and NO grid lines. Isolated on a flat solid pure magenta chroma-key background (#FF00FF), completely uniform #FF00FF background from edge to edge, NO checkerboard pattern, NO transparency grid, NO cast shadow on the background, generous ~15% empty #FF00FF margin around each object.
```
