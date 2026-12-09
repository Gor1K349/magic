const fs=require('node:fs'),path=require('node:path'),run=require('./lua.cjs');
const root=path.resolve(__dirname,'..'),src=n=>fs.readFileSync(path.join(root,'src',n+'.luau'),'utf8'),runtime=src('Runtime');
const orchestration=runtime.slice(runtime.indexOf('local function run('),runtime.indexOf('local build=bodies.Build'));
const busyUI=runtime.slice(runtime.indexOf('do\n    local disabled={}'),runtime.indexOf('local minimized=false'));
console.log(run(String.raw`
local state={}
local function button(interactable)
 local v={Active=true,AutoButtonColor=true,TextTransparency=0,BackgroundTransparency=0,Parent=true,Interactable=interactable}
 function v:IsA(t)return t=="TextButton"end
 return v
end
local analyze=button(true);local pauseButton=button(true);local stopButton=button(true);local modeButton=button(true)
local legacy=button(nil)
setmetatable(legacy,{__index=function(_,k)if k=="Interactable"then error("unsupported property")end end,__newindex=function(t,k,v)assert(k~="Interactable");rawset(t,k,v)end})
local bodies={Build={GetDescendants=function()return{analyze,legacy,pauseButton,stopButton,modeButton}end}}
`+busyUI+String.raw`
state.onBusyChanged(true)
assert(not analyze.Active and not analyze.Interactable and analyze.TextTransparency==.45)
assert(pauseButton.Active and stopButton.Interactable and modeButton.Active)
assert(not legacy.Active)
state.onBusyChanged(false)
assert(analyze.Active and analyze.Interactable and analyze.TextTransparency==0 and legacy.Active)
return "PASS: actual busy UI disables actions, preserves pause/stop/speed, restores styles and supports clients without Interactable"
`));
console.log(run(String.raw`
local state={created={},busy=false};local queued={};local hooks={}
local game={PlaceId=9391468976,PlaceVersion=3695};local config={Delay=.03,RollbackOnError=false}
local Journal={Deactivate=function()end};local Memory={Sample=function()end}
local task={spawn=function(fn)queued[#queued+1]=fn end}
local os={clock=function()return 1 end,time=function()return 1 end}
local function safeNumbers(v)return v end
local Http={JSONEncode=function()return"report"end};local details={}
local function warn()end
local function log(s)state.message=s end
local nested,failCheckpoint=false,false
local writeHook
local function writefile()if writeHook then writeHook()end end
local function checkpoint()
 assert(state.busy and state.finishing,"UI unlocked before final persistence")
 if failCheckpoint then error("checkpoint disk failure")end
end
state.onBusyChanged=function(v)hooks[#hooks+1]=v end
`+orchestration+String.raw`
assert(run("Анализ",function()return{Success=true}end))
local message=state.message
assert(state.busy and #queued==1 and hooks[1]==true)
assert(run("Повтор",function()error("ran twice")end)==false)
assert(state.message==message and #queued==1,"Busy click destroyed progress")
writeHook=function()
 assert(state.busy and state.finishing)
 assert(run("During write",function()error("race")end)==false)
 nested=true
end
queued[1]();assert(nested and not state.busy and hooks[2]==false and state.lastReport.Running==false)
failCheckpoint=true;writeHook=nil
assert(run("Failure",function()return{}end));queued[2]()
assert(not state.busy and not state.finishing and state.job.FinalizationError,"Finalization exception locked UI forever")
assert(run("After failure",function()return{}end));failCheckpoint=false;queued[3]();assert(not state.busy)
return "PASS: actual operation lifecycle ignores duplicate clicks without changing status; controls stay locked through persistence; finalization failure always unlocks"
`));
console.log(run('local FACTORY=(function()\n'+src('Reconcile')+'\nend)()\n'+String.raw`
local clock,yields=0,0;local progress={}
local function pose(x)return{values={x,0,0}}end
local D={gate=function()end,clock=function()return clock end,yield=function()yields=yields+1 end,progress=function(p,i,n)progress[p]={i,n}end,
 position=function(v)clock=clock+.000001;return v.Pose and v.Pose.values or v.values end,
 near=function(p,v)return math.abs(p.Pose.values[1]-v.values[1])<.025 end,
 exactNear=function(p,v)return math.abs(p.Pose.values[1]-v.values[1])<=.001 end,
 poseMatches=function(p,v)clock=clock+.00001;return p.Pose.values[1]==v.values[1]end,
 cf=function(v)return pose(v[1])end}
local R=FACTORY(D,{})
local req,candidates={},{}
for i=1,5000 do local p={Pose=pose(i),Tag=nil};req[i]={Key="g:"..i,Index=i,Kind="geometry",ClassName="Part",Name="Part",CFrame=pose(i),Size={1,1,1}};candidates[i]={Part=p,Kind="geometry",ClassName="Part",Name="Part"}end
local found=R.Match(req,candidates)
assert(found["g:5000"].Status=="Matched"and yields>0 and yields<5000/25/3,"Fixed wait per 25 parts regressed")
assert(progress["Сопоставление построенного"][1]==5000 and progress["Индексирование карты"][1]==5000)
local existing={Pose=pose(10)}
local requests={{Key="g:1",Index=1,Kind="geometry",ClassName="Part",Name="Part",CFrame=pose(10),Size={1,1,1}},{Key="g:13333",Index=13333,Kind="geometry",ClassName="Part",Name="Part",CFrame=pose(10),Size={2,2,2}}}
local objects={{Part=existing,Kind="geometry",ClassName="Part",Name="Part",Tag="current|g:1"}}
local cp={Token="current",Records={["g:1"]={CFrame={10,0,0},Size={1,1,1}}}}
local matches=R.ResumeMatch(requests,objects,cp)
assert(matches["g:1"].Status=="Matched"and matches["g:13333"].Status=="Missing","Rebased checkpoint blocked an uncreated dense neighbor")
cp.Records["g:13333"]={Pending=true,CFrame={10,0,0},Size={2,2,2}}
assert(R.ResumeMatch(requests,objects,cp)["g:13333"].Status=="Unresolved","Current-server pending silently retried")
cp.Records["g:13333"].Pending=nil
assert(R.ResumeMatch(requests,objects,cp)["g:13333"].Status=="Unresolved","Previously known absent object recreated blindly")
cp.Records["g:13333"]=nil;cp.IncompleteMetadata=true
assert(R.ResumeMatch(requests,objects,cp)["g:13333"].Status=="Unresolved")
return "PASS: time-budgeted yields and phase progress; same-server resumed recovery handles consumed neighbors; pending/known missing/corrupt metadata remain guarded"
`));
