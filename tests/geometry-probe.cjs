const fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict');
const fengari=process.env.FENGARI_DIR||path.dirname(require.resolve('fengari/package.json'));
const lua=require(fengari+'/src/lua.js'),laux=require(fengari+'/src/lauxlib.js');
const{to_luastring,to_jsstring}=require(fengari+'/src/fengaricore.js');
const L=laux.luaL_newstate();
for(const[n,f,e]of[['_G','lbaselib','luaopen_base'],['string','lstrlib','luaopen_string'],['table','ltablib','luaopen_table'],['math','lmathlib','luaopen_math'],['utf8','lutf8lib','luaopen_utf8']]){
 laux.luaL_requiref(L,to_luastring(n),require(fengari+'/src/'+f+'.js')[e],1);lua.lua_pop(L,1);
}
function push(v){
 if(v===null||v===undefined)return lua.lua_pushnil(L);
 if(typeof v==='boolean')return lua.lua_pushboolean(L,v);
 if(typeof v==='number')return lua.lua_pushnumber(L,v);
 if(typeof v==='string')return lua.lua_pushstring(L,to_luastring(v));
 lua.lua_newtable(L);for(let[k,x]of Object.entries(v)){if(Array.isArray(v))lua.lua_pushinteger(L,+k+1);else lua.lua_pushstring(L,to_luastring(k));push(x);lua.lua_settable(L,-3);}
}
function read(index){
 index=lua.lua_absindex(L,index);
 switch(lua.lua_type(L,index)){
 case lua.LUA_TNIL:return null;case lua.LUA_TBOOLEAN:return lua.lua_toboolean(L,index);case lua.LUA_TNUMBER:return lua.lua_tonumber(L,index);case lua.LUA_TSTRING:return to_jsstring(lua.lua_tolstring(L,index));
 case lua.LUA_TTABLE:{const o={};let count=0,max=0,array=true;lua.lua_pushnil(L);while(lua.lua_next(L,index)){const k=read(-2);o[k]=read(-1);count++;if(typeof k!=='number'||k<1||k%1!==0)array=false;else max=Math.max(max,k);lua.lua_pop(L,1);}return array&&max===count?Array.from({length:max},(_,i)=>o[i+1]):o;}
 default:throw Error('Unsupported JSON bridge type');
 }
}
lua.lua_pushjsfunction(L,()=>{try{push(JSON.stringify(read(1)));return 1}catch(e){return laux.luaL_error(L,to_luastring(e.message))}});lua.lua_setglobal(L,to_luastring('ENCODE'));
lua.lua_pushjsfunction(L,()=>{try{push(JSON.parse(read(1)));return 1}catch(e){return laux.luaL_error(L,to_luastring(e.message))}});lua.lua_setglobal(L,to_luastring('DECODE'));
const source=fs.readFileSync(path.join(__dirname,'..','diagnostics','geometry_probe.luau'),'utf8');
assert(!source.includes(':FireServer(')&&!source.includes(':InvokeServer('));
const before=String.raw`
local function signal()
 local handlers={};return {Connect=function(_,fn)local item={fn=fn,live=true};handlers[#handlers+1]=item;return{Disconnect=function()item.live=false end}end,Fire=function(_,...)for _,h in ipairs(handlers)do if h.live then h.fn(...)end end end}
end
local uiObjects={}
Instance={new=function(class)local o={ClassName=class,Name=class,MouseButton1Click=signal()};function o:Destroy()self.Destroyed=true;self.Parent=nil end;uiObjects[#uiObjects+1]=o;return o end}
UDim2={fromOffset=function(x,y)return{x=x,y=y}end}
Color3={fromRGB=function(r,g,b)return{R=r/255,G=g/255,B=b/255}end,new=function(r,g,b)return{R=r,G=g,B=b}end}
Enum={Font={Gotham="Gotham"}}
game={PlaceId=9391468976,PlaceVersion=3695,Name="game"}
local core={Name="Buildable",ClassName="Folder",DescendantAdded=signal()}
local destruct={Name="Buildable",ClassName="Folder",DescendantAdded=signal()}
local coreParent={Name="Core",Parent=nil,FindFirstChild=function()return core end}
local destructParent={Name="Destructible",Parent=nil,FindFirstChild=function()return destruct end}
local mapRoot={Name="Map",Parent=nil,FindFirstChild=function(_,name)if name=="Core"then return coreParent else return destructParent end end}
workspace={Name="Workspace",Parent=game,FindFirstChild=function()return mapRoot end};core.Parent=coreParent;destruct.Parent=destructParent;coreParent.Parent=mapRoot;destructParent.Parent=mapRoot;mapRoot.Parent=workspace
local menu={Name="Menu",Parent=game};local partMenu={Name="Parts",Parent=menu}
local buttonA={Name="Wedge",Text="Wedge",Parent=partMenu,IsA=function(_,c)return c=="TextButton"end}
local buttonB={Name="Truss",Text="Truss",Parent=partMenu,IsA=buttonA.IsA}
local playerGui={Name="PlayerGui",Parent=game,GetDescendants=function()return{buttonA,buttonB}end}
local player={FindFirstChild=function()return playerGui end}
local remote={Name="BuildEvent",ClassName="RemoteEvent"}
local replic={FindFirstChild=function()return{FindFirstChild=function()return remote end}end}
local http={JSONEncode=function(_,v)return ENCODE(v)end,GenerateGUID=function()return "12345678-test"end}
function game:GetService(name)if name=="Players"then return{LocalPlayer=player}elseif name=="HttpService"then return http else return replic end end
local environment={};getgenv=function()return environment end
os={time=function()return 1 end,clock=function()return 1 end}
typeof=function(v)return type(v)=="table"and v.NativeType or type(v)end
local files={};writefile=function(n,v)files[n]=v end;readfile=function(n)return assert(files[n])end;isfile=function(n)return files[n]~=nil end
local function pose(x)return{NativeType="CFrame",GetComponents=function()return x,0,0,1,0,0,0,1,0,0,0,1 end}end
local vector={NativeType="Vector3",X=1,Y=2,Z=3}
local nativeCalls=0
local spawned={}
local native=function(object,...)
 nativeCalls=nativeCalls+1
 local a=table.pack(...)
 if a[1]=="Create"then
  local part={NativeType="Instance",Name=a[2],ClassName=a[2]=="Wedge"and"WedgePart"or"TrussPart",Parent=core,CFrame=pose(a[3].X),Size=vector,Color={NativeType="Color3",R=1,G=0,B=0},Material={Name="Plastic"},Transparency=0,Reflectance=0,CanCollide=true,CastShadow=true}
  function part:IsA(c)return c=="BasePart"end
  spawned[#spawned+1]=part;core.DescendantAdded:Fire(part)
 elseif a[1]=="Move"then a[2][1].CFrame=pose(50)end
 return "native",nil,false
end
local meta={__namecall=native}
getrawmetatable=function()return meta end
getnamecallmethod=function()return "FireServer"end
newcclosure=function(f)return f end
hookmetamethod=function(_,_,fn)local old=meta.__namecall;meta.__namecall=fn;return old end
`;
const after=String.raw`
assert(nativeCalls==0,"Recorder issued a request on startup")
startButton.MouseButton1Click:Fire()
assert(session.active and nativeCalls==0)
local r=table.pack(meta.__namecall(remote,"Create","Wedge",vector))
assert(r.n==3 and r[1]=="native"and r[2]==nil and r[3]==false)
meta.__namecall(remote,"Create","Truss",vector)
local selection={spawned[1]}
meta.__namecall(remote,"Move",selection,nil,false)
assert(nativeCalls==3 and #session.calls==3 and #session.created==2)
assert(session.calls[3].ArgumentCount==4 and session.calls[3].Arguments[3].type=="nil"and session.calls[3].Arguments[4]==false)
meta.__namecall(remote,"Copy",selection)
stopButton.MouseButton1Click:Fire()
assert(not session.active and session.saved and meta.__namecall==native and nativeCalls==4)
local report=DECODE(files[session.saved])
assert(report.Passive and not report.Clipped and #report.Buttons==2)
assert(report.Created[1].Initial.Object.class=="WedgePart"and report.Created[2].Initial.Object.class=="TrussPart")
assert(report.Created[1].Final.CFrame.values[1]==50 and #report.Calls==4 and report.Calls[4].Arguments[1]=="Copy")
assert(report.Calls[1].Arguments[2]=="Wedge"and report.Calls[2].Arguments[2]=="Truss")
local a={};a.self=a
local s=snapshot(a);assert(s.entries[1].value.type=="table-reference")
assert(snapshot(math.huge).value=="inf"and snapshot(0/0).value=="nan")
assert(snapshot(string.char(255)).type=="byte-string")
startButton.MouseButton1Click:Fire()
assert(session.active)
CONFIG.MaxCalls=1
meta.__namecall(remote,"Create","Wedge",vector)
meta.__namecall(remote,"Create","Truss",vector)
assert(#session.calls==1 and session.clipped)
CONFIG.MaxCalls=64
local savedSnapshot=snapshot
snapshot=function()error("capture sentinel")end
local beforeNative=nativeCalls
assert(meta.__namecall(remote,"Create","Wedge",vector)=="native")
assert(nativeCalls==beforeNative+1 and #session.errors==1)
snapshot=savedSnapshot
local ours=meta.__namecall
local foreign=function(...)return ours(...)end
meta.__namecall=foreign
disconnect();assert(meta.__namecall==foreign and session.cleanup=="disabled-pass-through")
local n=#session.calls;meta.__namecall(remote,"Create","Wedge",vector)
assert(#session.calls==n,"Disabled hook still recorded")
session.close();assert(gui.Destroyed and environment.ZeroJJSGeometryProbe==nil)
return "PASS: complete passive recorder compiles and runs in modeled UI; start/stop/write/readback; observed calls and classes; exact nil/false returns and arguments; finite JSON; hook ownership and cleanup; no extra native requests"
`;
let status=laux.luaL_loadstring(L,to_luastring(before+source+after));if(status===lua.LUA_OK)status=lua.lua_pcall(L,0,1,0);
if(status!==lua.LUA_OK)throw Error(to_jsstring(lua.lua_tolstring(L,-1)));
console.log(to_jsstring(lua.lua_tolstring(L,-1)));
