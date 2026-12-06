-- Labelled Workshop reconstruction. Partial client observations, never original server logic.
assert(game.PlaceId==9391468976,"zero: открой Jujutsu Shenanigans")
assert(type(readfile)=="function" and type(writefile)=="function","zero: нужны readfile/writefile")
local env=type(getgenv)=="function" and getgenv() or _G
assert(not(env.ZeroJJSBuilder and env.ZeroJJSBuilder.busy),"zero: сначала Stop в AutoBuilder")
for _,name in ipairs({"ZeroJJSIncomingProbe","ZeroJJSCodecProbe","ZeroJJSCombinedProbe"}) do
    assert(not(env[name] and env[name].active),"zero: сначала останови "..name)
end
if env.ZeroJJSSessionRecorder then
    assert(env.ZeroJJSSessionRecorder.closed and not env.ZeroJJSSessionRecorder.needsReconnect,"zero: закрой прежний рекордер; при ошибке восстановления переподключись")
end
local Core=assert(loadstring(game:HttpGet("https://raw.githubusercontent.com/Gor1K349/magic/main/workshop/recording_core.luau")))()
local Http=game:GetService("HttpService")
local RS=game:GetService("ReplicatedStorage")
local player=assert(game:GetService("Players").LocalPlayer)
local function at(root,...)
    for _,name in ipairs({...}) do root=root and root:FindFirstChild(name) end;return root
end
local codec=require(assert(at(RS,"Modules","Base64"),"Base64 missing"))
assert(type(codec.to_base64)=="function" and type(codec.from_base64)=="function","Native codec unavailable")
local state={takes={},discarded={},connections={},hooks={},ui={},active=false,closed=false,chunk=1}
env.ZeroJJSSessionRecorder=state
local gui=Instance.new("ScreenGui");gui.Name="ZeroJJSSessionRecorder";gui.ResetOnSpawn=false;gui.DisplayOrder=121
local panel=Instance.new("Frame");panel.Size=UDim2.fromOffset(570,585);panel.Position=UDim2.fromOffset(20,20)
panel.BackgroundColor3=Color3.fromRGB(20,23,30);panel.Parent=gui
local function widget(class,text,x,y,w,h)
    local o=Instance.new(class);o.Size=UDim2.fromOffset(w,h);o.Position=UDim2.fromOffset(x,y)
    o.BackgroundColor3=Color3.fromRGB(43,68,59);o.TextColor3=Color3.new(1,1,1)
    o.Font=Enum.Font.Gotham;o.TextSize=14;o.TextWrapped=true;o.Text=text;o.Parent=panel
    if class=="TextBox" then o.ClearTextOnFocus=false end
    return o
