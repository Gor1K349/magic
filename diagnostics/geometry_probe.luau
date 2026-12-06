-- Passive geometry trace for JJS 9391468976/3695. Never sends or replays requests.
local CONFIG={PlaceId=9391468976,PlaceVersion=3695,MaxCalls=64,MaxCreated=128,MaxItems=1024,MaxDepth=8,MaxString=512}
assert(game.PlaceId==CONFIG.PlaceId and game.PlaceVersion==CONFIG.PlaceVersion,"zero: нужен JJS версии игры 3695")
assert(type(writefile)=="function"and type(readfile)=="function","zero: нужны writefile/readfile")
local env=type(getgenv)=="function"and getgenv()or _G
assert(not(env.ZeroJJSBuilder and env.ZeroJJSBuilder.busy),"zero: сначала Stop в AutoBuilder")
if env.ZeroJJSGeometryProbe and env.ZeroJJSGeometryProbe.close then env.ZeroJJSGeometryProbe.close()end
local Http=game:GetService("HttpService")
local player=assert(game:GetService("Players").LocalPlayer,"Client required")
local playerGui=assert(player:FindFirstChild("PlayerGui"),"PlayerGui missing")
local remotes=assert(game:GetService("ReplicatedStorage"):FindFirstChild("Remotes"),"Remotes missing")
local remote=assert(remotes:FindFirstChild("BuildEvent"),"BuildEvent missing")
local map=assert(workspace:FindFirstChild("Map"),"Map missing")
local core=assert(map:FindFirstChild("Core"),"Map.Core missing"):FindFirstChild("Buildable")
local destructible=assert(map:FindFirstChild("Destructible"),"Map.Destructible missing"):FindFirstChild("Buildable")
assert(core and destructible,"Buildable folders missing")
local gui=Instance.new("ScreenGui");gui.Name="ZeroJJSGeometryProbe";gui.ResetOnSpawn=false;gui.DisplayOrder=110
local panel=Instance.new("Frame");panel.Size=UDim2.fromOffset(440,346);panel.Position=UDim2.fromOffset(28,85)
panel.BackgroundColor3=Color3.fromRGB(20,23,30);panel.BorderSizePixel=0;panel.Parent=gui
local function widget(class,text,y,h)
    local w=Instance.new(class);w.Size=UDim2.fromOffset(412,h);w.Position=UDim2.fromOffset(14,y)
    w.BackgroundColor3=Color3.fromRGB(43,68,59);w.BorderSizePixel=0;w.TextColor3=Color3.new(0.95,0.96,1)
    w.Font=Enum.Font.Gotham;w.TextSize=14;w.TextWrapped=true;w.Text=text;w.Parent=panel;return w
end
local title=widget("TextLabel","zero | Диагностика Wedge / Truss",10,32);title.BackgroundTransparency=1
local startButton=widget("TextButton","1. Начать запись",52,42)
local stopButton=widget("TextButton","2. Остановить и сохранить",104,42)
local hint=widget("TextLabel","Нажми 1. В штатном редакторе создай один Wedge и один Truss в разных местах. Если кнопок нет — используй штатный Copy/Paste готовых деталей. Измени размер и цвет каждого. Через 2 секунды нажми 2.",158,126);hint.BackgroundTransparency=1
local closeButton=widget("TextButton","Закрыть",298,32)
gui.Parent=playerGui
local session={active=false,calls={},created={},errors={},connections={},ui={},clipped=false,saved=false}
env.ZeroJJSGeometryProbe=session
local closed=false
local function status(text)if not closed then hint.Text=text end;print("[zero geometry] "..text)end

-- BEGIN SNAPSHOT
local function path(object)
    local names={}
    for _=1,128 do if not object or object==game then break end;table.insert(names,1,object.Name);object=object.Parent end
    return table.concat(names,".")
