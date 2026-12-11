const fs = require('node:fs');
const path = require('node:path');
const assert = require('node:assert/strict');
const { chromium } = require('playwright');
const { startPocketBase } = require('./pocketbase_test_server.cjs');
const delay = ms => new Promise(resolve => setTimeout(resolve, ms));

async function main() {
  const screenshotDir = process.env.SCREENSHOT_DIR || 'docs/screenshots';
  fs.mkdirSync(screenshotDir, { recursive: true });
  const backend = await startPocketBase({build: process.env.WEB_BUILD || 'build/js-release'});
  const origin = backend.origin;
  const channel = process.env.BROWSER_CHANNEL || 'chrome';
  const browser = await chromium.launch(channel === 'chromium' ? {} : { channel });
  const context = await browser.newContext({ viewport: { width: 1280, height: 900 }, deviceScaleFactor: 1 });
  const page = await context.newPage();
  page.setDefaultTimeout(20000);
  const errors = [], warnings = [], checked = [], pdfExports = [];
  let outage = false;
  page.on('pageerror', error => {
    console.log(`PAGE ERROR ${page.url()} ${error.stack || error}`);
    errors.push(String(error));
  });
  page.on('response', response => {
    if (response.status() >= 400 && !outage) console.log(`HTTP ${response.status()} ${response.url()}`);
  });
  page.on('console', message => {
    if (outage) return;
    if (message.type() === 'error') errors.push(message.text());
    if (message.type() === 'warning') warnings.push(message.text());
  });
  async function semantics() {
    const placeholder = page.locator('flt-semantics-placeholder');
    if (await placeholder.count()) await placeholder.evaluate(el => el.click());
    await page.locator('flt-semantics-host').waitFor({ state: 'attached' });
  }
  async function screen(route, role = 'admin') {
    await page.evaluate(route => { location.hash = route; }, route);
    await delay(400);
    // Wait until requests and Flutter's frame have settled.
    await page.waitForLoadState('networkidle');
    for (const width of [360, 768, 1280, 1920]) {
      await page.setViewportSize({ width, height: 900 });
      await page.mouse.move(0, 0);
      await delay(250);
      assert.equal(await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth), true);
      if (width === 360 || width === 1280) {
        const name = `${role}-${route.replace(/^\//, '').replaceAll('/', '-') || 'home'}-${width}.png`;
        await page.screenshot({ path: `${screenshotDir}/${name}` });
      }
      checked.push({ route, role, width });
    }
  }
  async function signIn(email, password) {
    await page.getByRole('textbox', { name: 'Почта', exact: true }).click();
    await delay(150);
    await page.keyboard.press('ControlOrMeta+A');
    await page.keyboard.type(email, { delay: 20 });
    await page.getByRole('textbox', { name: 'Пароль', exact: true }).click();
    await delay(150);
    await page.keyboard.press('ControlOrMeta+A');
    await page.keyboard.type(password, { delay: 20 });
    await delay(150);
    await page.getByRole('button', { name: 'Войти', exact: true }).click();
    await page.waitForURL(url => !url.hash.startsWith('#/login'));
    await page.waitForLoadState('networkidle');
  }
  try {
    await page.setViewportSize({ width: 360, height: 900 });
    await page.route('**/flutter_bootstrap.js', async route => { await delay(2500); await route.continue(); });
    await page.goto(origin + '/game_catalog/#/games/000000000000001', { waitUntil: 'domcontentloaded' });
    assert.equal(await page.locator('#boot').isVisible(), true);
    await page.screenshot({ path: `${screenshotDir}/startup-360.png` });
    await page.waitForFunction(() => window.catalogReady === true);
    await page.unroute('**/flutter_bootstrap.js');
    await semantics();
    assert.match(page.url(), /from=/);
    await screen('/register', 'guest');
    await screen('/login', 'guest');
    await signIn('admin@example.com', 'Admin123!');
    const routes = ['/admin', '/stats', '/denied',
      ...['games', 'developers', 'genres', 'publishers', 'players']
        .flatMap(kind => [`/${kind}`, `/${kind}/000000000000001`, `/${kind}/new`, `/${kind}/000000000000001/edit`])];
    for (const route of routes) {
      await screen(route);
      if (route === '/admin' || route === '/stats') {
        const downloadPromise = page.waitForEvent('download');
        await page.getByRole('button', { name: 'Экспорт в PDF', exact: true }).click();
        const download = await downloadPromise;
        fs.mkdirSync('build/pdf-downloads', { recursive: true });
        const filename = download.suggestedFilename();
        assert.match(filename, /\.pdf$/);
        const target = path.join('build/pdf-downloads', filename);
        await download.saveAs(target);
        assert.equal(fs.readFileSync(target).subarray(0, 5).toString(), '%PDF-');
        pdfExports.push({ route, filename, bytes: fs.statSync(target).size });
      }
      console.log('Checked ' + route);
    }
    // Exercise native PocketBase IDs through the actual Flutter form.
    await page.evaluate(() => { location.hash = '/genres/new'; });
    await page.waitForLoadState('networkidle');
    async function enter(label, value) {
      await page.getByRole('textbox', {name:label, exact:true}).click();
      await page.keyboard.press('ControlOrMeta+A');
      await page.keyboard.type(value, {delay:15});
    }
    await enter('Название жанра', 'Browser created genre');
    await enter('Описание', 'Created by the Flutter form with PocketBase');
    await page.getByRole('button', {name:'Сохранить', exact:true}).click();
    await page.waitForURL(/#\/genres\/[a-z0-9]{15}$/);
    await page.waitForLoadState('networkidle');
    const createdRoute = new URL(page.url()).hash;
    await page.reload();
    await page.waitForFunction(() => window.catalogReady === true);
    await semantics();
    await page.getByText('Browser created genre', {exact:true}).first().waitFor();
    assert.equal(new URL(page.url()).hash, createdRoute);
    // Native claims collection must update stock through the UI.
    await page.evaluate(() => { location.hash = '/games/000000000000001'; });
    await page.waitForLoadState('networkidle');
    const claimResponse = page.waitForResponse(r => r.url().endsWith('/api/collections/game_claims/records') && r.request().method()==='POST');
    await page.getByRole('button', {name:'Получить экземпляр', exact:true}).click();
    assert.equal((await claimResponse).status(),200);
    // Direct URL + refresh in a subdirectory must preserve the screen.
    await page.goto(origin + '/game_catalog/#/games/000000000000001');
    await page.waitForFunction(() => window.catalogReady === true);
    await semantics();
    await page.waitForLoadState('networkidle');
    assert.match(page.url(), /#\/games\/000000000000001$/);
    await page.reload();
    await page.waitForFunction(() => window.catalogReady === true);
    await semantics();
    await page.waitForLoadState('networkidle');
    assert.match(page.url(), /#\/games\/000000000000001$/);
    // Simulate unavailable API, retaining the already downloaded application.
    await page.evaluate(() => { location.hash = '/genres'; });
    await page.waitForLoadState('networkidle');
    await delay(300);
    outage = true;
    await page.route('**/api/**', route => route.abort('connectionrefused'));
    await page.getByRole('button', { name: 'Обновить', exact: true }).click();
    await page.getByRole('button', { name: 'Повторить', exact: true }).waitFor();
    await page.screenshot({ path: `${screenshotDir}/offline-1920.png` });
    await page.unroute('**/api/**');
    await page.getByRole('button', { name: 'Повторить', exact: true }).click();
    await page.waitForLoadState('networkidle');
    await delay(300);
    assert.equal(await page.getByRole('button', { name: 'Повторить', exact: true }).count(), 0);
    outage = false;
    await page.getByRole('button', { name: 'Выйти', exact: true }).click();
    await page.waitForURL(/#\/login/);
    await signIn('worker@example.com', 'Worker123!');
    await screen('/work', 'worker');
    await page.getByRole('button', { name: 'Выйти', exact: true }).click();
    await page.waitForURL(/#\/login/);
    await signIn('user@example.com', 'User123!');
    await screen('/games', 'user');
    assert.equal(await page.getByRole('button', { name: 'Добавить', exact: true }).count(), 0);
    // Keyboard-only login: verify real browser focus order and submit.
    await page.getByRole('button', { name: 'Выйти', exact: true }).click();
    await page.waitForURL(/#\/login/);
    await page.reload();
    await page.waitForFunction(() => window.catalogReady === true);
    // Test ordinary keyboard use separately from the forced screen-reader DOM.
    await page.bringToFront();
    await page.keyboard.press('Tab');
    await page.waitForFunction(() => document.activeElement?.tagName === 'INPUT' && document.activeElement.type !== 'password');
    await page.keyboard.type('user@example.com', { delay: 20 });
    await page.keyboard.press('Tab');
    await page.waitForFunction(() => document.activeElement?.tagName === 'INPUT' && document.activeElement.type === 'password');
    await page.keyboard.type('User123!', { delay: 20 });
    await page.keyboard.press('Enter');
    await page.waitForURL(/#\/games/);
    // Register a new user in the UI and verify session restoration.
    await semantics();
    await page.getByRole('button', {name:'Выйти', exact:true}).click();
    await page.waitForURL(/#\/login/);
    await page.evaluate(() => { location.hash = '/register'; });
    await enter('Имя', 'Browser User');
    await enter('Почта', 'browser-user@example.com');
    await enter('Пароль', 'Browser123!');
    await page.getByRole('button', {name:'Зарегистрироваться', exact:true}).click();
    await page.waitForURL(/#\/games/);
    await page.reload();
    await page.waitForFunction(() => window.catalogReady === true);
    await semantics();
    await page.waitForLoadState('networkidle');
    assert.match(page.url(), /#\/games/);
    assert.equal(await page.getByRole('button', {name:'Добавить', exact:true}).count(),0);
    assert.deepEqual(errors, [], 'Browser errors');
    assert.deepEqual(warnings, [], 'Browser warnings');
    fs.writeFileSync(process.env.BROWSER_RESULTS || 'docs/browser-results.json', JSON.stringify({
      build: process.env.WEB_BUILD || 'build/js-release', checked, browser: await browser.version(), consoleErrors: errors,
      consoleWarnings: warnings, deepLinkReload: true, networkRecovery: true, keyboardLogin: true, nativeRecordCreation: true, transactionalClaim: true, registration: true, pdfExports,
    }, null, 2));
    console.log(`PASS: ${checked.length} screen/viewport checks; reload, recovery and keyboard login.`);
  } catch (error) {
    await page.screenshot({ path: `${screenshotDir}/failure.png` });
    fs.writeFileSync('build/browser-failure.html', await page.content());
    console.error(JSON.stringify({ errors, warnings, url: page.url() }));
    throw error;
  } finally {
    await browser.close();
    await backend.stop();
  }
}
main().catch(error => { console.error(error); process.exitCode = 1; });
