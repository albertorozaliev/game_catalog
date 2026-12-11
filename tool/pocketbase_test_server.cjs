const fs=require('node:fs');
const path=require('node:path');
const os=require('node:os');
const net=require('node:net');
const {spawn}=require('node:child_process');
async function startPocketBase({build}={}) {
 const executable=path.resolve(process.env.POCKETBASE_BIN || (process.platform==='win32'?'pocketbase/pocketbase.exe':'pocketbase/pocketbase'));
 const temporary=fs.mkdtempSync(path.join(os.tmpdir(),'catalog-pb-'));
 const probe=net.createServer();await new Promise(r=>probe.listen(0,'127.0.0.1',r));const port=probe.address().port;await new Promise(r=>probe.close(r));
 const publicDir=path.join(temporary,'public');fs.mkdirSync(publicDir);
 if(build)fs.cpSync(path.resolve(build),path.join(publicDir,'game_catalog'),{recursive:true});
 let log='';
 const child=spawn(executable,['serve','--http=127.0.0.1:'+port,'--dir='+path.join(temporary,'data'),'--publicDir='+publicDir,'--migrationsDir='+path.resolve('pocketbase/pb_migrations'),'--automigrate=false'],{env:{...process.env,PB_SEED_DEMO:'true'},windowsHide:true,stdio:['ignore','pipe','pipe']});
 child.stdout.on('data',d=>log+=d);child.stderr.on('data',d=>log+=d);
 const origin='http://127.0.0.1:'+port;
 const stop=async()=>{if(child.exitCode===null){child.kill();await new Promise(r=>child.once('exit',r));}fs.rmSync(temporary,{recursive:true,force:true});};
 try {
  for(let i=0;i<100;i++){
   if(child.exitCode!==null)throw Error('PocketBase exited: '+log);
   try{const response=await fetch(origin+'/api/health');if(response.ok)return{origin,stop};}catch{}
   await new Promise(r=>setTimeout(r,100));
  }
  throw Error('PocketBase did not start');
 }catch(error){await stop();throw error;}
}
module.exports={startPocketBase};