end
local function snapshot(value,state,depth)
    state=state or{seen={},items=0};depth=depth or 0;state.items=state.items+1
    if depth>CONFIG.MaxDepth or state.items>CONFIG.MaxItems then state.clipped=true;return{type="capture-limit"}end
    local kind=typeof(value)
    if kind=="nil"then return{type="nil"}end
    if kind=="boolean"then return value end
    if kind=="number"then
        if value==value and math.abs(value)<math.huge then return value end
        return{type="nonfinite-number",value=value~=value and"nan"or(value>0 and"inf"or"-inf")}
    end
    if kind=="string"then
        local ok,n=pcall(utf8.len,value)
        if ok and n~=nil and #value<=CONFIG.MaxString then return value end
        local bytes={};for i=1,math.min(#value,CONFIG.MaxString)do bytes[i]=string.byte(value,i)end
        if #value>CONFIG.MaxString then state.clipped=true end
        return{type="byte-string",bytes=bytes,byteLength=#value,truncated=#value>CONFIG.MaxString}
    end
    if kind=="Instance"then return{type=kind,class=value.ClassName,name=snapshot(value.Name,state,depth+1),path=snapshot(path(value),state,depth+1)}end
    if kind=="Vector3"then return{type=kind,values={snapshot(value.X,state,depth+1),snapshot(value.Y,state,depth+1),snapshot(value.Z,state,depth+1)}}end
    if kind=="CFrame"then
        local values={value:GetComponents()};for i,v in ipairs(values)do values[i]=snapshot(v,state,depth+1)end
        return{type=kind,values=values}
    end
    if kind=="Color3"then return{type=kind,values={snapshot(value.R,state,depth+1),snapshot(value.G,state,depth+1),snapshot(value.B,state,depth+1)}}end
    if kind=="EnumItem"then return{type=kind,value=tostring(value)}end
    if kind~="table"then return{type=kind,value=tostring(value)}end
    if state.seen[value]then return{type="table-reference",id=state.seen[value]}end
    local result={type="table",id=state.items,entries={}};state.seen[value]=result.id
    for key,child in pairs(value)do
        if state.items>=CONFIG.MaxItems then state.clipped=true;break end
        result.entries[#result.entries+1]={key=snapshot(key,state,depth+1),value=snapshot(child,state,depth+1)}
    end
    return result
end
-- END SNAPSHOT
local function describe(part)
    local r={Object=snapshot(part),CFrame=snapshot(part.CFrame),Size=snapshot(part.Size),Color=snapshot(part.Color),Material=part.Material.Name,Transparency=part.Transparency,Reflectance=part.Reflectance,CanCollide=part.CanCollide,CastShadow=part.CastShadow,Root=snapshot(path(part.Parent))}
    if part:IsA("Part")then r.Shape=part.Shape.Name end
    if part.ClassName=="TrussPart"then local ok,v=pcall(function()return part.Style end);if ok and v~=nil then r.Style=snapshot(v)end end
    return r
end
local function buttons()
    local result={}
    for _,item in ipairs(playerGui:GetDescendants())do
        if item:IsA("TextButton")and item.Parent.Name=="Parts"and item.Parent.Parent and item.Parent.Parent.Name=="Menu"then
            if #result>=128 then break end
            result[#result+1]={Name=snapshot(item.Name),Text=snapshot(item.Text),Path=snapshot(path(item))}
        end
    end
    return result
end
local function disconnect()
    session.active=false
    if session.deactivate then session.deactivate();session.deactivate=nil end
    for _,c in ipairs(session.connections)do c:Disconnect()end;session.connections={}
    if session.hook then
        local ok,meta=pcall(getrawmetatable,game)
        if ok and meta and meta.__namecall==session.hook then
            local restored=pcall(hookmetamethod,game,"__namecall",session.previous)
            session.cleanup=restored and"restored"or"disabled-pass-through"
        else session.cleanup="disabled-pass-through"end
        session.hook=nil
    end
end
function session.close()
    if closed then return end
    disconnect();closed=true
    for _,c in ipairs(session.ui)do c:Disconnect()end
    gui:Destroy();if env.ZeroJJSGeometryProbe==session then env.ZeroJJSGeometryProbe=nil end
end
local function start()
    if session.active then status("Запись идёт. Поставь два тестовых блока и нажми 2.");return end
    assert(type(hookmetamethod)=="function"and type(getnamecallmethod)=="function"and type(newcclosure)=="function"and type(getrawmetatable)=="function","Potassium: нужны hookmetamethod/getnamecallmethod/newcclosure/getrawmetatable")
    assert(not(env.ZeroJJSBuilder and env.ZeroJJSBuilder.busy),"Сначала Stop в AutoBuilder")
    disconnect();session.calls,session.created,session.errors={},{},{}
    session.clipped,session.saved,session.startedAt=false,false,os.time()
    session.buttons=buttons()
    local meta=getrawmetatable(game)
    local previous=meta and meta.__namecall
    assert(type(previous)=="function","Original __namecall missing")
    local enabled=true
    local allowed={Create=true,Copy=true,Paste=true,Move=true,Color=true,Material=true,Transparency=true,Collide=true,Breakable=true,Neutral=true}
    -- BEGIN FORWARDER
    local hook=newcclosure(function(object,...)
        if enabled and session.active and object==remote and getnamecallmethod()=="FireServer"then
            local args=table.pack(...)
            if allowed[args[1]]then
                if #session.calls<CONFIG.MaxCalls then
                    local ok,record,clipped=pcall(function()
                        local state={seen={},items=0};local values={}
                        for i=1,args.n do values[i]=snapshot(args[i],state)end
                        return{Time=os.clock(),ArgumentCount=args.n,Arguments=values},state.clipped
                    end)
                    if ok then session.calls[#session.calls+1]=record;if clipped then session.clipped=true end
                    elseif #session.errors<10 then session.errors[#session.errors+1]=tostring(record)end
                else session.clipped=true end
            end
        end
        return previous(object,...)
    end)
    -- END FORWARDER
    session.hook,session.previous=hook,previous
    session.deactivate=function()enabled=false end
    local returned=hookmetamethod(game,"__namecall",hook)
    if type(returned)=="function"then previous=returned;session.previous=returned end
    local function arrived(part)
        if not(session.active and part:IsA("BasePart"))then return end
        if #session.created>=CONFIG.MaxCreated then session.clipped=true;return end
        local ok,value=pcall(describe,part)
        local r={Time=os.clock(),Part=part,Event="DescendantAdded"}
        if ok then r.Initial=value else r.Error=tostring(value)end
        session.created[#session.created+1]=r
    end
    for _,root in ipairs({core,destructible})do session.connections[#session.connections+1]=root.DescendantAdded:Connect(arrived)end
    session.active=true
    startButton.Text="Запись идёт"
    status("В штатном редакторе создай Wedge и Truss в разных местах. Если кнопок нет — штатный Copy/Paste готовых деталей. Измени размер и цвет каждого. Через 2 секунды нажми «Остановить и сохранить».")
end
local function save()
    if session.saved then status("Уже сохранено: "..session.saved);return end
    assert(session.startedAt,"Сначала нажми «Начать запись»")
    disconnect()
    local created={}
    for _,r in ipairs(session.created)do
        local out={Time=r.Time,Initial=r.Initial,Error=r.Error,Event=r.Event}
        if r.Part.Parent then local ok,value=pcall(describe,r.Part);if ok then out.Final=value else out.FinalError=tostring(value)end
        else out.Removed=true end
        created[#created+1]=out
    end
    local report={Format="ZeroJJSGeometryTraceV1",Version="1.0.0",PlaceId=game.PlaceId,PlaceVersion=game.PlaceVersion,StartedAt=session.startedAt,FinishedAt=os.time(),Calls=session.calls,Created=created,Buttons=session.buttons,Errors=session.errors,Clipped=session.clipped,Cleanup=session.cleanup,Passive=true}
    local raw=Http:JSONEncode(report)
    local name="zero_jjs_geometry_trace_"..os.time().."_"..Http:GenerateGUID(false):sub(1,8)..".json"
    if type(isfile)=="function"then assert(not isfile(name),"Trace filename already exists")end
    writefile(name,raw);assert(readfile(name)==raw,"Trace readback differs")
    session.saved=name;startButton.Text="1. Начать новую запись"
    status("Сохранено: "..name..". Вызовов: "..#session.calls..", новых деталей: "..#created..(session.clipped and". Запись обрезана — повтори только с двумя деталями."or". Пришли этот JSON для проверки."))
end
local function protect(fn)return function()local ok,err=pcall(fn);if not ok then status("Ошибка: "..tostring(err))end end end
session.ui[#session.ui+1]=startButton.MouseButton1Click:Connect(protect(start))
session.ui[#session.ui+1]=stopButton.MouseButton1Click:Connect(protect(save))
session.ui[#session.ui+1]=closeButton.MouseButton1Click:Connect(protect(function()if session.active then save()end;session.close()end))
