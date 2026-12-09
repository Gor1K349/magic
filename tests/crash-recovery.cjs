const fs=require('node:fs'),path=require('node:path'),run=require('./lua.cjs');
const root=path.resolve(__dirname,'..'),src=n=>fs.readFileSync(path.join(root,'src',n+'.luau'),'utf8');
const modules=['Checkpoint','Reconcile','CrashRecovery','LogicProfile','Transfer'].map(n=>'local '+n+'=(function()\n'+src(n)+'\nend)()\n').join('');
console.log(run(modules+String.raw`
local function copy(t)if type(t)~="table"then return t end;local r={};for k,v in pairs(t)do r[k]=copy(v)end;return r end
local encoded,serial={},0
local function encode(v)serial=serial+1;local key="json:"..serial;encoded[key]=copy(v);return key end
local function decode(v)return copy(assert(encoded[v],"invalid JSON"))end
local files,writes={},0
local function pose(x)return{x,0,0,1,0,0,0,1,0,0,0,1}end
local CF={};CF.__index=CF
local function cf(v)return setmetatable({values=v},CF)end
function CF.__mul(a,b)return b end
local function part(x,name,kind,size)
 local p={CFrame=cf(pose(x)),Size=size or{1,1,1},Name=name or"Part",ClassName="Part",Kind=kind or"geometry",Alive=true,Shape="Block",Color={0,0,0},Material={Name="Plastic"},Transparency=0,CanCollide=true,Attributes={}}
 function p:GetAttribute(k)return self.Attributes[k]end
 return p
end
local job="old-server";local token=0
local JD={placeId=9391468976,placeVersion=3695,jobId=job,now=function()return 1 end,token=function()token=token+1;return "token"..token end,
 read=function(f)return assert(files[f],"missing "..f)end,write=function(f,v)files[f]=v;writes=writes+1 end,encode=encode,decode=decode,
 components=function(v)return v.values end,live=function(p)return p.Alive end,pose=function(p)return p.CFrame.values,p.Size end,tag=function(p,t)p.Tag=t end}
local old=Checkpoint(JD)
old.Begin("source-v1","map.autov2",cf(pose(0)),true,true)
local existing=part(10);local logic=part(30,"Image","logic");logic.Attributes={IMG="old",I="001",O="02"}
old.Bind(existing,{Key="g:1",Kind="geometry",Index=1,Name="Part",ClassName="Part"},true)
old.Bind(logic,{Key="l:1",Kind="logic",Index=1,Name="Image",ClassName="Part"},true)
old.Save()
old.BeforeCreate({Key="g:2",Kind="geometry",Index=2,Name="Part",ClassName="Part",CFrame=cf(pose(20)),Size={2,2,2}})
job="new-server";JD.jobId=job
local C=Checkpoint(JD)
assert(not pcall(C.Read,"source-v1"),"Ordinary same-server guard removed")
local before=writes;local origin=C.ReadForRecovery("source-v1")
assert(writes==before and origin.RecoveryOnly and origin.RecoveryJobId==job)
assert(origin.Records["g:1"]and origin.Records["g:2"]==nil and origin.RecoveryPending["g:2"].Pending and origin.IgnoredOldPending==1)
assert(not pcall(C.Activate,origin),"Old server metadata activated")
assert(not pcall(C.ReadForRecovery,"wrong-source"))
JD.placeVersion=3696;assert(not pcall(C.ReadForRecovery,"source-v1"));JD.placeVersion=3695
local Logic=LogicProfile({})
local D={gate=function()end,cf=cf,vec=function(v)return v end,color=function(v)return v end,pack=function(v)return{values=v}end,
 position=function(v)return v.CFrame and{v.CFrame.values[1],0,0}or{v.values[1],0,0}end,
 near=function(p,v)return math.abs(p.CFrame.values[1]-v.values[1])<0.025 end,
 exactNear=function(p,v)return math.abs(p.CFrame.values[1]-v.values[1])<=0.001 end,
 poseMatches=function(p,v,size)return Logic.Equal(p.CFrame.values,v.values)and Logic.Equal(p.Size,size)end,
 geometryMatches=function(p,r)return p.ClassName==r.ClassName and p.Shape=="Block"end,
 initialGeometry=function(r)if r.Kind=="geometry"and r.ClassName=="Part"then return cf(pose(r.CFrame.values[1])),{1,1,1}end end,
}
local R=Reconcile(D,Logic)
D.recoveryEquivalent=function(a,b)return Logic.Equal(a.CFrame.values,b.CFrame.values)and Logic.Equal(a.Size,b.Size)and Logic.Equal(a.Color,b.Color)and Logic.Equal(a.Attributes,b.Attributes)end
local data={UseWorldCoordinates=true,Parts={},Decals={},LogicBlocks={Format=Logic.Profile.Format,Source={PlaceId=9391468976,PlaceVersion=3695},References={},Blocks={}}}
for i=1,2 do data.Parts[i]={ClassName="Part",Shape="Block",CFrame=pose(i*10),Size={2,2,2},Color={1,0,0},Material="Plastic",Transparency=0,CanCollide=true}end
for i=1,2 do data.LogicBlocks.Blocks[i]={Name="Image",ClassName="Part",SourceId=i,WorldCFrame=pose(20+i*10),Size={1,1,1},Color={1,1,1},Attributes={IMG="000123",I="001",O="02"}}end
-- Simulate native save/reload losing the client-side tags.
existing.Tag=nil;logic.Tag=nil
local objects={existing,logic}
local function candidates()
 local result={};for _,p in ipairs(objects)do if p.Alive then result[#result+1]={Part=p,Kind=p.Kind,Name=p.Name,ClassName=p.ClassName,Tag=p.Tag}end end;return result
end
local requests=R.Requests(data,cf(pose(0)),true,false)
local matched=R.RecoverMatch(requests,candidates(),origin)
assert(matched["g:1"].Status=="Matched"and matched["g:2"].Status=="Missing")
assert(matched["l:1"].Status=="Matched"and matched["l:2"].Status=="Missing")
local wrong=part(20);wrong.ClassName="WedgePart";objects[#objects+1]=wrong
assert(R.RecoverMatch(requests,candidates(),origin)["g:2"].Status=="Unresolved","Wrong-class obstruction duplicated")
objects[#objects]=nil
local late=part(20);objects[#objects+1]=late
assert(R.RecoverMatch(requests,candidates(),origin)["g:2"].Part==late,"Exact old-pending initial Part was not found")
objects[#objects]=nil
local duplicate=part(10);objects[#objects+1]=duplicate
assert(R.RecoverMatch(requests,candidates(),origin)["g:1"].Status=="Ambiguous")
objects[#objects]=nil
-- Dense details 0.02 apart must not be mistaken for duplicates.
local dense=part(10.02);objects[#objects+1]=dense
assert(R.RecoverMatch(requests,candidates(),origin)["g:1"].Part==existing)
objects[#objects]=nil
existing.Shape="Ball";assert(R.RecoverMatch(requests,candidates(),origin)["g:1"].Status=="Unresolved");existing.Shape="Block"
-- Interchangeable staged cubes form a complete one-to-one component, not a
-- duplicate error merely because their final source sizes/orientations differ.
local grouped={requests[1],{Key="g:3",Index=3,Kind="geometry",Name="Part",ClassName="Part",CFrame=cf(pose(10)),Size={3,3,3},Record=data.Parts[1]}}
origin.Records["g:3"]={CFrame=pose(10),Size={1,1,1}}
objects[#objects+1]=duplicate
local gm=R.RecoverMatch(grouped,candidates(),origin)
assert(gm["g:1"].Status=="Matched"and gm["g:3"].Status=="Matched"and gm["g:1"].Part~=gm["g:3"].Part)
duplicate.Color={0,1,0}
assert(R.RecoverMatch(grouped,candidates(),origin)["g:1"].Status=="Ambiguous","Non-equivalent candidates guessed")
duplicate.Color={0,0,0};objects[#objects]=nil
gm=R.RecoverMatch(grouped,candidates(),origin)
assert(gm["g:1"].Status=="Matched"and gm["g:3"].Status=="Missing","Known component shortage not recovered")
origin.Records["g:3"]=nil
local unrelated=part(50);unrelated.Size={5,5,5};objects[#objects+1]=unrelated
local unsent={{Key="g:99",Index=99,Kind="geometry",Name="Part",ClassName="Part",CFrame=cf(pose(50)),Size={2,2,2},Record=data.Parts[1]}}
assert(R.RecoverMatch(unsent,candidates(),origin)["g:99"].Status=="Unresolved","Unrelated geometry at target was guessed away")
origin.IncompleteMetadata=true
assert(R.RecoverMatch(unsent,candidates(),origin)["g:99"].Status=="Unresolved","Incomplete metadata used as proof of no send")
origin.IncompleteMetadata=false;objects[#objects]=nil
local begins,builds,commands,newCreates=0,0,0,0
local activeFresh,reused
local T
local E={gate=function()end,streaming=function()return false end,jobId=function()return job end,
 source=function()return"source-v1",data,"map.autov2"end,readCheckpoint=C.ReadForRecovery,
 requests=function(d,cp)return R.Requests(d,cf(cp.Transform),cp.CopyLogicBlocks,false)end,candidates=candidates,
 snapshot=function(p)return{Pose=copy(p.CFrame.values),Size=copy(p.Size),Name=p.Name,Shape=p.Shape}end,
 same=function(p,s)return p.Alive and s and Logic.Equal(p.CFrame.values,s.Pose)and Logic.Equal(p.Size,s.Size)and p.Name==s.Name and p.Shape==s.Shape end,
 begin=function(fresh,seeds)
  begins=begins+1
  local cp=C.BeginRecovery(fresh.Raw,fresh.File,cf(fresh.Checkpoint.Transform),true,true,seeds,fresh.Checkpoint)
  assert(cp.JobId==job and cp.Records["g:1"].Created==false and cp.Records["l:1"].Created==false and cp.Records["g:2"]==nil)
  local persisted=C.Read("source-v1");assert(persisted.Records["g:1"].Recovered and persisted.RecoveryOriginFile)
  assert(files[persisted.RecoveryOriginFile]and files[persisted.SourceShadow]=="source-v1")
  activeFresh=fresh
 end,
 build=function(fresh)builds=builds+1;local r=T.Build(data,cf(fresh.Checkpoint.Transform),true,{Resume=true,SkipUnsupportedParts=true});C.Save();return r end,
}
local recovery=CrashRecovery(E,R)
local result=recovery.Analyze();assert(result.RecoveryReview and result.Summary.Matched==2 and result.Summary.Missing==2 and commands==0 and begins==0)
-- A late native restore between analysis and acceptance forces a fresh review.
objects[#objects+1]=late
result=recovery.Apply();assert(result.RecoveryChanged and commands==0 and begins==0)
objects[#objects]=nil;recovery.Clear();recovery.Analyze()
existing.CFrame=cf(pose(11))
result=recovery.Apply();assert(result.RecoveryChanged and begins==0 and commands==0)
existing.CFrame=cf(pose(10));recovery.Clear();recovery.Analyze()
local function createMany(reqs)
 local result={}
 for _,r in ipairs(reqs)do
  newCreates=newCreates+1;C.BeforeCreate(r)
  local p=part(r.CFrame.values[1],r.Name,r.Kind);C.Bind(p,r,true);objects[#objects+1]=p;result[#result+1]=p
 end
 return result
end
D.acquire=function(reqs)
 local out={};reused=reused or{}
 for _,r in ipairs(reqs)do local m=activeFresh.Matches[r.Key]
  if m.Status=="Matched"then out[#out+1]=m.Part;reused[m.Part]=true;C.Bind(m.Part,r,false)
  else assert(m.Status=="Missing");out[#out+1]=createMany({r})[1]end
 end;return out
end
D.reused=function(p)return reused and reused[p]end
D.materialExists=function()return true end;D.batchSize=function()return 48 end;D.encode=encode;D.valueKey=encode
D.progress=function()end;D.await=function(f)return f()end;D.live=function(p)return p.Alive end;D.isBreakable=function()return false end
D.logicRead=function(p,plan)return p.Attributes[plan.Attribute]end
D.logicMatches=function(p,plan)return Logic.Equal(p.Attributes[plan.Attribute],plan.Expected)end
D.verifyReferences=function()end
D.apply=function(_,args,check)
 commands=commands+1;assert(args[1]~="Delete")
 if args[1]=="Move"then for _,v in ipairs(args[2])do v[1].CFrame,v[1].Size=v[2],v[3]end
 else for _,p in ipairs(args[2])do
  if args[1]=="Color"then p.Color=args[3]elseif args[1]=="Material"then p.Material={Name=args[3]}
  elseif args[1]=="Transparency"then p.Transparency=tonumber(args[3])elseif args[1]=="Collide"then p.CanCollide=args[4]
  elseif args[1]=="LogicProp"then assert(args[3]=="Image");p.Attributes.IMG=args[4]
  elseif args[1]=="Inputs"then p.Attributes.I,p.Attributes.O=args[3],args[4]
  else error("Unexpected command "..args[1])end
 end end;assert(check(),"Readback failed: "..args[1])
end
T=Transfer(D,Logic)
local realBuild=E.build
E.build=function()error("modelled memory pause then Stop")end
assert(not pcall(recovery.Apply)and newCreates==0 and begins==1)
local context=C.ReadRecoveryContext("source-v1")
assert(not context.RecoveryOnly and context.JobId==job and context.RecoveredFromOtherServer)
assert(not pcall(C.ReadForRecovery,"source-v1"),"Strict cross-server-only reader changed")
E.readCheckpoint=C.ReadRecoveryContext
E.begin=function(fresh,seeds)
    assert(not fresh.Checkpoint.RecoveryOnly)
    C.Activate(fresh.Checkpoint)
    for _,entry in ipairs(seeds)do C.Bind(entry.Part,entry.Request,false)end
    C.Save();activeFresh=fresh
end
E.build=realBuild
local resumed=CrashRecovery(E,R)
local review=resumed.Analyze()
assert(review.Summary.CanRecover and review.Summary.Matched==2 and review.Summary.Missing==2)
result=resumed.Apply()
assert(result.Success and result.CrossServerRecovery and result.RecoveredExisting==2 and result.InitiallyMissing==2)
assert(newCreates==2 and builds==1 and begins==1,"Recovery duplicated existing objects")
assert(existing.Size[1]==2 and existing.Color[1]==1 and logic.Attributes.IMG=="000123"and logic.Attributes.I=="001")
local cp=C.Read("source-v1")
assert(cp.Records["g:1"].Created==false and cp.Records["l:1"].Created==false)
assert(cp.Records["g:2"].Created==true and cp.Records["l:2"].Created==true)
assert(not pcall(C.ReadForRecovery,"source-v1"),"Same-server recovery accepted")
E.streaming=function()return true end;assert(not pcall(recovery.Analyze))
return "PASS: exact-source new-server analysis; strict Resume guard; missing tags and staged poses; dense parts disambiguated; late pending arrival; wrong shape/class/duplicates block; second-click recheck; real Transfer reuses geometry+logic, creates only missing, repairs values; seeded checkpoint durable before creates; reused objects never owned"
`));