end
widget("TextLabel","zero | Запись по слотам 0.3 — частичная реконструкция",10,8,550,30)
local phaseButton=widget("TextButton","Фаза: обычная",10,45,270,32)
local kindButton=widget("TextButton","Тип: навык",290,45,270,32)
widget("TextLabel","Номер слота",10,82,110,24)
local keyInput=widget("TextBox","1",125,82,55,28)
widget("TextLabel","Кулдаун (сек)",190,82,120,24)
local cdInput=widget("TextBox","0",315,82,60,28)
widget("TextLabel","Авейк (сек)",380,82,110,24)
local durationInput=widget("TextBox","60",495,82,65,28)
widget("TextLabel","Название",10,118,110,28)
local nameInput=widget("TextBox","",125,118,435,28)
nameInput.PlaceholderText="Имя навыка; иначе тип + номер"
local startButton=widget("TextButton","1. Записать выбранный слот",10,157,270,36)
local stopButton=widget("TextButton","2. Закончить дубль",290,157,270,36)
local counter=widget("TextLabel","Дублей: 0",10,201,550,27)
local hint=widget("TextLabel","Выбери слот → Записать → используй ОДНО действие → Закончить. Для появления выбери тип «Спавн» до Workshop LOAD. Урон и скрытая логика не восстанавливаются.",10,235,550,105)
local saveButton=widget("TextButton","3. Сохранить сеанс / отчёт",10,348,270,36)
local exportButton=widget("TextButton","4. Собрать код SkillBuilder",290,348,270,36)
local copyButton=widget("TextButton","Копировать часть кода",10,392,270,36)
local nextButton=widget("TextButton","Следующая часть",290,392,270,36)
local undoButton=widget("TextButton","Отложить последний дубль",10,436,270,36)
local restoreButton=widget("TextButton","Вернуть отложенный дубль",290,436,270,36)
local codeLabel=widget("TextLabel","Код ещё не собран. Все старые дубли сохраняются в отчёте.",10,480,550,40)
local closeButton=widget("TextButton","Закрыть (сначала сохрани сеанс)",10,532,550,36)
gui.Parent=assert(player:FindFirstChild("PlayerGui"),"PlayerGui missing")
local phases={"BASE","AWAKE","BOTH"};local phaseNames={"обычная","авейк","обе"};local phaseIndex=1
local kinds={"SKILL","SPECIAL","AWAKENING","SPAWN","MELEE","CHASE"}
local kindNames={"навык","R / Special","активация авейка","Спавн","M1","рывок"};local kindIndex=1
local function status(text) if not state.closed then hint.Text=text end;print("[zero recorder] "..text) end
local function issue(take,reason)
    take.Issues[reason]=(take.Issues[reason] or 0)+1
end
local function invalidate()
    state.code=nil;state.output=nil;state.report=nil;state.chunk=1;state.saved=false
    codeLabel.Text="Код нужно собрать заново; дублей: "..#state.takes
