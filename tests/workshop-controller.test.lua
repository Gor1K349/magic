-- Model test: lua tests/workshop-probe.test.lua diagnostics/workshop_probe.luau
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
local controller=object("ModuleScript","WorkshopController",controllers)
local remotes=object("Folder","Remotes",rs)
object("RemoteEvent","Workshop",remotes)
local knit=object("Folder","Knit",rs)
local knitInner=object("Folder","Knit",knit)
local services=object("Folder","Services",knitInner)
local workshopService=object("Folder","WorkshopService",services)
object("RemoteEvent","DataLoad",workshopService)
local guidCounter=0
function Http:GenerateGUID() guidCounter=guidCounter+1;return string.format("%08d-unique",guidCounter) end
local largeSource="-- client controller\n"..string.rep("x",2*1024*1024+100)
local decompileCalls=0
function decompile(target)
    assert(target==controller,"must only inspect observed controller")
    decompileCalls=decompileCalls+1
    return largeSource
end
assert(loadfile(arg[1] or "diagnostics/workshop_controller.luau"))()
assert(#buttons==2)
writeFailure=true;buttons[1].MouseButton1Click:Fire()
local state=environment.ZeroJJSWorkshopController
assert(state.pending and not state.saved and decompileCalls==1)
writeFailure=false;buttons[1].MouseButton1Click:Fire()
assert(state.saved and decompileCalls==1,"retry must not decompile twice")
local report=Http:JSONDecode(readfile(state.saved))
assert(report.ControllerSource==largeSource)
assert(report.SourceStatus=="returned-text" and report.ControllerFound)
assert(report.Roots[1].Name=="CharacterMoveset" and not report.Roots[1].Found)
local found=false;for _,r in ipairs(report.Roots) do if r.Name=="Remotes" then
    assert(r.Found and #r.Records==2 and r.Records[2].Class=="RemoteEvent");found=true
end end
assert(found)
local workshopFound=false
for _,r in ipairs(report.Roots) do if r.Name=="WorkshopService" then
    assert(r.Found and #r.Records==2 and r.Records[2].Name=="DataLoad");workshopFound=true
end end
assert(workshopFound,"must find the service at the path observed in the live trace")
buttons[2].MouseButton1Click:Fire();assert(state.closed)
-- Old root and source caps are removed; later roots still get scanned.
local moveset=object("Folder","Moveset",character)
for i=1,2005 do object("NumberValue","Custom",moveset).Value=i end
-- Unavailable decompiler remains an explicit diagnostic result, not a false export.
decompile=nil
assert(loadfile(arg[1] or "diagnostics/workshop_controller.luau"))()
buttons[3].MouseButton1Click:Fire()
local nextState=environment.ZeroJJSWorkshopController
local nextReport=Http:JSONDecode(readfile(nextState.saved))
assert(nextReport.SourceStatus=="decompile-unavailable" and nextReport.ControllerSource==nil)
assert(not nextReport.Roots[1].Clipped and #nextReport.Roots[1].Records==2006)
for _,r in ipairs(nextReport.Roots) do if r.Name=="Remotes" then assert(r.Found and #r.Records==2) end end
nextState.close()
print("PASS Workshop controller model: scoped source, exact text, retry, missing capability, unlimited source and records, cleanup")
