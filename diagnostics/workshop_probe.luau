-- Read-only Workshop before/after probe. No hooks, remote calls or game mutations.
-- Instance APIs: https://create.roblox.com/docs/reference/engine/classes/Instance
-- Potassium readfile/writefile are executor extensions, verified only by live test.
local VERSION="0.1.0"
local LIMIT={Nodes=16000,Records=1500,String=1048576,Bytes=8388608,Depth=64}
assert(game.PlaceId==9391468976,"zero: открой Jujutsu Shenanigans")
assert(type(writefile)=="function" and type(readfile)=="function","zero: нужны writefile/readfile")
local env=type(getgenv)=="function" and getgenv() or _G
assert(not(env.ZeroJJSBuilder and env.ZeroJJSBuilder.busy),"zero: сначала Stop в AutoBuilder")
if env.ZeroJJSWorkshopProbe then env.ZeroJJSWorkshopProbe.close() end
local Http=game:GetService("HttpService")
local RS=game:GetService("ReplicatedStorage")
local player=assert(game:GetService("Players").LocalPlayer,"Client required")
local playerGui=assert(player:FindFirstChild("PlayerGui"),"PlayerGui missing")
local gui=Instance.new("ScreenGui");gui.Name="ZeroJJSWorkshopProbe";gui.ResetOnSpawn=false;gui.DisplayOrder=115
local panel=Instance.new("Frame");panel.Size=UDim2.fromOffset(460,340);panel.Position=UDim2.fromOffset(25,75)
panel.BackgroundColor3=Color3.fromRGB(20,23,30);panel.Parent=gui
local function widget(class,text,y,height)
    local item=Instance.new(class);item.Size=UDim2.fromOffset(432,height);item.Position=UDim2.fromOffset(14,y)
    item.BackgroundColor3=Color3.fromRGB(43,68,59);item.TextColor3=Color3.new(1,1,1)
    item.Font=Enum.Font.Gotham;item.TextSize=14;item.TextWrapped=true;item.Text=text;item.Parent=panel
    return item
end
widget("TextLabel","zero | Workshop: диагностика "..VERSION,10,30)
local beforeButton=widget("TextButton","1. Снимок ДО применения",50,42)
local afterButton=widget("TextButton","2. Снимок ПОСЛЕ + сохранить",104,42)
local hint=widget("TextLabel","Открой Workshop, выбери мувсет, но пока не применяй. Нажми 1, примени один мувсет, подожди 3 секунды, нажми 2.",157,115)
hint.BackgroundTransparency=1
local closeButton=widget("TextButton","Закрыть",290,34)
gui.Parent=playerGui
local session={busy=false,closed=false,connections={},ids={},nextId=0}
env.ZeroJJSWorkshopProbe=session
local function status(message)
    if not session.closed then hint.Text=message end
    print("[zero workshop] "..message)
end
function session.close()
    session.closed=true
    for _,c in ipairs(session.connections) do c:Disconnect() end
    gui:Destroy()
    if env.ZeroJJSWorkshopProbe==session then env.ZeroJJSWorkshopProbe=nil end
end
local function relevant(name)
    name=string.lower(name)
    for _,key in ipairs({"workshop","moveset","customchar","dict","skill","awakening","special"}) do
        if string.find(name,key,1,true) then return true end
    end
    return false
end
local function identity(object)
    if not session.ids[object] then session.nextId=session.nextId+1;session.ids[object]=session.nextId end
    return session.ids[object]
end
local function path(object)
    local result={}
    for _=1,128 do
        if not object or object==game then break end
        table.insert(result,1,object.Name);object=object.Parent
    end
    return table.concat(result,".")
