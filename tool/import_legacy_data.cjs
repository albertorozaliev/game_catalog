const fs=require('node:fs');const path=require('node:path');const crypto=require('node:crypto');const{spawnSync}=require('node:child_process');const{DatabaseSync}=require('node:sqlite');
async function main(){
 const root=path.resolve('pocketbase/pb_data');fs.mkdirSync(root,{recursive:true});
 const credentialsFile=path.join(root,'local-admin.json');
 let owner;
 if(fs.existsSync(credentialsFile))owner=JSON.parse(fs.readFileSync(credentialsFile,'utf8'));
 else {
  owner={email:'owner@catalog.local',password:crypto.randomBytes(24).toString('base64url')};
  const result=spawnSync(path.resolve('pocketbase/pocketbase.exe'),['superuser','upsert',owner.email,owner.password,'--dir='+root,'--migrationsDir='+path.resolve('pocketbase/pb_migrations')],{encoding:'utf8',windowsHide:true});
  if(result.status!==0)throw Error('Superuser initialization failed');
  fs.writeFileSync(credentialsFile,JSON.stringify(owner,null,2));
 }
 const base='http://127.0.0.1:8090';let token;
 async function request(method,url,body){const r=await fetch(base+url,{method,headers:{'content-type':'application/json',...(token?{authorization:token}:{})},body:body?JSON.stringify(body):undefined});const data=r.status===204?null:await r.json();if(!r.ok)throw Error('Import '+url+' failed: '+JSON.stringify(data));return data;}
 token=(await request('POST','/api/collections/_superusers/auth-with-password',{identity:owner.email,password:owner.password})).token;
 const records=new Map(),users=new Map();
 // The last served demonstration database takes precedence for duplicate records.
 for(const source of ['server/catalog.sqlite','build/demo.sqlite']){
  if(!fs.existsSync(source))continue;
  const db=new DatabaseSync(source,{readOnly:true});
  for(const row of db.prepare('SELECT kind,id,payload FROM records').all())records.set(row.kind+':'+row.id,{kind:row.kind,data:JSON.parse(row.payload)});
  for(const row of db.prepare('SELECT name,email,role FROM auth_users').all())users.set(row.email,row);
  db.close();
 }
 const id=n=>String(n).padStart(15,'0');
 let imported=0;
 for(const kind of ['developers','genres','publishers','games','players'])for(const row of records.values()){
  if(row.kind!==kind)continue;
  const data=row.data;data.id=id(data.id);data.deletedAt=data.deletedAt||'';
  for(const field of ['developerIds','genreIds'])if(data[field])data[field]=data[field].map(id);
  if(data.publisherId)data.publisherId=id(data.publisherId);
  delete data.genre;delete data.developerId;
  if(data.profile){data.profile.id=data.id;data.profile.playerId=data.id;}
  const url='/api/collections/'+kind+'/records';
  const found=await request('GET',url+'?filter='+encodeURIComponent('id="'+data.id+'"'));
  await request(found.totalItems?'PATCH':'POST',url+(found.totalItems?'/'+data.id:''),data);imported++;
 }
 const passwords=[];
 for(const data of users.values()){
  const found=await request('GET','/api/collections/users/records?filter='+encodeURIComponent('email='+JSON.stringify(data.email)));
  if(found.totalItems)continue;
  const password=crypto.randomBytes(18).toString('base64url');
  await request('POST','/api/collections/users/records',{...data,password,passwordConfirm:password,emailVisibility:true});
  passwords.push({email:data.email,temporaryPassword:password});
 }
 if(passwords.length)fs.writeFileSync(path.join(root,'migrated-user-passwords.json'),JSON.stringify(passwords,null,2));
 console.log(JSON.stringify({importedRecords:imported,importedUsers:passwords.length,credentialsSavedLocally:true}));
}
main().catch(e=>{console.error(e);process.exitCode=1;});
