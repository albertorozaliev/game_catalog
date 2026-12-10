const fs = require('node:fs');
const path = require('node:path');
const { DatabaseSync } = require('node:sqlite');

const kinds = ['games', 'developers', 'genres', 'publishers', 'players'];

class CatalogDatabase {
  constructor(file = ':memory:', { seed = true } = {}) {
    this.db = new DatabaseSync(file);
    this.db.exec(`
      PRAGMA foreign_keys = ON;
      CREATE TABLE IF NOT EXISTS records (
        kind TEXT NOT NULL,
        id INTEGER NOT NULL,
        payload TEXT NOT NULL,
        deleted_at TEXT,
        PRIMARY KEY (kind, id)
      );
      CREATE UNIQUE INDEX IF NOT EXISTS unique_game_sku
        ON records(lower(trim(json_extract(payload, '$.sku'))))
        WHERE kind = 'games' AND deleted_at IS NULL;
      CREATE UNIQUE INDEX IF NOT EXISTS unique_player_email
        ON records(lower(trim(json_extract(payload, '$.email'))))
        WHERE kind = 'players' AND deleted_at IS NULL;
    `);
    if (seed && this.countAll() === 0) this.seed();
  }
  close() { this.db.close(); }
  transaction(action) {
    this.db.exec('BEGIN IMMEDIATE');
    try {
      const result = action();
      this.db.exec('COMMIT');
      return result;
    } catch (error) {
      this.db.exec('ROLLBACK');
      throw error;
    }
  }
  countAll() {
    return this.db.prepare('SELECT COUNT(*) AS count FROM records').get().count;
  }
  countKind(kind) {
    return this.db.prepare('SELECT COUNT(*) AS count FROM records WHERE kind=? AND deleted_at IS NULL').get(kind).count;
  }
  seed() {
    const file = path.join(__dirname, '..', 'seed.json');
    const source = JSON.parse(fs.readFileSync(file, 'utf8'));
    this.transaction(() => {
      for (const kind of kinds) {
        for (const item of source[kind] ?? []) this.insert(kind, item);
      }
    });
  }
  get(kind, id) {
    if (!Number.isInteger(id) || id < 1) return null;
    const row = this.db.prepare('SELECT payload FROM records WHERE kind = ? AND id = ?')
      .get(kind, id);
    return row ? JSON.parse(row.payload) : null;
  }
  all(kind) {
    return this.db.prepare('SELECT payload FROM records WHERE kind = ? ORDER BY id')
      .all(kind).map(row => JSON.parse(row.payload));
  }
  nextId(kind) {
    return this.db.prepare('SELECT COALESCE(MAX(id), 0) + 1 AS next FROM records WHERE kind = ?')
      .get(kind).next;
  }
  insert(kind, item) {
    this.db.prepare('INSERT INTO records(kind, id, payload, deleted_at) VALUES (?, ?, ?, ?)')
      .run(kind, item.id, JSON.stringify(item), item.deletedAt ?? null);
    return item;
  }
  put(kind, item) {
    this.db.prepare(`INSERT INTO records(kind, id, payload, deleted_at)
      VALUES (?, ?, ?, ?) ON CONFLICT(kind, id) DO UPDATE SET
      payload = excluded.payload, deleted_at = excluded.deleted_at`)
      .run(kind, item.id, JSON.stringify(item), item.deletedAt ?? null);
    return item;
  }
  remove(kind, id) {
    this.db.prepare('DELETE FROM records WHERE kind = ? AND id = ?').run(kind, id);
  }
  unique(kind, field, value, exceptId = 0) {
    return this.db.prepare(`SELECT id FROM records WHERE kind = ? AND id <> ?
      AND deleted_at IS NULL AND lower(trim(json_extract(payload, '$.${field}'))) = ? LIMIT 1`)
      .get(kind, exceptId, String(value).trim().toLowerCase()) != null;
  }
  referenceCount(kind, id) {
    if (kind === 'publishers') {
      return this.db.prepare(`SELECT COUNT(*) AS count FROM records
        WHERE kind = 'games' AND CAST(json_extract(payload, '$.publisherId') AS INTEGER) = ?`)
        .get(id).count;
    }
    if (kind === 'developers') {
      const games = this.db.prepare(`SELECT COUNT(*) AS count FROM records
        WHERE kind = 'games' AND EXISTS (SELECT 1 FROM json_each(payload, '$.developerIds') WHERE value = ?)`)
        .get(id).count;
      const publishers = this.db.prepare(`SELECT COUNT(*) AS count FROM records
        WHERE kind = 'publishers' AND EXISTS (SELECT 1 FROM json_each(payload, '$.developerIds') WHERE value = ?)`)
        .get(id).count;
      return games + publishers;
    }
    if (kind === 'genres') {
      return this.db.prepare(`SELECT COUNT(*) AS count FROM records
        WHERE kind = 'games' AND EXISTS (SELECT 1 FROM json_each(payload, '$.genreIds') WHERE value = ?)`)
        .get(id).count;
    }
    return 0;
  }
  claimGame(id) {
    return this.transaction(() => {
      const result = this.db.prepare(`UPDATE records SET payload = json_set(payload,
        '$.copiesAvailable', CAST(json_extract(payload, '$.copiesAvailable') AS INTEGER) - 1)
        WHERE kind = 'games' AND id = ? AND deleted_at IS NULL
          AND CAST(json_extract(payload, '$.copiesAvailable') AS INTEGER) > 0
        RETURNING payload`).get(id);
      return result ? JSON.parse(result.payload) : null;
    });
  }

