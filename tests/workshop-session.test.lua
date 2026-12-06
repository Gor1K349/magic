-- Lua 5.4 model of Roblox, native codec and executor hooks. Not a live Potassium test.
local buttons,encoded,files={},{},{}
local function signal()
    local rows={}
    return {ConnectionCount=function() return #rows end,Connect=function(_,fn)
        local c={Connected=true};function c:Disconnect() self.Connected=false end
        rows[#rows+1]={Fn=fn,C=c};return c
    end,Fire=function(...)
        for _,row in ipairs(rows) do if row.C.Connected then row.Fn(...) end end
    end}
end
local methods={}
function methods:IsA(class) return self.ClassName==class end
function methods:GetChildren() return self.Children end
function methods:GetPlayingAnimationTracks() return self.PlayingTracks or {} end
function methods:FindFirstChild(name) for _,child in ipairs(self.Children) do if child.Name==name then return child end end end
function methods:GetFullName()
    local names={};local current=self
    while current and current~=game do table.insert(names,1,current.Name);current=current.Parent end
    return table.concat(names,".")
end
function methods:IsDescendantOf(ancestor)
    local p=self.Parent;while p do if p==ancestor then return true end;p=p.Parent end;return false
end
function methods:Destroy() self.Destroyed=true end
local function object(class,name,parent)
    local value=setmetatable({ClassName=class,Name=name,Parent=parent,Children={},DescendantAdded=signal(),MouseButton1Click=signal()},{__index=methods})
    if parent then parent.Children[#parent.Children+1]=value end;return value
end
game=object("DataModel","game");game.PlaceId=9391468976;game.PlaceVersion=3695
workspace=object("Workspace","Workspace",game)
local rs=object("ReplicatedStorage","ReplicatedStorage",game)
local players=object("Players","Players",game)
local runService={Heartbeat=signal()}
local player=object("Player","TestPlayer",players);players.LocalPlayer=player
object("PlayerGui","PlayerGui",player)
player.Character=object("Model","TestPlayer",workspace);player.CharacterAdded=signal()
local humanoid=object("Humanoid","Humanoid",player.Character)
local animator=object("Animator","Animator",humanoid);animator.AnimationPlayed=signal()
local modules=object("Folder","Modules",rs)
local baseModule=object("ModuleScript","Base64",modules)
local fxModule=object("ModuleScript","BuilderFX",modules)
local listModule=object("ModuleScript","ListData",modules)
local defaultsModule=object("ModuleScript","SkillDefault",modules)
local directDefaults=false
local knit=object("Folder","Knit",rs);local inner=object("Folder","Knit",knit)
local services=object("Folder","Services",inner);local custom=object("Folder","CustomService",services)
local re=object("Folder","RE",custom)
local function remote(name)
    local value=object("RemoteEvent",name,re);value.OnClientEvent=signal();return value
end
local fx,particle,sfx=remote("FX"),remote("PARTICLE"),remote("SFX")
local Http={}
function Http:JSONEncode(value) encoded[#encoded+1]=value;return "json:"..#encoded end
function Http:JSONDecode(value) return encoded[tonumber(value:sub(6))] end
function Http:GenerateGUID() return "abcdef" end
function game:GetService(name) return ({HttpService=Http,ReplicatedStorage=rs,Players=players,RunService=runService})[name] end
local function source(path) local f=assert(io.open(path));local text=f:read("*a");f:close();return text end
function game:HttpGet(url)
    assert(url=="https://raw.githubusercontent.com/Gor1K349/magic/main/workshop/recording_core.luau")
    return source("workshop/recording_core.luau")
end
local brokenCodec=false
local codec={to_base64=function(raw) return string.rep("A",220000)..raw end,
    from_base64=function(code) return brokenCodec and "corrupt" or code:sub(220001) end}
local calls=0;local marker={};local nativeError={}
local function route(fn)
    local implementation=fn
    return function(...) return implementation(...) end
end
local mesh=route(function(actor,data)
    calls=calls+1
    if data.Throw then error(nativeError,0) end
    return marker,nil,false
end)
local nativeFX={Mesh=mesh,Cancel=route(function() return "cancel" end)}
local originalRequire=require
function require(module)
    if module==baseModule then return codec end
    if module==fxModule then return nativeFX end
    if module==listModule then return {AnimList={{{AnimationId="rbxassetid://55"}}}} end
    if module==defaultsModule then
        assert(directDefaults,"model: no native schema available")
        return {LineItems={VISUAL={{"EFFECT",3,"Mesh"},{"TIME",2,1},{"PROJECTILE TAG",3,nil},{"TEXTURE",2,0}}}}
    end
    return originalRequire(module)
end
local function implementationIndex(fn)
    for i=1,50 do local name,value=debug.getupvalue(fn,i);if not name then break end
        if name=="implementation" then return i,value end
    end
    error("test target must have an implementation upvalue")
end
local failRestore=false
local installed={}
function clonefunction(fn) local _,previous=implementationIndex(fn);return previous end
function hookfunction(fn,replacement)
    if failRestore and installed[fn] and replacement==installed[fn] then error("restore denied") end
    local i,previous=implementationIndex(fn);installed[fn]=installed[fn] or previous
    debug.setupvalue(fn,i,replacement);return previous
end
function newcclosure(fn) return fn end
local clock=0;os.clock=function() return clock end
local environment={};function getgenv() return environment end
function typeof(value) if type(value)=="table" and value.ClassName then return "Instance" end;return type(value) end
local diskFailure=false
function writefile(path,data) if diskFailure then error("disk full") end;files[path]=data end
function readfile(path) return files[path] end
local copied;function setclipboard(text) copied=text end
UDim2={fromOffset=function() return {} end};Color3={fromRGB=function() return {} end,new=function() return {} end}
Enum={Font={Gotham="Gotham"}};loadstring=load
Instance={new=function(class)
    local value=object(class,class);if class=="TextButton" then buttons[#buttons+1]=value end;return value
end}
local path=arg[1] or "workshop/session_recorder.luau"
local text=source(path)
assert(not text:find(":FireServer",1,true) and not text:find(":InvokeServer",1,true))
assert(loadfile(path))()
local state=environment.ZeroJJSSessionRecorder
local meta={Kind="SKILL",Phase="BASE",Key=1,Name="Blue",Cooldown=15,Duration=60}
local function click(label)
    for _,button in ipairs(buttons) do if button.Text==label then button.MouseButton1Click:Fire();return end end
    error("button not found: "..label)
end
state.start(meta)
assert(state.active and state.current.HookSelfTest.Passed and state.current.RemoteSubscriptions==3)
clock=1
local props={TEXTURE=999,TIME=0.5,SIZE=3,["BODY PART"]="Head"}
fx.OnClientEvent.Fire(player.Character,{"Mesh","✿",3})
local returned=table.pack(mesh(player.Character,props));assert(returned.n==3 and returned[1]==marker and returned[3]==false)
props.TEXTURE=0
local other=object("Model","Other",workspace)
mesh(other,{TIME=1,SIZE=2});particle.OnClientEvent.Fire(other,{TEXTURE=123})
local track={Animation={AnimationId="rbxassetid://55"},Speed=1,Length=3,Looped=false,Stopped=signal(),TimePosition=1}
animator.AnimationPlayed.Fire(track)
clock=1.25;particle.OnClientEvent.Fire(player.Character,{K_NAME="PARTICLE",TEXTURE=123,UID="runtime"})
clock=1.5;sfx.OnClientEvent.Fire(player.Character,{K_NAME="SFX",ID=456,END=500,SPEED=1})
local ok,err=pcall(mesh,player.Character,{Throw=true,TIME=1,SIZE=2})
assert(not ok and err==nativeError,"hook must preserve error identity")
track.Stopped.Fire()
clock=2;state.stop()
assert(not state.active and #state.takes==1 and #state.takes[1].Rows==4)
assert(state.takes[1].Rows[1].Node.TEXTURE==999,"properties must be copied before native/user mutation")
assert(#state.takes[1].Animations==1 and state.takes[1].Animations[1].Stopped==1.5)
assert(state.takes[1].Animations[1].CatalogMatches[1][1]==1 and state.takes[1].AnimationCatalog.Entries==1)
local before=#state.takes[1].Raw
mesh(player.Character,{TIME=1,SIZE=2})
particle.OnClientEvent.Fire(player.Character,{TEXTURE=999})
assert(#state.takes[1].Raw==before,"stop must restore hooks and disconnect listeners")
local code=state.export();assert(#code>199999)
local output=state.output
local definition=Http:JSONDecode(output[1].DATA)
assert(output[1].KEY==1 and definition.Prop.AWK and not definition.Prop.AWK2)
assert(definition.Line[1].K_NAME=="VISUAL" and definition.Line[1].EFFECT=="Mesh")
assert(definition.Line[3].K_NAME=="PARTICLE" and not definition.Line[3].UID)
click("Копировать часть кода");local part1=copied
click("Следующая часть");click("Копировать часть кода");assert(part1..copied==code)
diskFailure=true;assert(not pcall(state.save));assert(not state.saved)
diskFailure=false;local base=state.save();assert(state.saved and files[base.."_code.txt"]==code)
local saved=Http:JSONDecode(files[base..".json"])
assert(saved.Format=="ZeroJJSSegmentedRecordingV1" and saved.OutgoingRequests==0)
assert(saved.Takes[1].Counts.FX==1 and saved.Takes[1].Counts.DecodedFX==2)
assert(saved.Takes[1].Hooks[1].Cleanup=="restore-call-succeeded")
clock=3;meta.Phase="AWAKE";meta.Name="Awake Blue";state.start(meta)
particle.OnClientEvent.Fire(player.Character,{TEXTURE=888})
clock=4;state.stop();state.export()
assert(#state.output==2 and Http:JSONDecode(state.output[2].DATA).Prop.AWK2)
click("Отложить последний дубль");assert(#state.takes==1 and #state.discarded==1 and not state.code)
click("Вернуть отложенный дубль");assert(#state.takes==2 and #state.discarded==0)
brokenCodec=true;assert(not pcall(state.export));assert(not state.code)
brokenCodec=false;state.export();state.save();state.close();assert(state.closed)
-- A failed restore self-test prevents installing game hooks and remains reviewable.
assert(loadfile(path))();state=environment.ZeroJJSSessionRecorder
failRestore=true
local started=pcall(state.start,meta)
assert(not started and state.needsReconnect and not state.active and #state.takes==1)
state.save();state.close();assert(state.needsReconnect)
failRestore=false
-- This warning deliberately blocks re-execution until a real reconnect; model a fresh environment.
environment={}
-- Missing hook APIs must leave ordinary event capture functional, without claiming FX recovery.
hookfunction=nil;clonefunction=nil
assert(loadfile(path))();state=environment.ZeroJJSSessionRecorder
clock=5;state.start(meta);assert(not state.current.HookSelfTest.Passed)
fx.OnClientEvent.Fire(player.Character,{"Mesh",1,2})
clock=6;state.stop();assert(#state.takes[1].Rows==0 and not pcall(state.export))
state.save();state.close()
-- Current native schema selects event decoding, even without executor hook APIs.
directDefaults=true
local fx2,sfx2,particle2,look=remote("FX2"),remote("SFX2"),remote("PARTICLE2"),remote("LOOK")
assert(loadfile(path))();state=environment.ZeroJJSSessionRecorder
clock=7;state.start(meta)
assert(state.current.FXMode=="native-packed" and state.current.HookSelfTest.Skipped and #state.hooks==0)
assert(state.current.RemoteSubscriptions==7)
local input={"Mesh","✿","✿",1234}
fx2.OnClientEvent.Fire(player.Character,input);input[4]=0
mesh(player.Character,{TIME=1,SIZE=2}) -- no hook: cannot duplicate a remote-derived command
fx.OnClientEvent.Fire(player.Character,{"Mesh",0.5,"✿",999})
sfx2.OnClientEvent.Fire(player.Character,{ID=456})
particle2.OnClientEvent.Fire(player.Character,{TEXTURE=321})
look.OnClientEvent.Fire(player.Character,{TIME=1,SMOOTHNESS=40},player.Character,humanoid)
look.OnClientEvent.Fire(player.Character,{TIME=1},other,humanoid)
look.OnClientEvent.Fire(player.Character,{TIME=1,["RELATIVE FROM BRANCH"]=true},nil,humanoid)
particle2.OnClientEvent.Fire(player.Character,{TEXTURE=654,["BODY PART"]="Right Arm",["PROJECTILE TAG"]="HP"})
local bullets=object("Folder","Bullets",workspace);local projectile=object("Part","Custom",bullets)
particle2.OnClientEvent.Fire(projectile,{TEXTURE=765,["PROJECTILE TAG"]="HP",DONE_FOR={[player.Character]=true}})
fx2.OnClientEvent.Fire(other,{"Mesh",1,"✿",555})
fx2.OnClientEvent.Fire(player.Character,{"Unknown",1})
clock=8;state.stop()
local captured=state.takes[1]
assert(#captured.Rows==6 and #captured.Hooks==0)
assert(captured.Rows[6].Node.TEXTURE==654 and not captured.Rows[6].Node["PROJECTILE TAG"])
assert(captured.Counts.PARTICLE==3,"projectile-bound packets must remain raw-only")
assert(captured.Rows[1].Node.TEXTURE==1234 and captured.Rows[1].Node.TIME==1)
assert(captured.Counts.FX==3 and captured.Counts.DecodedFX==2)
assert(captured.Rows[5].Node.K_NAME=="LOOK" and captured.Rows[5].Node["LAST HIT"]==-1)
assert(captured.Raw[1].Channel:match("FX2$") and captured.Raw[1].Kind=="FX")
assert(captured.Raw[5].Arguments.Entries[4].Value.Path==humanoid:GetFullName(),"LOOK must retain its lifetime holder")
local rawCount=#captured.Raw
look.OnClientEvent.Fire(player.Character,{TIME=1});fx2.OnClientEvent.Fire(player.Character,{"Mesh",1})
assert(#captured.Raw==rawCount,"direct decoding listeners must disconnect on stop")
state.export();state.save();state.close()
-- Read-only full timeline, with one signal subscription per native track.
local deferred={};task={defer=function(fn) deferred[#deferred+1]=fn end}
local function flushDeferred() local pending=deferred;deferred={};for _,fn in ipairs(pending) do fn() end end
local function animationTrack()
    local t={Animation={AnimationId="rbxassetid://55"},Speed=1,Length=0,Looped=false,TimePosition=0,
        IsPlaying=true,WeightCurrent=0,WeightTarget=1,Priority="Action",Stopped=signal(),Ended=signal(),DidLoop=signal(),Properties={}}
    function t:GetPropertyChangedSignal(name) self.Properties[name]=self.Properties[name] or signal();return self.Properties[name] end
    return t
end
local idle=animationTrack();idle.Looped=true;idle.TimePosition=0.4;animator.PlayingTracks={idle}
assert(loadfile(path))();state=environment.ZeroJJSSessionRecorder
clock=10;state.start(meta)
assert(state.current.AnimationTrace.HeartbeatConnected and #state.current.Animations==1 and not state.current.Origin)
assert(state.current.Animations[1].AlreadyPlaying)
local action=animationTrack();clock=11;animator.AnimationPlayed.Fire(action)
local first=state.current.Animations[2]
clock=11.001;action.Speed=2.5;action.Length=3;action.TimePosition=0.75;action.Properties.Speed.Fire()
clock=11.002;flushDeferred()
assert(first.Samples[#first.Samples].Event=="deferred-start" and first.Samples[#first.Samples].Position==0.75)
clock=11.02;action.TimePosition=0.8;action.WeightCurrent=0.6;runService.Heartbeat.Fire()
clock=11.03;action.Speed=0;action.Properties.Speed.Fire()
clock=11.04;action.Speed=-1;action.Properties.Speed.Fire()
clock=11.08;action.TimePosition=0.76;runService.Heartbeat.Fire();action.DidLoop.Fire()
local oldCount=#first.Samples
clock=11.1;action.TimePosition=0.1;action.Speed=1;animator.AnimationPlayed.Fire(action)
local replaced=state.current.Animations[3]
action.Stopped.Fire();action.Ended.Fire()
assert(not replaced.Stopped and not replaced.FadeEndedAt)
clock=11.2;action.TimePosition=0.3;animator.AnimationPlayed.Fire(action)
local last=state.current.Animations[4];flushDeferred()
assert(last.Samples[#last.Samples].Event=="deferred-start")
assert(replaced.Samples[#replaced.Samples].Event~="deferred-start","stale deferred jobs cannot sample a newer play")
clock=11.3;action.IsPlaying=false;action.TimePosition=0.35;action.WeightCurrent=0.7;action.WeightTarget=0;action.Stopped.Fire()
clock=11.4;action.WeightCurrent=0.2;runService.Heartbeat.Fire()
assert(last.Samples[#last.Samples].WeightCurrent==0.2 and last.Stopped)
clock=11.5;action.TimePosition=0;action.WeightCurrent=0;action.Ended.Fire()
assert(last.FinalPosition==0.35 and last.FadeEndedAt==1.5)
assert(action.Stopped.ConnectionCount()==1 and action.Ended.ConnectionCount()==1,"replays must reuse listeners")
clock=12;state.stop()
local observed=state.takes[1]
assert(#first.Samples==oldCount and not first.PositionAtRecordStop and first.LastPositionBeforeReplay==0.76)
assert(observed.Animations[1].RecordEndedAt==2 and not observed.Animations[1].Stopped)
assert(observed.AnimationTrace.Stats.Tracks==2 and observed.AnimationTrace.Stats.Plays==4)
assert(observed.AnimationTrace.Stats.Restarts==2 and observed.AnimationTrace.Stats.IgnoredStopSignals==1)
assert(observed.AnimationTrace.Stats.IgnoredEndSignals==1 and observed.AnimationTrace.Stats.HeartbeatFrames==3)
local samples=observed.AnimationTrace.Stats.Samples
clock=13;runService.Heartbeat.Fire();action.Stopped.Fire();flushDeferred()
assert(observed.AnimationTrace.Stats.Samples==samples and not state.animationTrace and not state.sampleAnimations)
state.save();state.close();animator.PlayingTracks={}
print("PASS session model: legacy hook fallback, native packed FX/FX2 without hooks or duplicates, SFX2/PARTICLE2, LOOK context/target exclusion, codec/save/cleanup/phase regressions")
