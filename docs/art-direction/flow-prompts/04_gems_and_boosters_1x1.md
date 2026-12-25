# 04. Цветные природные камешки и бустеры (1:1)

Формат **`1:1`**, строго вид спереди/сверху (`flat straight-on top-down view`), в едином **уютном книжном 2D-стиле** с чётким тонким тёпло-коричневым контуром и мягкой матовой гуашево-акварельной покраской (`menu_tree_cottage.png`, `assets/ui/backgrounds/card_biome_2_jungle.jpg`). Фишки — это **матовые природные цветные камешки (галька) разной формы** с лёгкими неровностями, потёртостями, мелкими сколами и каменными крапинками — строго **без** ювелирной огранки, прозрачности и стеклянного блеска.

> **Критичное правило для фиолетового камешка:** первые 5 цветов генерируются единым листом на пурпурном `#FF00FF`, а **`gem_4_purple_diamond.png` генерируется ОТДЕЛЬНО на ярко-зелёном хромакее `#00FF00`**, чтобы фиолетовые оттенки камня не сливались с фоном при автоматическом вырезании альфы.

---

## 1. Пять цветных природных камешков (сетка 3×2, 6-й слот пустой)

- **Целевые файлы:** `sheet_gems_5_colors.png` -> Python-скрипт нарежет сетку `3×2` в `gem_0_red_circle.png`, `gem_1_blue_stone.png`, `gem_2_yellow_hex.png`, `gem_3_green_tri.png`, `gem_5_orange_square.png` *(в `assets/gems/`; 6-я ячейка справа внизу — пустой `#FF00FF`)*
- **Формат кадра (Aspect Ratio):** `1:1`
- **Референсы (Ingredients в Google Flow):** `menu_tree_cottage.png`, `assets/ui/backgrounds/card_biome_2_jungle.jpg` *(**без** `panel_wood.png`, чтобы не рисовалась квадратная деревянная рамка)*
- **Промпт для копирования:**

```text
Cleanly aligned 3-column by 2-row sprite sheet grid of 5 colorful opaque natural river pebbles and weathered tumbled stones in different distinct shapes for a Match-3 game, strict flat straight-on top-down view, in a cozy hand-drawn 2D storybook illustration style with delicate fine warm dark-brown ink outlines and soft matte gouache-and-watercolor brushwork matching menu_tree_cottage.png and card_biome_2_jungle.jpg, separated by wide empty #FF00FF gutters between every stone. Every piece MUST look like a real tactile matte mineral stone found in nature — opaque earthy-yet-vibrant painted stone surface with subtle organic contour irregularities, tiny worn edge nicks, delicate mineral speckles, and soft chalky stone wear (strictly NOT faceted jewelry, NOT translucent crystals, NO cut jewel facet lines, NO metal rims, NO star sparkles, NOT plastic 3D render):
Top Row Left: plump roundish coral-red smooth river pebble with gently uneven natural stone contour, tiny weathered scuffs, and fine mineral speckles.
Top Row Center: broad chunky five-sided (rounded pentagon) cobalt-blue creek stone filling a 1:1 square footprint, with softly worn blunted corners, subtle stone grain, and tiny pale mineral flecks (strictly NOT a narrow teardrop).
Top Row Right: chunky six-sided (rounded hexagon) sunny ochre-yellow weathered sandstone pebble with softly chipped organic edges and warm sandy speckles.
Bottom Row Left: plump rounded-triangle meadow-green river stone with a wide sturdy base, soft blunt corners, and natural mossy-jade stone mottling.
Bottom Row Center: chunky rounded-square terracotta-orange flat cobblestone with gently worn uneven edges, a tiny natural corner nick, and warm mineral texture.
Bottom Row Right: completely empty #FF00FF space (leave this 6th slot blank).
Strictly NO faceted diamonds, NO glassy gloss, NO purple stone, NO wooden frame around the sheet, NO grid lines, and NO text. Isolated on a flat solid pure magenta chroma-key background (#FF00FF), completely uniform #FF00FF background from edge to edge, NO checkerboard pattern, NO transparency grid, NO cast shadow on the background, generous ~15% empty #FF00FF margin around each object.
```

---

## 2. Фиолетовый природный камушек-ромб (хромакей `#00FF00`!)

