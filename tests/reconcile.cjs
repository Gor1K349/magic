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
const fixture=String.raw`
local function cf(v)return {values=v}end
local identity={0,0,0,1,0,0,0,1,0,0,0,1}
local function pose(x)return {x,0,0,1,0,0,0,1,0,0,0,1}end
local function part(x,name)
    local p={CFrame=cf(pose(x)),Size={1,1,1},Name=name or"Image",ClassName="Part",Kind="logic",Attributes={},Alive=true}
    function p:GetAttribute(k)return self.Attributes[k]end
    return p
end
local function equal(a,b)
    if type(a)~=type(b)then return false end
    if type(a)~="table"then return a==b end
    for k,v in pairs(a)do if not equal(v,b[k])then return false end end
    for k in pairs(b)do if a[k]==nil then return false end end
    return true
end
local compressed,applied=0,0
local D={gate=function()end,cf=cf,vec=function(v)return v end,color=function(v)return v end,pack=function(v)return v end,
    live=function(p)return p and p.Alive end,
    position=function(v)local a=v.CFrame and v.CFrame.values or v.values;return {a[1],a[2],a[3]}end,
    near=function(p,pose)return math.abs(p.CFrame.values[1]-pose.values[1])<0.025 end,
    poseMatches=function(p,pose,size)return equal(p.CFrame,pose)and equal(p.Size,size)end,
    progress=function()end,compress=function(s)compressed=compressed+1;return "Z:"..s end,
}
local Logic={Equal=equal}
function Logic.Plan(record,shift,prepare)
    local result={}
    for _,field in ipairs({{"MoveName","MoveName"},{"CD","Cooldown"},{"IMG","Image"},{"Dict","Dict"}})do
        local v=record.Attributes[field[1]]
        if v~=nil then result[#result+1]={Command=field[2],Attribute=field[1],Value=v,Expected=v}end
    end
    assert(prepare==false,"Audit requested compressed data")
    return result
end
D.logicMatches=function(p,plan)return equal(p.Attributes[plan.Attribute],plan.Expected)end
D.logicRead=function(p,plan)return p.Attributes[plan.Attribute]end
D.geometryRead=function(p,key)return p[key]end
D.apply=function(label,args,check)
    applied=applied+1;assert(args[1]~="Create"and args[1]~="Delete")
    local p=args[2][1];local key,value=args[3],args[4]
    if key=="Image"then p.Attributes.IMG=value
    elseif key=="Cooldown"then p.Attributes.CD=value
    elseif key=="MoveName"then p.Attributes.MoveName=value
    elseif key=="Dict"then assert(value:sub(1,2)=="Z:");p.Attributes.Dict=value:sub(3)
    elseif args[1]=="Inputs"then p.Attributes.I,p.Attributes.O=args[3],args[4]
    else error("Unexpected action "..tostring(key))end
    assert(check())
end
local R=RECONCILE(D,Logic)
local data={Parts={},LogicBlocks={Blocks={
    {Name="Image",ClassName="Part",WorldCFrame=pose(10),Size={1,1,1},Attributes={IMG="123",I="001",O="02"}},
    {Name="Moveset",ClassName="Part",WorldCFrame=pose(20),Size={1,1,1},Attributes={MoveName="Custom",CD=10,Dict="payload"}},
}}}
-- No CFrame arithmetic is needed by these requests in the test fixture.
local shift=setmetatable({},{__mul=function(_,v)return v end})
local image,moveset=part(10),part(20,"Moveset")
image.Attributes={IMG="default",I="001",O="02"}
moveset.Attributes={MoveName="Old",CD=2,Dict="old"}
local function describe(p,tag)return {Part=p,Kind=p.Kind,ClassName=p.ClassName,Name=p.Name,Tag=tag}end
local objects={describe(image),describe(moveset)}
local scan=R.Scan(data,shift,true,objects)
assert(scan.Counts.Matched==2 and scan.Counts.Differences==4 and applied==0 and compressed==0)
R.Repair(scan,{["l:1/LogicProp:Image"]=true,["l:2/LogicProp:Cooldown"]=true})
assert(applied==2 and image.Attributes.IMG=="123"and moveset.Attributes.CD==10)
assert(moveset.Attributes.MoveName=="Old"and moveset.Attributes.Dict=="old")
scan=R.Scan(data,shift,true,objects)
assert(not pcall(R.Repair,scan,{["l:2/LogicProp:Dict"]=true})and applied==2)
R.Repair(scan,{["l:2/LogicProp:MoveName"]=true,["l:2/LogicProp:Dict"]=true})
assert(moveset.Attributes.Dict=="payload"and compressed==1)
assert(R.Scan(data,shift,true,objects).Counts.Differences==0)
-- A vanished/ambiguous target aborts all selected mutations during preflight.
image.Attributes.IMG="changed";moveset.Attributes.CD=3
scan=R.Scan(data,shift,true,objects);moveset.Alive=false
local before=applied
assert(not pcall(R.Repair,scan,{["l:1/LogicProp:Image"]=true,["l:2/LogicProp:Cooldown"]=true}))
assert(applied==before and image.Attributes.IMG=="changed")
moveset.Alive=true
local requests=R.Requests(data,shift,true,false)
local missing=R.Match(requests,{describe(image)})
assert(missing["l:1"].Status=="Matched"and missing["l:2"].Status=="Missing")
local duplicate=part(10)
assert(R.Match(requests,{describe(image),describe(duplicate),describe(moveset)})["l:1"].Status=="Ambiguous")
local doubled={requests[1],{Key="l:3",Kind="logic",Name="Image",ClassName="Part",CFrame=cf(pose(10)),Size={1,1,1}}}
assert(R.Match(doubled,{describe(image)})["l:1"].Status=="Ambiguous")
-- A creation in the expected position but with an unconfirmed size is not missing.
image.Size={4,1,2}
assert(R.Match(requests,{describe(image)})["l:1"].Status=="Unresolved")
local hints={["l:1"]={CFrame=pose(10),Size={4,1,2}}}
assert(R.Match(requests,{describe(image)},{Records=hints})["l:1"].Status=="Matched")
assert(R.Match(requests,{}, {Records=hints})["l:1"].Status=="Unresolved")
-- Same-client tags identify even a moved block; foreign tags cannot be adopted.
image.CFrame=cf(pose(100))
assert(R.Match(requests,{describe(image,"token|l:1")},{Token="token"})["l:1"].Status=="Matched")
image.CFrame=cf(pose(10));image.Size={1,1,1}
assert(R.Match(requests,{describe(image,"foreign|l:1")},{Token="token"})["l:1"].Status=="Unresolved")
local report=R.Report(scan)
assert(report.Rows[1].Part==nil and report.Rows[1].Args==nil)
-- Durable checkpoint identity, alternating slots, corrupted-write recovery.
local files={}
local JD={placeId=9391468976,placeVersion=3695,jobId="server-a",token=function()return "token-1"end,now=function()return 1 end,
    read=function(name)assert(files[name],"missing file");return files[name]end,
    write=function(name,value)files[name]=value end,encode=ENCODE,decode=DECODE,
    components=function(v)return v.values end,live=D.live,
    pose=function(p)return p.CFrame.values,p.Size end,
    tag=function(p,t)p.Tag=t end,
}
local C=CHECKPOINT(JD)
local cp=C.Begin("source-v1","map.autov2",cf(identity),true,true)
C.Bind(image,{Key="l:1",Kind="logic",SourceIndex=1,Name="Image",ClassName="Part"},true)
C.Save();C.Save()
assert(image.Tag=="token1|l:1")
local restarted=CHECKPOINT(JD)
local loaded=restarted.Read("source-v1")
assert(loaded.Records["l:1"].CFrame[1]==10 and loaded.CopyLogicBlocks and loaded.SkipUnsupportedParts==true)
assert(not pcall(restarted.Read,"different source"))
JD.jobId="server-b";assert(not pcall(restarted.Read,"source-v1"));JD.jobId="server-a"
local latest=loaded.Sequence%2+1
files[latest==1 and"zero_jjs_checkpoint_a.json"or"zero_jjs_checkpoint_b.json"]="truncated"
local fallback=restarted.Read("source-v1")
assert(fallback.Sequence<loaded.Sequence and fallback.IncompleteMetadata)
-- Persist intent before Create; an unacknowledged slot must not be retried.
local second=CHECKPOINT(JD)
local fresh=second.Begin("source-v2","second.autov2",cf(identity),true)
assert(fresh.SkipUnsupportedParts==false)
second.BeforeCreate({Key="l:9",Kind="logic",SourceIndex=9,Name="Image",ClassName="Part",CFrame=cf(pose(9)),Size={1,1,1}})
local crashed=CHECKPOINT(JD).Read("source-v2")
assert(crashed.Records["l:9"].Pending)
local request9={Key="l:9",Kind="logic",Name="Image",ClassName="Part",CFrame=cf(pose(9)),Size={1,1,1}}
assert(R.Match({request9},{},{Records=crashed.Records})["l:9"].Status=="Unresolved")
second.Bind(image,{Key="l:9",Kind="logic",SourceIndex=9,Name="Image",ClassName="Part"},true)
second.Save();image.Alive=false;second.ForgetDeleted({image})
assert(CHECKPOINT(JD).Read("source-v2").Records["l:9"]==nil)
image.Alive=true
C.Deactivate();local count=0;for _ in pairs(files)do count=count+1 end;C.Save();local after=0;for _ in pairs(files)do after=after+1 end;assert(count==after)
return "PASS: read-only audit; selected-only repair; Dict dependency; stale preflight; missing/ambiguous/pending matching; tag recovery; byte-exact source and same-server checks; alternating checkpoint recovery"
`;
const code='local RECONCILE=(function()\n'+src('Reconcile')+'\nend)()\nlocal CHECKPOINT=(function()\n'+src('Checkpoint')+'\nend)()\n'+fixture;
let status=laux.luaL_loadstring(L,to_luastring(code));if(status===lua.LUA_OK)status=lua.lua_pcall(L,0,1,0);
if(status!==lua.LUA_OK)throw Error(to_jsstring(lua.lua_tolstring(L,-1)));
console.log(to_jsstring(lua.lua_tolstring(L,-1)));
