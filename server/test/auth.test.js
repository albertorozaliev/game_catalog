const { test, after } = require('node:test');
const assert = require('node:assert/strict');
const { CatalogDatabase } = require('../src/catalog_db');
const { createServer } = require('../src/server');
const database = new CatalogDatabase(':memory:');
const { server } = createServer({ database, ttl: 1 });
server.listen(0, '127.0.0.1');
const base = () => `http://127.0.0.1:${server.address().port}/api`;
async function call(path, method = 'GET', data, token) {
  const response = await fetch(base() + path, { method, headers: {
    'Content-Type': 'application/json', ...(token ? { Authorization: `Bearer ${token}` } : {}),
  }, body: data ? JSON.stringify(data) : undefined });
  return { status: response.status, data: await response.json() };
}
const login = async (email, password) => (await call('/auth/login', 'POST', { email, password })).data;
after(async () => { await new Promise(resolve => server.close(resolve)); database.close(); });

test('права ролей проверяются сервером для разных операций', async () => {
  const user = await login('user@example.com', 'User123!');
  const worker = await login('worker@example.com', 'Worker123!');
  const admin = await login('admin@example.com', 'Admin123!');
  assert.equal((await call('/games', 'GET', null, user.accessToken)).status, 200);
  assert.equal((await call('/players', 'GET', null, user.accessToken)).status, 403);
  assert.equal((await call('/games/1', 'PATCH', { title: 'X' }, user.accessToken)).status, 403);
  assert.equal((await call('/players', 'GET', null, worker.accessToken)).status, 200);
  assert.equal((await call('/stats', 'GET', null, worker.accessToken)).status, 403);
  assert.equal((await call('/games/1/permanent', 'DELETE', null, worker.accessToken)).status, 403);
  assert.equal((await call('/stats', 'GET', null, admin.accessToken)).status, 200);
  assert.equal((await call('/auth/users', 'GET', null, admin.accessToken)).status, 200);
});
test('обновление однократное, недействительный refresh завершается 401', async () => {
  const session = await login('user@example.com', 'User123!');
  await new Promise(resolve => setTimeout(resolve, 1100));
  assert.equal((await call('/games', 'GET', null, session.accessToken)).status, 401);
  const renewed = await call('/auth/refresh', 'POST', { refreshToken: session.refreshToken });
  assert.equal(renewed.status, 200);
  assert.equal((await call('/auth/refresh', 'POST', { refreshToken: session.refreshToken })).status, 401);
  assert.equal((await call('/games', 'GET', null, renewed.data.accessToken)).status, 200);
});
test('регистрация проверяет пароль, новая роль всегда user', async () => {
  assert.equal((await call('/auth/register', 'POST', { name: 'X', email: 'x@example.com', password: 'weak' })).status, 422);
  const result = await call('/auth/register', 'POST', { name: 'X', email: 'x@example.com', password: 'Strong123!', role: 'admin' });
  assert.equal(result.status, 201);
  assert.equal(result.data.user.role, 'user');
});
