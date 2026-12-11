const {test,before,after}=require('node:test');
const assert=require('node:assert/strict');
const {startPocketBase}=require('./pocketbase_test_server.cjs');
let backend,admin,worker,user;
async function request(method,path,body,token){const response=await fetch(backend.origin+path,{method,headers:{'content-type':'application/json',...(token?{authorization:token}:{})},body:body===undefined?undefined:JSON.stringify(body)});return{status:response.status,body:response.status===204?null:await response.json()};}
const records=(name,id='')=>'/api/collections/'+name+'/records'+(id?'/'+id:'');
async function login(role){const result=await request('POST','/api/collections/users/auth-with-password',{identity:role+'@example.com',password:role[0].toUpperCase()+role.slice(1)+'123!'});assert.equal(result.status,200);return result.body;}
before(async()=>{backend=await startPocketBase();admin=await login('admin');worker=await login('worker');user=await login('user');});
after(async()=>{await backend?.stop();});
test('PocketBase generates catalog API and seeds relations',async()=>{const r=await request('GET',records('games')+'?expand=publisherId,developerIds,genreIds',undefined,user.token);assert.equal(r.status,200);assert.equal(r.body.totalItems,25);assert.ok(r.body.items[0].expand.publisherId.name);assert.ok(r.body.items[0].expand.developerIds.length);});
test('anonymous catalog and regular user player access are filtered',async()=>{assert.equal((await request('GET',records('games'))).body.totalItems,0);assert.equal((await request('GET',records('players'),undefined,user.token)).body.totalItems,0);assert.ok((await request('GET',records('players'),undefined,worker.token)).body.totalItems>0);});
test('register, authenticate, refresh; role escalation rejected',async()=>{
 const email='new-user@example.com',password='NewUser123!';
 const created=await request('POST',records('users'),{email,password,passwordConfirm:password,name:'Новый пользователь',role:'user'});assert.equal(created.status,200,JSON.stringify(created));assert.match(created.body.id,/^[a-z0-9]{15}$/);assert.equal(created.body.password,undefined);
 const logged=await request('POST','/api/collections/users/auth-with-password',{identity:email,password});assert.equal(logged.status,200);
 assert.equal((await request('POST','/api/collections/users/auth-refresh',{},logged.body.token)).status,200);
 assert.notEqual((await request('PATCH',records('users',created.body.id),{role:'admin'},logged.body.token)).status,200);
 assert.notEqual((await request('POST',records('users'),{email:'escalation@example.com',password,passwordConfirm:password,name:'Bad',role:'admin'})).status,200);
 assert.equal((await request('PATCH',records('users',created.body.id),{role:'worker'},admin.token)).status,200);
 assert.equal((await request('GET',records('users'),undefined,user.token)).body.totalItems,0);
});
test('CRUD, native IDs, soft delete, worker cannot restore or permanently delete',async()=>{
 const r=await request('POST',records('genres'),{name:'Тестовый жанр',description:'Test'},worker.token);assert.equal(r.status,200);const id=r.body.id;
 assert.equal((await request('PATCH',records('genres',id),{name:'Обновлено'},worker.token)).status,200);
 assert.equal((await request('PATCH',records('genres',id),{deletedAt:new Date().toISOString()},worker.token)).status,200);
 assert.equal((await request('GET',records('genres',id),undefined,user.token)).status,404);
 assert.equal((await request('PATCH',records('genres',id),{deletedAt:''},worker.token)).status,404);
 assert.equal((await request('DELETE',records('genres',id),undefined,worker.token)).status,404);
 assert.equal((await request('PATCH',records('genres',id),{deletedAt:''},admin.token)).status,200);
 assert.equal((await request('DELETE',records('genres',id),undefined,admin.token)).status,204);
});
test('user cannot create catalog records; references protect deletion',async()=>{
 assert.notEqual((await request('POST',records('genres'),{name:'Denied'},user.token)).status,200);
 for(const c of ['developers','genres','publishers']){
  const id='000000000000001';
  assert.equal((await request('DELETE',records(c,id),undefined,admin.token)).status,404,c);
  assert.equal((await request('PATCH',records(c,id),{deletedAt:new Date().toISOString()},admin.token)).status,404,c);
 }
});
test('statistics view is admin-only and reflects new records',async()=>{
 assert.equal((await request('GET',records('statistics','catalogstats001'),undefined,user.token)).status,404);
 const r=await request('GET',records('statistics','catalogstats001'),undefined,admin.token);assert.equal(r.status,200);assert.equal(r.body.games,25);assert.equal(r.body.users,4);
});
test('batch is transactional when one operation is forbidden',async()=>{
 const result=await request('POST','/api/batch',{requests:[{method:'POST',url:records('genres'),body:{name:'Must rollback'}},{method:'DELETE',url:records('games','000000000000001')}]},worker.token);assert.equal(result.status,400);
 const found=await request('GET',records('genres')+'?filter='+encodeURIComponent('name="Must rollback"'),undefined,admin.token);assert.equal(found.body.totalItems,0);
});
test('atomic claim never makes stock negative; invalid totals rejected',async()=>{
 const id='000000000000001';
 assert.equal((await request('PATCH',records('games',id),{copiesAvailable:1},admin.token)).status,200);
 const results=await Promise.all([request('POST',records('game_claims'),{game:id,claimedBy:worker.record.id},worker.token),request('POST',records('game_claims'),{game:id,claimedBy:worker.record.id},worker.token)]);
 assert.equal(results.filter(x=>x.status===200).length,1,JSON.stringify(results));
 assert.equal((await request('GET',records('games',id),undefined,admin.token)).body.copiesAvailable,0);
 assert.notEqual((await request('PATCH',records('games',id),{copiesAvailable:99999},admin.token)).status,200);
});
test('publisher partners and active game relations cannot be bypassed via REST',async()=>{
 const id='000000000000001';
 assert.notEqual((await request('PATCH',records('games',id),{developerIds:['000000000000010']},admin.token)).status,200);
 assert.notEqual((await request('PATCH',records('publishers',id),{developerIds:['000000000000009']},admin.token)).status,200);
});
test('numeric and relation filters return expected records',async()=>{
 const filter='price >= 30 && genreIds.id ?= "000000000000001"';
 const r=await request('GET',records('games')+'?filter='+encodeURIComponent(filter),undefined,user.token);
 assert.equal(r.status,200);assert.ok(r.body.totalItems>0);assert.ok(r.body.items.every(g=>g.price>=30 && g.genreIds.includes('000000000000001')));
});

