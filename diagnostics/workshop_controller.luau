-- Focused client inspection after the first Workshop test. No hooks or remote calls.
-- Instance reads: https://create.roblox.com/docs/reference/engine/classes/Instance
-- decompile/readfile/writefile are optional/nonstandard executor APIs, not Roblox APIs.
assert(game.PlaceId==9391468976,"zero: открой Jujutsu Shenanigans")
assert(type(writefile)=="function" and type(readfile)=="function","zero: нужны writefile/readfile")
local Http=game:GetService("HttpService")
local player=assert(game:GetService("Players").LocalPlayer,"Client required")
local RS=game:GetService("ReplicatedStorage")
local playerGui=assert(player:FindFirstChild("PlayerGui"),"PlayerGui missing")
local env=type(getgenv)=="function" and getgenv() or _G
assert(not(env.ZeroJJSBuilder and env.ZeroJJSBuilder.busy),"zero: сначала Stop в AutoBuilder")
if env.ZeroJJSWorkshopController then env.ZeroJJSWorkshopController.close() end
local gui=Instance.new("ScreenGui");gui.Name="ZeroJJSWorkshopController";gui.ResetOnSpawn=false;gui.DisplayOrder=116
local panel=Instance.new("Frame");panel.Size=UDim2.fromOffset(460,250);panel.Position=UDim2.fromOffset(25,75)
panel.BackgroundColor3=Color3.fromRGB(20,23,30);panel.Parent=gui
local function widget(class,text,y,height)
    local w=Instance.new(class);w.Size=UDim2.fromOffset(432,height);w.Position=UDim2.fromOffset(14,y)
    w.BackgroundColor3=Color3.fromRGB(43,68,59);w.TextColor3=Color3.new(1,1,1)
    w.Font=Enum.Font.Gotham;w.TextSize=14;w.TextWrapped=true;w.Text=text;w.Parent=panel;return w
end
widget("TextLabel","zero | Workshop: контроллер 0.2.1",10,30)
local export=widget("TextButton","Сохранить диагностику контроллера",50,42)
local hint=widget("TextLabel","Оставь мувсет применённым. Сохранится клиентский WorkshopController, если Potassium поддерживает decompile, и данные Moveset/CustomChar. Повторно применять мувсет не нужно.",102,90)
local close=widget("TextButton","Закрыть",205,32)
gui.Parent=playerGui
local state={closed=false,busy=false,connections={}}
env.ZeroJJSWorkshopController=state
local function status(text) if not state.closed then hint.Text=text end;print("[zero workshop controller] "..text) end
function state.close()
    state.closed=true
    for _,c in ipairs(state.connections) do c:Disconnect() end
    gui:Destroy()
    if env.ZeroJJSWorkshopController==state then env.ZeroJJSWorkshopController=nil end
end
local function at(root,...)
    for _,name in ipairs({...}) do root=root and root:FindFirstChild(name) end
    return root
