const fs = require('node:fs');
const metrics = JSON.parse(fs.readFileSync('docs/build-metrics.json'));
const browser = JSON.parse(fs.readFileSync('docs/browser-results.json'));
const escape = text => String(text).replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;').replaceAll('"', '&quot;');
const mb = bytes => (bytes / 1048576).toFixed(2);
const sec = ms => (ms / 1000).toFixed(3);
const [before, js, wasm] = metrics.results;
const publicUrl = process.env.PUBLIC_URL || '';
const published = publicUrl ? `<a href="${escape(publicUrl)}">${escape(publicUrl)}</a>` : '<strong>Ожидает публикации: публичное развёртывание версии PocketBase не подтверждено.</strong> Публичный адрес ещё не получен; пункты 6 и 15 не считаются подтверждёнными.';
const shots = fs.readdirSync('docs/screenshots').filter(name => name.endsWith('.png') && !name.startsWith('failure') && !/-(games|developers|genres|publishers|players)-1(-|\.)/.test(name));
const groups = [...new Set(shots.filter(name => /-(360|1280)\.png$/.test(name)).map(name => name.replace(/-(360|1280)\.png$/, '')))];
const workflow = fs.readFileSync('.github/workflows/release.yml', 'utf8');
const rows = [
  ['1', 'Адаптивность и консоль', `Проверено ${browser.checked.length} сочетаний экран/ширина в Chrome ${browser.browser}. Ошибок: ${browser.consoleErrors.length}; предупреждений: ${browser.consoleWarnings.length}. Flutter-тесты дополнительно проверяют RenderFlex overflow.`],
  ['2', 'Карточки и нижняя навигация', '360: одна колонка и NavigationBar. 768: две колонки, NavigationRail. 1280: DataTable и extended NavigationRail. 1920: ширина основной области не больше 1520 px.'],
  ['3', 'Релиз и локальный запуск', 'Обе сборки созданы flutter build web --release; проверены через HTTP, а не file://. Скрипт запуска: tool/serve_release.ps1.'],
  ['4', 'Статический анализ и формат', 'flutter analyze: No issues found. dart format --output=none --set-exit-if-changed lib test tool: 0 changed.'],
  ['5', 'Снимки основных экранов', 'Списки, карточки записей, создание и редактирование всех пяти сущностей, вход, регистрация, роли, статистика, отказ в доступе, рабочее место. Снимки 360 и 1280 приведены ниже.'],
  ['6', 'Публичная ссылка', publicUrl ? 'Опубликовано: ссылка приведена выше.' : 'Не завершено: конфигурация готова, но сервис ещё не создан в аккаунте хостинга.'],
  ['7', 'Подкаталог и прямая ссылка', '--base-href=/game_catalog/. Пример: /game_catalog/#/games/000000000000001. Переход и reload проверены локально. Публичная проверка — после публикации.'],
  ['8', 'API при сборке', 'String.fromEnvironment("API_BASE_URL"). В релизе same-origin разрешается в Uri.base.origin; отдельный HTTPS API можно задать тем же параметром. В lib нет зашитого адреса API.'],
  ['9', 'JavaScript и Wasm', 'Собраны и измерены оба варианта; см. таблицу и методику ниже.'],
  ['10', 'Модульные тесты', '38: валидаторы, модели, права ролей, пагинация, HTTP-репозиторий и PDF. Экспорт проверяется на пустых данных, кириллице, снимке данных и таблице из 120 пользователей.'],
  ['11', 'Настройки хостинга', 'Подкаталог, MIME Wasm/JS, проверка свежести кэша, HTTPS, COOP/COEP, API на том же домене, production-режим. См. пояснения ниже.'],
  ['12', 'Виджетные тесты', '18: загрузка, пустой ответ, ошибка и повтор, валидация, скрытие действий, роли, клавиатура, четыре ширины, живое изменение размеров и экспорт PDF.'],
  ['13', 'Оптимизация', `Размер JS-комплекта уменьшен с ${mb(before.bytes)} до ${mb(js.bytes)} MiB (${((1-js.bytes/before.bytes)*100).toFixed(2)}%). Удалены отладочные .symbols; генератор PDF загружается отложенно.`],
  ['14', 'Начальная загрузка', 'web/index.html содержит название и CSS-индикатор. Заглушка удаляется по flutter-first-frame. При сбое/таймауте предлагается повтор. Учитывается prefers-reduced-motion.'],
  ['15', 'CI/CD', publicUrl ? 'Workflow приведён ниже; публикация из main настроена.' : 'Файлы workflow и Render Blueprint готовы. Факт автоматической публикации требует подключения Render и успешного первого запуска.'],
  ['16', 'Доступность', 'Обход WidgetOrderTraversalPolicy, фокусируемые Material-контролы, подсказки кнопок со значками. Проверены Tab → почта → пароль и вход Enter в браузере; отдельный виджетный тест проверяет порядок и валидацию.'],
  ['17', 'Отключение сервера', 'Запросы к API блокировались в Chrome. Появляется сообщение и «Повторить»; после восстановления список загружается без reload. Сбой refresh не удаляет сессию. POST автоматически не повторяется.'],
];
const html = `<!doctype html><html lang="ru"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Практическая работа №6 — Каталог игр</title><style>
body{font:16px/1.6 system-ui,sans-serif;color:#231c32;background:#faf8ff;margin:0}main{max-width:1180px;margin:auto;padding:40px 24px}h1,h2,h3{line-height:1.2}h1{font-size:36px}h2{margin-top:48px}table{width:100%;border-collapse:collapse;background:white}td,th{padding:12px;border:1px solid #ded7ea;text-align:left;vertical-align:top}th{background:#ece5f7}code,pre{font:13px/1.5 ui-monospace,monospace}pre{padding:20px;overflow:auto;background:#211a30;color:#f5edff;border-radius:12px}.note{padding:20px;background:#eee7fa;border-radius:12px}.shots{display:grid;grid-template-columns: minmax(180px,360px) minmax(0,1fr);gap:20px;align-items:start}img{width:100%;border:1px solid #ddd;border-radius:10px}figure{margin:0}figcaption{font-size:13px}a{color:#57318c}@media(max-width:700px){.shots{grid-template-columns:1fr}table{font-size:13px}td,th{padding:6px}main{padding:24px 12px}}@media print{body{background:white}main{padding:0}h2,h3{break-after:avoid}.shots{break-inside:avoid}pre{white-space:pre-wrap}a{color:inherit}}
</style><main><p>Практическая работа №6 • Flutter Web • 10 декабря 2026</p>
<h1>Подготовка приложения к демонстрации и публикации</h1>
<p>Приложение «Каталог компьютерных игр». Цель — адаптивный интерфейс, релиз, публикация, автоматические проверки и тестирование.</p>
<div class="note"><b>Ссылка на приложение:</b> ${published}</div>
<p>Исходный репозиторий: <a href="https://github.com/albertorozaliev/game_catalog">albertorozaliev/game_catalog</a>. Инструменты: Flutter 3.35.4, Dart 3.9.2, Node.js 22.19.0, Chrome ${browser.browser}, Windows. Результаты измерений получены локально; они не являются измерениями внешнего хостинга.</p>
<h2>Соответствие требованиям</h2><table><tr><th>№</th><th>Требование</th><th>Результат и доказательство</th></tr>${rows.map(row=>'<tr>'+row.map(value=>`<td>${escape(value)}</td>`).join('')+'</tr>').join('')}</table>
<h2>Размер и первая загрузка</h2>
<table><tr><th>Вариант</th><th>Файлы</th><th>Размер, MiB</th><th>Сумма gzip, MiB</th><th>Первый кадр, медиана, с</th></tr>${metrics.results.map((r,i)=>`<tr><td>${['Исходный JS до оптимизации','JS после оптимизации','Wasm после оптимизации'][i]}</td><td>${r.files}</td><td>${mb(r.bytes)}</td><td>${mb(r.gzipBytes)}</td><td>${sec(r.medianFirstFrameMs)}</td></tr>`).join('')}</table>
<p>Методика: пять новых браузерных контекстов для каждого варианта, пустое хранилище и отключённый HTTP-кэш. Окно 1280×900. Через Chrome DevTools Protocol задано 10 Мбит/с и 40 мс задержки. Отсчёт от навигации до события <code>flutter-first-frame</code> (первый экран входа). Ресурсы отдаются локальным HTTP-сервером без сжатия. gzip — отдельная оценка суммы размеров каждого файла после сжатия уровнем 9, не объём реальной передачи. Это не время ответа API и не время загрузки всего каталога после входа.</p>
<p>Из релизной поставки удалены четыре файла <code>*.symbols</code> (5 598 002 байта): они нужны для отладки движка, не для выполнения. Сохранены JS, Wasm, fallback-рендереры, лицензии и рабочие assets. Экспорт PDF вынесен в deferred-модуль, шрифты загружаются по запросу. Изменения интерфейса немного увеличили основной JS, поэтому уменьшение размера поставки не следует трактовать как ускорение первого кадра. Точные исходные замеры: <a href="build-metrics.json">build-metrics.json</a>.</p>
<p>Wasm включает fallback JavaScript и потому имеет больший полный размер. Для публикации выбран обычный JS-релиз как базовый совместимый вариант; Wasm сохранён как проверенная альтернативная сборка.</p>
<h2>Сборка и запуск</h2><pre>flutter build web --release --no-web-resources-cdn --pwa-strategy=none \
  --base-href=/game_catalog/ --dart-define=API_BASE_URL=same-origin --output=build/js-release
node tool/optimize_web.cjs build/js-release
flutter build web --release --wasm --no-web-resources-cdn --pwa-strategy=none \
  --base-href=/game_catalog/ --dart-define=API_BASE_URL=same-origin --output=build/wasm
node tool/optimize_web.cjs build/wasm
./tool/serve_release.ps1</pre>
<p>Результат — статические файлы. PocketBase 0.40.6 обслуживает эти файлы и автоматически предоставляет REST API коллекций. Node.js-сервер больше не используется. Локально: <code>http://127.0.0.1:8090/game_catalog/</code>. При отдельном API вместо <code>same-origin</code> передаётся HTTPS-адрес. Команды для PowerShell собраны в <code>tool/build_release.ps1</code>.</p>
<h2>Настройки хостинга и маршрутизация</h2>
<ul><li>Render/Docker: клиент и API на одном HTTPS-домене. Входящая переменная PORT определяет порт; Постоянные данные хранятся в /app/pb_data; демоданные выключены по умолчанию.</li>
<li>web/index.html использует заменяемый Flutter base href. Каноническая ссылка <code>/game_catalog/#/games/000000000000001</code> использует hash-маршрутизацию, поэтому обновление не запрашивает внутренний маршрут у хостинга. После восстановления сессии сохраняется исходная ссылка.</li>
<li>Статический сервер дополнительно поддерживает SPA fallback для путей без расширения; отсутствующий JS/Wasm возвращает 404, а не HTML. API не попадает под fallback.</li>
<li>Wasm: <code>application/wasm</code>; JS/MJS: <code>application/javascript</code>. Заголовки COOP/COEP по умолчанию PocketBase не задаёт; используется доступный браузеру режим рендерера.</li>
<li>Файлы раздаются стандартным статическим обработчиком PocketBase. Service Worker отключён, чтобы публикация не оставалась скрытой за старым кэшем.</li>
<li>PocketBase по умолчанию разрешает CORS; при выбранной схеме одного домена CORS между клиентом и API не нужен.</li>
<li>Бесплатный Render выключает сервис после простоя и теряет локальную SQLite при перезапуске. Для долговременных данных нужен диск /app/pb_data. Docker Compose подключает постоянный volume; повторная инициализация не заменяет резервные копии. Для постоянных пользовательских данных необходим постоянный диск или внешняя БД.</li></ul>
<h2>Тестирование и доступность</h2><p>56 Flutter-тестов: 38 модульных и 18 виджетных; 10 интеграционных тестов настоящей PocketBase. Обязательные пять виджетных сценариев имеют отдельные тесты. Проверка всех маршрутов при 360/768/1280/1920 ловит Flutter-исключения; отдельный тест меняет размер без пересоздания приложения. Интеграционные тесты проверяют регистрацию, JWT, права, CRUD, защиту связей, транзакционность пакетных запросов и выдачи экземпляров, фильтры.</p>
<p>Браузерный сценарий: вход, все экраны, изменение размеров в открытом окне, прямой URL, reload, блокировка API и повтор, скрытие административных действий у user, вход клавиатурой. Нормальный режим: ${browser.consoleErrors.length} ошибок и ${browser.consoleWarnings.length} предупреждений. Во время намеренного отключения API сетевые ошибки браузера ожидаемы и отделены от проверки нормального режима; исключения приложения не игнорируются. <a href="browser-results.json">Протокол браузера</a>.</p>
<p>Tab проходит элементы в порядке построения: панель действий, навигация, содержимое. Shift+Tab выполняет обратный обход; Enter/Space активируют Material-кнопки, стрелки работают в меню. Кнопки со значками снабжены Tooltip, формы имеют подписи и текст ошибок. При отсутствии сети списки, детали и формы предлагают повтор; данные формы не теряются при ошибке сохранения. Повторные POST автоматически не отправляются, чтобы не создавать дубликаты.</p>
<h2>Автоматическая сборка и публикация</h2><p><code>.github/workflows/release.yml</code> запускается на main, pull request и вручную: анализ, формат, Flutter-тесты и интеграцию с PocketBase, оба релиза, проверка Chrome и сохранение артефактов. Render Blueprint содержит <code>autoDeployTrigger: checksPass</code>. До подключения Blueprint автоматическая публикация ещё не выполнена.</p><pre>${escape(workflow)}</pre>
<h2>Снимки экранов 360 и 1280 px</h2>${groups.map(group=>`<h3>${escape(group)}</h3><div class="shots">${[360,1280].map(width=>{const name=`${group}-${width}.png`;return shots.includes(name)?`<figure><a href="screenshots/${name}"><img loading="lazy" src="screenshots/${name}" alt="${escape(group)} при ширине ${width}"></a><figcaption>${width} × 900 px</figcaption></figure>`:'';}).join('')}</div>`).join('')}
<h2>Недоступный сервер</h2><img loading="lazy" src="screenshots/offline-1920.png" alt="Сообщение об отсутствии связи с сервером">
<h2>Источники</h2><ul><li><a href="https://docs.flutter.dev/deployment/web">Flutter: сборка и публикация Web</a></li><li><a href="https://docs.flutter.dev/platform-integration/web/wasm">Flutter: WebAssembly</a></li><li><a href="https://docs.flutter.dev/ui/navigation/url-strategies">Flutter: URL-стратегии</a></li><li><a href="https://render.com/docs/blueprint-spec">Render: Blueprint и checksPass</a></li><li><a href="https://render.com/docs/free">Render: ограничения бесплатного тарифа</a></li></ul></main></html>`;
fs.writeFileSync('docs/report.html', html);
console.log('docs/report.html');
