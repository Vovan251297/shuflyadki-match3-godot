# Руководство по генерации графики в Google Flow (Nano Banana Pro)

Все старые черновики и концепты из `docs/art-direction/ui-concepts/` полностью очищены. Вся графика проекта **«Шуфлятки»** (Godot 4.7, `1080×1920`) генерируется заново с нуля по единой **цепочке референсов (Bootstrap Chain)** от **двух единственных стартовых эталонов**:

- `assets/ui/backgrounds/card_biome_2_jungle.jpg` *(готово `[x]`)*
- `assets/ui/backgrounds/card_biome_3_winter.jpg` *(готово `[x]`)*

## Утверждённый мастер-стиль

**Уютная книжная 2D-иллюстрация с тонким тёпло-коричневым рисованным контуром (`delicate fine warm dark-brown ink outlines`) и мягкой гуашево-акварельной покраской (`soft matte gouache-and-watercolor brushwork`).**
- Строго **без 3D-глянца**, пластикового CGI-рендера и аэрографии.
- Все 26 промптов полностью самодостаточны и используют в `Ingredients` только два уцелевших эталона (`card_biome_2_jungle.jpg`, `card_biome_3_winter.jpg`) и новые ассеты, полученные на предыдущих шагах цепочки.

---

## 1. Порядок генерации (цепочка референсов)

Выполняйте разделы строго по шагам, чтобы каждый следующий слой наследовал стиль от уже сгенерированных:

1. **Шаг 1 (`01_backgrounds_and_biomes_9x16.md`):**
   - От `card_biome_2_jungle.jpg` + `card_biome_3_winter.jpg` генерируем `card_biome_1_meadows.png` и `card_biome_4_desert.png`.
   - Далее от `card_biome_2_jungle.jpg` + `card_biome_1_meadows.png` генерируем базовый фон `bg_menu_base.png` («Солнечные холмы Лугов»).
   - Для трёх игровых фонов Лугов (`bg_gameplay_meadows_day.png`, `bg_gameplay_meadows_golden.png`, `bg_gameplay_meadows_sunset_boss.png`) **НЕ прикрепляйте `bg_menu_base.png` в `Ingredients`** — используйте `card_biome_1_meadows.png` + `card_biome_2_jungle.jpg` / `card_biome_3_winter.jpg`, чтобы Nano Banana Pro создавала новые композиции с волнистыми холмами, а не редактировала клон `bg_menu_base`.
2. **Шаг 2 (`02_main_menu_layers.md`):**
   - От `card_biome_2_jungle.jpg`, `card_biome_3_winter.jpg` и `bg_menu_base.png` генерируем слои живого Главного меню: `menu_tree_cottage.png`, `menu_sheep.png`, `sheet_menu_clouds.png`.
3. **Шаг 3 (`03_ui_kit_and_logo.md`):**
   - **Сначала** от `card_biome_2_jungle.jpg` + `card_biome_3_winter.jpg` генерируем базовую деревянную панель `panel_wood.png`.
   - **Затем** прикрепляем `panel_wood.png` (+ `card_biome_2_jungle.jpg` / `card_biome_1_meadows.png`) ко всем остальным элементам UI: `panel_parchment.png`, `btn_green.png`, `btn_cream.png`, `btn_octagon.png`, `logo_shuflyatki.png`, `sheet_ui_icons.png`.
4. **Шаг 4 (`04_gems_and_boosters_1x1.md`):**
   - Генерируем лист 5 цветных природных камешков `sheet_gems_5_colors.png` (от `menu_tree_cottage.png` + `card_biome_2_jungle.jpg`, без `panel_wood.png`).
   - От `sheet_gems_5_colors.png` генерируем фиолетовый природный камушек-ромб `gem_4_purple_diamond.png` **строго на ярко-зелёном хромакее `#00FF00`**.
   - Генерируем `sheet_boosters_meadows.png` (от `sheet_gems_5_colors.png` + `card_biome_2_jungle.jpg`, без `panel_wood.png`).
5. **Шаг 5 (`05_board_and_obstacles_1x1.md`):**
   - Генерируем доску и препятствия Лугов (от `panel_wood.png`, `panel_parchment.png`, `menu_tree_cottage.png`, `card_biome_2_jungle.jpg`).
6. **Шаг 6 (`06_world_map_meadows.md`):**
   - Генерируем небо карты и конструктор парящих островков + камней-узлов (от `card_biome_1_meadows.png`, `card_biome_2_jungle.jpg`, `card_biome_3_winter.jpg`, `panel_wood.png`, `panel_parchment.png`).

