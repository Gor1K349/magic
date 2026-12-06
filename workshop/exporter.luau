-- zero Workshop exporter 0.1.0; observed JJS 9391468976/3695 client contract.
-- Buy(metadata, JSON {Char=..., Data=<complete import code>}) is confirmed in WorkshopController.
-- DataLoad/DataQuery incoming envelope handling is exploratory, not a verified load export.
-- OnClientEvent: https://create.roblox.com/docs/reference/engine/classes/RemoteEvent#OnClientEvent
-- No outgoing requests, hooks, publication, purchases, deletes or module execution.
assert(game.PlaceId==9391468976,"zero: открой Jujutsu Shenanigans")
assert(type(writefile)=="function" and type(readfile)=="function","zero: нужны readfile/writefile")
local Http=game:GetService("HttpService")
local RS=game:GetService("ReplicatedStorage")
local player=assert(game:GetService("Players").LocalPlayer,"Client required")
local playerGui=assert(player:FindFirstChild("PlayerGui"),"PlayerGui missing")
local function at(root,...)
    for _,name in ipairs({...}) do root=root and root:FindFirstChild(name) end
    return root
end
local remoteRoot=assert(at(RS,"Knit","Knit","Services","WorkshopService","RE"),"WorkshopService.RE missing")
local buy=assert(remoteRoot:FindFirstChild("Buy"),"WorkshopService.RE.Buy missing")
assert(buy:IsA("RemoteEvent"),"Buy is not a RemoteEvent")
local env=type(getgenv)=="function" and getgenv() or _G
if env.ZeroJJSWorkshopExporter then
    local old=env.ZeroJJSWorkshopExporter
    assert(not old.saving and #(old.pending or {})==0,"zero: сначала сохрани ожидающий код в старом экспортёре")
    old.close()
end
local state={closed=false,connections={},events={},exports={},pending={},part=1,saving=false}
env.ZeroJJSWorkshopExporter=state
local CHUNK=199999 -- Native input-sized pieces; all pieces together preserve the complete code.
local gui=Instance.new("ScreenGui");gui.Name="ZeroJJSWorkshopExporter";gui.ResetOnSpawn=false;gui.DisplayOrder=117
local panel=Instance.new("Frame");panel.Size=UDim2.fromOffset(490,375);panel.Position=UDim2.fromOffset(25,75)
panel.BackgroundColor3=Color3.fromRGB(20,23,30);panel.Parent=gui
local function widget(class,text,y,height)
    local w=Instance.new(class);w.Size=UDim2.fromOffset(462,height);w.Position=UDim2.fromOffset(14,y)
    w.BackgroundColor3=Color3.fromRGB(43,68,59);w.TextColor3=Color3.new(1,1,1)
    w.Font=Enum.Font.Gotham;w.TextSize=14;w.TextWrapped=true;w.Text=text;w.Parent=panel;return w
end
widget("TextLabel","zero | Workshop exporter 0.1.0",10,30)
local hint=widget("TextLabel","Ожидание данных. Загрузи мувсет штатной кнопкой Workshop. Полный код экспортируется, только если сервер передаст его клиенту.",50,105)
local partLabel=widget("TextLabel","Код пока не получен",160,28)
local copy=widget("TextButton","Копировать выбранную часть",195,32)
local nextPart=widget("TextButton","Следующая часть",234,32)
local retry=widget("TextButton","Повторить сохранение",273,32)
local reportButton=widget("TextButton","Сохранить отчёт",312,28)
local close=widget("TextButton","Закрыть",345,24)
gui.Parent=playerGui
local function status(text)
    if not state.closed then hint.Text=text end
    print("[zero workshop export] "..text)
end
function state.close()
    state.closed=true
    for _,c in ipairs(state.connections) do c:Disconnect() end
    gui:Destroy()
    if env.ZeroJJSWorkshopExporter==state then env.ZeroJJSWorkshopExporter=nil end
end
local function freshName(prefix)
    return prefix..os.time().."_"..Http:GenerateGUID(false):gsub("-","")
end
local function exactWrite(name,raw)
    if type(isfile)=="function" and isfile(name) then
        assert(readfile(name)==raw,"Файл уже существует с другим содержимым: "..name)
    else writefile(name,raw) end
    assert(readfile(name)==raw,"Проверка чтением не прошла: "..name)
end
-- BEGIN PURE EXPORT
local function isCode(code)
    return type(code)=="string" and #code>0 and #code%4==0 and code:match("^[A-Za-z0-9+/]*=?=?$")~=nil
end
local function envelope(value)
    if type(value)=="string" then
        local ok,decoded=pcall(Http.JSONDecode,Http,value)
        if not ok then return nil end
        value=decoded
    end
    if type(value)=="table" and value.Char~=nil and isCode(value.Data) then return value end
end
local function scalar(value)
    if type(value)=="string" or type(value)=="boolean" then return value end
    if type(value)=="number" and value==value and math.abs(value)<math.huge then return value end
end
local function makeJob(data,metadata,event)
    local stem=freshName("zero_jjs_moveset_")
    local code=data.Data
    local files={{Name=stem.."_code.txt",Raw=code}}
    local chunks={}
    for i=1,math.ceil(#code/CHUNK) do
        local piece=code:sub((i-1)*CHUNK+1,i*CHUNK)
        local name=stem..string.format("_part_%02d.txt",i)
        chunks[#chunks+1]={Name=name,Bytes=#piece}
        files[#files+1]={Name=name,Raw=piece}
    end
    local manifest={Format="ZeroJJSWorkshopExportV1",Version="0.1.0",PlaceId=game.PlaceId,PlaceVersion=game.PlaceVersion,
        Event=event,Time=os.time(),Char=scalar(data.Char),CodeFile=files[1].Name,CodeBytes=#code,Chunks=chunks,
        Validation="Observed envelope and Base64 syntax only; not an import execution test",ExactSourceCode=true,LimitsDisabled=true}
    if type(metadata)=="table" then
        manifest.Title=scalar(metadata.title);manifest.WorkshopId=scalar(metadata._id);manifest.Type=scalar(metadata.type)
    end
    files[#files+1]={Name=stem.."_manifest.json",Raw=Http:JSONEncode(manifest)}
    return {Code=code,Files=files,Manifest=manifest,NextFile=1}
end
-- END PURE EXPORT
local function showPart()
    if state.closed or not state.last then return end
    partLabel.Text="Часть "..state.part.." / "..math.ceil(#state.last.Code/CHUNK).." · всего "..#state.last.Code.." символов"
end
local function flush()
    if state.saving or state.closed then return end
    state.saving=true
    task.spawn(function()
        local ok,err=pcall(function()
            while #state.pending>0 and not state.closed do
                local job=state.pending[1]
                for i=job.NextFile,#job.Files do
                    exactWrite(job.Files[i].Name,job.Files[i].Raw)
                    job.NextFile=i+1
                end
                state.exports[#state.exports+1]=job.Manifest
                table.remove(state.pending,1)
                status("Сохранено: "..job.Manifest.CodeFile..". Частей для вставки: "..#job.Manifest.Chunks..". Можно копировать кнопками ниже.")
            end
        end)
        state.saving=false
        if not ok then
            state.lastError=tostring(err)
            status("Ошибка записи: "..state.lastError..". Данные сохранены в памяти; нажми повтор сохранения.")
        end
    end)
end
local function received(name,...)
    if state.closed then return end
    local args=table.pack(...)
    local entry={Event=name,Time=os.time(),Arguments={}}
    for i=1,args.n do
        local value=args[i]
        entry.Arguments[i]={Type=typeof(value),Bytes=type(value)=="string" and #value or nil}
    end
    state.events[#state.events+1]=entry
    -- The second argument is the complete JSON envelope in the observed Buy handler.
    -- Other events are accepted only if they carry the same explicit envelope.
    local data
    if name~="Buy" or type(args[1])=="table" then data=envelope(args[2]) end
    if not data and name~="Buy" then data=envelope(args[1]) end
    if not data then
        entry.CodeReceived=false
        status("Получено "..name..", полного кода в ответе нет. Если мувсет уже применён, сохрани отчёт.")
        return
    end
    if name=="Buy" and type(args[1])=="table" and args[1].type~=nil and args[1].type~="Moveset" then
        entry.Ignored="Not a moveset";return
    end
    entry.CodeReceived=true;entry.CodeBytes=#data.Data
    if state.last and state.last.Code==data.Data and state.last.Manifest.Char==scalar(data.Char) then
        status("Повторно получен тот же код; новая копия файла не создаётся.");flush();return
    end
    local job=makeJob(data,args[1],name)
    state.last=job;state.part=1;showPart()
    state.pending[#state.pending+1]=job
    flush()
end
for _,name in ipairs({"Buy","DataLoad","DataQuery"}) do
    local remote=remoteRoot:FindFirstChild(name)
    if remote and remote:IsA("RemoteEvent") then
        state.connections[#state.connections+1]=remote.OnClientEvent:Connect(function(...)
            local ok,err=pcall(received,name,...)
            if not ok then state.lastError=tostring(err);status("Ошибка обработки: "..state.lastError) end
        end)
    end
end
state.connections[#state.connections+1]=copy.MouseButton1Click:Connect(function()
    if not state.last then status("Полный код ещё не получен.");return end
    local setter=type(setclipboard)=="function" and setclipboard or (type(toclipboard)=="function" and toclipboard)
    if not setter then status("Буфер обмена недоступен. Используй файлы _part_XX.txt.");return end
    local piece=state.last.Code:sub((state.part-1)*CHUNK+1,state.part*CHUNK)
    local ok,err=pcall(setter,piece)
    if ok then status("Скопирована часть "..state.part.." / "..math.ceil(#state.last.Code/CHUNK)..".")
    else status("Ошибка буфера обмена: "..tostring(err)) end
end)
state.connections[#state.connections+1]=nextPart.MouseButton1Click:Connect(function()
    if not state.last then return end
    state.part=state.part%math.ceil(#state.last.Code/CHUNK)+1;showPart()
end)
state.connections[#state.connections+1]=retry.MouseButton1Click:Connect(flush)
state.connections[#state.connections+1]=reportButton.MouseButton1Click:Connect(function()
    local ok,err=pcall(function()
        local report={Format="ZeroJJSWorkshopExportReportV1",PlaceId=game.PlaceId,PlaceVersion=game.PlaceVersion,
            Time=os.time(),Passive=true,OutgoingRequests=0,Events=state.events,Exports=state.exports,
            Pending=#state.pending,LastError=state.lastError,CodeReceived=state.last~=nil,
            Note="No incoming code does not mean no moveset. Normal DataLoad sends an ID; full data may stay on the server."}
        local name=freshName("zero_jjs_workshop_export_report_")..".json"
        exactWrite(name,Http:JSONEncode(report));status("Отчёт: "..name)
    end)
    if not ok then status("Ошибка сохранения отчёта: "..tostring(err)) end
end)
state.connections[#state.connections+1]=close.MouseButton1Click:Connect(function()
    if state.saving or #state.pending>0 then status("Сначала повтори сохранение: в памяти есть несохранённый код.");return end
    state.close()
end)
