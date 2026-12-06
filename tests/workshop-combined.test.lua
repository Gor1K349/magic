-- Model test: lua tests/workshop-combined.test.lua workshop/combined_probe.luau
-- JSON and filesystem are doubles; does not verify execution in Roblox/Potassium.
local buttons,files,encoded={},{},{}
local function signal()
    local handlers={}
    return {Connect=function(_,fn)
        local c={Connected=true};function c:Disconnect() self.Connected=false end
        handlers[#handlers+1]={Fn=fn,Connection=c};return c
    end,Fire=function(...)
        for _,h in ipairs(handlers) do if h.Connection.Connected then h.Fn(...) end end
    end}
end
local methods={}
function methods:IsA(class)
    return self.ClassName==class or class=="ValueBase" and (self.ClassName=="StringValue" or self.ClassName=="ObjectValue")
end
function methods:GetAttributes() return self.Attributes end
function methods:GetChildren() return self.Children end
function methods:FindFirstChild(name)
    for _,c in ipairs(self.Children) do if c.Name==name then return c end end
end
function methods:Destroy() self.Destroyed=true end
local function object(class,name,parent)
    local o=setmetatable({ClassName=class,Name=name,Parent=parent,Children={},Attributes={},MouseButton1Click=signal()},{__index=methods})
    if parent then parent.Children[#parent.Children+1]=o end
    return o
end
game=object("DataModel","game");game.PlaceId=9391468976;game.PlaceVersion=3695
workspace=object("Workspace","Workspace",game)
local rs=object("ReplicatedStorage","ReplicatedStorage",game)
local players=object("Players","Players",game)
local player=object("Player","LocalPlayer",players);players.LocalPlayer=player
local pg=object("PlayerGui","PlayerGui",player)
local backpack=object("Backpack","Backpack",player)
local character=object("Model","Character",workspace);player.Character=character
local logic=object("Folder","Logic",workspace)
local logicData=object("Folder","LogicData",workspace)
local move=object("Part","Moveset",logic);move.Attributes={Dict='{"skill":[1,2]}',MoveName="Before",Key="1"}
local stringData=object("StringValue","Data",backpack);stringData.Value="backpack payload"
local privateText=object("TextBox","ChatInput",pg);privateText.Text="not collected";privateText.Attributes={Private="not collected"}
local duplicate=object("Part","Moveset",logic);duplicate.Attributes={Dict='{"other":true}'}
local Http={}
function Http:JSONEncode(value) local key="json:"..(#encoded+1);encoded[#encoded+1]=value;return key end
function Http:JSONDecode(value)
    if value:sub(1,5)=="json:" then return encoded[tonumber(value:sub(6))] end
    if value:sub(1,1)=="{" then return {} end
    error("not JSON")
end
function Http:GenerateGUID() return "abcdef012345" end
function game:GetService(name) return ({HttpService=Http,Players=players,ReplicatedStorage=rs})[name] end
local environment={};function getgenv() return environment end
function typeof(value) if type(value)=="table" and value.ClassName then return "Instance" end;return type(value) end
local writeFailure=false
function writefile(name,data) if writeFailure then error("disk full") end;files[name]=data end
function readfile(name) return files[name] end
function isfile(name) return files[name]~=nil end
task={wait=function() end}
UDim2={fromOffset=function() return {} end}
Color3={fromRGB=function() return {} end,new=function() return {} end}
Enum={Font={Gotham="Gotham"}}
Instance={new=function(class)
    local o=object(class,class)
    if class=="TextButton" then buttons[#buttons+1]=o end
    return o
end}

function methods:GetAttribute(key) return self.Attributes[key] end
local function stable(value)
    if type(value)=="nil" then return "null" end
    if type(value)=="string" then return string.format("%q",value) end
    if type(value)~="table" then return tostring(value) end
    local count,max,numeric=0,0,true
    for k in pairs(value) do count=count+1;if type(k)~="number" then numeric=false else max=math.max(max,k) end end
    local out={}
    if numeric and max==count then for i=1,count do out[i]=stable(value[i]) end;return "["..table.concat(out,",").."]" end
    local keys={};for k in pairs(value) do keys[#keys+1]=k end;table.sort(keys)
    for i,k in ipairs(keys) do out[i]=stable(k)..":"..stable(value[k]) end
    return "{"..table.concat(out,",").."}"
end
function Http:JSONEncode(value)
    local raw=stable(value);encoded[raw]=value;return raw
end
function Http:JSONDecode(raw) return assert(encoded[raw],"unknown model JSON") end
local guid=0
function Http:GenerateGUID() guid=guid+1;return string.format("%08dabcdef",guid) end
local modules=object("Folder","Modules",rs)
local codecModule=object("ModuleScript","Base64",modules)
local function router(body)
    local implementation=body
    return function(...) return implementation(...) end
end
local function implementationSlot(target)
    for i=1,30 do
        local name,value=debug.getupvalue(target,i)
        if not name then break end
        if name=="implementation" then return i,value end
    end
    error("model only supports test/codec routers")
end
local gameTargets={};local failRestore=false
local function fakeHook(target,replacement)
    local index,previous=implementationSlot(target)
    if failRestore and gameTargets[target]==replacement then error("restore refused") end
    debug.setupvalue(target,index,replacement)
    return previous
end
local function fakeClone(target)
    local _,body=implementationSlot(target)
    return function(...) return body(...) end
end
hookfunction=fakeHook;clonefunction=fakeClone
local baseline={{K_NAME="SKILL",NAME="Baseline",DATA='{"Line":[],"Req":[]}'}}
local changed={{K_NAME="SKILL",NAME="Before",DATA='{"Line":[],"Req":[]}'}}
local code="KLUv/"..string.rep("A",1048576+10)
local codeHolder={Code=code}
local afterOnly
local gcCalls=0
local function fakeGC(includeTables)
    assert(includeTables==true);gcCalls=gcCalls+1
    local probe=environment.ZeroJJSCombinedProbe
    if gcCalls%2==1 then return {baseline,changed,codeHolder} end
    return {baseline,changed,codeHolder,afterOnly,probe.before.Matches[1].Payload,probe.calls[1]}
end
getgc=fakeGC
local sentinel={}
local nativeCalls=0
local decoded=Http:JSONEncode(baseline)
local bodies={
    from_base64=function(input,...)
        nativeCalls=nativeCalls+1
        assert(input==code and select('#',...)==2 and select(1,...)==nil and select(2,...)==false)
        return decoded,nil,false,string.char(255,0)
    end,
    to_base64=function(input) return code end,
    fail=function() error(sentinel,0) end,
}
local codec={}
for name,body in pairs(bodies) do codec[name]=router(body);gameTargets[codec[name]]=body end
codec.from_base64raw=codec.from_base64 -- one target with two public names
local cached=codec.from_base64
function require(target) assert(target==codecModule);return codec end
local script=arg[1] or "workshop/combined_probe.luau"
local file=assert(io.open(script));local source=file:read("*a");file:close()
assert(not source:find(":FireServer",1,true) and not source:find(":InvokeServer",1,true))
assert(loadfile(script))()
buttons[1].MouseButton1Click:Fire()
local probe=environment.ZeroJJSCombinedProbe
assert(probe.active and probe.hookTest.Passed and probe.installed==3)
local tableId=probe.tableIds[changed]
local returned=table.pack(cached(code,nil,false))
assert(returned.n==4 and returned[1]==decoded and returned[2]==nil and returned[3]==false and returned[4]==string.char(255,0))
local ok,err=pcall(codec.fail);assert(not ok and err==sentinel)
assert(#probe.calls==2 and nativeCalls==1,"cached codec alias must be observed once")
changed[1].NAME="After"
afterOnly={{K_NAME="SKILL",NAME="Loaded",DATA='{"Line":[],"Req":[]}'}}
writeFailure=true;buttons[2].MouseButton1Click:Fire()
assert(not probe.active and probe.pending and not probe.saved)
local _,restoredBody=implementationSlot(codec.from_base64);assert(restoredBody==bodies.from_base64)
writeFailure=false;buttons[2].MouseButton1Click:Fire()
local report=Http:JSONDecode(readfile(probe.saved))
assert(report.BothChecksAvailable and report.DirectHooksInstalled==3 and #report.Calls==2)
assert(report.FunctionSelfTest.CachedAliasVerified and report.FunctionSelfTest.RestoreVerified)
assert(report.Calls[1].Arguments.Count==3 and report.Calls[1].Arguments.Values[2].Type=="nil" and report.Calls[1].Arguments.Values[3]==false)
assert(report.Calls[1].Returns.Values[4].Bytes[1]==255)
local changes={};local codeMatches=0
for _,row in ipairs(report.MemoryAfter.Matches) do
    changes[row.Id]=row.Change
    if row.Schema=="ZstdBase64PrefixUnvalidated" then codeMatches=codeMatches+1;assert(row.Payload.Text==code) end
end
assert(changes["table:"..tableId]=="JSON-bytes-changed")
assert(changes["table:"..probe.tableIds[afterOnly]]=="new")
assert(codeMatches==1,"probe-owned stored snapshots must be excluded from the heap scan")
assert(not report.NeedsReconnect)
buttons[3].MouseButton1Click:Fire();assert(probe.closed and environment.ZeroJJSCombinedProbe==nil)
-- Missing APIs are explicit partial coverage, not negative evidence about the game.
getgc=nil;hookfunction=nil;clonefunction=nil
assert(loadfile(script))()
buttons[4].MouseButton1Click:Fire()
local absent=environment.ZeroJJSCombinedProbe
assert(absent.active and not absent.before.Available and not absent.hookTest.Available and absent.installed==0)
buttons[5].MouseButton1Click:Fire()
local absentReport=Http:JSONDecode(readfile(absent.saved))
assert(not absentReport.BothChecksAvailable and not absentReport.MemoryAfter.Available)
buttons[6].MouseButton1Click:Fire()
-- A failed restore leaves a disabled pass-through and requires reconnect before retry.
getgc=fakeGC;hookfunction=fakeHook;clonefunction=fakeClone
assert(loadfile(script))()
buttons[7].MouseButton1Click:Fire()
local failure=environment.ZeroJJSCombinedProbe
assert(failure.active and failure.installed==3)
failRestore=true
buttons[8].MouseButton1Click:Fire()
assert(failure.saved and failure.needsReconnect)
local beforeNative=nativeCalls
cached(code,nil,false);assert(nativeCalls==beforeNative+1 and #failure.calls==0)
local failureReport=Http:JSONDecode(readfile(failure.saved))
assert(failureReport.NeedsReconnect)
buttons[9].MouseButton1Click:Fire()
print("PASS combined model: before/after GC schemas, own-data exclusion, full strings, cached aliases, nil/false/errors, alias dedupe, restore, retry, missing APIs, disabled fallback")
