# Отчёт: стартовые CC0 SFX для `assets/audio/`

## 1. Исполнитель
- Агент/модель: `iceman-free` (OpenCode, provider opencode; model id: iceman-free).
- Дата выполнения: 2026-12-25.
- Ограничения соблюдены: Godot CLI/тесты/билды/линтеры/typecheck/`git commit` не запускались; `project.godot`, `data/*`, `scenes/*`, исторические `reports/*` не изменялись. `autoload/AudioManager.gd` и сцены читались только для аудита.

## 2. Аудит `autoload/AudioManager.gd` и вызовов в `scenes/`

### Что ожидает/загружает `AudioManager.gd`
- Файл: `autoload/AudioManager.gd`.
- Жёстко заданных путей/имён аудиофайлов, констант с `res://assets/audio/`, preload/load вызовов **нет**.
- API:
  - `play_music(stream: AudioStream, restart_if_same: bool = false)` — проигрывает переданный `AudioStream` в музыкальном плеере (bus `Music`).
  - `play_sfx(stream: AudioStream, pitch_scale: float = 1.0, volume_db: float = 0.0)` — проигрывает переданный `AudioStream` в пуле из 8 SFX-плееров (bus `SFX`).
  - `play_cascade_sfx(stream: AudioStream, cascade_step: int, volume_db: float = 0.0)` — вызывает `play_sfx` с `pitch_scale = 1.0 + 0.1 * max(0, cascade_step)`.
- Итого: код **не ожидает и не загружает** конкретные файлы из `res://assets/audio/`; он ожидает, что вызывающий код передаст `AudioStream` (или `null`).

### Фактические вызовы `AudioManager.*` в `scenes/`
Найдено 4 вызова, все в `scenes/gameplay/BoardView.gd`, все передают `null` (звук не проигрывается):
1. `scenes/gameplay/BoardView.gd:1473` — `AudioManager.play_cascade_sfx(null, 2)`
2. `scenes/gameplay/BoardView.gd:1523` — `AudioManager.play_cascade_sfx(null, 3)`
3. `scenes/gameplay/BoardView.gd:1542` — `AudioManager.play_cascade_sfx(null, 2)`
4. `scenes/gameplay/BoardView.gd:1972` — `AudioManager.play_cascade_sfx(null, model.cascade_step)`

### Вывод аудита
- Конкретных имён/ключей SFX, которые код уже требует, нет.
- Подготовлен минимальный стартовый набор SFX по именам из задачи (в `assets/audio/sfx/*.ogg`), чтобы их можно было быстро подключить в код при следующей интеграции.

## 3. Источники (CC0 / Public Domain) и проверка лицензии

Все использованные исходники — из пакетов Kenney (CC0 1.0 Universal, Public Domain Dedication).

| Пакет | Страница (source URL) | Лицензия на странице | Прямая отметка |
|---|---|---|---|
| UI Audio | https://kenney.nl/assets/ui-audio | CC0 | Страница содержит ссылку на https://creativecommons.org/publicdomain/zero/1.0/ и текст "CC0 License" / "free, CC0 licensed!" |
| Interface Sounds | https://kenney.nl/assets/interface-sounds | CC0 | Страница содержит ссылку на https://creativecommons.org/publicdomain/zero/1.0/ и текст "CC0 License" / "free, CC0 licensed!" |
| Impact Sounds | https://kenney.nl/assets/impact-sounds | CC0 | Страница содержит ссылку на https://creativecommons.org/publicdomain/zero/1.0/ и текст "CC0 License" / "free, CC0 licensed!" |
| RPG Audio | https://kenney.nl/assets/rpg-audio | CC0 | Страница содержит ссылку на https://creativecommons.org/publicdomain/zero/1.0/ и текст "CC0 License" / "free, CC0 licensed!" |

Подтверждение CC0 (проверено по HTML страниц Kenney): `<a href='https://creativecommons.org/publicdomain/zero/1.0/' ...>CC0 License</a>` и мета-описание "Download this package ... for free, CC0 licensed!".

Скачивание выполнено через официальный механизм Kenney (`/download-link/{id}` с referer на страницу ассета) 2026-12-25; архивы сохранены в `docs/audio_raw/`:
- `docs/audio_raw/ui-audio.zip`
- `docs/audio_raw/interface-sounds.zip`
- `docs/audio_raw/impact-sounds.zip`
- `docs/audio_raw/rpg-audio.zip`

Полные распакованные пакеты (альтернативные кандидаты) сохранены в:
- `docs/audio_raw/ui-audio/`
- `docs/audio_raw/interface-sounds/`
- `docs/audio_raw/impact-sounds/`
- `docs/audio_raw/rpg-audio/`

## 4. Обработка и нормализация

