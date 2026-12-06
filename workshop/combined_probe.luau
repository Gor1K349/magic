-- Client-only GC table snapshots + direct codec function observation.
-- getgc/hookfunction/clonefunction/newcclosure are executor extensions, checked at runtime.
-- No outgoing requests or remote callback replacements. No arbitrary code is executed from memory.
assert(game.PlaceId==9391468976,"zero: открой Jujutsu Shenanigans")
assert(type(readfile)=="function" and type(writefile)=="function","zero: нужны readfile/writefile")
local env=type(getgenv)=="function" and getgenv() or _G
assert(not(env.ZeroJJSBuilder and env.ZeroJJSBuilder.busy),"zero: сначала Stop в AutoBuilder")
assert(not env.ZeroJJSWorkshopExporter,"zero: закрой Workshop exporter")
assert(not(env.ZeroJJSCodecProbe and env.ZeroJJSCodecProbe.active),"zero: останови старую запись кодека")
assert(not(env.ZeroJJSIncomingProbe and env.ZeroJJSIncomingProbe.active),"zero: останови запись входящих событий")
if env.ZeroJJSCombinedProbe then
    local old=env.ZeroJJSCombinedProbe
    assert(not old.busy and not old.active and not(old.startedAt and not old.saved),"zero: сохрани прежнюю запись")
    assert(not old.needsReconnect,"zero: после ошибки восстановления перехвата переподключись к игре")
    old.close()
end
local Http=game:GetService("HttpService")
local RS=game:GetService("ReplicatedStorage")
local player=assert(game:GetService("Players").LocalPlayer,"Client required")
local playerGui=assert(player:FindFirstChild("PlayerGui"),"PlayerGui missing")
local modules=assert(RS:FindFirstChild("Modules"),"Modules missing")
local codec=require(assert(modules:FindFirstChild("Base64"),"Modules.Base64 missing"))
assert(type(codec)=="table","Base64 did not return a table")
local gui=Instance.new("ScreenGui");gui.Name="ZeroJJSCombinedProbe";gui.ResetOnSpawn=false;gui.DisplayOrder=120
local panel=Instance.new("Frame");panel.Size=UDim2.fromOffset(490,310);panel.Position=UDim2.fromOffset(25,60)
panel.BackgroundColor3=Color3.fromRGB(20,23,30);panel.Parent=gui
local function widget(class,text,y,height)
    local w=Instance.new(class);w.Size=UDim2.fromOffset(462,height);w.Position=UDim2.fromOffset(14,y)
    w.BackgroundColor3=Color3.fromRGB(43,68,59);w.TextColor3=Color3.new(1,1,1)
    w.Font=Enum.Font.Gotham;w.TextSize=14;w.TextWrapped=true;w.Text=text;w.Parent=panel;return w
end
widget("TextLabel","zero | Память + функции кодека 0.1.0",10,30)
local startButton=widget("TextButton","1. Подготовить и начать",50,36)
local stopButton=widget("TextButton","2. Остановить и сохранить",94,36)
local hint=widget("TextLabel","Нажми 1 и дождись «ГОТОВО». Затем загрузи один мувсет кнопкой Workshop LOAD и нажми 2. Build Mode не нужен.",140,115)
local closeButton=widget("TextButton","Закрыть",267,30)
gui.Parent=playerGui
local state={active=false,closed=false,entries={},calls={},ui={},owned=setmetatable({},{__mode="k"}),needsReconnect=false}
env.ZeroJJSCombinedProbe=state
local function own(t) state.owned[t]=true;return t end
own(state);own(state.owned)
local function status(text)
    if not state.closed then hint.Text=text end
    print("[zero combined] "..text)
end
local function scalar(value)
    local kind=typeof(value)
    if kind=="string" then return own({Type=kind,RawString=value}) end
    if kind=="buffer" and type(buffer)=="table" and type(buffer.tostring)=="function" then return own({Type=kind,RawString=buffer.tostring(value)}) end
    if kind=="nil" then return own({Type="nil"}) end
    if kind=="boolean" then return value end
    if kind=="number" then
        if value==value and math.abs(value)<math.huge then return value end
        return own({Type="nonfinite",Value=value~=value and "nan" or(value>0 and "inf" or "-inf")})
    end
    return own({Type=kind,Note="Only strings/scalars copied from calls; tables are examined separately by GC scan"})
