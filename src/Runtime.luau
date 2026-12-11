-- zero JJS Builder 0.1.12; standalone, no upstream AutoBuilder code or UI library.
local PROFILE={PlaceId=9391468976,PlaceVersion=3695,Timeout=8,RetryCount=2,RecoveryPositionEpsilon=0.001}
local MODES={Normal={Delay=0.08,Window=1,Batch=1},Rapid={Delay=0.04,Window=2,Batch=16},Batch={Delay=0.03,Window=4,Batch=48}}
assert(game.PlaceId==PROFILE.PlaceId,"zero: открой Jujutsu Shenanigans")
assert(game.PlaceVersion==PROFILE.PlaceVersion,"zero: версия игры отличается от проверенного профиля 3695")
local env=type(getgenv)=="function"and getgenv()or _G
local old=env.ZeroJJSBuilder
assert(not(old and old.busy),"zero: сначала останови текущую постройку")
if old and old.close then old.close()end
assert(not(env.ZeroJJSLogicFix or(env.RobloxCore and env.RobloxCore.State and env.RobloxCore.State.isBuilding)),"zero: закрой панель старого исправления и останови старый AutoBuilder")
assert(type(readfile)=="function"and type(writefile)=="function","zero: нужны readfile/writefile")
local Http=game:GetService("HttpService")
local Players=game:GetService("Players")
local UIS=game:GetService("UserInputService")
local RS=game:GetService("ReplicatedStorage")
local Stats=game:GetService("Stats")
local player=assert(Players.LocalPlayer,"Client required")
local remote=assert(RS:WaitForChild("Remotes",10),"Remotes missing"):WaitForChild("BuildEvent",10)
assert(remote and remote:IsA("RemoteEvent"),"BuildEvent missing")
local modules=assert(RS:WaitForChild("Modules",10),"Modules missing")
local codec=require(assert(modules:WaitForChild("Base64",10),"Base64 missing"))
assert(type(codec.to_zstd)=="function","Base64.to_zstd missing")
local map=assert(workspace:FindFirstChild("Map"),"Workspace.Map missing")
local coreRoot=assert(map:FindFirstChild("Core"),"Map.Core missing"):FindFirstChild("Buildable")
local destructRoot=assert(map:FindFirstChild("Destructible"),"Map.Destructible missing"):FindFirstChild("Buildable")
local logicRoot=assert(workspace:FindFirstChild("Logic"),"Workspace.Logic missing")
assert(coreRoot and destructRoot,"Buildable folders missing")
local config={Mode="Batch",Delay=0.03,CopyLogicBlocks=true,SaveWorldPosition=true,OriginalPosition=true,PreviewEnabled=true,Offset={0,0,-25},Rotation=0,RollbackOnError=false,GroundSnap=false,RollbackPolicyVersion=2,MaxMemoryMB=8192,SkipUnsupportedParts=true,MaxObjects=0}
local configPath="zero_jjs_builder_config.json"
if type(isfile)=="function"and isfile(configPath)then
    local ok,saved=pcall(function()return Http:JSONDecode(readfile(configPath))end)
    if ok and type(saved)=="table"then
        if MODES[saved.Mode]then config.Mode=saved.Mode;config.Delay=MODES[saved.Mode].Delay end
        if type(saved.Delay)=="number"and saved.Delay>=0.01 and saved.Delay<=2 then config.Delay=saved.Delay end
        if type(saved.MaxMemoryMB)=="number"and(saved.MaxMemoryMB==0 or(saved.MaxMemoryMB>=512 and saved.MaxMemoryMB<=32768))then config.MaxMemoryMB=saved.MaxMemoryMB end
        if type(saved.MaxObjects)=="number"and saved.MaxObjects>=0 and saved.MaxObjects<math.huge and saved.MaxObjects%1==0 then config.MaxObjects=saved.MaxObjects end
        if type(saved.Rotation)=="number"and saved.Rotation==saved.Rotation and math.abs(saved.Rotation)<=36000 then config.Rotation=saved.Rotation end
        if type(saved.Offset)=="table"and #saved.Offset==3 then
            local valid=true;for _,n in ipairs(saved.Offset)do if type(n)~="number"or n~=n or math.abs(n)>100000 then valid=false end end
            if valid then config.Offset=saved.Offset end
        end
        for k,v in pairs(config)do
            if type(v)=="boolean"and type(saved[k])=="boolean"and(k~="RollbackOnError"or saved.RollbackPolicyVersion==2)then config[k]=saved[k]end
        end
    end
end
local state={currentBuildParts={},busy=false,paused=false,cancel=false,created={},data=nil,preview=nil,connections={},lastReport=nil}
env.ZeroJJSBuilder=state
local gui=Instance.new("ScreenGui")
gui.Name,gui.ResetOnSpawn,gui.DisplayOrder="ZeroJJSBuilder",false,104
local panel=Instance.new("Frame")
panel.Size,panel.Position=UDim2.fromOffset(530,600),UDim2.fromOffset(28,85)
panel.BackgroundColor3,panel.BorderSizePixel=Color3.fromRGB(20,23,30),0
panel.Parent=gui
local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(0,12);corner.Parent=panel
local function widget(parent,class,text,x,y,w,h)
    local v=Instance.new(class)
    v.Size,v.Position=UDim2.fromOffset(w,h),UDim2.fromOffset(x,y)
    v.BackgroundColor3,v.BorderSizePixel=Color3.fromRGB(43,49,62),0
    v.TextColor3,v.Font,v.TextSize=Color3.new(0.94,0.96,1),Enum.Font.Gotham,14
    v.Text,v.TextWrapped,v.Parent=text,true,parent
    return v
end
local title=widget(panel,"TextButton","zero | JJS Builder 0.1.12",14,10,406,34)
title.BackgroundTransparency=1
local minimizeButton=widget(panel,"TextButton","—",436,10,36,34)
local closeButton=widget(panel,"TextButton","×",478,10,36,34)
local restoreButton=widget(gui,"TextButton","zero | Открыть",28,85,150,42);restoreButton.Visible=false
local status=widget(panel,"TextLabel","Готово. Загрузи файл или сохрани текущую карту.",14,478,502,62)
status.BackgroundTransparency=1
local details=widget(panel,"TextLabel","",14,542,502,45);details.BackgroundTransparency=1
local bodies,tabs={},{ }
for i,name in ipairs({"Build","Stealer","Select","Photo","Compare","Options"})do
    tabs[name]=widget(panel,"TextButton",name,14+(i-1)*85,54,79,36)
    local body=Instance.new((name=="Options"or name=="Select")and"ScrollingFrame"or"Frame");body.Size,body.Position=UDim2.fromOffset(502,370),UDim2.fromOffset(14,100)
    if name=="Options"or name=="Select"then body.CanvasSize=UDim2.fromOffset(0,540);body.ScrollBarThickness=6;body.BorderSizePixel=0 end
    body.BackgroundTransparency,body.Visible,body.Parent=1,name=="Build",panel;bodies[name]=body
