-- Short-lived observation of public Base64 codec table calls, JJS 9391468976.
-- Only reversible table wrappers: no remote requests, engine hooks or function hooks.
-- Cached direct function references and private/local codecs are outside coverage.
assert(game.PlaceId==9391468976,"zero: открой Jujutsu Shenanigans")
assert(type(readfile)=="function" and type(writefile)=="function","zero: нужны readfile/writefile")
local env=type(getgenv)=="function" and getgenv() or _G
assert(not(env.ZeroJJSBuilder and env.ZeroJJSBuilder.busy),"zero: сначала Stop в AutoBuilder")
assert(not env.ZeroJJSWorkshopExporter,"zero: закрой старую панель Workshop exporter перед записью")
if env.ZeroJJSCodecProbe then
    local old=env.ZeroJJSCodecProbe
    assert(not old.active and not(old.pending and not old.saved),"zero: сначала останови и сохрани прежнюю запись кодека")
    old.close()
end
local Http=game:GetService("HttpService")
local RS=game:GetService("ReplicatedStorage")
local player=assert(game:GetService("Players").LocalPlayer,"Client required")
local playerGui=assert(player:FindFirstChild("PlayerGui"),"PlayerGui missing")
local modules=assert(RS:FindFirstChild("Modules"),"Modules missing")
local codec=require(assert(modules:FindFirstChild("Base64"),"Modules.Base64 missing"))
assert(type(codec)=="table","Base64 module did not return a table")
local gui=Instance.new("ScreenGui");gui.Name="ZeroJJSCodecProbe";gui.ResetOnSpawn=false;gui.DisplayOrder=118
local panel=Instance.new("Frame");panel.Size=UDim2.fromOffset(480,285);panel.Position=UDim2.fromOffset(25,60)
panel.BackgroundColor3=Color3.fromRGB(20,23,30);panel.Parent=gui
local function widget(class,text,y,height)
    local w=Instance.new(class);w.Size=UDim2.fromOffset(452,height);w.Position=UDim2.fromOffset(14,y)
    w.BackgroundColor3=Color3.fromRGB(43,68,59);w.TextColor3=Color3.new(1,1,1)
    w.Font=Enum.Font.Gotham;w.TextSize=14;w.TextWrapped=true;w.Text=text;w.Parent=panel;return w
end
widget("TextLabel","zero | Запись кодека 0.1.0",10,30)
local startButton=widget("TextButton","1. Начать запись",50,36)
local stopButton=widget("TextButton","2. Остановить и сохранить",94,36)
local hint=widget("TextLabel","Нажми 1, загрузи один мувсет через Workshop. Когда загрузка завершится, нажми 2. Старый экспортёр должен быть закрыт.",140,90)
local closeButton=widget("TextButton","Закрыть",241,30)
gui.Parent=playerGui
local state={active=false,closed=false,ui={},calls={},entries={},errors={}}
env.ZeroJJSCodecProbe=state
local function status(text)
    if not state.closed then hint.Text=text end
    print("[zero codec] "..text)
end
local function stop()
    state.active=false
    for _,entry in ipairs(state.entries) do
        entry.Enabled=false
        if entry.Installed and not entry.Cleanup then
            if codec[entry.Name]==entry.Wrapper then
                local ok,err=pcall(function() codec[entry.Name]=entry.Original end)
                entry.Cleanup=ok and "restored" or "disabled-wrapper"
                if not ok then entry.CleanupError=tostring(err) end
            else entry.Cleanup="foreign-field-preserved" end
        end
    end
end
function state.close()
    stop();state.closed=true
    for _,c in ipairs(state.ui) do c:Disconnect() end
    gui:Destroy()
    if env.ZeroJJSCodecProbe==state then env.ZeroJJSCodecProbe=nil end
