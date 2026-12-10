const { test, after } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const http = require('node:http');
const { serveWeb } = require('../src/static_web');
const root = fs.mkdtempSync(path.join(os.tmpdir(), 'catalog-static-'));
fs.writeFileSync(path.join(root, 'index.html'), '<title>Каталог</title>');
fs.writeFileSync(path.join(root, 'test.wasm'), 'wasm');
const server = http.createServer((request, response) => {
  if (!serveWeb(request, response, root, '/game_catalog/')) {
    response.writeHead(404); response.end();
  }
});
server.listen(0, '127.0.0.1');
const base = () => `http://127.0.0.1:${server.address().port}`;
after(async () => {
  await new Promise(resolve => server.close(resolve));
  fs.rmSync(root, { recursive: true });
});
test('внутренняя ссылка в подкаталоге получает SPA и правильные заголовки', async () => {
  const response = await fetch(base() + '/game_catalog/games/1');
  assert.equal(response.status, 200);
  assert.match(await response.text(), /Каталог/);
  assert.equal(response.headers.get('cache-control'), 'no-cache');
  assert.equal(response.headers.get('cross-origin-opener-policy'), 'same-origin');
});
test('Wasm имеет правильный MIME, отсутствующие assets и API не получают HTML', async () => {
  assert.equal((await fetch(base() + '/game_catalog/test.wasm')).headers.get('content-type'), 'application/wasm');
  assert.equal((await fetch(base() + '/game_catalog/missing.js')).status, 404);
  assert.equal((await fetch(base() + '/api/missing')).status, 404);
});
test('подкаталог получает завершающий слеш', async () => {
  const response = await fetch(base() + '/game_catalog', { redirect: 'manual' });
  assert.equal(response.status, 308);
  assert.equal(response.headers.get('location'), '/game_catalog/');
  assert.equal((await fetch(base() + '/', { redirect: 'manual' })).headers.get('location'), '/game_catalog/');
});
test('кодированный выход из каталога запрещён', async () => {
  const response = await fetch(base() + '/game_catalog/..%2fsecret');
  assert.equal(response.status, 403);
});
