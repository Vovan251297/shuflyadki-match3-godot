# Аудит статуса проекта «Шуфлядки» (Shuflyatki)

- **Дата аудита:** 2026-12-29
- **Исполнитель:** DeepSeek V4.1 Flash 1214 Free (OpenCode, `opencode/deepseek-v4.1-flash-free`)
- **Режим:** read-only статический аудит (чтение файлов и read-only команды Git). Godot CLI, тесты, сборки, линтеры, typecheck и `git commit` не запускались.
- **Созданный файл:** только `reports/project_status_audit.md`.

---

## 1. Краткий статус (Snapshot)

- **Дата:** 2026-12-29 (вторник).
- **Git:** ветка `feature/jungle`, HEAD `df58261` (2026-12-28, «Release v0.6.1: fix touch scrolling in creature collection and block meadow camera input behind open modals»). На том же коммите также локальные ветки `master`, `feature/meadow` и `origin/feature/meadow`; `origin/master` указывает на `aa292d9` (v0.5.2). Всего 12 коммитов. **Тегов нет** (`git tag` и `git show-ref --tags` пусты) — релизы v0.1–v0.6.1 отмечены только сообщениями коммитов.
- **Рабочее дерево:** грязное — 213 записей `git status --porcelain`: 209 изменённых отслеживаемых файлов (`+880 / −592`) и 4 неотслеживаемых PNG-коллажа (`docs/art-direction/collages/09_meadow_bg_and_ui.png`, `10_meadow_buildings_common.png`, `11_meadow_buildings_rare.png`, `12_meadow_creatures.png`). Основные группы изменений:
  - `data/levels/biome_1/` — 187 JSON-файлов уровней;
  - `assets/obstacles/{meadows_vine,meadows_weed}.webp` и их копии в `site/assets/obstacles/`;
  - `scenes/gameplay/BoardView.gd`, `scenes/gameplay/GameplayScene.gd`;
  - `tools/generate_levels.py` и отслеживаемый `tools/__pycache__/process_assets.cpython-314.pyc`;
  - `docs/art-direction/raw_flow/board_and_obstacles/{meadows_vine,meadows_weed}.jpg`, 8 PNG в `docs/art-direction/collages/`, `reports/11.1–11.4.md`.
- **Код:** 7 сцен `.tscn`, 23 `.gd`-файла (~16 900 строк): 4 автозагрузки, UI-тема и попап награды, 5 файлов геймплея, меню, выбор биома, карта-шуфлятка, роутер лужайки и 6 файлов компонентов лужайки.
- **Контент Лугов:** 200/200 JSON-уровней `data/levels/biome_1/level_001.json`…`level_200.json` валидны (8 боссов на 25, 50, …, 200); 2 тестовых уровня (`test_045_vine.json`, `test_090_weed.json`) не подключены к UI. Конфиг лужайки `data/meadows/meadow_1_meadows.json`: 11 слотов (8 обычных по 4 стиля, 3 редких по 3 стиля) и 8 существ. Ассеты: 230 WebP, 15 OGG, 1 TTF (253 файла в `assets/` включая 7 `.gdkeep`, 19,8 МБ).
- **Сборки:** в `builds/` (игнорируется Git) лежат APK/idsig от v0.1 до `shuflyadki_v0.6.1.apk` (99,6 МБ). `export_presets.cfg`: Android, `com.shuflyadki.game`, version 0.6.1 (code 9), arm64-v8a, `include_filter="*.json"`.
- **Готовность к первой играбельной сборке (Луга 1–25):** функционально высокая. В коде есть сквозной цикл: главное меню → выбор биома → карта-«шуфлятка» с уровнями 1–200 → геймплей с целями/бустерами/супер-бустерами/победами и поражениями → звёзды, серебро, декор, дорожка наград и магазин усилений → лужайка Лугов со слотами, покупкой стилей и коллекцией из 8 существ с анимациями и эмоциями. Для первых 25 уровней есть все 25 JSON, босс 25-го уровня, фон `bg_gameplay_meadows_sunset_boss.webp`, механики травы, ящиков, лозы и сорняка.
- **Факторы, влияющие на готовность:** 209 незакоммиченных правок поверх v0.6.1 (в сборку v0.6.1 они не входят); тегов релизов нет; биомы 2–4 отсутствуют (только заглушки); награда 330★ (`sonechka`) не показывает карточку существа, так как нет `card_sonechka.webp`; SFX `button_click` вызывается, но отсутствует в `AudioManager` и в файлах; проверка на устройстве и запуск Godot в рамках этого аудита не выполнялись.

---

## 2. Что реализовано в коде

