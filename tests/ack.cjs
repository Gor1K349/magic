const fs=require('node:fs'),path=require('node:path');
const fengari=process.env.FENGARI_DIR || path.dirname(require.resolve('fengari/package.json'));
const lua=require(fengari+'/src/lua.js'),laux=require(fengari+'/src/lauxlib.js');
const{to_luastring,to_jsstring}=require(fengari+'/src/fengaricore.js');
const L=laux.luaL_newstate();
for(const[n,f,e]of[['_G','lbaselib','luaopen_base'],['string','lstrlib','luaopen_string'],['table','ltablib','luaopen_table'],['math','lmathlib','luaopen_math']]){
    laux.luaL_requiref(L,to_luastring(n),require(fengari+'/src/'+f+'.js')[e],1);lua.lua_pop(L,1);
}
const root=path.resolve(__dirname,'..');
const runtime=fs.readFileSync(path.join(root,'src/Runtime.luau'),'utf8');
const apply=runtime.slice(runtime.indexOf('local function apply('),runtime.indexOf('local function poseMatches('));
if(!apply.includes('FallbackBatches'))throw Error('Missing acknowledgment fallback');
const code=String.raw`
local state={job={AdaptiveDelay=0.03,Retries=0}}
local PROFILE={RetryCount=2}
local calls,checkpoints={},0
local cancelled=false
local function gate()assert(not cancelled,"cancelled")end
local function log()end
local function checkpoint()checkpoints=checkpoints+1 end
local function awaitRead(f)return f()end
local function send(args)
    gate();calls[#calls+1]=args
    -- Simulate a server that accepts only the first selected item.
    local part=args[2][1]
    if args[1]=="Move"then part[1].Moved=true
    elseif args[1]=="Collide"then assert(args.n==4 and args[3]==nil and args[4]==false);part.CanCollide=false
    else part.Value=args[4]end
end
`+apply+String.raw`
local a,b,c={},{},{}
apply("LogicProp Image",{n=4,"LogicProp",{a,b,c},"Image","123"},function()return a.Value=="123"and b.Value=="123"and c.Value=="123"end)
assert(#calls==4 and state.job.FallbackBatches==1)
assert(calls[1][2][2]==b and #calls[2][2]==1 and #calls[3][2]==1)
calls={};a,b={},{}
apply("Collide",{n=4,"Collide",{a,b},nil,false},function()return a.CanCollide==false and b.CanCollide==false end)
assert(#calls==3 and state.job.FallbackBatches==2)
calls={};a,b={},{}
apply("Move",{n=2,"Move",{{a,"cf-a","size"},{b,"cf-b","size"}}},function()return a.Moved and b.Moved end)
assert(#calls==3 and state.job.FallbackBatches==3)
assert(calls[2][2][1][2]=="cf-a"and calls[3][2][1][2]=="cf-b")
-- Absolute setter retry count is bounded; creation never uses fallback.
calls={}
assert(not pcall(apply,"Rejected",{n=4,"LogicProp",{{}},"Image","bad"},function()return false end))
assert(#calls==3 and state.job.Retries==2)
calls={}
local confirmed,issue=apply("LogicProp Shirt",{n=4,"LogicProp",{{}},"Shirt","11217133426"},function()return false end,true)
assert(confirmed==false and issue.Reason and #calls==3)
calls={}
assert(not pcall(apply,"Move",{n=2,"Move",{{{},"cf","size"}}},function()return false end,true),"Non-logic failures were made skippable")
calls={};cancelled=true
assert(not pcall(apply,"Cancelled",{n=4,"LogicProp",{{},{}} ,"Image","id"},function()return false end,true))
assert(#calls==0)
cancelled=false
send=function()error("send transport failure")end
assert(not pcall(apply,"LogicProp Shirt",{n=4,"LogicProp",{{}},"Shirt","id"},function()return false end,true),"Transport exception became a property skip")
return "PASS: batch fallback; nil/false arguments; Move tuples; bounded retries; explicit unconfirmed LogicProp result; cancellation and transport exceptions remain fatal"
`;
let status=laux.luaL_loadstring(L,to_luastring(code));if(status===lua.LUA_OK)status=lua.lua_pcall(L,0,1,0);
if(status!==lua.LUA_OK)throw Error(to_jsstring(lua.lua_tolstring(L,-1)));
console.log(to_jsstring(lua.lua_tolstring(L,-1)));
const orchestration=runtime.slice(runtime.indexOf('local function run('),runtime.indexOf('local build=bodies.Build'));
const policy=String.raw`
local state={created={{Parent=true}},busy=false}
local PROFILE={PlaceId=9391468976,PlaceVersion=3695}
local game={PlaceId=9391468976,PlaceVersion=3695}
local config={Delay=0.03,RollbackOnError=true}
local Journal={Deactivate=function()end}
local Memory={Sample=function()end}
local function safeNumbers(v)return v end
local task={spawn=function(fn)fn()end}
local os={clock=function()return 1 end,time=function()return 1 end}
local Http={JSONEncode=function()return "report"end}
local details={}
local function writefile()end
local function warn()end
local function log()end
local function checkpoint()end
local rollbacks=0
local function rollback(start)
    rollbacks=rollbacks+1
    for i=#state.created,start,-1 do table.remove(state.created,i)end
    return true
end
`+orchestration+String.raw`
-- Even an explicit rollback preference cannot delete on a final-state conflict.
run("Build",function()
    state.created[#state.created+1]={Parent=true}
    return {Success=false,CompletedWithChanges=true,Changes={{Property="SoundRange"}}}
end,true)
assert(rollbacks==0 and #state.created==2 and state.lastReport.Preserved and state.lastReport.RequiresReview)
assert(not state.lastReport.Success)
config.RollbackOnError=false
run("Build",function()state.created[#state.created+1]={Parent=true};error("setter rejected")end,true)
assert(rollbacks==0 and #state.created==3 and state.lastReport.Preserved)
config.RollbackOnError=true
run("Build",function()state.created[#state.created+1]={Parent=true};error("setter rejected")end,true)
assert(rollbacks==1 and #state.created==3 and state.lastReport.RolledBack)
return "PASS: final conflicts preserve blocks; default-safe failure path preserves; explicit failure rollback removes only new objects"
`;
status=laux.luaL_loadstring(L,to_luastring(policy));if(status===lua.LUA_OK)status=lua.lua_pcall(L,0,1,0);
if(status!==lua.LUA_OK)throw Error(to_jsstring(lua.lua_tolstring(L,-1)));
console.log(to_jsstring(lua.lua_tolstring(L,-1)));
const compiled=fs.readFileSync(path.join(root,'script.luau'),'utf8');
status=laux.luaL_loadstring(L,to_luastring(compiled));
if(status!==lua.LUA_OK)throw Error(to_jsstring(lua.lua_tolstring(L,-1)));
console.log('PASS: complete generated script compiles in Lua 5.3 VM; target runtime not executed');
const profile=fs.readFileSync(path.join(root,'src/LogicProfile.luau'),'utf8');
const compare=runtime.slice(runtime.indexOf('local function logicMatches('),runtime.indexOf('local createMany='));
const caching=`local factory=(function()\n${profile}\nend)()\nlocal L=factory({})\n`+String.raw`
local state={job={}}
local function pack(v)return v end
local calls=0
local Http={JSONDecode=function(_,s)
    calls=calls+1
    if s=="bad"then return {Line={{ID=999}}}end
    return {Line={{ID=123}}}
end}
`+compare+String.raw`
local actual="source"
local part={Name="Moveset",GetAttribute=function()return actual end}
local p={Attribute="Dict",Command="Dict",Expected="source"}
assert(logicMatches(part,p,L) and calls==0)
actual="reserialized"
for i=1,10 do assert(logicMatches(part,p,L))end
assert(calls==2,"Unchanged Dict was decoded repeatedly")
actual="bad"
for i=1,10 do assert(not logicMatches(part,p,L))end
assert(calls==3 and state.job.LastMismatch.Attribute=="Dict")
actual="source"
assert(logicMatches(part,p,L)and calls==3)
return "PASS: exact Dict fast path and cached semantic validation; changed values rejected"
`;
status=laux.luaL_loadstring(L,to_luastring(caching));if(status===lua.LUA_OK)status=lua.lua_pcall(L,0,1,0);
if(status!==lua.LUA_OK)throw Error(to_jsstring(lua.lua_tolstring(L,-1)));
console.log(to_jsstring(lua.lua_tolstring(L,-1)));
