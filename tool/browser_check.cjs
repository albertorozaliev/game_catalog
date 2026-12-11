const fs = require('node:fs');
const path = require('node:path');
const assert = require('node:assert/strict');
const { chromium } = require('playwright');
const { createServer } = require('../server/src/server');
const { CatalogDatabase } = require('../server/src/catalog_db');
const delay = ms => new Promise(resolve => setTimeout(resolve, ms));

async function main() {
  const screenshotDir = process.env.SCREENSHOT_DIR || 'docs/screenshots';
  fs.mkdirSync(screenshotDir, { recursive: true });
  process.env.WEB_ROOT = path.resolve(process.env.WEB_BUILD || 'build/js-release');
  process.env.WEB_BASE_PATH = '/game_catalog/';
  const database = new CatalogDatabase(':memory:');
  const { server } = createServer({ database, development: false });
  await new Promise(resolve => server.listen(0, '127.0.0.1', resolve));
  const origin = `http://127.0.0.1:${server.address().port}`;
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
    await page.goto(origin + '/game_catalog/#/games/1', { waitUntil: 'domcontentloaded' });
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
        .flatMap(kind => [`/${kind}`, `/${kind}/1`, `/${kind}/new`, `/${kind}/1/edit`])];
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
    // Direct URL + refresh in a subdirectory must preserve the screen.
    await page.goto(origin + '/game_catalog/#/games/1');
    await page.waitForFunction(() => window.catalogReady === true);
    await semantics();
    await page.waitForLoadState('networkidle');
    assert.match(page.url(), /#\/games\/1$/);
    await page.reload();
    await page.waitForFunction(() => window.catalogReady === true);
    await semantics();
    await page.waitForLoadState('networkidle');
    assert.match(page.url(), /#\/games\/1$/);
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
    assert.deepEqual(errors, [], 'Browser errors');
    assert.deepEqual(warnings, [], 'Browser warnings');
    fs.writeFileSync(process.env.BROWSER_RESULTS || 'docs/browser-results.json', JSON.stringify({
      build: process.env.WEB_BUILD || 'build/js-release', checked, browser: await browser.version(), consoleErrors: errors,
      consoleWarnings: warnings, deepLinkReload: true, networkRecovery: true, keyboardLogin: true, pdfExports,
    }, null, 2));
    console.log(`PASS: ${checked.length} screen/viewport checks; reload, recovery and keyboard login.`);
  } catch (error) {
    await page.screenshot({ path: `${screenshotDir}/failure.png` });
    fs.writeFileSync('build/browser-failure.html', await page.content());
    console.error(JSON.stringify({ errors, warnings, url: page.url() }));
    throw error;
  } finally {
    await browser.close();
    await new Promise(resolve => server.close(resolve));
    database.close();
  }
}
main().catch(error => { console.error(error); process.exitCode = 1; });