end
local function start()
    assert(not state.active,"Запись уже идёт")
    assert(not state.startedAt or state.saved,"Сначала сохрани предыдущую запись кнопкой 2")
    state.calls,state.entries,state.errors={},{},{}
    state.pending,state.saved=nil,nil;state.startedAt=os.time();state.finishedAt=nil
    local functions={}
    for name,fn in pairs(codec) do
        if type(name)=="string" and type(fn)=="function" then functions[#functions+1]={Name=name,Original=fn} end
    end
    table.sort(functions,function(a,b)return a.Name<b.Name end)
    state.active=true
    local installed=0
    for _,entry in ipairs(functions) do
        local original=entry.Original
        local function wrapper(...)
            if not state.active or not entry.Enabled then return original(...) end
            local args=table.pack(...)
            local record
            -- Collection failures must never suppress the actual codec call.
            local captured,err=pcall(function()
                record={Function=entry.Name,Time=os.clock(),Arguments=args,Status="started"}
                state.calls[#state.calls+1]=record
            end)
            if not captured then state.errors[#state.errors+1]=tostring(err) end
            -- Native errors propagate directly; nil/false/extra return values are preserved.
            local returned=table.pack(original(...))
            if record then record.Returns=returned;record.Status="returned" end
            return table.unpack(returned,1,returned.n)
        end
        entry.Wrapper=wrapper
        local ok,err=pcall(function() codec[entry.Name]=wrapper end)
        entry.Installed=ok and codec[entry.Name]==wrapper
        entry.Enabled=entry.Installed
        if entry.Installed then installed=installed+1 else entry.Error=tostring(err) end
        state.entries[#state.entries+1]=entry
    end
    state.installed=installed
    if installed==0 then status("Ни одна функция не подключена. Нажми 2 и пришли отчёт с причиной.")
    else status("Запись включена: функций "..installed..". Загрузи один мувсет обычным LOAD. После завершения загрузки нажми 2.") end
end
local function pack(value)
    local kind=typeof(value)
    if kind=="nil" then return {Type="nil"} end
    if kind=="boolean" then return {Type=kind,Value=value} end
    if kind=="number" then
        if value==value and math.abs(value)<math.huge then return {Type=kind,Value=value} end
        return {Type="nonfinite",Value=value~=value and "nan" or(value>0 and "inf" or "-inf")}
    end
    if kind=="string" then
        local ok,n=pcall(utf8.len,value)
        if ok and n then return {Type=kind,Bytes=#value,Text=value} end
        local bytes={};for i=1,#value do bytes[i]=string.byte(value,i) end
        return {Type="binary-string",Bytes=#value,Values=bytes}
    end
    return {Type=kind,Note="Non-string payload not traversed"}
end
local function tuple(values)
    if not values then return nil end
    local out={Count=values.n,Values={}}
    for i=1,values.n do out.Values[i]=pack(values[i]) end
    return out
end
local kinds={SKILL=true,SPECIAL=true,AWAKENING=true,MELEE=true,CHASE=true}
local function movesetJSON(raw)
    if type(raw)~="string" then return false end
    local ok,data=pcall(Http.JSONDecode,Http,raw)
    if not ok or type(data)~="table" then return false end
    local count=0
    for k,record in pairs(data) do
        if type(k)~="number" or k<1 or k%1~=0 or type(record)~="table" or not kinds[record.K_NAME] then return false end
        if record.DATA~=nil then
            if type(record.DATA)~="string" then return false end
            local good,decoded=pcall(Http.JSONDecode,Http,record.DATA)
            if not good or type(decoded)~="table" then return false end
        end
        count=count+1
    end
    return count>0 and count==#data
end
local function codeString(raw)
    return type(raw)=="string" and #raw>0 and #raw%4==0 and raw:match("^[A-Za-z0-9+/]*=?=?$")~=nil
end
local function exactWrite(name,raw)
    if type(isfile)=="function" and isfile(name) then assert(readfile(name)==raw,"Имя занято другим содержимым: "..name)
    else writefile(name,raw) end
    assert(readfile(name)==raw,"Проверка чтением не прошла: "..name)
end
local function save()
    assert(state.startedAt,"Сначала нажми 1")
    if state.saved then status("Уже сохранено: "..state.saved);return end
    stop()
    if not state.pending then
        state.finishedAt=os.time()
        local stem="zero_jjs_codec_trace_"..os.time().."_"..Http:GenerateGUID(false):gsub("-","")
        local report={Format="ZeroJJSCodecTraceV1",Version="0.1.0",PlaceId=game.PlaceId,PlaceVersion=game.PlaceVersion,
            StartedAt=state.startedAt,FinishedAt=state.finishedAt,Installed=state.installed,Functions={},Calls={},
            Errors=state.errors,IncompleteReturns=0,Movesets={},LimitsDisabled=true,OutgoingRequests=0,
            Coverage="Public fields of ReplicatedStorage.Modules.Base64 only; cached direct references and other codecs are not covered. No calls does not prove server-only processing."}
        for _,e in ipairs(state.entries) do
            report.Functions[#report.Functions+1]={Name=e.Name,Installed=e.Installed,Error=e.Error,Cleanup=e.Cleanup,CleanupError=e.CleanupError}
        end
        local files,seen={},{ }
        for i,r in ipairs(state.calls) do
            report.Calls[i]={Function=r.Function,Time=r.Time,Status=r.Status,Arguments=tuple(r.Arguments),Returns=tuple(r.Returns)}
            if r.Status~="returned" then report.IncompleteReturns=report.IncompleteReturns+1 end
            for _,where in ipairs({"Arguments","Returns"}) do
                local values=r[where]
                if values then for index=1,values.n do
                    local raw=values[index]
                    if type(raw)=="string" and not seen[raw] and movesetJSON(raw) then
                        seen[raw]=true
                        local number=#report.Movesets+1
                        local base=stem.."_moveset_"..number
                        local entry={Call=i,Side=where,ValueIndex=index,JSONFile=base..".json"}
                        files[#files+1]={Name=entry.JSONFile,Raw=raw}
                        local code
                        if r.Function=="from_base64" and where=="Returns" and codeString(r.Arguments[1]) then code=r.Arguments[1]
                        elseif r.Function=="to_base64" and where=="Arguments" and r.Returns and codeString(r.Returns[1]) then code=r.Returns[1] end
                        if code then entry.CodeFile=base.."_code.txt";files[#files+1]={Name=entry.CodeFile,Raw=code} end
                        report.Movesets[#report.Movesets+1]=entry
                    end
                end end
            end
        end
        local name=stem..".json"
        files[#files+1]={Name=name,Raw=Http:JSONEncode(report)}
        state.pending={Name=name,Files=files,NextFile=1,Calls=#report.Calls,Movesets=#report.Movesets}
    end
    for i=state.pending.NextFile,#state.pending.Files do
        local f=state.pending.Files[i];exactWrite(f.Name,f.Raw);state.pending.NextFile=i+1
    end
    state.saved=state.pending.Name
    status("Сохранено: "..state.saved..". Вызовов: "..state.pending.Calls..", полных JSON мувсета: "..state.pending.Movesets..". Пришли основной JSON.")
end
local function protected(fn)
    return function()
        if state.busy or state.closed then return end
        state.busy=true;local ok,err=pcall(fn);state.busy=false
        if not ok then status("Ошибка: "..tostring(err)..". Если запись начата, нажми 2 для сохранения.") end
    end
end
state.ui[#state.ui+1]=startButton.MouseButton1Click:Connect(protected(start))
state.ui[#state.ui+1]=stopButton.MouseButton1Click:Connect(protected(save))
state.ui[#state.ui+1]=closeButton.MouseButton1Click:Connect(protected(function()
    if state.startedAt and not state.saved then save() end
    state.close()
end))
