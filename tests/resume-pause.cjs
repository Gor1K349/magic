const fs=require('node:fs'),path=require('node:path'),run=require('./lua.cjs');
const root=path.resolve(__dirname,'..'),src=n=>fs.readFileSync(path.join(root,'src',n+'.luau'),'utf8');
const runtime=src('Runtime'),gate=runtime.slice(runtime.indexOf('local function gate('),runtime.indexOf('local function activeClock('));
const apply=runtime.slice(runtime.indexOf('local function apply('),runtime.indexOf('local function poseMatches('));
const resume=runtime.slice(runtime.indexOf('connect(resumeButton.MouseButton1Click'),runtime.indexOf('connect(settingsOnlyButton.MouseButton1Click'));
console.log(run('local QUEUE=(function()\n'+src('CreateQueue')+'\nend)()\n'+String.raw`
local now,pendingCount,listener=0,0,nil
local events,sends,owned,ready,disconnected={},0,0,0,0
local pausing,missing,cancelled=false,false,false
local Q={clock=function()return now end,timeout=function()return 2 end,window=function()return 4 end,
 pausing=function()return pausing end,pendingChanged=function(n)pendingCount=n end,
 gate=function()
  assert(not cancelled,"cancelled")
  if pausing and pendingCount==0 then ready=ready+1;assert(sends==4,"New Create escaped before pause");pausing=false end
 end,
 subscribe=function(fn)listener=fn;return function()listener=nil;disconnected=disconnected+1 end end,
 matches=function(p,r)return p.Index==r.Index end,overlaps=function()return false end,
 owned=function()owned=owned+1 end,progress=function()end,unacknowledged=function(p)assert(#p==4)end,
 create=function(r)sends=sends+1;events[#events+1]={Due=now+0.2,Request=r}end,
 sleep=function()
  now=now+0.05
  if sends==4 and ready==0 then pausing=true end
  if missing then return end
  for i=#events,1,-1 do local e=events[i];if e.Due<=now then table.remove(events,i);listener(e.Request)end end
 end,
}
local requests={};for i=1,12 do requests[i]={Index=i,Name="Part"}end
assert(#QUEUE(Q)(requests)==12 and sends==12 and owned==12 and ready==1 and pendingCount==0 and disconnected==1)
now=0;events={};sends=0;owned=0;ready=0;pausing=false;missing=true
assert(not pcall(QUEUE(Q),requests));assert(sends==4 and owned==0 and ready==0 and pendingCount==0 and disconnected==2)
cancelled=true;assert(not pcall(QUEUE(Q),requests));assert(sends==4 and pendingCount==0 and disconnected==3)
return "PASS: pause drains existing Create window before stopping; no new sends while draining; missing ack still times out once; cancellation cleanup"
`));
console.log(run(String.raw`
local state={job={PausedSeconds=0,AdaptiveDelay=0.03,Retries=0},pendingCreates=2,pauseRequested=true}
local PROFILE={RetryCount=0}
local now,pauses,waits,applied=0,0,0,0
local os={clock=function()return now end}
local function log()end
local function checkpoint()end
state.onPauseReady=function()assert(state.pendingCreates==0 and not state.awaitingCommand);pauses=pauses+1 end
local task={wait=function()assert(state.paused);waits=waits+1;now=now+1;state.paused=false end}
`+gate+String.raw`
gate();assert(pauses==0 and state.pauseRequested)
state.pendingCreates=0;state.awaitingCommand=true;gate();assert(pauses==0)
state.awaitingCommand=false;gate();assert(pauses==1 and waits==1 and state.job.PausedSeconds==1)
local value=false
local function send()applied=applied+1 end
local function awaitRead(check)
 assert(state.awaitingCommand)
 state.pauseRequested=true;gate();assert(pauses==1,"Setter paused before acknowledgment")
 value=true;return check()
end
`+apply+String.raw`
apply("setting",{n=4,"LogicProp",{},"Image","123"},function()return value end)
assert(applied==1 and pauses==2 and not state.awaitingCommand and waits==2)
value=false
assert(not pcall(apply,"transport",{n=3,"Move",{}},function()error("predicate fails")end))
assert(not state.awaitingCommand,"Exception leaked in-flight command state")
return "PASS: actual Runtime gate/setter waits for acknowledgment before safe pause; flags clear on errors"
`));
console.log(run('local FACTORY=(function()\n'+src('Reconcile')+'\nend)()\n'+String.raw`
local R=FACTORY({gate=function()end},{})
local requests={{Key="g:1",Kind="geometry",Index=1,Name="Part"},{Key="g:2",Kind="geometry",Index=2,Name="Part"},{Key="g:3",Kind="geometry",Index=3,Name="Part"},{Key="l:1",Kind="logic",Index=1,Name="Image"}}
local matches={["g:1"]={Status="Matched"},["g:2"]={Status="Unresolved"},["g:3"]={Status="Missing"},["l:1"]={Status="Matched"}}
local cp={Records={["g:2"]={Pending=true}}}
local first=R.ResumePlan(requests,matches,cp)
assert(not first.CanContinue and #first.Offered==1 and first.Offered[1].Key=="g:2"and #first.Blocked==0 and next(first.DeferredGeometry)==nil)
local accepted=R.ResumePlan(requests,matches,cp,{["g:2"]=true})
assert(accepted.CanContinue and accepted.DeferredGeometry[2]=="g:2")
matches["g:2"].Status="Matched"
assert(R.ResumePlan(requests,matches,cp,{["g:2"]=true}).DeferredGeometry[2]==nil,"Late confirmed object was omitted")
matches["g:2"].Status="Ambiguous"
assert(#R.ResumePlan(requests,matches,cp,{["g:2"]=true}).Blocked==1)
matches["g:2"].Status="Unresolved";cp.IncompleteMetadata=true
assert(#R.ResumePlan(requests,matches,cp,{["g:2"]=true}).Blocked>=1)
cp.IncompleteMetadata=false;matches["l:1"].Status="Unresolved";cp.Records["l:1"]={Pending=true}
assert(#R.ResumePlan(requests,matches,cp,{["g:2"]=true,["l:1"]=true}).Blocked==1,"Pending logic silently omitted")
cp.Records["g:2"].Pending=nil
assert(#R.ResumePlan(requests,matches,cp,{["g:2"]=true}).Blocked==2,"Known created object silently omitted")
return "PASS: deferral requires explicit acceptance; only pending geometry; ambiguity, logic and corrupt metadata still stop; late matches reused"
`));
console.log(run('local PROFILE=(function()\n'+src('LogicProfile')+'\nend)()\nlocal TRANSFER=(function()\n'+src('Transfer')+'\nend)()\n'+String.raw`
local function pose(x)return{x,0,0,1,0,0,0,1,0,0,0,1}end
local CF={};CF.__index=CF
local function cf(v)return setmetatable({values=v},CF)end
function CF.__mul(a,b)return b end
local Logic=PROFILE({})
local data={UseWorldCoordinates=true,Parts={},Decals={{PartIndex=2,Texture="rbxasset://textures/SpawnLocation.png",Face="Top",Transparency=0}}}
for i=1,3 do data.Parts[i]={ClassName=i==2 and"SpawnLocation"or"Part",Shape="Block",CFrame=pose(i),Size={1,1,1},Color={1,0,0},Material="Plastic",Transparency=0,CanCollide=true}end
local acquired,commands={},0
local D={cf=cf,vec=function(v)return v end,color=function(v)return v end,pack=function(v)return{values=v}end,
 gate=function()end,progress=function()end,encode=tostring,valueKey=tostring,batchSize=function()return 48 end,
 materialExists=function()return true end,isBreakable=function()return false end,
 poseMatches=function(p,pose,size)return Logic.Equal(p.CFrame,pose)and Logic.Equal(p.Size,size)end,
 await=function(fn)return fn()end,decalMatches=function()error("Deferred decal was verified")end}
D.acquire=function(requests)
 local result={}
 for _,r in ipairs(requests)do assert(r.Key~="g:2","Unconfirmed Create was retried");acquired[#acquired+1]=r.Key;result[#result+1]={Parent=true,CFrame=r.CFrame,Size={4,1,2},Color={0,0,0},Material={Name="Metal"},Transparency=1,CanCollide=false}end
 return result
end
D.apply=function(_,args,check)
 commands=commands+1
 if args[1]=="Move"then for _,v in ipairs(args[2])do v[1].CFrame,v[1].Size=v[2],v[3]end
 else for _,p in ipairs(args[2])do
  if args[1]=="Color"then p.Color=args[3]elseif args[1]=="Material"then p.Material={Name=args[3]}
  elseif args[1]=="Transparency"then p.Transparency=tonumber(args[3])elseif args[1]=="Collide"then p.CanCollide=args[4]else error("Unexpected mutation")end
 end end
 assert(check())
end
local T=TRANSFER(D,Logic)
local result=T.Build(data,cf(pose(0)),false,{Resume=true,DeferredGeometry={[2]="g:2"}})
assert(result.Success and result.Partial and not result.Complete and result.DeferredParts==1 and result.DeferredDecals==1)
assert(#acquired==2 and acquired[1]=="g:1"and acquired[2]=="g:3"and result.Parts==2)
assert(#data.Parts==3 and #data.Decals==1 and data.Parts[2].ClassName=="SpawnLocation","Source was truncated")
assert(not pcall(T.Build,data,cf(pose(0)),false,{DeferredGeometry={[2]="g:2"}}))
return "PASS: actual Transfer continues remaining geometry; deferred slot/decal untouched; stable keys, explicit incomplete report and intact source"
`));
console.log(run('local RECONCILE=(function()\n'+src('Reconcile')+'\nend)()\n'+String.raw`
local state={data={},sourceRaw="source",sourceFile="map.autov2",job={}}
local config={MaxObjects=0}
local workspace={StreamingEnabled=false}
local cp={Token="token",Records={["g:2"]={Pending=true}},Transform={},CopyLogicBlocks=true,SkipUnsupportedParts=true}
local requests={{Key="g:1",Kind="geometry",Index=1,Name="Part"},{Key="g:2",Kind="geometry",Index=2,Name="Part"}}
local matches={["g:1"]={Status="Matched"},["g:2"]={Status="Unresolved"}}
local Reconcile=RECONCILE({gate=function()end},{})
function Reconcile.Requests()return requests end
function Reconcile.ResumeMatch()return matches end
local function cf(v)return v end
local function planFor()return{}end
local function candidates()return{}end
local function progress()end
local function previewClear()end
local activated,builds=0,0
local Journal={Read=function()return cp end,Activate=function()activated=activated+1 end}
local expectedDeferral=true
local Transfer={Build=function(_,_,_,options)
 builds=builds+1;assert(options.Resume and options.MaxObjects==0)
 assert((options.DeferredGeometry[2]=="g:2")==expectedDeferral)
 return{Success=true}
end}
local resumeButton={MouseButton1Click={}}
local trigger,result
local function connect(_,fn)trigger=fn end
local function run(_,fn)result=fn()end
`+resume+String.raw`
trigger();assert(result.ContinuationOffered and result.Success==false and builds==0 and activated==0)
assert(resumeButton.Text=="Продолжить без 1 спорных")
trigger();assert(builds==1 and activated==1 and state.resumeOffer==nil)
trigger();assert(result.ContinuationOffered and builds==1)
matches["g:2"].Status="Matched";expectedDeferral=false
trigger();assert(builds==2 and activated==2,"Late match did not replace stale deferral offer")
matches["g:2"].Status="Unresolved";trigger();assert(result.ContinuationOffered)
state.sourceRaw="another-source";trigger();assert(result.ContinuationOffered and builds==2,"Acceptance leaked across files")
matches["g:2"].Status="Ambiguous";assert(not pcall(trigger)and builds==2 and state.resumeOffer==nil)
return "PASS: actual Resume UI requires second click, binds offer to exact source/token, rescans late matches and rejects ambiguity before mutations"
`));
