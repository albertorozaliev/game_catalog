# Каталог компьютерных игр — выпускная работа Flutter Web

Адаптивный клиент Flutter и REST API Node.js/SQLite. Подготовлены релизы JavaScript и Wasm, автоматические проверки и конфигурация публикации.

На страницах «Статистика» и «Пользователи и роли» администратору доступен «Экспорт в PDF». Скачивается файл с текущими загруженными данными, датой формирования, таблицей и номерами страниц. Кириллица поддерживается встроенными шрифтами Roboto (лицензия Apache 2.0 в `assets/fonts`). Генератор PDF загружается отложенно при первом экспорте.

## Запуск релиза

Требуются Flutter **3.35.4 / Dart 3.9.2**, Node.js **22.13+**, Chrome.

```powershell
./tool/build_release.ps1
./tool/serve_release.ps1
```

Открыть <http://localhost:7357/game_catalog/>. Прямая ссылка: <http://localhost:7357/game_catalog/#/games/1>. Сборка статическая; Node.js обслуживает её файлы и `/api`. База демонстрации хранится в `build/demo.sqlite`, рабочая `server/catalog.sqlite` не затрагивается.

Тестовые учётные записи (только учебные данные):

| Роль | Почта | Пароль |
|---|---|---|
| Пользователь | user@example.com | User123! |
| Работник | worker@example.com | Worker123! |
| Администратор | admin@example.com | Admin123! |

## Проверки

```powershell
dart format --output=none --set-exit-if-changed lib test tool
flutter analyze
flutter test --coverage
npm test --prefix server
npm ci
npm run test:web
npm run measure
```

`test:web` использует временную базу в памяти, меняет ширину живого окна 360 → 768 → 1280 → 1920 и сохраняет снимки в `docs/screenshots`. Установленный Chrome используется по умолчанию. В Linux CI: `npx playwright install --with-deps chromium` и `BROWSER_CHANNEL=chromium`. `measure` дополнительно требует сохранённую исходную сборку `build/baseline`; она создана перед изменениями в ходе этой работы.

## Публикация

1. Репозиторий содержит `render.yaml` и `Dockerfile` для клиента и API на одном домене. [Создать Render Blueprint](https://dashboard.render.com/select-repo?type=blueprint) и выбрать этот репозиторий, ветку `main`, бесплатный план.
2. Ожидать успешного GitHub Actions `Test, build and deploy` и Render deploy. `autoDeployTrigger: checksPass` публикует изменения `main` только после проверок. Дополнительно можно задать секрет GitHub `RENDER_DEPLOY_HOOK`; без него используется автодеплой Blueprint.
3. Открыть выданный Render HTTPS-домен с `/game_catalog/`, проверить `/api/health`, вход и `/#/games/1` после обновления. Внести фактическую публичную ссылку в отчёт. До успешного развёртывания пункты 6 и 15 задания не считаются подтверждёнными.

`API_BASE_URL` — параметр компиляции. Значение `same-origin` берёт домен из адреса браузера; для отдельного API передайте его HTTPS-адрес. `BASE_HREF=/game_catalog/` задан при сборке Docker. Маршруты используют штатную hash-стратегию Flutter, поэтому фрагмент после `#` не отправляется хостингу. Сервер также возвращает `index.html` для путей приложения, а отсутствующие ресурсы — с настоящим 404.

Для раздельных доменов у API задайте `CLIENT_ORIGIN` со списком разрешённых источников через запятую. В производстве включён `NODE_ENV=production`, отключающий тестовые параметры ошибок и задержек. Wasm обслуживается как `application/wasm`, JavaScript — с корректным MIME; COOP/COEP позволяют многопоточный Wasm. HTML и ресурсы требуют проверки свежести (`Cache-Control: no-cache`). Service Worker отключён, чтобы старая версия не скрывала результаты публикации.

Бесплатный Render засыпает после простоя и не сохраняет локальную SQLite между перезапусками. Для долговременной эксплуатации нужен постоянный диск/внешняя БД и собственные учётные записи вместо демонстрационных. Платные услуги этой конфигурацией не создаются.

## Отчёт и доказательства

Открыть [docs/report.html](docs/report.html) в браузере; можно распечатать в PDF. Метрики — `docs/build-metrics.json`, проверка браузера — `docs/browser-results.json`, покрытие — `coverage/lcov.info`. Обычная и Wasm-сборки находятся в `build/js-release` и `build/wasm`.

При необходимости повторно сформировать HTML-отчёт после измерений: `node tool/write_report.cjs`.