---

## 2. Как работать в Google Flow (Nano Banana Pro)

1. Откройте нужный файл из этой папки (`01`–`06`) по порядку шагов выше.
2. Прикрепите указанные в шапке промпта **Референсы (Ingredients в Google Flow)**.
3. Выставьте точный **Формат кадра (Aspect Ratio)**: `9:16`, `16:9`, `3:4` или `1:1`.
4. Скопируйте английский промпт из блока `text` целиком в один клик **без правок правил стиля и хромакея**.
5. Сохраните результат под **точным именем целевого файла**, указанным в шапке промпта.

> **Важно о хромакее и нарезке:**
> - Внутри промптов **запрещено** писать слово `transparent` (даже в отрицаниях), чтобы генератор не рисовал фейковую серо-белую шахматку.
> - Все вырезные спрайты и листы (`02`–`06`, кроме сплошного неба карты) генерируются на сплошном пурпурном хромакее `#FF00FF` с отступом ~15%.
> - Единственное исключение — фиолетовый природный камушек **`gem_4_purple_diamond.png`**, для которого используется сплошной ярко-зелёный хромакей **`#00FF00`**.
> - Сплошные фоны (`01_*` и `bg_worldmap_meadows_sky.png`) генерируются **без `#FF00FF`**, как цельные книжные иллюстрации без UI, сетки `8×8`, кнопок, цифр и текста.
> - Листы `sheet_*` далее автоматически нарезаются Python-скриптом по отдельным спрайтам с конвертацией `#FF00FF` / `#00FF00` в чистую RGBA-альфу.
> - **Скачивайте спрайты на хромакее строго в `1K` (без `2K`/`4K` Upscale)** или через **ПКМ по открытому кадру → «Сохранить изображение как…»**: встроенный апскейлер Flow дорисовывает на пустом фоне куски прикреплённых `Ingredients` (деревянные рамки, тропинки).

---

## 3. Сводный чек-лист: 2 готовых эталона `[x]` + 26 новых генераций `[ ]`