| Модуль / Файл | Статус | Что сделано / нюансы |
| --- | --- | --- |
| `project.godot`, `default_bus_layout.tres` | Готово | Godot 4.7 Mobile, портрет 1080×1920 (окно 540×960), `canvas_items` / `expand`, point-эмуляция; главная сцена `res://scenes/main_menu/MainMenu.tscn`; автозагрузки `SettingsManager`, `AudioManager`, `GameManager`; шины `Music` и `SFX`. |
| `autoload/SaveStore.gd` (87 строк) | Готово | `class_name SaveStore extends RefCounted` (не автозагрузка, статические методы). Атомарная запись `user://save_data.json` через `.tmp` с проверкой чтения, ротацией в `.bak` и откатом при ошибке; кэш в памяти; секции `settings` и `game`; чтение из `.bak` при битом основном файле. |
| `autoload/SettingsManager.gd` (114 строк) | Готово | Автозагрузка настроек: `hints_enabled`, `music_volume`, `sfx_volume`, `music_enabled`, `sfx_enabled`, `haptics_enabled`; хранение в секции `settings` через `SaveStore`; применение мьюта/громкости к шинам `Music`/`SFX`; вибрация `Input.vibrate_handheld` (`vibrate_light/medium/heavy`), сигнал `settings_changed`. |
| `autoload/AudioManager.gd` (116 строк) | Готово, есть пробел | Автозагрузка аудио: ленивое `ResourceLoader.load` с кэшем, пул из 16 SFX-плееров, зацикленная музыка (`meadow_tale.ogg` — меню/карта/лужайка, `meadow_puzzle.ogg` — геймплей), `play_sfx_id`, `play_cascade_sfx`. В `SFX_PATHS` 13 валидных id: `bee`, `bomb`, `crate_hit`, `drawer_open`, `grass_pop`, `invalid_swap`, `lose`, `match`, `multiball`, `rocket`, `swap`, `ui_click`, `win` — все файлы `.ogg` существуют. Id `button_click` вызывается из `MeadowBiome1.gd` и `MeadowHud.gd`, но отсутствует в `SFX_PATHS`, файла `button_click.ogg` нет — вызовы молча возвращают null. |
| `autoload/GameManager.gd` (969 строк, 47 функций) | Готово | Автозагрузка прогресса и экономики: серебро по умолчанию 100, декор 40, бустеры `hammer: 2`, `glove: 2`, `unlocked_biomes: [1]`, записи уровней, звёзды по 4 биомам, `claimed_track_rewards`, `claimed_map_drawers`, `rare_trophies`, `last_claimed_rare_building`; сохранение/загрузка через `SaveStore`; награды за новые звёзды (10 серебра и 7 декора), первое прохождение босса (100 серебра и 50 декора); пул редких построек Лугов из 9 записей (`cafe/wonder_plaza/bathhouse` по 3); легаси-маппинг существ `florik→umerchik`, `sapun→sonechka`, `rosik→fufachka`; логика подарка Пушелепня (`MEADOW_GIFT_LEVEL_ID = 3`, `pending_meadow_gift`), флаг `meadow_tutorial_completed`; `quit_on_go_back = false`. Поля `meadow_tutorial_completed` и `pending_meadow_gift` используются только внутри `GameManager.gd`, в сценах прямых обращений нет. |
| `scenes/main_menu/MainMenu.gd` (305) + `MainMenu.tscn` | Готово | Главное меню: фон `card_biome_1_meadows.webp`, логотип `logo_shuflyatki.webp`, кнопки «Играть» (переход в `BiomeSelect.tscn`), «Настройки» и «О приложении» (модалки через `UiTheme.open_modal`/`close_modal`), плашка версии «v0.6.1 • Godot 4.7» (`MainMenu.gd:107`), обработка системной кнопки «Назад» на Android. Нюанс: в окне «О приложении» указано «Версия: 0.1.0 (Прототип)» (`MainMenu.gd:210`). |
| `scenes/world_map/BiomeSelect.gd` (1211) + `BiomeSelect.tscn` | Готово | Экран выбора биома: 4 карточки (`card_biome_1_meadows`, `2_jungle`, `3_winter`, `4_desert`), свайп по карточке и колоде, точки-индикаторы, размытие фона через `SubViewport` и шейдер, музыка меню, кнопка «Назад». `BIOMES`: Луга (0★), Джунгли / Зима / Пустыня (по 250★); готовность контента `_is_biome_content_ready` — Луга всегда готовы, остальные проверяют наличие `data/levels/biome_N/level_001.json` (файлов нет); прогресс Лугов — 200 уровней, остальных — зонд 1..25. Нюанс: устаревший fallback-текст «WorldMap.tscn ещё не создан. Биом %d выбран.» (строка 882). |
| `scenes/world_map/WorldMap.gd` (1853) + `WorldMap.tscn` | Готово (только Луга) | Карта-«шуфлятка»: для биома ≠ 1 строится заглушка «Уровни для биома «…» готовятся»; для Лугов — фон `card_biome_1_meadows.webp`, 8 вкладок «1–25»…«176–200» (200 уровней, босс каждые 25), состояния плиток locked/current/done/boss, пульс текущего уровня, анимация отказа вкладок, кнопка «Назад», счётчик звёзд с пульсирующим бейджем неполученных наград, модалка «Дорожка наград Лугов» (24 вехи 10–600★: серебро, декор, бустеры, супер-бустеры, 7 существ — `umerchik` 30★, `nebus` 90★, `sherstehod` 160★, `pyltsehvost` 240★, `sonechka` 330★, `fufachka` 450★, `shuflyak` 550★; открытие биома 2 на 250★; редкий пул `cafe` на 50★), модалка «Усиления» (молоток 80 серебра, перчатка 100 серебра), нижняя панель «Лужайка» → `MeadowScene.tscn` и «Усиления». Выдача наград через `claim_track_reward` и `DrawerOpenPopup`. Нюансы: `CREATURE_NAMES["sonechka"] = "Сапун"` (совпадает с `title` в конфиге, наследие id `sapun`); для превью карточки награды ищется `res://assets/meadow/creatures/card_%s.webp`, файла `card_sonechka.webp` нет; `card_pushelepen.webp` и `card_sapun.webp` не используются. |
| `scenes/common/UiTheme.gd` (858) | Готово | UI-тема: палитра, шрифт `Nunito-Variable.ttf` (начертания 700/800/900 через `FontVariation`), кэш `load_tex`, 9-slice кнопки и панели (`btn_green`, `btn_green_wide`, `btn_cream`, `btn_wood_short`, `btn_circle`, `btn_back_floral`, `panel_parchment`, `panel_modal_wood`), `ICON_PATHS` на 10 иконок, тумблеры, `attach_press_juice`, `attach_back_label` (векторная стрелка), плавное открытие/закрытие модалок, fade-переходы сцен `transition_to_scene`, safe insets, внутренний класс `_ChevronIcon` (резной шеврон). |
| `scenes/common/DrawerOpenPopup.gd` (692) + `DrawerOpenPopup.tscn` | Готово | Полноэкранный попап награды (`CanvasLayer`, layer 50): сцена шкафчика (закрытый/открытый ящик) в `SubViewport`, размытие фона, искры и пыль (`CPUParticles2D`), панель награды с иконкой тира (`drawer_common`, `drawer_star`, `drawer_boss`), кастомной иконкой или карточкой `card_*`, кнопка «Забрать», колбэк закрытия, обработка «Назад» (пропуск анимации / забрать). Если текстура карточки не загрузилась, превью скрывается. |
| `scenes/gameplay/LevelData.gd` (120), `CellData.gd` (51) | Готово | `LevelData`: парсинг JSON уровня — `level_id`, `biome`, `is_boss`, `title`, `moves`, `star_thresholds` (2★/3★), `gem_colors_count` (clamp 4..6), `grid_size` (clamp 4..10), `goals`, `layout`; токены `1` (гем), `0` (пусто), `G` (трава-пол), `C1` (ящик hp1), `C2` (ящик hp2), `W` (сорняк), `V` (лоза-оверлей), `I` (лёд-оверлей). `CellData`: данные клетки (цвет гема, бустер, препятствие и его hp, оверлей, трава, активность). |
| `scenes/gameplay/PieceVisual.gd` (403) | Готово | Визуал фишек: текстуры 6 гемов (`gem_0_red_circle` … `gem_5_orange_square`), бустеров (`booster_rocket_h/v`, `booster_bomb`, `booster_multiball_bees`), препятствий (`meadows_crate_1`, `meadows_crate_2_cracked`, `meadows_crate_2_full`, `meadows_weed`), процедурный fallback отрисовки для всех форм. Отдельной текстуры льда нет — оверлей `I` рисуется кодом. |
| `scenes/gameplay/BoardModel.gd` (1721, 58 функций) | Готово | Логика поля: генерация без стартовых матчей, поиск групп матчей (линии + L/T через union-find), проверка доступных ходов, подсказка `get_hint_move`, перемешивание `shuffle_board`, `try_swap`/`try_tap_cell`, гравитация с диагональными падениями и трекингом происхождения, каскадное разрешение `resolve_step`, бустеры (ракеты, бомба, крест, multiball/пчёлы, screen_clear), супер-бустеры `apply_super_cross` / `apply_super_bomb` / `apply_super_swarm` (крест, бомба 5×5, рой), инструменты `apply_hammer` и `apply_glove`, препятствия (ящики, трава, лоза, сорняк с распространением `_spread_weed_if_needed`), цели `gem`/`floor`/`obstacle`/`overlay`, очки (гем 60, слой 120, бустер 250, оставшийся ход 150), звёзды `compute_stars` по доле оставшихся ходов (2★ — `max(5, ceil(25%))`, 3★ — `max(9, ceil(45%))`), `grant_extra_moves`, `finalize_turn_tick`. |
| `scenes/gameplay/BoardView.gd` (3944, 76 функций) | Готово | Визуализация и ввод поля: слои `BoardBackdrop` / `BoardOverlay` / `BoardFx`, внутренние классы отрисовки (включая `BumblebeeFlyer`), текстуры `board_frames/*`, `gems/*`, `obstacles/*`, `vfx/*` (`vfx_aura_ring`, `vfx_comet`, `vfx_sparkle`, `vfx_starburst`); свайп и тап, инструменты (молоток, перчатка), супер-бустеры, анимации свапа/отката/очистки/падений, искры и осколки, тряска поля, полёт пчёл-ракет по клеткам, FX взрыва, starburst, sparkle, мультибола, подсказка через 6 с бездействия (`HINT_DELAY`), вибрация и шаговые SFX, сигнал `goal_piece_cleared`. |
| `scenes/gameplay/GameplayScene.gd` (1618) | Готово | Игровой экран: загрузка `res://data/levels/biome_%d/level_%03d.json` (для биома 1 при отсутствии файла — процедурный fallback `_build_fallback_level`; для биомов 2–4 — модалка «Уровень недоступен»), фоны (`bg_menu_base`, `bg_gameplay_meadows_day`, `bg_gameplay_meadows_golden`, у боссов `bg_gameplay_meadows_sunset_boss`), HUD целей с иконками (гем, трава-пол, лоза, лёд, ящик, сорняк) и 3-уровневой адаптацией размеров (1–3, 4, 5+ целей), счётчик ходов, скрытая надпись счёта `_score_label` (`visible = false`), слой полёта иконок целей `_fly_layer`, одноразовый попап супер-бустера (`super_cross`, `super_bomb_5x5`, `super_swarm`), тулбар (молоток, перчатка, супер), пауза (тестовые кнопки удалены в 8.7), звуки и переходы. Победа: `GameManager.record_level_victory`, звук `win`, звёзды/очки/новые звёзды/серебро, награда за босса, кнопки «Следующий уровень» (если `level_id < 200`), повтор и карта. Поражение: звук `lose`, список оставшихся целей, докупка `+5 ходов за 60 серебра` (`GameManager.spend_silver` и `grant_extra_moves`) с предупреждением «Максимум 2 звезды». Тестовый загрузчик `_start_level_from_path` доступен только из `_restart_current_level` при `_is_test_level` — точки входа в UI нет, поэтому `test_045_vine.json` и `test_090_weed.json` недостижимы из игры. |
| `scenes/meadow/MeadowScene.gd` (120) + `MeadowScene.tscn` | Готово | Роутер лужайки: при `selected_biome_id == 1` инстанцирует `MeadowBiome1.tscn`; для остальных биомов — заглушка «В разработке» (фон карточки Лугов, кнопка «Назад», музыка меню, обработка системной кнопки «Назад»). |
| `scenes/meadow/biomes/MeadowBiome1.gd` (323) + `MeadowBiome1.tscn`, `MeadowBase.gd` (108) | Готово | Лужайка Лугов: загрузка `data/meadows/meadow_1_meadows.json`, фон `bg_meadow_1.webp`, мир `world_size = [2000, 1125]`, y-sort, камера `MeadowCamera` (пан/пинч/фокус, `set_input_blocked` при открытых модалках), 11 слотов `MeadowSlot`, спавн только открытых существ (`GameManager.is_creature_unlocked`), граф тропинок из 18 узлов с рёбрами и 8 точками спавна, тап по существу — bounce и эмоция, покупка/выбор стиля слота (`buy_or_select_slot_style`, `select_owned_slot_style`), покупка существ (`buy_creature` с `cost`/`max_count`), тосты блокировки слота «Откроется при N ★» / «Откроется из босс-шуфлядки», связь с `MeadowHud`, `play_sfx_id("button_click")` (звука нет). |
| `scenes/meadow/components/MeadowSlot.gd` (212), `MeadowCamera.gd` (222) | Готово | `MeadowSlot`: спрайт выбранного стиля, табличка с supersample 3× (`SIGN_SUPERSAMPLE = 3.0`), состояния locked/unlocked/selected/highlight, анимации появления/подсветки. `MeadowCamera`: панорама, пинч-зум, фокус на точке, ограничения по `world_size`, блокировка ввода. |
| `scenes/meadow/components/MeadowHud.gd` (893, 27 функций) | Готово | HUD лужайки: верхняя панель валют (серебро, декор), модалка «Постройки участка» с карточками стилей в `ScrollContainer` (тач-скролл), модалка «Коллекция существ» из 8 карточек (для закрытых — `???` без текстуры и условие открытия, для открытых — превью, имя и кнопка «Эмоция»), сигнал `modal_state_changed(any_open)` для блокировки камеры, сигнал `creature_emote_requested`. Использует UI-кит `assets/meadow/ui/`: `card_style`, `btn_style_green`, `btn_style_locked`, `btn_style_wood`. |
| `scenes/meadow/components/MeadowCreature.gd` (363) | Готово | Анимированное существо: сборка `SpriteFrames` из `walk_front`/`walk_back` (4×4, 8 fps по конфигу), статический кэш кадров `_frames_cache`, процедурная тень, состояния idle/walk, движение по узлам графа, обход препятствий и границ, `play_tap_bounce`, пауза; масштаб `_base_scale = 0.36`. |
| `scenes/meadow/components/CreatureEmoteOverlay.gd` (459) | Готово | Оверлей фирменной эмоции (`CanvasLayer`, layer 40): размытие фона, сцена с существом, анимация атласа `emote` (6×5, 10 fps), трава и тень, панель с именем и подписью эмоции, закрытие по кнопке и системной кнопке «Назад». |