end
local function capture()
    local out={Records={},Remotes={},Modules={},Warnings={},Nodes=0,StringBytes=0,Clipped=false,Time=os.time()}
    local function warning(message)
        if #out.Warnings<30 then out.Warnings[#out.Warnings+1]=message end
    end
    local function pack(value)
        local kind=typeof(value)
        if kind=="nil" then return {Type="nil"} end
        if kind=="boolean" then return value end
        if kind=="number" then
            if value==value and math.abs(value)<math.huge then return value end
            return {Type="nonfinite",Value=value~=value and "nan" or (value>0 and "inf" or "-inf")}
        end
        if kind=="string" then
            local allowed=math.max(0,math.min(#value,LIMIT.String,LIMIT.Bytes-out.StringBytes))
            out.StringBytes=out.StringBytes+allowed
            local ok,length=pcall(utf8.len,value)
            if allowed==#value and ok and length then return value end
            local bytes={};for i=1,allowed do bytes[i]=string.byte(value,i) end
            if allowed<#value then out.Clipped=true end
            return {Type="bytes",Bytes=bytes,ByteLength=#value,Truncated=allowed<#value}
        end
        if kind=="Instance" then return {Type=kind,Id=identity(value),Class=value.ClassName,Path=pack(path(value))} end
        if kind=="CFrame" or kind=="Vector3" or kind=="Color3" then
            local values
            if kind=="CFrame" then values={value:GetComponents()}
            elseif kind=="Vector3" then values={value.X,value.Y,value.Z}
            else values={value.R,value.G,value.B} end
            for i,v in ipairs(values) do values[i]=pack(v) end
            return {Type=kind,Values=values}
        end
        return {Type=kind,Text=pack(tostring(value))}
    end
    local count=0
    local function record(object,broad,context)
        local attrs=object:GetAttributes()
        local selected=broad or context or attrs.Dict~=nil or attrs.MoveName~=nil or attrs.MoveNameFt~=nil
        if object:IsA("RemoteEvent") or object:IsA("RemoteFunction") then
            if #out.Remotes<512 then out.Remotes[#out.Remotes+1]={Path=pack(path(object)),Class=object.ClassName} else out.Clipped=true end
        end
        if object:IsA("ModuleScript") and context then
            if #out.Modules<256 then out.Modules[#out.Modules+1]=pack(path(object)) else out.Clipped=true end
        end
        local valueObject=object:IsA("ValueBase")
        if not selected or (next(attrs)==nil and not valueObject and not object:IsA("Tool")) then return end
        if count>=LIMIT.Records then out.Clipped=true;return end
        local row={Id=identity(object),Path=pack(path(object)),Class=object.ClassName,Name=pack(object.Name),Attributes={}}
        for key,value in pairs(attrs) do
            row.Attributes[key]=pack(value)
            if key=="Dict" and type(value)=="string" and #value<=LIMIT.String then
                local ok,decoded=pcall(Http.JSONDecode,Http,value)
                row.DictIsJSONTable=ok and type(decoded)=="table"
                row.DictByteLength=#value
            end
        end
        if valueObject then row.Value=pack(object.Value) end
        count=count+1;out.Records[count]=row
    end
    local visited={}
    local function walk(root,broad,ui)
        if not root then return end
        local stack={{Object=root,Context=false,Depth=0}}
        while #stack>0 do
            if session.closed then error("Окно закрыто; снимок отменён") end
            local node=table.remove(stack);local object=node.Object
            if not visited[object] and object~=gui then
                if out.Nodes>=LIMIT.Nodes then out.Clipped=true;warning("Node limit reached");return end
                visited[object]=true;out.Nodes=out.Nodes+1
                local context=node.Context or relevant(object.Name)
                local inUI=node.UI or ui or object==playerGui
                -- GUI text and chat are deliberately excluded. Only candidate values/attributes.
                local ok,err=pcall(record,object,broad and not inUI,context)
                if not ok then warning(tostring(err)) end
                local children=object:GetChildren()
                if node.Depth>=LIMIT.Depth then
                    if #children>0 then out.Clipped=true end
                else
                    for i=#children,1,-1 do stack[#stack+1]={Object=children[i],Context=context,UI=inUI,Depth=node.Depth+1} end
                end
                if out.Nodes%150==0 then task.wait() end
            end
        end
    end
    -- Priority roots first; map geometry and other players are not scanned.
    walk(player,true,false)
    walk(workspace:FindFirstChild("LogicData"),true,false)
    walk(workspace:FindFirstChild("Logic"),true,false)
    walk(player.Character,true,false)
    walk(RS,false,false)
    return out
end
local function delta(before,after)
    local function equal(x,y)
        if type(x)~=type(y) then return false end
        if type(x)~="table" then return x==y end
        for k,v in pairs(x) do if not equal(v,y[k]) then return false end end
        for k in pairs(y) do if x[k]==nil then return false end end
        return true
    end
    local a,b,changes={},{},{}
    for _,row in ipairs(before.Records) do a[row.Id]=row end
    for _,row in ipairs(after.Records) do
        b[row.Id]=row
        if not a[row.Id] then changes[#changes+1]={Id=row.Id,Kind="added"}
        else
            local old=a[row.Id]
            local fields={}
            for _,key in ipairs({"Path","Name","Class","Value"}) do
                if not equal(old[key],row[key]) then fields[#fields+1]=key end
            end
            for key,value in pairs(row.Attributes) do
                if not equal(old.Attributes[key],value) then fields[#fields+1]="Attribute:"..key end
            end
            for key in pairs(old.Attributes) do if row.Attributes[key]==nil then fields[#fields+1]="RemovedAttribute:"..key end end
            if #fields>0 then changes[#changes+1]={Id=row.Id,Kind="changed",Fields=fields} end
        end
    end
    for id in pairs(a) do if not b[id] then changes[#changes+1]={Id=id,Kind="removed"} end end
    return changes
end
local function protected(fn)
    return function()
        if session.busy or session.closed then return end
        session.busy=true
        local ok,err=pcall(fn)
        session.busy=false
        if not ok then status("Ошибка: "..tostring(err)) end
    end
end
session.connections[#session.connections+1]=beforeButton.MouseButton1Click:Connect(protected(function()
    assert(not session.before or session.saved,"Предыдущая пара ещё не сохранена. Нажми 2 или перезапусти диагностику.")
    status("Снимок ДО...")
    session.before=capture();session.saved=nil;session.pending=nil
    status("Снимок ДО готов. Примени ОДИН мувсет из Workshop, подожди 3 секунды и нажми 2."..(session.before.Clipped and " Есть ограничения объёма; они будут отмечены в отчёте." or ""))
end))
session.connections[#session.connections+1]=afterButton.MouseButton1Click:Connect(protected(function()
    assert(session.before,"Сначала нажми 1 ДО применения мувсета")
    if session.saved then status("Уже сохранено: "..session.saved);return end
    if not session.pending then
        status("Снимок ПОСЛЕ...")
        local after=capture()
        local report={Format="ZeroJJSWorkshopProbeV1",Version=VERSION,PlaceId=game.PlaceId,PlaceVersion=game.PlaceVersion,
            ExpectedPlaceVersion=3695,Passive=true,Hooks=false,Before=session.before,After=after,Changes=delta(session.before,after),
            Notes="Client-visible snapshots only. Dict JSON is data, not proven Workshop share code. Snapshots are not atomic."}
        local raw=Http:JSONEncode(report)
        local name="zero_jjs_workshop_probe_"..os.time().."_"..Http:GenerateGUID(false):sub(1,8)..".json"
        session.pending={Raw=raw,Name=name,Changes=#report.Changes,Clipped=report.Before.Clipped or report.After.Clipped}
    end
    local pending=session.pending
    if type(isfile)=="function" and isfile(pending.Name) then
        assert(readfile(pending.Name)==pending.Raw,"Имя занято другим содержимым")
    else writefile(pending.Name,pending.Raw) end
    assert(readfile(pending.Name)==pending.Raw,"Проверка файла чтением не прошла; повтори 2")
    session.saved=pending.Name
    status("Сохранено: "..session.saved..". Изменений: "..pending.Changes..(pending.Clipped and ". Clipped=true: часть данных ограничена." or "").." Пришли этот JSON.")
end))
session.connections[#session.connections+1]=closeButton.MouseButton1Click:Connect(function()
    if session.busy then status("Дождись окончания снимка.");return end
    session.close()
end)
if game.PlaceVersion~=3695 then status("Версия игры "..game.PlaceVersion.." отличается от 3695. Диагностика доступна; это будет указано в отчёте. Открой Workshop, нажми 1 перед применением.") end
