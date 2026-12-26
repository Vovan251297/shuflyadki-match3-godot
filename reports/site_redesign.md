# Отчёт: перестройка лендинга в site/ (одноэкранный сайт)

- **Исполнитель:** opencode/flint-v1.1-free (ревью и точечные правки: Antigravity)
- **Статус:** Выполнено

## Что сделано
1. `site/index.html` переписан: одноэкранный лендинг (min-height: 100vh), одна `<main>`, два столбца по центру на десктопе (max-width: 1080px) и один столбец на мобильном. Удалены все старые секции: мини-поле, биомы, бонусы, шуфлятки, дорожная карта, шапка с навигацией и футер.
2. Левая колонка: компактная строка с иконкой `assets/ui/app_icon.png` (48x48), логотип `assets/ui/logo_shuflyatki.webp` (fetchpriority="high"), единственный `<h1>`, описание из двух предложений, кнопка «Скачать последнюю APK» (зелёная, #2e6b35, data-release-link="primary") и вторичная кнопка «GitHub», строка метаданных релиза (`data-release-meta`) и ссылка «Все релизы».
3. Правая колонка: рамка телефона (aspect-ratio: 9/16, высота до 560px на десктопе) с главным `<img id="screen-main">` (assets/screenshots/screen_gameplay.webp, width=540, height=960, fetchpriority="high") и тремя кнопками-переключателями (`role="tablist"`): Геймплей, Уровни, Меню.
4. `site/styles.css` переписан: фон `assets/bg/bg_menu_base.webp` с оверлеем #fbf5e6, локальный шрифт `assets/fonts/Nunito-Variable.ttf`, текст #2d1b10 / #3b2316, стили кнопок, рамки телефона, табов, `:focus-visible`, `cursor: pointer`, `prefers-reduced-motion`.
5. `site/app.js` переписан: переключение трёх скриншотов по клику (src, alt, aria-selected, класс is-active) и автоподтяжка последнего релиза через GitHub API (первый .apk в release.assets, обновление href и текста кнопки [data-release-link="primary"] на "Скачать APK <tag_name>", обновление [data-release-meta] текстом "Последний релиз: <tag_name> · <asset.name> · <размер в МБ с запятой>"; при ошибке: fallback-ссылка /releases/latest и текст "Последняя версия доступна в GitHub Releases").

## Изменённые файлы
- site/index.html
- site/styles.css
- site/app.js
- reports/site_redesign.md

## Проверки
- Godot CLI и браузерные тесты не запускались.