---

## 3. Инвентарь контента и ассетов

### 3.1. Уровни

- **`data/levels/biome_1/`:** 200 JSON-файлов `level_001.json`…`level_200.json` — 200/200 валидны (UTF-8 без BOM).
  - Боссы: 8 (уровни 25, 50, 75, 100, 125, 150, 175, 200).
  - `gem_colors_count`: 4 цвета — 8 уровней, 5 цветов — 85, 6 цветов — 107.
  - `moves`: 20–43.
  - Сетки (`grid_size`): 6×6 — 1, 7×7 — 4, 8×8 — 126, 9×9 — 69.
  - Токены `layout`: `1` — 9703, `0` — 1310, `G` — 1118, `C1` — 379, `C2` — 510, `W` — 443, `V` — 359, комбинация `G+V` — 63.
  - Типы целей: `gem` — 366, `floor` (трава) — 48, `obstacle` (ящик) — 101, `overlay` (лоза) — 49, `obstacle` (сорняк) — 65.
- **Тестовые уровни `data/levels/biome_1/`:** `test_045_vine.json` (`level_id = 945`, 30 ходов; цели: лоза 8, ящик 6, трава 4) и `test_090_weed.json` (`level_id = 990`, 25 ходов; цели: сорняк 4, гем цвета 0 × 12). Не подключены к UI.
- **`data/levels/biome_2/`, `biome_3/`, `biome_4/`:** только `.gdkeep`, JSON-уровней нет.
- **`data/meadows/meadow_1_meadows.json`** (UTF-8 без BOM): ключи `meadow_id` (`meadow_1_meadows`), `biome` (1), `title` («ЛУЖАЙКА · ЛУГА»), `world_size` `[2000, 1125]`, `default_camera_pos` `[1000, 562]`, `background` (`res://assets/meadow/biome_1/bg_meadow_1.webp`), `slots`, `creatures`.
  - **Слоты (11):** 8 обычных с 4 стилями — `mailbox` 6★, `burrow_house` 15★, `rest_nook` 35★, `alley_pond` 75★, `apiary` 120★, `windmill` 180★, `tower` 260★, `cottage` 360★ (категории `building` и `decor`); 3 редких трофея с 3 стилями — `cafe` 50★, `wonder_plaza` 0★, `bathhouse` 0★ (категория `trophy`).
  - **Существа (8):** все `source: "collection"`, `cost: 0`, `max_count: 1`: `pushelepen` «Пушелепень» 0★ (подарок), `umerchik` «Умерчик» 30★, `nebus` «Небус» 90★, `sherstehod` «Шерстеход» 160★, `pyltsehvost` «Пыльцехвост» 240★, `sonechka` «Сапун» 330★, `fufachka` «Фуфачка» 450★, `shuflyak` «Шуфляк» 550★.