end
local function collect()
    local report={Format="ZeroJJSWorkshopControllerV1",Version="0.2.1",PlaceId=game.PlaceId,PlaceVersion=game.PlaceVersion,
        Time=os.time(),LimitsDisabled=true,Passive=true,Hooks=false,Roots={},Warnings={},Clipped=false,SourceStatus="not-attempted"}
    local function pack(value)
        local kind=typeof(value)
        if kind=="nil" then return {Type="nil"} end
        if kind=="boolean" then return value end
        if kind=="number" then
            if value==value and math.abs(value)<math.huge then return value end
            return {Type="nonfinite",Value=value~=value and "nan" or (value>0 and "inf" or "-inf")}
        end
        if kind=="string" then
            local count=#value
            local ok,n=pcall(utf8.len,value)
            if count==#value and ok and n then return value end
            local bytes={};for i=1,count do bytes[i]=string.byte(value,i) end
            return {Type="bytes",Bytes=bytes,ByteLength=#value,Truncated=count<#value}
        end
        if kind=="Instance" then return {Type=kind,Class=value.ClassName,Path=pack(value:GetFullName())} end
        if kind=="CFrame" or kind=="Vector3" or kind=="Color3" then
            local v
            if kind=="CFrame" then v={value:GetComponents()} elseif kind=="Vector3" then v={value.X,value.Y,value.Z} else v={value.R,value.G,value.B} end
            for i,x in ipairs(v) do v[i]=pack(x) end
            return {Type=kind,Values=v}
        end
        return {Type=kind,Text=pack(tostring(value))}
    end
    local controller=at(player,"PlayerScripts","Controllers","WorkshopController")
    report.ControllerFound=controller~=nil
    if controller then
        report.ControllerPath=pack(controller:GetFullName())
        if type(decompile)=="function" then
            status("Чтение клиентского WorkshopController средствами Potassium...")
            local ok,source=pcall(decompile,controller)
            if ok and type(source)=="string" and #source>0 then
                report.SourceStatus="returned-text";report.SourceByteLength=#source;report.ControllerSource=pack(source)
            else report.SourceStatus="error";report.SourceError=pack(tostring(source)) end
        else report.SourceStatus="decompile-unavailable" end
    else report.SourceStatus="controller-missing" end
    local character=player.Character
    local targets={
        {"CharacterMoveset",at(character,"Moveset")},
        {"CharacterCustomChar",at(character,"CustomChar")},
        {"CharacterCustomM1",at(character,"CustomM1")},
        {"LogicCustomChar",at(workspace,"LogicData","CustomChar")},
        {"Remotes",at(RS,"Remotes")},
        {"WorkshopService",at(RS,"Knit","Knit","Services","WorkshopService")},
        {"WorkshopUI",at(playerGui,"Menus","Group","Workshop")},
    }
    for _,target in ipairs(targets) do
        local root=target[2]
        local out={Name=target[1],Found=root~=nil,Records={},Clipped=false,Warnings={}}
        report.Roots[#report.Roots+1]=out
        if root then
            local stack={{Object=root,Depth=0}}
            while #stack>0 do
                assert(not state.closed,"Сбор отменён")
                local node=table.remove(stack);local object=node.Object
                local row={Index=#out.Records+1,Name=pack(object.Name),Class=object.ClassName,Path=pack(object:GetFullName()),Attributes={}}
                local ok,err=pcall(function()
                    for k,v in pairs(object:GetAttributes()) do row.Attributes[k]=pack(v) end
                    if object:IsA("ValueBase") then row.Value=pack(object.Value) end
                    -- Record actual animation identifiers, not just folder names.
                    if object:IsA("Animation") then row.AnimationId=pack(object.AnimationId) end
                end)
                if not ok and #out.Warnings<20 then out.Warnings[#out.Warnings+1]=tostring(err) end
                out.Records[#out.Records+1]=row
                local children=object:GetChildren()
                for i=#children,1,-1 do stack[#stack+1]={Object=children[i],Depth=node.Depth+1} end
                if #out.Records%100==0 then task.wait() end
            end
        end
    end
    return report
end
state.connections[#state.connections+1]=export.MouseButton1Click:Connect(function()
    if state.busy or state.closed then return end
    state.busy=true
    local ok,err=pcall(function()
        if state.saved then status("Уже сохранено: "..state.saved);return end
        if not state.pending then
            local report=collect()
            local name="zero_jjs_workshop_controller_"..os.time().."_"..Http:GenerateGUID(false):sub(1,8)..".json"
            state.pending={Name=name,Raw=Http:JSONEncode(report),SourceStatus=report.SourceStatus}
        end
        local p=state.pending
        if type(isfile)=="function" and isfile(p.Name) then assert(readfile(p.Name)==p.Raw,"Имя занято другим содержимым") else writefile(p.Name,p.Raw) end
        assert(readfile(p.Name)==p.Raw,"Файл не прошёл проверку чтением; нажми сохранить повторно")
        state.saved=p.Name
        status("Сохранено: "..p.Name..". Контроллер: "..p.SourceStatus..". Пришли этот JSON.")
    end)
    state.busy=false
    if not ok then status("Ошибка: "..tostring(err)) end
end)
state.connections[#state.connections+1]=close.MouseButton1Click:Connect(function()
    if state.busy then status("Дождись завершения чтения.");return end
    state.close()
end)
