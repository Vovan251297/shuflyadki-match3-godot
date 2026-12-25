# 03. UI-кит и логотип (`#FF00FF`)

Все элементы этого раздела — вырезные 2D-спрайты для интерфейса (`UiTheme.gd`) в едином **уютном книжном 2D-стиле** с тонким тёпло-коричневым рисованным контуром и мягкой гуашево-акварельной покраской, строго **без 3D-глянца**, **без текста** на кнопках и панелях (кроме логотипа `logo_shuflyatki.png`) и на сплошном хромакее `#FF00FF`.

> **Порядок генерации:** **сначала** сгенерируйте `panel_wood.png` от двух стартовых эталонов, а затем прикрепляйте `panel_wood.png` как единый эталон дерева для пунктов `2`–`5` и `7` (для логотипа `6` в `Ingredients` используйте `menu_tree_cottage.png` + `assets/ui/backgrounds/card_biome_2_jungle.jpg` **без** `panel_wood.png`).

---

## 1. Деревянная 9-patch панель *(генерируется ПЕРВОЙ как база дерева)*

- **Целевые файлы:** `panel_wood.png` *(далее в `assets/ui/panel_wood.png`)*
- **Формат кадра (Aspect Ratio):** `1:1`
- **Референсы (Ingredients в Google Flow):** `assets/ui/backgrounds/card_biome_2_jungle.jpg`, `assets/ui/backgrounds/card_biome_3_winter.jpg`
- **Промпт для копирования:**

```text
Straight-on flat orthographic front view of a square carved warm golden-oak wood UI panel designed for 9-patch stretching, in a cozy hand-drawn 2D storybook illustration style with delicate fine warm dark-brown ink outlines and soft matte gouache-and-watercolor brushwork (strictly NOT plastic 3D render, NOT airbrushed mobile art). Clean wide chamfered wooden outer frame with gentle warm wood-grain lines surrounding a smooth, uniform, uncluttered flat warm honey-oak wood interior surface. Strictly NO text, NO icons, NO flowers, NO rivets, and NO perspective tilt. Isolated on a flat solid pure magenta chroma-key background (#FF00FF), completely uniform #FF00FF background from edge to edge, NO checkerboard pattern, NO transparency grid, NO cast shadow on the background, generous ~15% empty #FF00FF margin around each object.
```

---

## 2. Пергаментная 9-patch панель

- **Целевые файлы:** `panel_parchment.png` *(далее в `assets/ui/panel_parchment.png`)*
- **Формат кадра (Aspect Ratio):** `1:1`
- **Референсы (Ingredients в Google Flow):** `panel_wood.png`, `assets/ui/backgrounds/card_biome_2_jungle.jpg`
- **Промпт для копирования:**

```text
Straight-on flat orthographic front view of a square light cream-ivory parchment UI panel with subtle gently worn paper edges set inside a thin carved warm golden-oak wood border, designed for 9-patch stretching in a cozy hand-drawn 2D storybook illustration style with delicate fine warm dark-brown ink outlines and soft matte gouache-and-watercolor brushwork matching panel_wood.png (strictly NOT plastic 3D render, NOT airbrushed mobile art). Smooth, even, bright warm-ivory parchment center suitable for crisp dark-brown UI text overlay. Strictly NO text, NO letters, NO icons, and NO perspective tilt. Isolated on a flat solid pure magenta chroma-key background (#FF00FF), completely uniform #FF00FF background from edge to edge, NO checkerboard pattern, NO transparency grid, NO cast shadow on the background, generous ~15% empty #FF00FF margin around each object.
```

---

## 3. Зелёная акцентная кнопка (без текста)

- **Целевые файлы:** `btn_green.png` *(далее в `assets/ui/btn_green.png`)*
- **Формат кадра (Aspect Ratio):** `16:9`
- **Референсы (Ingredients в Google Flow):** `panel_wood.png`, `assets/ui/backgrounds/card_biome_2_jungle.jpg`
- **Промпт для копирования:**

```text
Straight-on flat front view of a wide rounded rectangular casual game UI button featuring a vibrant lively satin-enamel emerald-green painted center inset within a warm carved golden-oak wooden border frame, in a cozy hand-drawn 2D storybook illustration style with delicate fine warm dark-brown ink outlines and soft matte gouache-and-watercolor brushwork matching panel_wood.png (strictly NOT plastic 3D render, NOT airbrushed mobile art). Keep the emerald-green center rich, inviting, softly highlighted along the top edge, and completely blank with NO text, NO letters, NO icons, NO leaves, and NO symbols. Isolated on a flat solid pure magenta chroma-key background (#FF00FF), completely uniform #FF00FF background from edge to edge, NO checkerboard pattern, NO transparency grid, NO cast shadow on the background, generous ~15% empty #FF00FF margin around each object.
```