end
local function snapshot(root)
    local seen={};local nextId=0
    local function pack(v)
        local kind=typeof(v)
        if kind=="nil" or kind=="boolean" then return v end
        if kind=="number" then
            if v==v and math.abs(v)<math.huge then return v end
            return {Type="nonfinite-number",Value=tostring(v)}
        end
        if kind=="string" then
            local ok,n=pcall(utf8.len,v)
            if ok and n then return v end
            local bytes={};for i=1,#v do bytes[i]=string.byte(v,i) end
            return {Type="binary-string",Bytes=bytes}
        end
        if kind=="table" then
            if seen[v] then return {Type="reference",Id=seen[v]} end
            nextId=nextId+1;seen[v]=nextId
            local out={Type="table",Id=nextId,Entries={}}
            for k,value in next,v do out.Entries[#out.Entries+1]={Key=pack(k),Value=pack(value)} end
            return out
        end
        if kind=="Instance" then return {Type=kind,Class=v.ClassName,Path=v:GetFullName(),Name=v.Name} end
        if kind=="Vector3" then return {Type=kind,Values={v.X,v.Y,v.Z}} end
        if kind=="CFrame" then return {Type=kind,Values={v:GetComponents()}} end
        if kind=="Color3" then return {Type=kind,Values={v.R,v.G,v.B}} end
        if kind=="buffer" and type(buffer)=="table" and type(buffer.tostring)=="function" then return {Type=kind,Data=pack(buffer.tostring(v))} end
        return {Type=kind,Value=tostring(v)}
    end
    return pack(root)
end
local function target(actor,data)
    if actor==nil then return nil end
    if actor==player.Character then return "character" end
    if typeof(actor)=="Instance" and actor:GetFullName()=="Workspace.Bullets.Custom" and type(data)=="table" then
        local done=data.DONE_FOR
        if type(done)=="table" and (done[player.Character] or done["<Instance> ("..player.Name..")"]) then return "projectile-heuristic" end
    end
end
local function observed(take) local now=os.clock()-take.Clock;take.Origin=take.Origin or now;return now end
local function capture(kind,actor,data,effect,channel,context)
    local take=state.current
    if not state.active or not take then return end
    local association=target(actor,data)
    if not association then return end
    local time=observed(take)
    take.Counts[kind]=(take.Counts[kind] or 0)+1
    if time-(take.LastCounter or -1)>0.2 then
        counter.Text="Запись: "..take.Meta.Name.." · пакетов/вызовов: "..(#take.Raw+1).." · команд: "..#take.Rows
        take.LastCounter=time
    end
    take.Raw[#take.Raw+1]={Time=time,Kind=kind,Effect=effect,Channel=channel,Association=association,Arguments=snapshot(context or {actor,data})}
    if kind=="FX" then
        if not state.fxDecoder then return end
        local decoded,reason=Core.decodeFX(data,state.fxDecoder.Schema,state.fxDecoder.Effects)
        if not decoded then issue(take,reason);return end
        data=decoded;kind="VISUAL";effect=decoded.EFFECT
        take.Counts.VISUAL=(take.Counts.VISUAL or 0)+1
    end
    if association~="character" then issue(take,"Снаряд сохранён, но его движение и контекст не восстановлены");return end
    if kind=="LOOK" and context and context[3]~=nil and context[3]~=player.Character then
        issue(take,"LOOK: внешняя цель сохранена, но её выбор не восстановлен");return
    end
    local node,reason,rewrite=Core.node(kind,data,effect,true)
    if node then
        take.Rows[#take.Rows+1]={Time=time,Order=#take.Raw,Node=node}
        if kind=="VISUAL" then take.Counts.DecodedFX=(take.Counts.DecodedFX or 0)+1 end
        if rewrite then issue(take,rewrite) end
    else issue(take,reason) end
end
local function safelyCapture(...)
    local ok,err=pcall(capture,...)
    if not ok and state.current then issue(state.current,"Ошибка захвата: "..tostring(err)) end
end
local function closure(fn)
    if type(newcclosure)=="function" then local ok,value=pcall(newcclosure,fn);if ok then return value end end
    return fn
end
local function hookSelfTest()
    if type(hookfunction)~="function" or type(clonefunction)~="function" then return {Passed=false,Error="hookfunction/clonefunction недоступны"} end
    local marker,errMarker={},{ }
    local implementation=function(x) if x==errMarker then error(errMarker,0) end;return marker,nil,false,x end
    local g1,g2,g3,g4={},{},{},{}
    local function targetFn(...) assert(g1 and g2 and g3 and g4);return implementation(...) end
    local alias=targetFn;local previous,hits;hits=0
    local ok,err=pcall(function()
        previous=clonefunction(targetFn);assert(type(previous)=="function" and previous~=targetFn)
        local old=hookfunction(targetFn,closure(function(...) hits=hits+1;return previous(...) end))
        assert(type(old)=="function" and old~=targetFn);previous=old
        local out=table.pack(alias("test"))
        assert(hits==1 and out.n==4 and out[1]==marker and out[2]==nil and out[3]==false and out[4]=="test")
        local good,value=pcall(alias,errMarker);assert(not good and value==errMarker)
    end)
    local restored,restoreError=pcall(function()
        assert(type(previous)=="function");hookfunction(targetFn,previous)
        local before=hits;assert(alias("test")==marker and hits==before)
    end)
    return {Passed=ok and restored,Error=not ok and tostring(err) or nil,RestoreError=not restored and tostring(restoreError) or nil}
end
local function restoreHooks()
    for _,entry in ipairs(state.hooks) do
        entry.Enabled=false
        if entry.Attempted and not entry.Cleanup then
            local ok,err=pcall(hookfunction,entry.Target,entry.Previous)
            entry.Cleanup=ok and "restore-call-succeeded" or "disabled-pass-through"
            if not ok then entry.Error=tostring(err);state.needsReconnect=true end
        end
    end
end
local function installHooks(take)
    take.HookSelfTest=hookSelfTest()
    if take.HookSelfTest.RestoreError then state.needsReconnect=true end
    if not take.HookSelfTest.Passed then issue(take,"BuilderFX: перехват не прошёл проверку");return end
    local ok,fx=pcall(function() return require(assert(at(RS,"Modules","BuilderFX"),"BuilderFX missing")) end)
    if not ok or type(fx)~="table" then issue(take,"BuilderFX недоступен: "..tostring(fx));return end
    local unique={}
    for name,fn in pairs(fx) do if type(name)=="string" and type(fn)=="function" then
        if unique[fn] then unique[fn].Names[#unique[fn].Names+1]=name
        else local entry={Target=fn,Names={name}};unique[fn]=entry;state.hooks[#state.hooks+1]=entry end
    end end
    local depths=setmetatable({},{__mode="k"})
    for _,entry in ipairs(state.hooks) do
        local good,err=pcall(function()
            entry.Previous=clonefunction(entry.Target)
            assert(type(entry.Previous)=="function" and entry.Previous~=entry.Target,"Invalid clone")
            local wrapper=closure(function(...)
                if not state.active or not entry.Enabled then return entry.Previous(...) end
                entry.Calls=(entry.Calls or 0)+1
                local thread=coroutine.running();local depth=depths[thread] or 0
                local actor,data=...
                if depth==0 then
                    local effect=type(data)=="table" and data.EFFECT or nil
                    local matches=false;for _,name in ipairs(entry.Names) do if effect==name then matches=true end end
                    if not matches then effect=#entry.Names==1 and entry.Names[1] or nil end
                    safelyCapture("VISUAL",actor,data,effect,"BuilderFX")
                end
                depths[thread]=depth+1
                local returned=table.pack(pcall(entry.Previous,...));depths[thread]=depth
                if not returned[1] then error(returned[2],0) end
                return table.unpack(returned,2,returned.n)
            end)
            entry.Attempted=true
            local previous=hookfunction(entry.Target,wrapper)
            assert(type(previous)=="function" and previous~=entry.Target,"Invalid previous function")
            entry.Previous=previous;entry.Enabled=true
        end)
        if not good then entry.Error=tostring(err);issue(take,"BuilderFX: ошибка установки "..tostring(err)) end
    end
end
local function listen(signal,fn) state.connections[#state.connections+1]=signal:Connect(fn) end
local function stopConnections()
    for _,connection in ipairs(state.connections) do connection:Disconnect() end;state.connections={}
end
local function hookSummary()
    local out={};for _,entry in ipairs(state.hooks) do out[#out+1]={Names=entry.Names,Attempted=entry.Attempted or false,Calls=entry.Calls or 0,Cleanup=entry.Cleanup,Error=entry.Error} end;return out
end
local function selectFXDecoder(take)
    state.fxDecoder=nil
    local ok,decoder=pcall(function()
        local defaults=require(assert(at(RS,"Modules","SkillDefault"),"SkillDefault missing"))
        local schema,reason=Core.fxSchema(defaults.LineItems and defaults.LineItems.VISUAL)
        assert(schema,reason)
        local fx=require(assert(at(RS,"Modules","BuilderFX"),"BuilderFX missing"))
        local effects={};for name,fn in pairs(fx) do if type(name)=="string" and type(fn)=="function" then effects[name]=true end end
        assert(next(effects),"BuilderFX functions missing")
        return {Schema=schema,Effects=effects}
    end)
    if ok then
        state.fxDecoder=decoder;take.FXMode="native-packed"
        take.FXSchema=decoder.Schema;take.HookSelfTest={Skipped=true,Reason="Native packed decoder; no function hooks"}
    else
        take.FXMode="legacy-hooks";take.FXDecoderError=tostring(decoder)
        installHooks(take)
    end
end
local function animationCatalog(take)
    local byId={}
    local info={Available=false,Entries=0,ReadErrors=0};take.AnimationCatalog=info
    local function assetId(value)
        if type(value)~="string" then return nil end
        return value:match("^rbxassetid://(%d+)$") or value:match("[?&]id=(%d+)") or value:match("^(%d+)$")
    end
    local ok,data=pcall(function() return require(assert(at(RS,"Modules","ListData"),"ListData missing")) end)
    if not ok or type(data)~="table" or type(data.AnimList)~="table" then return byId,assetId end
    info.Available=true
    -- The native Builder resolves ANIM_USE as AnimList[category][index].
    for category,group in pairs(data.AnimList) do
        if type(category)=="number" and category%1==0 and category>0 and type(group)=="table" then
            for index,animation in ipairs(group) do
                local good,id=pcall(function() return assetId(animation.AnimationId) end)
                if good and id then
                    byId[id]=byId[id] or {};byId[id][#byId[id]+1]={category,index};info.Entries=info.Entries+1
                elseif not good then info.ReadErrors=info.ReadErrors+1 end
            end
        end
    end
    return byId,assetId
end
local function installAnimationTrace(take,catalog,assetId)
    local trace=Core.animationTrace(take.Animations)
    local owners,animators={},{ }
    local stats=trace.Stats
    stats.ReadErrors=0;stats.HeartbeatFrames=0;stats.MaxHeartbeatGap=0
    stats.BoundSignals=0;stats.PropertySignalFailures=0
    take.AnimationTrace={Version=1,Sampling="Heartbeat + playback/stop/end/loop + property signals + deferred first frame",
        ServerProgramRecovered=false,SubframeCompletenessGuaranteed=false,Stats=stats}
    state.animationTrace=trace
    local function readTrack(track)
        local priority=track.Priority
        return {AnimationId=track.Animation and track.Animation.AnimationId,
            Position=track.TimePosition,Speed=track.Speed,Length=track.Length,Looped=track.Looped,
            IsPlaying=track.IsPlaying,Priority=priority and tostring(priority),
            WeightCurrent=track.WeightCurrent,WeightTarget=track.WeightTarget}
    end
    local function own(track)
        local owner=owners[track]
        return owner and player.Character and owner:IsDescendantOf(player.Character)
    end
    local function read(track)
        local ok,value=pcall(readTrack,track)
        if ok then return value end
        stats.ReadErrors=stats.ReadErrors+1;issue(take,"Снимок AnimationTrack: "..tostring(value))
    end
    local function active() return state.active and state.current==take end
    local function sampleTrack(track,event,method,expected)
        if not active() or not trace:current(track) then return end
        if expected and trace:current(track)~=expected then return end
        local time=os.clock()-take.Clock
        if not own(track) then trace:detach(track,time);return end
        local values=read(track);if not values then return end
        if method then trace[method](trace,track,values,time)
        else trace:observe(track,values,time,event) end
    end
    local function bind(signal,fn)
        listen(signal,fn);stats.BoundSignals=stats.BoundSignals+1
    end
    local function played(owner,track,baseline)
        if not active() or not player.Character or not owner:IsDescendantOf(player.Character) then return end
        if not owners[track] then
            owners[track]=owner
            bind(track.Stopped,function() sampleTrack(track,"stopped-signal","stopped") end)
            if track.Ended then bind(track.Ended,function() sampleTrack(track,"ended-signal","ended") end) end
            if track.DidLoop then bind(track.DidLoop,function() sampleTrack(track,"loop-signal","looped") end) end
            for _,name in ipairs({"Speed","Looped","Priority","WeightTarget"}) do
                local ok,signal=pcall(function() return track:GetPropertyChangedSignal(name) end)
                if ok and signal then
                    bind(signal,function() sampleTrack(track,"property:"..name) end)
                else stats.PropertySignalFailures=stats.PropertySignalFailures+1 end
            end
        end
        local values=read(track);if not values then return end
        -- An already-playing idle/aura is evidence, not a new activation/origin.
        local time=baseline and os.clock()-take.Clock or observed(take)
        local row=trace:played(track,values,time,baseline)
        local matches=catalog[assetId(values.AnimationId)]
        if matches then
            row.CatalogMatches={}
            for i,pair in ipairs(matches) do row.CatalogMatches[i]={pair[1],pair[2]} end
        end
        if type(task)=="table" and type(task.defer)=="function" then
            task.defer(function() sampleTrack(track,"deferred-start",nil,row) end)
        else stats.DeferredUnavailable=true end
    end
    local function safelyPlayed(owner,track,baseline)
        local ok,err=pcall(played,owner,track,baseline)
        if not ok then stats.ReadErrors=stats.ReadErrors+1;issue(take,"Запуск AnimationTrack: "..tostring(err)) end
    end
    local function baseline(owner)
        local ok,tracks=pcall(function() return owner:GetPlayingAnimationTracks() end)
        if ok then for _,track in ipairs(tracks) do safelyPlayed(owner,track,true) end
        else issue(take,"Не получены уже играющие анимации: "..tostring(tracks)) end
    end
    local function watchAnimator(object)
        if not object:IsA("Animator") or animators[object] then return end
        animators[object]=true
        bind(object.AnimationPlayed,function(track) safelyPlayed(object,track,false) end)
        if active() then baseline(object) end
    end
    local function watchCharacter(character)
        local function visit(object) watchAnimator(object);for _,child in ipairs(object:GetChildren()) do visit(child) end end
        visit(character);listen(character.DescendantAdded,watchAnimator)
    end
    if player.Character then watchCharacter(player.Character) end
    listen(player.CharacterAdded,watchCharacter)
    local function sampleAll(event)
        trace:eachActive(function(track) sampleTrack(track,event) end)
    end
    state.sampleAnimations=sampleAll
    local lastHeartbeat
    local ok,err=pcall(function()
        listen(game:GetService("RunService").Heartbeat,function()
            if not active() then return end
            local time=os.clock()-take.Clock
            if lastHeartbeat then stats.MaxHeartbeatGap=math.max(stats.MaxHeartbeatGap,time-lastHeartbeat) end
            lastHeartbeat=time;stats.HeartbeatFrames=stats.HeartbeatFrames+1
            sampleAll("heartbeat")
        end)
        take.AnimationTrace.HeartbeatConnected=true
    end)
    if not ok then issue(take,"Heartbeat анимаций недоступен: "..tostring(err)) end
    return function() for owner in pairs(animators) do baseline(owner) end end
end
function state.start(meta)
    assert(not state.closed and not state.active,"Запись уже идёт или панель закрыта")
    assert(not state.needsReconnect,"Нужно переподключиться после ошибки восстановления")
    assert(type(Core.animationTrace)=="function","Обновлённое ядро ещё не загрузилось: закрой панель и повтори запуск")
    meta=Core.slot(meta)
    state.serial=(state.serial or 0)+1
    local take={Id=state.serial,Meta=meta,Rows={},Raw={},Animations={},Issues={},Counts={},Clock=os.clock()}
    state.current=take;state.hooks={};invalidate()
    selectFXDecoder(take)
    if state.needsReconnect then
        take.Duration=0;take.Hooks=hookSummary();take.Clock=nil;state.takes[#state.takes+1]=take;state.current=nil
        error("Проверка восстановления не прошла. Сохрани отчёт и переподключись",0)
    end
    local watched={}
    local root=assert(at(RS,"Knit","Knit","Services","CustomService"),"CustomService missing")
    local function subscribe(remote)
        if watched[remote] or not(remote:IsA("RemoteEvent") or remote:IsA("UnreliableRemoteEvent")) then return end
        local kinds={SFX="SFX",SFX2="SFX",PARTICLE="PARTICLE",PARTICLE2="PARTICLE",FX="FX",FX2="FX",LOOK="LOOK"}
        local kind=kinds[remote.Name]
        if not kind then return end
        watched[remote]=true
        if kind=="LOOK" then
            listen(remote.OnClientEvent,function(actor,data,lookTarget,holder)
                safelyCapture(kind,actor,data,nil,remote:GetFullName(),table.pack(actor,data,lookTarget,holder))
            end)
        else
            listen(remote.OnClientEvent,function(actor,data) safelyCapture(kind,actor,data,nil,remote:GetFullName()) end)
        end
    end
    local function scan(object)
        subscribe(object);for _,child in ipairs(object:GetChildren()) do scan(child) end
    end
    scan(root);listen(root.DescendantAdded,subscribe)
    take.RemoteSubscriptions=0;for _ in pairs(watched) do take.RemoteSubscriptions=take.RemoteSubscriptions+1 end
    assert(take.RemoteSubscriptions>0,"Нет событий SFX/PARTICLE/FX")
    local catalog,assetId=animationCatalog(take)
    local baseline=installAnimationTrace(take,catalog,assetId)
    take.Clock=os.clock();state.active=true
    baseline()
    counter.Text="Записывается: "..meta.Name.." · "..meta.Phase
    status("ГОТОВО. "..(take.FXMode=="native-packed" and "FX читаются прямо из пакетов. " or "FX: резервный перехват BuilderFX. ").."Выполни одно действие и закончи дубль после его завершения. При зацикленной ауре не жди остановки счётчика.")
end
function state.stop()
    assert(state.active,"Нет активной записи")
    if state.sampleAnimations then state.sampleAnimations("record-stop") end
    state.active=false;local take=state.current;take.Duration=os.clock()-take.Clock
    if state.animationTrace then state.animationTrace:finish(take.Duration) end
    state.animationTrace=nil;state.sampleAnimations=nil
    stopConnections();restoreHooks();take.Hooks=hookSummary();state.hooks={}
    if (take.Counts.FX or 0)>0 and (take.Counts.DecodedFX or 0)==0 then
        issue(take,"FX-пакеты получены, но распакованные параметры не перехвачены; меши и прочие FX не экспортированы")
    end
    take.Clock=nil;state.takes[#state.takes+1]=take;state.current=nil;invalidate()
    counter.Text="Дублей: "..#state.takes.." · команд: "..#take.Rows.." · FX пакетов: "..(take.Counts.FX or 0).." · FX распаковано: "..(take.Counts.DecodedFX or 0)
    status("Дубль сохранён. FX: "..take.FXMode..". Счётчик команд не доказывает полноту навыка. Сеанс ещё нужно сохранить в файл.")
    if (take.Counts.FX or 0)>0 and (take.Counts.DecodedFX or 0)==0 then
        status("Дубль записан, но распакованных FX: 0. Меши и другие упакованные эффекты в код пока не попали. Сохрани JSON-отчёт для проверки пути BuilderFX.")
    end
    if state.needsReconnect then status("Ошибка восстановления перехвата. Сохрани отчёт и переподключись перед новой записью.") end
end
local function exactWrite(path,raw) writefile(path,raw);assert(readfile(path)==raw,"Проверка чтением не прошла: "..path) end
local function outputStatus()
    if state.code then codeLabel.Text="Часть "..state.chunk.." / "..math.ceil(#state.code/199999).." · символов: "..#state.code.." · частичная реконструкция" end
end
function state.export()
    assert(not state.active,"Сначала закончи дубль")
    local output,report=Core.build(state.takes,function(v) return Http:JSONEncode(v) end)
    local raw=Http:JSONEncode(output);local code=codec.to_base64(raw)
    assert(type(code)=="string" and #code>0 and codec.from_base64(code)==raw,"Native codec roundtrip failed")
    state.output=output;state.report=report;state.code=code;state.chunk=1;state.saved=false;outputStatus()
    status("Код собран: слотов "..#output..". Включены доступные FX, частицы, звук и LOOK без внешней цели. Урон, ветки, телепорты, движение снарядов и анимации ещё не восстановлены. Сохрани сеанс и скопируй части.")
    return code
end
function state.save()
    assert(not state.active,"Сначала закончи дубль")
    assert(#state.takes+#state.discarded>0,"Нет дублей")
    state.saved=false
    state.fileBase=state.fileBase or("zero_jjs_session_"..os.time().."_"..Http:GenerateGUID(false):gsub("[^%w]",""))
    local report={Format="ZeroJJSSegmentedRecordingV1",Version="0.3.0",PlaceId=game.PlaceId,PlaceVersion=game.PlaceVersion,
        OriginalMovesetRecovered=false,GameplayRecovered=false,NeedsReconnect=state.needsReconnect or false,
        Takes=state.takes,Discarded=state.discarded,Conversion=state.report,OutgoingRequests=0}
    exactWrite(state.fileBase..".json",Http:JSONEncode(report))
    if state.code then
        exactWrite(state.fileBase.."_code.txt",state.code)
        for i=1,math.ceil(#state.code/199999) do exactWrite(state.fileBase.."_part_"..i..".txt",state.code:sub((i-1)*199999+1,i*199999)) end
    end
    state.saved=true;status("Сохранено: "..state.fileBase..".json"..(state.code and " и *_code.txt / *_part_N.txt" or ". Код ещё не собирался."))
    return state.fileBase
end
function state.close()
    assert(not state.active,"Сначала закончи дубль")
    assert(state.saved or #state.takes+#state.discarded==0,"Сначала сохрани сеанс")
    stopConnections();restoreHooks();state.closed=true
    for _,c in ipairs(state.ui) do c:Disconnect() end;gui:Destroy()
    -- Retain a reconnect warning; release large saved captures otherwise.
    state.takes={};state.discarded={};state.output=nil;state.code=nil
end
local function on(button,fn)
    state.ui[#state.ui+1]=button.MouseButton1Click:Connect(function()
        local ok,err=pcall(fn)
        if not ok then
            if not state.active then stopConnections();restoreHooks() end
            status("Ошибка: "..tostring(err))
        end
    end)
end
on(phaseButton,function() assert(not state.active,"Сначала закончи дубль");phaseIndex=phaseIndex%#phases+1;phaseButton.Text="Фаза: "..phaseNames[phaseIndex] end)
on(kindButton,function() assert(not state.active,"Сначала закончи дубль");kindIndex=kindIndex%#kinds+1;kindButton.Text="Тип: "..kindNames[kindIndex] end)
on(startButton,function() state.start({Kind=kinds[kindIndex],Phase=phases[phaseIndex],Key=keyInput.Text,Name=nameInput.Text,Cooldown=cdInput.Text,Duration=durationInput.Text}) end)
on(stopButton,state.stop)
on(saveButton,state.save)
on(exportButton,function() state.export();state.save() end)
on(copyButton,function()
    assert(state.code,"Сначала собери код")
    local copy=setclipboard or toclipboard;assert(type(copy)=="function","Буфер недоступен; открой файл *_part_N.txt")
    copy(state.code:sub((state.chunk-1)*199999+1,state.chunk*199999));status("Скопирована часть "..state.chunk..". Вставь в поле импорта SkillBuilder; это не скрипт Potassium.")
end)
on(nextButton,function() assert(state.code,"Сначала собери код");state.chunk=state.chunk%math.ceil(#state.code/199999)+1;outputStatus() end)
on(undoButton,function()
    assert(not state.active,"Сначала закончи дубль");local take=table.remove(state.takes);assert(take,"Нет дубля")
    state.discarded[#state.discarded+1]=take;invalidate();status("Последний дубль отложен и останется в отчёте. Его можно вернуть.")
end)
on(restoreButton,function()
    assert(not state.active,"Сначала закончи дубль");local take=table.remove(state.discarded);assert(take,"Нет отложенного дубля")
    state.takes[#state.takes+1]=take;invalidate();status("Дубль возвращён. Для каждого слота экспортируется последний активный дубль.")
end)
on(closeButton,state.close)
