-- Read-only motion/health observations. No damage/hitbox/branch inference.
assert(game.PlaceId==9391468976,"zero: открой Jujutsu Shenanigans")
assert(type(readfile)=="function" and type(writefile)=="function","zero: нужны readfile/writefile")
local env=type(getgenv)=="function" and getgenv() or _G
assert(not(env.ZeroJJSSessionRecorder and env.ZeroJJSSessionRecorder.active),"zero: сначала закончи и сохрани обычную запись")
assert(not(env.ZeroJJSMechanicsRecorder and not env.ZeroJJSMechanicsRecorder.closed),"zero: закрой прежнюю панель механики")
local Http=game:GetService("HttpService")
local RS=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
local player=assert(game:GetService("Players").LocalPlayer)
local state={active=false,closed=false,connections={}};env.ZeroJJSMechanicsRecorder=state
local gui=Instance.new("ScreenGui");gui.Name="ZeroJJSMechanicsRecorder";gui.ResetOnSpawn=false;gui.DisplayOrder=124
local panel=Instance.new("Frame");panel.Size=UDim2.fromOffset(620,330);panel.Position=UDim2.fromOffset(20,20)
panel.BackgroundColor3=Color3.fromRGB(20,23,30);panel.Parent=gui
local function widget(class,text,y,h)
 local o=Instance.new(class);o.Size=UDim2.fromOffset(600,h);o.Position=UDim2.fromOffset(10,y)
 o.BackgroundColor3=Color3.fromRGB(43,68,59);o.TextColor3=Color3.new(1,1,1);o.Font=Enum.Font.Gotham
 o.TextSize=14;o.TextWrapped=true;o.Text=text;o.Parent=panel;return o
end
widget("TextLabel","zero | Движение, снаряды и здоровье 0.2.1",8,32)
local hint=widget("TextLabel","Экипируй ОРИГИНАЛ из Workshop. Для проверки попадания поставь обычный манекен перед собой. После ГОТОВО используй только один навык.",46,100)
local count=widget("TextLabel","Запись выключена",152,26)
local startButton=widget("TextButton","1. Начать запись механики",186,32)
local stopButton=widget("TextButton","2. Закончить и сохранить",224,32)
local saveButton=widget("TextButton","Повторить сохранение",262,26)
local closeButton=widget("TextButton","Закрыть",294,26)
gui.Parent=assert(player:FindFirstChild("PlayerGui"),"PlayerGui missing")
local function status(s)if not state.closed then hint.Text=s end;print("[zero mechanics] "..s)end
local function at(root,...)
 for _,name in ipairs({...})do root=root and root:FindFirstChild(name)end;return root
