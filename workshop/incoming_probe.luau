-- Observe decoded incoming event arguments during one native Workshop LOAD.
-- https://create.roblox.com/docs/reference/engine/classes/RemoteEvent#OnClientEvent
-- https://create.roblox.com/docs/reference/engine/libraries/buffer#tostring
-- Independent subscriptions only. No outgoing calls, callback replacements or hooks.
assert(game.PlaceId==9391468976,"zero: открой Jujutsu Shenanigans")
assert(type(readfile)=="function" and type(writefile)=="function","zero: нужны readfile/writefile")
local env=type(getgenv)=="function" and getgenv() or _G
assert(not(env.ZeroJJSBuilder and env.ZeroJJSBuilder.busy),"zero: сначала Stop в AutoBuilder")
assert(not env.ZeroJJSWorkshopExporter,"zero: закрой панель Workshop exporter")
assert(not(env.ZeroJJSCodecProbe and env.ZeroJJSCodecProbe.active),"zero: останови запись кодека")
if env.ZeroJJSIncomingProbe then
    local old=env.ZeroJJSIncomingProbe
    assert(not old.active and not(old.startedAt and not old.saved),"zero: сначала останови и сохрани предыдущую запись")
    old.close()
end
local Http=game:GetService("HttpService")
local RS=game:GetService("ReplicatedStorage")
local player=assert(game:GetService("Players").LocalPlayer,"Client required")
local playerGui=assert(player:FindFirstChild("PlayerGui"),"PlayerGui missing")
local function at(root,...)
    for _,name in ipairs({...}) do root=root and root:FindFirstChild(name) end
    return root
end
local gui=Instance.new("ScreenGui");gui.Name="ZeroJJSIncomingProbe";gui.ResetOnSpawn=false;gui.DisplayOrder=119
local panel=Instance.new("Frame");panel.Size=UDim2.fromOffset(480,305);panel.Position=UDim2.fromOffset(25,60)
panel.BackgroundColor3=Color3.fromRGB(20,23,30);panel.Parent=gui
local function widget(class,text,y,height)
    local w=Instance.new(class);w.Size=UDim2.fromOffset(452,height);w.Position=UDim2.fromOffset(14,y)
    w.BackgroundColor3=Color3.fromRGB(43,68,59);w.TextColor3=Color3.new(1,1,1)
    w.Font=Enum.Font.Gotham;w.TextSize=14;w.TextWrapped=true;w.Text=text;w.Parent=panel;return w
end
widget("TextLabel","zero | Входящие данные Workshop 0.1.0",10,30)
local startButton=widget("TextButton","1. Начать запись",50,36)
local stopButton=widget("TextButton","2. Остановить и сохранить",94,36)
local counter=widget("TextLabel","Пакетов: 0",138,25)
local hint=widget("TextLabel","Нажми 1, загрузи один мувсет кнопкой Workshop LOAD. Когда загрузка завершится, нажми 2. Build Mode не обязателен.",166,90)
local closeButton=widget("TextButton","Закрыть",265,28)
gui.Parent=playerGui
local state={active=false,closed=false,ui={},listeners={},packets={},subscriptions={},scopes={},errors={},unsupported={},objectIds={}}
env.ZeroJJSIncomingProbe=state
local function status(text)
    if not state.closed then hint.Text=text end
    print("[zero incoming] "..text)
end
local function objectId(object)
    if not state.objectIds[object] then state.nextObjectId=state.nextObjectId+1;state.objectIds[object]=state.nextObjectId end
    return state.objectIds[object]
end
local function number(value)
    if value==value and math.abs(value)<math.huge then return value end
    return {Type="nonfinite-number",Value=value~=value and "nan" or(value>0 and "inf" or "-inf")}