---

## 4. Кремово-пергаментная кнопка (без текста)

- **Целевые файлы:** `btn_cream.png` *(далее в `assets/ui/btn_cream.png`)*
- **Формат кадра (Aspect Ratio):** `16:9`
- **Референсы (Ingredients в Google Flow):** `panel_wood.png`, `assets/ui/backgrounds/card_biome_2_jungle.jpg`
- **Промпт для копирования:**

```text
Straight-on flat front view of a wide rounded rectangular casual game UI button featuring a smooth warm cream-parchment painted center inset within a warm carved golden-oak wooden border frame, in a cozy hand-drawn 2D storybook illustration style with delicate fine warm dark-brown ink outlines and soft matte gouache-and-watercolor brushwork matching panel_wood.png (strictly NOT plastic 3D render, NOT airbrushed mobile art). Strictly blank warm cream-ivory center with subtle soft top-edge highlight, NO text, NO letters, NO icons, and NO symbols. Isolated on a flat solid pure magenta chroma-key background (#FF00FF), completely uniform #FF00FF background from edge to edge, NO checkerboard pattern, NO transparency grid, NO cast shadow on the background, generous ~15% empty #FF00FF margin around each object.
```

---

## 5. Универсальный деревянный восьмиугольник-кнопка

- **Целевые файлы:** `btn_octagon.png` *(далее в `assets/ui/btn_octagon.png`)*
- **Формат кадра (Aspect Ratio):** `1:1`
- **Референсы (Ingredients в Google Flow):** `panel_wood.png`, `assets/ui/backgrounds/card_biome_2_jungle.jpg`
- **Промпт для копирования:**

```text
Straight-on flat orthographic front view of a regular octagonal casual game UI button with a warm carved beveled golden-oak wood outer rim and a smooth, clean warm cream-parchment inner face, in a cozy hand-drawn 2D storybook illustration style with delicate fine warm dark-brown ink outlines and soft matte gouache-and-watercolor brushwork matching panel_wood.png (strictly NOT plastic 3D render, NOT airbrushed mobile art). Universal biome-neutral silhouette: strictly NO daisies, NO flowers, NO leaves, NO icons, NO arrows, NO pause bars, and NO text inside or around the octagon. Isolated on a flat solid pure magenta chroma-key background (#FF00FF), completely uniform #FF00FF background from edge to edge, NO checkerboard pattern, NO transparency grid, NO cast shadow on the background, generous ~15% empty #FF00FF margin around each object.
```

---

## 6. Логотип «Шуфлятки» *(выбрать 1 из 3 вариантов)*

- **Целевые файлы:** `logo_shuflyatki.png` *(далее в `assets/ui/logo_shuflyatki.png`)*
- **Формат кадра (Aspect Ratio):** строго `16:9` *(не `1:1`!)*
- **Референсы (Ingredients в Google Flow):** `menu_tree_cottage.png`, `assets/ui/backgrounds/card_biome_2_jungle.jpg` *(**НЕ** прикреплять `panel_wood.png`, чтобы Flow не превращал логотип в огромную пустую деревянную доску)*

### Вариант 6А. Узкая резная вывеска с приоткрытой шуфляткой и самоцветами

```text
Wide horizontal fairytale casual game title logo (16:9) in a cozy hand-drawn 2D storybook illustration style with delicate fine warm dark-brown ink outlines and soft matte gouache-and-watercolor brushwork matching menu_tree_cottage.png and card_biome_2_jungle.jpg (strictly NOT plastic 3D render, NOT airbrushed mobile art). Large, chunky, playful bouncy hand-lettered Cyrillic title reading "Шуфлятки" set along a gentle upward arch in warm cream-gold painted wood letters with deep chocolate-brown carved 2D drop-extrusion, hugging a slim contoured oak ribbon-plaque with NO empty wooden space above or below the letters. Centered directly beneath the middle letters, a cute miniature slightly-open wooden drawer ("shuflyatka") with a tiny brass pull handle peeks out, brimming with colorful hand-painted gems (emerald, ruby, golden star), accented on the sides with delicate ivy leaves and two tiny meadow daisies. Keep every Cyrillic letter bold, joyful, and accurately spelled ("Шуфлятки"), strictly NO stiff computer serif font and NO tall oval shield. Isolated on a flat solid pure magenta chroma-key background (#FF00FF), completely uniform #FF00FF background from edge to edge, NO checkerboard pattern, NO transparency grid, NO cast shadow on the background, generous ~15% empty #FF00FF margin around the entire logo.
```

### Вариант 6Б. Изогнутая пергаментная лента-свиток на дубовой ветке с фонариком

