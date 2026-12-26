# Отчёт — Reward Drawers Assets & `DrawerOpenPopup`

## Исполнитель
- Основная реализация (шаги 1–3): `opencode/iceman-free` (OpenCode CLI)
- Оркестрация, ревью и точечные ревью-правки (`DrawerOpenPopup.gd`): Antigravity

## Что сделано

### 1. Архивация исходников и обработка спрайтов (`tools/process_assets.py`)
- Исходные изображения заархивированы в `docs/art-direction/raw_flow/reward_drawers/`:
  - `cabinet_closed.jpg`
  - `cabinet_open.jpg`
  - `sheet_drawer_icons.jpg`
- В `tools/process_assets.py` добавлена секция `# 8. Reward Drawers (5 RGBA WebP)`:
  - `#FF00FF` хромакей через `magenta_flood` + `bleed_rgb_edges`.
  - Для `cabinet_closed.webp` и `cabinet_open.webp` используется единый union bounding crop по ненулевой альфе и общий масштаб (`max_side=768`, `pad=4`), благодаря чему оба спрайта имеют идентичное разрешение `768×755` и при подмене текстуры в Godot тумбочка не смещается ни на пиксель.
  - Лист из 3 наградных ящиков нарезан слева направо через `find_gap_bands(..., expected_rows=1, expected_cols=3)` и обработан с `max_side=256`, `pad=4`.
- Выполнен `python tools/process_assets.py`, сгенерированы 5 RGBA `.webp` файлов:

| Файл | Режим | Разрешение | Размер | Альфа углов |
| --- | --- | --- | --- | --- |
| `assets/ui/drawers/cabinet_closed.webp` | RGBA | 768×755 | 122 978 байт | `[0, 0, 0, 0]` |
| `assets/ui/drawers/cabinet_open.webp` | RGBA | 768×755 | 126 078 байт | `[0, 0, 0, 0]` |
| `assets/ui/drawers/drawer_common.webp` | RGBA | 256×208 | 15 156 байт | `[0, 0, 0, 0]` |
| `assets/ui/drawers/drawer_star.webp` | RGBA | 256×212 | 17 438 байт | `[0, 0, 0, 0]` |
| `assets/ui/drawers/drawer_boss.webp` | RGBA | 256×220 | 20 060 байт | `[0, 0, 0, 0]` |

### 2. Переиспользуемая сцена `scenes/common/DrawerOpenPopup.gd`
- Создан автономный полноэкранный `CanvasLayer` (`class_name DrawerOpenPopup`, `layer = 50`) с публичным методом:
  `show_reward(reward_title: String, reward_lines: Array[String], drawer_tier: String = "common", on_closed: Callable = Callable()) -> void`
- **Слои и анимация:**
  - Затемнение фона (`_backdrop: ColorRect`, `PRESET_FULL_RECT`) плавно нарастает от `alpha = 0.0` до `0.58` за `0.20s`.
  - Единая живая сцена внутри `_stage_vp` (`SubViewport`, `1080×1920`, `transparent_bg = true`):
    - Падение тумбочки (`cabinet_closed.webp`) сверху (`y = -260 -> 960`) за `0.35s` с вертикальным растяжением `(0.88, 1.12)`.
    - В момент приземления: squash & stretch `(1.16, 0.84) -> (1.0, 1.0)`, лёгкая тряска `_stage_root` и облачко пыли (`_dust_particles: CPUParticles2D`).
    - Пауза `0.18s`, затем мгновенная подмена текстуры на `cabinet_open.webp`, микро-отскок `1.04 -> 1.0` (`0.06s`), звук `AudioManager.play_sfx_id("drawer_open")` и лёгкая вибрация `SettingsManager.vibrate_light()`.
    - Живое свечение строго над открытым верхним ящиком (`_glow_anchor` в `Vector2(76.0, -112.0)`): вращающиеся лучи `_sunburst` (`BLEND_MODE_ADD`, кэшируемая процедурная текстура `128×128`), пульсирующее золотое гало `_halo` (`GradientTexture2D`, `BLEND_MODE_ADD`) и фонтан золотых искр `_sparks` (`CPUParticles2D`, `BLEND_MODE_ADD`).
