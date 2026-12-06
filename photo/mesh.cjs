'use strict';
// Dependency-free, bounded OBJ -> colored solid voxels -> merged Roblox blocks.
const assert=require('node:assert/strict');
const finite=x=>Number.isFinite(x);
function parseOBJ(text){
  assert(Buffer.byteLength(text)<=64*1024*1024,'OBJ exceeds 64 MiB');
  const vertices=[],colors=[],faces=[];
  for(const raw of text.split(/\r?\n/)){
    const line=raw.trim().split(/\s+/);if(!line[0]||line[0][0]==='#')continue;
    if(line[0]==='v'){
      assert(vertices.length<500000,'Too many OBJ vertices');
      const v=line.slice(1,4).map(Number);assert(v.length===3&&v.every(finite),'Invalid vertex');vertices.push(v);
      const c=line.length>=7?line.slice(4,7).map(Number):[.7,.7,.7];
      assert(c.length===3&&c.every(x=>finite(x)&&x>=0&&x<=1),'Vertex colors must be normalized RGB');colors.push(c);
    }else if(line[0]==='f'){
      const ids=line.slice(1).map(s=>{assert(/^-?\d+(\/.*)?$/.test(s),'Invalid OBJ face');let n=Number(s.split('/')[0]);n=n<0?vertices.length+n:n-1;assert(Number.isInteger(n)&&n>=0&&n<vertices.length,'Face index out of range');return n});
      assert(ids.length>=3&&ids.length<=64,'Face must have 3–64 vertices');
      for(let i=1;i<ids.length-1;i++){assert(faces.length<1000000,'Too many triangles');faces.push([ids[0],ids[i],ids[i+1]])}
    }
  }
  assert(vertices.length>=3&&faces.length,'OBJ has no triangle mesh');return{vertices,colors,faces};
}
const sub=(a,b)=>a.map((x,i)=>x-b[i]);
const cross=(a,b)=>[a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]];
const dot=(a,b)=>a.reduce((n,x,i)=>n+x*b[i],0);
function intersects(tri,center){
  const v=tri.map(a=>sub(a,center)),edges=[sub(v[1],v[0]),sub(v[2],v[1]),sub(v[0],v[2])];
  const axes=[[1,0,0],[0,1,0],[0,0,1],cross(edges[0],edges[1])];
  for(const e of edges)for(const axis of [[1,0,0],[0,1,0],[0,0,1]])axes.push(cross(e,axis));
  for(const a of axes){const p=v.map(x=>dot(x,a)),r=.500001*a.reduce((n,x)=>n+Math.abs(x),0);if(Math.min(...p)>r||Math.max(...p)<-r)return false}
  return true;
}
// Closest barycentric weights on a triangle (including edges and corners).
function weights(p,a,b,c){
  const ab=sub(b,a),ac=sub(c,a),ap=sub(p,a),d1=dot(ab,ap),d2=dot(ac,ap);
  if(d1<=0&&d2<=0)return[1,0,0];
  const bp=sub(p,b),d3=dot(ab,bp),d4=dot(ac,bp);if(d3>=0&&d4<=d3)return[0,1,0];
  const vc=d1*d4-d3*d2;if(vc<=0&&d1>=0&&d3<=0){const v=d1/(d1-d3);return[1-v,v,0]}
  const cp=sub(p,c),d5=dot(ab,cp),d6=dot(ac,cp);if(d6>=0&&d5<=d6)return[0,0,1];
  const vb=d5*d2-d1*d6;if(vb<=0&&d2>=0&&d6<=0){const w=d2/(d2-d6);return[1-w,0,w]}
  const va=d3*d6-d5*d4;if(va<=0&&d4-d3>=0&&d5-d6>=0){const w=(d4-d3)/(d4-d3+d5-d6);return[0,1-w,w]}
  const sum=va+vb+vc;if(Math.abs(sum)<1e-20)return[1/3,1/3,1/3];const v=vb/sum,w=vc/sum;return[1-v-w,v,w];
}
function voxelize(mesh,resolution,upAxis){
  const verts=mesh.vertices.map(v=>upAxis==='z'?[v[0],v[2],-v[1]]:v);
  const lo=[Infinity,Infinity,Infinity],hi=[-Infinity,-Infinity,-Infinity];
  for(const v of verts)for(let a=0;a<3;a++){lo[a]=Math.min(lo[a],v[a]);hi[a]=Math.max(hi[a],v[a])}
  const extent=Math.max(...hi.map((v,a)=>v-lo[a]));assert(extent>1e-12,'Mesh has zero extent');
  const n=resolution+2,scale=resolution/extent,id=(x,y,z)=>x+n*(y+n*z),grid=new Int32Array(n*n*n),distance=new Float32Array(n*n*n);distance.fill(Infinity);
  const vv=verts.map(v=>v.map((x,a)=>(x-lo[a])*scale+1));let checks=0,surface=0;
  for(const f of mesh.faces){
    const tri=f.map(i=>vv[i]);if(dot(cross(sub(tri[1],tri[0]),sub(tri[2],tri[0])),cross(sub(tri[1],tri[0]),sub(tri[2],tri[0])))<1e-20)continue;
    const min=[0,1,2].map(a=>Math.max(1,Math.floor(Math.min(...tri.map(v=>v[a]))-.00001)));
    const max=[0,1,2].map(a=>Math.min(resolution,Math.floor(Math.max(...tri.map(v=>v[a]))+.00001)));
    for(let z=min[2];z<=max[2];z++)for(let y=min[1];y<=max[1];y++)for(let x=min[0];x<=max[0];x++){
      assert(++checks<=40000000,'Voxel work budget exceeded; reduce grid or simplify mesh');
      const center=[x+.5,y+.5,z+.5];if(!intersects(tri,center))continue;
      const index=id(x,y,z),w=weights(center,...tri),point=[0,1,2].map(a=>w.reduce((s,v,i)=>s+v*tri[i][a],0)),dist=dot(sub(point,center),sub(point,center));
      if(dist>=distance[index])continue;
      const c=[0,1,2].map(a=>Math.round(w.reduce((s,v,i)=>s+v*mesh.colors[f[i]][a],0)*15));
      if(!grid[index])surface++;grid[index]=1+(c[0]<<8)+(c[1]<<4)+c[2];distance[index]=dist;
    }
  }
  assert(surface,'No voxel surface found');
  // Flood exterior, then propagate nearest surface colors into sealed interiors.
  const outside=new Uint8Array(grid.length),queue=new Int32Array(grid.length);let head=0,tail=0;queue[tail++]=0;outside[0]=1;
  const neighbors=(index,visit)=>{const x=index%n,y=Math.floor(index/n)%n,z=Math.floor(index/n/n);if(x)visit(index-1);if(x<n-1)visit(index+1);if(y)visit(index-n);if(y<n-1)visit(index+n);if(z)visit(index-n*n);if(z<n-1)visit(index+n*n)};
  while(head<tail){const index=queue[head++];neighbors(index,j=>{if(!outside[j]&&!grid[j]){outside[j]=1;queue[tail++]=j}})}
  head=tail=0;for(let i=0;i<grid.length;i++)if(grid[i])queue[tail++]=i;
  let interior=0;while(head<tail){const i=queue[head++];neighbors(i,j=>{if(!outside[j]&&!grid[j]){grid[j]=grid[i];queue[tail++]=j;interior++}})}
  return{grid,n,resolution,surface,interior,checks,ratio:hi.map((v,a)=>(v-lo[a])/extent)};
}
function merge(vox,worldSize,maxParts){
  const {n,resolution}=vox,g=vox.grid.slice(),id=(x,y,z)=>x+n*(y+n*z),parts=[],unit=worldSize/resolution;
  for(let z=1;z<=resolution;z++)for(let y=1;y<=resolution;y++)for(let x=1;x<=resolution;x++){
    const color=g[id(x,y,z)];if(!color)continue;let sx=1,sy=1,sz=1;
    while(x+sx<=resolution&&g[id(x+sx,y,z)]===color)sx++;
    outerY:while(y+sy<=resolution){for(let a=0;a<sx;a++)if(g[id(x+a,y+sy,z)]!==color)break outerY;sy++}
    outerZ:while(z+sz<=resolution){for(let b=0;b<sy;b++)for(let a=0;a<sx;a++)if(g[id(x+a,y+b,z+sz)]!==color)break outerZ;sz++}
    for(let c=0;c<sz;c++)for(let b=0;b<sy;b++)for(let a=0;a<sx;a++)g[id(x+a,y+b,z+c)]=0;
    const code=color-1,c=[(code>>8)&15,(code>>4)&15,code&15].map(v=>v/15);
    parts.push({ClassName:'Part',Shape:'Block',CFrame:[(x-1+sx/2)*unit-worldSize*vox.ratio[0]/2,(y-1+sy/2)*unit,(z-1+sz/2)*unit-worldSize*vox.ratio[2]/2,1,0,0,0,1,0,0,0,1],Size:[sx*unit,sy*unit,sz*unit],Color:c,Material:'SmoothPlastic',Transparency:0,Reflectance:0,CanCollide:true,CastShadow:true,Breakable:false});
    if(parts.length>maxParts)return null;
  }
  return parts;
}
function convert(text,options={}){
  const resolution=options.resolution??32,maxParts=options.maxParts??4000,worldSize=options.worldSize??40,upAxis=options.upAxis??'z';
  assert(Number.isInteger(resolution)&&resolution>=8&&resolution<=64,'Grid must be 8–64');
  assert(Number.isInteger(maxParts)&&maxParts>=1&&maxParts<=20000,'Part budget must be 1–20000');
  assert(finite(worldSize)&&worldSize>=8&&worldSize<=256,'Size must be 8–256 studs');assert(['y','z'].includes(upAxis),'Up axis must be y or z');
  const mesh=parseOBJ(text);let used=resolution,vox,parts;const attempts=[];
  while(used>=4){vox=voxelize(mesh,used,upAxis);parts=merge(vox,worldSize,maxParts);attempts.push({Resolution:used,Fits:!!parts});if(parts)break;used=Math.max(3,Math.floor(used*.8))}
  assert(parts,'Cannot fit complete shape into part budget; increase budget');
  return{Format:'ZeroJJSMapV1',Source:{PlaceId:9391468976,PlaceVersion:3695,GeneratedFromPhoto:true},UseWorldCoordinates:true,ZeroNormalized:true,ExporterVersion:'0.1.9',Parts:parts,Decals:[],PhotoGeneration:{Backend:'TripoSR',InputIsReconstruction:true,HiddenSurfacesInferred:true,RequestedResolution:resolution,Resolution:used,UpAxis:upAxis,WorldSize:worldSize,MaxParts:maxParts,SurfaceVoxels:vox.surface,InteriorVoxels:vox.interior,Attempts:attempts,VertexColorBits:4,CompleteGrid:true}};
}
module.exports={parseOBJ,intersects,voxelize,merge,convert};
if(require.main===module){const fs=require('node:fs');const[input,output,...rest]=process.argv.slice(2);assert(input&&output,'node photo/mesh.cjs input.obj output.autov2 [grid=32] [budget=4000] [size=40] [up=z]');const map=convert(fs.readFileSync(input,'utf8'),{resolution:Number(rest[0]??32),maxParts:Number(rest[1]??4000),worldSize:Number(rest[2]??40),upAxis:rest[3]??'z'});fs.writeFileSync(output,JSON.stringify(map),{flag:'wx'});console.log(JSON.stringify({File:output,Parts:map.Parts.length,...map.PhotoGeneration}))}
