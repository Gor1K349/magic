-- Model test: lua tests/workshop-incoming.test.lua workshop/incoming_probe.luau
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
    local o=setmetatable({ClassName=class,Name=name,Parent=parent,Children={},Attributes={},DescendantAdded=signal(),MouseButton1Click=signal()},{__index=methods})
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
function methods:GetFullName()
    local names={};local current=self
    while current and current~=game do table.insert(names,1,current.Name);current=current.Parent end
    return table.concat(names,".")
end
function typeof(value)
    if type(value)=="table" and value.__kind then return value.__kind end
    if type(value)=="table" and value.ClassName then return "Instance" end
    return type(value)
end
buffer={tostring=function(value) return value.Data end}
local guid=0
function Http:GenerateGUID() guid=guid+1;return string.format("%08dabcdef",guid) end
local knit=object("Folder","Knit",rs)
local inner=object("Folder","Knit",knit)
local services=object("Folder","Services",inner)
local workshop=object("Folder","WorkshopService",services)
local wr=object("Folder","RE",workshop)
local custom=object("Folder","CustomService",services)
local cr=object("Folder","RE",custom)
local remotes=object("Folder","Remotes",rs)
local function remote(class,name,parent)
    local value=object(class,name,parent);value.OnClientEvent=signal();return value
end
local workshopLoad=remote("RemoteEvent","Load",wr)
local fx=remote("RemoteEvent","FX",cr)
local request=remote("RemoteEvent","Request",remotes)
local unrelated=remote("RemoteEvent","Other",remotes)
local remoteFunction=object("RemoteFunction","PrivateQuery",workshop)
local nativeInvoke=function() return "native" end;remoteFunction.OnClientInvoke=nativeInvoke
local nativeCalls=0
fx.OnClientEvent:Connect(function() nativeCalls=nativeCalls+1 end)
character.Attributes={Moveset="Gojo"}
local script=arg[1] or "workshop/incoming_probe.luau"
local file=assert(io.open(script));local source=file:read("*a");file:close()
assert(not source:find(":FireServer",1,true) and not source:find(":InvokeServer",1,true) and not source:find("hookfunction",1,true))
assert(loadfile(script))()
assert(#buttons==3)
buttons[1].MouseButton1Click:Fire()
local probe=environment.ZeroJJSIncomingProbe
assert(probe.active and #probe.subscriptions==3)
buttons[1].MouseButton1Click:Fire();assert(probe.active,"repeated start must not stop recording")
local big="KLUv/"..string.rep("A",2*1024*1024+7)
local shared={Value="shared"}
local rawBuffer={__kind="buffer",Data=string.char(255,0,254)}
local packet={Code=big,Binary=string.char(255,0),Buffer=rawBuffer,First=shared,Second=shared,Flag=false,Infinity=math.huge}
packet.Self=packet;packet[false]="boolean-key"
packet.Unknown={__kind="UnknownWireType"}
fx.OnClientEvent.Fire(nil,false,packet)
assert(nativeCalls==1)
packet.Code="mutated";packet.Binary="mutated";shared.Value="mutated";rawBuffer.Data="mutated"
request.OnClientEvent.Fire("applied",false)
unrelated.OnClientEvent.Fire("must not be captured")
local late=remote("UnreliableRemoteEvent","LateData",cr)
custom.DescendantAdded.Fire(late)
assert(#probe.subscriptions==4)
local vector={__kind="Vector3",X=1,Y=2,Z=3}
local pose={__kind="CFrame",GetComponents=function() return 1,2,3,1,0,0,0,1,0,0,0,1 end}
late.OnClientEvent.Fire(vector,pose,nil,false)
local broken=object("Part","Broken");broken.GetFullName=function() error("gone") end
fx.OnClientEvent.Fire(broken)
workshopLoad.OnClientEvent.Fire({results={{title="example"}}},"Moveset")
local nextCharacter=object("Model","Character",workspace);nextCharacter.Attributes={Moveset="Choso"};player.Character=nextCharacter
writeFailure=true;buttons[2].MouseButton1Click:Fire()
assert(not probe.active and probe.pending and not probe.saved)
local count=#probe.packets
fx.OnClientEvent.Fire("after stop");assert(#probe.packets==count and nativeCalls==3)
writeFailure=false;buttons[2].MouseButton1Click:Fire()
local report=Http:JSONDecode(readfile(probe.saved))
assert(report.AllTargetsSubscribed and report.OutgoingRequests==0 and #report.Packets==5)
assert(not report.CapturesComplete and report.UnsupportedTypes.UnknownWireType==1 and #report.Errors==1)
assert(remoteFunction.OnClientInvoke==nativeInvoke and #report.Skipped==1)
local function field(value,key)
    for _,entry in ipairs(value.Entries or {}) do if type(entry.Key)=="table" and entry.Key.Text==key then return entry.Value end end
end
local args=report.Packets[1].Arguments
assert(args.Count==3 and args.Values[1].Type=="nil" and args.Values[2]==false)
local captured=args.Values[3]
assert(field(captured,"Code").Text==big)
assert(field(captured,"Binary").Bytes[1]==255 and field(captured,"Binary").Bytes[2]==0)
assert(field(captured,"Buffer").Bytes[1]==255 and field(captured,"Buffer").ByteLength==3)
assert(field(captured,"Self").Type=="table-reference" and field(captured,"Self").Id==captured.Id)
local first,second=field(captured,"First"),field(captured,"Second")
local actual=first.Type=="table" and first or second
local ref=first.Type=="table-reference" and first or second
assert(ref.Id==actual.Id and field(actual,"Value").Text=="shared")
assert(field(captured,"Infinity").Value=="inf" and field(captured,"Flag")==false)
local typed=report.Packets[3].Arguments
assert(typed.Count==4 and typed.Values[1].Values[3]==3 and #typed.Values[2].Values==12 and typed.Values[3].Type=="nil" and typed.Values[4]==false)
assert(field(report.Before.Values[1],"Character").Id~=field(report.After.Values[1],"Character").Id)
assert(field(field(report.After.Values[1],"Attributes"),"Moveset").Text=="Choso")
buttons[3].MouseButton1Click:Fire();assert(probe.closed)
fx.OnClientEvent.Fire("still native");assert(nativeCalls==4 and #probe.packets==count)
-- Explicitly report missing targets rather than treating an empty capture as coverage.
rs.Children={}
assert(loadfile(script))()
buttons[4].MouseButton1Click:Fire()
local empty=environment.ZeroJJSIncomingProbe
assert(#empty.subscriptions==0)
buttons[5].MouseButton1Click:Fire()
local emptyReport=Http:JSONDecode(readfile(empty.saved))
assert(not emptyReport.AllTargetsSubscribed and #emptyReport.Packets==0)
buttons[6].MouseButton1Click:Fire()
print("PASS incoming probe model: scoped/dynamic subscriptions, native listeners, immutable graph/buffer copies, big strings/binary, types, error coverage, character change, retry, cleanup, missing targets")
