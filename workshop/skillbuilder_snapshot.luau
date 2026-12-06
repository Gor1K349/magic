-- Read-only, explicitly scoped SkillBuilder inventory; not a server-code dump.
assert(game.PlaceId==9391468976,"zero: открой Jujutsu Shenanigans")
assert(type(readfile)=="function" and type(writefile)=="function","zero: нужны readfile/writefile")
local env=type(getgenv)=="function" and getgenv() or _G
assert(not(env.ZeroJJSSessionRecorder and env.ZeroJJSSessionRecorder.active),"zero: сначала закончи и сохрани запись")
assert(not(env.ZeroJJSSkillBuilderSnapshot and not env.ZeroJJSSkillBuilderSnapshot.closed),"zero: закрой прежнюю панель снимка")
local RS=game:GetService("ReplicatedStorage")
local Http=game:GetService("HttpService")
local player=assert(game:GetService("Players").LocalPlayer)
local state={started=false,pending=false,closed=false};env.ZeroJJSSkillBuilderSnapshot=state
local gui=Instance.new("ScreenGui");gui.Name="ZeroJJSSkillBuilderSnapshot";gui.ResetOnSpawn=false;gui.DisplayOrder=123
local panel=Instance.new("Frame");panel.Size=UDim2.fromOffset(610,300);panel.Position=UDim2.fromOffset(20,20)
panel.BackgroundColor3=Color3.fromRGB(20,23,30);panel.Parent=gui
local function widget(class,text,y,h)
 local o=Instance.new(class);o.Size=UDim2.fromOffset(590,h);o.Position=UDim2.fromOffset(10,y)
 o.BackgroundColor3=Color3.fromRGB(43,68,59);o.TextColor3=Color3.new(1,1,1);o.Font=Enum.Font.Gotham
 o.TextSize=14;o.TextWrapped=true;o.Text=text;o.Parent=panel;return o
end
widget("TextLabel","zero | Данные SkillBuilder 0.1",8,32)
local hint=widget("TextLabel","Включи Build Mode и открой SkillBuilder. Читаются доступные схемы, клиентские исходники и Character.Dict. Один штатный запрос EmoteList.",46,110)
local readButton=widget("TextButton","Прочитать данные и сохранить",164,36)
local saveButton=widget("TextButton","Повторить сохранение",208,32)
local closeButton=widget("TextButton","Закрыть",248,32)
gui.Parent=assert(player:FindFirstChild("PlayerGui"),"PlayerGui missing")
local function status(text) if not state.closed then hint.Text=text end;print("[zero skillbuilder] "..text) end
local function at(root,...)
 for _,name in ipairs({...}) do root=root and root:FindFirstChild(name) end;return root
