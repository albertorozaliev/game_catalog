const crypto = require('node:crypto');
const { HttpError } = require('./validation');

const roles = ['user', 'worker', 'admin'];
const demoUsers = [
  ['user@example.com', 'Пользователь', 'User123!', 'user'],
  ['worker@example.com', 'Работник', 'Worker123!', 'worker'],
  ['admin@example.com', 'Администратор', 'Admin123!', 'admin'],
];
const passwordOk = value => typeof value === 'string' &&
  value.length >= 8 && /\d/.test(value) && /[^\p{L}\p{N}\s]/u.test(value);
const hash = password => {
  const salt = crypto.randomBytes(16).toString('hex');
  return `${salt}:${crypto.scryptSync(password, salt, 64).toString('hex')}`;
};
const verify = (password, stored) => {
  const [salt, digest] = stored.split(':');
  const expected = Buffer.from(digest, 'hex');
  const actual = crypto.scryptSync(password, salt, expected.length);
  return crypto.timingSafeEqual(expected, actual);
};
const token = () => crypto.randomBytes(32).toString('base64url');
const tokenHash = value => crypto.createHash('sha256').update(value).digest('hex');

class AuthStore {
  constructor(database, { ttl = 900, maxSession = 3600 } = {}) {
    this.db = database.db;
    this.ttl = ttl * 1000;
    this.maxSession = maxSession * 1000;
    this.db.exec(`
      CREATE TABLE IF NOT EXISTS auth_users (
        id INTEGER PRIMARY KEY, email TEXT NOT NULL UNIQUE,
        name TEXT NOT NULL, password_hash TEXT NOT NULL, role TEXT NOT NULL
      );
      CREATE TABLE IF NOT EXISTS auth_sessions (
        id INTEGER PRIMARY KEY, user_id INTEGER NOT NULL,
        access_hash TEXT NOT NULL UNIQUE, refresh_hash TEXT NOT NULL UNIQUE,
        access_expires INTEGER NOT NULL, absolute_expires INTEGER NOT NULL,
        FOREIGN KEY(user_id) REFERENCES auth_users(id)
      );
    `);
    if (this.db.prepare('SELECT COUNT(*) AS n FROM auth_users').get().n === 0) {
      for (const [email, name, password, role] of demoUsers) {
        this.db.prepare('INSERT INTO auth_users(email,name,password_hash,role) VALUES(?,?,?,?)')
          .run(email, name, hash(password), role);
      }
    }
  }
  publicUser(row) { return { id: row.id, email: row.email, name: row.name, role: row.role }; }
  getUser(id) { return this.db.prepare('SELECT id,email,name,role FROM auth_users WHERE id=?').get(id); }
  register({ email, name, password }) {
    email = String(email ?? '').trim().toLowerCase();
    name = String(name ?? '').trim();
    if (!email.includes('@') || !name || !passwordOk(password))
      throw new HttpError(422, 'Укажите имя, почту и пароль от 8 символов с цифрой и специальным символом');
    try {
      const result = this.db.prepare('INSERT INTO auth_users(email,name,password_hash,role) VALUES(?,?,?,?)')
        .run(email, name, hash(password), 'user');
      return this.issue(Number(result.lastInsertRowid));
    } catch (error) {
      if (String(error).includes('UNIQUE')) throw new HttpError(409, 'Почта уже зарегистрирована');
      throw error;
    }
  }
  login({ email, password }) {
    const row = this.db.prepare('SELECT * FROM auth_users WHERE email=?')
      .get(String(email ?? '').trim().toLowerCase());
    if (!row || typeof password !== 'string' || !verify(password, row.password_hash))
      throw new HttpError(401, 'Неверная почта или пароль');
    return this.issue(row.id);
  }
  issue(userId, absoluteExpires = Date.now() + this.maxSession) {
    const accessToken = token();
    const refreshToken = token();
    const now = Date.now();
    this.db.prepare(`INSERT INTO auth_sessions
      (user_id,access_hash,refresh_hash,access_expires,absolute_expires) VALUES(?,?,?,?,?)`)
      .run(userId, tokenHash(accessToken), tokenHash(refreshToken), Math.min(now + this.ttl, absoluteExpires), absoluteExpires);
    return { accessToken, refreshToken, user: this.getUser(userId), expiresAt: Math.min(now + this.ttl, absoluteExpires), absoluteExpires };
  }
  authenticate(header) {
    const match = /^Bearer (\S+)$/.exec(header ?? '');
    if (!match) throw new HttpError(401, 'Требуется вход в систему');
    const session = this.db.prepare('SELECT * FROM auth_sessions WHERE access_hash=?')
      .get(tokenHash(match[1]));
    if (!session || session.access_expires <= Date.now() || session.absolute_expires <= Date.now())
      throw new HttpError(401, 'Срок действия токена истёк');
    return this.getUser(session.user_id);
  }
  refresh(refreshToken) {
    if (typeof refreshToken !== 'string' || !refreshToken)
      throw new HttpError(401, 'Недействительный токен обновления');
    const session = this.db.prepare('SELECT * FROM auth_sessions WHERE refresh_hash=?')
      .get(tokenHash(refreshToken));
    if (!session || session.absolute_expires <= Date.now())
      throw new HttpError(401, 'Сессия истекла');
    this.db.prepare('DELETE FROM auth_sessions WHERE id=?').run(session.id);
    return this.issue(session.user_id, session.absolute_expires);
  }
  logout(refreshToken) {
    if (typeof refreshToken === 'string' && refreshToken)
      this.db.prepare('DELETE FROM auth_sessions WHERE refresh_hash=?').run(tokenHash(refreshToken));
  }
  users() { return this.db.prepare('SELECT id,email,name,role FROM auth_users ORDER BY id').all(); }
  changeRole(id, role) {
    if (!roles.includes(role)) throw new HttpError(422, 'Неизвестная роль');
    const result = this.db.prepare('UPDATE auth_users SET role=? WHERE id=?').run(role, id);
    if (!result.changes) throw new HttpError(404, 'Пользователь не найден');
    return this.getUser(id);
  }
  stats(database) {
    return { users: this.users().length, games: database.countKind('games'),
      developers: database.countKind('developers') };
  }
}
function allowed(role, action, kind) {
  if (role === 'admin') return true;
  if (action === 'read') return kind !== 'players' || role === 'worker';
  if (role === 'worker') return action === 'claim' || action === 'write' || action === 'softDelete';
  return false;
}
function requireRole(user, action, kind) {
  if (!allowed(user.role, action, kind)) throw new HttpError(403, 'Недостаточно прав для этой операции');
}
module.exports = { AuthStore, allowed, requireRole, passwordOk };