- **Плавный blur-переход (подход `BiomeSelect.gd`):**
  - Даунскейл-вьюпорт `_blur_vp` (`180×320`, включается в `UPDATE_ALWAYS` только при переходе) + 9-tap Gaussian blur шейдер с `uniform float blur_amount`.
  - Через `0.55s` после открытия `blur_amount` плавно анимируется `0.0 -> 1.0` за `0.35s` одновременно с растворением чёткого слоя `_stage_sharp` (`alpha 1.0 -> 0.0`) поверх размытого `_stage_blurred` (без двоения и просадок FPS).
  - Одновременно появляется карточка награды (`UiTheme.make_framed_parchment_panel`) с иконкой тира (`drawer_common/star/boss.webp`), заголовком, строками награды и кнопкой `"Забрать"` (`UiTheme.style_button(btn, true, 36)`).
- **Пропуск и закрытие:**
  - Тап по фону во время вступления мгновенно переводит сцену в открытое размытое состояние с показанной карточкой.
  - Нажатие `"Забрать"` (или Android Back после показа карточки) плавно скрывает попап (`0.2s`), вызывает `on_closed` и освобождает узел (`queue_free()`).

### 3. Интеграция в дорожку наград (`scenes/world_map/WorldMap.gd`)
- Добавлен `const DRAWER_OPEN_POPUP_SCRIPT := preload("res://scenes/common/DrawerOpenPopup.gd")`.
- Добавлены хелперы `_resolve_milestone_tier(milestone)` (`"boss"` для разблокировки биома или `stars >= 500`, `"star"` для `is_super`, иначе `"common"`) и `_build_milestone_reward_lines(milestone)`.
- В `_on_claim_pressed` сохранена вся логика `GameManager.claim_track_reward(...)`, проверки звёзд и сохранения; после успешного получения награды создаётся и запускается `DrawerOpenPopup` с обновлением трека и HUD.

## Затронутые файлы
- `docs/art-direction/raw_flow/reward_drawers/cabinet_closed.jpg` (создан)
- `docs/art-direction/raw_flow/reward_drawers/cabinet_open.jpg` (создан)
- `docs/art-direction/raw_flow/reward_drawers/sheet_drawer_icons.jpg` (создан)
- `tools/process_assets.py` (изменён)
- `assets/ui/drawers/cabinet_closed.webp` (создан)
- `assets/ui/drawers/cabinet_open.webp` (создан)
- `assets/ui/drawers/drawer_common.webp` (создан)
- `assets/ui/drawers/drawer_star.webp` (создан)
- `assets/ui/drawers/drawer_boss.webp` (создан)
- `scenes/common/DrawerOpenPopup.gd` (создан)
- `scenes/world_map/WorldMap.gd` (изменён)
- `reports/drawer_open_popup.md` (создан)

## Проверки
- Статическая проверка кодировки и отступов:
  - `scenes/common/DrawerOpenPopup.gd`: `BOM=False`, `leading_space_lines=0` (649 строк).
  - `scenes/world_map/WorldMap.gd`: `BOM=False`, `leading_space_lines=0` (1702 строки).
- Проверка 5 `.webp` спрайтов через Pillow: все RGBA, непустые, углы полностью прозрачные (`alpha == 0`), `cabinet_closed.webp` и `cabinet_open.webp` имеют одинаковый размер `768×755`.
- Godot CLI, сборки, тесты, линтеры и `git commit` не запускались.

## Обновление — F6 preview-сцена и иконки дорожки наград

### Исполнитель
- opencode/iceman-free (OpenCode CLI)

### Что сделано
- Создана сцена scenes/common/DrawerOpenPopup.tscn (CanvasLayer, layer = 50, скрипт es://scenes/common/DrawerOpenPopup.gd) для standalone-превью попапа по F6.
- В scenes/common/DrawerOpenPopup.gd обновлён _ready(): при запуске сцены напрямую (get_tree().current_scene == self) вызывается тестовый show_reward(...) с данными «Супер-Шувлядка I» (star).
- В scenes/world_map/WorldMap.gd добавлена константа DRAWER_TIER_ICON_PATHS и в _make_track_row() иконка награды в дорожке заменена с UiTheme.make_icon_rect(_resolve_milestone_icon(...)) на TextureRect с иконкой тира шувлядки (drawer_common.webp / drawer_star.webp / drawer_boss.webp) по _resolve_milestone_tier(milestone).

### Затронутые файлы
- scenes/common/DrawerOpenPopup.tscn (создан)
- scenes/common/DrawerOpenPopup.gd (изменён, _ready())
- scenes/world_map/WorldMap.gd (изменён, константа + _make_track_row())
- eports/drawer_open_popup.md (обновлён)

### Проверки
- Проверено: BOM=False, строки с ведущими пробелами отсутствуют (leading_space_lines=0) для scenes/common/DrawerOpenPopup.gd и scenes/world_map/WorldMap.gd.
- Godot CLI, сборки, тесты, линтеры и git commit не запускались.