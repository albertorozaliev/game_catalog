// Cross-record constraints in SQLite; generated PocketBase REST endpoints stay unchanged.
migrate((app) => {
 const mismatch = `EXISTS (SELECT 1 FROM json_each(NEW.developerIds) AS d WHERE NOT EXISTS (SELECT 1 FROM publishers AS p, json_each(p.developerIds) AS pd WHERE p.id = NEW.publisherId AND pd.value = d.value))`;
 const inactive = `EXISTS (SELECT 1 FROM publishers WHERE id = NEW.publisherId AND deletedAt != '') OR EXISTS (SELECT 1 FROM developers WHERE deletedAt != '' AND id IN (SELECT value FROM json_each(NEW.developerIds))) OR EXISTS (SELECT 1 FROM genres WHERE deletedAt != '' AND id IN (SELECT value FROM json_each(NEW.genreIds)))`;
 for (const action of ['INSERT','UPDATE']) {
  app.db().newQuery(`CREATE TRIGGER games_relations_${action.toLowerCase()} BEFORE ${action} ON games WHEN (${mismatch}) OR (${inactive}) BEGIN SELECT RAISE(ABORT, 'Game relations must be active and developers must belong to publisher'); END`).execute();
 }
 app.db().newQuery(`CREATE TRIGGER publishers_partners_update BEFORE UPDATE OF developerIds ON publishers WHEN EXISTS (SELECT 1 FROM games AS g, json_each(g.developerIds) AS d WHERE g.publisherId = NEW.id AND d.value NOT IN (SELECT value FROM json_each(NEW.developerIds))) BEGIN SELECT RAISE(ABORT, 'Developer is used by a publisher game'); END`).execute();
});
