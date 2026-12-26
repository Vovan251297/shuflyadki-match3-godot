# Отчёт: правки по результатам теста на телефоне

- **Исполнитель:** Antigravity (Gemini)
- **Статус:** Выполнено

## Что сделано
1. **Системная кнопка «Назад» (Android):** в `autoload/GameManager.gd` отключено автозакрытие (`get_tree().quit_on_go_back = false`), добавлена обработка `NOTIFICATION_WM_GO_BACK_REQUEST` во всех сценах (`MainMenu`, `BiomeSelect`, `WorldMap`, `MeadowScene`, `GameplayScene`) с пошаговым закрытием модалок/паузы и возвратом на предыдущий экран.
2. **Пролистывание окна наград:** в `scenes/world_map/WorldMap.gd` для карточек `RewardCard` выставлен `MOUSE_FILTER_IGNORE`, для кнопки «Забрать» — `MOUSE_FILTER_PASS`, для `_track_list` — `MOUSE_FILTER_PASS`, задан `scroll_deadzone = 12` и сброс `scroll_vertical = 0` при открытии.
3. **Верхние кнопки «Назад» и звёзды:** увеличены кнопка «Назад» до `144×144` (`WorldMap`, `BiomeSelect`, `MeadowScene`) и кнопка звёзд до `204×114` (иконка `40×40`, шрифт `38`) с подстройкой высоты шапки.
4. **Нижние кнопки на экране выбора уровня:** увеличен шрифт кнопок «Лужайка» и «Усиления» с `36` до `50`, иконки увеличены с `48×48` до `62×62`.
5. **Окно паузы и стрелка «На карту»:** увеличены кнопки паузы до `540×144` и шрифты до `46`/`44`; в `scenes/common/UiTheme.gd` добавлен `attach_back_label`, заменивший юникодный символ `←` на векторный шеврон во всех кнопках возврата.
6. **Кнопки главного меню:** увеличены «Играть» (`760×224`, шрифт `62`), «Настройки» и «О приложении» (`660×192`, шрифт `50`).

## Изменённые файлы
- `autoload/GameManager.gd`
- `scenes/common/UiTheme.gd`
- `scenes/main_menu/MainMenu.gd`
- `scenes/world_map/BiomeSelect.gd`
- `scenes/world_map/WorldMap.gd`
- `scenes/meadow/MeadowScene.gd`
- `scenes/gameplay/GameplayScene.gd`

## Проверки
- Godot CLI, сборки и тесты не запускались. Проверены кодировка UTF-8 без BOM и табуляция.
