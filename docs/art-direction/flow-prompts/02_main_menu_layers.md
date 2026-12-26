# 02. Живые слои Главного меню (`#FF00FF`)

Все спрайты этого раздела выполняются в едином **уютном книжном 2D-стиле** с тонким тёпло-коричневым рисованным контуром и мягкой гуашево-акварельной покраской (`assets/ui/backgrounds/card_biome_2_jungle.jpg`, `assets/ui/backgrounds/card_biome_3_winter.jpg`, `bg_menu_base.png`), строго на сплошном `#FF00FF` и **без 3D-глянца**.

> **Примечание по сборке:** отдельный слой `menu_drawer_front` **не нужен**. Открытый деревянный ящик-шувлядка рисуется сразу в изометрии 3/4 как часть `menu_tree_cottage.png`, а в Godot выпрыгивающие живые фишки будут отсекаться по переднему бортику ящика.

---

## 1. Дерево с домиком и пустым ящиком-шувлядкой

- **Целевые файлы:** `menu_tree_cottage.png`
- **Формат кадра (Aspect Ratio):** `3:4`
- **Референсы (Ingredients в Google Flow):** `assets/ui/backgrounds/card_biome_2_jungle.jpg`, `bg_menu_base.png`
- **Промпт для копирования:**

```text
Zoomed-out full-silhouette cozy hand-drawn 2D storybook illustration sprite showing the ENTIRE compact fairytale oak tree completely inside the frame from the rounded top of its leafy crown down to all roots and the open drawer, rendered with delicate fine warm dark-brown ink outlines and soft matte gouache-and-watercolor brushwork (strictly NOT plastic 3D render, NOT airbrushed mobile art): a charming compact fairytale oak tree with rich textured warm brown bark, a rounded lush emerald-green leafy canopy, creeping ivy vines along the trunk, a cozy tiny timber-and-stone cottage nestled on a carved wooden shelf among the branches with glowing warm amber windows, small hanging lanterns, and a gentle curl of white smoke rising from a stone chimney, plus an empty open wooden pull-out drawer built into the lower tree trunk opening in a clean 3/4 isometric angle slightly down and to the right (toward the screen center) with a thick beveled front wooden rim and a warm brass pull handle. The interior of the open wooden drawer MUST be completely empty so live game gems can fly into it in-engine. Strictly NO cropped canopy, NO leaves, branches, roots, or drawer corners touching or cut off by the top, bottom, left, or right image borders — the entire tree silhouette MUST float completely inside a wide continuous ~15% border of flat solid pure magenta (#FF00FF) on all four sides. Crisp clean outer silhouette with NO white halo, NO ground grass patch, isolated on a flat solid pure magenta chroma-key background (#FF00FF), completely uniform #FF00FF background from edge to edge, NO checkerboard pattern, NO transparency grid, NO cast shadow on the background, generous ~15% empty #FF00FF margin around each object.
```

---

## 2. Пушистая овечка

- **Целевые файлы:** `menu_sheep.png`
- **Формат кадра (Aspect Ratio):** `1:1`
- **Референсы (Ingredients в Google Flow):** `assets/ui/backgrounds/card_biome_2_jungle.jpg`, `bg_menu_base.png`
- **Промпт для копирования:**

```text
Cozy hand-drawn 2D storybook illustration character sprite with delicate fine warm dark-brown ink outlines and soft matte gouache-and-watercolor brushwork (strictly NOT plastic 3D render, NOT airbrushed mobile art): an adorable chubby fluffy cream-white woolly sheep standing in a cute 3/4 pose facing left, with cloud-like scalloped cream wool curls, soft warm beige face and floppy ears, tiny dark brown hooves, large gentle expressive eyes, and a friendly warm smile. Crisp clean outer silhouette with NO grass blades under the hooves and NO ground shadow, isolated on a flat solid pure magenta chroma-key background (#FF00FF), completely uniform #FF00FF background from edge to edge, NO checkerboard pattern, NO transparency grid, NO cast shadow on the background, generous ~15% empty #FF00FF margin around each object.
```

---

## 3. Два облака-«барашка» (лист для нарезки)

- **Целевые файлы:** `sheet_menu_clouds.png` -> Python-скрипт нарежет в `menu_cloud_1.png` (верхнее крупное облако) и `menu_cloud_2.png` (нижнее малое облако)
- **Формат кадра (Aspect Ratio):** `16:9`
- **Референсы (Ingredients в Google Flow):** `bg_menu_base.png`, `assets/ui/backgrounds/card_biome_3_winter.jpg`
- **Промпт для копирования:**

```text
Cozy hand-drawn 2D storybook illustration sprite sheet with delicate fine warm dark-brown ink outlines and soft matte gouache-and-watercolor brushwork (strictly NOT plastic 3D render, NOT airbrushed mobile art), containing exactly 2 puffy sunlit cream-white clouds stacked vertically with a wide empty #FF00FF band of at least 20% canvas height separating them: on top, one large billowing fluffy rounded cloud with soft warm cream highlights and pale sky-blue underside shading; below it, one smaller playful puffy cloud in the exact same style. Both clouds must have crisp, well-defined painted ink-outlined edges and NO soft hazy mist fading into the background. Isolated on a flat solid pure magenta chroma-key background (#FF00FF), completely uniform #FF00FF background from edge to edge, NO checkerboard pattern, NO transparency grid, NO cast shadow on the background, generous ~15% empty #FF00FF margin around each object.
```