- **`data/meadows/meadow_items.json`:** валидный UTF-8, легаси-прототип (`_balance_note`, 4 здания, 3 животных, 4 редких трофея, `source: "shuflyadka"`); не отслеживается Git (`git ls-files` — 0), в коде ссылок на файл нет.

### 3.2. Графика (`assets/` — 253 файла: 230 WebP, 15 OGG, 1 TTF, 7 `.gdkeep`; 19,8 МБ)

| Папка | Кол-во WebP | Содержимое / нюансы |
| --- | ---: | --- |
| `assets/ui/backgrounds/` | 8 | `card_biome_1_meadows`, `card_biome_2_jungle`, `card_biome_3_winter`, `card_biome_4_desert`, `bg_menu_base`, `bg_gameplay_meadows_day`, `bg_gameplay_meadows_golden`, `bg_gameplay_meadows_sunset_boss`. |
| `assets/ui/kit/` | 24 | 9-slice кнопки и панели, 10 иконок `ICON_PATHS`, тумблеры; `toggle_off.webp` и `toggle_on.webp` не используются. |
| `assets/ui/drawers/` | 5 | `drawer_common`, `drawer_star`, `drawer_boss` и спрайты шкафчика (`cabinet_closed`, `cabinet_open`). |
| `assets/biome_select/` | 9 | Карточки/декор/кнопка назад; не используются `decor_floral_corner`, `decor_vine_corner`, `divider_floral`. |
| `assets/level_select/` | 17 | Фон-карточка биома, вкладки, плитки уровней, пергамент/рамка/лозы шуфлятки, звёзды, баннер, стрелки; `btn_back_wood.webp` не используется. |
| `assets/gameplay_hud/` | 10 | Элементы HUD геймплея. |
| `assets/gems/` | 10 | 6 гемов (`gem_0_red_circle`, `gem_1_blue_drop`, `gem_2_yellow_hex`, `gem_3_green_tri`, `gem_4_purple_diamond`, `gem_5_orange_square`) + 4 бустера (`booster_rocket_h`, `booster_rocket_v`, `booster_bomb`, `booster_multiball_bees`). |
| `assets/obstacles/` | 6 | `meadows_crate_1`, `meadows_crate_2_cracked`, `meadows_crate_2_full`, `meadows_grass`, `meadows_vine`, `meadows_weed`. |
| `assets/board_frames/` | 3 | `meadows_tile_light`, `meadows_tile_dark`, `meadows_drawer_handle`. |
| `assets/vfx/` | 4 | `vfx_aura_ring`, `vfx_comet`, `vfx_sparkle`, `vfx_starburst`. |
| `assets/reward_track/` | 11 | Панель дорожки, прогресс-бар (`bg`, `fill`, `star`), карточки и пузырь наград, прочие элементы. |
| `assets/meadow/biome_1/` | 42 | Фон `bg_meadow_1.webp` и спрайты слотов/стилей, на которые ссылается `meadow_1_meadows.json`. |
| `assets/meadow/creatures/` | 73 | 8 существ: базовые `<id>.webp`, анимационные листы `_walk_front` / `_walk_back` (4×4) и `_emote_anim` (6×5) для всех 8; у `sonechka` дополнительно legacy-файлы `sonechka.webp`, `sonechka_emote.webp`, `sonechka_walk_front/back`, `sonechka_emote_anim` (без `_idle/_back/_walk`); у остальных есть набор legacy-поз `_idle`, `_walk`, `_back`, `_emote`; 8 карточек `card_{fufachka,nebus,pushelepen,pyltsehvost,sapun,sherstehod,shuflyak,umerchik}.webp`; 4 легаси-файла `sapun_{idle,walk,back,emote}.webp`. |
| `assets/meadow/ui/` | 8 | UI-кит лужайки (`card_style`, `btn_style_green`, `btn_style_locked`, `btn_style_wood` и др.); `title_ornament.webp` не используется. |
| `assets/fonts/` | 1 TTF | `Nunito-Variable.ttf` — единственный шрифт, используется в `UiTheme.gd`. |

- **`.gdkeep` (7):** `assets/audio/music/`, `assets/audio/sfx/`, `assets/board_frames/`, `assets/gems/`, `assets/meadow/`, `assets/obstacles/`, `assets/ui/`.

### 3.3. Аудио

- **`assets/audio/music/` (2 OGG):** `meadow_tale.ogg` (~3,4 МБ, меню/выбор биома/карта/лужайка) и `meadow_puzzle.ogg` (~1,6 МБ, геймплей); оба зациклены и подключены через `AudioManager`.
- **`assets/audio/sfx/` (13 OGG):** `bee.ogg`, `bomb.ogg`, `crate_hit.ogg`, `drawer_open.ogg`, `grass_pop.ogg`, `invalid_swap.ogg`, `lose.ogg`, `match.ogg`, `multiball.ogg`, `rocket.ogg`, `swap.ogg`, `ui_click.ogg`, `win.ogg`. Все 13 прописаны в `AudioManager.SFX_PATHS`. Файла `button_click.ogg` нет.
- **`default_bus_layout.tres`:** шины `Music` и `SFX`.