end
local function text(value)
 local good,length=pcall(utf8.len,value)
 if good and length then return value end
 local bytes={};for i=1,#value do bytes[i]=string.byte(value,i) end
 return {Type="binary-string",ByteLength=#value,Bytes=bytes}
end
local function snapshot(root)
 local seen,queue={},{};local serial=0
 local pack
 pack=function(v)
  local ty=typeof(v)
  if ty=="nil" then return {Type="nil"} end
  if ty=="string" then return text(v) end
  if ty=="boolean" then return v end
  if ty=="number" then
   if v==v and math.abs(v)<math.huge then return v end
   return {Type="nonfinite-number",Value=tostring(v)}
  end
  if ty=="table" then
   if seen[v] then return {Type="table-reference",Id=seen[v]} end
   serial=serial+1;seen[v]=serial
   local out={Type="table",Id=serial,Entries={}};queue[#queue+1]={Value=v,Out=out};return out
  end
  if ty=="Instance" then
   local out={Type=ty,Class=v.ClassName,Path=text(v:GetFullName()),Name=text(v.Name)}
   if v:IsA("Animation") then out.AnimationId=text(v.AnimationId) end
   return out
  end
  if ty=="Vector3" then return {Type=ty,Values={v.X,v.Y,v.Z}} end
  if ty=="CFrame" then return {Type=ty,Values={v:GetComponents()}} end
  if ty=="Color3" then return {Type=ty,Values={v.R,v.G,v.B}} end
  if ty=="buffer" and type(buffer)=="table" and type(buffer.tostring)=="function" then return {Type=ty,Data=text(buffer.tostring(v))} end
  return {Type=ty,Value=text(tostring(v))}
 end
 local result=pack(root);local index=1
 while index<=#queue do
  local work=queue[index];index=index+1
  for k,v in next,work.Value do work.Out.Entries[#work.Out.Entries+1]={Key=pack(k),Value=pack(v)} end
 end
 return result
end
local function objectRow(object)
 local out={Path=text(object:GetFullName()),Name=text(object.Name),Class=object.ClassName,Attributes=snapshot(object:GetAttributes())}
 if object:IsA("ValueBase") then out.Value=snapshot(object.Value) end
 if object:IsA("GuiObject") then out.Visible=object.Visible;out.Active=object.Active;out.LayoutOrder=object.LayoutOrder end
 if object:IsA("ScreenGui") then out.Enabled=object.Enabled end
 if object:IsA("TextLabel") or object:IsA("TextButton") or object:IsA("TextBox") then out.Text=text(object.Text) end
 return out
end
local function descend(root,fn)
 if not root then return end
 local queue={root};local index=1
 while index<=#queue do
  local object=queue[index];index=index+1;fn(object)
  for _,child in ipairs(object:GetChildren()) do queue[#queue+1]=child end
  if index%100==0 then task.wait() end
 end
end
function state.save()
 assert(state.report and not state.pending,"Сначала дождись чтения")
 state.path=state.path or("zero_jjs_skillbuilder_snapshot_"..os.time().."_"..Http:GenerateGUID(false):gsub("[^%w]","")..".json")
 local raw=Http:JSONEncode(state.report);writefile(state.path,raw)
 assert(readfile(state.path)==raw,"Не прошла проверка сохранения")
 state.saved=true;status("Сохранено: "..state.path..". Пришли этот JSON. Все строки сохранены полностью.")
end
local function readSnapshot()
 assert(not state.started,"Снимок уже прочитан; для ошибки диска используй повтор сохранения")
 local buildTools=at(player,"PlayerGui","BuildTools")
 assert(buildTools and at(buildTools,"Main","Builder"),"Включи Build Mode и открой штатный SkillBuilder, затем нажми чтение ещё раз")
 state.started=true;state.pending=true
 local report={Format="ZeroJJSSkillBuilderSnapshotV1",Version="0.1.0",PlaceId=game.PlaceId,PlaceVersion=game.PlaceVersion,
  OutgoingRequests=0,Hooks=false,GameEdits=0,SkillsPlayed=0,OriginalMovesetRecovered=false,ServerProgramRecovered=false,
  DecompiledTextIsUnverified=true,
  Scope="BuildTools; SkillDefault/ListData/BuilderFX/Base64; matching shared scripts; named client controllers; accessible Logic.Character",
  EditorFound=true,Errors={},Sources={},ScriptInventory={},ModuleData={},EditorObjects={},Characters={},FunctionSchemas={}}
 state.report=report
 local function attempt(label,fn)
  local ok,value=pcall(fn)
  if not ok then report.Errors[#report.Errors+1]={Stage=label,Error=text(tostring(value))} end
  return ok,value
 end
 local selected,seen={},{}
 local function selectSource(object)
  if seen[object] or not(object:IsA("ModuleScript") or object:IsA("LocalScript")) then return end
  seen[object]=true;selected[#selected+1]=object
 end
 status("Читаю объекты редактора…")
 attempt("BuildTools",function()
  descend(buildTools,function(object)
   local ok,row=attempt("Editor object",function() return objectRow(object) end)
   if ok then report.EditorObjects[#report.EditorObjects+1]=row end
   selectSource(object)
  end)
 end)
 local shared=at(RS,"Modules")
 attempt("Shared inventory",function()
  descend(shared,function(object)
   if object:IsA("ModuleScript") or object:IsA("LocalScript") then
    local name=object.Name:lower()
    if name=="base64" or name=="listdata" or name:find("skill",1,true) or name:find("custom",1,true) or name:find("build",1,true) then selectSource(object) end
   end
  end)
 end)
 local controllers=at(player,"PlayerScripts","Controllers")
 local names={HandicapController=true,ToolController=true,MovementController=true,WorkshopController=true,HitboxController=true,FXController=true,EmoteController=true}
 attempt("Controllers",function() descend(controllers,function(object) if names[object.Name] then selectSource(object) end end) end)
 for _,name in ipairs({"SkillDefault","ListData","BuilderFX","Base64"}) do
  status("Читаю таблицу "..name.."…")
  local module=at(shared,name)
  if module then selectSource(module) end
  local ok,value=attempt("Module "..name,function() return require(assert(module,name.." missing")) end)
  if ok then
   local copied,data=attempt("Snapshot "..name,function() return snapshot(value) end)
   if copied then report.ModuleData[#report.ModuleData+1]={Name=name,Value=data} end
   if name=="SkillDefault" and type(value)=="table" and type(value.LineItems)=="table" then
    for kind,fields in pairs(value.LineItems) do report.FunctionSchemas[#report.FunctionSchemas+1]={Kind=kind,Fields=snapshot(fields)} end
   end
  end
 end
 attempt("Character definitions",function()
  local logic=workspace:FindFirstChild("Logic");report.LogicFound=logic~=nil
  if not logic then return end
  for _,object in ipairs(logic:GetChildren()) do
   if object.Name=="Character" and object:IsA("BasePart") then
    local row={Path=object:GetFullName(),Objects={}}
    report.Characters[#report.Characters+1]=row
    descend(object,function(child)
     local ok,data=attempt("Character object",function() return objectRow(child) end)
     if ok then row.Objects[#row.Objects+1]=data end
    end)
    local dict=object:GetAttribute("Dict")
    row.DictPresent=type(dict)=="string" and #dict>0
    if row.DictPresent then
     row.DictRaw=text(dict)
     local ok,data=attempt("Character Dict JSON",function() return Http:JSONDecode(dict) end)
     if ok then
      row.Definition=snapshot(data);row.DecodedEntries={}
      if type(data)=="table" then for key,entry in pairs(data) do
       if type(entry)=="table" and type(entry.DATA)=="string" then
        local good,body=attempt("Character DATA JSON",function() return Http:JSONDecode(entry.DATA) end)
        if good then row.DecodedEntries[#row.DecodedEntries+1]={Key=snapshot(key),Definition=snapshot(body)} end
       end
      end end
     end
    end
   end
  end
 end)
 for i,object in ipairs(selected) do
  local row={Path=object:GetFullName(),Name=object.Name,Class=object.ClassName}
  report.ScriptInventory[#report.ScriptInventory+1]=row
  status("Исходник "..i.." / "..#selected..": "..object.Name)
  local source={Path=row.Path,Name=row.Name};report.Sources[#report.Sources+1]=source
  if type(decompile)~="function" then source.Status="decompile-unavailable"
  else
   local ok,value=attempt("Source "..row.Path,function() return decompile(object) end)
   if ok and type(value)=="string" then source.Status="returned-text";source.Bytes=#value;source.Source=text(value)
   else source.Status="unavailable";source.ReturnType=typeof(value) end
  end
  task.wait()
 end
 status("Читаю EmoteList при доступном редакторе…")
 local ok,values=attempt("EmoteList",function()
  local remote=assert(at(RS,"Remotes","EmoteList"),"EmoteList missing")
  assert(remote:IsA("RemoteFunction"),"EmoteList is not RemoteFunction")
  report.OutgoingRequests=report.OutgoingRequests+1
  return table.pack(remote:InvokeServer())
 end)
 if ok then
  report.EmoteListResult={ReturnCount=values.n,FirstType=typeof(values[1]),Response=snapshot(values)}
  if type(values[1])~="table" then report.Errors[#report.Errors+1]={Stage="EmoteList",Error="Первый результат не таблица: "..typeof(values[1])} end
 end
 state.pending=false;state.save()
end
function state.read()
 assert(not state.pending,"Снимок уже читается")
 assert(not state.started,"Снимок уже прочитан; используй повтор сохранения")
 local ok,err=pcall(readSnapshot)
 if not ok then
  if state.pending and state.report then
   state.pending=false;state.report.Incomplete=true
   state.report.Errors[#state.report.Errors+1]={Stage="Interrupted snapshot",Error=text(tostring(err))}
  end
  error(err,0)
 end
end
local function call(fn)
 local ok,err=pcall(fn)
 if not ok then status("Ошибка: "..tostring(err)..(state.report and ". Доступные данные остаются в памяти." or "")) end
end
readButton.MouseButton1Click:Connect(function() call(state.read) end)
saveButton.MouseButton1Click:Connect(function() call(state.save) end)
closeButton.MouseButton1Click:Connect(function()
 call(function()
  assert(not state.pending,"Чтение ещё идёт; текущий этап показан выше")
  assert(state.saved or not state.started,"Сначала сохрани снимок")
  state.closed=true;gui:Destroy()
 end)
end)
status("Включи Build Mode, открой SkillBuilder и нажми «Прочитать данные и сохранить».")
return state
