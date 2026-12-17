-- Addressed diagnostic model. No real Roblox/decompiler/executor is tested here.
local files,encoded,buttons={},{},{}
local function signal()
    local rows={}
    return {Connect=function(_,fn)
        local c={Connected=true};function c:Disconnect() self.Connected=false end
        rows[#rows+1]={Fn=fn,C=c};return c
    end,Fire=function(...)
        for _,row in ipairs(rows) do if row.C.Connected then row.Fn(...) end end
    end}
end
local methods={}
function methods:IsA(class) return self.ClassName==class or(class=="ValueBase" and self.ClassName=="StringValue") end
function methods:GetChildren() return self.Children end
function methods:FindFirstChild(name) for _,child in ipairs(self.Children) do if child.Name==name then return child end end end
function methods:GetFullName()
    local out={};local p=self;while p and p~=game do table.insert(out,1,p.Name);p=p.Parent end;return table.concat(out,".")
end
function methods:GetAttributes() return self.Attributes end
function methods:Destroy() self.Destroyed=true end
local function object(class,name,parent)
    local out=setmetatable({ClassName=class,Name=name,Parent=parent,Children={},Attributes={},DescendantAdded=signal(),MouseButton1Click=signal()},{__index=methods})
    if parent then parent.Children[#parent.Children+1]=out end;return out
end
game=object("DataModel","game");game.PlaceId=9391468976;game.PlaceVersion=3695
workspace=object("Workspace","Workspace",game)
local rs=object("ReplicatedStorage","ReplicatedStorage",game)
local players=object("Players","Players",game)
local player=object("Player","TestPlayer",players);players.LocalPlayer=player
object("PlayerGui","PlayerGui",player)
player.Character=object("Model","TestPlayer",workspace);player.Attributes.Moveset="Before"
local moves=object("Folder","Moveset",player.Character)
local move=object("StringValue","Before skill",moves);move.Value="Before";move.Attributes.Key=1
local scripts=object("PlayerScripts","PlayerScripts",player)
local controllers=object("Folder","Controllers",scripts)
local custom=object("ModuleScript","CustomController",controllers)
local workshop=object("ModuleScript","WorkshopController",controllers)
local unrelated=object("ModuleScript","OrdinaryController",controllers)
object("ModuleScript","FXController",controllers)
local characterControllers=object("Folder","Character",controllers)
object("ModuleScript","ToolController",characterControllers)
local modules=object("Folder","Modules",rs)
local fx=object("ModuleScript","BuilderFX",modules)
local defaults=object("ModuleScript","SkillDefault",modules)
local lists=object("ModuleScript","ListData",modules)
object("ModuleScript","Base64",modules)
object("ModuleScript","Unrelated",modules)
local knit=object("Folder","Knit",rs);local inner=object("Folder","Knit",knit)
local services=object("Folder","Services",inner)
local workshopService=object("Folder","WorkshopService",services)
local customService=object("Folder","CustomService",services)
local remotes=object("Folder","Remotes",rs)
local function remote(class,name,parent)
    local out=object(class,name,parent);out.OnClientEvent=signal();return out
end
local incoming=remote("RemoteEvent","FX",customService)
local buy=remote("RemoteEvent","Buy",workshopService)
local request=remote("RemoteEvent","Request",remotes)
local otherRemote=remote("RemoteEvent","Other",remotes)
local rf=object("RemoteFunction","Query",workshopService)
local nativeCallback=function() return "native" end;rf.OnClientInvoke=nativeCallback
local nativeCalls=0;incoming.OnClientEvent:Connect(function() nativeCalls=nativeCalls+1 end)
local Http={}
function Http:JSONEncode(v) encoded[#encoded+1]=v;return "json:"..#encoded end
function Http:JSONDecode(v) return encoded[tonumber(v:sub(6))] end
local guid=0;function Http:GenerateGUID() guid=guid+1;return string.format("abc%04d",guid) end
function game:GetService(name) return ({HttpService=Http,ReplicatedStorage=rs,Players=players})[name] end
local environment={};function getgenv() return environment end
function typeof(v)
    if type(v)=="table" and v.ClassName then return "Instance" end
    if type(v)=="table" and v.__kind then return v.__kind end
    return type(v)
end
buffer={tostring=function(v) return v.Data end}
local partialWrite=false
function writefile(name,text)
    if partialWrite then files[name]="partial";error("disk full") end
    files[name]=text
end
function readfile(name) return files[name] end
function isfile(name) return files[name]~=nil end
task={wait=function() end};UDim2={fromOffset=function() return {} end}
Color3={fromRGB=function() return {} end,new=function() return {} end};Enum={Font={Gotham="Gotham"}}
Instance={new=function(class)
    local out=object(class,class);if class=="TextButton" then buttons[#buttons+1]=out end;return out
end}
local oldRequire=require
local required={}
function require(module)
    required[#required+1]=module
    assert(module==defaults or module==lists,"must not require any controller or effect module")
    if module==defaults then return {LineItems={VISUAL={{"TIME","number",math.huge},{"PROJECTILE TAG","string","nil"}}},defaultProp={AWK=false},defaultPropBranch={}} end
    return {AnimList={{{AnimationId="rbxassetid://55"}}},MoveList={"Native"}}
end
local sourceCalls={}
function decompile(module)
    assert(module~=unrelated,"unrelated source was read")
    sourceCalls[#sourceCalls+1]=module
    return "-- native client source: "..module.Name.."\n"..string.rep("x",2100000)
end
local secretFn=function() error("must never be executed") end
local cache={Template={Line={},Req={}},Foreign=secretFn}
local framework={CreateController=function() end,GetService=function() end,Secret={Line={},Req={}}}
cache.Framework=framework
cache.Cycle=cache
local function nativeFn() return cache end
local nativeEnv={script=custom}
function getfenv(fn) return fn==nativeFn and nativeEnv or {script=unrelated} end
function getgc() return {nativeFn,secretFn,cache,{Line={},Req={},Private=true}} end
local originalUpvalue=debug.getupvalue
debug.getupvalues=function(fn)
    assert(fn~=secretFn,"foreign function upvalues must not be inspected")
    local out={};local i=1
    while true do local name,value=originalUpvalue(fn,i);if not name then break end;out[i]=value;i=i+1 end
    return out
end
local path=arg[1] or "workshop/path_probe.luau"
local detached=object("Model","Character")
detached.Attributes.Dict='[{"K_NAME":"SKILL","NAME":"baseline","DATA":"{}"}]'
local hiddenValue=object("StringValue","Data",detached);hiddenValue.Value="KLUv/BASELINE"
local hiddenRegistry={Baseline={Line={},Req={}},Cycle={}}
hiddenRegistry.Cycle.Self=hiddenRegistry.Cycle
hiddenRegistry.Foreign=secretFn
hiddenRegistry.Environment=environment
local nilFailure,registryFailure=false,false
function getnilinstances()if nilFailure then error("nil reader denied")end;return {detached,hiddenValue}end
function getreg()if registryFailure then error("registry reader denied")end;return hiddenRegistry end
local f=assert(io.open(path));local text=f:read("*a");f:close()
assert(not text:find(":FireServer",1,true) and not text:find(":InvokeServer",1,true) and not text:find("hookfunction(",1,true))
assert(loadfile(path))();assert(#buttons==4)
buttons[1].MouseButton1Click:Fire()
local state=environment.ZeroJJSPathProbe
assert(state.active and #sourceCalls==8 and #required==2)
local before=state.report.Stages[1]
assert(before.Name=="BEFORE_LOAD" and before.Memory.Available and before.Memory.MatchedFunctions==1)
assert(before.Memory.FrameworkTablesSkipped==1 and before.Memory.ForeignFunctionsSkipped==1)
assert(#before.Memory.Candidates==1 and before.Memory.Candidates[1].Schema=="SkillDefinition")
assert(before.Hidden.NilInstances.Available and before.Hidden.NilInstances.ObjectsVisited==2)
assert(before.Hidden.Registry.Available and before.Hidden.Registry.DepthLimit==2)
assert(#before.Hidden.Candidates==3,"baseline Dict, StringValue and registry definition must be retained")
assert(before.Hidden.Registry.TablesVisited==5,"only root, definition/Line/Req and one cycle table should be traversed")
assert(#state.report.Sources[1].Source>2097152,"source must not be truncated")
assert(#state.report.Subscriptions==3 and #state.report.SkippedCallbacks==1)
assert(not pcall(state.close),"unsaved active run must not close")
local big="KLUv/"..string.rep("A",2100001)
cache.Loaded={{K_NAME="SKILL",NAME="Blue",DATA=big},{K_NAME="AWAKENING",NAME="Awake",DATA="native data"}}
cache.BinaryCode=string.char(40,181,47,253,255,0)
cache.BufferCode={__kind="buffer",Data=string.char(40,181,47,253,255,0)}
local binary=string.char(255,0,254)
incoming.OnClientEvent.Fire(player.Character,{TIME=math.huge,Code=big,Binary=binary})
otherRemote.OnClientEvent.Fire("not selected")
buy.OnClientEvent.Fire({Name="Loaded"},"payload")
player.Attributes.Moveset="After";move.Name="Blue";move.Value="After"
hiddenValue.Value=big
hiddenRegistry.Loaded={K_NAME="SKILL",NAME="Loaded",DATA="complete"}
hiddenRegistry.Deep={TooDeep={Ignored={Line={},Req={}}}}
buttons[2].MouseButton1Click:Fire()
assert(state.loaded and #state.report.Stages==2)
local after=state.report.Stages[2]
assert(after.Name=="AFTER_LOAD" and after.Memory.Available and #after.Memory.Candidates>=4)
assert(#after.Hidden.Candidates==4)
local fullHidden=false
for _,candidate in ipairs(after.Hidden.Candidates)do if candidate.Origin=="NilStringValue"then assert(candidate.Value==big);fullHidden=true end end
assert(fullHidden,"hidden candidate strings must not be truncated")
cache.AfterSkill={Line={{K_NAME="PROJECTILE",["PROJECTILE TAG"]="Blue"}},Req={}}
object("ModuleScript","CustomSkillController",controllers)
local late=remote("UnreliableRemoteEvent","FX2",customService)
customService.DescendantAdded.Fire(late)
late.OnClientEvent.Fire(player.Character,{K_NAME="VISUAL",TIME=1})
request.OnClientEvent.Fire(nil,false)
local count=#state.report.Packets
partialWrite=true;buttons[3].MouseButton1Click:Fire()
assert(not state.active and state.pending and not state.saved and #state.report.Stages==3)
incoming.OnClientEvent.Fire("after stop");assert(nativeCalls==2 and #state.report.Packets==count)
partialWrite=false;buttons[3].MouseButton1Click:Fire()
assert(state.saved and #state.report.Stages==3,"retry must not rerun source/memory inspections")
local report=Http:JSONDecode(files[state.saved])
assert(report.Format=="ZeroJJSDataPathProbeV1" and not report.Hooks and report.OutgoingRequests==0)
assert(report.LoadMarkerRecorded and not report.FullMovesetRecovered and report.RequiresControllers==false)
assert(report.Version=="0.2.0" and report.Stages[3].Name=="FINAL")
assert(#report.Discoveries==2 and #sourceCalls==9,"new matching module should be read once")
assert(rf.OnClientInvoke==nativeCallback and #report.Packets==4 and #report.Subscriptions==4)
assert(report.Packets[1].Stage=="LOAD_WINDOW" and report.Packets[3].Stage=="AFTER_LOAD")
local function field(node,key)
    for _,entry in ipairs(node.Entries or {}) do if entry.Key==key then return entry.Value end end
end
local data=field(report.Packets[1].Arguments,2)
assert(field(data,"Code")==big and field(data,"TIME").Value=="inf")
assert(field(data,"Binary").ByteLength==3 and field(data,"Binary").Bytes[1]==255)
local found={}
for _,candidate in ipairs(after.Memory.Candidates) do
    found[candidate.Schema]=true
    if candidate.Schema=="CompressedCodePrefixUnvalidated" then assert(candidate.Value==big) end
end
assert(found.CompressedCodePrefixUnvalidated and found.BinaryZstdUnvalidated and found.ZstdBufferUnvalidated)
assert(field(field(after.Character,"PlayerAttributes"),"Moveset")=="After")
buttons[4].MouseButton1Click:Fire();assert(state.closed and not environment.ZeroJJSPathProbe)
-- Graceful source-only operation when runtime introspection/decompile are absent.
getgc=nil;getfenv=nil;decompile=nil
nilFailure=true;registryFailure=true
assert(loadfile(path))();buttons[5].MouseButton1Click:Fire()
state=environment.ZeroJJSPathProbe
assert(state.active and not state.report.Stages[1].Memory.Available)
assert(state.report.Sources[1].Status=="decompile-unavailable")
assert(not state.report.Stages[1].Hidden.NilInstances.Available and state.report.Stages[1].Hidden.NilInstances.Error:find("denied"))
assert(not state.report.Stages[1].Hidden.Registry.Available and state.report.Stages[1].Hidden.Registry.Error:find("denied"))
buttons[7].MouseButton1Click:Fire()
assert(state.saved and not state.report.LoadMarkerRecorded and state.report.Stages[2].Name=="STOPPED_WITHOUT_LOAD_MARKER")
buttons[8].MouseButton1Click:Fire()
getnilinstances=nil;getreg=nil;debug.getregistry=nil
assert(loadfile(path))();buttons[9].MouseButton1Click:Fire()
state=environment.ZeroJJSPathProbe
assert(not state.report.Stages[1].Hidden.NilInstances.Available and not state.report.Stages[1].Hidden.Registry.Available)
buttons[11].MouseButton1Click:Fire();buttons[12].MouseButton1Click:Fire()
print("PASS path probe: nil-instance Dict/StringValue and shallow registry candidates, cycles/self exclusion, no foreign function execution, exact large payloads, reader failures/missing APIs; existing source/upvalue/remote capture, cleanup and disk retry")
