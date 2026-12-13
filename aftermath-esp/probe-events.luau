-- Read-only bounded capture for confirming hit/kill/weapon UI signals.
local P=game:GetService("Players");local H=game:GetService("HttpService")
local p=P.LocalPlayer;assert(p,"Client required")
local pg=p:WaitForChild("PlayerGui",15);assert(pg,"PlayerGui missing")
local events,connections={},{};local done=false;local start=os.clock()
local old=pg:FindFirstChild("ZeroAftermathEventProbe");if old then local s=old:FindFirstChild("Stop");if s then s:Fire()end;old:Destroy()end
local gui=Instance.new("ScreenGui");gui.Name="ZeroAftermathEventProbe";gui.ResetOnSpawn=false;gui.DisplayOrder=2147483647;gui.Parent=pg
local stop=Instance.new("BindableEvent");stop.Name="Stop";stop.Parent=gui
local button=Instance.new("TextButton");button.Size=UDim2.fromOffset(330,30);button.Position=UDim2.fromOffset(20,10)
button.Text="Recording hit/kill signals (120s) - Stop";button.Font=Enum.Font.Code;button.TextSize=13;button.Parent=gui
local function add(x,property,value)
    if done or #events>=1000 then return end
    table.insert(events,{Seconds=os.clock()-start,Path=x:GetFullName(),Class=x.ClassName,Property=property,Value=value})
end
local function connect(signal,fn)table.insert(connections,signal:Connect(fn))end
local function watch(x)
    if x:IsDescendantOf(gui)then return end
    local path=string.lower(x:GetFullName())
    if string.find(path,"zeroaftermath",1,true)then return end
    if not string.find(path,"hit",1,true)and not string.find(path,"kill",1,true)and not string.find(path,"damage",1,true)
        and not string.find(path,"feed",1,true)and not string.find(path,"ammo",1,true)then return end
    if x:IsA("GuiObject")then
        add(x,"InitialVisible",x.Visible);connect(x:GetPropertyChangedSignal("Visible"),function()add(x,"Visible",x.Visible)end)
    end
    if x:IsA("TextLabel")or x:IsA("TextBox")then
        add(x,"InitialText",string.sub(x.Text,1,180));connect(x:GetPropertyChangedSignal("Text"),function()add(x,"Text",string.sub(x.Text,1,180))end)
    end
end
local function finish()
    if done then return end;done=true;for _,c in ipairs(connections)do c:Disconnect()end
    local report={Schema="ZeroAftermathEvents1",PlaceId=game.PlaceId,Build=game.PlaceVersion,Duration=os.clock()-start,Limit=1000,Truncated=#events>=1000,Events=events}
    local name="zero_aftermath_events_"..os.time()..".json";local text=H:JSONEncode(report)
    local saved=false;if type(writefile)=="function"then saved=pcall(writefile,name,text)end
    print("[zero event probe] "..H:JSONEncode({File=name,Saved=saved,Events=#events,Bytes=#text}))
    if not saved then print("[zero event data] "..text)end
    gui:Destroy()
end
connect(stop.Event,finish);connect(button.Activated,finish);connect(gui.Destroying,finish)
for index,x in ipairs(pg:GetDescendants())do watch(x);if index%500==0 then task.wait()end end
connect(pg.DescendantAdded,watch)
task.delay(120,finish)
print("[zero event probe] active: perform one hit and one confirmed kill, then press Stop")
