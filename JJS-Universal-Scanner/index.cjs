'use strict';
const fs=require('node:fs'),path=require('node:path'),crypto=require('node:crypto');
const {analyze,diff}=require('./scan.cjs');
const catalog=require('./catalog.json');
const arr=v=>Array.isArray(v)?v:[];
function graph(root){
 const data=root?.LogicBlocks??root;
 const blocks=arr(data?.Blocks),refs=arr(data?.References);
 const ids=new Map(),channels=new Map(),issues=[];
 const parent=blocks.map((_,i)=>i);
 function find(i){while(parent[i]!==i){parent[i]=parent[parent[i]];i=parent[i]}return i}
 function join(a,b){parent[find(a)]=find(b)}
 const nodes=blocks.map((block,index)=>{
  const id=block?.SourceId,attrs=block?.Attributes??{};
  if(id==null)issues.push({index,missing:'SourceId'});
  else {if(!ids.has(id))ids.set(id,[]);ids.get(id).push(index)}
  for(const side of ['I','O']){
   const key=attrs[side]; if(key==null||key==='')continue;
   if(typeof key!=='string'){issues.push({index,unparsed:side});continue}
   if(!channels.has(key))channels.set(key,{name:key,I:[],O:[]});
   channels.get(key)[side].push(index);
  }
  return {index,id,name:block?.Name,attributes:attrs,world:block?.WorldCFrame,size:block?.Size,color:block?.Color};
 });
 for(const [id,indices] of ids)if(indices.length>1)issues.push({duplicate:id,indices});
 for(const c of channels.values()){
  if(!c.O.length||!c.I.length){issues.push({unpaired:c.name});continue}
  for(const i of [...c.I,...c.O])join(i,c.O[0]);
 }
 const groups=new Map();
 for(const node of nodes){
  const g=find(node.index); if(!groups.has(g))groups.set(g,[]);
  const group=groups.get(g);group.push(node.index);
  const pos=node.world,origin=nodes[group[0]].world;
  if([origin,pos].every(p=>Array.isArray(p)&&p.length===12&&p.every(Number.isFinite)))
   node.deltaWorld=pos.slice(0,3).map((v,i)=>v-origin[i]);
 }
 const links=refs.map(r=>({reference:r,indices:ids.get(r?.TargetSourceId)??[]}));
 for(const l of links)if(l.indices.length!==1)issues.push({invalidReference:l.reference});
 return {source:data?.Source,format:data?.Format,selection:root?.SelectionCapture,nodes,links,exactChannelCandidates:[...channels.values()],possibleGroups:[...groups.values()],issues,decals:arr(root?.Decals),partCount:arr(root?.Parts).length};
}
function build(session){
 const at=(...p)=>path.join(session,...p);
 const version='index-'+new Date().toISOString().replaceAll(':','-')+'-'+crypto.randomUUID().slice(0,6);
 fs.mkdirSync(at(version));
 const save=(file,data)=>fs.writeFileSync(at(version,file),Buffer.isBuffer(data)?data:JSON.stringify(data),{flag:'wx'});
 const read=file=>JSON.parse(fs.readFileSync(file,'utf8').replace(/^\uFEFF/,''));
 const list=folder=>fs.readdirSync(at(folder),{withFileTypes:true}).filter(e=>e.isFile()).map(e=>e.name).sort();
 const observations=new Map(),assets=new Map(),errors=[],files=[],counts=new Map(),parameters=[],known=new Map();
 const add=(id,e)=>{if(!assets.has(id))assets.set(id,[]);assets.get(id).push(e)};
 for(const [kind,label,id,url] of catalog.assets){
  if(!known.has(id))known.set(id,[]);known.get(id).push({kind,label,url});
 }
 let lines=0,frames=0,empty=0;
 for(const file of list('frames').filter(f=>f.endsWith('.png'))){
  try{
   const frame=read(at('frames',file+'.json'));
   if(frame.sha256!==crypto.createHash('sha256').update(fs.readFileSync(at('frames',file))).digest('hex').toUpperCase())throw Error('Frame changed');
   frames++;if(!frame.lines.length)empty++;
   const category=frame.category;
   counts.set(category,(counts.get(category)||0)+1);
   for(const [row,line] of frame.lines.entries()){
    const value=line.text.trim().replace(/\s+/g,' '),key=JSON.stringify([category,value]);
    if(!value)continue;
    const location={file,row};lines++;
    if(!observations.has(key))observations.set(key,{category,value,evidence:[]});
    observations.get(key).evidence.push(location);
    for(const m of value.matchAll(/\b\d{6,20}\b/g))add(m[0],{...location,category,source:'ocr'});
    const pair=value.match(/^(.{1,100}?)\s*[:=]\s*(.+)$/);
    if(pair)parameters.push({...location,category,key:pair[1],value:pair[2]});
   }
  }catch(e){errors.push({file,error:e.message})}
 }
 const library=require('./library.cjs')(save,catalog);
 const prev=new Map();let blocks=0,groups=0;
 for(const [i,file] of list('inputs').filter(f=>/\.(txt|json)$/i.test(f)).entries()){
  const prefix=String(i+1).padStart(3,'0')+'-',category=file.split('_')[0];
  try{
   if(fs.statSync(at('inputs',file)).size>33554432)throw Error('Input > 32 MiB');
   const a=analyze(fs.readFileSync(at('inputs',file)));
   const map=graph(a.root);
   blocks+=map.nodes.length;groups+=map.possibleGroups.filter(g=>g.length>1).length;
   save(prefix+'graph.json',map);save(prefix+'decoded.json',a.body);save(prefix+'fields.json',[...a.fields]);
   save(prefix+'nested.json',a.nested);save(prefix+'schema.json',a.schema);
   const index={file,prefix,category,...a.summary,graphIssues:map.issues.length};
   const old=prev.get(category);
   if(old){
    const changes=diff(old.fields,a.fields);
    save(prefix+'changes.json',changes);index.comparedTo=old.file;index.changes=changes.length;
   }
   prev.set(category,{file,fields:a.fields});
   for(const item of a.assets)add(item.id,{file,category,path:item.path,source:'export'});
   library.record(index,a,map);files.push(index);console.log(file,a.summary.fields,'fields');
  }catch(e){errors.push({file,error:e.message});prev.delete(category)}
 }
 const results=[...assets].map(([id,evidence])=>({id,evidence,listed:known.get(id)??[],bothSources:new Set(evidence.map(e=>e.source)).size>1}));
 save('asset_index.json',results);save('observations.json',[...observations.values()]);save('parameter_candidates.json',parameters);
 save('errors.json',errors);
 const summary={version,frames,empty,byCategory:Object.fromEntries(counts),lines,unique:observations.size,repeated:lines-observations.size,idCandidates:assets.size,correlated:results.filter(x=>x.bothSources).length,blocks,possibleMultiBlockGroups:groups,files,errors:errors.length,verifiedInGame:false};
 library.finish(summary,observations,results,errors);
 const payload=JSON.stringify([summary,[...observations.values()],results,parameters]).replaceAll('<','\\u003c');
 save('overview.html',Buffer.from(fs.readFileSync(path.join(__dirname,'view.html'),'utf8').replace('__PAYLOAD__',()=>payload)));
 save('manifest.json',summary);
 console.log(JSON.stringify({...summary,files:files.length},null,2));
 if(errors.length){console.log(errors.slice(0,6));process.exitCode=1}
}
if(require.main===module)build(path.resolve(process.argv[2]));
module.exports={graph,build};


