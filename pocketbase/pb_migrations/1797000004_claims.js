// A claim is an ordinary PocketBase record; SQLite updates stock in the same transaction.
migrate((app) => {
 const writer='(@request.auth.role = "admin" || @request.auth.role = "worker")';
 const c=new Collection({name:'game_claims',type:'base',
  listRule:'@request.auth.role = "admin" || claimedBy = @request.auth.id',
  viewRule:'@request.auth.role = "admin" || claimedBy = @request.auth.id',
  createRule:writer+' && @request.body.claimedBy = @request.auth.id',updateRule:null,deleteRule:null,
  fields:[
   {name:'game',type:'relation',collectionId:app.findCollectionByNameOrId('games').id,maxSelect:1,required:true,cascadeDelete:true},
   {name:'claimedBy',type:'relation',collectionId:app.findCollectionByNameOrId('users').id,maxSelect:1,required:true,cascadeDelete:false},
   {name:'created',type:'autodate',onCreate:true,onUpdate:false}
  ]});
 app.save(c);
 app.db().newQuery(`CREATE TRIGGER claim_available BEFORE INSERT ON game_claims WHEN NOT EXISTS (SELECT 1 FROM games WHERE id=NEW.game AND deletedAt='' AND copiesAvailable>0) BEGIN SELECT RAISE(ABORT, 'No available copies'); END`).execute();
 app.db().newQuery(`CREATE TRIGGER claim_stock AFTER INSERT ON game_claims BEGIN UPDATE games SET copiesAvailable=copiesAvailable-1 WHERE id=NEW.game; END`).execute();
});