  list(kind, query) {
    const conditions = ['kind = ?'];
    const params = [kind];
    const deleted = query.get('deleted');
    if (deleted === 'true') conditions.push('deleted_at IS NOT NULL');
    else if (deleted !== 'all') conditions.push('deleted_at IS NULL');
    const field = (name) => `json_extract(payload, '$.${name}')`;
    const equal = (param, expression, type = 'text') => {
      const value = query.get(param);
      if (value == null || value === '') return;
      conditions.push(`${expression} = ?`);
      params.push(type === 'number' ? Number(value) : value);
    };
    const range = (param, expression, op) => {
      const value = query.get(param);
      if (value == null || value === '') return;
      const number = Number(value);
      if (!Number.isFinite(number)) return;
      conditions.push(`CAST(${expression} AS REAL) ${op} ?`);
      params.push(number);
    };
    const search = query.get('search')?.trim().toLowerCase();
    if (search) {
      const fields = kind === 'games' ? ['title', 'sku'] :
        kind === 'players' ? ['fullName', 'username', 'email'] :
        kind === 'genres' ? ['name', 'description'] : ['name', 'country'];
      conditions.push(`(${fields.map(name => `lower(${field(name)}) LIKE ?`).join(' OR ')})`);
      params.push(...fields.map(() => `%${search}%`));
    }
    if (kind === 'games') {
      for (const [param, relation] of [['genreId', 'genreIds'], ['developerId', 'developerIds']]) {
        const value = query.get(param);
        if (value) {
          conditions.push(`EXISTS (SELECT 1 FROM json_each(payload, '$.${relation}') WHERE value = ?)`);
          params.push(Number(value));
        }
      }
      equal('publisherId', field('publisherId'), 'number');
      equal('platform', field('platform'));
      equal('ageRating', field('ageRating'), 'number');
      range('yearMin', field('releaseYear'), '>=');
      range('yearMax', field('releaseYear'), '<=');
      range('priceMin', field('price'), '>=');
      range('priceMax', field('price'), '<=');
    } else if (kind === 'developers' || kind === 'publishers') {
      equal('country', field('country'));
      range('yearMin', field('foundedYear'), '>=');
      range('yearMax', field('foundedYear'), '<=');
    } else if (kind === 'players') {
      equal('country', field('profile.country'));
      equal('platform', field('profile.favoritePlatform'));
    } else if (kind === 'genres') {
      const hasGames = query.get('hasGames');
      if (hasGames === 'yes' || hasGames === 'no') {
        conditions.push(`${hasGames === 'yes' ? '' : 'NOT '}EXISTS
          (SELECT 1 FROM records AS games
           WHERE games.kind = 'games' AND EXISTS
           (SELECT 1 FROM json_each(games.payload, '$.genreIds') WHERE value = records.id))`);
      }
    }
    const where = conditions.join(' AND ');
    const sortFields = {
      games: { title: field('title'), year: field('releaseYear'), price: field('price'),
        rating: field('rating'), copiesAvailable: field('copiesAvailable') },
      developers: { name: field('name'), country: field('country'), year: field('foundedYear') },
      genres: { name: field('name') },
      publishers: { name: field('name'), country: field('country'), year: field('foundedYear') },
      players: { fullName: field('fullName'), username: field('username'),
        country: field('profile.country') },
    };
    const sort = sortFields[kind][query.get('sort')] ?? Object.values(sortFields[kind])[0];
    const order = query.get('order') === 'desc' ? 'DESC' : 'ASC';
    const pageSize = Math.max(1, Math.min(1000, Number.parseInt(query.get('pageSize') ?? '10') || 10));
    const page = Math.max(0, Number.parseInt(query.get('page') ?? '0') || 0);
    const totalItems = this.db.prepare(`SELECT COUNT(*) AS count FROM records WHERE ${where}`)
      .get(...params).count;
    const items = this.db.prepare(`SELECT payload FROM records WHERE ${where}
      ORDER BY ${sort} ${order}, id ASC LIMIT ? OFFSET ?`)
      .all(...params, pageSize, page * pageSize).map(row => JSON.parse(row.payload));
    return { items, page, pageSize, totalItems,
      totalPages: Math.max(1, Math.ceil(totalItems / pageSize)) };
  }
}

module.exports = { CatalogDatabase, kinds };