### 3.4. Инструменты (`tools/`)

| Файл | Объём | Назначение |
| --- | --- | --- |
| `tools/generate_levels.py` | 919 строк, 31,6 КБ | Процедурный генератор JSON уровней (маски, BFS-валидация, боссы каждые 25, `LOCKED_LEVELS = {1..5}`, архетипы `boss`/`gems_only`/`obstacles_only`/`mixed`, буст плотности +2%). Изменён в рабочем дереве. |
| `tools/process_assets.py` | 1189 строк, 48,1 КБ | Нарезка, хромакей и оптимизация WebP из `docs/art-direction/raw_flow/` в `assets/` (57 WebP, QA-листы), секция Reward Drawers. |
| `tools/process_creature_videos.py` | 268 строк | Генерация 8 атласов эмоций 2304×1920 (6×5 ячеек 384×384) из видео `animals/` в `assets/meadow/creatures/<id>_emote_anim.webp`. |
| `tools/process_creatures.py` | 208 строк | Нарезка листов 2×2 на позы (`idle`, `walk`, `back`, `emote`) и рендер карточек `card_<id>.webp`; использует старый id `sapun` (наследие). |
| `tools/process_meadow_assets.py` | 147 строк | Подготовка 42 WebP лужайки Лугов из исходников `docs/art-direction/`. |
| `tools/__pycache__/process_assets.cpython-314.pyc` | — | Отслеживается Git, несмотря на `__pycache__/` в `.gitignore`; изменён в рабочем дереве. |

### 3.5. Шрифты

- `assets/fonts/Nunito-Variable.ttf` — единственный шрифт проекта; используется в `UiTheme.gd` через `FontVariation` (веса 700/800/900), с fallback на `ThemeDB.fallback_font`.

### 3.6. Сырые и посторонние файлы (вне `assets/`)

| Путь | Содержимое / размер | Git |
| --- | --- | --- |
| `animals/` | 8 папок с кириллическими именами (`Небус`, `Пушелепень`, `Пыльцехвост`, `Сапун`, `Умерчик`, `Фуфачка`, `Шерстеход`, `шуфляк`), 34 файла (mp4/jpg/png и `.import`), 76,6 МБ | Игнорируется `.gitignore` |
| `audio/` | 4 файла: `Meadow Puzzle.wav`, `Meadow Tale.wav` и их `.import`, 52,4 МБ | Отслеживается Git |
| `builds/` | 18 файлов APK/idsig: `shuflyatki_v0.1–0.4`, `shuvlyadki_v0.5`, `shuflyadki_v0.5.1`, `0.5.2`, `0.6.0`, `0.6.1` (+ `.idsig`), 570 МБ | Игнорируется `.gitignore` |
| `docs/gdd/` | 8 Markdown-документов GDD (`01_game_overview` … `08_economy_and_balance`) | Отслеживается Git |
| `docs/plan-review.md` | Сверка плана с перепиской (26 КБ) | Отслеживается Git |
| `docs/art-direction/` | `assets_brief_for_gemini.md`, `collages/` (20 PNG: 01–08 изменены, 09–12 не отслеживаются), `flow-prompts/` (7), `raw_flow/` (9 подпапок с исходными JPG, `.gdignore`), `ui-concepts/` (1) | В основном отслеживается Git; 4 PNG новые |
| `docs/audio_raw/` | 5 подпапок (`bee_candidates` 10+8, `impact-sounds` 3+260, `interface-sounds` 3+200, `rpg-audio` 5+102, `ui-audio` 5+102) — ~702 файла исходников звука | Отслеживается Git |
| `docs/sources/` | Пустая директория | — |
| `site/` | `index.html`, `app.js`, `styles.css`, `.gdignore`, `assets/` (31 файл: bg 5, fonts 1, gems 10, obstacles 4, screenshots 3, ui 8), 2,16 МБ | Отслеживается Git (35 файлов); `site/assets` дублирует часть игровых ассетов |
| `Arrange_buildings_on_map_5447eb67_2K.jpg`, `..._786e6060_2K.jpg` | 1,52 МБ и 1,28 МБ (+ `.import`) в корне | Игнорируются `.gitignore` |
| `icon.png` (626 КБ), `icon.svg`, `export_presets.cfg`, `README.md`, `AGENTS.md` | Корневые файлы проекта; `export_presets.cfg` — Android-пресет (`com.shuflyadki.game`, 0.6.1, code 9, arm64-v8a, excludes для `animals/*`, `audio/*`, `builds/*`, `docs/*`, `reports/*`, `tools/*`, `Arrange_buildings_on_map_*`) | Отслеживается Git |
| `.agents/`, `.freebuff/`, `.github/` | `.agents/mcp.json`, `.agents/rules/orchestrator.md`, `.freebuff/project-id`, `.github/workflows/pages.yml` | Отслеживается Git |
| `scenes/{gameplay,meadow,world_map}/.gdkeep` | Пустые маркеры директорий | Отслеживается Git |

---

## 4. Неподключённые ресурсы, заглушки и техдолг

### 4.1. Неиспользуемые ассеты (36 WebP по статическому анализу ссылок, без `.gdkeep`)

- **UI-декор (7):** `assets/biome_select/decor_floral_corner.webp`, `assets/biome_select/decor_vine_corner.webp`, `assets/biome_select/divider_floral.webp`, `assets/level_select/btn_back_wood.webp`, `assets/meadow/ui/title_ornament.webp`, `assets/ui/kit/toggle_off.webp`, `assets/ui/kit/toggle_on.webp`.
- **Существа (29):**
  - карточки наград: `card_pushelepen.webp`, `card_sapun.webp`;
  - устаревшие одиночные позы: `fufachka_{back,emote,walk}.webp`, `nebus_{back,emote,walk}.webp`, `pushelepen_{back,emote,idle,walk}.webp`, `pyltsehvost_{back,emote,walk}.webp`, `sapun_{back,emote,idle,walk}.webp`, `sherstehod_{back,emote,walk}.webp`, `shuflyak_{back,emote,walk}.webp`, `sonechka_emote.webp`, `umerchik_{back,emote,walk}.webp`.
- **Условно-динамические ссылки (по шаблонам):**
  - `WorldMap.gd` формирует `res://assets/meadow/creatures/card_%s.webp` для существ дорожки: есть 6 карточек (`umerchik`, `nebus`, `sherstehod`, `pyltsehvost`, `fufachka`, `shuflyak`), **нет** `card_sonechka.webp` — на вехе 330★ превью карточки в `DrawerOpenPopup` скрывается;
  - `WorldMap.gd` формирует `%s_idle.webp` с fallback на `%s.webp`: для `sonechka` `sonechka_idle.webp` отсутствует, срабатывает fallback на `sonechka.webp`;
  - фон и спрайты слотов/стилей лужайки загружаются из `meadow_1_meadows.json` (42 WebP в `assets/meadow/biome_1/`).
