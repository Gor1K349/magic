-- Read-only mechanics capture model, not live Roblox physics validation.
local buttons,files={},{ }
local function signal()
 local rows={}
 return {Connect=function(_,fn)local c={On=true};function c:Disconnect()self.On=false end;rows[#rows+1]={Fn=fn,C=c};return c end,
  Fire=function(...)for _,r in ipairs(rows)do if r.C.On then r.Fn(...)end end end,
  Count=function()return #rows end}
end
local methods={}
function methods:IsA(c)return self.ClassName==c or c=="BasePart"and self.ClassName=="Part"end
function methods:GetChildren()return self.Children end
function methods:GetDescendants()local out={};local function visit(o)for _,c in ipairs(o.Children)do out[#out+1]=c;visit(c)end end;visit(self);return out end
function methods:FindFirstChild(n)for _,c in ipairs(self.Children)do if c.Name==n then return c end end end
function methods:GetAttributes()return self.Attributes end
function methods:GetFullName()return self.Parent and self.Parent:GetFullName().."."..self.Name or self.Name end
function methods:IsDescendantOf(p)local a=self.Parent;while a do if a==p then return true end;a=a.Parent end;return false end
function methods:Destroy()self.Destroying.Fire();self.Parent=nil;self.AncestryChanged.Fire(self,nil)end
local function vec(x,y,z)return {TypeName="Vector3",X=x,Y=y,Z=z}end
local function cf(x)local t={TypeName="CFrame"};function t:GetComponents()return x,0,0,1,0,0,0,1,0,0,0,1 end;return t end
local function object(class,name,parent)
 local o=setmetatable({ClassName=class,Name=name,Parent=parent,Children={},Attributes={},MouseButton1Click=signal(),
 DescendantAdded=signal(),AncestryChanged=signal(),Destroying=signal(),AttributeChanged=signal(),ChildAdded=signal()}, {__index=methods})
 if class=="RemoteEvent"or class=="UnreliableRemoteEvent"then o.OnClientEvent=signal()end
 if class=="Part"then o.CFrame=cf(0);o.AssemblyLinearVelocity=vec(0,0,0);o.AssemblyAngularVelocity=vec(0,0,0);o.Size=vec(1,1,1);o.Anchored=false;o.CanCollide=false;o.CanQuery=true;o.CanTouch=true;o.Transparency=1 end
 if parent then
  parent.Children[#parent.Children+1]=o;parent.ChildAdded.Fire(o)
  local p=parent;while p do p.DescendantAdded.Fire(o);p=p.Parent end
 end
 return o
end
workspace=object("Workspace","Workspace")
local chars=object("Folder","Characters",workspace);local bullets=object("Folder","Bullets",workspace)
local player=object("Player","Player");object("PlayerGui","PlayerGui",player)
player.Character=object("Model","Player",chars);object("Part","HumanoidRootPart",player.Character)
local selfHum=object("Humanoid","Humanoid",player.Character);selfHum.Health=100;selfHum.MaxHealth=100;selfHum.HealthChanged=signal()
local dummy=object("Model","Dummy",chars);object("Part","HumanoidRootPart",dummy)
local target=object("Humanoid","Humanoid",dummy);target.Health=100;target.MaxHealth=math.huge;target.HealthChanged=signal()
local aura=object("Part","Custom",bullets)
local rs=object("ReplicatedStorage","ReplicatedStorage");local knit=object("Folder","Knit",rs);local inner=object("Folder","Knit",knit)
local services=object("Folder","Services",inner);local custom=object("Folder","CustomService",services);local re=object("Folder","RE",custom)
local packet=object("RemoteEvent","PARTICLE",re);packet.OnClientEvent=signal()
local hitboxService=object("Folder","HitboxService",services)
local hitbox=object("RemoteEvent","Hitbox",object("Folder","RE",hitboxService))
local unrelated=object("RemoteEvent","Effects",object("Folder","OtherService",services))
local callback=object("RemoteFunction","Hitbox",hitboxService)
local nativeCallback=function()error("observer must not call or replace callbacks")end;callback.OnClientInvoke=nativeCallback
local nativeCalls=0;hitbox.OnClientEvent:Connect(function()nativeCalls=nativeCalls+1 end)
local run={Heartbeat=signal()};local focus
local input={InputBegan=signal(),InputEnded=signal(),GetFocusedTextBox=function()return focus end}
local encoded={};local Http={};function Http:JSONEncode(v)encoded[#encoded+1]=v;return "json:"..#encoded end
function Http:GenerateGUID()return "guid"end
game={PlaceId=9391468976,PlaceVersion=3695}
function game:GetService(n)return ({HttpService=Http,ReplicatedStorage=rs,Players={LocalPlayer=player},RunService=run,UserInputService=input})[n]end
local env={};function getgenv()return env end
function typeof(v)if type(v)=="table"then if v.ClassName then return "Instance"end;if v.TypeName then return v.TypeName end end;return type(v)end
local broken=false;function writefile(p,v)if broken then error("full disk")end;files[p]=v end
function readfile(p)return files[p]end
Instance={new=function(c)local v=object(c,c);if c=="TextButton"then buttons[#buttons+1]=v end;return v end}
UDim2={fromOffset=function()return {}end};Color3={fromRGB=function()return {}end,new=function()return {}end};Enum={Font={Gotham="Gotham"}}
local clock=0;os.clock=function()return clock end
local path=arg[1] or "workshop/mechanics_recorder.luau"
local f=assert(io.open(path));local src=f:read("*a");f:close()
assert(not src:find(":FireServer",1,true)and not src:find(":InvokeServer",1,true)and not src:find("hookfunction",1,true))
assert(loadfile(path))();local state=env.ZeroJJSMechanicsRecorder;state.start()
assert(state.active and state.report.ReadyAt==0 and #state.report.Projectiles==1 and state.report.Projectiles[1].AlreadyPresent)
assert(state.report.Version=="0.2.1"and #state.report.ChannelCoverage==9)
local function coverage(service,channel)
 for _,row in ipairs(state.report.ChannelCoverage)do if row.Service==service and row.Channel==channel then return row end end
 error("missing coverage row")
end
assert(coverage("HitboxService","Hitbox").Subscriptions==1 and coverage("HitboxService","Hitbox").RemotesFound==2)
assert(#coverage("HitboxService","Hitbox").Errors==1 and callback.OnClientInvoke==nativeCallback)
assert(not coverage("HandicapService","Effects").ServiceFound)
local function field(node,key)
 for _,entry in ipairs(node.Entries or{})do if entry.Key==key then return entry.Value end end
end
hitbox.OnClientEvent.Fire(player.Character,cf(2),8,hitbox,nil)
local first=state.report.MechanicEvents[1]
assert(first.Service=="HitboxService"and first.ArgumentCount==5 and field(first.Arguments,"n")==5)
assert(field(first.Arguments,2).Type=="CFrame"and field(first.Arguments,3)==8 and field(first.Arguments,5)==nil)
assert(first.Attribution=="not inferred"and nativeCalls==1)
unrelated.OnClientEvent.Fire({DAMAGE=999},"DamageCounter")
assert(#state.report.MechanicEvents==1,"same channel name in another service must be ignored")
local handicap=object("Folder","HandicapService",services)
local effects=object("UnreliableRemoteEvent","Effects",object("Folder","RE",handicap))
effects.OnClientEvent.Fire({[dummy]={Amount=6}},"DamageCounter",false,nil)
local damage=state.report.MechanicEvents[2]
assert(damage.Subtype=="DamageCounter"and damage.ArgumentCount==4 and field(damage.Arguments,3)==false)
assert(field(damage.Arguments,4)==nil and field(damage.Arguments,"n")==4 and field(damage.Arguments,1).Type=="table")
assert(coverage("HandicapService","Effects").ServiceFound and coverage("HandicapService","Effects").Events==1)
-- A second event under an existing service is subscribed once, even if its
-- ancestor is also reported as DescendantAdded with the whole subtree.
local late=object("RemoteEvent","Hitbox",object("Folder","Late",hitboxService))
services.DescendantAdded.Fire(hitboxService)
late.OnClientEvent.Fire(nil,false,math.huge,nil)
assert(#state.report.MechanicEvents==3 and coverage("HitboxService","Hitbox").Subscriptions==2)
assert(state.report.MechanicEvents[3].ArgumentCount==4 and field(state.report.MechanicEvents[3].Arguments,3).Type=="nonfinite-number")
clock=1;local bullet=object("Part","Custom",bullets)
local body=object("BodyVelocity","Force",bullet);body.Velocity=vec(20,0,0);body.MaxForce=vec(math.huge,0,0);body.P=1000
run.Heartbeat.Fire()
packet.OnClientEvent.Fire(bullet,{DONE_FOR={[player.Character]=true},TEXTURE=123,UID="one"})
packet.OnClientEvent.Fire(dummy,{TEXTURE=999})
assert(#state.report.Packets==1 and state.report.Packets[1].Actor.TrackId==2)
assert(#state.report.TargetPackets==1 and state.report.TargetPackets[1].Association=="observed-target-candidate")
assert(state.report.TargetPackets[1].TargetHealthObjectId==state.report.Targets[2].ObjectId)
assert(state.report.TargetPackets[1].Actor.ObjectId==state.report.Targets[2].Model.ObjectId)
assert(state.report.TargetPackets[1].Attribution=="not inferred")
local stray=object("Part","Unrelated",workspace);packet.OnClientEvent.Fire(stray,{TEXTURE=888})
assert(#state.report.TargetPackets==1 and #state.report.Packets==1,"unobserved actors must not become target effects")
assert(coverage("CustomService","PARTICLE").Events==3 and coverage("CustomService","PARTICLE").Recorded==2)
assert(state.report.Projectiles[2].Associations[1].OwnCharacterInDoneFor)
clock=1.1;target.Health=70;target.HealthChanged.Fire(70)
assert(state.report.HealthChanges[1].Delta==-30 and state.report.HealthChanges[1].Attribution=="not inferred")
assert(state.report.Targets[2].MaxHealth.Type=="nonfinite-number")
local key={KeyCode={Name="One"},UserInputType={Name="Keyboard"}}
input.InputBegan.Fire(key,false);focus={};input.InputBegan.Fire(key,false);focus=nil
input.InputBegan.Fire({KeyCode={Name="Z"},UserInputType={Name="Keyboard"}},false);input.InputEnded.Fire(key,false)
assert(#state.report.Inputs==2)
clock=1.2;bullet.Parent=nil;bullet.AncestryChanged.Fire(bullet,nil)
assert(state.report.Projectiles[2].EndReason=="parent-nil")
bullet.Parent=bullets;bullets.DescendantAdded.Fire(bullet)
packet.OnClientEvent.Fire(bullet,{DONE_FOR={[player.Character]=true},UID="two"})
assert(#state.report.Projectiles==3 and state.report.Projectiles[3].ObjectId==state.report.Projectiles[2].ObjectId)
assert(state.report.Projectiles[3].Epoch==2 and state.report.Packets[2].Actor.TrackId==3)
assert(bullet.AncestryChanged.Count()==1,"pooled objects must not accumulate listeners")
clock=1.4;run.Heartbeat.Fire();broken=true;assert(not pcall(state.stop))
assert(not state.active and not state.saved and state.report.Duration==1.4)
local r=state.report;local frames=#r.CasterFrames;local packets=#r.Packets
local mechanics=#r.MechanicEvents
local targetPackets=#r.TargetPackets
clock=2;run.Heartbeat.Fire();packet.OnClientEvent.Fire(bullet,{});packet.OnClientEvent.Fire(dummy,{TEXTURE=123});effects.OnClientEvent.Fire({},"DamageCounter");hitbox.OnClientEvent.Fire(nil)
assert(#r.CasterFrames==frames and #r.Packets==packets and #r.TargetPackets==targetPackets and #r.MechanicEvents==mechanics and nativeCalls==2)
broken=false;state.save();assert(state.saved and files[state.path]and r.OutgoingRequests==0 and r.GameEdits==0)
-- Nonfinite vector components must remain JSON-compatible typed values.
local function hasInf(v)
 if type(v)~="table"then return false end
 if v.Type=="nonfinite-number"then return true end
 for _,c in pairs(v)do if hasInf(c)then return true end end;return false
end
assert(hasInf(r.Projectiles[3].Samples),"infinite force limits must not break JSON encoding")
buttons[4].MouseButton1Click.Fire();assert(state.closed)
print("PASS mechanics: target FX retain actor/health links without attribution, legacy caster/projectile packet format, scoped dynamic combat subscriptions, exact nil/false arity, native callbacks, coverage/deduplication, pooled motion, health/inputs, cleanup and disk retry")
