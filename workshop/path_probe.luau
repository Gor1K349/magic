-- Addressed client source/upvalue inspection plus passive relevant remotes.
-- No hooks, no remote calls, no execution of functions found in memory.
assert(game.PlaceId==9391468976,"zero: открой Jujutsu Shenanigans")
assert(type(readfile)=="function" and type(writefile)=="function","zero: нужны readfile/writefile")
local env=type(getgenv)=="function" and getgenv() or _G
assert(not(env.ZeroJJSBuilder and env.ZeroJJSBuilder.busy),"zero: сначала Stop в AutoBuilder")
for _,name in ipairs({"ZeroJJSSessionRecorder","ZeroJJSIncomingProbe","ZeroJJSCodecProbe","ZeroJJSCombinedProbe"}) do
    assert(not(env[name] and (env[name].active or env[name].busy)),"zero: сначала останови "..name)
end
if env.ZeroJJSPathProbe then
    local old=env.ZeroJJSPathProbe
    assert(not old.busy and not old.active and (not old.report or old.saved),"zero: сохрани предыдущую проверку")
    old.close()
end
local Http=game:GetService("HttpService")
local RS=game:GetService("ReplicatedStorage")
local player=assert(game:GetService("Players").LocalPlayer)
local function at(root,...)
    for _,name in ipairs({...}) do root=root and root:FindFirstChild(name) end;return root
end
local state={active=false,busy=false,closed=false,connections={},ui={},owned=setmetatable({},{__mode="k"})}
env.ZeroJJSPathProbe=state
local function own(t) state.owned[t]=true;return t end
own(state);own(state.owned)
local gui=Instance.new("ScreenGui");gui.Name="ZeroJJSPathProbe";gui.ResetOnSpawn=false;gui.DisplayOrder=122
local panel=Instance.new("Frame");panel.Size=UDim2.fromOffset(530,390);panel.Position=UDim2.fromOffset(20,45)
panel.BackgroundColor3=Color3.fromRGB(20,23,30);panel.Parent=gui
local function widget(class,text,y,h)
    local w=Instance.new(class);w.Size=UDim2.fromOffset(506,h);w.Position=UDim2.fromOffset(12,y)
    w.BackgroundColor3=Color3.fromRGB(43,68,59);w.TextColor3=Color3.new(1,1,1)
    w.Font=Enum.Font.Gotham;w.TextSize=14;w.TextWrapped=true;w.Text=text;w.Parent=panel;return w
