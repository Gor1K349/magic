'use strict';
const fs=require('node:fs'), path=require('node:path'), z=require('node:zlib'), crypto=require('node:crypto');
const limit=32*1024*1024, utf=new TextDecoder('utf8',{fatal:true});
const hash=b=>crypto.createHash('sha256').update(b).digest('hex');
function unpack(s){
 const code=s.replace(/\s/g,'');
 if(code.length>limit || !/^[A-Za-z0-9+/]+={0,2}$/.test(code))throw Error('Invalid Base64');
 const data=Buffer.from(code,'base64');
 const canonical=data.toString('base64');
 if(code!==canonical && code!==canonical.replace(/=+$/,''))throw Error('Invalid Base64 padding');
 if(data.length<4||data.readUInt32LE()!==0xfd2fb528)throw Error('Unknown envelope');
 return z.zstdDecompressSync(data,{maxOutputLength:limit});
}
function analyze(bytes){
 const raw=utf.decode(bytes),plain=/^\s*[\[{]/.test(raw);
 const body=plain?bytes:unpack(raw), json=utf.decode(body);
 let exactIntegers=0;
 function parse(text){
  return JSON.parse(text,(_,v,ctx)=>{
   if(typeof v==="number"&&!Number.isSafeInteger(v)&&/^-?\d+$/.test(ctx.source)){
    exactIntegers++;return ctx.source;
   }
   return v;
  });
 }
 const root=parse(json);
 if(!root||typeof root!=='object')throw Error('Unsupported root');
 const code=z.zstdCompressSync(body).toString('base64');
 if(!unpack(code).equals(body))throw Error('Byte round trip failed');
 const fields=new Map(), schema=new Map(),assets=[],nested=[],warnings=[],ids=new Set();
 let count=0,budget=limit;
 function visit(v,p,k,d){
  if(++count>300000||d>90||p.length>4096)throw Error('Structure limit');
  const type=v===null?'null':Array.isArray(v)?'array':typeof v;
  const sig=JSON.stringify([k,type]);schema.set(sig,(schema.get(sig)||0)+1);
  if(type==='array'||type==='object'){
   fields.set(p,[type]);
   for(const [name,x] of Object.entries(v)){
    const key=name.replaceAll('~','~0').replaceAll('/','~1');
    visit(x,p+'/'+key,k+'/'+(type==='array'?'[]':key),d+1);
   }
   return;
  }
  if(type==='number'&&(!Number.isFinite(v)||Number.isInteger(v)&&!Number.isSafeInteger(v)))throw Error('Unsafe number '+p);
  fields.set(p,[type,v]);
  if(type==='string'&&(/^\s*[\[{]/.test(v)||/^\s*KLUv/.test(v))){
    let obj;
    try{
     const t=/^\s*KLUv/.test(v)?utf.decode(unpack(v)):v;
     budget-=Buffer.byteLength(t);if(budget>=0)obj=parse(t);
    }catch{warnings.push('Opaque '+p)}
    if(budget<0)throw Error('Nested size limit');
    if(obj!==undefined){nested.push(p);visit(obj,p+'/~2',k+'/~2',d+1);return}
  }else if(type==='string'&&/\/(DATA|Dict)$/.test(p))warnings.push('Opaque '+p);
  const m=String(v).match(/^(?:rbxassetid:\/\/)?(\d+)$/);
  if(m&&(/rbxassetid:/.test(String(v))||/\/(animation(id)?|sound(id)?|mesh(id)?|texture(id)?|image(id)?|img|decal(id)?|assetid)$/i.test(p))){
   ids.add(m[1]);assets.push({path:p,id:m[1]});
  }
 }
 visit(root,'','',0);
 const blocks=root.LogicBlocks?.Blocks,refs=root.LogicBlocks?.References;
 if(Array.isArray(blocks)){
  const known=new Set();
  for(const b of blocks){
   if(b?.SourceId==null)warnings.push('Missing SourceId');
   else if(known.has(b.SourceId))warnings.push('Duplicate SourceId '+b.SourceId);
   else known.add(b.SourceId);
  }
  if(Array.isArray(refs))for(const r of refs)if(!known.has(r?.TargetSourceId))warnings.push('Unresolved TargetSourceId '+r?.TargetSourceId);
 }
 const summary={format:plain?'JSON':'Base64/Zstd/JSON',bytes:bytes.length,sha256:hash(bytes),decodedSHA256:hash(body),byteRoundTrip:true,gameBuild:null,gameVerified:false,fields:count,blocks:Array.isArray(blocks)?blocks.length:null,uniqueCandidates:ids.size,repeats:assets.length-ids.size,warnings};
 summary.exactIntegers=exactIntegers;
 return {root,summary,body,code,fields,assets,nested,schema:Array.from(schema,([s,n])=>[...JSON.parse(s),n])};
}
function diff(a,b){
 const out=[];
 for(const k of new Set([...a.keys(),...b.keys()])){
  if(JSON.stringify(a.get(k))!==JSON.stringify(b.get(k)))out.push([k,a.get(k)??['missing'],b.get(k)??['missing']]);
 }
 return out;
}
function main(files){
 const dir=path.resolve('reports',new Date().toISOString().replaceAll(':','-')+'-'+crypto.randomUUID().slice(0,6));
 fs.mkdirSync(dir,{recursive:true}); console.log(dir);
 const save=(n,data)=>fs.writeFileSync(path.join(dir,n),data,{flag:'wx'});
 const write=(n,v)=>save(n+'.json',JSON.stringify(v));
 const manifest=[];let prev;
 for(const [i,file] of files.entries()){
  const prefix=String(i+1).padStart(3,'0')+'-';
  const item={name:path.basename(file),prefix};manifest.push(item);
  try{
   if(fs.statSync(file).size>limit)throw Error('Input > 32 MiB');
   const raw=fs.readFileSync(file);save(prefix+'source.txt',raw);
   const a=analyze(raw);
   save(prefix+'decoded.json',a.body);save(prefix+'roundtrip.txt',a.code);
   write(prefix+'schema',a.schema);write(prefix+'fields',[...a.fields]);write(prefix+'nested',a.nested);write(prefix+'asset_candidates',a.assets);
   Object.assign(item,a.summary);
   if(prev){const changes=diff(prev,a.fields);write(prefix+'changes',changes);item.changes=changes.length}
   prev=a.fields;
  }catch(e){prev=null;item.error=e.message;process.exitCode=1}
  write(prefix+'status',item);console.log(i+1,'/',files.length,item);
 }
 write('manifest',manifest);
}
if(require.main===module){
 const args=process.argv.slice(2);
 if(args.length)main(args);else{console.error('node scan.cjs before.txt [after.txt ...]');process.exitCode=2}
}
module.exports={analyze,diff};
