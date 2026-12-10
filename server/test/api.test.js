const { test, after } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { CatalogDatabase } = require('../src/catalog_db');
const { createServer } = require('../src/server');

const directory = fs.mkdtempSync(path.join(os.tmpdir(), 'game-catalog-api-'));
const databaseFile = path.join(directory, 'catalog.sqlite');
const database = new CatalogDatabase(databaseFile);
const { server } = createServer({ database, allowedOrigins: ['http://localhost:7357'] });
server.listen(0, '127.0.0.1');
const base = () => `http://127.0.0.1:${server.address().port}/api`;
let adminToken;
async function call(pathname, method = 'GET', body, headers = {}) {
  if (!adminToken && method !== 'OPTIONS') {
    const login = await fetch(base() + '/auth/login', { method: 'POST', headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ email: 'admin@example.com', password: 'Admin123!' }) });
    adminToken = (await login.json()).accessToken;
  }
  const response = await fetch(base() + pathname, { method, headers: {
    ...(body ? { 'Content-Type': 'application/json' } : {}),
    ...(adminToken ? { Authorization: `Bearer ${adminToken}` } : {}), ...headers,
  }, body: body ? JSON.stringify(body) : undefined });
  return { status: response.status, headers: response.headers,
    data: response.status === 204 ? null : await response.json() };
}
after(async () => {
  await new Promise(resolve => server.close(resolve));
  database.close();
  fs.unlinkSync(databaseFile);
  fs.rmdirSync(directory);
});

test('серверная фильтрация, сортировка и пагинация', async () => {
  const result = await call('/games?search=witcher&genreId=1&sort=year&order=desc&page=0&pageSize=1');
  assert.equal(result.status, 200);
  assert.equal(result.data.items.length, 1);
  assert.ok(result.data.totalItems >= 2);
  assert.equal(result.data.pageSize, 1);
  assert.equal(result.data.items[0].title, 'The Witcher 3');
  const next = await call('/games?search=witcher&genreId=1&sort=year&order=desc&page=1&pageSize=1');
  assert.notEqual(next.data.items[0].id, result.data.items[0].id);
  const empty = await call('/games?search=невозможная-игра');
  assert.deepEqual(empty.data.items, []);
});
test('валидация 422 с ошибками полей и уникальностью SKU', async () => {
  const invalid = await call('/games', 'POST', { title: '', sku: 'GC-0001' });
  assert.equal(invalid.status, 422);
  assert.ok(invalid.data.errors.title);
  assert.ok(invalid.data.errors.sku);
  const player = await call('/players', 'POST', {
    fullName: 'Новый игрок', username: 'new-player', email: ' PLAYER1@EXAMPLE.COM ',
    profile: { country: 'Россия', favoritePlatform: 'PC',
      registrationDate: '2024-01-01', bio: 'Любит игры' },
  });
  assert.equal(player.status, 422);
  assert.ok(player.data.errors.email);
});
test('удаление связанных записей даёт 409', async () => {
  const result = await call('/publishers/1', 'DELETE');
  assert.equal(result.status, 409);
  assert.equal(result.data.relatedCount, 3);
});
test('атомарное получение экземпляра и конфликт остатков', async () => {
  const original = database.get('games', 1);
  database.put('games', { ...original, copiesAvailable: 1 });
  const first = await call('/games/1/claim', 'POST', {});
  const second = await call('/games/1/claim', 'POST', {});
  assert.equal(first.status, 200);
  assert.equal(first.data.copiesAvailable, 0);
  assert.equal(second.status, 409);
  assert.equal(database.get('games', 1).copiesAvailable, 0);
});
test('CRUD, bulk delete и сохранение SQLite после открытия', async () => {
  const created = await call('/genres', 'POST', { name: 'Тактика', description: 'Тактические игры' });
  assert.equal(created.status, 201);
  const id = created.data.id;
  const updated = await call(`/genres/${id}`, 'PATCH', { description: 'Новая версия' });
  assert.equal(updated.data.description, 'Новая версия');
  const deleted = await call('/genres/bulk-delete', 'POST', { ids: [id], permanent: false });
  assert.equal(deleted.data.deleted, 1);
  assert.ok(database.get('genres', id).deletedAt);
  const restored = await call(`/genres/${id}/restore`, 'POST', {});
  assert.equal(restored.data.deletedAt, null);
  const reopened = new CatalogDatabase(databaseFile);
  assert.equal(reopened.get('genres', id).description, 'Новая версия');
  reopened.close();
  const permanent = await call(`/genres/${id}/permanent`, 'DELETE');
  assert.equal(permanent.status, 200);
  assert.equal(database.get('genres', id), null);
});
test('CORS, debug 500 и задержка', async () => {
  const options = await call('/games', 'OPTIONS', undefined,
    { Origin: 'http://localhost:7357', 'Access-Control-Request-Method': 'PATCH' });
  assert.equal(options.status, 204);
  assert.equal(options.headers.get('access-control-allow-origin'), 'http://localhost:7357');
  const blocked = await call('/games', 'OPTIONS', undefined,
    { Origin: 'http://wrong.example', 'Access-Control-Request-Method': 'PATCH' });
  assert.equal(blocked.status, 403);
  const fail = await call('/games?__fail=500');
  assert.equal(fail.status, 500);
  const start = Date.now();
  await call('/health?__delay=50');
  assert.ok(Date.now() - start >= 45);
});
