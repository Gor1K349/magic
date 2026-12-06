-- Focused source inspection. Reads client scripts; never requires them or calls remotes.
-- Roblox traversal: https://create.roblox.com/docs/reference/engine/classes/Instance
-- decompile is a Potassium extension; returned text is not assumed to be exact source.
assert(game.PlaceId==9391468976,"zero: открой Jujutsu Shenanigans")
assert(type(writefile)=="function" and type(readfile)=="function","zero: нужны writefile/readfile")
local Http=game:GetService("HttpService")
local player=assert(game:GetService("Players").LocalPlayer,"Client required")
local function at(root,...)
    for _,name in ipairs({...}) do root=root and root:FindFirstChild(name) end
    return root
end
local report={Format="ZeroJJSWorkshopRuntimeProbeV1",Version="0.1.1",Time=os.time(),PlaceId=game.PlaceId,
    PlaceVersion=game.PlaceVersion,Passive=true,OutgoingRequests=0,LimitsDisabled=true,Roots={},Scripts={},Sources={},Errors={}}
local function packText(value)
    local ok,n=pcall(utf8.len,value)
    if ok and n then return value end
    local bytes={};for i=1,#value do bytes[i]=string.byte(value,i) end
    return {Type="bytes",Bytes=bytes,ByteLength=#value}
end
local visited={}
local function interesting(object,path)
    local name=string.lower(object.Name)
    local parent=object.Parent
    if (name=="character" or name=="properties") and parent and parent.Name=="Main"
        and parent.Parent and parent.Parent.Name=="BuildTools" then return true end
    for _,token in ipairs({"custom","skill","build","logic"}) do
        if name:find(token,1,true) then return true end
    end
    if name=="charactercontroller" then return true end
    -- Native editor commonly places Main/Handle scripts beneath a Build/Skill GUI or tool.
    if name=="main" or name:find("handle",1,true) then
        path=string.lower(path)
        return path:find("build",1,true)~=nil or path:find("skill",1,true)~=nil
    end
    return false
end
local function walk(label,root)
    report.Roots[#report.Roots+1]={Name=label,Found=root~=nil}
    if not root then return end
    local stack={root};local count=0
    while #stack>0 do
        local object=table.remove(stack)
        if not visited[object] then
            visited[object]=true;count=count+1
            if object:IsA("ModuleScript") or object:IsA("LocalScript") then
                local path=object:GetFullName()
                local row={Path=packText(path),Name=packText(object.Name),Class=object.ClassName,Selected=interesting(object,path)}
                report.Scripts[#report.Scripts+1]=row
                if row.Selected then
                    local entry={Path=row.Path,Name=row.Name}
                    report.Sources[#report.Sources+1]=entry
                    if type(decompile)~="function" then entry.Status="decompile-unavailable"
                    else
                        print("[zero runtime] Чтение "..path)
                        local ok,source=pcall(decompile,object)
                        if ok and type(source)=="string" and #source>0 then
                            entry.Status="returned-text";entry.Bytes=#source;entry.Source=packText(source)
                        else entry.Status="error";entry.Error=packText(tostring(source)) end
                    end
                end
            end
            local children=object:GetChildren()
            for i=#children,1,-1 do stack[#stack+1]=children[i] end
            if count%150==0 then task.wait() end
        end
    end
end
local playerGui=player:FindFirstChild("PlayerGui")
report.BuildToolsFound=at(playerGui,"BuildTools","Main")~=nil
if not report.BuildToolsFound then
    print("[zero runtime] BuildTools сейчас отсутствует. Открой штатный редактор строительства/SkillBuilder и запусти проверку снова.")
end
walk("Controllers",at(player,"PlayerScripts","Controllers"))
walk("PlayerGui",player:FindFirstChild("PlayerGui"))
walk("Backpack",player:FindFirstChild("Backpack"))
walk("Character",player.Character)
local raw=Http:JSONEncode(report)
local name="zero_jjs_workshop_runtime_"..os.time().."_"..Http:GenerateGUID(false):gsub("-","")..".json"
if type(isfile)=="function" then assert(not isfile(name),"Имя файла уже занято") end
writefile(name,raw);assert(readfile(name)==raw,"Проверка записи чтением не прошла")
print("[zero runtime] Сохранено: "..name..". Выбрано исходников: "..#report.Sources..". Пришли этот JSON.")
