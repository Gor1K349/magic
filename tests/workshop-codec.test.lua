-- Model test: lua tests/workshop-codec.test.lua workshop/codec_probe.luau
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

local modules=object("Folder","Modules",rs)
local module=object("ModuleScript","Base64",modules)
local guid=0
function Http:GenerateGUID() guid=guid+1;return string.format("%08dabcdef",guid) end
local code=string.rep("A",218448)
local source=Http:JSONEncode({{K_NAME="SKILL",NAME="Test",DATA=Http:JSONEncode({Line={}})}})
local nativeCalls=0
local sentinel={NativeError=true}
local currentCodec={}
local originalDecode=function(text,...)
    nativeCalls=nativeCalls+1
    assert(text==code)
    assert(select('#',...)==2 and select(1,...)==nil and select(2,...)==false)
    return source,nil,false,string.char(255,0,254)
end
currentCodec.from_base64=originalDecode
currentCodec.failing=function() error(sentinel,0) end
currentCodec.plain=function(value) return value end
currentCodec.to_base64=function(raw) assert(raw==source);return code end
local originals={};for k,v in pairs(currentCodec) do originals[k]=v end
function require(target) assert(target==module);return currentCodec end
local cached=originalDecode
local script=arg[1] or "workshop/codec_probe.luau"
local file=assert(io.open(script));local text=file:read("*a");file:close()
assert(not text:find(":FireServer",1,true) and not text:find(":InvokeServer",1,true))
assert(loadfile(script))()
assert(#buttons==3)
buttons[1].MouseButton1Click:Fire()
local state=environment.ZeroJJSCodecProbe
assert(state.active and state.installed==4)
local returned=table.pack(currentCodec.from_base64(code,nil,false))
assert(returned.n==4 and returned[1]==source and returned[2]==nil and returned[3]==false and returned[4]==string.char(255,0,254))
local ok,err=pcall(currentCodec.failing)
assert(not ok and err==sentinel,"native errors must propagate unchanged")
local huge=string.rep("x",2*1024*1024+3)
assert(currentCodec.plain(huge)==huge)
local callsBefore=#state.calls
cached(code,nil,false)
assert(#state.calls==callsBefore,"cached direct references are intentionally outside coverage")
local foreign=function() return "foreign" end
currentCodec.to_base64=foreign
writeFailure=true;buttons[2].MouseButton1Click:Fire()
assert(not state.active and state.pending and not state.saved)
assert(currentCodec.from_base64==originals.from_base64 and currentCodec.plain==originals.plain and currentCodec.to_base64==foreign)
writeFailure=false;buttons[2].MouseButton1Click:Fire()
assert(state.saved)
local report=Http:JSONDecode(readfile(state.saved))
assert(#report.Calls==3 and report.IncompleteReturns==1 and report.Installed==4)
assert(report.Calls[1].Arguments.Count==3 and report.Calls[1].Arguments.Values[2].Type=="nil" and report.Calls[1].Arguments.Values[3].Value==false)
assert(report.Calls[1].Returns.Count==4 and report.Calls[1].Returns.Values[4].Values[1]==255)
assert(report.Calls[3].Returns.Values[1].Text==huge,"large strings must remain complete")
assert(#report.Movesets==1 and readfile(report.Movesets[1].CodeFile)==code and readfile(report.Movesets[1].JSONFile)==source)
local cleanup
for _,entry in ipairs(report.Functions) do if entry.Name=="to_base64" then cleanup=entry.Cleanup end end
assert(cleanup=="foreign-field-preserved")
buttons[3].MouseButton1Click:Fire()
assert(state.closed and environment.ZeroJJSCodecProbe==nil)
-- Model a module table whose public fields cannot be replaced.
currentCodec=setmetatable({},{__index=originals,__pairs=function() return next,originals,nil end,__newindex=function() error("readonly") end})
assert(loadfile(script))()
buttons[4].MouseButton1Click:Fire()
local readonly=environment.ZeroJJSCodecProbe
assert(readonly.installed==0)
buttons[5].MouseButton1Click:Fire()
local readonlyReport=Http:JSONDecode(readfile(readonly.saved))
assert(readonlyReport.Installed==0 and #readonlyReport.Calls==0 and readonlyReport.Functions[1].Error)
buttons[6].MouseButton1Click:Fire()
print("PASS codec probe model: exact forwarding, native errors, complete strings/binary, matched export, own/foreign cleanup, cached blind spot, retry, readonly diagnostics")