end
widget("TextLabel","zero | Путь данных Workshop 0.2",8,30)
local startButton=widget("TextButton","1. Подготовить проверку",46,36)
local loadedButton=widget("TextButton","2. Мувсет загружен — сделать снимок",90,36)
local saveButton=widget("TextButton","3. Остановить и сохранить",134,42)
local counter=widget("TextLabel","Ожидание подготовки",184,28)
local hint=widget("TextLabel","Дождись ГОТОВО после кнопки 1. Затем один Workshop LOAD → кнопка 2 → кнопка 3. Навыки и Build Mode для проверки LOAD не нужны.",220,105)
local closeButton=widget("TextButton","Закрыть",342,34)
gui.Parent=assert(player:FindFirstChild("PlayerGui"),"PlayerGui missing")
local function status(text) if not state.closed then hint.Text=text end;print("[zero path] "..text) end
local function packedString(value)
    local ok,n=pcall(utf8.len,value)
    if ok and n then return value end
    local bytes=own({});for i=1,#value do bytes[i]=string.byte(value,i) end
    return own({Type="binary-string",Bytes=bytes,ByteLength=#value})
end
-- Lossless graph for tables/scalars, typed descriptions for functions/instances.
local function snapshot(root)
    local seen,queue={},{};local serial=0
    local pack
    pack=function(value)
        local kind=typeof(value)
        if kind=="nil" then return own({Type="nil"}) end
        if kind=="string" then return packedString(value) end
        if kind=="boolean" then return value end
        if kind=="number" then
            if value==value and math.abs(value)<math.huge then return value end
            return own({Type="nonfinite-number",Value=value~=value and "nan" or(value>0 and "inf" or "-inf")})
        end
        if kind=="table" then
            if seen[value] then return own({Type="table-reference",Id=seen[value]}) end
            serial=serial+1;seen[value]=serial
            local out=own({Type="table",Id=serial,Entries=own({})});queue[#queue+1]={Value=value,Out=out};return out
        end
        if kind=="Instance" then return own({Type=kind,Class=value.ClassName,Path=packedString(value:GetFullName()),Name=packedString(value.Name)}) end
        if kind=="Vector3" then return own({Type=kind,Values=own({value.X,value.Y,value.Z})}) end
        if kind=="CFrame" then return own({Type=kind,Values=own({value:GetComponents()})}) end
        if kind=="Color3" then return own({Type=kind,Values=own({value.R,value.G,value.B})}) end
        if kind=="buffer" and type(buffer)=="table" and type(buffer.tostring)=="function" then return own({Type=kind,Data=packedString(buffer.tostring(value))}) end
        return own({Type=kind,Representation=packedString(tostring(value))})
    end
    local result=pack(root)
    while #queue>0 do
        local work=table.remove(queue)
        for key,value in next,work.Value do work.Out.Entries[#work.Out.Entries+1]=own({Key=pack(key),Value=pack(value)}) end
    end
    return result
end
local controllerNames={CustomController=true,WorkshopController=true,MovesetController=true,MoveSetController=true,
    CharacterController=true,AnimationController=true,EmoteController=true,FXController=true,
    ToolController=true,MovementController=true,HitboxController=true,DomainController=true}
local sharedNames={BuilderFX=true,SkillDefault=true,ListData=true,Base64=true}
local function selected(object,group)
    if not(object:IsA("ModuleScript") or object:IsA("LocalScript")) then return false end
    if group=="Controllers" then
        return controllerNames[object.Name] or object.Name:lower():find("custom",1,true)~=nil or object.Name:lower():find("moveset",1,true)~=nil
    end
    local lower=object.Name:lower()
    return sharedNames[object.Name] or lower:find("custom",1,true)~=nil or lower:find("skill",1,true)~=nil
        or lower:find("moveset",1,true)~=nil or lower=="animation" or lower=="animations"
end
local function discover()
    local result=own({Roots=own({}),Inventory=own({})})
    state.targets=state.targets or {};state.targetSet=state.targetSet or {};state.sourceRead=state.sourceRead or {}
    for _,item in ipairs({{"Controllers",at(player,"PlayerScripts","Controllers")},{"Modules",at(RS,"Modules")}}) do
        result.Roots[#result.Roots+1]=own({Name=item[1],Found=item[2]~=nil})
        local stack=item[2] and {item[2]} or {}
        while #stack>0 do
            local object=table.remove(stack)
            if object:IsA("ModuleScript") or object:IsA("LocalScript") then
                local yes=selected(object,item[1])
                local info=own({Path=object:GetFullName(),Class=object.ClassName,Name=object.Name,Selected=yes})
                result.Inventory[#result.Inventory+1]=info
                if yes and not state.targetSet[object] then state.targetSet[object]=info;state.targets[#state.targets+1]=object end
            end
            for _,child in ipairs(object:GetChildren()) do stack[#stack+1]=child end
        end
    end
    return result
end
local function readSources()
    local out=own({})
    for _,object in ipairs(state.targets) do
        if not state.sourceRead[object] then
        state.sourceRead[object]=true
        local info=state.targetSet[object]
        local row=own({Path=info.Path,Name=info.Name,Status="decompile-unavailable"});out[#out+1]=row
        if type(decompile)=="function" then
            status("Чтение "..info.Name..". Дождись окончания текущего снимка.")
            local ok,text=pcall(decompile,object)
            if ok and type(text)=="string" and #text>0 then row.Status="returned-text";row.Bytes=#text;row.Source=packedString(text)
            else row.Status="error";row.Error=packedString(tostring(text)) end
        end
        task.wait()
        end
    end
    return out
end
local function upvalueReader()
    local marker={};local function probe() return marker end
    local dbg=type(debug)=="table" and debug or {}
    local bulk=type(getupvalues)=="function" and getupvalues or dbg.getupvalues
    if type(bulk)=="function" then
        local ok,values=pcall(bulk,probe);local found=false
        if ok and type(values)=="table" then for _,value in next,values do if value==marker then found=true end end end
        if found then return function(fn)
            local values=bulk(fn);assert(type(values)=="table","getupvalues returned no table")
            local out={};for key,value in next,values do out[#out+1]={Key=tostring(key),Value=value} end;return out
        end,"bulk-self-tested" end
    end
    local getter=type(getupvalue)=="function" and getupvalue or dbg.getupvalue
    if type(getter)=="function" then
        local ok,name,value=pcall(getter,probe,1)
        -- Only the standard name,value form has a reliable nil/end distinction.
        if ok and type(name)=="string" and value==marker then
            return function(fn)
                local out={};local i=1
                while true do
                    local key,v=getter(fn,i);if key==nil then break end
                    assert(type(key)=="string","getupvalue result changed")
                    out[#out+1]={Key=i..":"..key,Value=v};i=i+1
                end
                return out
            end,"name-value-self-tested"
        end
    end
    return nil,"No self-tested upvalue reader (value-only getupvalue cannot enumerate safely)"
end
local kinds={SKILL=true,SPECIAL=true,AWAKENING=true,MELEE=true,CHASE=true}
local function shape(value)
    if typeof(value)=="buffer" and type(buffer)=="table" and type(buffer.tostring)=="function" then
        local text=buffer.tostring(value)
        if text:sub(1,4)==string.char(40,181,47,253) then return "ZstdBufferUnvalidated" end
        if text:sub(1,5)=="KLUv/" then return "CompressedCodeBufferPrefixUnvalidated" end
    end
    if type(value)=="string" then
        if value:sub(1,4)==string.char(40,181,47,253) then return "BinaryZstdUnvalidated" end
        if value:sub(1,5)=="KLUv/" then return "CompressedCodePrefixUnvalidated" end
        if value:match("^%s*%[") and value:find('"K_NAME"',1,true) and value:find('"DATA"',1,true) then return "CharacterJSONUnvalidated" end
        if value:match("^%s*{") and value:find('"Line"',1,true) and value:find('"Req"',1,true) then return "SkillJSONUnvalidated" end
    elseif type(value)=="table" then
        if type(rawget(value,"Char"))=="string" and (type(rawget(value,"Data"))=="string" or type(rawget(value,"Data"))=="table") then return "CharDataEnvelope" end
        if type(rawget(value,"Line"))=="table" and type(rawget(value,"Req"))=="table" then return "SkillDefinition" end
        if kinds[rawget(value,"K_NAME")] and type(rawget(value,"NAME"))=="string" and rawget(value,"DATA")~=nil then return "CharacterEntry" end
        local first=rawget(value,1)
        if type(first)=="table" and kinds[rawget(first,"K_NAME")] and rawget(first,"DATA")~=nil then
            local count,max=0,0
            for key,row in next,value do
                if type(key)~="number" or key<1 or key%1~=0 or type(row)~="table" or not kinds[rawget(row,"K_NAME")]
                    or type(rawget(row,"NAME"))~="string" or rawget(row,"DATA")==nil then return nil end
                count=count+1;max=math.max(max,key)
            end
            if count==max then return "CharacterArray" end
        end
    end
end
local function readSchemas()
    local out=own({})
    -- Only these two native data modules are required; no controller is required.
    for _,name in ipairs({"SkillDefault","ListData"}) do
        local module=at(RS,"Modules",name)
        local row=own({Name=name,Found=module~=nil});out[#out+1]=row
        if module then
            local ok,exports=pcall(require,module)
            if ok and type(exports)=="table" then
                local wanted=name=="SkillDefault" and {"LineItems","defaultProp","defaultPropBranch"} or {"AnimList","MoveList"}
                row.Fields=own({})
                for _,key in ipairs(wanted) do
                    local value=rawget(exports,key)
                    row.Fields[#row.Fields+1]=own({Name=key,Present=value~=nil,Value=snapshot(value)})
                end
            else row.Error=packedString(tostring(exports)) end
        end
    end
    return out
end
local function framework(value)
    if value==_G or value==env or state.owned[value] then return true end
    if type(value)=="table" then
        return type(rawget(value,"CreateController"))=="function" and type(rawget(value,"GetService"))=="function"
    end
    return false
end
local function memorySnapshot(phase)
    local out=own({Phase=phase,Available=false,FunctionsExamined=0,MatchedFunctions=0,Functions=own({}),Candidates=own({}),
        TablesVisited=0,FrameworkTablesSkipped=0,ForeignFunctionsSkipped=0,Errors=own({})})
    local reader,readerStatus=upvalueReader();out.UpvalueReader=readerStatus
    if type(getgc)~="function" or type(getfenv)~="function" or not reader then
        out.Error="Need getgc/getfenv and a self-tested upvalue reader";return out
    end
    local ok,objects=pcall(getgc,true)
    if not ok or type(objects)~="table" then out.Error=packedString(tostring(objects));return out end
    own(objects);out.Available=true
    local seen,queue={},{}
    local function matchingFunction(fn)
        local good,e=pcall(getfenv,fn)
        local info=good and type(e)=="table" and state.targetSet[rawget(e,"script")]
        if not info then return nil,e end
        if type(debug)=="table" and type(debug.info)=="function" then
            local readable,source=pcall(debug.info,fn,"s")
            if readable and (source=="[C]" or source=="=[C]") then return nil,e end
        end
        return info,e
    end
    for _,object in next,objects do
        if type(object)=="function" then
            out.FunctionsExamined=out.FunctionsExamined+1
            local info=matchingFunction(object)
            if info then
                out.MatchedFunctions=out.MatchedFunctions+1
                queue[#queue+1]={Value=object,Path=info.Path.."::<closure>"}
            end
            if out.FunctionsExamined%400==0 then task.wait() end
        end
    end
    local seenCandidates={}
    local function enqueue(value,path) queue[#queue+1]={Value=value,Path=path} end
    while #queue>0 do
        local entry=table.remove(queue);local value=entry.Value;local kind=type(value)
        if not seen[value] and (kind=="table" or kind=="function" or kind=="string" or typeof(value)=="buffer") then
            seen[value]=true
            local schema=shape(value)
            if schema and not state.owned[value] then
                local identity
                if kind~="string" then
                    identity=state.tableIds[value]
                    if not identity then state.nextTableId=state.nextTableId+1;identity="table:"..state.nextTableId;state.tableIds[value]=identity end
                else
                    identity=state.stringIds[value]
                    if not identity then state.nextStringId=state.nextStringId+1;identity="string:"..state.nextStringId;state.stringIds[value]=identity end
                end
                if not seenCandidates[identity] then
                    local good,copy=pcall(snapshot,value)
                    if good then out.Candidates[#out.Candidates+1]=own({Id=identity,Path=packedString(entry.Path),Schema=schema,Value=copy})
                    else out.Errors[#out.Errors+1]=own({Path=packedString(entry.Path),Error=packedString(tostring(copy))}) end
                    seenCandidates[identity]=true
                end
            end
            if kind=="table" then
                if framework(value) then out.FrameworkTablesSkipped=out.FrameworkTablesSkipped+1
                else
                    out.TablesVisited=out.TablesVisited+1
                    for key,child in next,value do
                        if type(key)=="string" or type(key)=="number" then enqueue(child,entry.Path.."["..tostring(key).."]") end
                    end
                end
            elseif kind=="function" then
                local info,e=matchingFunction(value)
                if info then
                    seen[e]=true
                    local good,values=pcall(reader,value)
                    local summary=own({Path=packedString(entry.Path),Script=info.Path,Readable=good});out.Functions[#out.Functions+1]=summary
                    if good then
                        summary.Upvalues=#values
                        for _,upvalue in ipairs(values) do enqueue(upvalue.Value,entry.Path.."::<"..upvalue.Key..">") end
                    else summary.Error=packedString(tostring(values)) end
                else out.ForeignFunctionsSkipped=out.ForeignFunctionsSkipped+1 end
            end
            if (out.TablesVisited+#out.Functions)%200==0 then task.wait() end
        end
    end
    return out
end
local function characterSnapshot()
    local c=player.Character
    local data={PlayerAttributes=player:GetAttributes(),Character=c,Present=c~=nil,Skills={}}
    if c then
        data.Attributes=c:GetAttributes()
        local folder=c:FindFirstChild("Moveset")
        if folder then for _,child in ipairs(folder:GetChildren()) do
            local row={Object=child,Attributes=child:GetAttributes()}
            if child:IsA("ValueBase") then row.Value=child.Value end;data.Skills[#data.Skills+1]=row
        end end
    end
    return snapshot(data)
end
-- API declarations embedded in the supplied Potassium 1.8.0 editor name these
-- readers. Treat that only as a hint: availability and failures are reported.
-- Candidate contents are kept whole; registry traversal is deliberately shallow.
local function hiddenSnapshot()
    local out=own({Candidates=own({}),Errors=own({}),NilInstances=own({Available=false,ObjectsVisited=0}),
        Registry=own({Available=false,DepthLimit=2,TablesVisited=0})})
    local function candidate(value,origin,details)
        local schema=shape(value);if not schema then return end
        local ok,copy=pcall(snapshot,value)
        if ok then out.Candidates[#out.Candidates+1]=own({Origin=origin,Schema=schema,Details=details,Value=copy})
        else out.Errors[#out.Errors+1]=own({Origin=origin,Error=tostring(copy)}) end
    end
    if type(getnilinstances)=="function" then
        local ok,objects=pcall(getnilinstances)
        if ok and type(objects)=="table" then
            out.NilInstances.Available=true
            local seen,stack={},{}
            for _,object in next,objects do if typeof(object)=="Instance" then stack[#stack+1]=object end end
            while #stack>0 do
                local object=table.remove(stack)
                if not seen[object] then
                    seen[object]=true;out.NilInstances.ObjectsVisited=out.NilInstances.ObjectsVisited+1
                    local good,err=pcall(function()
                        local info=own({Object=snapshot(object)})
                        for key,value in pairs(object:GetAttributes()) do
                            if key=="Dict" or key=="Data" or key=="DATA" or key=="Code" then
                                candidate(value,"NilInstanceAttribute",own({Object=info.Object,Attribute=key}))
                            end
                        end
                        if object:IsA("StringValue") then candidate(object.Value,"NilStringValue",info) end
                        for _,child in ipairs(object:GetChildren()) do stack[#stack+1]=child end
                    end)
                    if not good then out.Errors[#out.Errors+1]=own({Origin="NilInstance",Error=tostring(err)}) end
                    if out.NilInstances.ObjectsVisited%200==0 then task.wait() end
                end
            end
        else out.NilInstances.Error=tostring(objects) end
    else out.NilInstances.Error="getnilinstances unavailable" end
    local registryReader=type(getreg)=="function" and getreg or(type(debug)=="table" and debug.getregistry)
    if type(registryReader)=="function" then
        local ok,registry=pcall(registryReader)
        if ok and type(registry)=="table" then
            out.Registry.Available=true
            local seen,queue={},{{Value=registry,Depth=0,Path="registry"}}
            while #queue>0 do
                local entry=table.remove(queue);local value=entry.Value
                if type(value)=="table" and not seen[value] and not framework(value) then
                    seen[value]=true;out.Registry.TablesVisited=out.Registry.TablesVisited+1
                    candidate(value,"RegistryTable",own({Path=entry.Path,Depth=entry.Depth}))
                    if entry.Depth<out.Registry.DepthLimit then
                        for key,child in next,value do
                            if type(key)=="string" or type(key)=="number" then
                                local path=entry.Path.."["..tostring(key).."]"
                                if type(child)=="table" then queue[#queue+1]={Value=child,Depth=entry.Depth+1,Path=path}
                                else candidate(child,"RegistryValue",own({Path=path,Depth=entry.Depth+1})) end
                            end
                        end
                    end
                    if out.Registry.TablesVisited%200==0 then task.wait() end
                end
            end
        else out.Registry.Error=tostring(registry) end
    else out.Registry.Error="getreg/debug.getregistry unavailable" end
    return out
end
local function stage(name)
    local before=os.clock()
    status("Снимок "..name.."; дождись окончания.")
    if name~="BEFORE_LOAD" then
        state.report.Discoveries[#state.report.Discoveries+1]=own({Stage=name,Inventory=discover()})
        for _,row in ipairs(readSources()) do state.report.Sources[#state.report.Sources+1]=row end
    end
    local result=own({Name=name,TimeOffset=state.clock and before-state.clock or 0,Character=characterSnapshot(),Memory=memorySnapshot(name),Hidden=hiddenSnapshot()})
    result.ScanDuration=os.clock()-before;state.report.Stages[#state.report.Stages+1]=result
    return result
end
local function disconnect()
    state.active=false
    for _,connection in ipairs(state.connections) do connection:Disconnect() end;state.connections={}
end
local function subscribe(remote,scope)
    if state.watched[remote] then return end
    if scope.RequestOnly and (remote.Name~="Request" or remote.Parent~=scope.Object) then return end
    if remote:IsA("RemoteFunction") then
        state.watched[remote]=true
        state.report.SkippedCallbacks[#state.report.SkippedCallbacks+1]=own({Path=remote:GetFullName(),Reason="RemoteFunction callbacks/responses are not replaced or captured"});return
    end
    if not(remote:IsA("RemoteEvent") or remote:IsA("UnreliableRemoteEvent")) then return end
    state.watched[remote]=true
    local info=own({Path=remote:GetFullName(),Class=remote.ClassName,Group=scope.Name})
    local ok,connection=pcall(function() return remote.OnClientEvent:Connect(function(...)
        if not state.active then return end
        local packet=own({Path=info.Path,Class=info.Class,Group=info.Group,TimeOffset=os.clock()-state.clock,Stage=state.loaded and "AFTER_LOAD" or "LOAD_WINDOW"})
        local captured,value=pcall(snapshot,table.pack(...))
        if captured then packet.Arguments=value else packet.Error=packedString(tostring(value)) end
        state.report.Packets[#state.report.Packets+1]=packet
        if packet.TimeOffset-(state.lastCounter or -1)>0.15 then
            counter.Text="Входящих событий: "..#state.report.Packets;state.lastCounter=packet.TimeOffset
        end
    end) end)
    if ok then state.connections[#state.connections+1]=connection;state.report.Subscriptions[#state.report.Subscriptions+1]=info;scope.Subscriptions=scope.Subscriptions+1
    else state.report.Errors[#state.report.Errors+1]=own({Path=info.Path,Error=packedString(tostring(connection))}) end
end
local function installSubscriptions()
    local services=at(RS,"Knit","Knit","Services")
    for _,scope in ipairs({
        {Name="WorkshopService",Object=at(services,"WorkshopService")},
        {Name="CustomService",Object=at(services,"CustomService")},
        {Name="Request",Object=at(RS,"Remotes"),RequestOnly=true},
    }) do
        local info=own({Name=scope.Name,Found=scope.Object~=nil,Subscriptions=0})
        state.report.Scopes[#state.report.Scopes+1]=info;scope.Subscriptions=0
        if scope.Object then
            state.connections[#state.connections+1]=scope.Object.DescendantAdded:Connect(function(object)
                if state.active then subscribe(object,scope);info.Subscriptions=scope.Subscriptions end
            end)
            local stack={scope.Object}
            while #stack>0 do
                local object=table.remove(stack);subscribe(object,scope)
                for _,child in ipairs(object:GetChildren()) do stack[#stack+1]=child end
            end
            info.Subscriptions=scope.Subscriptions
        end
    end
end
function state.start()
    assert(not state.active and not state.report,"Проверка уже начата; сначала сохрани её")
    state.tableIds=setmetatable({},{__mode="k"});state.stringIds={};state.nextTableId=0;state.nextStringId=0;state.watched={}
    state.report=own({Format="ZeroJJSDataPathProbeV1",Version="0.2.0",PlaceId=game.PlaceId,PlaceVersion=game.PlaceVersion,
        Time=os.time(),Hooks=false,OutgoingRequests=0,RequiresControllers=false,RequiresDataModules=own({"SkillDefault","ListData"}),
        FullMovesetRecovered=false,Stages=own({}),Packets=own({}),Subscriptions=own({}),SkippedCallbacks=own({}),Scopes=own({}),Errors=own({}),Discoveries=own({})})
    state.report.Discovery=discover();state.report.Sources=readSources();state.report.Schemas=readSchemas()
    stage("BEFORE_LOAD")
    state.clock=os.clock();installSubscriptions();state.active=true
    counter.Text="Готово · подписок: "..#state.report.Subscriptions
    status("ГОТОВО. Загрузи один мувсет кнопкой Workshop LOAD. После появления персонажа нажми 2. Навык пока не используй.")
end
function state.markLoaded()
    assert(state.active and not state.loaded,"Сначала кнопка 1; снимок после LOAD делается один раз")
    stage("AFTER_LOAD");state.loaded=true
    status("Снимок после LOAD готов. Для поиска определения навыки не нужны: нажми 3. Для отдельной проверки исполнения можно использовать один навык перед сохранением.")
end
local function writePending()
    local p=state.pending
    if not p.Attempted and type(isfile)=="function" and isfile(p.Path) then
        assert(readfile(p.Path)==p.Raw,"Имя уже занято иным содержимым")
    else p.Attempted=true;writefile(p.Path,p.Raw) end
    assert(readfile(p.Path)==p.Raw,"Проверка чтением не прошла; повтори кнопку 3")
    state.saved=p.Path
    status("Сохранено: "..p.Path..". Пришли только этот JSON. Наличие кандидата ещё не означает получение полного MoveSet.")
end
function state.save()
    assert(state.report,"Сначала кнопка 1")
    if state.saved then status("Уже сохранено: "..state.saved);return end
    if not state.pending then
        state.stopOffset=state.stopOffset or(state.clock and os.clock()-state.clock or 0)
        disconnect()
        if not state.finalStage then
            local result=stage(state.loaded and "FINAL" or "STOPPED_WITHOUT_LOAD_MARKER")
            state.finalStage=result
        end
        state.report.LoadMarkerRecorded=state.loaded or false
        state.report.RecordingDuration=state.stopOffset
        local path="zero_jjs_data_path_"..os.time().."_"..Http:GenerateGUID(false):gsub("[^%w]","")..".json"
        state.pending={Path=path,Raw=Http:JSONEncode(state.report)}
    end
    writePending()
end
function state.close()
    assert(not state.active and (not state.report or state.saved),"Сначала останови и сохрани проверку кнопкой 3")
    disconnect();state.closed=true
    for _,connection in ipairs(state.ui) do connection:Disconnect() end;gui:Destroy()
    state.report=nil;state.pending=nil;state.targets=nil;state.targetSet=nil;state.sourceRead=nil;state.stringIds=nil;state.tableIds=nil
    if env.ZeroJJSPathProbe==state then env.ZeroJJSPathProbe=nil end
end
local function on(button,fn)
    state.ui[#state.ui+1]=button.MouseButton1Click:Connect(function()
        if state.busy then status("Дождись завершения текущего действия.");return end
        state.busy=true
        local ok,err=pcall(fn);state.busy=false
        if not ok then status("Ошибка: "..tostring(err)..". Если проверка начата, нажми 3 для сохранения доступного отчёта.") end
    end)
end
on(startButton,state.start);on(loadedButton,state.markLoaded);on(saveButton,state.save);on(closeButton,state.close)
