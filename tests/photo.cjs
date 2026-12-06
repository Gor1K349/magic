const assert=require('node:assert/strict'),fs=require('node:fs'),os=require('node:os'),path=require('node:path'),run=require('./lua.cjs');
const {convert,parseOBJ,intersects,voxelize,merge}=require('../photo/mesh.cjs'),{createApp}=require('../photo/server.cjs');
const cube=`v 0 0 0 1 0 0
v 1 0 0 1 0 0
v 1 1 0 1 0 0
v 0 1 0 1 0 0
v 0 0 1 1 0 0
v 1 0 1 1 0 0
v 1 1 1 1 0 0
v 0 1 1 1 0 0
f 1 4 3 2
f 5 6 7 8
f 1 2 6 5
f 2 3 7 6
f 3 4 8 7
f 4 1 5 8
`;
assert(intersects([[0,0,0],[1,0,0],[0,1,0]],[.5,.5,.5]));
assert(!intersects([[0,0,0],[1,0,0],[0,1,0]],[10,10,10]));
const map=convert(cube,{resolution:16,maxParts:10,worldSize:40,upAxis:'y'});
assert.equal(map.Parts.length,1);assert.deepEqual(map.Parts[0].Size,[40,40,40]);assert.deepEqual(map.Parts[0].Color,[1,0,0]);assert(map.PhotoGeneration.InteriorVoxels>0);
const vox=voxelize(parseOBJ(cube),16,'y');
assert.equal(vox.surface+vox.interior,16**3,'Sealed volume has gaps');
// Re-expand merged boxes: every occupied cell exactly once, no invented cells.
const grid=vox.grid;for(let i=0;i<grid.length;i++)if(grid[i])grid[i]=1+(i%13);
const parts=merge(vox,16,20000),expanded=new Set();
for(const p of parts){const start=[p.CFrame[0]+8-p.Size[0]/2,p.CFrame[1]-p.Size[1]/2,p.CFrame[2]+8-p.Size[2]/2];for(let z=0;z<p.Size[2];z++)for(let y=0;y<p.Size[1];y++)for(let x=0;x<p.Size[0];x++){const id=(start[0]+x+1)+vox.n*((start[1]+y+1)+vox.n*(start[2]+z+1));assert(grid[id]);assert(!expanded.has(id));expanded.add(id)}}
assert.equal(expanded.size,16**3);
const rainbow=cube.replace(/1 0 0\n/g,'0.2 0.4 0.8\n');
const budgeted=convert(rainbow,{resolution:32,maxParts:1,worldSize:32});assert.equal(budgeted.Parts.length,1);
assert.throws(()=>parseOBJ('v NaN 0 0\nf 1 1 1'));
assert.throws(()=>parseOBJ('v 0 0 0\nv 1 0 0\nv 0 1 0\nf 1 2 99'));
assert.throws(()=>convert(cube,{resolution:1000}));assert.throws(()=>convert(cube,{maxParts:0}));
// Validate the actual generated archive through the actual Luau transfer preflight.
const root=path.resolve(__dirname,'..'),src=n=>fs.readFileSync(path.join(root,'src',n+'.luau'),'utf8');
const luaValue=v=>typeof v==='string'?JSON.stringify(v):typeof v==='number'?String(v):typeof v==='boolean'?String(v):Array.isArray(v)?'{'+v.map(luaValue).join(',')+'}':'{'+Object.entries(v).map(([k,x])=>'['+JSON.stringify(k)+']='+luaValue(x)).join(',')+'}';
assert.equal(run(`local P=(function() ${src('LogicProfile')} end)();local T=(function() ${src('Transfer')} end)()({materialExists=function(s)return s=="SmoothPlastic"end},P({}));local ok,plan=T.Validate(${luaValue(map)});assert(ok and plan.Parts==1 and plan.SkippedParts==0);return "valid"`),'valid');
async function serverTest(){
  const tmp=fs.mkdtempSync(path.join(os.tmpdir(),'zero-photo-test-'));let app=createApp({root:tmp});
  fs.writeFileSync(path.join(tmp,'index.html'),fs.readFileSync(path.join(root,'photo','index.html')));
  try{
    await new Promise(resolve=>app.server.listen(0,'127.0.0.1',resolve));const base='http://127.0.0.1:'+app.server.address().port;
    const html=await(await fetch(base)).text(),token=html.match(/const token='([a-f0-9]+)'/)[1],headers={'X-Zero-Token':token,'Content-Type':'application/json'};
    assert.equal((await fetch(base+'/api/status')).status,403);
    assert.equal((await fetch(base+'/api/status',{headers:{...headers,Origin:'https://example.com'}})).status,403);
    const status=await(await fetch(base+'/api/status',{headers})).json();assert.equal(status.Ready,false);
    assert.equal((await fetch(base+'/api/result',{headers})).status,409);
    assert.equal((await fetch(base+'/api/generate',{method:'POST',headers,body:'{}'})).status,503);
    assert.equal((await fetch(base+'/api/cancel',{method:'POST',headers,body:'{}'})).status,200);
    // Backend contract modeled by a child executable: create a deterministic OBJ,
    // then exercise the real worker, result download and cancellation guards.
    // spawn(shell:false) cannot execute .cmd on Windows; use an executable Node
    // with a copied inference script. Its CLI argument contract is identical.
    fs.writeFileSync(path.join(tmp,'inference.py'),`const fs=require('fs');const a=process.argv;fs.writeFileSync(a[a.indexOf('--output')+1],${JSON.stringify(cube)});`);
    fs.mkdirSync(path.join(tmp,'local','TripoSR','tsr'),{recursive:true});fs.writeFileSync(path.join(tmp,'local','assets.json'),'{}');fs.writeFileSync(path.join(tmp,'local','TripoSR','tsr','system.py'),'');
    await new Promise(resolve=>{app.close();app.server.close(resolve)});
    app=createApp({root:tmp,python:process.execPath});await new Promise(resolve=>app.server.listen(0,'127.0.0.1',resolve));
    const base2='http://127.0.0.1:'+app.server.address().port,html2=await(await fetch(base2)).text(),token2=html2.match(/const token='([a-f0-9]+)'/)[1];
    const h2={'X-Zero-Token':token2,'Content-Type':'application/json'},image='data:image/png;base64,iVBORw0KGgo=';
    assert.equal((await fetch(base2+'/api/generate',{method:'POST',headers:h2,body:JSON.stringify({Image:image,Options:{resolution:-1}})})).status,400);
    assert.equal((await fetch(base2+'/api/generate',{method:'POST',headers:h2,body:JSON.stringify({Image:'data:image/png;base64,AAAA'})})).status,400);
    assert.equal((await fetch(base2+'/api/generate',{method:'POST',headers:h2,body:JSON.stringify({Image:image})})).status,202);
    let state;
    for(let i=0;i<200;i++){state=await(await fetch(base2+'/api/status',{headers:h2})).json();if(['done','failed'].includes(state.Job.State))break;await new Promise(r=>setTimeout(r,30))}
    assert.equal(state.Job.State,'done',JSON.stringify(state.Job));
    const result=await(await fetch(base2+'/api/result',{headers:h2})).json();assert.equal(result.Parts.length,1);assert.equal(result.PhotoGeneration.CompleteGrid,true);
    fs.writeFileSync(path.join(tmp,'inference.py'),'setTimeout(()=>{},20000);');
    assert.equal((await fetch(base2+'/api/generate',{method:'POST',headers:h2,body:JSON.stringify({Image:image})})).status,202);
    assert.equal((await fetch(base2+'/api/generate',{method:'POST',headers:h2,body:JSON.stringify({Image:image})})).status,409);
    await fetch(base2+'/api/cancel',{method:'POST',headers:h2,body:'{}'});
    const cancelled=await(await fetch(base2+'/api/status',{headers:h2})).json();assert.equal(cancelled.Job.State,'cancelled');
    assert.equal((await fetch(base2+'/api/result',{headers:h2})).status,409);
    await new Promise(resolve=>setTimeout(resolve,200));
  }finally{app.close();await new Promise(resolve=>app.server.close(resolve));fs.rmSync(tmp,{recursive:true,force:true})}
}
serverTest().then(()=>console.log('PASS: solid colored mesh conversion, merging exact occupancy, budgets, JJS preflight; real localhost server -> modeled inference child -> real voxel worker -> download; cancellation/no duplicate jobs; missing-backend diagnostic. Neural inference not executed.')).catch(e=>{console.error(e);process.exitCode=1});