- **Неиспользуемые данные и флаги:**
  - `data/meadows/meadow_items.json` — легаси-прототип, не отслеживается Git, ссылок в коде нет;
  - `data/levels/biome_1/test_045_vine.json`, `test_090_weed.json` — загрузка только через тестовый `_start_level_from_path`, UI-точки входа нет;
  - `GameManager.meadow_tutorial_completed` и `pending_meadow_gift` используются только внутри `GameManager.gd` (логики в сценах нет); `claimed_map_drawers`, `rare_trophies`, `LEGACY_CREATURE_ID_MAP` применяются для совместимости/миграции сохранений.

### 4.2. Заглушки

- **Биомы 2–4 (Джунгли, Зима, Пустыня):** нет JSON-уровней (`data/levels/biome_{2,3,4}/` — только `.gdkeep`), нет сцен лужаек (`MeadowScene.gd` содержит в `BIOME_SCENES` только биом 1 → заглушка «В разработке»), `BiomeSelect._is_biome_content_ready` возвращает false (нет `level_001.json`), `WorldMap` показывает состояние «Уровни для биома «%s» готовятся», `GameplayScene` при попытке загрузки уровня биома 2–4 показывает модалку «Уровень недоступен».
- **`BiomeSelect.gd:882`:** устаревший fallback-текст «WorldMap.tscn ещё не создан. Биом %d выбран.» (достижим только при отсутствии `WorldMap.tscn`, но текст неактуален).
- **`GameplayScene._build_fallback_level`:** процедурный fallback-уровень для биома 1 при отсутствии JSON (страховка, не заглушка UI).
- **Магазин «Усиления»:** продаются только молоток (80 серебра) и перчатка (100 серебра); супер-бустеры (`super_cross`, `super_bomb_5x5`, `super_swarm`) в магазине не продаются — выдаются дорожкой наград и одноразовым попапом в начале уровня.
- **`MeadowScene.gd`:** для биомов ≠ 1 — экран-заглушка «В разработке».

### 4.3. Техдолг и несостыковки

1. **Незакоммиченное состояние:** 209 изменённых файлов (+880 / −592) и 4 неотслеживаемых PNG; HEAD `df58261` (v0.6.1) не включает эти правки (включая свежие `meadows_vine`/`meadows_weed`, `BoardView.gd`, `GameplayScene.gd`, `generate_levels.py`, 187 уровней, `reports/11.1–11.4.md`).
2. **Отсутствие тегов:** релизы v0.1–v0.6.1 существуют только как коммиты и APK в `builds/`, тегов Git нет.
3. **Пробел в звуке:** `button_click` вызывается в `MeadowBiome1.gd:163, 241, 261` и `MeadowHud.gd:131, 535`, но id отсутствует в `AudioManager.SFX_PATHS`, файла `button_click.ogg` нет.
4. **Наследие `sapun` → `sonechka`:** в конфиге ID `sonechka` с `title: "Сапун"`, в `GameManager` есть `LEGACY_CREATURE_ID_MAP["sapun"] = "sonechka"`, `tools/process_creatures.py` до сих пор генерирует `sapun_*` и `card_sapun.webp`; при этом `WorldMap` ожидает `card_sonechka.webp` (файла нет → превью награды 330★ скрыто) и `sonechka_idle.webp` (нет → fallback на `sonechka.webp`).
5. **Расхождение версии:** в шапке меню `MainMenu.gd:107` — «v0.6.1 • Godot 4.7», в окне «О приложении» `MainMenu.gd:210` — «Версия: 0.1.0 (Прототип)»; `export_presets.cfg` — 0.6.1 (code 9).
6. **Повреждённые отчёты:** `reports/7.4.md` и `reports/11.4.md` содержат вместо текста символы `?` (UTF-8 валиден, но содержимое утрачено). По смыслу 7.4 относится к `MeadowsMapLayout.tscn`, 11.4 — к `meadows_weed.webp`.
7. **Устаревшие описания карты мира:** отчёты 3.9, 3.10, 7.0–7.4 описывают старую карту с островами, мостами (`map_bridge_arch.webp`) и сценой `MeadowsMapLayout.tscn`; в текущем дереве этих файлов и ссылок нет — карта мира заменена «шуфляткой» (задачи 8.0–8.3).
8. **История названия:** отчёты 9.1–9.3 переименовали проект в «Шувлядки» (код, данные, сайт, docs), отчёт 10.1 вернул написание «Шуфлядки» по всему репозиторию (кроме исторических отчётов); текущее имя в `project.godot`, `README.md`, `export_presets.cfg` (`package/name = "Шуфлядки"`) и `site/` — «Шуфлядки».
9. **Git-гигиена:** `tools/__pycache__/process_assets.cpython-314.pyc` отслеживается Git вопреки `.gitignore`; `audio/*.wav` отслеживаются; `data/meadows/meadow_items.json` не отслеживается; 4 новых PNG-коллажа не добавлены в Git; `site/assets` дублирует игровые ассеты (`meadows_vine/weed` и др.).
10. **Тяжёлые исходники в репозитории:** `docs/art-direction/raw_flow` + `docs/audio_raw` (~102 МБ в `docs/`), `audio/` (52,4 МБ), а также игнорируемые `animals/` (76,6 МБ) и `builds/` (570 МБ) увеличивают размер рабочей копии; `site/` и `docs/` дополнительно исключены из экспорта только частично (`site/.gdignore`, `export_presets.cfg` исключает `docs/*`, но не `site/*`).
11. **Мёртвые/легаси-ассеты:** 36 неиспользуемых WebP (см. 4.1), 29 из них — в `assets/meadow/creatures/`; `data/meadows/meadow_items.json`; тестовые JSON уровней без входа из UI.
12. **Отсутствие проверок в этом аудите:** статический анализ не заменяет запуск Godot 4.7, тесты и проверку на устройстве; выводы о работоспособности сделаны по чтению кода и данных.

---

## 5. Реестр выполненных отчётов (`reports/`)

Всего 128 файлов `.md` (все в кодировке UTF-8 без BOM; у `7.4.md` и `11.4.md` текстовое содержимое повреждено — заменено на `?`). Порядок — по номерам задач (хронологически); именные отчёты (выполнены 25–26.12.2026) перечислены в конце.

