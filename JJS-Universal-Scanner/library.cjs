'use strict';
const categories='SkillBuilder Character Moveset Timeline Special Awakening Animations Sounds NativeVFX Particles Meshes Textures Logic Map Branches Tags Conditions Decals Mechanics Properties Other'.split(' ');
module.exports=function(save,catalog){
 const coverage=new Map(categories.map(k=>[k,{exports:0,rows:0,frames:0,fields:0}]));
 const bucket=k=>coverage.get(k)||coverage.get('Other');
 const terms=new Map(),presets=[],schema=new Map(),duplicates=[],seen=new Map();
 function index(text,ref){
  for(const token of new Set(String(text).toLowerCase().match(/[\p{L}\p{N}_]+/gu))){
   if(token.length>120)continue;
   if(!terms.has(token))terms.set(token,[]);
   terms.get(token).push(ref);
  }
 }
 function record(item,a,map){
  const {category,file,prefix,sha256}=item;
  const b=bucket(category);b.exports++;b.fields+=a.fields.size;
  if(seen.has(sha256)){duplicates.push([seen.get(sha256),file]);return}
  seen.set(sha256,file);
  for(const [path,type,n] of a.schema){
   const key=JSON.stringify([category,path,type]);
   if(!schema.has(key))schema.set(key,{category,path,type,count:0,examples:[]});
   const row=schema.get(key);row.count+=n;
   if(row.examples.length<3)row.examples.push(prefix);
  }
  const containers=new Set(a.nested);
  for(const [path,[type,value]] of a.fields){
   if(containers.has(path)||value===undefined||String(value).length>256)continue;
   index(path.split('/').pop()+' '+value,[prefix,path]);
  }
  for(const members of map.possibleGroups){
   const nodes=members.map(i=>map.nodes[i]);
   presets.push({file,prefix,members,names:nodes.map(x=>x.name??null),ids:nodes.map(x=>x.id??null),confirmed:false});
  }
 }
 function finish(summary,observations,results,errors){
  let i=0;
  for(const {category,value} of observations.values()){bucket(category).rows++;index(value,['ocr',i++])}
  for(const [k,n] of Object.entries(summary.byCategory))bucket(k).frames+=n;
  catalog.assets.forEach(([kind,label,id],n)=>index([kind,label,id].join(' '),['catalog',n]));
  const rows=[...coverage].map(([category,b])=>({category,...b,next:b.exports?'Сравнить пару с одним изменением':b.rows?'Добавить штатный экспорт, если доступен':b.frames?'Проверить язык и масштаб OCR':'Нет данных. Записать панель или добавить экспорт'}));
  const warnings=summary.files.reduce((n,x)=>n+x.warnings.length+x.graphIssues,0);
  Object.assign(summary,{scanner:'0.3',duplicateFiles:duplicates.length,uniqueInputs:seen.size,groupCandidates:presets.length,warnings,unknownSemantics:schema.size,inputBytes:summary.files.reduce((n,x)=>n+x.bytes,0)});
  save('coverage.json',rows);save('preset_candidates.json',presets);save('duplicates.json',duplicates);
  save('observed_schema.json',[...schema.values()]);save('search.json',Object.fromEntries(terms));
  save('catalog.json',catalog);
  const lines=['JJS 0.3 | Версия игры неизвестна. Проверка в игре не проводилась.',
   'Блоки по снимкам '+summary.blocks+' | Группы-кандидаты '+presets.length+' | ID-кандидаты '+results.length,
   'Повторные файлы '+duplicates.length+' | Прочитано байт экспортов '+summary.inputBytes,
   'Ошибки '+errors.length+' | Предупреждения '+warnings+' | Пути и типы без проверки смысла '+schema.size,
   ...errors.map(e=>e.file+' '+e.error),
   ...summary.files.map(f=>f.file+' | '+f.prefix+'graph.json | Замечания '+f.graphIssues+' | Изменения '+(f.changes??'—')+' '+f.warnings.join(', ')),
   ...rows.map(r=>r.category+' | Экспорты '+r.exports+' | Строки OCR '+r.rows+' | '+r.next),
   'Для проверки границ пресета экспортируйте один пресет отдельно. Для проверки эффекта приложите запись воспроизведения.'];
  save('report.txt',Buffer.from('\uFEFF'+lines.join('\r\n')));
  console.log(lines.slice(1,4).join('\n'));
 }
 return {record,finish};
};

