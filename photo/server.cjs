'use strict';
const http=require('node:http'),fs=require('node:fs'),path=require('node:path'),crypto=require('node:crypto'),{spawn}=require('node:child_process');
const ROOT=__dirname;
function createApp({root=ROOT,python=path.join(root,'.venv','Scripts','python.exe')}={}){
  const token=crypto.randomBytes(24).toString('hex');let job=null,child=null,closing=false;
  function ready(){return fs.existsSync(python)&&fs.existsSync(path.join(root,'local','assets.json'))&&fs.existsSync(path.join(root,'local','TripoSR','tsr','system.py'))}
  function response(res,status,value,type='application/json; charset=utf-8'){
    res.writeHead(status,{'Content-Type':type,'Cache-Control':'no-store','X-Content-Type-Options':'nosniff','Content-Security-Policy':"default-src 'self'; script-src 'self' 'unsafe-inline'; style-src 'self' 'unsafe-inline'; img-src 'self' data: blob:; frame-ancestors 'none'"});res.end(typeof value==='string'?value:JSON.stringify(value));
  }
  async function body(req){let size=0,chunks=[];for await(const b of req){size+=b.length;if(size>16*1024*1024){const e=new Error('Upload exceeds 16 MiB');e.status=413;throw e}chunks.push(b)}return JSON.parse(Buffer.concat(chunks).toString('utf8'))}
  function append(target,data){target.Log=(target.Log+data.toString('utf8')).slice(-8000)}
  function launch(target,exe,args,onSuccess){
    if(closing||target.State==='cancelled')return;
    const proc=spawn(exe,args,{cwd:root,windowsHide:true,stdio:['ignore','pipe','pipe'],shell:false});child=proc;
    proc.stdout.on('data',b=>append(target,b));proc.stderr.on('data',b=>append(target,b));
    let settled=false;
    proc.on('error',err=>{if(settled)return;settled=true;if(child===proc)child=null;if(target.State!=='cancelled'){target.State='failed';target.Error=err.message}});
    proc.on('close',code=>{
      if(settled)return;settled=true;if(child===proc)child=null;
      if(target.State==='cancelled'||closing)return;
      if(code!==0){target.State='failed';target.Error='Process exited '+code+'; see log';return}
      try{onSuccess()}catch(e){target.State='failed';target.Error=e.message}
    });
  }
  const server=http.createServer(async(req,res)=>{
    try{
      const expected='127.0.0.1:'+server.address().port;
      if(req.headers.host!==expected)return response(res,403,{Error:'Invalid Host'});
      if(req.headers.origin&&req.headers.origin!=='http://'+expected)return response(res,403,{Error:'Invalid Origin'});
      if(req.method==='GET'&&req.url==='/')return response(res,200,fs.readFileSync(path.join(root,'index.html'),'utf8').replaceAll('@@TOKEN@@',token),'text/html; charset=utf-8');
      const url=new URL(req.url,'http://'+expected);
      if(!url.pathname.startsWith('/api/'))return response(res,404,{Error:'Not found'});
      if(req.headers['x-zero-token']!==token)return response(res,403,{Error:'Session token required'});
      if(req.method==='GET'&&url.pathname==='/api/status')return response(res,200,{Ready:ready(),Job:job&&{Id:job.Id,State:job.State,Error:job.Error,Log:job.Log,Parts:job.Parts,File:job.File,Generation:job.Generation}});
      if(req.method==='POST'&&url.pathname==='/api/cancel'){
        if(job&&['inference','voxelizing'].includes(job.State)){job.State='cancelled';if(child)child.kill()}
        return response(res,200,{Cancelled:true});
      }
      if(req.method==='GET'&&url.pathname==='/api/result'){
        if(!job||job.State!=='done')return response(res,409,{Error:'Result not ready'});
        return response(res,200,fs.readFileSync(job.Output,'utf8'));
      }
      if(req.method==='POST'&&url.pathname==='/api/generate'){
        if(child||job&&['inference','voxelizing'].includes(job.State))return response(res,409,{Error:'Another operation is running'});
        if(!ready())return response(res,503,{Error:'Run photo/setup.ps1 with Python 3.11 x64 first'});
        if(!req.headers['content-type']?.startsWith('application/json'))return response(res,415,{Error:'JSON required'});
        const input=await body(req),o=input.Options||{};
        if(child||job&&['inference','voxelizing'].includes(job.State))return response(res,409,{Error:'Another operation is running'});
        // Shared converter validates all numeric options before GPU work starts.
        const opts={resolution:o.resolution??32,maxParts:o.maxParts??4000,worldSize:o.worldSize??40,upAxis:o.upAxis??'z'};
        if(!Number.isInteger(opts.resolution)||opts.resolution<8||opts.resolution>64||!Number.isInteger(opts.maxParts)||opts.maxParts<1||opts.maxParts>20000||!Number.isFinite(opts.worldSize)||opts.worldSize<8||opts.worldSize>256||!['y','z'].includes(opts.upAxis))return response(res,400,{Error:'Invalid generation options'});
        if(typeof input.Image!=='string'||!/^data:image\/(png|jpeg);base64,[A-Za-z0-9+/=]+$/.test(input.Image))return response(res,400,{Error:'PNG or JPEG data URL required'});
        const bytes=Buffer.from(input.Image.slice(input.Image.indexOf(',')+1),'base64');
        const png=bytes.subarray(0,8).equals(Buffer.from([137,80,78,71,13,10,26,10])),jpg=bytes[0]===255&&bytes[1]===216&&bytes[2]===255;
        if(!png&&!jpg)return response(res,400,{Error:'Invalid image signature'});
        if(bytes.length>10*1024*1024)return response(res,413,{Error:'Image exceeds 10 MiB'});
        const id=crypto.randomUUID(),dir=path.join(root,'output',id);fs.mkdirSync(dir,{recursive:true});
        const image=path.join(dir,png?'input.png':'input.jpg'),mesh=path.join(dir,'mesh.obj'),output=path.join(dir,'zero_photo_'+id+'.autov2');fs.writeFileSync(image,bytes,{flag:'wx'});
        const target={Id:id,State:'inference',Log:'',Output:output,File:path.basename(output)};job=target;
        launch(target,python,[path.join(root,'inference.py'),'--image',image,'--output',mesh],()=>{
          target.State='voxelizing';
          launch(target,process.execPath,[path.join(ROOT,'mesh.cjs'),mesh,output,String(opts.resolution),String(opts.maxParts),String(opts.worldSize),opts.upAxis],()=>{
            const map=JSON.parse(fs.readFileSync(output,'utf8'));target.Parts=map.Parts.length;target.Generation=map.PhotoGeneration;target.State='done';
          });
        });
        return response(res,202,{Id:id});
      }
      return response(res,404,{Error:'Not found'});
    }catch(e){return response(res,e.status||400,{Error:e.message})}
  });
  function close(){closing=true;if(job&&child)job.State='cancelled';if(child)child.kill();server.close()}
  return{server,close};
}
module.exports={createApp};
if(require.main===module){
  const app=createApp(),port=Number(process.env.ZERO_PHOTO_PORT||8765);app.server.listen(port,'127.0.0.1',()=>console.log('zero photo: http://127.0.0.1:'+app.server.address().port));
  app.server.on('error',e=>{console.error(e.message);process.exitCode=1});process.on('SIGINT',app.close);process.on('SIGTERM',app.close);
}
