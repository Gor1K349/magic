-- Model test: lua tests/workshop-runtime.test.lua workshop/runtime_probe.luau
-- JSON and filesystem are doubles; does not verify execution in Roblox/Potassium.
local buttons,files,encoded={},{},{}
local function signal()
    local handlers={}
    return {Connect=function(_,fn)
        local c={Connected=true};function c:Disconnect() self.Connected=false end
        handlers[#handlers+1]={Fn=fn,Connection=c};return c
    end,Fire=function()
        for _,h in ipairs(handlers) do if h.Connection.Connected then h.Fn() end end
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

function methods:GetFullName()
    local names={};local current=self
    while current and current~=game do table.insert(names,1,current.Name);current=current.Parent end
    return table.concat(names,".")
end

local scripts=object("Folder","PlayerScripts",player)
local controllers=object("Folder","Controllers",scripts)
local custom=object("ModuleScript","CustomController",controllers)
local ordinary=object("ModuleScript","OrdinaryController",controllers)
local nativeBuild=object("Folder","Build",pg)
local main=object("LocalScript","Main",nativeBuild)
local buildTools=object("ScreenGui","BuildTools",pg)
local buildMain=object("LocalScript","Main",buildTools)
local characterEditor=object("ModuleScript","Character",buildMain)
local properties=object("ModuleScript","Properties",buildMain)
local calls={}
function decompile(target)
    assert(target==custom or target==main or target==buildMain or target==characterEditor or target==properties,"must not decompile unrelated controller")
    calls[#calls+1]=target
    return "-- client source\n"..string.rep("x",2097153)
end
assert(loadfile(arg[1] or "workshop/runtime_probe.luau"))()
local report
for _,raw in pairs(files) do report=Http:JSONDecode(raw) end
assert(report and report.OutgoingRequests==0 and report.LimitsDisabled)
assert(#report.Sources==5 and #calls==5 and #report.Scripts==6)
assert(report.BuildToolsFound)
local selected={}
for _,entry in ipairs(report.Sources) do selected[entry.Name]=true end
assert(selected.Character and selected.Properties,"native sibling editor modules must be captured")
assert(report.Sources[1].Bytes>2097152 and #report.Sources[1].Source==report.Sources[1].Bytes)
assert(report.Scripts[2].Selected==false)
print("PASS runtime probe model: targeted selection, inventory, complete multi-MiB source, exact write")