```text
Wide horizontal fairytale casual game title logo (16:9) in a cozy hand-drawn 2D storybook illustration style with delicate fine warm dark-brown ink outlines and soft matte gouache-and-watercolor brushwork matching menu_tree_cottage.png and card_biome_2_jungle.jpg (strictly NOT plastic 3D render, NOT airbrushed mobile art). A graceful curved warm cream-parchment scroll ribbon banner suspended from a living gnarled golden-oak tree branch with fresh green oak leaves, two tiny acorns, and a miniature glowing warm amber lantern hanging on one end. Across the parchment ribbon, expressive bouncy hand-drawn fairytale Cyrillic lettering reads "Шуфлятки" in rich warm honey-amber and berry-gold gouache with crisp dark-brown ink outlines and subtle warm shadow, filling the ribbon snugly from left to right. Keep every Cyrillic letter lively, charming, and accurately spelled ("Шуфлятки"), strictly NO stiff Times serif font and NO bulky empty wooden board. Isolated on a flat solid pure magenta chroma-key background (#FF00FF), completely uniform #FF00FF background from edge to edge, NO checkerboard pattern, NO transparency grid, NO cast shadow on the background, generous ~15% empty #FF00FF margin around the entire logo.
```

### Вариант 6В. Крупные объёмные сказочные буквы без фонового щита (чистый леттеринг)

```text
Wide horizontal standalone hand-lettered fairytale game title logo (16:9) with NO background board or shield, in a cozy hand-drawn 2D storybook illustration style with delicate fine warm dark-brown ink outlines and soft matte gouache-and-watercolor brushwork matching menu_tree_cottage.png and card_biome_2_jungle.jpg (strictly NOT plastic 3D render, NOT airbrushed mobile art). Thick, chunky, joyful playful Cyrillic letters reading "Шуфлятки" arranged in a lively gentle arc, crafted as carved warm honey-oak and cream-gold storybook letters united by a single clean dark-walnut 2D outline silhouette sticker border. A tiny whimsical half-open wooden drawer with a brass handle and a peeking emerald gem is tucked playfully under the tail of the lettering, with a small sprig of green leaves and a single white daisy sprouting on top of the first letter "Ш". Keep every Cyrillic letter expressive, legible, and accurately spelled ("Шуфлятки"), strictly NO stiff straight serif font and NO large wooden plaque behind the word. Isolated on a flat solid pure magenta chroma-key background (#FF00FF), completely uniform #FF00FF background from edge to edge, NO checkerboard pattern, NO transparency grid, NO cast shadow on the background, generous ~15% empty #FF00FF margin around the entire logo.
```

---

## 7. Набор 7 UI-иконок (сетка 3×3)

- **Целевые файлы:** `sheet_ui_icons.png` -> Python-скрипт нарежет сетку `3×3` в `icon_star_full.png`, `icon_star_empty.png`, `icon_lock.png`, `icon_silver.png`, `icon_hammer.png`, `icon_glove.png`, `icon_meadow.png` *(последние 2 ячейки нижнего ряда — пустой `#FF00FF`)*
- **Формат кадра (Aspect Ratio):** `1:1`
- **Референсы (Ingredients в Google Flow):** `panel_wood.png`, `card_biome_1_meadows.png`, `assets/ui/backgrounds/card_biome_2_jungle.jpg`
- **Промпт для копирования:**

```text
Cleanly aligned 3x3 sprite sheet grid of 7 juicy hand-drawn 2D storybook UI icons in straight-on front view, separated by wide empty #FF00FF gutters between every row and column, in a cozy hand-drawn 2D storybook illustration style with delicate fine warm dark-brown ink outlines and soft matte gouache-and-watercolor brushwork matching panel_wood.png and card_biome_1_meadows.png (strictly NOT plastic 3D render, NOT airbrushed mobile art). Exact 3x3 placement left-to-right, top-to-bottom:
Row 1 Left: plump warm golden-yellow five-pointed star with delicate ink outline and painted gouache highlights.
Row 1 Center: recessed warm brown-gray wooden-stone empty five-pointed star socket.
Row 1 Right: chunky golden-brass and dark oak padlock.
Row 2 Left: hand-painted shiny silver coin with a tiny embossed oak-leaf emblem, no digits.
Row 2 Center: sturdy cute wooden-and-steel carpenter booster hammer angled slightly.
Row 2 Right: cozy warm tan-leather and cloth gardener swap glove.
Row 3 Left: miniature cozy fairytale tree-cottage resting on a small tuft of sunlit green meadow grass.
Row 3 Center and Row 3 Right: completely empty #FF00FF space.
Strictly NO numbers, NO text, NO grid lines, and NO cell borders. Isolated on a flat solid pure magenta chroma-key background (#FF00FF), completely uniform #FF00FF background from edge to edge, NO checkerboard pattern, NO transparency grid, NO cast shadow on the background, generous ~15% empty #FF00FF margin around each object.
```