Инструмент: `ffmpeg` (ffmpeg-8.1.1-full_build, WinGet) / `ffprobe`.
Для каждого выбранного файла:
- обрезка тишины в начале/конце (`silenceremove`, порог -45 dB);
- для части звуков — укорочение по длительности + fade-out (см. таблицу/примечания);
- нормализация пика до ~`-1 dB` (двухпроходно: `volumedetect` + `volume`);
- конвертация в моно OGG Vorbis (`-ar 44100 -ac 1 -c:a libvorbis -q:a 5`).

## 5. Маппинг: целевой файл → исходник → длительность/формат

| Целевой файл в `assets/audio/sfx/` | Исходный файл (из `docs/audio_raw/`) | Длительность | Формат | Примечание |
|---|---|---:|---|---|
| `ui_click.ogg` | `ui-audio/Audio/click1.ogg` | 0.050 с | OGG Vorbis, 44.1 kHz, mono | Мягкий лёгкий UI-клик. |
| `drawer_open.ogg` | `interface-sounds/Audio/open_002.ogg` | 0.321 с | OGG Vorbis, 44.1 kHz, mono | Мягкий звук открытия/выдвижения. |
| `swap.ogg` | `rpg-audio/Audio/cloth2.ogg` | 0.268 с | OGG Vorbis, 44.1 kHz, mono | Лёгкий swoosh/слайд (укорочен, fade-out). |
| `invalid_swap.ogg` | `impact-sounds/Audio/impactSoft_medium_000.ogg` | 0.125 с | OGG Vorbis, 44.1 kHz, mono | Мягкий приглушённый bump. |
| `match.ogg` | `interface-sounds/Audio/drop_002.ogg` | 0.089 с | OGG Vorbis, 44.1 kHz, mono | Лёгкий pop; хорошо сочетается с pitch +0.1 на каскад. |
| `rocket.ogg` | `rpg-audio/Audio/drawKnife1.ogg` | 0.179 с | OGG Vorbis, 44.1 kHz, mono | Короткий swipe/whoosh-заменитель (укорочен, fade-out; исходник тихий, нормализован). |
| `bomb.ogg` | `impact-sounds/Audio/impactSoft_heavy_000.ogg` | 0.511 с | OGG Vorbis, 44.1 kHz, mono | Мягкий punchy thud/boom. |
| `bee.ogg` | `interface-sounds/Audio/pluck_002.ogg` | 0.103 с | OGG Vorbis, 44.1 kHz, mono | Лёгкий chime/trill fallback (не жужжание; см. примечания). |
| `crate_hit.ogg` | `impact-sounds/Audio/impactWood_medium_002.ogg` | 0.181 с | OGG Vorbis, 44.1 kHz, mono | Чёткий деревянный impact/crack. |
| `grass_pop.ogg` | `impact-sounds/Audio/footstep_grass_001.ogg` | 0.143 с | OGG Vorbis, 44.1 kHz, mono | Мягкий травяной rustle/pop (укорочен, fade-out). |
| `win.ogg` | `interface-sounds/Audio/confirmation_002.ogg` | 0.520 с | OGG Vorbis, 44.1 kHz, mono | Короткий позитивный chime. |
| `lose.ogg` | `interface-sounds/Audio/minimize_004.ogg` | 0.411 с | OGG Vorbis, 44.1 kHz, mono | Мягкий приглушённый down-chime. |

## 6. Что не подобрано / требует ручного выбора

- **Фоновая музыка Meadows (луга)** — не подбиралась и не скачивалась. В GDD (`docs/gdd/07_audio_haptics_and_android.md`) музыка описана как отдельная шина `Music`, но конкретные файлы/источники для Meadows не зафиксированы в `AudioManager.gd`. По задаче упомянуть: музыка для Meadows требует ручного выбора/генерации (например, Flow Music / другой CC0-источник с проверенной лицензией). В `assets/audio/music/` только `.gdkeep`.
- **`bee`** — в скачанных CC0-паках Kenney не нашлось явного "пчелиного жужжания"; использован мягкий chime/trill fallback (`pluck_002.ogg`). При желании можно заменить на CC0 buzz/trill из другого проверенного источника.
- **`rocket`** — готового "whoosh" в выбранных паках не было; использован короткий swipe (`drawKnife1.ogg`) как нейтральный заменитель. Можно заменить на более "воздушный" whoosh из CC0-пака при ручном прослушивании.
- Код сейчас передаёт `null` во все `AudioManager.play_cascade_sfx(...)` вызовы (`BoardView.gd`), поэтому для звучания потребуется отдельная интеграция (подключение `preload/load` и передача стримов) — это вне текущей задачи и не выполнялось.

## 7. Расположение файлов

- Стартерные SFX (готовые к использованию): `assets/audio/sfx/*.ogg` (12 файлов).
- Сырые CC0-паки и альтернативные кандидаты: `docs/audio_raw/*.zip` и распакованные папки `docs/audio_raw/<pack>/Audio/`.
- Музыка: `assets/audio/music/.gdkeep` (без изменений).