end
-- Packet graphs are copied immediately; large immutable strings are encoded at save time.
local function snapshotTuple(args)
    local seen,queue,nextTableId={},{},0
    local pack
    pack=function(value)
        local kind=typeof(value)
        if kind=="nil" then return {Type="nil"} end
        if kind=="boolean" then return value end
        if kind=="number" then return number(value) end
        if kind=="string" then return {Type=kind,RawString=value} end
        if kind=="table" then
            if seen[value] then return {Type="table-reference",Id=seen[value]} end
            nextTableId=nextTableId+1;seen[value]=nextTableId
            local out={Type="table",Id=nextTableId,Entries={}}
            queue[#queue+1]={Value=value,Out=out};return out
        end
        if kind=="buffer" and type(buffer)=="table" and type(buffer.tostring)=="function" then
            return {Type=kind,RawString=buffer.tostring(value)}
        end
        if kind=="Instance" then
            return {Type=kind,Id=objectId(value),Class=value.ClassName,Path=pack(value:GetFullName()),Name=pack(value.Name)}
        end
        if kind=="Vector3" or kind=="Vector3int16" then return {Type=kind,Values={number(value.X),number(value.Y),number(value.Z)}} end
        if kind=="Vector2" or kind=="Vector2int16" then return {Type=kind,Values={number(value.X),number(value.Y)}} end
        if kind=="CFrame" then
            local values={value:GetComponents()};for i,v in ipairs(values) do values[i]=number(v) end
            return {Type=kind,Values=values}
        end
        if kind=="Color3" then return {Type=kind,Values={number(value.R),number(value.G),number(value.B)}} end
        if kind=="UDim" then return {Type=kind,Scale=number(value.Scale),Offset=number(value.Offset)} end
        if kind=="UDim2" then return {Type=kind,X=pack(value.X),Y=pack(value.Y)} end
        if kind=="EnumItem" then return {Type=kind,Enum=tostring(value.EnumType),Name=value.Name,Value=number(value.Value)} end
        if kind=="BrickColor" then return {Type=kind,Number=value.Number} end
        if kind=="Ray" then return {Type=kind,Origin=pack(value.Origin),Direction=pack(value.Direction)} end
        if kind=="Rect" or kind=="NumberRange" then return {Type=kind,Min=pack(value.Min),Max=pack(value.Max)} end
        if kind=="ColorSequence" or kind=="NumberSequence" then
            local out={Type=kind,Keypoints={}}
            for i,k in ipairs(value.Keypoints) do out.Keypoints[i]={Time=number(k.Time),Value=pack(k.Value),Envelope=kind=="NumberSequence" and number(k.Envelope) or nil} end
            return out
        end
        if kind=="PhysicalProperties" then
            return {Type=kind,Density=number(value.Density),Friction=number(value.Friction),Elasticity=number(value.Elasticity),FrictionWeight=number(value.FrictionWeight),ElasticityWeight=number(value.ElasticityWeight)}
        end
        if kind=="DateTime" then return {Type=kind,UnixTimestampMillis=number(value.UnixTimestampMillis)} end
        if kind=="Axes" then return {Type=kind,X=value.X,Y=value.Y,Z=value.Z} end
        if kind=="Faces" then return {Type=kind,Top=value.Top,Bottom=value.Bottom,Left=value.Left,Right=value.Right,Front=value.Front,Back=value.Back} end
        state.unsupported[kind]=(state.unsupported[kind] or 0)+1
        return {Type=kind,Unsupported=true,Representation=tostring(value)}
    end
    local out={Count=args.n,Values={}}
    for i=1,args.n do out.Values[i]=pack(args[i]) end
    while #queue>0 do
        local work=table.remove(queue)
        for key,value in next,work.Value do
            work.Out.Entries[#work.Out.Entries+1]={Key=pack(key),Value=pack(value)}
        end
    end
    return out
end
local function characterSnapshot()
    local character=player.Character
    local data={Present=character~=nil,PlayerMoveset=player:GetAttribute("Moveset")}
    if character then
        data.Character=character;data.Attributes=character:GetAttributes();data.Skills={}
        local moveset=character:FindFirstChild("Moveset")
        if moveset then for _,p in ipairs(moveset:GetChildren()) do
            local row={Object=p,Attributes=p:GetAttributes()}
            if p:IsA("ValueBase") then row.Value=p.Value end
            data.Skills[#data.Skills+1]=row
        end end
    end
    return snapshotTuple({n=1,data})
end
local function stop()
    state.active=false
    for _,connection in ipairs(state.listeners) do connection:Disconnect() end
    state.listeners={}
end
function state.close()
    stop();state.closed=true
    for _,c in ipairs(state.ui) do c:Disconnect() end
    gui:Destroy()
    if env.ZeroJJSIncomingProbe==state then env.ZeroJJSIncomingProbe=nil end
end
local function subscribe(remote,scope)
    if not state.active or state.watched[remote] then return end
    if scope.RequestOnly and (remote.Name~="Request" or remote.Parent~=scope.Object) then return end
    if remote:IsA("RemoteFunction") then
        state.watched[remote]=true
        state.skipped[#state.skipped+1]={Path=remote:GetFullName(),Reason="RemoteFunction callbacks are outside coverage and are not replaced"}
        return
    end
    if not(remote:IsA("RemoteEvent") or remote:IsA("UnreliableRemoteEvent")) then return end
    local info={Id=#state.subscriptions+1,Path=remote:GetFullName(),Class=remote.ClassName,Group=scope.Name,TimeOffset=os.clock()-state.startClock}
    local ok,result=pcall(function()
        return remote.OnClientEvent:Connect(function(...)
            if not state.active then return end
            local args=table.pack(...)
            local packet={Index=#state.packets+1,RemoteId=info.Id,Group=scope.Name,Path=info.Path,TimeOffset=os.clock()-state.startClock}
            state.packets[#state.packets+1]=packet
            local captured,value=pcall(snapshotTuple,args)
            if captured then packet.Arguments=value
            else packet.CaptureError=tostring(value);state.errors[#state.errors+1]={Packet=packet.Index,Error=tostring(value)} end
            local now=os.clock()
            if now-state.lastCounter>=0.15 then counter.Text="Пакетов: "..#state.packets;state.lastCounter=now end
        end)
    end)
    state.watched[remote]=true
    if ok then
        state.listeners[#state.listeners+1]=result
        state.subscriptions[#state.subscriptions+1]=info;scope.Count=scope.Count+1
    else state.errors[#state.errors+1]={Remote=info.Path,Error=tostring(result)} end
end
local function start()
    if state.active then status("Запись уже идёт. После загрузки нажми 2.");return end
    assert(not state.startedAt or state.saved,"Сначала сохрани предыдущую запись кнопкой 2")
    state.packets,state.subscriptions,state.scopes,state.errors,state.unsupported,state.skipped,state.watched={},{},{},{},{},{},{}
    state.objectIds={};state.nextObjectId=0;state.pending=nil;state.saved=nil;state.before=nil
    state.after=nil;state.afterCaptured=false;state.finishedAt=nil;state.duration=nil
    state.startedAt=os.time();state.startClock=os.clock();state.lastCounter=0
    state.active=true
    local services=at(RS,"Knit","Knit","Services")
    local targets={
        {Name="WorkshopService",Object=at(services,"WorkshopService")},
        {Name="CustomService",Object=at(services,"CustomService")},
        {Name="Request",Object=RS:FindFirstChild("Remotes"),RequestOnly=true},
    }
    for _,scope in ipairs(targets) do
        scope.Count=0;state.scopes[#state.scopes+1]=scope
        if scope.Object then
            state.listeners[#state.listeners+1]=scope.Object.DescendantAdded:Connect(function(object)subscribe(object,scope)end)
            local stack={scope.Object}
            while #stack>0 do
                local object=table.remove(stack);subscribe(object,scope)
                for _,child in ipairs(object:GetChildren()) do stack[#stack+1]=child end
            end
        end
    end
    local ok,value=pcall(characterSnapshot)
    if ok then state.before=value else state.errors[#state.errors+1]={Stage="Before",Error=tostring(value)} end
    counter.Text="Пакетов: 0 · событий подключено: "..#state.subscriptions
    if #state.subscriptions==0 then status("Ни одно событие не подключено. Нажми 2 и пришли отчёт; загрузку пока не повторяй.")
    else status("Запись включена. Загрузи ОДИН мувсет кнопкой Workshop LOAD. После завершения загрузки нажми 2.") end
end
local function finalise(root)
    local seen,stack={},{root}
    local count=0
    while #stack>0 do
        local item=table.remove(stack)
        if type(item)=="table" and not seen[item] then
            seen[item]=true
            if item.RawString~=nil then
                local raw=item.RawString;item.RawString=nil;item.ByteLength=#raw
                local ok,n=pcall(utf8.len,raw)
                if ok and n then item.Text=raw
                else
                    item.Bytes={}
                    for i=1,#raw do item.Bytes[i]=string.byte(raw,i) end
                end
            end
            for _,value in next,item do if type(value)=="table" then stack[#stack+1]=value end end
            count=count+1;if count%500==0 then task.wait() end
        end
    end
end
local function exactWrite(name,raw)
    if type(isfile)=="function" and isfile(name) then assert(readfile(name)==raw,"Имя занято другим содержимым")
    else writefile(name,raw) end
    assert(readfile(name)==raw,"Проверка чтением не прошла; повтори кнопку 2")
end
local function save()
    assert(state.startedAt,"Сначала нажми 1")
    if state.saved then status("Уже сохранено: "..state.saved);return end
    stop()
    if not state.pending then
        if not state.afterCaptured then
            state.afterCaptured=true;state.finishedAt=os.time();state.duration=os.clock()-state.startClock
            local ok,after=pcall(characterSnapshot)
            if ok then state.after=after else state.errors[#state.errors+1]={Stage="After",Error=tostring(after)} end
        end
        local scopes,all={ },true
        for _,scope in ipairs(state.scopes) do
            scopes[#scopes+1]={Name=scope.Name,RootFound=scope.Object~=nil,Subscriptions=scope.Count}
            if scope.Count==0 then all=false end
        end
        local errors={};for i,entry in ipairs(state.errors) do errors[i]=entry end
        local report={Format="ZeroJJSIncomingTraceV1",Version="0.1.0",PlaceId=game.PlaceId,PlaceVersion=game.PlaceVersion,
            StartedAt=state.startedAt,FinishedAt=state.finishedAt,Duration=state.duration,
            IncomingOnly=true,OutgoingRequests=0,Hooks=false,LimitsDisabled=true,AllTargetsSubscribed=all and #scopes==3,
            Scopes=scopes,Subscriptions=state.subscriptions,Skipped=state.skipped,Packets=state.packets,
            Before=state.before,After=state.after,Errors=errors,UnsupportedTypes=state.unsupported,
            CapturesComplete=#errors==0 and next(state.unsupported)==nil,
            Coverage="Decoded arguments of selected incoming RemoteEvent/UnreliableRemoteEvent callbacks. No other remotes, RemoteFunction results, local caches or server state. Instance references include identity, not full object state."}
        status("Запись остановлена. Подготовка полного JSON: пакетов "..#state.packets.."...")
        finalise(report)
        local name="zero_jjs_incoming_trace_"..os.time().."_"..Http:GenerateGUID(false):gsub("-","")..".json"
        state.pending={Name=name,Raw=Http:JSONEncode(report),Packets=#state.packets}
    end
    exactWrite(state.pending.Name,state.pending.Raw)
    state.saved=state.pending.Name;counter.Text="Пакетов: "..state.pending.Packets
    status("Сохранено: "..state.saved..". Пришли этот JSON. Дальше ждать не нужно.")
end
local function protected(fn)
    return function()
        if state.busy or state.closed then return end
        state.busy=true;local ok,err=pcall(fn);state.busy=false
        if not ok then
            stop()
            state.errors[#state.errors+1]={Stage="Control",Error=tostring(err)}
            status("Ошибка: "..tostring(err)..". Для сохранения начатой записи нажми 2.")
        end
    end
end
state.ui[#state.ui+1]=startButton.MouseButton1Click:Connect(protected(start))
state.ui[#state.ui+1]=stopButton.MouseButton1Click:Connect(protected(save))
state.ui[#state.ui+1]=closeButton.MouseButton1Click:Connect(protected(function()
    if state.startedAt and not state.saved then save() end
    state.close()
end))