- `0.1.md` (04.12.2026) — инициализация Git, `.gitignore`, переименование концептов и актуализация ссылок в документации.
- `0.2.md` (05.12.2026) — каркас Godot 4: `project.godot`, аудиошины, структура директорий, `MainMenu.tscn`, каталог `meadow_items.json`.
- `0.3.md` (05.12.2026) — атомарное хранилище `SaveStore.gd`, синглтоны `SettingsManager.gd` и `AudioManager.gd`.
- `0.4.md` (05.12.2026) — синглтон прогресса и экономики `GameManager.gd`, регистрация `[autoload]`, правка десериализации лужаек.
- `1.1.md` (05.12.2026) — UI-тема `UiTheme.gd`, главное меню `MainMenu` и модалки «Настройки» / «О приложении».
- `1.2.md` (05.12.2026) — экран выбора биома `BiomeSelect` с горизонтальной каруселью.
- `1.3.md` (05.12.2026) — карта Лугов `WorldMap`, «Дорожка наград Лугов» (6 рубежей), магазин «Усиления», расширение `GameManager`, заглушки `MeadowScene` / `GameplayScene`.
- `2.0.md` (05.12.2026) — бриф ассетов для Gemini Neon и фикс центрирования карточки биома в `BiomeSelect.gd`.
- `2.1.md` (05.12.2026) — правила JSON/гравитации/бонусов/очков в `03_tech_architecture.md`, классы `CellData.gd` и `LevelData.gd`, правка `CARD_GAP`.
- `2.2.md` (05.12.2026) — `BoardModel.gd` часть 1: сетка, генерация, матчи, гравитация с диагоналями, ходы, перемешивание.
- `2.3.md` (05.12.2026) — `BoardModel.gd` часть 2: бонусы, 6 комбо, молоток, перчатка, препятствия, сорняк, очки и звёзды.
- `2.4.md` (05.12.2026) — визуализация поля `BoardView.gd`: модульная рамка, кап 7×7, 6 силуэтов, анимации, ввод, подсказки.
- `2.4a.md` (05.12.2026) — `PieceVisual` и каркас `BoardView`.
- `2.5.md` (05.12.2026) — игровой экран `GameplayScene.gd` и первые 9 JSON-уровней Биома 1.
- `2.5a.md` (05.12.2026) — запрет анимации свайпа для неподвижных клеток и параллельный откат в `BoardView.gd`.
- `2.6.md` (05–06.12.2026) — каталог промптов для Google Flow (Nano Banana Pro).
- `2.7.md` (06.12.2026) — удаление старых дизайнов и полная пересборка промптов от двух эталонов.
- `2.8.md` (06.12.2026) — полное удаление препятствия «Пень» (`stump` / S3).
- `3.1.md` (06.12.2026) — нарезка, очистка хромакея и оптимизация ассетов в WebP.
- `3.2.md` (06.12.2026) — подключение книжного UI-кита (`UiTheme.gd`) и карточек биомов (`BiomeSelect.gd`).
- `3.3.md` — Frameless Storybook UI Polish, full-bleed биомы и слоёное «живое» главное меню.
- `3.4.md` — Multi-Layer Living World Map (историческая карта мира).
- `3.5.md` — иллюстрированное поле, гемы, бустеры, препятствия и HUD геймплея.
- `3.6.md` — технические правки по задаче 3.6 (UTF-8 без BOM, строгая табуляция в изменённых `.gd`).
- `3.7.md` — Hand-Painted UI Buttons & BiomeSelect Overhaul: возврат 9-slice кнопок, чистое размытие, крупные карточки.
- `3.8.md` — чистое главное меню на `card_biome_1_meadows` и сплошной зеркальный `WorldMap`.
- `3.9.md` — извлечение арочного моста `map_bridge_arch.webp` из `bridge.jpg` и интеграция в `WorldMap.gd` (позже заменено шуфляткой).
- `3.10.md` — точные дорожные якоря, соединённые мосты и исправление бейджей боссов в `WorldMap.gd` (историческая карта).
- `3.11.md` — 9-slice деревянные плашки, логотип и колода биомов.
- `3.11a.md` — резьбовые деревянные кнопки в прозрачный WebP (`btn_green.webp`, `btn_cream.webp`).
- `3.12.md` — замена `Rect2.get_end()` на `Rect2.end`.
- `3.13.md` — перекрытия и orphan-фишки в `BoardView.gd`.
- `4.0.md` — проверка доступности бесплатных моделей OpenCode (Codex, `/root`, CLI 2.4.5).
- `4.1.md` — реальная однократная выдача стартового подарка.
- `4.2.md` — свайп по самой карточке биома.
- `4.3.md` — целостность узлов при цепочке падений.
- `4.4.md` — исправление: старый раунд продолжает работать после перезапуска.
- `4.5.md` — выбранный биом не должен подменяться Лугами.
- `4.5.1.md` — повторное включение кнопки биома.
- `4.5.2.md` — недостижимая оранжевая цель уровня 3.
- `4.5.3.md` — сверка цветовых целей всех 20 текущих JSON (только чтение, Codex).
- `4.6.md` — контрольная точка этапа: сводка по отдельным уровням 7–18 (этап завершён частично — малыми задачами 4.6.1–4.6.12).
- `4.6.1.md` — отдельная раскладка уровня 7.
- `4.6.2.md` — уровень 8.
- `4.6.3.md` — уровень 9.
- `4.6.4.md` — уровень 10.
- `4.6.5.md` — уровень 11.
- `4.6.6.md` — уровень 12.
- `4.6.7.md` — уровень 13.
- `4.6.8.md` — уровень 14.
- `4.6.9.md` — уровень 15.
- `4.6.10.md` — уровень 16.
- `4.6.11.md` — уровень 17.
- `4.6.12.md` — уровень 18.
- `5.1.md` (15.12.2026) — заглушка «В разработке» для Лужайки (константа `MEADOW_ITEMS_PATH`).
- `5.2.md` (15.12.2026) — удаление информации о Лужайке/декоре с оставшихся экранов UI.
- `5.3.md` (15.12.2026) — UI Press Juice, анимированные модалки и fade-переходы сцен в `UiTheme.gd`.
- `5.4.md` — перевод модалок меню и переходов на `UiTheme.open_modal` / `close_modal` / `transition_to_scene`.
- `5.5.md` — сброс тряски поля и смещений слоёв в `BoardView.bind_model`.
- `5.6.md` — сигнал `goal_piece_cleared` и полёт иконок целей в `GameplayScene`.
- `5.7.md` — анимация полёта шмеля для ракет-бустеров (`BumblebeeFlyer` в `BoardView.gd`).
- `5.8.md` — сглаживание анимаций крыльев и полёта шмеля в `BoardView.gd`.
- `5.9.md` — интеграция нового прозрачного логотипа `logo_shuflyatki.webp`.
- `6.0.md` — Floral Wooden Button Kit.
- `6.1.md` — увеличение кнопок главного меню на +20%.
- `6.2.md` — исправление пропорций кнопок и устранение искажения 9-slice.
- `6.3.md` — фикс сплющенных кнопок модалок и карточек.
- `6.4.md` — новая скруглённая цветочная панель модалок и широкая зелёная кнопка.
- `6.5.md` — стилизация верхних плашек HUD `WorldMap` и резного шеврона «Назад» (`_ChevronIcon`).
- `6.6.md` — увеличение кнопок «Купить» и 2-рядная карточка бустера в магазине.
- `7.0.md` — World Map Art v2: нарезка листов и переработка раскладки/узлов (историческая карта).
- `7.1.md` — полировка мостов, центрирования «ИГРАТЬ» и отступов HUD.
- `7.2.md` — пиксельно-выверенные координаты карты мира.
- `7.3.md` — редактируемая сцена `MeadowsMapLayout.tscn` и загрузка в `WorldMap.gd` (в текущем дереве сцены нет).
- `7.4.md` — [текст повреждён: `?`] доработка `MeadowsMapLayout.tscn`; сцена и старая карта в проекте отсутствуют.
- `8.0.md` — удаление старых ассетов `assets/world_map/` (38 файлов) и обработка новых ассетов шуфлятки.
- `8.1.md` — «Шуфлятка» Drawer Level-Select; сужение кропа звёзд в `tools/process_assets.py`.
- `8.2.md` — выравнивание сетки, вкладок и нижних кнопок `WorldMap`.
- `8.3.md` — выравнивание верхнего header `WorldMap`.
- `8.4.md` — баланс наград босс-уровней и цен усилений в `GameManager.gd`.
- `8.5.md` — дорожка наград Лугов на 200 уровней / 600 звёзд (15 вех; позже заменена на 24 вехи в 12.2).
- `8.6.md` — супер-бустеры (`super_cross`, `super_bomb_5x5`, `super_swarm`).
- `8.7.md` — удаление тестовых кнопок уровней из Pause modal.
- `8.8.md` — подключение фоновой музыки меню/карты и геймплея (`meadow_tale.ogg`, `meadow_puzzle.ogg`).
- `8.9.md` — подключение SFX (12 id, кэш, хелпер `play_sfx_id`).
- `8.10.md` — Bee SFX для line-бустеров (`rocket_h`, `rocket_v`, `cross`, `multiball`, `screen_clear`).
- `8.11.md` — последовательные SFX удара пчелы по клеткам.
- `8.12.md` — отдельный SFX `multiball` для `multiball` / `screen_clear`.
- `8.13.md` — облегчение сложности ручных уровней 1–5 и генератора.
- `8.14.md` — адаптация UI под высокие экраны 20:9 и увеличение кнопок.
- `9.1.md` — переименование «Шуфлятки» → «Шувлядки» в коде и данных (отменено в 10.1).
- `9.2.md` — замена брендинга «Шуфлятки» → «Шувлядки» на сайте (`site/index.html`).
- `9.3.md` — замена названия «Шуфлятки» → «Шувлядки» в `docs/` (13 Markdown-файлов).
- `10.1.md` — исправление написания названия проекта обратно на «Шуфлядки» по всему репозиторию (кроме исторических отчётов).
- `10.2.md` — переработка расчёта звёзд `compute_stars()` по доле оставшихся ходов.
- `10.3.md` — реактивные звуки цепочек бустеров: пул SFX 8→16, ранний выход при наличии анимированных FX.
- `10.4.md` — увеличение сложности процедурных уровней на ~2% (`density * 1.02`).
- `10.5.md` — замедление и читаемость анимаций супер-бустеров в `BoardView.gd`.
- `10.6.md` — усиление отрисовки лозы и обводки клетки в `BoardView.gd`.
- `10.7.md` — скорректированы пороги звёзд по оставшимся ходам (2★ ≥25%, мин. 5; 3★ ≥45%, мин. 9; при докупке ходов — максимум 2★).
- `11.1.md` — трёхуровневая настройка размеров целей в `_refresh_hud()` `GameplayScene.gd`.
- `11.2.md` — архетипы уровней (`boss`, `gems_only`, `obstacles_only`, `mixed`) и переработка целей в `tools/generate_levels.py`.
- `11.3.md` — обновление `meadows_vine` и чистка отрисовки лозы (+ копия в `site/assets/obstacles/meadows_vine.webp`).
- `11.4.md` — [текст повреждён: `?`] обработка `meadows_weed.jpg` → `assets/obstacles/meadows_weed.webp` (256×256) и копия в `site/assets/obstacles/meadows_weed.webp`.
- `11.5.md` — сцена Лужайки Биома 1 (`MeadowBiome1.gd`, `MeadowBase.gd`) и роутер `MeadowScene`.
- `11.6.md` — кристальная чёткость табличек слотов (`SIGN_SUPERSAMPLE = 3.0`) и просторная вёрстка попапа/меню.
- `11.7.md` — переделка `MeadowHud.gd` под минималистичный HUD и UI-кит `assets/meadow/ui/`.
- `12.1.md` — ребаланс констант декора, умный дроп редких зданий и коллекция существ в `GameManager.gd`.
- `12.2.md` — звёздная дорожка наград: 24 вехи 10–600★, поля `rare_slot_pool` и `unlock_creature`.
- `12.3.md` — блокировка платформ за звёзды, финальные цены 6000 и терминология «здания участка» (обновлён `meadow_1_meadows.json`).
- `12.4.md` — синхронизация GDD лужайки (`04_biome_meadows.md`) и экономики с финальной реализацией.
- `12.5.md` — скрытие имён существ в дорожке наград (7 вех: 30, 90, 160, 240, 330, 450, 550★).
- `12.6.md` — индикатор неполученных наград на кнопке дорожки (`_stars_badge`).
- `13.1.md` — синхронизация имён/ID существ (8 существ в `meadow_1_meadows.json`) и карточка в `DrawerOpenPopup`.
- `13.2.md` — обновление существ, метаданных анимаций и превью в наградах.
- `13.3.md` — кнопка и модальное окно «Коллекция существ» (сигнал `creature_emote_requested`).
- `13.4.md` — живое анимированное существо на лужайке (`MeadowCreature.gd`).
- `13.5.md` — полноэкранный оверлей фирменной эмоции (`CreatureEmoteOverlay.gd`).
- `13.6.md` — отдельные атласы эмоций из видео (`tools/process_creature_videos.py`).
- `13.7.md` — масштаб и навигация существ, чистый оверлей эмоции.
- `13.8.md` — исправление лап Пушелепеня и граф тропинок для существ (`ping_pong` в `process_creature_videos.py`).
- `13.9.md` — скрытие силуэта и имени закрытых существ в коллекции (`???` вместо имени и превью).
- `13.10.md` — тач-скролл в окнах коллекции/зданий и блокировка камеры за модалками (`modal_state_changed`).
- `audio_sfx.md` (25.12.2026) — стартовые CC0 SFX для `assets/audio/` (подбор и обработка 13 звуков).
- `audio_bee_sfx.md` (25–26.12.2026) — CC0/PD SFX шмеля/пчелы `assets/audio/sfx/bee.ogg`: проверка лицензий, отбор кандидатов, перезапись.
- `drawer_open_popup.md` — ассеты наградных ящиков (`tools/process_assets.py`, секция Reward Drawers) и реализация `DrawerOpenPopup.gd` (иконки тиров, шкафчик, размытие, карточка).
- `mobile_fixes_1.md` — правки по тесту на телефоне: системная кнопка «Назад», скролл окна наград, увеличенные кнопки/звёзды/HUD, нижние кнопки, окно паузы, кнопки главного меню, `attach_back_label`.
- `site_redesign.md` — редизайн лендинга в одностраничный макет с живыми скриншотами.
