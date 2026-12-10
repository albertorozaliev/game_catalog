const http = require('node:http');
const path = require('node:path');
const { CatalogDatabase, kinds } = require('./catalog_db');
const { HttpError, validate } = require('./validation');
const { AuthStore, requireRole } = require('./auth');
const { serveWeb } = require('./static_web');

function send(response, status, data, headers = {}) {
  response.writeHead(status, {
    'Content-Type': 'application/json; charset=utf-8',
    'Cache-Control': 'no-store', ...headers,
  });
  response.end(JSON.stringify(data));
}
async function readJson(request) {
  let raw = '';
  for await (const chunk of request) {
    raw += chunk;
    if (raw.length > 1024 * 1024) throw new HttpError(413, 'Слишком большой запрос');
  }
  try {
    const value = JSON.parse(raw);
    if (!value || typeof value !== 'object' || Array.isArray(value)) throw Error();
    return value;
  } catch (_) { throw new HttpError(400, 'Ожидался объект JSON'); }
}
function publicRecord(kind, item, database) {
  if (kind === 'games') {
    item.genre = database.get('genres', item.genreIds?.[0])?.name ?? item.genre ?? '';
    item.developerId = item.developerIds?.[0] ?? item.developerId ?? 0;
  }
  if (kind === 'players') {
    if (typeof item.email === 'string') item.email = item.email.trim().toLowerCase();
    item.profile = { ...item.profile, id: item.profile?.id ?? item.id,
      playerId: item.id };
  }
  return item;
}
function deleteOne(database, kind, id, permanent) {
  const current = database.get(kind, id);
  if (!current) throw new HttpError(404, 'Запись не найдена');
  const count = database.referenceCount(kind, id);
  if (count > 0) {
    const message = kind === 'publishers'
      ? `Невозможно удалить издателя. С ним связано ${count} игр`
      : `Невозможно удалить запись. С ней связано ${count} записей`;
    throw new HttpError(409, message, undefined, { relatedCount: count });
  }
  if (permanent) database.remove(kind, id);
  else database.put(kind, { ...current, deletedAt: new Date().toISOString() });
}
function createServer({ database = new CatalogDatabase(
    process.env.DATABASE_PATH ?? path.join(__dirname, '..', 'catalog.sqlite')),
    allowedOrigins = (process.env.CLIENT_ORIGIN ??
      'http://localhost:7357,http://127.0.0.1:7357').split(','),
    development = process.env.NODE_ENV !== 'production',
    ttl = Number(process.env.TOKEN_TTL ?? process.argv.find((arg, index) => process.argv[index - 1] === '--ttl') ?? 900) } = {}) {
  const auth = new AuthStore(database, { ttl });
  const server = http.createServer(async (request, response) => {
    if (serveWeb(request, response, process.env.WEB_ROOT, process.env.WEB_BASE_PATH)) return;
    const origin = request.headers.origin;
    const allowOrigin = origin && allowedOrigins.includes(origin);
    const cors = allowOrigin ? {
      'Access-Control-Allow-Origin': origin,
      'Vary': 'Origin',
      'Access-Control-Allow-Methods': 'GET, POST, PATCH, DELETE, OPTIONS',
      'Access-Control-Allow-Headers': 'Content-Type, Accept, Authorization',
    } : {};
    if (request.method === 'OPTIONS') {
      if (origin && !allowOrigin) return send(response, 403,
        { message: 'Источник не разрешён' });
      response.writeHead(204, cors);
      response.end();
      return;
    }
    try {
      const url = new URL(request.url, 'http://localhost');
      if (development && url.searchParams.get('__delay')) {
        const delay = Math.max(0, Math.min(5000,
          Number.parseInt(url.searchParams.get('__delay')) || 0));
        await new Promise(resolve => setTimeout(resolve, delay));
      }
      if (development && url.searchParams.get('__fail') === '500') {
        throw new HttpError(500, 'Тестовая ошибка сервера');
      }
      if (url.pathname === '/api/health' && request.method === 'GET') {
        return send(response, 200, { status: 'ok' }, cors);
      }
      if (url.pathname === '/api/auth/register' && request.method === 'POST')
        return send(response, 201, auth.register(await readJson(request)), cors);
      if (url.pathname === '/api/auth/login' && request.method === 'POST')
        return send(response, 200, auth.login(await readJson(request)), cors);
      if (url.pathname === '/api/auth/refresh' && request.method === 'POST')
        return send(response, 200, auth.refresh((await readJson(request)).refreshToken), cors);
      if (url.pathname === '/api/auth/logout' && request.method === 'POST') {
        auth.logout((await readJson(request)).refreshToken);
        return send(response, 200, { ok: true }, cors);
      }
      const user = auth.authenticate(request.headers.authorization);
      if (url.pathname === '/api/auth/me' && request.method === 'GET')
        return send(response, 200, user, cors);
      if (url.pathname === '/api/auth/users' && request.method === 'GET') {
        requireRole(user, 'admin');
        return send(response, 200, auth.users(), cors);
      }
      if (/^\/api\/auth\/users\/\d+\/role$/.test(url.pathname) && request.method === 'PATCH') {
        requireRole(user, 'admin');
        const id = Number(url.pathname.split('/')[4]);
        return send(response, 200, auth.changeRole(id, (await readJson(request)).role), cors);
      }
      if (url.pathname === '/api/stats' && request.method === 'GET') {
        requireRole(user, 'admin');
        return send(response, 200, auth.stats(database), cors);
      }
      const segments = url.pathname.split('/').filter(Boolean);
      if (segments[0] !== 'api' || !kinds.includes(segments[1])) {
        throw new HttpError(404, 'Маршрут не найден');
      }
      const kind = segments[1];
      const id = /^\d+$/.test(segments[2] ?? '') ? Number(segments[2]) : null;
      if (segments.length === 2 && request.method === 'GET') {
        requireRole(user, 'read', kind);
        if (url.searchParams.get('deleted') && url.searchParams.get('deleted') !== 'false')
          requireRole(user, 'restore', kind);
        return send(response, 200, database.list(kind, url.searchParams), cors);
      }
      if (segments.length === 2 && request.method === 'POST') {
        requireRole(user, 'write', kind);
        const input = await readJson(request);
        return send(response, 201, database.transaction(() => {
          const item = publicRecord(kind, { ...input, id: database.nextId(kind),
            deletedAt: null }, database);
          validate(kind, item, database);
          return database.insert(kind, item);
        }), cors);
      }
      if (segments[2] === 'bulk-delete' && request.method === 'POST') {
        const input = await readJson(request);
        requireRole(user, input.permanent ? 'permanent' : 'softDelete', kind);
        if (!Array.isArray(input.ids) || !input.ids.length ||
            input.ids.some(id => !Number.isInteger(id) || id < 1) ||
            typeof input.permanent !== 'boolean') {
          throw new HttpError(422, 'Ошибка валидации',
            { ids: ['Укажите идентификаторы и тип удаления'] });
        }
        const ids = [...new Set(input.ids)];
        database.transaction(() => { for (const itemId of ids) {
          deleteOne(database, kind, itemId, input.permanent);
        } });
        return send(response, 200, { deleted: ids.length }, cors);
      }
      if (id != null && segments.length === 3 && request.method === 'GET') {
        requireRole(user, 'read', kind);
        const item = database.get(kind, id);
        if (!item) throw new HttpError(404, 'Запись не найдена');
        return send(response, 200, item, cors);
      }
      if (id != null && segments.length === 3 && request.method === 'PATCH') {
        requireRole(user, 'write', kind);
        const input = await readJson(request);
        return send(response, 200, database.transaction(() => {
          const original = database.get(kind, id);
          if (!original) throw new HttpError(404, 'Запись не найдена');
          const item = publicRecord(kind, { ...original, ...input,
            id, deletedAt: original.deletedAt }, database);
          validate(kind, item, database, id);
          return database.put(kind, item);
        }), cors);
      }
      if (id != null && segments.length === 3 && request.method === 'DELETE') {
        requireRole(user, 'softDelete', kind);
        database.transaction(() => deleteOne(database, kind, id, false));
        return send(response, 200, { deleted: id, permanent: false }, cors);
      }
      if (id != null && segments[3] === 'permanent' &&
          segments.length === 4 && request.method === 'DELETE') {
        requireRole(user, 'permanent', kind);
        database.transaction(() => deleteOne(database, kind, id, true));
        return send(response, 200, { deleted: id, permanent: true }, cors);
      }
      if (id != null && segments[3] === 'restore' &&
          segments.length === 4 && request.method === 'POST') {
        requireRole(user, 'restore', kind);
        return send(response, 200, database.transaction(() => {
          const original = database.get(kind, id);
          if (!original) throw new HttpError(404, 'Запись не найдена');
          const item = { ...original, deletedAt: null };
          validate(kind, item, database, id);
          return database.put(kind, item);
        }), cors);
      }
      if (kind === 'games' && id != null && segments[3] === 'claim' &&
          segments.length === 4 && request.method === 'POST') {
        requireRole(user, 'claim', kind);
        if (!database.get(kind, id)) throw new HttpError(404, 'Игра не найдена');
        const item = database.claimGame(id);
        if (!item) throw new HttpError(409,
          'Невозможно получить игру. Доступные экземпляры закончились');
        return send(response, 200, item, cors);
      }
      throw new HttpError(404, 'Маршрут не найден');
    } catch (error) {
      if (error instanceof HttpError) {
        return send(response, error.status, { message: error.message,
          ...(error.errors ? { errors: error.errors } : {}),
          ...(error.extra ?? {}) }, cors);
      }
      if (String(error).includes('UNIQUE constraint')) {
        return send(response, 422, { message: 'Ошибка валидации',
          errors: { sku: ['Артикул или почта уже существуют'],
            email: ['Артикул или почта уже существуют'] } }, cors);
      }
      console.error('[API] Ошибка сервера:', error);
      return send(response, 500, { message: 'Внутренняя ошибка сервера' }, cors);
    }
  });
  return { server, database, auth };
}

if (require.main === module) {
  const port = Number(process.env.PORT ?? 4000);
  const { server } = createServer();
  server.listen(port, () => console.log(`API: http://localhost:${port}/api`));
}

module.exports = { createServer };
