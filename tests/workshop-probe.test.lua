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
assert(loadfile(arg[1] or "diagnostics/workshop_probe.luau"))()
assert(#buttons==3)
buttons[2].MouseButton1Click:Fire()
assert(next(files)==nil,"must require baseline")
buttons[1].MouseButton1Click:Fire()
local probe=environment.ZeroJJSWorkshopProbe
assert(probe.before and not probe.before.Clipped)
local id=probe.ids[move];assert(id~=probe.ids[duplicate],"same paths need distinct ids")
for _,r in ipairs(probe.before.Records) do assert(r.Id~=probe.ids[privateText],"unrelated GUI must be excluded") end
local largeDict='{"skill":"'..string.rep("x",1048576+100)..'"}'
move.Attributes.Dict=largeDict
move.Attributes.Key=nil
move.Attributes.Binary=string.char(255,0,254)
move.Attributes.Infinite=math.huge
local added=object("StringValue","WorkshopResult",logicData);added.Value="result"
writeFailure=true;buttons[2].MouseButton1Click:Fire()
assert(probe.pending and not probe.saved and next(files)==nil,"failed save retains snapshot")
move.Attributes.Dict="later change"
local pendingName=probe.pending.Name
writeFailure=false;buttons[2].MouseButton1Click:Fire()
assert(probe.saved==pendingName and readfile(pendingName)==probe.pending.Raw)
local report=Http:JSONDecode(readfile(pendingName))
assert(report.Format=="ZeroJJSWorkshopProbeV1" and report.Passive and report.Hooks==false)
local row;for _,r in ipairs(report.After.Records) do if r.Id==id then row=r end end
assert(row.Attributes.Dict==largeDict and row.DictIsJSONTable,"Dict exact; retry must not resnapshot")
assert(row.Attributes.Binary.Type=="bytes" and row.Attributes.Binary.Bytes[1]==255 and not row.Attributes.Binary.Truncated)
assert(row.Attributes.Infinite.Value=="inf")
local changed=false
for _,c in ipairs(report.Changes) do if c.Id==id and c.Kind=="changed" then changed=true end end
assert(changed)
buttons[3].MouseButton1Click:Fire();assert(probe.closed and environment.ZeroJJSWorkshopProbe==nil)
-- Old record and string caps are removed: preserve the whole snapshot.
for i=1,1510 do local p=object("Part","Moveset",logic);p.Attributes={MoveName="test"} end
local utils=object("Folder","Utils",rs)
for i=1,16500 do object("Folder","Effect"..i,utils) end
local tail=object("StringValue","WorkshopTail",rs);tail.Value="must survive node count"
assert(loadfile(arg[1] or "diagnostics/workshop_probe.luau"))()
buttons[4].MouseButton1Click:Fire()
assert(not environment.ZeroJJSWorkshopProbe.before.Clipped)
assert(#environment.ZeroJJSWorkshopProbe.before.Records>1500)
assert(environment.ZeroJJSWorkshopProbe.before.Nodes>16000)
local tailFound=false
for _,record in ipairs(environment.ZeroJJSWorkshopProbe.before.Records) do if record.Value=="must survive node count" then tailFound=true end end
assert(tailFound,"must reach records beyond former node cap")
environment.ZeroJJSWorkshopProbe.close()
print("PASS Workshop model: baseline, exact Dict, identities, GUI filtering, binary, nonfinite, retry, unlimited records and Dict, cleanup")