| Статус | Файл для сохранения | Формат | Нарезка / назначение | Инструкция |
| :---: | :--- | :---: | :--- | :--- |
| [x] | `assets/ui/backgrounds/card_biome_2_jungle.jpg` | `9:16` | Стартовый эталон: карточка биома «Джунгли» | *(готово на диске)* |
| [x] | `assets/ui/backgrounds/card_biome_3_winter.jpg` | `9:16` | Стартовый эталон: карточка биома «Зима» | *(готово на диске)* |
| [ ] | `card_biome_1_meadows.png` | `9:16` | Карточка биома «Луга» | [`01_backgrounds_and_biomes_9x16.md`](01_backgrounds_and_biomes_9x16.md) |
| [ ] | `card_biome_4_desert.png` | `9:16` | Карточка биома «Пустыня» | [`01_backgrounds_and_biomes_9x16.md`](01_backgrounds_and_biomes_9x16.md) |
| [ ] | `bg_menu_base.png` | `9:16` | Базовый фон Главного меню и 1-й дневной фон Лугов | [`01_backgrounds_and_biomes_9x16.md`](01_backgrounds_and_biomes_9x16.md) |
| [ ] | `bg_gameplay_meadows_day.png` | `9:16` | 2-й дневной игровой фон «Лугов» | [`01_backgrounds_and_biomes_9x16.md`](01_backgrounds_and_biomes_9x16.md) |
| [ ] | `bg_gameplay_meadows_golden.png` | `9:16` | Предзакатный игровой фон «Лугов» | [`01_backgrounds_and_biomes_9x16.md`](01_backgrounds_and_biomes_9x16.md) |
| [ ] | `bg_gameplay_meadows_sunset_boss.png` | `9:16` | Закатный фон босс-уровней `6, 12, 25` | [`01_backgrounds_and_biomes_9x16.md`](01_backgrounds_and_biomes_9x16.md) |
| [ ] | `menu_tree_cottage.png` | `3:4` | Слой дерева с домиком и пустым ящиком в 3/4 | [`02_main_menu_layers.md`](02_main_menu_layers.md) |
| [ ] | `menu_sheep.png` | `1:1` | Слой пушистой овечки | [`02_main_menu_layers.md`](02_main_menu_layers.md) |
| [ ] | `sheet_menu_clouds.png` | `16:9` | `menu_cloud_1.png`, `menu_cloud_2.png` | [`02_main_menu_layers.md`](02_main_menu_layers.md) |
| [ ] | `panel_wood.png` | `1:1` | Деревянная 9-patch панель *(база дерева для всего UI)* | [`03_ui_kit_and_logo.md`](03_ui_kit_and_logo.md) |
| [ ] | `panel_parchment.png` | `1:1` | Пергаментная 9-patch панель | [`03_ui_kit_and_logo.md`](03_ui_kit_and_logo.md) |
| [ ] | `btn_green.png` | `16:9` | Зелёная кнопка в деревянной раме | [`03_ui_kit_and_logo.md`](03_ui_kit_and_logo.md) |
| [ ] | `btn_cream.png` | `16:9` | Кремовая кнопка в деревянной раме | [`03_ui_kit_and_logo.md`](03_ui_kit_and_logo.md) |
| [ ] | `btn_octagon.png` | `1:1` | Универсальный деревянный восьмиугольник | [`03_ui_kit_and_logo.md`](03_ui_kit_and_logo.md) |
| [ ] | `logo_shuflyatki.png` | `16:9` | Логотип «Шуфлятки» | [`03_ui_kit_and_logo.md`](03_ui_kit_and_logo.md) |
| [ ] | `sheet_ui_icons.png` | `1:1` | `icon_star_full.png`, `icon_star_empty.png`, `icon_lock.png`, `icon_silver.png`, `icon_hammer.png`, `icon_glove.png`, `icon_meadow.png` | [`03_ui_kit_and_logo.md`](03_ui_kit_and_logo.md) |
| [ ] | `sheet_gems_5_colors.png` | `1:1` | `gem_0_red_circle.png`, `gem_1_blue_stone.png`, `gem_2_yellow_hex.png`, `gem_3_green_tri.png`, `gem_5_orange_square.png` *(цветные природные камешки)* | [`04_gems_and_boosters_1x1.md`](04_gems_and_boosters_1x1.md) |
| [ ] | `gem_4_purple_diamond.png` | `1:1` | Фиолетовый природный камушек-ромб (хромакей **`#00FF00`**!) | [`04_gems_and_boosters_1x1.md`](04_gems_and_boosters_1x1.md) |
| [ ] | `sheet_boosters_meadows.png` | `1:1` | `booster_rocket_h.png`, `booster_rocket_v.png` *(шмели H/V)*, `booster_bomb.png`, `booster_multiball.png` | [`04_gems_and_boosters_1x1.md`](04_gems_and_boosters_1x1.md) |
| [ ] | `sheet_meadows_tiles.png` | `16:9` | `meadows_tile_light.png`, `meadows_tile_dark.png` | [`05_board_and_obstacles_1x1.md`](05_board_and_obstacles_1x1.md) |
| [ ] | `sheet_meadows_board_frame.png` | `1:1` | `meadows_frame_straight.png`, `meadows_frame_corner_outer.png`, `meadows_frame_corner_inner.png`, `meadows_drawer_handle.png` | [`05_board_and_obstacles_1x1.md`](05_board_and_obstacles_1x1.md) |
| [ ] | `sheet_obstacles_crates_and_grass.png` | `1:1` | `meadows_grass.png`, `meadows_crate_1.png`, `meadows_crate_2_full.png`, `meadows_crate_2_cracked.png` | [`05_board_and_obstacles_1x1.md`](05_board_and_obstacles_1x1.md) |
| [ ] | `sheet_obstacles_vine_and_weed.png` | `16:9` | `meadows_vine.png`, `meadows_weed.png` | [`05_board_and_obstacles_1x1.md`](05_board_and_obstacles_1x1.md) |
| [ ] | `bg_worldmap_meadows_sky.png` | `9:16` | Бескрайнее небо карты уровней | [`06_world_map_meadows.md`](06_world_map_meadows.md) |
| [ ] | `sheet_map_islands_and_bridge.png` | `1:1` | `map_island_meadows_1.png`, `map_island_meadows_2.png`, `map_bridge_wood.png` | [`06_world_map_meadows.md`](06_world_map_meadows.md) |
| [ ] | `sheet_map_level_nodes.png` | `16:9` | `map_node_done.png`, `map_node_current.png`, `map_node_locked.png` | [`06_world_map_meadows.md`](06_world_map_meadows.md) |
