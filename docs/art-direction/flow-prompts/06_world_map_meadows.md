# 06. Конструктор вертикальной карты уровней «Лугов» (1–25)

Вертикальная карта уровней `1–25` собирается как модульный конструктор из бескрайнего неба, парящих островков с песчаной тропинкой, деревянных верёвочных мостиков и пустых камней-узлов в едином **уютном книжном 2D-стиле** с тонким тёпло-коричневым рисованным контуром и мягкой гуашево-акварельной покраской (строго без 3D-глянца):
- Промпт № 1 (`bg_worldmap_meadows_sky.png`) — **сплошной фон `9:16` без `#FF00FF`** и без островов/мостиков.
- Промпты № 2 и № 3 (`sheet_map_*`) — **вырезные спрайты на сплошном `#FF00FF`**, строго без цифр, звёзд и замков (Godot рисует их поверх).

---

## 1. Бескрайнее небо для скролла карты (сплошной фон)

- **Целевые файлы:** `bg_worldmap_meadows_sky.png`
- **Формат кадра (Aspect Ratio):** `9:16`
- **Референсы (Ingredients в Google Flow):** `card_biome_1_meadows.png`, `assets/ui/backgrounds/card_biome_3_winter.jpg`
- **Промпт для копирования:**

```text
Endless vertical-scrolling fairytale sky background for a meadow world map in the exact cozy hand-drawn 2D storybook illustration style with delicate fine warm dark-brown ink outlines and soft matte gouache-and-watercolor brushwork matching card_biome_1_meadows.png and card_biome_3_winter.jpg (strictly NOT plastic 3D render, NOT airbrushed mobile art). Clear luminous sunny sky-blue expanse with dreamy fluffy cream-white clouds drifting gently across the sky with delicate ink-outlined edges, balanced top-to-bottom atmosphere suitable for seamless vertical scrolling. Strictly NO floating islands, NO wooden bridges, NO footpaths, NO level stone buttons, NO stars, NO UI elements, and NO text.
```

---

## 2. Парящие острова и деревянный мостик (лист на `#FF00FF`)

- **Целевые файлы:** `sheet_map_islands_and_bridge.png` -> Python-скрипт нарежет в `map_island_meadows_1.png`, `map_island_meadows_2.png`, `map_bridge_wood.png`
- **Формат кадра (Aspect Ratio):** `1:1`
- **Референсы (Ingredients в Google Flow):** `card_biome_1_meadows.png`, `assets/ui/backgrounds/card_biome_2_jungle.jpg`, `panel_wood.png`
- **Промпт для копирования:**

```text
Cleanly aligned 2x2 sprite sheet containing 3 large separate world-map construction props in a cozy top-front 3/4 isometric hand-drawn 2D storybook illustration style with delicate fine warm dark-brown ink outlines and soft matte gouache-and-watercolor brushwork matching card_biome_1_meadows.png, card_biome_2_jungle.jpg, and panel_wood.png (strictly NOT plastic 3D render, NOT airbrushed mobile art), separated by wide empty #FF00FF gutters:
Top Left: floating rocky lush green meadow island with chunky warm-gray underside cliff stones, a winding warm sandy footpath curving across the grass, one fluffy sunlit oak tree, and tiny white daisies; strictly NO level stone buttons, NO numbers, and NO bridges.
Bottom Left: second floating rocky lush green meadow island with a differently curved winding sandy footpath, cozy leafy bushes, and smooth pebbles; strictly NO level stone buttons, NO numbers, and NO bridges.
Bottom Right: isolated wooden plank and hemp-rope suspension bridge with carved warm oak posts in the exact same top-front 3/4 isometric storybook view.
Top Right: completely empty #FF00FF space.
Strictly NO stars, NO UI, NO numbers, NO grid lines, and NO text. Isolated on a flat solid pure magenta chroma-key background (#FF00FF), completely uniform #FF00FF background from edge to edge, NO checkerboard pattern, NO transparency grid, NO cast shadow on the background, generous ~15% empty #FF00FF margin around each object.
```

---

## 3. Три пустых камня-кнопки уровней (3 объекта в ряд)

- **Целевые файлы:** `sheet_map_level_nodes.png` -> Python-скрипт нарежет в `map_node_done.png` (левый пройденный), `map_node_current.png` (центральный текущий), `map_node_locked.png` (правый закрытый)
- **Формат кадра (Aspect Ratio):** `16:9`
- **Референсы (Ingredients в Google Flow):** `panel_wood.png`, `panel_parchment.png`, `card_biome_1_meadows.png`
- **Промпт для копирования:**

```text
Cleanly aligned 3-column horizontal sprite sheet showing 3 equal-sized smooth carved level-marker stone buttons side by side left-to-right in top-front 3/4 storybook view, in a cozy hand-drawn 2D storybook illustration style with delicate fine warm dark-brown ink outlines and soft matte gouache-and-watercolor brushwork matching panel_wood.png, panel_parchment.png, and card_biome_1_meadows.png (strictly NOT plastic 3D render, NOT airbrushed mobile art), separated by wide empty #FF00FF gutters:
Left: warm light-sand carved stone marker button with a neat chamfered rim (completed level state).
Center: vibrant emerald-green sunlit stone marker button encircled by a warm golden-amber rim (current active level state).
Right: matte cool slate-gray weathered stone marker button (locked level state).
All 3 stone faces MUST be completely blank on the front: strictly NO digits, NO numbers, NO stars, and NO padlock icons. Isolated on a flat solid pure magenta chroma-key background (#FF00FF), completely uniform #FF00FF background from edge to edge, NO checkerboard pattern, NO transparency grid, NO cast shadow on the background, generous ~15% empty #FF00FF margin around each object.
```
