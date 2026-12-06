-- Two exact client modules left out of the first source selection. No LOAD or hooks.
assert(game.PlaceId==9391468976,"zero: открой JJS")
assert(type(readfile)=="function" and type(writefile)=="function","zero: нужны readfile/writefile")
local env=type(getgenv)=="function" and getgenv() or _G
if env.ZeroJJSDispatchSources then
    assert(not env.ZeroJJSDispatchSources.busy and (not env.ZeroJJSDispatchSources.pending or env.ZeroJJSDispatchSources.saved),"zero: сначала сохрани прошлый отчёт")
    env.ZeroJJSDispatchSources.close()
end
local Http=game:GetService("HttpService")
local player=assert(game:GetService("Players").LocalPlayer)
local function at(root,...)
    for _,name in ipairs({...}) do root=root and root:FindFirstChild(name) end;return root
end
local state={ui={},closed=false,busy=false};env.ZeroJJSDispatchSources=state
local gui=Instance.new("ScreenGui");gui.Name="ZeroJJSDispatchSources";gui.ResetOnSpawn=false;gui.DisplayOrder=123
local panel=Instance.new("Frame");panel.Size=UDim2.fromOffset(520,265);panel.Position=UDim2.fromOffset(25,65)
panel.BackgroundColor3=Color3.fromRGB(20,23,30);panel.Parent=gui
local function widget(class,text,y,h)
    local w=Instance.new(class);w.Size=UDim2.fromOffset(496,h);w.Position=UDim2.fromOffset(12,y)
    w.BackgroundColor3=Color3.fromRGB(43,68,59);w.TextColor3=Color3.new(1,1,1)
    w.TextSize=14;w.TextWrapped=true;w.Font=Enum.Font.Gotham;w.Text=text;w.Parent=panel;return w
end
widget("TextLabel","zero | Два клиентских обработчика",8,30)
local save=widget("TextButton","Прочитать и сохранить",46,36)
local hint=widget("TextLabel","LOAD и использование навыка не нужны. Сохранятся только HandicapController и DebugController; аура проверке не мешает.",91,106)
local close=widget("TextButton","Закрыть",216,34)
gui.Parent=assert(player:FindFirstChild("PlayerGui"))
local function status(text)hint.Text=text;print("[zero sources] "..text) end
function state.close()
    assert(not state.busy and (not state.pending or state.saved),"Сначала сохрани отчёт")
    for _,c in ipairs(state.ui) do c:Disconnect() end;gui:Destroy();state.closed=true
    if env.ZeroJJSDispatchSources==state then env.ZeroJJSDispatchSources=nil end
end
local function collect()
    local report={Format="ZeroJJSDispatchSourcesV1",PlaceId=game.PlaceId,PlaceVersion=game.PlaceVersion,Time=os.time(),
        Hooks=false,OutgoingRequests=0,RequiresModules=false,Sources={}}
    local controllers=at(player,"PlayerScripts","Controllers")
    for _,target in ipairs({{"HandicapController",at(controllers,"Combat","HandicapController")},{"DebugController",at(controllers,"DebugController")}}) do
        local name,object=target[1],target[2]
        local row={Name=name,Found=object~=nil};report.Sources[#report.Sources+1]=row
        if object then
            row.Path=object:GetFullName();status("Чтение "..name.."…")
            if type(decompile)=="function" then
                local ok,value=pcall(decompile,object)
                if ok and type(value)=="string" and #value>0 then
                    row.Status="returned-text";row.Bytes=#value;row.Source=value
                else row.Status="error";row.Error=tostring(value) end
            else row.Status="decompile-unavailable" end
        else row.Status="missing" end
        task.wait()
    end
    return report
end
state.ui[#state.ui+1]=save.MouseButton1Click:Connect(function()
    if state.busy or state.closed then return end;state.busy=true
    local ok,err=pcall(function()
        if state.saved then status("Уже сохранено: "..state.saved);return end
        if not state.pending then
            local report=collect()
            state.pending={Path="zero_jjs_dispatch_sources_"..os.time().."_"..Http:GenerateGUID(false):gsub("[^%w]","")..".json",Raw=Http:JSONEncode(report)}
        end
        local p=state.pending
        if not p.Attempted and type(isfile)=="function" and isfile(p.Path) then assert(readfile(p.Path)==p.Raw,"Имя занято другим файлом")
        else p.Attempted=true;writefile(p.Path,p.Raw) end
        assert(readfile(p.Path)==p.Raw,"Ошибка проверки чтением; нажми сохранение повторно")
        state.saved=p.Path;status("Сохранено: "..p.Path..". Пришли этот JSON; навыки записывать не нужно.")
    end)
    state.busy=false;if not ok then status("Ошибка: "..tostring(err)) end
end)
state.ui[#state.ui+1]=close.MouseButton1Click:Connect(function()
    local ok,err=pcall(state.close);if not ok then status(tostring(err)) end
end)
