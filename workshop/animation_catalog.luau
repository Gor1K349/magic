-- Read the editor's two animation catalogs; never records/plays a skill.
assert(game.PlaceId==9391468976,"zero: открой Jujutsu Shenanigans")
assert(type(readfile)=="function" and type(writefile)=="function","zero: нужны readfile/writefile")
local env=type(getgenv)=="function" and getgenv() or _G
assert(not(env.ZeroJJSSessionRecorder and env.ZeroJJSSessionRecorder.active),"zero: сначала закончи и сохрани дубль")
assert(not(env.ZeroJJSAnimationCatalog and env.ZeroJJSAnimationCatalog.pending),"zero: предыдущий запрос EmoteList ещё выполняется")
if env.ZeroJJSAnimationCatalog and not env.ZeroJJSAnimationCatalog.closed then
    error("zero: закрой прежнюю панель каталога",0)
end
local RS=game:GetService("ReplicatedStorage")
local Http=game:GetService("HttpService")
local player=assert(game:GetService("Players").LocalPlayer)
local state={started=false,pending=false,closed=false};env.ZeroJJSAnimationCatalog=state
local gui=Instance.new("ScreenGui");gui.Name="ZeroJJSAnimationCatalog";gui.ResetOnSpawn=false;gui.DisplayOrder=122
local panel=Instance.new("Frame");panel.Size=UDim2.fromOffset(560,270);panel.Position=UDim2.fromOffset(20,20)
panel.BackgroundColor3=Color3.fromRGB(20,23,30);panel.Parent=gui
local function widget(class,text,y,height)
    local o=Instance.new(class);o.Size=UDim2.fromOffset(540,height);o.Position=UDim2.fromOffset(10,y)
    o.BackgroundColor3=Color3.fromRGB(43,68,59);o.TextColor3=Color3.new(1,1,1);o.Font=Enum.Font.Gotham
    o.TextSize=14;o.TextWrapped=true;o.Text=text;o.Parent=panel;return o
end
widget("TextLabel","zero | Каталоги анимаций 0.1",8,30)
local hint=widget("TextLabel","Один штатный запрос EmoteList, как в редакторе. Мувсет экипировать и способности использовать не нужно.",44,92)
local readButton=widget("TextButton","Прочитать каталоги и сохранить",144,34)
local saveButton=widget("TextButton","Повторить сохранение",186,30)
local closeButton=widget("TextButton","Закрыть",224,30)
gui.Parent=assert(player:FindFirstChild("PlayerGui"),"PlayerGui missing")
local function status(text) if not state.closed then hint.Text=text end;print("[zero catalog] "..text) end
local function at(root,...)
    for _,name in ipairs({...}) do root=root and root:FindFirstChild(name) end;return root
end
local function assetId(value)
    if type(value)=="number" then return value>0 and value%1==0 and string.format("%.0f",value) or nil end
    if type(value)~="string" then return nil end
    return value:match("^rbxassetid://(%d+)$") or value:match("[?&]id=(%d+)") or value:match("^(%d+)$")
end
local function snapshot(value,seen)
    local ty=typeof(value)
    if ty=="nil" or ty=="boolean" or ty=="string" then return value end
    if ty=="number" then
        if value==value and math.abs(value)<math.huge then return value end
        return {Type="nonfinite-number",Value=tostring(value)}
    end
    if ty=="table" then
        seen=seen or {};if seen[value] then return {Type="reference",Id=seen[value]} end
        local count=0;for _ in pairs(seen) do count=count+1 end;seen[value]=count+1
        local out={Type="table",Id=count+1,Entries={}}
        for k,v in pairs(value) do out.Entries[#out.Entries+1]={Key=snapshot(k,seen),Value=snapshot(v,seen)} end
        return out
    end
    if ty=="Instance" then return {Type=ty,Class=value.ClassName,Path=value:GetFullName()} end
    return {Type=ty,Value=tostring(value)}
end
function state.save()
    assert(state.report and not state.pending,"Сначала дождись чтения каталогов")
    state.path=state.path or("zero_jjs_animation_catalog_"..os.time().."_"..Http:GenerateGUID(false):gsub("[^%w]","")..".json")
    local raw=Http:JSONEncode(state.report);writefile(state.path,raw)
    assert(readfile(state.path)==raw,"Не прошла проверка сохранения")
    state.saved=true;status("Сохранено: "..state.path..". Пришли этот JSON. Повторять запись навыка не нужно.")
end
function state.read()
    assert(not state.started,"Каталоги уже прочитаны или запрос выполнен; используй повтор сохранения")
    state.started=true;state.pending=true
    local report={Format="ZeroJJSAnimationCatalogV1",Version="0.1.0",PlaceId=game.PlaceId,PlaceVersion=game.PlaceVersion,
        OutgoingRequests=0,Hooks=false,SkillsPlayed=0,FullMovesetRecovered=false,NativeAnimations={},Emotes={},Errors={}}
    state.report=report;status("Читаю ListData.AnimList и штатный EmoteList…")
    local ok,err=pcall(function()
        local data=require(assert(at(RS,"Modules","ListData"),"ListData missing"))
        assert(type(data.AnimList)=="table","AnimList missing")
        for category,group in pairs(data.AnimList) do
            if type(category)=="number" and category>0 and category%1==0 and type(group)=="table" then
                -- Native lists may be sparse; ipairs would miss later entries.
                for index,animation in pairs(group) do
                    if type(index)=="number" and index>0 and index%1==0 then
                        local good,row=pcall(function()
                            return {Use={category,index},AnimationId=animation.AnimationId,
                                AssetId=assetId(animation.AnimationId),Path=animation:GetFullName()}
                        end)
                        if good then report.NativeAnimations[#report.NativeAnimations+1]=row
                        else report.Errors[#report.Errors+1]="AnimList "..category..":"..index..": "..tostring(row) end
                    end
                end
            end
        end
    end)
    if not ok then report.Errors[#report.Errors+1]="ListData: "..tostring(err) end
    local good,value=pcall(function()
        local remote=assert(at(RS,"Remotes","EmoteList"),"EmoteList missing")
        assert(remote:IsA("RemoteFunction"),"EmoteList is not RemoteFunction")
        report.OutgoingRequests=report.OutgoingRequests+1
        return remote:InvokeServer()
    end)
    if good then
        report.EmoteListRaw=snapshot(value)
        if type(value)=="table" then
            for name,id in pairs(value) do
                if type(name)=="string" then report.Emotes[#report.Emotes+1]={Name=name,AssetId=assetId(id),Raw=snapshot(id)} end
            end
        else report.Errors[#report.Errors+1]="EmoteList вернул не таблицу" end
    else report.Errors[#report.Errors+1]="EmoteList: "..tostring(value) end
    state.pending=false
    status("Прочитано: AnimList "..#report.NativeAnimations..", Emotes "..#report.Emotes..". Сохраняю…")
    state.save()
end
local function call(fn)
    local ok,err=pcall(fn);if not ok then status("Ошибка: "..tostring(err)) end
end
readButton.MouseButton1Click:Connect(function() call(state.read) end)
saveButton.MouseButton1Click:Connect(function() call(state.save) end)
closeButton.MouseButton1Click:Connect(function() state.closed=true;gui:Destroy() end)
status("Готово. Нажми «Прочитать каталоги и сохранить». Запрос EmoteList выполняется только один раз.")
return state