end
local function listen(signal,fn)state.connections[#state.connections+1]=signal:Connect(fn)end
local function disconnect()for _,c in ipairs(state.connections)do c:Disconnect()end;state.connections={}end
local function now()return os.clock()-state.clock end
local function errorRow(stage,err)
 local r=state.report;r.Errors[stage..": "..tostring(err)]=(r.Errors[stage..": "..tostring(err)] or 0)+1
end
local function safely(stage,fn,...)
 local ok,err=pcall(fn,...);if not ok then errorRow(stage,err)end
end
local function objectId(object)
 if not state.ids[object]then state.serial=state.serial+1;state.ids[object]=state.serial end
 return state.ids[object]
end
local function snapshot(root)
 local seen,queue={},{};local serial=0
 local pack
 pack=function(v)
  local ty=typeof(v)
  if ty=="nil"then return {Type="nil"}end
  if ty=="number"then
   if v==v and math.abs(v)<math.huge then return v end
   return {Type="nonfinite-number",Value=tostring(v)}
  end
  if ty=="string"then
   local ok,n=pcall(utf8.len,v);if ok and n then return v end
   local bytes={};for i=1,#v do bytes[i]=v:byte(i)end;return {Type="binary-string",Bytes=bytes}
  end
  if ty=="boolean"then return v end
  if ty=="table"then
   if seen[v]then return {Type="table-reference",Id=seen[v]}end
   serial=serial+1;seen[v]=serial;local out={Type="table",Id=serial,Entries={}}
   queue[#queue+1]={Value=v,Out=out};return out
  end
  if ty=="Instance"then
   local info=state.parts[v]
   return {Type=ty,ObjectId=objectId(v),TrackId=info and info.Current and info.Current.Id,
    Class=v.ClassName,Path=v:GetFullName(),Name=v.Name}
  end
  if ty=="Vector3"then return {Type=ty,Values={pack(v.X),pack(v.Y),pack(v.Z)}}end
  if ty=="CFrame"then
   local values={v:GetComponents()};for i,n in ipairs(values)do values[i]=pack(n)end
   return {Type=ty,Values=values}
  end
  if ty=="Color3"then return {Type=ty,Values={pack(v.R),pack(v.G),pack(v.B)}}end
  return {Type=ty,Value=tostring(v)}
 end
 local result=pack(root);local index=1
 while index<=#queue do
  local w=queue[index];index=index+1
  for k,v in next,w.Value do w.Out.Entries[#w.Out.Entries+1]={Key=pack(k),Value=pack(v)}end
 end
 return result
end
local forceFields={BodyVelocity={"Velocity","MaxForce","P"},BodyPosition={"Position","MaxForce","P","D"},
 LinearVelocity={"VectorVelocity","RelativeTo","VelocityConstraintMode","MaxForce"},
 VectorForce={"Force","RelativeTo","ApplyAtCenterOfMass"},AlignPosition={"Position","MaxForce","MaxVelocity","Responsiveness"}}
local function partPose(part)
 local forces={}
 for _,child in ipairs(part:GetChildren())do
  local fields=forceFields[child.ClassName]
  if fields then
   local values={};for _,key in ipairs(fields)do local ok,v=pcall(function()return child[key]end);if ok then values[key]=v end end
   forces[#forces+1]={Object=child,Properties=values}
  end
 end
 return {Parent=part.Parent,ParentPresent=part.Parent~=nil,CFrame=part.CFrame,LinearVelocity=part.AssemblyLinearVelocity,AngularVelocity=part.AssemblyAngularVelocity,
  Size=part.Size,Anchored=part.Anchored,CanCollide=part.CanCollide,CanQuery=part.CanQuery,CanTouch=part.CanTouch,
  Transparency=part.Transparency,Attributes=part:GetAttributes(),Forces=forces}
end
local function samplePart(part,event)
 local info=state.parts[part];local row=info and info.Current
 if not row then return end
 row.Samples[#row.Samples+1]={Time=now(),Event=event,State=snapshot(partPose(part))}
end
local function endPart(part,event)
 local info=state.parts[part];local row=info and info.Current
 if not row then return end
 safely("Final projectile pose",samplePart,part,event)
 row.EndedAt=now();row.EndReason=event;info.Current=nil
end
local function watchPart(part,baseline)
 if not part:IsA("BasePart")then return end
 local info=state.parts[part]
 if not info then info={Epoch=0};state.parts[part]=info end
 if info.Current then return end
 info.Epoch=info.Epoch+1
 local row={Id=#state.report.Projectiles+1,ObjectId=objectId(part),Epoch=info.Epoch,Path=part:GetFullName(),
  AlreadyPresent=baseline==true,ObservedAt=now(),Samples={},Forces={},Associations={}}
 state.report.Projectiles[#state.report.Projectiles+1]=row;info.Current=row
 samplePart(part,"observed")
 local function force(child)
  local fields=forceFields[child.ClassName];if not fields then return end
  local values={};for _,key in ipairs(fields)do local ok,v=pcall(function()return child[key]end);if ok then values[key]=v end end
  row.Forces[#row.Forces+1]={Time=now(),Object=snapshot(child),Properties=snapshot(values)}
 end
 for _,child in ipairs(part:GetChildren())do force(child)end
 if not info.Bound then
  info.Bound=true
  listen(part.AncestryChanged,function()
   if not state.active then return end
   if part.Parent==nil then endPart(part,"parent-nil")
   elseif not part:IsDescendantOf(workspace)then endPart(part,"left-workspace")
   elseif info.Current and state.bullets and not part:IsDescendantOf(state.bullets)then
    info.Current.LeftBulletsAt=info.Current.LeftBulletsAt or now()
    endPart(part,"left-bullets")
   end
  end)
  if part.Destroying then listen(part.Destroying,function()if state.active then endPart(part,"destroying")end end)end
  listen(part.AttributeChanged,function()if state.active then safely("Projectile attributes",samplePart,part,"attributes")end end)
  listen(part.ChildAdded,function(child)if state.active then safely("Projectile force",function()
   local current=info.Current;if not current then return end
   local fields=forceFields[child.ClassName];if not fields then return end
   local values={};for _,key in ipairs(fields)do local ok,v=pcall(function()return child[key]end);if ok then values[key]=v end end
   current.Forces[#current.Forces+1]={Time=now(),Object=snapshot(child),Properties=snapshot(values)}
  end)end end)
 end
end
local function modelPose(model)
 local root=at(model,"HumanoidRootPart")or model.PrimaryPart
 return {Object=model,CFrame=root and root.CFrame,LinearVelocity=root and root.AssemblyLinearVelocity,
  Attributes=model:GetAttributes(),InfoAttributes=at(model,"Info")and at(model,"Info"):GetAttributes()}
end
local function watchHumanoid(humanoid)
 if not humanoid:IsA("Humanoid")or state.humanoids[humanoid]then return end
 local model=humanoid.Parent;if not model or not model:IsA("Model")then return end
 local row={ObjectId=objectId(humanoid),Path=humanoid:GetFullName(),Model=snapshot(model),InitialHealth=snapshot(humanoid.Health),
  MaxHealth=snapshot(humanoid.MaxHealth),IsCaster=model==player.Character,ObservedAt=now(),Frames={}}
 state.report.Targets[#state.report.Targets+1]=row;state.humanoids[humanoid]=row
 state.targetModels[model]=row
 local last=humanoid.Health
 listen(humanoid.HealthChanged,function(health)
  if not state.active then return end
  safely("Health event",function()
   state.report.HealthChanges[#state.report.HealthChanges+1]={Time=now(),ObjectId=row.ObjectId,From=snapshot(last),To=snapshot(health),
    Delta=snapshot(health-last),Target=snapshot(modelPose(model)),Caster=player.Character and snapshot(modelPose(player.Character)),
    Attribution="not inferred"};last=health
  end)
 end)
end
-- These are different observation paths: Custom FX actors are scoped as before;
-- combat messages retain every argument because Effects may start with a table,
-- not the caster. In particular, DamageCounter has its subtype in argument 2.
local channelKinds={
 CustomService={FX="presentation",FX2="presentation",PARTICLE="presentation",PARTICLE2="presentation",SFX="presentation",SFX2="presentation",LOOK="presentation"},
 HitboxService={Hitbox="combat"},HandicapService={Effects="combat"},
}
local function installChannels()
 local services=assert(at(RS,"Knit","Knit","Services"),"Knit Services missing")
 local watched={};local coverage={}
 for service,kinds in pairs(channelKinds)do for channel in pairs(kinds)do
  local row={Service=service,Channel=channel,ServiceFound=at(services,service)~=nil,
   RemotesFound=0,Subscriptions=0,Events=0,Recorded=0,Paths={},Errors={}}
  coverage[service.."."..channel]=row;state.report.ChannelCoverage[#state.report.ChannelCoverage+1]=row
 end end
 local function subscribe(remote)
  if watched[remote]then return end
  local ancestor=remote
  while ancestor and ancestor.Parent~=services do ancestor=ancestor.Parent end
  local kinds=ancestor and channelKinds[ancestor.Name]
  local kind=kinds and kinds[remote.Name]
  if not kind then return end
  if not(remote:IsA("RemoteEvent")or remote:IsA("UnreliableRemoteEvent")or remote:IsA("RemoteFunction"))then return end
  watched[remote]=true
  local row=coverage[ancestor.Name.."."..remote.Name];row.ServiceFound=true;row.RemotesFound=row.RemotesFound+1
  local path=remote:GetFullName();row.Paths[#row.Paths+1]=path
  if remote:IsA("RemoteFunction")then
   row.Errors[#row.Errors+1]="RemoteFunction is not observed; callbacks/responses are unchanged"
   return
  end
  local ok,err=pcall(function()
   listen(remote.OnClientEvent,function(...)
    if not state.active then return end
    local args=table.pack(...);local received=now();row.Events=row.Events+1
    safely("Packet "..path,function()
     if kind=="combat"then
      local event={Time=received,Channel=path,Service=ancestor.Name,Name=remote.Name,
       ArgumentCount=args.n,Arguments=snapshot(args),Attribution="not inferred"}
      if ancestor.Name=="HandicapService"and type(args[2])=="string"then event.Subtype=args[2]end
      -- Preserve this as a client sphere request, never an inferred native HITBOX.
      if ancestor.Name=="HitboxService"then event.Interpretation="client sphere request; original SkillBuilder node not established"end
      state.report.MechanicEvents[#state.report.MechanicEvents+1]=event
     else
      local actor,data=args[1],args[2]
      local own=player.Character~=nil and actor==player.Character
      local candidate=typeof(actor)=="Instance"and state.bullets and actor:IsDescendantOf(state.bullets)
      local target=state.targetModels[actor]
      if not own and not candidate and not target then return end
      if candidate and actor:IsA("BasePart")then watchPart(actor,false)end
      local info=state.parts[actor];local projectile=info and info.Current
      local evidence=type(data)=="table"and type(data.DONE_FOR)=="table"and data.DONE_FOR[player.Character]==true
      if projectile then projectile.Associations[#projectile.Associations+1]={Time=received,Channel=remote.Name,OwnCharacterInDoneFor=evidence==true}end
      local extra={n=math.max(0,args.n-2)};for i=3,args.n do extra[i-2]=args[i]end
      local packet={Time=received,Channel=path,Actor=snapshot(actor),
       Association=own and"caster"or candidate and"projectile-candidate"or"observed-target-candidate",
       OwnCharacterInDoneFor=evidence==true,Arguments=snapshot({actor,data,Extra=extra})}
      if not own and not candidate and target then
       packet.TargetHealthObjectId=target.ObjectId;packet.Attribution="not inferred"
       state.report.TargetPackets[#state.report.TargetPackets+1]=packet
      else state.report.Packets[#state.report.Packets+1]=packet end
     end
     row.Recorded=row.Recorded+1
    end)
   end)
  end)
  if ok then row.Subscriptions=row.Subscriptions+1;state.report.Subscriptions[#state.report.Subscriptions+1]=path
  else row.Errors[#row.Errors+1]=tostring(err);errorRow("Subscribe "..path,err)end
 end
 listen(services.DescendantAdded,function(object)
  if not state.active then return end
  if object.Parent==services and channelKinds[object.Name]then
   for channel in pairs(channelKinds[object.Name])do coverage[object.Name.."."..channel].ServiceFound=true end
  end
  subscribe(object)
  -- A service subtree can be parented after its children have been constructed.
  for _,child in ipairs(object:GetDescendants())do subscribe(child)end
 end)
 for _,object in ipairs(services:GetDescendants())do subscribe(object)end
end
function state.save()
 assert(state.report and not state.active,"Сначала закончи запись")
 state.path=state.path or("zero_jjs_mechanics_"..os.time().."_"..Http:GenerateGUID(false):gsub("[^%w]","")..".json")
 local raw=Http:JSONEncode(state.report);writefile(state.path,raw);assert(readfile(state.path)==raw,"Проверка записи не прошла")
 state.saved=true;status("Сохранено: "..state.path..". Пришли JSON; код механик пока не генерируется.")
end
function state.stop()
 assert(state.active,"Запись не включена")
 for part,info in pairs(state.parts)do if info.Current then safely("Final projectile pose",samplePart,part,"record-stop")end end
 state.active=false;state.report.Duration=now()
 for _,info in pairs(state.parts)do if info.Current then info.Current.RecordEndedAt=state.report.Duration end end
 disconnect();state.save()
end
function state.start()
 assert(not state.active and(not state.report or state.saved),"Сначала закончи и сохрани предыдущую запись")
 assert(not(env.ZeroJJSSessionRecorder and env.ZeroJJSSessionRecorder.active),"Сначала останови обычный рекордер")
 state.ids={};state.serial=0;state.parts={};state.humanoids={};state.targetModels={};state.clock=os.clock();state.path=nil;state.saved=false;state.ready=false;state.counterAt=nil
 state.report={Format="ZeroJJSMechanicsRecordingV1",Version="0.2.1",PlaceId=game.PlaceId,PlaceVersion=game.PlaceVersion,
  GameEdits=0,OutgoingRequests=0,Hooks=false,OriginalMovesetRecovered=false,GameplayRecovered=false,
  Projectiles={},Targets={},CasterFrames={},HealthChanges={},Packets={},TargetPackets={},MechanicEvents={},ChannelCoverage={},Inputs={},Errors={},Subscriptions={},
  TargetPacketScope="Observed Humanoid models; candidate effects preserve actor/health links, source ability not inferred",
  CombatScope="HitboxService.Hitbox and HandicapService.Effects, all incoming actors; no source attribution or native node inference",
  TargetDiscovery="Workspace Humanoids; observed deltas are not attributed to this skill",
  ProjectileScope="Workspace.Bullets BaseParts and their observed lifetimes; ownership only recorded as evidence"}
 state.active=true
 local ok,err=pcall(function()
  local moveset=at(player.Character,"Moveset");local entries={}
  if moveset then for _,child in ipairs(moveset:GetChildren())do
   local value;if child:IsA("ValueBase")then value=child.Value end
   entries[#entries+1]={Object=child,Name=child.Name,Value=value,Attributes=child:GetAttributes()}
  end end
  state.report.CasterMoveset=snapshot(entries)
  state.bullets=workspace:FindFirstChild("Bullets");state.report.BulletsFound=state.bullets~=nil
  if state.bullets then
   for _,part in ipairs(state.bullets:GetDescendants())do safely("Initial projectile",watchPart,part,true)end
   listen(state.bullets.DescendantAdded,function(part)if state.active then safely("New projectile",watchPart,part,false)end end)
  end
  for _,object in ipairs(workspace:GetDescendants())do if object:IsA("Humanoid")then safely("Initial target",watchHumanoid,object)end end
  listen(workspace.DescendantAdded,function(object)if state.active and object:IsA("Humanoid")then safely("New target",watchHumanoid,object)end end)
  installChannels()
  local inputOK,inputErr=pcall(function()
   local input=game:GetService("UserInputService")
   local keys={One=true,Two=true,Three=true,Four=true,R=true,G=true,Q=true,F=true,Space=true}
   local function observe(event,value,processed)
    if not state.active or not state.ready or input:GetFocusedTextBox()~=nil then return end
    local key=value.KeyCode.Name;local ty=value.UserInputType.Name
    if keys[key]or ty=="MouseButton1"or ty=="MouseButton2"then
     state.report.Inputs[#state.report.Inputs+1]={Time=now(),Event=event,Key=key,InputType=ty,Processed=processed==true}
    end
   end
   listen(input.InputBegan,function(v,p)observe("began",v,p)end)
   listen(input.InputEnded,function(v,p)observe("ended",v,p)end)
   state.report.InputConnected=true
  end)
  if not inputOK then errorRow("Input unavailable",inputErr)end
  listen(Run.Heartbeat,function()
   if not state.active then return end
   if player.Character then safely("Caster frame",function()
    state.report.CasterFrames[#state.report.CasterFrames+1]={Time=now(),State=snapshot(modelPose(player.Character))}
   end)end
   for part,info in pairs(state.parts)do if info.Current then safely("Projectile frame",samplePart,part,"heartbeat")end end
   for humanoid,row in pairs(state.humanoids)do if humanoid.Parent then safely("Target frame",function()
    row.Frames[#row.Frames+1]={Time=now(),Health=snapshot(humanoid.Health),MaxHealth=snapshot(humanoid.MaxHealth),State=snapshot(modelPose(humanoid.Parent))}
   end)end end
   local time=now();if time-(state.counterAt or-1)>0.25 then
    count.Text="Снарядов: "..#state.report.Projectiles.." · HP: "..#state.report.HealthChanges.." · FX: "..#state.report.Packets.." · цели: "..#state.report.TargetPackets.." · механика: "..#state.report.MechanicEvents;state.counterAt=time
   end
  end)
 end)
 if not ok then state.active=false;state.report.Incomplete=true;disconnect();errorRow("Setup",err);error(err,0)end
 state.ready=true;state.report.ReadyAt=now()
 status("ГОТОВО. Оригинальный навык 1 — один раз в сторону манекена. После конца приёма нажми 2. Постоянную ауру ждать не нужно.")
end
local function call(fn)local ok,err=pcall(fn);if not ok then status("Ошибка: "..tostring(err)..". Данные остаются в памяти.")end end
startButton.MouseButton1Click:Connect(function()call(state.start)end)
stopButton.MouseButton1Click:Connect(function()call(state.stop)end)
saveButton.MouseButton1Click:Connect(function()call(state.save)end)
closeButton.MouseButton1Click:Connect(function()call(function()
 assert(not state.active,"Сначала закончи запись");assert(state.saved or not state.report,"Сначала сохрани отчёт")
 disconnect();state.closed=true;gui:Destroy()
 state.ids={};state.parts={};state.humanoids={};state.targetModels={}
end)end)
return state
