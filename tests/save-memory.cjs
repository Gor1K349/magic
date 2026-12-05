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
const snapshot=runtime.slice(runtime.indexOf('local function snapshotLogic('),runtime.indexOf('local function previewClear('));
const save=runtime.slice(runtime.indexOf('connect(saveButton.MouseButton1Click'),runtime.indexOf('connect(buildButton.MouseButton1Click'));
const load=runtime.slice(runtime.indexOf('connect(loadButton.MouseButton1Click'),runtime.indexOf('connect(listButton.MouseButton1Click'));
const planFor=runtime.slice(runtime.indexOf('local function planFor('),runtime.indexOf('local function snapshotLogic('));
const fixture=String.raw`
local Logic=PROFILE({decode=DECODE,compress=function(s)return "Z:"..s end})
local Transfer=TRANSFER({materialExists=function()return true end},Logic)
local state={job={},releaseCaches=function()end}
local game={PlaceId=9391468976,PlaceVersion=3695}
local PROFILE={MaxParts=20000}
local config={CopyLogicBlocks=true,SaveWorldPosition=true,SkipUnsupportedParts=true}
local workspace={StreamingEnabled=false,FindFirstChild=function()end}
local task={wait=function()end}
local function gate()end
local function log()end
local function typeof(v)return type(v)=="table"and v.NativeType or type(v)end
local function components(v)return v.values end
local safeNumbers
local files={}
local guid=0
local Http={JSONDecode=function(_,s)return DECODE(s)end,JSONEncode=function(_,v)return ENCODE(v)end,GenerateGUID=function()guid=guid+1;return string.format("%08d-fixture",guid)end}
local os={time=function()return 1000 end}
local function isfile(name)return files[name]~=nil end
local function readfile(name)return assert(files[name])end
local function writefile(name,value)files[name]=value end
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
return "PASS: actual Save/Load callbacks preserve NPC 114 inf/nan/bool; partial load succeeds with exact source and skip report; strict load still rejects; JSON/readback and unique filenames; memory guard"
`;
const code='local PROFILE=(function()\n'+src('LogicProfile')+'\nend)()\nlocal TRANSFER=(function()\n'+src('Transfer')+'\nend)()\nlocal MEMORY=(function()\n'+src('MemoryBudget')+'\nend)()\n'+fixture;
let status=laux.luaL_loadstring(L,to_luastring(code));if(status===lua.LUA_OK)status=lua.lua_pcall(L,0,1,0);
if(status!==lua.LUA_OK)throw Error(to_jsstring(lua.lua_tolstring(L,-1)));
console.log(to_jsstring(lua.lua_tolstring(L,-1)));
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