- **Целевые файлы:** `gem_4_purple_diamond.png` *(далее в `assets/gems/gem_4_purple_diamond.png`)*
- **Формат кадра (Aspect Ratio):** `1:1`
- **Референсы (Ingredients в Google Flow):** только `sheet_gems_5_colors.png`
- **Промпт для копирования:**

```text
Single colorful opaque natural tumbled stone for a Match-3 game in strict flat straight-on top-down view, in the exact cozy hand-drawn 2D storybook illustration style of sheet_gems_5_colors.png with delicate fine deep-plum-brown ink outlines and soft matte gouache-and-watercolor brushwork: a plump wide rounded-rhombus (lozenge-shaped) rich plum-purple weathered creek stone filling a 1:1 square footprint, featuring an opaque matte mineral surface, gently uneven organic stone edges, two tiny worn edge nicks, subtle pale-lilac mineral speckles, and soft chalky stone wear (strictly NOT a faceted crystal, NOT translucent amethyst jewelry, NO cut jewel facet lines, NO glossy shine, NO star sparkles, NOT plastic 3D render). Isolated on a flat solid pure bright green chroma-key background (#00FF00), completely uniform #00FF00 background from edge to edge, NO checkerboard pattern, NO transparency grid, NO wooden frame, NO cast shadow on the background, generous ~15% empty #00FF00 margin.
```

---

## 3. Четыре бустера на поле: шмели, бомба и каменный мультишар (сетка 2×2)

- **Целевые файлы:** `sheet_boosters_meadows.png` -> Python-скрипт нарежет сетку `2×2` в `booster_rocket_h.png` *(горизонтальный шмель)*, `booster_rocket_v.png` *(вертикальный шмель)*, `booster_bomb.png`, `booster_multiball.png` *(в `assets/gems/`)*
- **Заметка для анимации в Godot (`BoardView.gd`, этап `3.3`):** при активации линейного бустера шмель взлетает к ближайшему краю своей строки/столбца и пролетает всю полосу насквозь в одном направлении от начала до конца, последовательно сбивая фишки.
- **Формат кадра (Aspect Ratio):** `1:1`
- **Референсы (Ingredients в Google Flow):** `sheet_gems_5_colors.png`, `assets/ui/backgrounds/card_biome_2_jungle.jpg` *(**без** `panel_wood.png`!)*
- **Промпт для копирования:**

```text
Cleanly aligned 2x2 sprite sheet grid of 4 high-contrast Match-3 power-up boosters in strict flat straight-on top-down view, in a cozy hand-drawn 2D storybook illustration style with delicate fine warm dark-brown ink outlines and rich matte gouache-and-watercolor brushwork matching sheet_gems_5_colors.png and card_biome_2_jungle.jpg (strictly NOT plastic 3D render, NOT airbrushed CGI), separated by wide empty #FF00FF gutters:
Top Left: ONE single large plump fuzzy fairytale bumblebee in strict top-down view facing straight RIGHT (horizontal axis), with bold high-contrast sunny golden-yellow and velvety charcoal-black stripes on its round fluffy body, cute head with two short antennae pointing right, and spread solid opaque pale sky-blue and cream-white painted wings with delicate ink vein lines (strictly opaque light wings, NO pink or magenta tint on the wings).
Top Right: the EXACT SAME single large plump fuzzy fairytale bumblebee in strict top-down view facing straight UP (vertical axis), with the same bold golden-yellow and charcoal-black stripes, short antennae pointing up, and solid opaque pale sky-blue and cream-white painted wings.
Bottom Left: plump round dark slate-black cast-iron fairytale bomb with a warm golden-brass and crimson band around the middle and a bright vivid yellow-orange spark burst burning on a short top fuse.
Bottom Right: round spherical mosaic stone multiball orb crafted in the exact matte weathered river-pebble texture of sheet_gems_5_colors.png, composed of 6 fitted colorful matte stone segments (coral-red, cobalt-blue, ochre-yellow, meadow-green, terracotta-orange, plum-purple) with tiny natural mineral speckles, joined by luminous warm golden-cream seams (strictly NO bees on the orb, NO honeycomb pot, NO faceted crystals).
Strictly NO rockets, NO wooden frame around the sheet, NO grid lines, NO labels, and NO text. Isolated on a flat solid pure magenta chroma-key background (#FF00FF), completely uniform #FF00FF background from edge to edge, NO checkerboard pattern, NO transparency grid, NO cast shadow on the background, generous ~15% empty #FF00FF margin around each object.
```
