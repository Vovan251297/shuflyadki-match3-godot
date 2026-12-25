# Отчёт: CC0/PD SFX шмеля/пчелы (`assets/audio/sfx/bee.ogg`)

## 1. Исполнитель
- Агент/модель: `iceman-free` (OpenCode, provider opencode; model id: iceman-free).
- Дата выполнения: 2026-12-25.
- Ограничения соблюдены: Godot CLI/тесты/билды/линтеры/typecheck/`git commit` не запускались; `project.godot`, `autoload/*`, `data/*`, `scenes/*`, исторические `reports/*` не изменялись. Перезаписан только `assets/audio/sfx/bee.ogg`.

## 2. Поиск и проверка лицензий

Проверялись публичные источники с CC0/Public Domain. Лицензия подтверждалась на странице конкретного файла (Wikimedia Commons API `extmetadata` + страница файла; страница OpenGameArt-пака; страница Freesound).

Отсеянные (не CC0/PD) кандидаты, обнаруженные при поиске:
- `Hummelflug.ogg` (Wikimedia Commons, автор Isiwal) — лицензия **CC BY-SA 4.0** (не подходит).
- `Zumbido_de_abejorro.wav` (Wikimedia Commons, автор Luis Alvaz) — лицензия **CC BY-SA 4.0** (не подходит).

Freesound: оригинальные скачивания требуют логин (проверено прямым запросом к `/download/` — редирект на login). Для CC0-кандидата Breviceps скачан HQ preview с `cdn.freesound.org` (прямая загрузка без логина); лицензия CC0 подтверждена на странице звука.

## 3. Скачанные кандидаты (исходники)

| Файл (исходник в `docs/audio_raw/bee_candidates/`) | Source URL (страница / файл) | Подтверждение лицензии | Ориг. длительность | Обработ. длительность |
|---|---|---|---:|---:|
| `commons_bombus_buzz.ogg` | Страница: https://commons.wikimedia.org/wiki/File:Bombus_buzz.ogg ; файл: https://upload.wikimedia.org/wikipedia/commons/c/ca/Bombus_buzz.ogg | **Public Domain** (Wikimedia extmetadata: `LicenseShortName=Public domain`, `Copyrighted=False`, `AttributionRequired=false`; автор Mysid, own recording). | 10.868 с | 0.600 с |
| `commons_hummel_bee_pdsounds.ogg` | Страница: https://commons.wikimedia.org/wiki/File:Hummel_bee.ogg ; файл: https://upload.wikimedia.org/wikipedia/commons/c/c6/Hummel_bee.ogg ; источник записи: http://www.pdsounds.org/sounds/hummel_bee | **Public Domain** (released into the public domain by author soerena / pdsounds.org; Wikimedia extmetadata: `Public domain`, `Copyrighted=False`). | 44.069 с | 0.600 с |
| `oga_delta12_bee_2.ogg` | Страница пака: https://opengameart.org/content/rpg-sound-effect-pack ; файл: https://opengameart.org/sites/default/files/bee_2.ogg | **CC0** (страница пака: License(s) = CC0; автор Delta12 Studio). | 0.557 с | 0.550 с |
| `freesound_466795_breviceps_bumblebee_hq.mp3` | Страница: https://freesound.org/people/Breviceps/sounds/466795/ ; скачан HQ preview: https://cdn.freesound.org/previews/466/466795_9159316-hq.mp3 (оригинал WAV требует login) | **CC0 / Public Domain** (страница: "As always: My sounds are Public Domain (CC0) and for everyone to use."). | 4.155 с (preview) | 0.600 с |

Дополнительно сохранён предыдущий fallback: `docs/audio_raw/bee_candidates/bee_fallback_pluck.ogg` (бывший `assets/audio/sfx/bee.ogg`, плuck/chime fallback из Kenney Interface Sounds, CC0).

## 4. Обработка (ffmpeg)

Инструмент: `ffmpeg` 8.1.1-full_build / `ffprobe`.
Пайплайн для обработанных preview:
- вырезка короткого сегмента (0.55–0.60 с) из исходника;
- удаление тишины по краям (`silenceremove`, порог -45 dB; для очень тихого OGA-исходника — без агрессивного silenceremove, чтобы не удалить сигнал);
- fade-in 0.03 с, fade-out 0.10 с;
- нормализация пика до ~`-1 dB` (`volumedetect` + `volume`);
- конвертация в mono OGG Vorbis, 44.1 kHz, `-c:a libvorbis -q:a 5`.

Обработанные файлы: `docs/audio_raw/bee_candidates/processed/`
- `bee_oga_delta12.ogg` (0.550 с, peak ~ -1.3 dB, 9359 B) — исходник был очень тихим (max -38 dB), усилен на ~37.5 dB.
- `bee_commons_bombus_buzz.ogg` (0.600 с, peak ~ -1.6 dB, 9669 B)
- `bee_commons_hummel_pdsounds.ogg` (0.600 с, peak ~ -1.9 dB, 11019 B)
- `bee_freesound_breviceps_466795.ogg` (0.600 с, peak ~ -1.1 dB, 10120 B)

## 5. Что выбрано в `assets/audio/sfx/bee.ogg`

В `assets/audio/sfx/bee.ogg` помещён файл: **`bee_commons_bombus_buzz.ogg`** (источник: `commons_bombus_buzz.ogg`, Wikimedia Commons, автор Mysid).

Причина выбора:
- реальная запись шмеля (Bombus) в полёте — тёплый низко-средний гул, без резкого «комариного» писка;
- лицензия максимально чистая для использования: **Public Domain** (собственная запись автора, помечена PD на Wikimedia);
- после обрезки/фейдов даёт короткий уютный бустерный SFX в целевом диапазоне ~0.6 с;
- не требует атрибуции (PD), в отличие от CC BY/CC BY-SA кандидатов.

## 6. Примечание

Все готовые к прослушиванию альтернативы лежат в `docs/audio_raw/bee_candidates/processed/` — можно быстро заменить `assets/audio/sfx/bee.ogg` любым из них. Предыдущий pluck-fallback сохранён как `docs/audio_raw/bee_candidates/bee_fallback_pluck.ogg`.