end
local function connect(signal,fn)local c=signal:Connect(fn);state.connections[#state.connections+1]=c;return c end
for name,b in pairs(tabs)do connect(b.MouseButton1Click,function()for n,body in pairs(bodies)do body.Visible=n==name end end)end
local function log(text)
    state.message=text
    if gui.Parent then status.Text=text end
    print("[zero builder] "..text)
end
local lastProgress=0
local lastCheckpoint=0
local Journal
local safeNumbers
local function checkpoint(force)
    if not state.job then return end
    if not force and os.clock()-lastCheckpoint<2 then return end
    lastCheckpoint=os.clock()
    if Journal then
        local saved,why=pcall(Journal.Save)
        if not saved then state.job.CheckpointError=tostring(why)end
    end
    state.job.Created=#state.created
    state.job.Running=state.busy and not state.finishing
    local ok,err=pcall(function()writefile("zero_jjs_live_report.json",Http:JSONEncode(safeNumbers and safeNumbers(state.job)or state.job))end)
    if not ok then warn("zero: live report write failed: "..tostring(err))end
end
local function progress(phase,i,n)
    local changed=state.phase~=phase
    state.phase=phase
    if state.job then state.job.Progress={Phase=phase,Done=i,Total=n}end
    if changed or os.clock()-lastProgress>0.15 or i==n then lastProgress=os.clock();log(phase..": "..i.." / "..n)end
    checkpoint(false)
end
local function cf(v)return CFrame.new(table.unpack(v))end
local function vec(v)return Vector3.new(table.unpack(v))end
local function color(v)return Color3.new(table.unpack(v))end
local function components(v)return {v:GetComponents()}end
local Logic
local function pack(v)
    local t=typeof(v)
    if t=="number"then return Logic.EncodeNumber(v)end
    if t=="CFrame"then return {type=t,values=components(v)}end
    if t=="Vector3"then return {type=t,values={v.X,v.Y,v.Z}}end
    if t=="Color3"then return {type=t,values={v.R,v.G,v.B}}end
    assert(t=="nil"or t=="boolean"or t=="number"or t=="string","Unsupported attribute: "..t)
    return v
end
local function cframeMatches(a,b)
    if typeof(a)~="CFrame"then return false end
    local aa,bb=components(a),components(b)
    for i=1,12 do if math.abs(aa[i]-bb[i])>(i<=3 and 0.025 or 0.001)then return false end end
    return true
end
Logic=makeLogicProfile({decode=function(s)return Http:JSONDecode(s)end,compress=function(s)return codec.to_zstd(s)end,cf=cf,vec=vec})
safeNumbers=function(value)
    if type(value)=="number"then return Logic.EncodeNumber(value)end
    if type(value)=="table"then for key,v in pairs(value)do value[key]=safeNumbers(v)end end
    return value
end
local function gate()
    if state.cleanup then return end
    if state.pauseRequested and not state.awaitingCommand and(state.pendingCreates or 0)==0 then
        state.pauseRequested=false;state.paused=true
        if state.onPauseReady then state.onPauseReady()end
        log("Пауза подтверждена: отправленные команды обработаны. Теперь можно выключить Build Mode.")
        checkpoint(true)
    end
    local start=os.clock()
    while state.paused and not state.cancel do task.wait(0.05)end
    if state.job then state.job.PausedSeconds=state.job.PausedSeconds+(os.clock()-start)end
    assert(not state.cancel,"Отменено пользователем")
end
local function activeClock()return os.clock()-(state.job and state.job.PausedSeconds or 0)end
local Memory=makeMemoryBudget({
    clock=os.clock,read=function()return Stats:GetTotalMemoryUsageMb()end,
    limit=function()return config.MaxMemoryMB end,job=function()return state.job end,
    pause=function(used,limit)
        state.paused=true
        if state.releaseCaches then state.releaseCaches()end
        if state.job then state.job.MemoryPause={UsedMB=used,LimitMB=limit}end
        if state.onMemoryPause then state.onMemoryPause()end
        log("Пауза по памяти: "..math.floor(used).." / "..limit.." MB. Options → лимит памяти, затем Pause / Resume. Объекты сохранены.")
        checkpoint(true)
    end,
})
local function awaitRead(predicate)
    local deadline=activeClock()+PROFILE.Timeout
    repeat
        gate()
        local ok,value=pcall(predicate)
        if ok and value then return true end
        task.wait()
    until activeClock()>=deadline
    return false
end
local nextSend=0
local function sendGate(args)
    gate()
    while not state.cleanup and args[1]~="Delete"and not Memory.Allow()do gate()end
end
local function send(args,beforeSend)
    sendGate(args)
    local delay=nextSend-os.clock()
    if delay>0 then task.wait(delay)end
    sendGate(args)
    local interval=math.max(config.Delay,state.job and state.job.AdaptiveDelay or 0)
    nextSend=os.clock()+interval
    if beforeSend then beforeSend()end
    remote:FireServer(table.unpack(args,1,args.n))
    if state.job then state.job.Commands=state.job.Commands+1 end
end
local function apply(label,args,predicate,allowUnconfirmed)
    local function execute()
    local selected=args[2]
    state.job.LastCommand={Label=label,Command=args[1],Property=args[1]=="LogicProp"and args[3]or nil,SelectionCount=type(selected)=="table"and #selected or 0}
    local already,correct=pcall(predicate)
    if already and correct then state.job.SkippedCommands=(state.job.SkippedCommands or 0)+1;return end
    for attempt=0,PROFILE.RetryCount do
        send(args)
        if awaitRead(predicate)then state.job.LastMismatch=nil;return end
        gate()
        -- These are absolute setters. Retry acknowledged/partially-applied batches
        -- one item at a time; never use this path for Create or toggle actions.
        local setters={Move=true,Color=true,Material=true,Transparency=true,Collide=true,Breakable=true,Neutral=true,Inputs=true,LogicProp=true}
        if attempt==0 and setters[args[1]]and type(selected)=="table"and #selected>1 then
            state.job.FallbackBatches=(state.job.FallbackBatches or 0)+1
            log(label..": проверяю установку свойств по одному блоку")
            for _,entry in ipairs(selected)do
                local single={n=args.n}
                for i=1,args.n do single[i]=args[i]end
                single[2]={entry};send(single)
            end
            if awaitRead(predicate)then state.job.LastMismatch=nil;return end
        end
        checkpoint(true)
        if attempt==PROFILE.RetryCount then break end
        state.job.AdaptiveDelay=math.min(0.5,math.max(0.05,state.job.AdaptiveDelay*2))
        state.job.Retries=state.job.Retries+1
        log(label..": нет подтверждения; замедление и повтор "..(attempt+1))
    end
    if allowUnconfirmed and args[1]=="LogicProp"then
        return false,{Reason="Server did not confirm property after bounded retries",Mismatch=state.job.LastMismatch}
    end
    error(label..": сервер не подтвердил изменение")
    end
    gate();state.awaitingCommand=true
    local ok,a,b=pcall(execute)
    state.awaitingCommand=false
    if not ok then error(a)end
    gate()
    return a,b
end
local function poseMatches(p,pose,size)return p.Parent and cframeMatches(p.CFrame,pose)and(p.Size-vec(size)).Magnitude<0.025 end
local function live(p)return p.Parent and(p:IsDescendantOf(coreRoot)or p:IsDescendantOf(destructRoot)or p.Parent==logicRoot)end
local function geometryMatches(p,record)
    local spec=Logic.GeometrySpec(record)
    if not(p.Parent and spec and p.ClassName==record.ClassName)then return false end
    if spec.Shape and p.Shape.Name~=spec.Shape then return false end
    if spec.TrussStyle and p.Style.Name~=(record.TrussStyle or spec.TrussStyle)then return false end
    return true
end
Journal=makeCheckpoint({
    placeId=game.PlaceId,placeVersion=game.PlaceVersion,jobId=game.JobId,
    token=function()return Http:GenerateGUID(false)end,now=os.time,
    read=readfile,write=writefile,encode=function(v)return Http:JSONEncode(v)end,decode=function(v)return Http:JSONDecode(v)end,
    components=components,live=live,
    pose=function(p)return components(p.CFrame),pack(p.Size).values end,
    tag=function(p,value)p:SetAttribute("ZeroJJSBuildSlot",value)end,
})
local function sound(p)local a=p:FindFirstChild("Core");return a and a:FindFirstChild("Sound")end
local function logicMatches(part,p,L)
    local function result(ok,actual,expected)
        if not ok and state.job then
            local function brief(value)
                if value==nil then return {Type="nil"}end
                if type(value)=="table"then return value end
                if type(value)=="string"and #value>200 then return {Type="string",Bytes=#value,Prefix=string.sub(value,1,96)}end
                return pack(value)
            end
            state.job.LastMismatch={Block=part.Name,Command=p.Command,Attribute=p.Attribute,Actual=brief(actual),Expected=brief(expected)}
        end
        return ok
    end
    if p.SoundProperty then local s=sound(part);local actual=s and s[p.SoundProperty];return result(s and L.Equal(actual,p.Expected)or false,actual,p.Expected)end
    if p.Destination then local d=part:FindFirstChild("Dest");return result(d and cframeMatches(d.CFrame,p.Value)or false,d and d.CFrame,p.Value)end
    if p.Attribute=="Des"then local actual=part:GetAttribute("Des");return result(cframeMatches(actual,p.Value),actual,p.Value)end
    local actual=pack(part:GetAttribute(p.Attribute))
    if p.Attribute=="Dict"then
        if actual==p.Expected then return true end
        if type(actual)~="string"then return result(false,actual,p.Expected)end
        if p.ComparedDict==actual then return result(p.ComparedEqual,actual,p.Expected)end
        if not p.DecodedExpected then p.DecodedExpected=Http:JSONDecode(p.Expected)end
        local ok,a=pcall(function()return Http:JSONDecode(actual)end)
        p.ComparedDict,p.ComparedEqual=actual,ok and L.Equal(a,p.DecodedExpected)
        return result(p.ComparedEqual,actual,p.Expected)
    end
    -- Preserve the native value for diagnostics; pack() above may create a table.
    return result(L.Equal(actual,p.Expected),part:GetAttribute(p.Attribute),p.Expected)
end
local createMany=makeCreateQueue({
    gate=gate,clock=activeClock,timeout=function()return PROFILE.Timeout end,sleep=function()task.wait()end,
    window=function()return MODES[config.Mode].Window end,
    pausing=function()return state.pauseRequested==true end,
    pendingChanged=function(count)state.pendingCreates=count end,
    subscribe=function(arrived)
        local connections={}
        for _,root in ipairs({coreRoot,destructRoot,logicRoot})do connections[#connections+1]=root.ChildAdded:Connect(arrived)end
        return function()for _,c in ipairs(connections)do c:Disconnect()end end
    end,
    matches=function(p,r)
        if not p:IsA("BasePart")or p.ClassName~=r.ClassName then return false end
        if r.Kind=="logic"then if p.Parent~=logicRoot or p.Name~=r.Name then return false end
        elseif p.Parent~=coreRoot and p.Parent~=destructRoot then return false end
        return(p.Position-r.CFrame.Position).Magnitude<0.025
    end,
    overlaps=function(a,b)return a.Kind==b.Kind and a.ClassName==b.ClassName and(a.CFrame.Position-b.CFrame.Position).Magnitude<0.06 end,
    create=function(r)send({n=3,"Create",r.Name,r.CFrame.Position},function()Journal.BeforeCreate(r)end)end,
    owned=function(p,r)
        state.created[#state.created+1]=p;state.job.ConfirmedCreated=(state.job.ConfirmedCreated or 0)+1
        Journal.Bind(p,r,true);state.currentBuildParts[p]=true
    end,
    progress=function(i,n)progress(state.phase or "Создание",i,n)end,
    unacknowledged=function(pending)
        state.job.PendingCreate={}
        for _,p in ipairs(pending)do
            state.job.PendingCreate[#state.job.PendingCreate+1]={Index=p.Index,Name=p.Request.Name,Kind=p.Request.Kind,Position=pack(p.Request.CFrame.Position)}
        end
    end,
})
local function candidates()
    local result={}
    for _,root in ipairs({coreRoot,destructRoot})do
        for _,p in ipairs(root:GetDescendants())do
            if p:IsA("BasePart")then result[#result+1]={Part=p,Kind="geometry",ClassName=p.ClassName,Name=p.Name,Tag=p:GetAttribute("ZeroJJSBuildSlot")}end
        end
    end
    for _,p in ipairs(logicRoot:GetChildren())do if p:IsA("BasePart")then result[#result+1]={Part=p,Kind="logic",ClassName=p.ClassName,Name=p.Name,Tag=p:GetAttribute("ZeroJJSBuildSlot")}end end
    return result
end
local function logicRead(p,plan)
    if plan.SoundProperty then local s=sound(p);return s and pack(s[plan.SoundProperty])end
    if plan.Destination then local d=p:FindFirstChild("Dest");return d and pack(d.CFrame)end
    return pack(p:GetAttribute(plan.Attribute))
end
local Reconcile=makeReconcile({
    cf=cf,vec=vec,color=color,pack=pack,gate=gate,apply=apply,progress=progress,live=live,
    compress=function(s)return codec.to_zstd(s)end,
    position=function(v)local p=v.Position;return {p.X,p.Y,p.Z}end,
    yield=function()task.wait()end,clock=os.clock,
    near=function(p,pose)return(p.Position-pose.Position).Magnitude<0.025 end,
    exactNear=function(p,pose)return(p.Position-pose.Position).Magnitude<=PROFILE.RecoveryPositionEpsilon end,
    initialGeometry=function(r)
        if r.Kind~="geometry"then return end
        local spec=Logic.GeometrySpec(r.Record)
        if spec and spec.InitialSize then return CFrame.new(r.CFrame.Position),spec.InitialSize end
    end,
    recoveryEquivalent=function(a,b)
        if not(a.Parent and b.Parent and a.ClassName==b.ClassName and a.Name==b.Name and(a.Position-b.Position).Magnitude<=PROFILE.RecoveryPositionEpsilon and poseMatches(a,b.CFrame,{b.Size.X,b.Size.Y,b.Size.Z}))then return false end
        if(a.Size-b.Size).Magnitude>PROFILE.RecoveryPositionEpsilon then return false end
        if #a:GetChildren()>0 or #b:GetChildren()>0 then return false end
        for _,k in ipairs({"Color","Material","Transparency","Reflectance","CanCollide","CanTouch","CanQuery","CastShadow","Anchored","Massless","CollisionGroup"})do if a[k]~=b[k]then return false end end
        if a:IsDescendantOf(destructRoot)~=b:IsDescendantOf(destructRoot)then return false end
        local aa,bb=a:GetAttributes(),b:GetAttributes();aa.ZeroJJSBuildSlot=nil;bb.ZeroJJSBuildSlot=nil
        return Logic.Equal(aa,bb)
    end,
    poseMatches=poseMatches,geometryMatches=geometryMatches,logicMatches=logicMatches,
    geometryRead=function(p,key)
        if key=="GeometryKind"then return{ClassName=p.ClassName,Shape=(p:IsA("Part")or p:IsA("SpawnLocation"))and p.Shape.Name or nil,TrussStyle=p:IsA("TrussPart")and p.Style.Name or nil}end
        if key=="Move"then return {CFrame=components(p.CFrame),Size=pack(p.Size).values}end
        if key=="Color"then return pack(p.Color).values end
        if key=="Material"then return p.Material.Name end
        if key=="Breakable"then return p:IsDescendantOf(destructRoot)end
        return p[key]
    end,
    logicRead=logicRead,
},Logic)
local function acquire(requests)
    if not state.acquireMatches then return createMany(requests)end
    local result,missing,indices={},{},{}
    for i,r in ipairs(requests)do
        local found=assert(state.acquireMatches[r.Key],"Missing reconciliation slot "..r.Key)
        if found.Status=="Matched"then
            assert(live(found.Part),"Existing block disappeared: "..r.Key)
            if state.recoverySnapshots then assert(state.recoverySame(found.Part,state.recoverySnapshots[r.Key]),"Восстанавливаемый блок изменился: "..r.Key)end
            result[i]=found.Part
            state.reusedParts[found.Part]=true;state.currentBuildParts[found.Part]=true
            if not state.settingsOnly then Journal.Bind(found.Part,r,false)end
            state.job.Reused=(state.job.Reused or 0)+1
        else
            assert(found.Status=="Missing"and not state.settingsOnly,"Блок нельзя однозначно восстановить: "..r.Key.." ("..found.Status..")")
            missing[#missing+1]=r;indices[#indices+1]=i
        end
    end
    if #missing>0 then
        local fresh=createMany(missing)
        for i,p in ipairs(fresh)do result[indices[i]]=p end
    end
    return result
end
local function references(bundle,parts)
    local targets={};for i,b in ipairs(bundle.Blocks)do targets[b.SourceId]=parts[i]end
    assert(awaitRead(function()
        local root=workspace:FindFirstChild("LogicData");root=root and root:FindFirstChild("CustomChar")
        for _,r in ipairs(bundle.References or{})do
            if not root then return false end
            local found=false
            for _,obj in ipairs(root:GetChildren())do if obj:IsA("ObjectValue")and obj.Name==r.Name and obj.Value==targets[r.TargetSourceId]then found=true;break end end
            if not found then return false end
        end
        return true
    end),"Сервер не восстановил реестр Character")
end
local Transfer=makeTransfer({
    cf=cf,vec=vec,color=color,pack=pack,gate=gate,await=awaitRead,apply=apply,progress=progress,createMany=createMany,acquire=acquire,reused=function(p)return state.reusedParts and state.reusedParts[p]end,
    encode=function(v)return Http:JSONEncode(v)end,valueKey=function(v)return Http:JSONEncode(pack(v))end,
    batchSize=function()return MODES[config.Mode].Batch end,
    materialExists=function(name)return Enum.Material[name]~=nil end,
    preflight=function(plan)
        state.job.Skipped,state.job.SkippedParts,state.job.SkippedDecals=plan.Skipped,plan.SkippedParts,plan.SkippedDecals
        state.job.GeometryDefaults=plan.GeometryDefaults
        state.job.DeferredGeometry,state.job.DeferredParts,state.job.DeferredDecals=plan.DeferredGeometry,plan.DeferredParts,plan.DeferredDecals
        state.job.SkippedSettings=plan.SkippedSettings
        progress("Пропуск: "..plan.SkippedParts.." деталей, "..plan.SkippedDecals.." декалей, "..plan.SkippedSettings.." настроек",0,plan.Parts)
    end,
    poseMatches=poseMatches,geometryMatches=geometryMatches,logicMatches=logicMatches,logicRead=logicRead,live=live,verifyReferences=references,
    skipped=function(entry,total)
        state.job.SkippedSettings=total;state.job.LastSkippedSetting=entry
        log("Пропуск настройки: "..entry.Name.." #"..entry.Index.." / "..entry.Command..". Продолжаю остальные настройки.")
        checkpoint(true)
    end,
    isBreakable=function(p)return p:IsDescendantOf(destructRoot)end,
    decalMatches=function(p,d)
        for _,v in ipairs(p:GetChildren())do
            if v:IsA("Decal")and v.Texture==d.Texture and v.Face.Name==d.Face and math.abs(v.Transparency-(d.Transparency or 0))<0.001 and(not d.Color3 or Logic.Equal(pack(v.Color3).values,d.Color3))then return true end
        end
        return false
    end,
},Logic)
local function planFor(data,skip)
    if skip==nil then skip=config.SkipUnsupportedParts end
    local _,plan=Transfer.Validate(data,{SkipUnsupportedParts=skip,MaxObjects=config.MaxObjects})
    return plan
end
local function captureCount(parts,logic)
    local total=parts+logic
    state.job.CaptureCounts={Parts=parts,LogicBlocks=logic,Total=total,MaxObjects=config.MaxObjects or 0}
    Transfer.CheckCount(parts,logic,config.MaxObjects)
    if total%100==0 then
        Memory.Sample(false)
        log("Сохранение: "..parts.." деталей, "..logic.." logic blocks")
        checkpoint(false);task.wait()
    end
end
local function snapshotLogic(parts,selected)
    local bundle={Format=Logic.Profile.Format,Source={PlaceId=game.PlaceId,PlaceVersion=game.PlaceVersion,ClientVisibleOnly=true},Blocks={},References={}}
    local ids={}
    for _,p in ipairs(logicRoot:GetChildren())do
        if not selected or selected[p]then
        gate();assert(p:IsA("Part"),"Unsupported logic root: "..p.ClassName)
        local b={Name=p.Name,ClassName=p.ClassName,SourceId=#bundle.Blocks+1,WorldCFrame=components(p.CFrame),Size=pack(p.Size).values,Color=pack(p.Color).values,Attributes={}}
        for k,v in pairs(p:GetAttributes())do if k~="ZeroJJSBuildSlot"then
            b.Attributes[k]=pack(v)
            if type(v)=="number"and(v~=v or math.abs(v)==math.huge)or(k=="DMG"and type(v)~="number"and type(v)~="string")then
                state.job.CaptureDiagnostics=state.job.CaptureDiagnostics or{}
                state.job.CaptureDiagnostics[#state.job.CaptureDiagnostics+1]={Block=b.SourceId,Name=p.Name,Attribute=k,NativeType=typeof(v),Value=b.Attributes[k],Position=components(p.CFrame)}
            end
        end end
        local dest=p:FindFirstChild("Dest");if dest and dest:IsA("BasePart")then b.Destination=components(dest.CFrame)end
        if p.Name=="Sound"then
            local s=assert(sound(p),"Core.Sound missing")
            b.Sound={SoundId=s.SoundId,Volume=s.Volume,RollOffMaxDistance=s.RollOffMaxDistance,Looped=s.Looped}
        end
        bundle.Blocks[#bundle.Blocks+1]=b;ids[p]=b.SourceId
        captureCount(parts or 0,#bundle.Blocks)
        end
    end
    local folder=workspace:FindFirstChild("LogicData");folder=folder and folder:FindFirstChild("CustomChar")
    if folder then for _,r in ipairs(folder:GetChildren())do if r:IsA("ObjectValue")and ids[r.Value]then bundle.References[#bundle.References+1]={Name=r.Name,TargetSourceId=ids[r.Value]}end end end
    return bundle
end
local function snapshot(selected)
    assert(not workspace.StreamingEnabled,"StreamingEnabled: полнота карты не подтверждена; сохранение остановлено")
    local data={Format="ZeroJJSMapV1",Source={PlaceId=game.PlaceId,PlaceVersion=game.PlaceVersion},UseWorldCoordinates=true,Parts={},Decals={}}
    for _,root in ipairs({coreRoot,destructRoot})do
        for _,p in ipairs(root:GetDescendants())do
            gate()
            if p:IsA("BasePart")and(not selected or selected[p])then
                local rec={ClassName=p.ClassName,CFrame=components(p.CFrame),Size=pack(p.Size).values,Color=pack(p.Color).values,Material=p.Material.Name,Transparency=p.Transparency,Reflectance=p.Reflectance,CanCollide=p.CanCollide,CastShadow=p.CastShadow,Breakable=root==destructRoot}
                if p:IsA("Part")then rec.Shape=p.Shape.Name end
                if p:IsA("SpawnLocation")then rec.Neutral=p.Neutral;rec.Shape=p.Shape.Name end
                if p:IsA("TrussPart")then rec.TrussStyle=p.Style.Name end
                data.Parts[#data.Parts+1]=rec
                for _,ch in ipairs(p:GetChildren())do
                    if ch:IsA("Decal")then data.Decals[#data.Decals+1]={PartIndex=#data.Parts,ClassName="Decal",Face=ch.Face.Name,Texture=ch.Texture,Transparency=ch.Transparency,Color3=pack(ch.Color3).values}end
                end
                captureCount(#data.Parts,0)
            end
        end
    end
    if config.CopyLogicBlocks then data.LogicBlocks=snapshotLogic(#data.Parts,selected)end
    if selected then
        local requested=0;for p in pairs(selected)do assert(live(p),"Выделенный объект исчез до сохранения");requested=requested+1 end
        local included=#data.Parts+(data.LogicBlocks and #data.LogicBlocks.Blocks or 0)
        assert(included>0,"Выделение пусто; для logic включи Copy Logic Blocks")
        data.SelectionCapture={Requested=requested,Included=included,ChannelsPreserved=true,ExternalLinksMayBeOmitted=true}
        state.job.SelectionCapture=data.SelectionCapture
    end
    if not config.SaveWorldPosition then
        -- Normalize the complete map together while retaining compatible world CFs.
        local origin=data.Parts[1]and cf(data.Parts[1].CFrame)or(data.LogicBlocks and data.LogicBlocks.Blocks[1]and cf(data.LogicBlocks.Blocks[1].WorldCFrame))or CFrame.new()
        local shift=origin:Inverse()
        for _,p in ipairs(data.Parts)do p.CFrame=components(shift*cf(p.CFrame))end
        for _,b in ipairs(data.LogicBlocks and data.LogicBlocks.Blocks or{})do
            b.WorldCFrame=components(shift*cf(b.WorldCFrame))
            if b.Attributes.Des then b.Attributes.Des.values=components(shift*cf(b.Attributes.Des.values))end
            if b.Destination then b.Destination=components(shift*cf(b.Destination))end
        end
        data.ZeroNormalized=true
    end
    return safeNumbers(data)
end
local function previewClear()if state.preview then state.preview:Destroy();state.preview=nil end;state.previewShift=nil end
local function transform()
    if config.OriginalPosition then return CFrame.new()end
    local character=assert(player.Character,"Character missing")
    local root=assert(character:FindFirstChild("HumanoidRootPart"),"HumanoidRootPart missing")
    local data=assert(state.data,"Load a map first")
    local plan=planFor(data)
    local first
    for i,p in ipairs(data.Parts)do if plan.Geometry[i]then first=cf(p.CFrame);break end end
    first=first or(data.LogicBlocks and data.LogicBlocks.Blocks[1]and cf(data.LogicBlocks.Blocks[1].WorldCFrame))or CFrame.new()
    local shift=root.CFrame*CFrame.new(table.unpack(config.Offset))*CFrame.Angles(0,math.rad(config.Rotation),0)*first:Inverse()
    if config.GroundSnap then
        local anchor=shift*first
        local params=RaycastParams.new()
        params.FilterType=Enum.RaycastFilterType.Exclude
        params.FilterDescendantsInstances={character,coreRoot,destructRoot,logicRoot}
        local hit=workspace:Raycast(anchor.Position+Vector3.new(0,200,0),Vector3.new(0,-1200,0),params)
        assert(hit,"Ground Snap: поверхность не найдена")
        local minimum=math.huge
        local function bounds(pose,size)
            for _,x in ipairs({-0.5,0.5})do for _,y in ipairs({-0.5,0.5})do for _,z in ipairs({-0.5,0.5})do
                minimum=math.min(minimum,(pose*Vector3.new(size[1]*x,size[2]*y,size[3]*z)).Y)
            end end end
        end
        for i,p in ipairs(data.Parts)do if plan.Geometry[i]then bounds(shift*cf(p.CFrame),p.Size)end end
        if minimum==math.huge then minimum=anchor.Position.Y end
        shift=CFrame.new(0,hit.Position.Y-minimum,0)*shift
    end
    return shift
end
local function preview()
    previewClear()
    if not(config.PreviewEnabled and state.data)then return end
    local plan=planFor(state.data)
    local model=Instance.new("Model");model.Name="ZeroJJSPreview";state.preview=model;model.Parent=workspace
    local shift=transform()
    state.previewShift=shift
    local total=#state.data.Parts
    local stride=math.max(1,math.ceil(total/1500))
    for i=1,total,stride do
        if plan.Geometry[i]then
        local r=state.data.Parts[i];local p=Instance.new("Part")
        p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery=true,false,false,false
        p.Transparency,p.Material=math.max(0.65,r.Transparency),Enum.Material.ForceField
        p.Color,p.CFrame,p.Size=color(r.Color),shift*cf(r.CFrame),vec(r.Size);p.Parent=model
        end
    end
end
local function rollback(startIndex)
    startIndex=startIndex or 1
    state.cleanup=true
    local ok,err=pcall(function()
        for start=startIndex,#state.created,48 do
            local chunk={}
            for i=start,math.min(start+47,#state.created)do if state.created[i].Parent then chunk[#chunk+1]=state.created[i]end end
            if #chunk>0 then send({n=2,"Delete",chunk})end
        end
        assert(awaitRead(function()for i=startIndex,#state.created do if state.created[i].Parent then return false end end;return true end),"Delete not acknowledged")
    end)
    state.cleanup=false
    if ok then
        local deleted={};for i=startIndex,#state.created do deleted[#deleted+1]=state.created[i]end
        local saved,why=pcall(Journal.ForgetDeleted,deleted)
        if not saved and state.job then state.job.CheckpointError=tostring(why)end
        for i=#state.created,startIndex,-1 do table.remove(state.created,i)end
    end
    return ok,err
end
local function run(label,fn,isBuild)
    if state.busy then return false end
    state.busy,state.cancel,state.paused=true,false,false
    state.finishing=false;state.activeLabel=label
    if state.onBusyChanged then pcall(state.onBusyChanged,true)end
    log(label..": подготовка…")
    state.pauseRequested=false
    Journal.Deactivate();state.acquireMatches=nil;state.settingsOnly=false;state.reusedParts={}
    state.recoverySnapshots=nil;state.recoverySame=nil
    state.job={Format="ZeroJJSReportV1",Operation=label,PlaceId=game.PlaceId,PlaceVersion=game.PlaceVersion,StartedAt=os.time(),PausedSeconds=0,Commands=0,Retries=0,AdaptiveDelay=config.Delay,Success=false,OwnedAtStart=#state.created}
    state.job.AppVersion="0.1.12";Memory.Sample(true)
    local started=os.clock()
    task.spawn(function()
        local ok,result=pcall(fn)
        state.finishing=true
        local finished,finishError=pcall(function()
        if ok then
            state.job.Success=not(type(result)=="table"and result.Success==false);state.job.Result=result
            state.job.Incomplete=type(result)=="table"and(result.DeferredParts or 0)>0 or nil
            if type(result)=="table"and result.RecoveryReview then
                local s=result.Summary
                log((result.RecoveryChanged and"Карта изменилась; проверь новый результат. "or"").."После краша: найдено "..s.Matched..", отсутствует "..s.Missing..", спорных "..(s.Ambiguous+s.Unresolved)..". "..((s.KnownAbsent or 0)>0 and"Ранее записанные блоки не найдены: сначала загрузи сохранённую часть карты."or(s.CanRecover and"Нажми «Достроить отсутствующее» для восстановления."or"Ничего не изменено. Проверь спорные блоки в Compare.")))
            elseif type(result)=="table"and result.ContinuationOffered then
                log("Продолжение остановлено: "..#result.Offered.." неподтверждённых Create. Нажми «Продолжить без "..#result.Offered.." спорных», чтобы отложить их и достроить остальное. Эти блоки не будут повторно созданы.")
            elseif type(result)=="table"and result.Saved then
                local note=""
                if not result.Restorable then
                    note=result.CanBuildWithSkips and(". Можно построить с пропуском: "..result.SkippedParts.." деталей, "..result.SkippedDecals.." декалей, "..result.SkippedSettings.." настроек.")or(". Есть ограничения восстановления: "..tostring(result.RestoreError))
                end
                log("Сохранено: "..result.File..note)
            elseif type(result)=="table"and result.Loaded then
                log("Загружено. К постройке деталей: "..result.Parts..". Пропуск: "..result.SkippedParts.." деталей, "..result.SkippedDecals.." декалей, "..result.SkippedSettings.." настроек."..(result.GeometryDefaults and #result.GeometryDefaults>0 and(" Штатный стиль Truss: "..#result.GeometryDefaults..".")or""))
            elseif type(result)=="table"and result.CompletedWithChanges then
                state.job.Preserved=true;state.job.RequiresReview=true
                log("Постройка создана. Расхождений при финальной проверке: "..#result.Changes..". Объекты сохранены."..(result.Partial and(" Пропущено настроек: "..result.SkippedSettings..".")or"")..((result.DeferredParts or 0)>0 and(" Отложено блоков: "..result.DeferredParts..". Карта неполная.")or""))
            elseif type(result)=="table"and result.SettingsExpected then
                log(label..": завершено. Настроек проверено: "..result.SettingsVerified.." / "..result.SettingsExpected..(result.Partial and(". Пропущено: "..result.SkippedParts.." деталей, "..result.SkippedDecals.." декалей, "..result.SkippedSettings.." настроек.")or"")..((result.DeferredParts or 0)>0 and(" Отложено неподтверждённых блоков: "..result.DeferredParts..". Карта неполная; исходник и журнал сохранены.")or""))
            else log(label..": завершено")end
        else
            state.job.Error=tostring(result)
            if isBuild and config.RollbackOnError and #state.created>state.job.OwnedAtStart then
                log("Ошибка: удаление подтверждённых новых блоков...")
                state.job.RolledBack,state.job.RollbackError=rollback(state.job.OwnedAtStart+1)
                if state.job.RollbackError then state.job.RollbackError=tostring(state.job.RollbackError)end
            elseif isBuild and #state.created>state.job.OwnedAtStart then
                state.job.Preserved=true
            end
            log(label..": ошибка — "..tostring(result)..(state.job.Preserved and ". Созданные объекты оставлены в игре."or""))
        end
        state.job.Duration=os.clock()-started-state.job.PausedSeconds
        state.job.Created=#state.created
        state.job.Running=false
        state.lastReport=state.job
        local file="zero_jjs_report_"..os.time()..".json"
        local saved,err=pcall(function()writefile(file,Http:JSONEncode(safeNumbers(state.job)))end)
        if not saved then warn("zero: report write failed: "..tostring(err))end
        details.Text="Команд: "..state.job.Commands.." | повторов: "..state.job.Retries.." | "..string.format("%.1f",state.job.Duration).." с | "..file
        state.pauseRequested=false
        if state.onPauseReset then state.onPauseReset()end
        checkpoint(true)
        end)
        state.recoverySnapshots=nil;state.recoverySame=nil
        state.busy,state.paused,state.pauseRequested,state.finishing=false,false,false,false
        if state.job then state.job.Running=false end
        if state.onBusyChanged then pcall(state.onBusyChanged,false)end
        if not finished then
            if state.job then state.job.FinalizationError=tostring(finishError)end
            log("Ошибка сохранения результата: "..tostring(finishError)..". Операция остановлена; интерфейс разблокирован.")
        end
    end)
    return true
end
local build=bodies.Build
local filename=widget(build,"TextBox",old and type(old.sourceFile)=="string"and old.sourceFile or"zero_jjs_recovered.autov2",0,0,502,36);filename.ClearTextOnFocus=false
local loadButton=widget(build,"TextButton","Load File",0,44,246,36)
local listButton=widget(build,"TextButton","Выбрать файл ▾",256,44,246,36)
local modeButton=widget(build,"TextButton","Build Mode: Batch",0,88,502,36)
local originalPosition=widget(build,"TextButton","[✓] Original Position",0,132,246,36)
local previewButton=widget(build,"TextButton","Preview / обновить",256,132,246,36)
local buildButton=widget(build,"TextButton","BUILD",0,178,502,55);buildButton.BackgroundColor3=Color3.fromRGB(27,107,87)
local pauseButton=widget(build,"TextButton","Pause / Resume",0,244,160,40)
state.onPauseReady=function()pauseButton.Text="Продолжить (Build Mode вкл.)"end
state.onPauseReset=function()pauseButton.Text="Pause / Resume"end
state.onMemoryPause=function()pauseButton.Text="Пауза: память"end
local stopButton=widget(build,"TextButton","Stop",171,244,160,40)
local destroyButton=widget(build,"TextButton","Destroy created",342,244,160,40)
local hideButton=widget(build,"TextButton","Скрыть предпросмотр",0,294,246,36)
local resumeButton=widget(build,"TextButton","Resume / продолжить",0,338,246,30)
local settingsOnlyButton=widget(build,"TextButton","Only settings",256,338,246,30)
local stealer=bodies.Stealer
local stealerHint=widget(stealer,"TextLabel","Сохраняет Buildable и физические logic blocks текущей загруженной карты.",0,0,502,70);stealerHint.BackgroundTransparency=1
local saveWorld=widget(stealer,"TextButton","[✓] Save World Position",0,84,502,40)
local copyLogic=widget(stealer,"TextButton","[✓] Copy Logic Blocks",0,134,502,40)
local saveButton=widget(stealer,"TextButton","STEAL CURRENT BUILD",0,190,502,60);saveButton.BackgroundColor3=Color3.fromRGB(160,49,58)
local saveName=widget(stealer,"TextBox","",0,264,502,36);saveName.PlaceholderText="Имя файла (пусто — автоматически)";saveName.ClearTextOnFocus=false
local options=bodies.Options
local delayBox=widget(options,"TextBox","0.03",256,0,246,36);delayBox.ClearTextOnFocus=false
local delayLabel=widget(options,"TextLabel","Build Delay, секунды",0,0,246,36);delayLabel.BackgroundTransparency=1
local offsetBox=widget(options,"TextBox","0, 0, -25",256,48,246,36);offsetBox.ClearTextOnFocus=false
local offsetLabel=widget(options,"TextLabel","Offset X, Y, Z",0,48,246,36);offsetLabel.BackgroundTransparency=1
local rotationBox=widget(options,"TextBox","0",256,96,246,36);rotationBox.ClearTextOnFocus=false
local rotationLabel=widget(options,"TextLabel","Rotation Y, градусы",0,96,246,36);rotationLabel.BackgroundTransparency=1
local previewToggle=widget(options,"TextButton","[✓] Preview Enabled",0,142,502,32)
local rollbackToggle=widget(options,"TextButton","[ ] Rollback On Error",0,182,502,32)
local groundToggle=widget(options,"TextButton","[ ] Ground Snap",0,222,502,32)
local settingsButton=widget(options,"TextButton","Save Settings",0,262,502,32)
local optionHint=widget(options,"TextLabel","Normal: 1 / 1 · Rapid: 2 / 16 · Batch: 4 / 48\nОчередь создания / размер групп. NPC.Trig только сохраняется.",0,302,502,64);optionHint.BackgroundTransparency=1;optionHint.TextSize=13
local memoryLabel=widget(options,"TextLabel","Пауза по памяти, MB (0 — выкл.)",0,378,246,36);memoryLabel.BackgroundTransparency=1
local memoryBox=widget(options,"TextBox",tostring(config.MaxMemoryMB),256,378,238,36);memoryBox.ClearTextOnFocus=false
local skipToggle=widget(options,"TextButton","[✓] Пропускать неподдерживаемые детали/настройки",0,430,494,40)
local objectLabel=widget(options,"TextLabel","Лимит деталей + logic (0 — нет)",0,482,246,36);objectLabel.BackgroundTransparency=1
local objectBox=widget(options,"TextBox",tostring(config.MaxObjects),256,482,238,36);objectBox.ClearTextOnFocus=false
local compareBody=bodies.Compare
local scanButton=widget(compareBody,"TextButton","Сравнить с сохранением",0,0,246,36)
local repairButton=widget(compareBody,"TextButton","Восстановить выбранное",256,0,246,36)
local compareSummary=widget(compareBody,"TextLabel","Только чтение до нажатия «Восстановить выбранное».",0,42,502,40);compareSummary.BackgroundTransparency=1
local rowsFrame=Instance.new("ScrollingFrame")
rowsFrame.Size,rowsFrame.Position=UDim2.fromOffset(502,232),UDim2.fromOffset(0,86)
rowsFrame.BackgroundTransparency,rowsFrame.BorderSizePixel,rowsFrame.ScrollBarThickness=1,0,6
rowsFrame.CanvasSize,rowsFrame.Parent=UDim2.fromOffset(0,0),compareBody
local previousPage=widget(compareBody,"TextButton","← Назад",0,328,160,34)
local nextPage=widget(compareBody,"TextButton","Далее →",171,328,160,34)
local selectPage=widget(compareBody,"TextButton","Выбрать страницу",342,328,160,34)
state.auditSelected={};state.auditPage=1;state.auditConnections={}
local function auditClear()
    for _,c in ipairs(state.auditConnections)do c:Disconnect()end;state.auditConnections={}
    for _,v in ipairs(rowsFrame:GetChildren())do if v:IsA("GuiObject")then v:Destroy()end end
    if state.auditAdornment then state.auditAdornment:Destroy();state.auditAdornment=nil end
end
local function auditHighlight(row)
    if state.auditAdornment then state.auditAdornment:Destroy()end
    local model=Instance.new("Model");model.Name="ZeroJJSComparison";model.Parent=workspace;state.auditAdornment=model
    local target=row.Part
    if not(target and target.Parent)then
        target=Instance.new("Part");target.Anchored=true;target.CanCollide=false;target.CanTouch=false;target.CanQuery=false
        target.CFrame,target.Size=row.Request.CFrame,vec(row.Request.Size);target.Transparency=0.8;target.Color=Color3.fromRGB(255,100,50);target.Parent=model
    end
    local outline=Instance.new("SelectionBox");outline.Adornee=target;outline.Color3=Color3.fromRGB(255,180,40);outline.LineThickness=0.06;outline.Parent=model
end
local function auditRender()
    auditClear()
    local scan=state.auditScan;if not scan then return end
    local pageSize=40;local pages=math.max(1,math.ceil(#scan.Rows/pageSize))
    state.auditPage=math.clamp(state.auditPage,1,pages)
    local first=(state.auditPage-1)*pageSize+1
    local count=0
    for i=first,math.min(first+pageSize-1,#scan.Rows)do
        local row=scan.Rows[i];local y=count*46;count=count+1
        local checked=state.auditSelected[row.Id]
        local label=(row.Args and(checked and"[✓] "or"[ ] ")or"[!] ")..row.Key.." "..row.Name.." · "..row.Property
        local button=widget(rowsFrame,"TextButton",label,0,y,488,40)
        state.auditConnections[#state.auditConnections+1]=button.MouseButton1Click:Connect(function()
            if state.busy then return end
            if row.Args then state.auditSelected[row.Id]=not state.auditSelected[row.Id]end
            auditRender();auditHighlight(row)
            local function textValue(v)
                local ok,s=pcall(function()return Http:JSONEncode(v)end)
                return ok and string.sub(s,1,100)or tostring(v)
            end
            log(row.Key.." "..row.Property.." | сохранено: "..textValue(row.Expected).." | сейчас: "..textValue(row.Actual))
        end)
    end
    rowsFrame.CanvasSize=UDim2.fromOffset(0,count*46)
    local c=scan.Counts
    compareSummary.Text="Сопоставлено: "..c.Matched.." · нет: "..c.Missing.." · неоднозначно: "..(c.Ambiguous+c.Unresolved).." · настроек отличается: "..c.Differences.." | "..state.auditPage.." / "..pages
end
local function auditPlacement()
    local ok,cp=pcall(Journal.Read,state.sourceRaw)
    if ok then return cf(cp.Transform),{Token=cp.Token,Records=cp.Records,SkipUnsupportedParts=cp.SkipUnsupportedParts==true}end
    local recoveryOK,origin=pcall(Journal.ReadForRecovery,state.sourceRaw)
    if recoveryOK then return cf(origin.Transform),{RecoveryCheckpoint=origin,Token=origin.Token,Records=origin.Records,SpawnHints=origin.RecoveryPending,SkipUnsupportedParts=origin.SkipUnsupportedParts==true,CheckAllOccupancy=true,AllowMissingRecorded=true,StrictPosition=true}end
    return state.previewShift or transform(),{}
end
local function auditScan(shift,options)
    assert(state.data and state.sourceRaw,"Сначала Load File")
    options=options or{}
    local plan=planFor(state.data,options.SkipUnsupportedParts)
    options.Geometry,options.Skipped,options.LogicBundle=plan.Geometry,plan.Skipped,plan.LogicBundle
    progress("Сопоставление существующих блоков",0,1)
    local scan=Reconcile.Scan(state.data,shift,config.CopyLogicBlocks,candidates(),options)
    state.auditScan,state.auditShift,state.auditOptions,state.auditRaw=scan,shift,options,state.sourceRaw
    auditRender()
    return scan
end
state.releaseCaches=function()
    previewClear();auditClear();state.auditScan=nil;state.auditSelected={}
end
local function idle(fn)return function(...)if state.busy then return end;local ok,err=pcall(fn,...);if not ok then log(tostring(err))end end end
local function flag(button,key,label)
    button.Text=(config[key]and"[✓] "or"[ ] ")..label
    connect(button.MouseButton1Click,idle(function()
        config[key]=not config[key];button.Text=(config[key]and"[✓] "or"[ ] ")..label;previewClear()
        if key=="OriginalPosition"or key=="CopyLogicBlocks"or key=="GroundSnap"or key=="SkipUnsupportedParts"then state.auditScan=nil;state.auditSelected={};auditRender()end
    end))
end
flag(originalPosition,"OriginalPosition","Original Position");flag(saveWorld,"SaveWorldPosition","Save World Position")
flag(copyLogic,"CopyLogicBlocks","Copy Logic Blocks");flag(previewToggle,"PreviewEnabled","Preview Enabled");flag(rollbackToggle,"RollbackOnError","Rollback On Error")
flag(groundToggle,"GroundSnap","Ground Snap")
flag(skipToggle,"SkipUnsupportedParts","Пропускать неподдерживаемые детали/настройки")
modeButton.Text="Build Mode: "..config.Mode;delayBox.Text=tostring(config.Delay)
rotationBox.Text=tostring(config.Rotation);offsetBox.Text=table.concat(config.Offset,", ")
connect(settingsButton.MouseButton1Click,idle(function()writefile(configPath,Http:JSONEncode(config));log("Настройки сохранены")end))
local function speedDelay(value)
    local previous=config.Delay
    config.Delay=value
    -- Preserve automatic slowdown if it was triggered by a missing ack.
    if state.job and state.job.AdaptiveDelay<=previous then state.job.AdaptiveDelay=value end
    delayBox.Text=tostring(value)
end
connect(modeButton.MouseButton1Click,function()
    local nextMode={Normal="Rapid",Rapid="Batch",Batch="Normal"}
    config.Mode=nextMode[config.Mode];speedDelay(MODES[config.Mode].Delay)
    modeButton.Text="Build Mode: "..config.Mode
    if state.busy then log("Режим "..config.Mode.." применён к оставшейся очереди")end
end)
connect(delayBox.FocusLost,function()
    local n=tonumber(delayBox.Text)
    if not(n and n>=0.01 and n<=2)then delayBox.Text=tostring(config.Delay);log("Build Delay: 0.01–2 секунды");return end
    speedDelay(n)
end)
connect(memoryBox.FocusLost,function()
    local n=tonumber(memoryBox.Text)
    if not(n and(n==0 or(n>=512 and n<=32768)))then memoryBox.Text=tostring(config.MaxMemoryMB);log("Лимит памяти: 512–32768 MB, либо 0 для отключения");return end
    config.MaxMemoryMB=n
    if state.paused then log("Лимит изменён. Нажми Pause / Resume для продолжения.")end
end)
connect(objectBox.FocusLost,idle(function()
    local n=tonumber(objectBox.Text)
    if not(n and n>=0 and n<math.huge and n%1==0)then objectBox.Text=tostring(config.MaxObjects);log("Лимит объектов: целое число от 0. Значение 0 отключает ограничение количества.");return end
    config.MaxObjects=n
    log("Лимит объектов: "..(n==0 and"без ограничения количества"or tostring(n)))
end))
connect(rotationBox.FocusLost,idle(function()local n=tonumber(rotationBox.Text);assert(n and n==n and math.abs(n)<=36000,"Некорректный угол");config.Rotation=n;previewClear();state.auditScan=nil;state.auditSelected={};auditRender()end))
connect(offsetBox.FocusLost,idle(function()
    local values={};for value in string.gmatch(offsetBox.Text,"[^,]+")do local n=tonumber(value);assert(n,"Offset: некорректное число");values[#values+1]=n end
    assert(#values==3,"Offset: три числа через запятую")
    for _,n in ipairs(values)do assert(n==n and math.abs(n)<=100000,"Некорректный Offset")end
    config.Offset=values
    previewClear();state.auditScan=nil;state.auditSelected={};auditRender()
end))
local function loadCurrent(requestedPath)
    run("Загрузка",function()
    local path=(requestedPath or filename.Text):match("^%s*(.-)%s*$");assert(path~="","Укажи имя файла")
    local raw=readfile(path)
    local data=Http:JSONDecode(raw);local plan=planFor(data)
    state.data,state.sourceRaw,state.sourceFile=data,raw,path;filename.Text=path
    state.resumeOffer=nil;resumeButton.Text="Resume / продолжить"
    if state.invalidateRecovery then state.invalidateRecovery()end
    state.auditScan=nil;state.auditSelected={};auditRender()
    if data.ZeroNormalized then config.OriginalPosition=false;originalPosition.Text="[ ] Original Position"end
    preview()
    return {Loaded=true,File=path,Parts=plan.Parts,LogicBlocks=data.LogicBlocks and #data.LogicBlocks.Blocks or 0,GeometryDefaults=plan.GeometryDefaults,Skipped=plan.Skipped,SkippedParts=plan.SkippedParts,SkippedDecals=plan.SkippedDecals,SkippedSettings=plan.SkippedSettings}
end)
end
connect(loadButton.MouseButton1Click,function()loadCurrent()end)
do
    -- File selection fills the path; Load File retains validation/loading.
    local picker=Instance.new("Frame")
    picker.Name="FilePicker";picker.Size,picker.Position=UDim2.fromOffset(502,284),UDim2.fromOffset(0,84)
    picker.BackgroundColor3,picker.BorderSizePixel=Color3.fromRGB(27,31,40),0
    picker.Active,picker.Visible,picker.ZIndex,picker.Parent=true,false,20,build
    local heading=widget(picker,"TextLabel","Выбери файл",10,4,316,30)
    heading.BackgroundTransparency=1;heading.TextXAlignment=Enum.TextXAlignment.Left;heading.ZIndex=21
    local refresh=widget(picker,"TextButton","Обновить",334,4,116,30);refresh.ZIndex=21
    local close=widget(picker,"TextButton","×",458,4,34,30);close.ZIndex=21
    local search=widget(picker,"TextBox","",10,42,482,32)
    search.Name="FileSearch";search.PlaceholderText="Поиск по имени файла";search.ClearTextOnFocus=false;search.ZIndex=21
    local list=Instance.new("ScrollingFrame")
    list.Name="FileList";list.Size,list.Position=UDim2.fromOffset(482,194),UDim2.fromOffset(10,82)
    list.BackgroundTransparency,list.BorderSizePixel,list.ScrollBarThickness=1,0,8
    list.ScrollingDirection=Enum.ScrollingDirection.Y
    list.CanvasSize,list.ZIndex,list.Parent=UDim2.fromOffset(0,0),21,picker
    local names,rowConnections={},{ }
    local function clearRows()
        for _,c in ipairs(rowConnections)do c:Disconnect()end;rowConnections={}
        for _,v in ipairs(list:GetChildren())do v:Destroy()end
    end
    local function basename(path)return path:match("[^/\\]+$")or path end
    local function hide()picker.Visible=false;search:ReleaseFocus()end
    local function render()
        clearRows()
        local query=string.lower(search.Text):match("^%s*(.-)%s*$")
        local count=0
        for _,path in ipairs(names)do
            if query==""or string.find(string.lower(basename(path)),query,1,true)then
                local selectedPath=path
                local row=widget(list,"TextButton",basename(path),0,count*38,470,34)
                row.Name="FileRow";row.TextWrapped=false;row.TextTruncate=Enum.TextTruncate.AtEnd
                row.TextXAlignment=Enum.TextXAlignment.Left;row.ZIndex=22
                if filename.Text==path then row.BackgroundColor3=Color3.fromRGB(27,107,87)end
                rowConnections[#rowConnections+1]=row.MouseButton1Click:Connect(idle(function()
                    filename.Text=selectedPath;hide()
                    log("Выбран файл: "..selectedPath..". Нажми Load File.")
                end))
                count=count+1
            end
        end
        heading.Text="Файлы: "..count.." / "..#names
        if count==0 then
            local empty=widget(list,"TextLabel",#names==0 and"Нет файлов .autov2 / .zerojjs"or"Совпадений нет",0,0,470,64)
            empty.BackgroundTransparency=1;empty.ZIndex=22
        end
        list.CanvasSize=UDim2.fromOffset(0,count*38)
        list.CanvasPosition=Vector2.new(0,0)
    end
    local function readNames()
        assert(type(listfiles)=="function","listfiles unavailable")
        local found,seen={},{ }
        for _,path in ipairs(listfiles(""))do
            if type(path)=="string"then
                local name=string.lower(basename(path))
                local key=string.lower((path:gsub("\\","/")))
                if(name:match("%.autov2$")or name:match("%.zerojjs$"))and not name:find("zero_jjs_resume_source_",1,true)and not seen[key]then
                    seen[key]=true;found[#found+1]=path
                end
            end
        end
        table.sort(found,function(a,b)
            local aa,bb=string.lower(basename(a)),string.lower(basename(b))
            if aa==bb then return a<b end
            return aa<bb
        end)
        names=found;state.files=found
        render()
    end
    connect(listButton.MouseButton1Click,idle(function()
        if picker.Visible then hide();return end
        readNames();picker.Visible=true
    end))
    connect(refresh.MouseButton1Click,idle(readNames))
    connect(close.MouseButton1Click,hide)
    connect(search:GetPropertyChangedSignal("Text"),render)
    connect(build:GetPropertyChangedSignal("Visible"),function()if not build.Visible then hide()end end)
    connect(panel:GetPropertyChangedSignal("Visible"),function()if not panel.Visible then hide()end end)
    connect(UIS.InputBegan,function(input)if picker.Visible and input.KeyCode==Enum.KeyCode.Escape then hide()end end)
    connect(gui.Destroying,clearRows)
    state.hideFilePicker=hide
end
local function saveCurrent(selected,requestedName)
    run("Сохранение",function()
    state.releaseCaches()
    local data=snapshot(selected)
    local restorable,restoreError=pcall(Transfer.Validate,data,{MaxObjects=config.MaxObjects})
    gate()
    local partialOK,partialPlan=pcall(function()local _,plan=Transfer.Validate(data,{SkipUnsupportedParts=true,MaxObjects=config.MaxObjects});return plan end)
    gate()
    data.ExporterVersion="0.1.12"
    data.RestoreValidation={Pass=restorable,Error=not restorable and tostring(restoreError)or nil}
    data.PartialRestoreValidation={Pass=partialOK,Skipped=partialOK and partialPlan.Skipped or nil,Error=not partialOK and tostring(partialPlan)or nil}
    local name=(requestedName or saveName.Text):match("^%s*(.-)%s*$")
    if name==""then name="zero_jjs_map_"..os.time().."_"..Http:GenerateGUID(false):sub(1,8)..".autov2"end
    assert(not name:find("[/\\:]"),"Укажи только имя файла без папки")
    if not name:match("%.autov2$")then name=name..".autov2"end
    if type(isfile)=="function"then assert(not isfile(name),"Файл уже существует; выбери другое имя")end
    local raw=Http:JSONEncode(data)
    gate()
    writefile(name,raw)
    assert(readfile(name)==raw,"Содержимое сохранённого файла не прошло проверку чтением")
    filename.Text=name
    state.data,state.sourceRaw,state.sourceFile=data,raw,name
    log("Сохранён файл: "..name)
    return {Saved=true,File=name,Parts=#data.Parts,LogicBlocks=data.LogicBlocks and #data.LogicBlocks.Blocks or 0,Restorable=restorable,RestoreError=not restorable and tostring(restoreError)or nil,CanBuildWithSkips=config.SkipUnsupportedParts and partialOK,SkippedParts=partialOK and partialPlan.SkippedParts or 0,SkippedDecals=partialOK and partialPlan.SkippedDecals or 0,SkippedSettings=partialOK and partialPlan.SkippedSettings or 0}
end)
end
connect(saveButton.MouseButton1Click,function()saveCurrent()end)
connect(buildButton.MouseButton1Click,function()run("Постройка",function()
    assert(state.data,"Сначала Load File")
    local stats={Parts=#state.data.Parts,LogicBlocks=0,ImageIDs=0,Dicts=0}
    for _,b in ipairs(state.data.LogicBlocks and state.data.LogicBlocks.Blocks or{})do
        stats.LogicBlocks=stats.LogicBlocks+1
        if b.Attributes.IMG~=nil then stats.ImageIDs=stats.ImageIDs+1 end
        if b.Attributes.Dict~=nil then stats.Dicts=stats.Dicts+1 end
    end
    state.job.LoadedMap=stats;state.job.CopyLogicBlocks=config.CopyLogicBlocks
    assert(#state.created==0,"Остались блоки прошлой постройки: сначала Destroy created или перезапуск скрипта")
    planFor(state.data)
    local shift=state.previewShift or transform();previewClear()
    Journal.Begin(assert(state.sourceRaw,"Load File again"),state.sourceFile,shift,config.CopyLogicBlocks,config.SkipUnsupportedParts)
    return Transfer.Build(state.data,shift,config.CopyLogicBlocks,{SkipUnsupportedParts=config.SkipUnsupportedParts,MaxObjects=config.MaxObjects})
end,true)end)
connect(resumeButton.MouseButton1Click,function()run("Продолжение",function()
    assert(state.data and state.sourceRaw,"Сначала Load File")
    assert(not workspace.StreamingEnabled,"Resume требует полной реплики карты: StreamingEnabled включён")
    local cp=Journal.Read(state.sourceRaw);local shift=cf(cp.Transform)
    local plan=planFor(state.data,cp.SkipUnsupportedParts==true)
    local requests=Reconcile.Requests(state.data,shift,cp.CopyLogicBlocks,false,plan.Geometry,plan.LogicBundle)
    progress("Поиск блоков контрольной точки",0,#requests)
    local matched=Reconcile.ResumeMatch(requests,candidates(),cp)
    local offer=state.resumeOffer
    local accepted=offer and offer.Raw==state.sourceRaw and offer.Token==cp.Token and offer.Keys or nil
    local recovery=Reconcile.ResumePlan(requests,matched,cp,accepted)
    if #recovery.Blocked>0 then
        state.resumeOffer=nil;resumeButton.Text="Resume / продолжить"
        local m=recovery.Blocked[1]
        error("Продолжение остановлено: "..m.Key.." ("..m.Status.."). "..(m.Reason=="Recorded block not found in loaded map"and"Ранее записанный блок не найден: сначала загрузи сохранённую часть карты."or"Используй Compare; неоднозначные объекты и logic не пропускаются автоматически."))
    end
    if #recovery.Offered>0 then
        local keys={};for _,m in ipairs(recovery.Offered)do keys[m.Key]=true end
        state.resumeOffer={Raw=state.sourceRaw,Token=cp.Token,Keys=keys}
        resumeButton.Text="Продолжить без "..#recovery.Offered.." спорных"
        return{Success=false,ContinuationOffered=true,Offered=recovery.Offered,Created=0,Deleted=0}
    end
    state.resumeOffer=nil;resumeButton.Text="Resume / продолжить"
    Journal.Activate(cp);state.acquireMatches=matched
    previewClear()
    local result=Transfer.Build(state.data,shift,cp.CopyLogicBlocks,{Resume=true,SkipUnsupportedParts=cp.SkipUnsupportedParts==true,MaxObjects=config.MaxObjects,DeferredGeometry=recovery.DeferredGeometry})
    result.Reused=state.job.Reused or 0;return result
end,true)end)
connect(settingsOnlyButton.MouseButton1Click,function()run("Только настройки",function()
    assert(state.data and state.data.LogicBlocks,"В файле нет физических logic blocks")
    assert(not workspace.StreamingEnabled,"Only settings требует полной реплики карты: StreamingEnabled включён")
    local shift,options=auditPlacement();options.OnlyLogic=true
    local plan=planFor(state.data,options.SkipUnsupportedParts)
    local requests=Reconcile.Requests(state.data,shift,true,true,nil,plan.LogicBundle)
    local matched=Reconcile.Match(requests,candidates(),options)
    for _,r in ipairs(requests)do assert(matched[r.Key].Status=="Matched","Только настройки: блок "..r.Key.." не найден однозначно. Сначала Compare.")end
    state.acquireMatches,state.settingsOnly=matched,true;previewClear()
    local skip=options.SkipUnsupportedParts;if skip==nil then skip=config.SkipUnsupportedParts end
    return Transfer.Build(state.data,shift,true,{SettingsOnly=true,SkipUnsupportedParts=skip,MaxObjects=config.MaxObjects})
end)end)
connect(scanButton.MouseButton1Click,function()run("Сравнение",function()
    assert(state.data,"Сначала Load File")
    local shift,options=auditPlacement()
    local scan=auditScan(shift,options)
    local report=Reconcile.Report(scan)
    writefile("zero_jjs_comparison.json",Http:JSONEncode(report))
    return {Success=true,Comparison=report}
end)end)
connect(repairButton.MouseButton1Click,function()run("Выбранные настройки",function()
    assert(state.auditScan and state.auditRaw==state.sourceRaw,"Сначала выполни Compare для загруженного файла")
    local any=false;for _,enabled in pairs(state.auditSelected)do if enabled then any=true;break end end
    assert(any,"Выбери строки настроек в Compare")
    local scan=auditScan(state.auditShift,state.auditOptions)
    local result=Reconcile.Repair(scan,state.auditSelected)
    state.auditSelected={}
    auditScan(state.auditShift,state.auditOptions)
    return result
end)end)
connect(previousPage.MouseButton1Click,idle(function()state.auditPage=state.auditPage-1;auditRender()end))
connect(nextPage.MouseButton1Click,idle(function()state.auditPage=state.auditPage+1;auditRender()end))
connect(selectPage.MouseButton1Click,idle(function()
    if not state.auditScan then return end
    for i=(state.auditPage-1)*40+1,math.min(state.auditPage*40,#state.auditScan.Rows)do local row=state.auditScan.Rows[i];if row.Args then state.auditSelected[row.Id]=true end end
    auditRender()
end))
connect(previewButton.MouseButton1Click,idle(preview));connect(hideButton.MouseButton1Click,idle(previewClear))
connect(pauseButton.MouseButton1Click,function()
    if not state.busy then return end
    if state.paused then
        state.paused=false;state.pauseRequested=false;pauseButton.Text="Pause / Resume";log("Продолжение. Build Mode должен быть включён.")
    elseif state.pauseRequested then
        state.pauseRequested=false;pauseButton.Text="Pause / Resume";log("Запрос паузы отменён")
    else
        state.pauseRequested=true;pauseButton.Text="Ожидание подтверждений…"
        log("Пауза запрошена. Дождись «Пауза подтверждена» перед выключением Build Mode.")
    end
end)
connect(stopButton.MouseButton1Click,function()if state.busy then state.cancel=true;state.paused=false;log("Остановка...")end end)
connect(destroyButton.MouseButton1Click,function()run("Удаление созданных блоков",function()local ok,err=rollback();assert(ok,err);return {Success=true}end)end)
-- Dragging and folding keep controls usable without external UI dependencies.
local drag
connect(title.InputBegan,function(input)if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then drag={At=input.Position,Origin=panel.Position,Type=input.UserInputType}end end)
connect(UIS.InputChanged,function(input)
    if drag and(input.UserInputType==Enum.UserInputType.MouseMovement or input.UserInputType==Enum.UserInputType.Touch)then
        local delta=input.Position-drag.At
        local camera=workspace.CurrentCamera;local viewport=camera and camera.ViewportSize or Vector2.new(1920,1080)
        panel.Position=UDim2.fromOffset(math.clamp(drag.Origin.X.Offset+delta.X,0,math.max(0,viewport.X-80)),math.clamp(drag.Origin.Y.Offset+delta.Y,0,math.max(0,viewport.Y-40)))
    end
end)
connect(UIS.InputEnded,function(input)if drag and input.UserInputType==drag.Type then drag=nil end end)
local SelectionUI=makeSelectionUI({state=state,body=bodies.Select,widget=widget,connect=connect,idle=idle,run=run,gate=gate,player=player,log=log,progress=progress,candidates=candidates,live=live,apply=apply,logicMatches=logicMatches,poseMatches=poseMatches,color=color,components=components,decode=function(v)return Http:JSONDecode(v)end,encode=function(v)return Http:JSONEncode(v)end,write=writefile,save=saveCurrent,logicRoot=logicRoot,destructRoot=destructRoot},Logic)
local priorRelease=state.releaseCaches
state.releaseCaches=function()priorRelease();SelectionUI.Release()end
do
    local recoveryButton=widget(build,"TextButton","После краша: анализ",256,294,246,36)
    local ready=false
    local function snapshot(p)
        return{CFrame=p.CFrame,Size=p.Size,ClassName=p.ClassName,Name=p.Name,Shape=(p:IsA("Part")or p:IsA("SpawnLocation"))and p.Shape.Name or nil,Style=p:IsA("TrussPart")and p.Style.Name or nil}
    end
    local function same(p,s)
        if not(s and live(p)and p.CFrame==s.CFrame and p.Size==s.Size and p.ClassName==s.ClassName and p.Name==s.Name)then return false end
        if s.Shape and p.Shape.Name~=s.Shape then return false end
        if s.Style and p.Style.Name~=s.Style then return false end
        return true
    end
    local recovery=makeCrashRecovery({
        gate=gate,yield=function()task.wait()end,clock=os.clock,progress=progress,
        cooperate=(function()local last=0;return function()if os.clock()-last>=0.004 then task.wait();last=os.clock()end end end)(),
        streaming=function()return workspace.StreamingEnabled end,jobId=function()return game.JobId end,
        validateWorld=function()
            local current=workspace:FindFirstChild("Map");local core=current and current:FindFirstChild("Core");local destruct=current and current:FindFirstChild("Destructible")
            assert(current==map and core and core:FindFirstChild("Buildable")==coreRoot and destruct and destruct:FindFirstChild("Buildable")==destructRoot and workspace:FindFirstChild("Logic")==logicRoot,"Контейнеры карты заменены: перезапусти скрипт после завершения загрузки карты")
        end,
        source=function()return state.sourceRaw,state.data,state.sourceFile end,readCheckpoint=Journal.ReadRecoveryContext,candidates=candidates,snapshot=snapshot,same=same,
        requests=function(data,cp)
            local plan=planFor(data,cp.SkipUnsupportedParts==true)
            return Reconcile.Requests(data,cf(cp.Transform),cp.CopyLogicBlocks,false,plan.Geometry,plan.LogicBundle)
        end,
        begin=function(fresh,seeds)
            previewClear();auditClear()
            progress("Запись контрольной точки",0,#seeds)
            if fresh.Checkpoint.RecoveryOnly then
                Journal.BeginRecovery(fresh.Raw,fresh.File,cf(fresh.Checkpoint.Transform),fresh.Checkpoint.CopyLogicBlocks,fresh.Checkpoint.SkipUnsupportedParts,seeds,fresh.Checkpoint)
            else
                Journal.Activate(fresh.Checkpoint)
                for i,entry in ipairs(seeds)do Journal.Bind(entry.Part,entry.Request,false);if i%512==0 then gate();task.wait()end end
                Journal.Save()
            end
            state.acquireMatches=fresh.Matches;state.recoverySnapshots=fresh.Snapshots;state.recoverySame=same
            state.job.RecoverySummary=fresh.Summary
        end,
        build=function(fresh)
            return Transfer.Build(fresh.Data,cf(fresh.Checkpoint.Transform),fresh.Checkpoint.CopyLogicBlocks,{Resume=true,SkipUnsupportedParts=fresh.Checkpoint.SkipUnsupportedParts==true,MaxObjects=config.MaxObjects})
        end,
    },Reconcile)
    state.invalidateRecovery=function()recovery.Clear();ready=false;recoveryButton.Text="После краша: анализ"end
    local release=state.releaseCaches
    state.releaseCaches=function()release();state.invalidateRecovery()end
    connect(recoveryButton.MouseButton1Click,function()
        run("Восстановление после краша",function()
            local result
            if ready then result=recovery.Apply()
            else state.releaseCaches();result=recovery.Analyze()end
            ready=result.RecoveryReview and result.Summary.CanRecover or false
            recoveryButton.Text=ready and"Достроить отсутствующее"or"После краша: анализ"
            return result
        end,true)
    end)
end
do
    local photo=bodies.Photo
    local hint=widget(photo,"TextLabel","Фото обрабатывается локальной программой на ПК.\n1. Запусти node photo/server.cjs.\n2. Открой http://127.0.0.1:8765.\n3. Выбери фото → создай → скачай .autov2.\n4. Перенеси файл в Potassium/workspace.",0,0,502,140);hint.BackgroundTransparency=1
    local path=widget(photo,"TextBox","",0,154,502,36)
    path.PlaceholderText="Имя скачанного zero_photo_....autov2";path.ClearTextOnFocus=false
    local find=widget(photo,"TextButton","Найти файл фото в workspace",0,202,502,36)
    local open=widget(photo,"TextButton","Загрузить для Build",0,250,502,40)
    local copy=widget(photo,"TextButton","Скопировать адрес обработчика",0,302,502,36)
    connect(find.MouseButton1Click,idle(function()
        assert(type(listfiles)=="function","listfiles unavailable")
        local files={};for _,p in ipairs(listfiles(""))do if p:match("zero_photo_[^/\\]+%.autov2$")then files[#files+1]=p end end
        table.sort(files);assert(#files>0,"Сначала скачай .autov2 и перенеси в workspace")
        state.photoIndex=((state.photoIndex or 0)%#files)+1;path.Text=files[state.photoIndex]
        log("Фото-файл "..state.photoIndex.." / "..#files)
    end))
    connect(open.MouseButton1Click,idle(function()assert(path.Text~="","Укажи имя файла");loadCurrent(path.Text);for n,b in pairs(bodies)do b.Visible=n=="Build"end end))
    connect(copy.MouseButton1Click,idle(function()assert(type(setclipboard)=="function","Открой http://127.0.0.1:8765 в браузере");setclipboard("http://127.0.0.1:8765");log("Адрес обработчика скопирован")end))
end
do
    local disabled={}
    state.onBusyChanged=function(busy)
        if busy then
            if state.hideFilePicker then state.hideFilePicker()end
            for _,body in pairs(bodies)do for _,button in ipairs(body:GetDescendants())do
                if button:IsA("TextButton")and button~=pauseButton and button~=stopButton and button~=modeButton then
                    local hasInteractable,interactable=pcall(function()return button.Interactable end)
                    disabled[button]={Active=button.Active,Auto=button.AutoButtonColor,Text=button.TextTransparency,Background=button.BackgroundTransparency,Interactable=interactable,HasInteractable=hasInteractable and type(interactable)=="boolean"}
                    if hasInteractable and type(interactable)=="boolean"then button.Interactable=false end
                    button.Active=false;button.AutoButtonColor=false;button.TextTransparency=0.45;button.BackgroundTransparency=0.45
                end
            end end
        else
            for button,prior in pairs(disabled)do if button.Parent then button.Active=prior.Active;button.AutoButtonColor=prior.Auto;button.TextTransparency=prior.Text;button.BackgroundTransparency=prior.Background;if prior.HasInteractable then button.Interactable=prior.Interactable end end end
            disabled={}
        end
    end
end
local minimized=false
local function setMinimized(value)
    minimized=value;panel.Visible=not value;restoreButton.Visible=value
    if value then
        local camera=workspace.CurrentCamera;local viewport=camera and camera.ViewportSize or Vector2.new(1920,1080)
        restoreButton.Position=UDim2.fromOffset(math.clamp(panel.Position.X.Offset,0,math.max(0,viewport.X-150)),math.clamp(panel.Position.Y.Offset,0,math.max(0,viewport.Y-42)))
        drag=nil
    end
end
connect(minimizeButton.MouseButton1Click,function()setMinimized(true)end)
connect(restoreButton.MouseButton1Click,function()setMinimized(false)end)
connect(title.MouseButton2Click,function()setMinimized(not minimized)end)
state.close=function()
    if state.busy then state.cancel=true;state.paused=false;log("Остановка; после завершения нажми закрыть ещё раз");return end
    checkpoint(true);SelectionUI.Release();auditClear();previewClear();for _,c in ipairs(state.connections)do c:Disconnect()end
    gui:Destroy();if env.ZeroJJSBuilder==state then env.ZeroJJSBuilder=nil end
end
connect(closeButton.MouseButton1Click,state.close)
gui.Parent=assert(player:WaitForChild("PlayerGui",10),"PlayerGui missing")
log("Готово. Stealer сохраняет карту; Build загружает .autov2. Режим Batch.")

