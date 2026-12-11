// Referential protections belong to the PocketBase access rules, not the UI.
migrate((app) => {
 const guards = {
  developers: 'games_via_developerIds.id = "" && publishers_via_developerIds.id = ""',
  genres: 'games_via_genreIds.id = ""',
  publishers: 'games_via_publisherId.id = ""'
 };
 for (const name in guards) {
  const c=app.findCollectionByNameOrId(name);
  c.deleteRule += ' && ('+guards[name]+')';
  c.updateRule += ' && (@request.body.deletedAt:changed = false || @request.body.deletedAt = "" || ('+guards[name]+'))';
  app.save(c);
 }
});