end
local function tuple(values)
    local out=own({Count=values.n,Values=own({})})
    for i=1,values.n do out.Values[i]=scalar(values[i]) end
    return out
end
local function characterInfo()
    local c=player.Character
    local out=own({Present=c~=nil,Skills=own({})})
    if c then
        out.Moveset=scalar(c:GetAttribute("Moveset"))
        local moveset=c:FindFirstChild("Moveset")
        if moveset then for _,p in ipairs(moveset:GetChildren()) do
            out.Skills[#out.Skills+1]=own({Name=scalar(p.Name),Tag=scalar(p:GetAttribute("Tag")),Key=scalar(p:GetAttribute("Key"))})
        end end
    end
    return out
end
local kinds={SKILL=true,SPECIAL=true,AWAKENING=true,MELEE=true,CHASE=true}
local function shape(t)
    local char,data=rawget(t,"Char"),rawget(t,"Data")
    if type(char)=="string" and (type(data)=="string" or type(data)=="table") then return "CharDataEnvelope" end
    if type(rawget(t,"Line"))=="table" and type(rawget(t,"Req"))=="table" then return "SkillDefinition" end
    if kinds[rawget(t,"K_NAME")] and type(rawget(t,"NAME"))=="string" and rawget(t,"DATA")~=nil then return "CharacterEntry" end
    local first=rawget(t,1)
    if type(first)~="table" or not kinds[rawget(first,"K_NAME")] or type(rawget(first,"NAME"))~="string" then return nil end
    local count,max=0,0
    for k,v in next,t do
        if type(k)~="number" or k%1~=0 or k<1 or type(v)~="table" or not kinds[rawget(v,"K_NAME")] or type(rawget(v,"NAME"))~="string" then return nil end
        count=count+1;max=math.max(max,k)
    end
    if count>0 and count==max then return "CharacterArray" end
end
-- Refuse values the JSON codec could silently discard. This does not parse or execute DATA.
local function jsonSafe(root)
    local active,done=own({}),own({})
    local stack=own({own({Value=root})})
    while #stack>0 do
        local frame=table.remove(stack);local value=frame.Value;local kind=type(value)
        if frame.Exit then active[value]=nil;done[value]=true
        elseif kind=="table" then
            assert(not active[value],"cyclic table")
            if not done[value] then
                active[value]=true;stack[#stack+1]=own({Value=value,Exit=true})
                local strings,numbers,max=0,0,0
                for key,child in next,value do
                    if type(key)=="string" then strings=strings+1
                    else assert(type(key)=="number" and key%1==0 and key>=1,"non-JSON key");numbers=numbers+1;max=math.max(max,key) end
                    stack[#stack+1]=own({Value=child})
                end
                assert(strings==0 or numbers==0,"mixed array/object keys")
                assert(numbers==0 or max==numbers,"sparse array")
            end
        elseif kind=="number" then assert(value==value and math.abs(value)<math.huge,"nonfinite number")
        else assert(kind=="nil" or kind=="boolean" or kind=="string","non-JSON value: "..kind) end
    end
end
local function stringShape(value)
    if value:sub(1,5)=="KLUv/" then return "ZstdBase64PrefixUnvalidated" end
    local first=value:match("^%s*(.)")
    if first=="[" and value:find('"K_NAME"',1,true) and value:find('"DATA"',1,true) then return "CharacterJSONTextUnvalidated" end
    if first=="{" and value:find('"Line"',1,true) and value:find('"Req"',1,true) then return "SkillJSONTextUnvalidated" end
end
local function scanMemory(phase)
    local result=own({Phase=phase,Available=false,Tables=0,Values=0,Rejected=0,Errors=own({}),Matches=own({})})
    if type(getgc)~="function" then result.Error="getgc unavailable";return result end
    local ok,objects=pcall(getgc,true)
    if not ok or type(objects)~="table" then result.Error=tostring(objects);return result end
    own(objects);result.Available=true
    local seenStrings=own({})
    for _,object in next,objects do
        if type(object)=="table" and not state.owned[object] then
            result.Tables=result.Tables+1
            local good,err=pcall(function()
                local schema=shape(object)
                if schema then
                    if not state.tableIds[object] then state.nextTableId=state.nextTableId+1;state.tableIds[object]=state.nextTableId end
                    local valid,raw=pcall(function()jsonSafe(object);return Http:JSONEncode(object)end)
                    if valid and type(raw)=="string" then
                        result.Matches[#result.Matches+1]=own({Id="table:"..state.tableIds[object],Origin="LuaTable",Schema=schema,Payload=scalar(raw)})
                    else result.Rejected=result.Rejected+1 end
                end
                for key,value in next,object do
                    result.Values=result.Values+1
                    if type(value)=="string" and not seenStrings[value] then
                        local match=stringShape(value)
                        if match then
                            seenStrings[value]=true
                            if not state.stringIds[value] then state.nextStringId=state.nextStringId+1;state.stringIds[value]=state.nextStringId end
                            local keyText=type(key)=="string" and key or(type(key)=="number" and tostring(key) or type(key))
                            result.Matches[#result.Matches+1]=own({Id="string:"..state.stringIds[value],Origin="TableStringField",Schema=match,Key=scalar(keyText),Payload=scalar(value)})
                        end
                    end
                end
            end)
            if not good then result.Errors[#result.Errors+1]=tostring(err) end
            if result.Tables%300==0 then
                status("Снимок "..phase..": таблиц "..result.Tables..", совпадений "..#result.Matches..". Дождись готовности.")
                task.wait()
            end
        end
    end
    return result
end
local function wrapperType(fn)
    if type(newcclosure)=="function" then local ok,value=pcall(newcclosure,fn);if ok and type(value)=="function" then return value,"newcclosure" end end
    return fn,"LuaClosure"
end
local function hookSelfTest()
    local out=own({Available=type(hookfunction)=="function" and type(clonefunction)=="function",Passed=false})
    if not out.Available then out.Error="hookfunction and clonefunction are required";return out end
    local marker,errMarker,a,b,c={},{},{},{},{}
    local implementation=function(x,y,z)
        if x==errMarker then error(errMarker,0) end
        return marker,x,nil,false,y,z,a,b,c
    end
    local guard1,guard2,guard3,guard4={},{},{},{}
    local function target(...)
        if not(guard1 and guard2 and guard3 and guard4) then error("invalid test") end
        return implementation(...)
    end
    local alias=target
    local previous,hits
    local ok,err=pcall(function()
        previous=clonefunction(target)
        assert(type(previous)=="function" and previous~=target,"clonefunction returned an invalid clone")
        local wrapper=wrapperType(function(...) hits=hits+1;return previous(...) end)
        hits=0
        local returned=hookfunction(target,wrapper)
        assert(type(returned)=="function" and returned~=target,"hookfunction returned an invalid previous function")
        previous=returned
        local values=table.pack(alias("arg",nil,false))
        assert(hits==1 and values.n==9 and values[1]==marker and values[2]=="arg" and values[3]==nil and values[4]==false and values[5]==nil and values[6]==false and values[7]==a and values[8]==b and values[9]==c,"cached alias or returns were not preserved")
        local good,value=pcall(alias,errMarker)
        assert(not good and value==errMarker,"native error identity was not preserved")
    end)
    local restored,restoreError=false,nil
    if type(previous)=="function" then
        restored,restoreError=pcall(function()
            hookfunction(target,previous)
            local before=hits
            assert(alias("arg",nil,false)==marker and hits==before,"restoration self-test failed")
        end)
    end
    out.Passed=ok and restored;out.CachedAliasVerified=ok;out.RestoreVerified=restored
    if not ok then out.Error=tostring(err) end
    if not restored then out.RestoreError=tostring(restoreError) end
    return out
end
local function stopHooks()
    state.active=false
    for _,entry in ipairs(state.entries) do
        entry.Enabled=false
        if entry.Attempted and not entry.Cleanup then
            local ok,err=pcall(hookfunction,entry.Target,entry.Previous)
            entry.Cleanup=ok and "restore-call-succeeded" or "disabled-pass-through"
            if not ok then entry.CleanupError=tostring(err);state.needsReconnect=true end
        end
    end
end
function state.close()
    stopHooks();state.closed=true
    for _,c in ipairs(state.ui) do c:Disconnect() end
    gui:Destroy()
    if not state.needsReconnect and env.ZeroJJSCombinedProbe==state then env.ZeroJJSCombinedProbe=nil end
end
local function installHooks()
    state.hookTest=hookSelfTest();state.installed=0
    if not state.hookTest.Passed then return end
    local unique=own({})
    for name,target in pairs(codec) do if type(name)=="string" and type(target)=="function" then
        local entry=unique[target]
        if entry then entry.Names[#entry.Names+1]=name
        else
            entry=own({Names=own({name}),Target=target,Enabled=false})
            unique[target]=entry;state.entries[#state.entries+1]=entry
        end
    end end
    for _,entry in ipairs(state.entries) do
        local ok,err=pcall(function()
            entry.Previous=clonefunction(entry.Target)
            assert(type(entry.Previous)=="function" and entry.Previous~=entry.Target,"invalid clone")
            local wrapper,mode=wrapperType(function(...)
                if not state.active or not entry.Enabled then return entry.Previous(...) end
                local args=own(table.pack(...))
                local record
                local captured,issue=pcall(function()
                    record=own({Names=entry.Names,TimeOffset=os.clock()-state.recordClock,Arguments=tuple(args),Status="started"})
                    state.calls[#state.calls+1]=record
                end)
                if not captured then state.captureErrors[#state.captureErrors+1]=tostring(issue) end
                local returned=own(table.pack(entry.Previous(...)))
                if record then
                    local good,value=pcall(tuple,returned)
                    if good then record.Returns=value;record.Status="returned" else state.captureErrors[#state.captureErrors+1]=tostring(value) end
                end
                return table.unpack(returned,1,returned.n)
            end)
            entry.WrapperMode=mode;entry.Attempted=true
            local previous=hookfunction(entry.Target,wrapper)
            assert(type(previous)=="function" and previous~=entry.Target,"invalid hookfunction return")
            entry.Previous=previous;entry.Enabled=true;entry.Installed=true;state.installed=state.installed+1
        end)
        if not ok then entry.Error=tostring(err) end
    end
end
local function start()
    if state.active then status("Запись уже идёт. После LOAD нажми 2.");return end
    assert(not state.needsReconnect,"Переподключись к игре после ошибки восстановления перехвата")
    assert(not state.startedAt or state.saved,"Сначала сохрани прошлую запись кнопкой 2")
    state.calls=own({});state.entries=own({});state.captureErrors=own({})
    state.tableIds=own(setmetatable({},{__mode="k"}));state.stringIds=own({});state.nextTableId=0;state.nextStringId=0
    state.startedAt=os.time();state.recordClock=os.clock();state.saved=nil;state.pending=nil;state.after=nil;state.afterInfo=nil;state.finishedAt=nil
    status("Подготовка снимка ДО. Пока не загружай мувсет.")
    state.before=scanMemory("ДО");state.beforeInfo=characterInfo()
    installHooks()
    state.recordClock=os.clock();state.active=true
    if not state.before.Available and state.installed==0 then status("Обе проверки недоступны в этом запуске. Не повторяй LOAD: нажми 2 и пришли отчёт с причинами.")
    else status("ГОТОВО. Снимок ДО: "..#state.before.Matches.." совпадений; перехватов: "..state.installed..". Теперь загрузи один мувсет обычным LOAD и нажми 2.") end
end
local function finalise(root)
    local stack,seen=own({root}),own({})
    while #stack>0 do
        local item=table.remove(stack)
        if type(item)=="table" and not seen[item] then
            seen[item]=true
            if item.RawString~=nil then
                local raw=item.RawString;item.RawString=nil;item.ByteLength=#raw
                local ok,n=pcall(utf8.len,raw)
                if ok and n then item.Text=raw
                else item.Bytes=own({});for i=1,#raw do item.Bytes[i]=string.byte(raw,i) end end
            end
            for _,v in next,item do if type(v)=="table" then stack[#stack+1]=v end end
        end
    end
end
local function save()
    assert(state.startedAt,"Сначала нажми 1")
    if state.saved then status("Уже сохранено: "..state.saved);return end
    stopHooks()
    if not state.pending then
        if not state.finishedAt then state.finishedAt=os.time();state.duration=os.clock()-state.recordClock end
        if not state.after then status("Запись остановлена. Снимок ПОСЛЕ...");state.after=scanMemory("ПОСЛЕ");state.afterInfo=characterInfo() end
        local baseline=own({})
        for _,row in ipairs(state.before.Matches) do baseline[row.Id]=row end
        for _,row in ipairs(state.after.Matches) do
            local old=baseline[row.Id]
            if not row.Change then row.Change=not old and "new" or(old.Payload.RawString==row.Payload.RawString and "same-bytes" or "JSON-bytes-changed") end
        end
        local functions=own({})
        for _,e in ipairs(state.entries) do functions[#functions+1]=own({Names=e.Names,Installed=e.Installed==true,Error=e.Error,WrapperMode=e.WrapperMode,Cleanup=e.Cleanup,CleanupError=e.CleanupError}) end
        local report=own({Format="ZeroJJSCombinedTraceV1",Version="0.1.0",PlaceId=game.PlaceId,PlaceVersion=game.PlaceVersion,
            StartedAt=state.startedAt,FinishedAt=state.finishedAt,Duration=state.duration,OutgoingRequests=0,LimitsDisabled=true,
            MemoryBefore=state.before,MemoryAfter=state.after,CharacterBefore=state.beforeInfo,CharacterAfter=state.afterInfo,
            FunctionSelfTest=state.hookTest,DirectHooksInstalled=state.installed,Functions=functions,Calls=state.calls,CaptureErrors=state.captureErrors,
            NeedsReconnect=state.needsReconnect,
            BothChecksAvailable=state.before.Available and state.after.Available and state.installed>0,
            Coverage="GC-visible tables/string fields with moveset-like schemas; direct hooks on this Base64 module's functions. Other VMs/modules and server state are not covered. Matches are candidates, not proof of loaded Workshop source. JSON byte changes may only reflect key order."})
        finalise(report)
        local name="zero_jjs_combined_trace_"..os.time().."_"..Http:GenerateGUID(false):gsub("-","")..".json"
        state.pending=own({Name=name,Raw=Http:JSONEncode(report),Matches=#state.after.Matches,Calls=#state.calls})
    end
    local pending=state.pending
    if type(isfile)=="function" and isfile(pending.Name) then assert(readfile(pending.Name)==pending.Raw,"Имя занято другим содержимым") else writefile(pending.Name,pending.Raw) end
    assert(readfile(pending.Name)==pending.Raw,"Проверка чтением не прошла; повтори кнопку 2")
    state.saved=pending.Name
    status("Сохранено: "..state.saved..". Совпадений в памяти: "..pending.Matches..", вызовов: "..pending.Calls..(state.needsReconnect and ". Восстановление перехвата не удалось: переподключись к игре." or ". Пришли этот JSON."))
    -- A disabled fallback hook must not retain the large saved snapshots through state.
    state.calls=own({});state.before=nil;state.after=nil;state.beforeInfo=nil;state.afterInfo=nil;state.stringIds=own({});state.pending=nil
end
local function protected(fn)
    return function()
        if state.busy or state.closed then return end
        state.busy=true;local ok,err=pcall(fn);state.busy=false
        if not ok then stopHooks();status("Ошибка: "..tostring(err)..". Если запись начата, нажми 2.") end
    end
end
state.ui[#state.ui+1]=startButton.MouseButton1Click:Connect(protected(start))
state.ui[#state.ui+1]=stopButton.MouseButton1Click:Connect(protected(save))
state.ui[#state.ui+1]=closeButton.MouseButton1Click:Connect(protected(function()
    if state.startedAt and not state.saved then save() end
    state.close()
end))
