-- zero Workshop exporter 0.2.0; observed JJS 9391468976/3695 client contracts.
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
    assert(not old.saving and not old.scanning and #(old.pending or {})==0,"zero: дождись поиска и сохрани ожидающий код в старом экспортёре")
    old.close()
end
local state={closed=false,connections={},events={},exports={},pending={},part=1,saving=false,candidates={},candidate=1}
env.ZeroJJSWorkshopExporter=state
local CHUNK=199999 -- Native input-sized pieces; all pieces together preserve the complete code.
local gui=Instance.new("ScreenGui");gui.Name="ZeroJJSWorkshopExporter";gui.ResetOnSpawn=false;gui.DisplayOrder=117
local panel=Instance.new("Frame");panel.Size=UDim2.fromOffset(490,495);panel.Position=UDim2.fromOffset(25,55)
panel.BackgroundColor3=Color3.fromRGB(20,23,30);panel.Parent=gui
local function widget(class,text,y,height)
    local w=Instance.new(class);w.Size=UDim2.fromOffset(462,height);w.Position=UDim2.fromOffset(14,y)
    w.BackgroundColor3=Color3.fromRGB(43,68,59);w.TextColor3=Color3.new(1,1,1)
    w.Font=Enum.Font.Gotham;w.TextSize=14;w.TextWrapped=true;w.Text=text;w.Parent=panel;return w
end
widget("TextLabel","zero | Workshop exporter 0.2.0",10,30)
local hint=widget("TextLabel","Ожидание входящих данных Workshop. Для доступных блоков Character: включи Build Mode и нажми «Найти Character». Применённый персонаж не заменяет исходный блок с Dict.",50,86)
local partLabel=widget("TextLabel","Код пока не получен",142,24)
local copy=widget("TextButton","Копировать выбранную часть",174,28)
local nextPart=widget("TextButton","Следующая часть кода",207,28)
local retry=widget("TextButton","Повторить сохранение",384,28)
local reportButton=widget("TextButton","Сохранить отчёт",418,28)
local close=widget("TextButton","Закрыть",454,28)
local scanButton=widget("TextButton","Найти Character в Build Mode",240,28)
local candidateLabel=widget("TextLabel","Блок Character пока не выбран",272,40)
local nextCandidate=widget("TextButton","Следующий блок Character",316,28)
local exportCharacter=widget("TextButton","Экспорт выбранного Character",350,28)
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
    local manifest={Format="ZeroJJSWorkshopExportV1",Version="0.2.0",PlaceId=game.PlaceId,PlaceVersion=game.PlaceVersion,
        Event=event,Time=os.time(),Char=scalar(data.Char),CodeFile=files[1].Name,CodeBytes=#code,Chunks=chunks,
        Validation="Observed envelope and Base64 syntax only; not an import execution test",ExactSourceCode=event~="CharacterDict",LimitsDisabled=true}
    if type(metadata)=="table" then
        manifest.Title=scalar(metadata.title);manifest.WorkshopId=scalar(metadata._id);manifest.Type=scalar(metadata.type)
        if event=="CharacterDict" then
            manifest.SourcePath=scalar(metadata.SourcePath);manifest.RuntimeNameMatches=scalar(metadata.RuntimeNameMatches)
            manifest.ExactSourceJSON=true;manifest.NativeCodecRoundtripVerified=true
            manifest.Validation="Native Character Dict JSON; every DATA parses as JSON; native codec byte-exact roundtrip. Loaded Workshop identity is not verified."
        end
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
local function showCandidate()
    local c=state.candidates[state.candidate]
    if not c then candidateLabel.Text="Доступный Character с полным Dict не найден";return end
    candidateLabel.Text=state.candidate.." / "..#state.candidates.." · "..c.Title.." · записей: "..c.Count.." · совпадений названий: "..c.Score
end
local function scanCharacters()
    local root=workspace:FindFirstChild("Logic")
    local scan={Time=os.time(),LogicFound=root~=nil,BuildToolsFound=at(playerGui,"BuildTools","Main")~=nil,CharacterParts=0,Valid=0,Rejected={}}
    state.scan=scan;state.candidates={};state.candidate=1
    if not root then showCandidate();status("Workspace.Logic не найден. Включи Build Mode и повтори поиск.");return end
    local runtimeNames={}
    local moveset=at(player.Character,"Moveset")
    if moveset then for _,p in ipairs(moveset:GetChildren()) do
        local name=p:GetAttribute("Tag")
        if type(name)=="string" and name~="" and name~="..." then runtimeNames[name]=true end
    end end
    local aliases={}
    local registry=at(workspace,"LogicData","CustomChar")
    if registry then for _,r in ipairs(registry:GetChildren()) do
        if r:IsA("ObjectValue") and r.Value and not aliases[r.Value] then aliases[r.Value]=r.Name end
    end end
    local kinds={SKILL=true,SPECIAL=true,AWAKENING=true,MELEE=true,CHASE=true}
    for index,p in ipairs(root:GetChildren()) do
        if p.Name=="Character" and p:IsA("Part") then
            scan.CharacterParts=scan.CharacterParts+1
            local ok,result=pcall(function()
                local raw=p:GetAttribute("Dict")
                assert(type(raw)=="string" and #raw>0,"Dict отсутствует или пуст")
                local data=Http:JSONDecode(raw)
                assert(type(data)=="table","Dict не является таблицей JSON")
                local count,matched,names=0,{},{}
                for key,record in pairs(data) do
                    assert(type(key)=="number" and key%1==0 and key>=1,"Dict не является массивом записей Character")
                    assert(type(record)=="table" and kinds[record.K_NAME],"Неизвестная запись Character")
                    if record.DATA~=nil then assert(type(record.DATA)=="string" and type(Http:JSONDecode(record.DATA))=="table","Некорректный DATA") end
                    if type(record.NAME)=="string" and runtimeNames[record.NAME] then matched[record.NAME]=true end
                    if type(record.NAME)=="string" then names[#names+1]=record.NAME end
                    count=count+1
                end
                assert(count>0 and count==#data,"Dict пуст или содержит пропуски индексов")
                local char=p:GetAttribute("MoveName")
                assert(type(char)=="string" and #char>0,"Не найден базовый персонаж MoveName")
                local title=p:GetAttribute("MoveNameFt")
                if type(title)~="string" or #title==0 then title=aliases[p] or "Character #"..index end
                local score=0;for _ in pairs(matched) do score=score+1 end
                return {Part=p,Raw=raw,Char=char,Title=title,Count=count,Score=score,Names=names,SourceIndex=index,SourcePath=p:GetFullName()}
            end)
            if ok then state.candidates[#state.candidates+1]=result
            else scan.Rejected[#scan.Rejected+1]={Index=index,Reason=tostring(result)} end
        end
        if index%100==0 then task.wait() end
    end
    table.sort(state.candidates,function(a,b)
        if a.Score~=b.Score then return a.Score>b.Score end
        return a.SourceIndex<b.SourceIndex
    end)
    scan.Valid=#state.candidates;scan.Candidates={}
    for _,c in ipairs(state.candidates) do scan.Candidates[#scan.Candidates+1]={Title=c.Title,Char=c.Char,Count=c.Count,Names=c.Names,RuntimeNameMatches=c.Score,SourceIndex=c.SourceIndex} end
    showCandidate()
    if scan.Valid==0 then status("Полного Dict в доступных Character нет. Сохрани отчёт. Обычный Workshop LOAD мог не создать редактируемый блок.")
    else status("Найдено Character: "..scan.Valid..". Выбери нужный по названию. Совпадение названий навыков — подсказка, а не доказательство, что это загруженный Workshop-мувсет.") end
end
state.connections[#state.connections+1]=scanButton.MouseButton1Click:Connect(function()
    if state.scanning then return end
    state.scanning=true
    local ok,err=pcall(scanCharacters)
    state.scanning=false
    if not ok then state.lastError=tostring(err);status("Ошибка поиска: "..state.lastError) end
end)
state.connections[#state.connections+1]=nextCandidate.MouseButton1Click:Connect(function()
    if #state.candidates==0 then return end
    state.candidate=state.candidate%#state.candidates+1;showCandidate()
end)
state.connections[#state.connections+1]=exportCharacter.MouseButton1Click:Connect(function()
    if state.scanning then status("Дождись завершения поиска.");return end
    local ok,err=pcall(function()
        local c=assert(state.candidates[state.candidate],"Сначала найди и выбери Character")
        assert(c.Part.Parent==workspace:FindFirstChild("Logic") and c.Part:GetAttribute("Dict")==c.Raw and c.Part:GetAttribute("MoveName")==c.Char,"Блок изменился или исчез. Повтори поиск.")
        local module=assert(at(RS,"Modules","Base64"),"Modules.Base64 missing")
        local codec=require(module)
        assert(type(codec.to_base64)=="function" and type(codec.from_base64)=="function","Нужны штатные Base64.to_base64/from_base64")
        local code=codec.to_base64(c.Raw)
        assert(isCode(code) and codec.from_base64(code)==c.Raw,"Штатный кодек не прошёл проверку обратным чтением")
        local job=makeJob({Char=c.Char,Data=code},{title=c.Title,type="Moveset",SourcePath=c.SourcePath,RuntimeNameMatches=c.Score},"CharacterDict")
        state.last=job;state.part=1;showPart();state.pending[#state.pending+1]=job;flush()
    end)
    if not ok then state.lastError=tostring(err);status("Ошибка экспорта Character: "..state.lastError) end
end)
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
        local report={Format="ZeroJJSWorkshopExportReportV1",Version="0.2.0",PlaceId=game.PlaceId,PlaceVersion=game.PlaceVersion,
            Time=os.time(),Passive=true,OutgoingRequests=0,Events=state.events,Exports=state.exports,
            Pending=#state.pending,LastError=state.lastError,CodeReceived=state.last~=nil,CharacterScan=state.scan,
            Note="No incoming code does not mean no moveset. Normal DataLoad sends an ID; full data may stay on the server."}
        local name=freshName("zero_jjs_workshop_export_report_")..".json"
        exactWrite(name,Http:JSONEncode(report));status("Отчёт: "..name)
    end)
    if not ok then status("Ошибка сохранения отчёта: "..tostring(err)) end
end)
state.connections[#state.connections+1]=close.MouseButton1Click:Connect(function()
    if state.scanning then status("Дождись завершения поиска.");return end
    if state.saving or #state.pending>0 then status("Сначала повтори сохранение: в памяти есть несохранённый код.");return end
    state.close()
end)
