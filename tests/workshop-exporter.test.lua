-- Model test: lua tests/workshop-exporter.test.lua workshop/exporter.luau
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

local knit=object("Folder","Knit",rs)
local knitInner=object("Folder","Knit",knit)
local services=object("Folder","Services",knitInner)
local workshop=object("Folder","WorkshopService",services)
local re=object("Folder","RE",workshop)
local remotes={}
for _,name in ipairs({"Buy","DataLoad","DataQuery"}) do
    remotes[name]=object("RemoteEvent",name,re);remotes[name].OnClientEvent=signal()
end
local guid=0
function Http:GenerateGUID() guid=guid+1;return string.format("%08dabcdef",guid) end
function task.spawn(fn) fn() end
local clipboard
function setclipboard(value) clipboard=value end
local nativeCalls=0
remotes.Buy.OnClientEvent:Connect(function() nativeCalls=nativeCalls+1 end)
local script=arg[1] or "workshop/exporter.luau"
local file=assert(io.open(script));local source=file:read("*a");file:close()
assert(not source:find(":FireServer",1,true) and not source:find(":InvokeServer",1,true))
assert(not source:find("hookmetamethod",1,true) and not source:find("hookfunction",1,true))
assert(loadfile(script))()
assert(#buttons==8)
local exporter=environment.ZeroJJSWorkshopExporter
remotes.DataLoad.OnClientEvent.Fire(true)
assert(not exporter.last and next(files)==nil,"ordinary status must never become a fabricated code")
local code=string.rep("A",218448)
local payload=Http:JSONEncode({Char="Choso",Data=code})
writeFailure=true
remotes.Buy.OnClientEvent.Fire({title="Test",type="Moveset",_id="test-id"},payload)
assert(nativeCalls==1 and #exporter.pending==1 and exporter.last and not exporter.saving)
buttons[5].MouseButton1Click:Fire();assert(not exporter.closed,"must keep pending data on close")
local beforeReload=exporter
local ok=pcall(assert(loadfile(script)))
assert(not ok and environment.ZeroJJSWorkshopExporter==beforeReload,"reload must not drop unsaved data")
writeFailure=false;buttons[3].MouseButton1Click:Fire()
assert(#exporter.pending==0 and #exporter.exports==1)
local job=exporter.last
assert(readfile(job.Manifest.CodeFile)==code and job.Manifest.CodeBytes==218448)
assert(#job.Manifest.Chunks==2 and job.Manifest.Chunks[1].Bytes==199999 and job.Manifest.Chunks[2].Bytes==18449)
assert(readfile(job.Manifest.Chunks[1].Name)..readfile(job.Manifest.Chunks[2].Name)==code,"chunk boundary must preserve every character")
buttons[1].MouseButton1Click:Fire();local first=clipboard
buttons[2].MouseButton1Click:Fire();buttons[1].MouseButton1Click:Fire()
assert(first..clipboard==code)
remotes.Buy.OnClientEvent.Fire({type="Moveset"},payload)
assert(nativeCalls==2 and #exporter.exports==1,"duplicate code must preserve native listener and avoid duplicate files")
remotes.Buy.OnClientEvent.Fire({type="Map"},payload)
remotes.Buy.OnClientEvent.Fire(false,payload)
remotes.Buy.OnClientEvent.Fire({type="Moveset"},Http:JSONEncode({Char="Choso",Data="not code"}))
assert(#exporter.exports==1,"map, unsuccessful and malformed envelopes must not export")
-- A different base character needs its own manifest even with the same code.
remotes.Buy.OnClientEvent.Fire({type="Moveset"},Http:JSONEncode({Char="Gojo",Data=code}))
assert(#exporter.exports==2 and exporter.exports[2].Char=="Gojo")
local huge=string.rep("A",4*1024*1024+4)
remotes.DataLoad.OnClientEvent.Fire(Http:JSONEncode({Char="Choso",Data=huge}))
assert(readfile(exporter.last.Manifest.CodeFile)==huge and #exporter.last.Manifest.Chunks>2)
-- Native Character block export reads source Dict, never invents a runtime moveset.
function methods:GetAttribute(key) return self.Attributes[key] end
function methods:GetFullName()
    local names={};local current=self
    while current and current~=game do table.insert(names,1,current.Name);current=current.Parent end
    return table.concat(names,".")
end
local modules=object("Folder","Modules",rs)
local codecModule=object("ModuleScript","Base64",modules)
local sourceJSON=Http:JSONEncode({{K_NAME="SKILL",NAME="NativeName",DATA=Http:JSONEncode({Line={}})}})
local charBlock=object("Part","Character",logic)
charBlock.Attributes={Dict=sourceJSON,MoveName="Choso",MoveNameFt="Native test"}
local incomplete=object("Part","Character",logic);incomplete.Attributes={MoveName="Choso"}
local malformed=object("Part","Character",logic)
malformed.Attributes={MoveName="Choso",Dict=Http:JSONEncode({{K_NAME="SKILL",DATA="not JSON"}})}
local runtimeSet=object("Folder","Moveset",character)
local runtimeSkill=object("NumberValue","Custom",runtimeSet);runtimeSkill.Attributes={Tag="NativeName"}
local exactRaw,brokenRoundtrip
function require(module)
    assert(module==codecModule,"only native codec may be required")
    return {to_base64=function(raw) exactRaw=raw;return "AAAA" end,
            from_base64=function() return brokenRoundtrip and "wrong" or exactRaw end}
end
local beforeNative=#exporter.exports
buttons[6].MouseButton1Click:Fire()
assert(#exporter.candidates==1 and exporter.scan.CharacterParts==3 and #exporter.scan.Rejected==2)
assert(exporter.candidates[1].Score==1 and #exporter.exports==beforeNative,"scan must not export unrelated blocks")
charBlock.Attributes.Dict="changed"
buttons[8].MouseButton1Click:Fire()
assert(#exporter.exports==beforeNative,"stale source must not export")
charBlock.Attributes.Dict=sourceJSON
brokenRoundtrip=true;buttons[8].MouseButton1Click:Fire()
assert(#exporter.exports==beforeNative,"failed native codec roundtrip must not export")
brokenRoundtrip=false;buttons[8].MouseButton1Click:Fire()
assert(#exporter.exports==beforeNative+1 and exactRaw==sourceJSON)
assert(exporter.last.Manifest.Event=="CharacterDict" and exporter.last.Manifest.ExactSourceJSON)
assert(exporter.last.Manifest.NativeCodecRoundtripVerified and not exporter.last.Manifest.ExactSourceCode)
assert(exporter.last.Manifest.RuntimeNameMatches==1 and readfile(exporter.last.Manifest.CodeFile)=="AAAA")
buttons[4].MouseButton1Click:Fire()
local report
for name,raw in pairs(files) do if name:find("export_report",1,true) then report=Http:JSONDecode(raw) end end
assert(report and report.CodeReceived and report.OutgoingRequests==0)
buttons[5].MouseButton1Click:Fire();assert(exporter.closed and environment.ZeroJJSWorkshopExporter==nil)
local nativeBefore=nativeCalls
remotes.Buy.OnClientEvent.Fire({},payload)
assert(nativeCalls==nativeBefore+1,"cleanup must not disconnect game listeners")
print("PASS Workshop exporter model: native listener, exact full code/chunks, clipboard, retries, reload guard, semantic filters, multi-MiB code, native Character scan/roundtrip/stale guards, cleanup")
