const fs=require('node:fs'),path=require('node:path');
const fengari=process.env.FENGARI_DIR || path.dirname(require.resolve('fengari/package.json'));
const lua=require(fengari+'/src/lua.js'),laux=require(fengari+'/src/lauxlib.js');
const{to_luastring,to_jsstring}=require(fengari+'/src/fengaricore.js');
const L=laux.luaL_newstate();
for(const[n,f,e]of[['_G','lbaselib','luaopen_base'],['string','lstrlib','luaopen_string'],['table','ltablib','luaopen_table'],['math','lmathlib','luaopen_math']]){
    laux.luaL_requiref(L,to_luastring(n),require(fengari+'/src/'+f+'.js')[e],1);lua.lua_pop(L,1);
}
function push(v){
    if(v===null||v===undefined)return lua.lua_pushnil(L);
    if(typeof v==='boolean')return lua.lua_pushboolean(L,v);
    if(typeof v==='number')return lua.lua_pushnumber(L,v);
    if(typeof v==='string')return lua.lua_pushstring(L,to_luastring(v));
    lua.lua_newtable(L);
    for(let[k,x]of Object.entries(v)){if(Array.isArray(v))lua.lua_pushinteger(L,+k+1);else lua.lua_pushstring(L,to_luastring(k));push(x);lua.lua_settable(L,-3);}
}
function read(index){
    index=lua.lua_absindex(L,index);
    switch(lua.lua_type(L,index)){
        case lua.LUA_TNIL:return null;
        case lua.LUA_TBOOLEAN:return lua.lua_toboolean(L,index);
        case lua.LUA_TNUMBER:return lua.lua_tonumber(L,index);
        case lua.LUA_TSTRING:return to_jsstring(lua.lua_tolstring(L,index));
        case lua.LUA_TTABLE:{
            const object={};let count=0,max=0,array=true;lua.lua_pushnil(L);
            while(lua.lua_next(L,index)){const k=read(-2);object[k]=read(-1);count++;if(typeof k!=='number'||k<1||k%1!==0)array=false;else max=Math.max(max,k);lua.lua_pop(L,1);}
            return array&&max===count?Array.from({length:max},(_,i)=>object[i+1]):object;
        }
        default:throw Error('Unsupported bridge type');
    }
}
for(const[name,fn]of[['ENCODE',v=>JSON.stringify(v)],['DECODE',s=>JSON.parse(s)]]){
    lua.lua_pushjsfunction(L,()=>{try{push(fn(read(1)));return 1}catch(e){return laux.luaL_error(L,to_luastring(e.message))}});lua.lua_setglobal(L,to_luastring(name));
}
const src=name=>fs.readFileSync(path.join(__dirname,'..','src',name+'.luau'),'utf8');
const runtime=src('Runtime');
const pack=runtime.slice(runtime.indexOf('local function pack('),runtime.indexOf('local function cframeMatches('));
const normalize=runtime.slice(runtime.indexOf('safeNumbers=function('),runtime.indexOf('local function gate('));
const snapshot=runtime.slice(runtime.indexOf('local function captureCount('),runtime.indexOf('local function previewClear('));
const save=runtime.slice(runtime.indexOf('local function saveCurrent('),runtime.indexOf('connect(buildButton.MouseButton1Click'));
const load=runtime.slice(runtime.indexOf('local function loadCurrent('),runtime.indexOf('connect(listButton.MouseButton1Click'));
const planFor=runtime.slice(runtime.indexOf('local function planFor('),runtime.indexOf('local function captureCount('));
const fixture=String.raw`
local Logic=PROFILE({decode=DECODE,compress=function(s)return "Z:"..s end})
local Transfer=TRANSFER({materialExists=function()return true end},Logic)
local state={job={},releaseCaches=function()end}
local game={PlaceId=9391468976,PlaceVersion=3695}
local config={CopyLogicBlocks=true,SaveWorldPosition=true,SkipUnsupportedParts=true,MaxObjects=0}
local workspace={StreamingEnabled=false,FindFirstChild=function()end}
local waits,cancelled=0,false
local task={wait=function()waits=waits+1 end}
local function gate()assert(not cancelled,"cancelled")end
local function live(p)return p~=nil end
local function log()end
local function checkpoint()end
local Memory={Sample=function()end}
local function typeof(v)return type(v)=="table"and v.NativeType or type(v)end
local function components(v)return v.values end
local safeNumbers
local files={}
local guid=0
local Http={JSONDecode=function(_,s)return DECODE(s)end,JSONEncode=function(_,v)return ENCODE(v)end,GenerateGUID=function()guid=guid+1;return string.format("%08d-fixture",guid)end}
local os={time=function()return 1000 end}
local function isfile(name)return files[name]~=nil end
local function readfile(name)return assert(files[name])end
local writes=0
local function writefile(name,value)files[name]=value;writes=writes+1 end
local saveName={Text=""}
local filename={}
local saveButton={MouseButton1Click={}}
local trigger,result
local function connect(_,fn)trigger=fn end
local function run(_,fn)state.job={};result=fn()end
local rawValue=1
local nodes={}
for i=1,114 do
    local p={Name="NPC",ClassName="Part",CFrame={values={i,0,0,1,0,0,0,1,0,0,0,1}},Size={NativeType="Vector3",X=1,Y=1,Z=1},Color={NativeType="Color3",R=1,G=1,B=1}}
    function p:IsA(c)return c=="Part"end
    function p:FindFirstChild()end
    function p:GetAttributes()return {DMG=i==114 and rawValue or 1}end
    nodes[i]=p
end
-- Preserve false as an actual attribute, rather than Lua's and/or default idiom.
nodes[114].GetAttributes=function()return {DMG=rawValue}end
local coreRoot={GetDescendants=function()return{}end}
local destructRoot=coreRoot
local logicRoot={GetChildren=function()return nodes end}
`+pack+normalize+snapshot+save+String.raw`
local saveTrigger=trigger
rawValue=math.huge;trigger()
assert(result.Saved and not result.Restorable)
local infFile=result.File
assert(result.CanBuildWithSkips and result.SkippedSettings==1)
local decoded=DECODE(files[result.File])
assert(decoded.PartialRestoreValidation.Pass and #decoded.PartialRestoreValidation.Skipped==1)
assert(decoded.LogicBlocks.Blocks[114].Attributes.DMG.type=="nonfinite-number")
assert(decoded.LogicBlocks.Blocks[114].Attributes.DMG.value=="inf")
assert(state.job.CaptureDiagnostics[1].Block==114 and state.job.CaptureDiagnostics[1].NativeType=="number")
local b=decoded.LogicBlocks.Blocks[114]
assert(not pcall(Logic.NumericText,b.Attributes.DMG))
assert(Logic.Equal(math.huge,b.Attributes.DMG)and not Logic.Equal(math.huge,1))
assert(Logic.Equal({type="nonfinite-number",value="+inf"},b.Attributes.DMG))
rawValue=0/0;trigger()
assert(result.Saved and not result.Restorable)
assert(DECODE(files[result.File]).LogicBlocks.Blocks[114].Attributes.DMG.value=="nan")
rawValue=false;trigger()
assert(result.Saved and not result.Restorable)
assert(DECODE(files[result.File]).LogicBlocks.Blocks[114].Attributes.DMG==false)
rawValue=-math.huge;trigger()
assert(result.Saved and not result.Restorable)
assert(DECODE(files[result.File]).LogicBlocks.Blocks[114].Attributes.DMG.value=="-inf")
rawValue=2;trigger();assert(result.Saved and result.Restorable)
local count=0;for _ in pairs(files)do count=count+1 end;assert(count==5,"Repeated saves collided")
local loadButton={MouseButton1Click={}}
local originalPosition={}
local resumeButton={}
local function preview()end
local function auditRender()end
`+planFor+load+String.raw`
filename.Text=infFile;trigger()
assert(result.Loaded and result.SkippedSettings==1 and result.LogicBlocks==114)
assert(state.data.LogicBlocks.Blocks[114].Attributes.DMG.value=="inf","Load modified original archive")
assert(state.sourceRaw==files[infFile])
config.SkipUnsupportedParts=false
assert(not pcall(trigger),"Strict load accepted an unsupported setting")
config.SkipUnsupportedParts=true
config.MaxObjects=113
assert(not pcall(trigger),"Load ignored configured combined object limit")
config.MaxObjects=0
local truss={ClassName="TrussPart",CFrame={values={10,20,30,1,0,0,0,1,0,0,0,1}},Size={NativeType="Vector3",X=2,Y=7,Z=2},Color={NativeType="Color3",R=1,G=0,B=0},Material={Name="Plastic"},Style={Name="AlternatingSupports"},Transparency=0,Reflectance=0,CanCollide=true,CastShadow=true}
function truss:IsA(class)return class=="BasePart"or class=="TrussPart"end
function truss:GetChildren()return{}end
coreRoot={GetDescendants=function()return{truss}end}
saveTrigger()
assert(result.Saved and result.Restorable and result.Parts==1)
assert(DECODE(files[result.File]).Parts[1].TrussStyle=="AlternatingSupports")
assert(DECODE(files[result.File]).Parts[1].Shape==nil)
local second={};for k,v in pairs(truss)do second[k]=v end
second.CFrame={values={11,20,30,1,0,0,0,1,0,0,0,1}}
second.GetChildren=function()return{{IsA=function(_,c)return c=="Decal"end,Texture="rbxassetid://00123",Face={Name="Front"},Transparency=0.2,Color3={NativeType="Color3",R=1,G=0,B=0}}}end
coreRoot={GetDescendants=function()return{truss,second}end}
local subset=snapshot({[second]=true,[nodes[1]]=true,[nodes[114]]=true})
assert(#subset.Parts==1 and subset.Parts[1].CFrame[1]==11)
assert(#subset.Decals==1 and subset.Decals[1].PartIndex==1 and subset.Decals[1].Texture=="rbxassetid://00123")
assert(#subset.LogicBlocks.Blocks==2 and subset.LogicBlocks.Blocks[2].WorldCFrame[1]==114)
assert(subset.LogicBlocks.Blocks[2].SourceId==2 and subset.LogicBlocks.Blocks[2].Attributes.DMG==2)
assert(subset.SelectionCapture.Requested==3 and subset.SelectionCapture.Included==3)
coreRoot=destructRoot
-- Infinity is not silently allowed as an asset ID or mesh scale.
local bad={Format="ZeroPhysicalLogicV1",Source={PlaceId=9391468976,PlaceVersion=3695},Blocks={{Name="Mesh",ClassName="Part",WorldCFrame={0,0,0,1,0,0,0,1,0,0,0,1},Size={1,1,1},Attributes={DMG=Logic.EncodeNumber(math.huge)}}}}
assert(not pcall(Logic.Validate,bad))
local now,used,limit,reads,pauses=0,3000,4096,0,0
local job={}
local fail=false
local budget=MEMORY({clock=function()return now end,read=function()reads=reads+1;if fail then error("sensor unavailable")end;return used end,limit=function()return limit end,job=function()return job end,pause=function()pauses=pauses+1 end})
assert(budget.Allow()and reads==1)
used=5000;now=0.1;assert(budget.Allow()and reads==1)
now=0.3;assert(not budget.Allow()and pauses==1 and job.PeakMemoryMB==5000)
limit=6000;assert(budget.Allow())
limit=0;used=10000;now=1;assert(budget.Allow())
fail=true;now=2;assert(budget.Allow()and job.MemorySensorUnavailable)
`+(process.argv.includes('--large')?String.raw`
-- Exercise the real capture, JSON write/readback, and Load callbacks beyond
-- both previous ceilings; no source data or tail records may be discarded.
local vector={NativeType="Vector3",X=1,Y=1,Z=1}
local white={NativeType="Color3",R=1,G=1,B=1}
local function isPart(_,class)return class=="Part"or class=="BasePart"end
local function noChildren()return{}end
local function noChild()end
local function attributes()return {DMG=1}end
local geometry={}
for i=1,20001 do
    geometry[i]={ClassName="Part",CFrame={values={i,0,0,1,0,0,0,1,0,0,0,1}},Size=vector,Color=white,Material={Name="Plastic"},Shape={Name="Block"},Transparency=0,Reflectance=0,CanCollide=true,CastShadow=true,IsA=isPart,GetChildren=noChildren}
end
coreRoot={GetDescendants=function()return geometry end}
nodes={}
for i=1,10001 do
    nodes[i]={Name="NPC",ClassName="Part",CFrame={values={i,100,0,1,0,0,0,1,0,0,0,1}},Size=vector,Color=white,IsA=isPart,FindFirstChild=noChild,GetAttributes=attributes}
end
local beforeWaits=waits
saveTrigger()
assert(result.Saved and result.Restorable and result.Parts==20001 and result.LogicBlocks==10001)
assert(waits-beforeWaits>=300,"Large capture did not yield to the game scheduler")
assert(state.job.CaptureCounts.Total==30002 and state.job.CaptureCounts.MaxObjects==0)
local largeFile=result.File
local archive=DECODE(files[largeFile])
assert(#archive.Parts==20001 and #archive.LogicBlocks.Blocks==10001)
assert(archive.Parts[20001].CFrame[1]==20001 and archive.LogicBlocks.Blocks[10001].SourceId==10001)
assert(archive.LogicBlocks.Blocks[10001].WorldCFrame[1]==10001)
filename.Text=largeFile;trigger()
assert(result.Loaded and result.Parts==20001 and result.LogicBlocks==10001)
assert(state.sourceRaw==files[largeFile])
assert(Transfer.CheckCount(20001,10001,30002)==30002)
assert(not pcall(Transfer.CheckCount,20001,10001,30001))
assert(not pcall(Transfer.CheckCount,1,1,-1))
assert(not pcall(Transfer.CheckCount,1,1,false))
assert(not pcall(Transfer.CheckCount,1,1,math.huge))
assert(not pcall(Transfer.CheckCount,1,1,1.5))
local beforeWrites=writes
config.MaxObjects=10
assert(not pcall(saveTrigger)and writes==beforeWrites,"An object limit produced a truncated saved map")
assert(state.job.CaptureCounts.Total==11)
config.MaxObjects=0
task.wait=function()cancelled=true end
assert(not pcall(saveTrigger)and writes==beforeWrites,"Cancellation during capture wrote a partial map")
cancelled=false
assert(files[largeFile]==state.sourceRaw,"Failed save altered an existing archive")
`:'')+String.raw`
return "PASS: actual Save/Load callbacks preserve NPC 114 inf/nan/bool; partial load succeeds with exact source and skip report; strict load still rejects; JSON/readback and unique filenames; memory guard"
`;
const code='local PROFILE=(function()\n'+src('LogicProfile')+'\nend)()\nlocal TRANSFER=(function()\n'+src('Transfer')+'\nend)()\nlocal MEMORY=(function()\n'+src('MemoryBudget')+'\nend)()\n'+fixture;
let status=laux.luaL_loadstring(L,to_luastring(code));if(status===lua.LUA_OK)status=lua.lua_pcall(L,0,1,0);
if(status!==lua.LUA_OK)throw Error(to_jsstring(lua.lua_tolstring(L,-1)));
console.log(to_jsstring(lua.lua_tolstring(L,-1)));
if(process.argv.includes('--large'))console.log('PASS: actual Save/Load with 20,001 geometry + 10,001 logic blocks; exact tail records/readback; combined optional limit; scheduler yields; no partial file on limit/cancel');
const visibility=runtime.slice(runtime.indexOf('local minimized=false'),runtime.indexOf('connect(minimizeButton.MouseButton1Click'));
const visibilityFixture=String.raw`
math.clamp=function(v,a,b)return math.max(a,math.min(b,v))end
local panel={Visible=true,Position={X={Offset=900},Y={Offset=700}}}
local restoreButton={Visible=false}
local workspace={CurrentCamera={ViewportSize={X=800,Y=600}}}
local UDim2={fromOffset=function(x,y)return {X={Offset=x},Y={Offset=y}}end}
local drag={}
local state={busy=true,cancel=false,paused=false}
local selectedTab={Visible=true}
`+visibility+String.raw`
setMinimized(true)
assert(not panel.Visible and restoreButton.Visible and drag==nil)
assert(restoreButton.Position.X.Offset==650 and restoreButton.Position.Y.Offset==558)
assert(state.busy and not state.cancel and not state.paused and selectedTab.Visible)
setMinimized(false)
assert(panel.Visible and not restoreButton.Visible and panel.Position.X.Offset==900)
return "PASS: actual minimize/restore controller preserves running operation and tabs; return button stays in viewport"
`;
status=laux.luaL_loadstring(L,to_luastring(visibilityFixture));if(status===lua.LUA_OK)status=lua.lua_pcall(L,0,1,0);
if(status!==lua.LUA_OK)throw Error(to_jsstring(lua.lua_tolstring(L,-1)));
console.log(to_jsstring(lua.lua_tolstring(L,-1)));
const send=runtime.slice(runtime.indexOf('local nextSend=0'),runtime.indexOf('local function apply('));
const order=String.raw`
local state={job={AdaptiveDelay=0,Commands=0},cleanup=false}
local config={Delay=0.03}
local os={clock=function()return 1 end}
local pending,sent=0,0
local blocked=true
local function gate()assert(not state.cancel,"cancelled")end
local Memory={Allow=function()if blocked then state.cancel=true;return false end;return true end}
local task={wait=function()state.cancel=true end}
local remote={FireServer=function()sent=sent+1 end}
`+send+String.raw`
assert(not pcall(send,{n=3,"Create","NPC","position"},function()pending=pending+1 end))
assert(pending==0 and sent==0,"Memory pause recorded/sent Create before permission to send")
blocked=false;state.cancel=false
send({n=3,"Create","NPC","position"},function()pending=pending+1 end)
assert(pending==1 and sent==1)
assert(not pcall(send,{n=3,"Create","NPC","position"},function()pending=pending+1 end))
assert(pending==1 and sent==1,"Cancellation during throttle sent a late Create")
return "PASS: memory guard precedes Create journal intent; cancellation during throttle sends nothing"
`;
status=laux.luaL_loadstring(L,to_luastring(order));if(status===lua.LUA_OK)status=lua.lua_pcall(L,0,1,0);
if(status!==lua.LUA_OK)throw Error(to_jsstring(lua.lua_tolstring(L,-1)));
console.log(to_jsstring(lua.lua_tolstring(L,-1)));
