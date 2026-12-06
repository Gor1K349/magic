-- Model only: exact native read query, sparse indices, full values, save retry.
local files,encoded,buttons={},{},{}
local methods={}
function methods:FindFirstChild(name) for _,c in ipairs(self.Children) do if c.Name==name then return c end end end
function methods:GetFullName() return self.Name end
function methods:IsA(class) return self.ClassName==class end
function methods:Destroy() self.Destroyed=true end
local function object(class,name,parent)
 local o=setmetatable({ClassName=class,Name=name,Children={},MouseButton1Click={}}, {__index=methods})
 function o.MouseButton1Click:Connect(fn) o.Click=fn;return {Disconnect=function() end} end
 if parent then parent.Children[#parent.Children+1]=o end;return o
end
local player=object("Player","Player");object("PlayerGui","PlayerGui",player)
local rs=object("ReplicatedStorage","ReplicatedStorage")
local modules=object("Folder","Modules",rs);local dataModule=object("ModuleScript","ListData",modules)
local remotes=object("Folder","Remotes",rs);local remote=object("RemoteFunction","EmoteList",remotes)
local a=object("Animation","Known");a.AnimationId="rbxassetid://123"
local b=object("Animation","Sparse");b.AnimationId="rbxassetid://456"
local Http={};function Http:GenerateGUID() return "test" end
function Http:JSONEncode(value) encoded[#encoded+1]=value;return "json:"..#encoded end
local env={};function getgenv() return env end
local calls=0;local failure=false
function remote:InvokeServer(...)
 assert(select('#',...)==0);calls=calls+1
 if failure then error("query failed") end
 return {Named="rbxassetid://789",Url="https://www.roblox.com/asset/?id=987",Numeric=321,Long=string.rep("A",220000)}
end
game={PlaceId=9391468976,PlaceVersion=3695}
function game:GetService(name)return ({ReplicatedStorage=rs,HttpService=Http,Players={LocalPlayer=player}})[name] end
local originalRequire=require
function require(module) if module==dataModule then return {AnimList={[1]={[1]=a,[3]=b}}} end;return originalRequire(module) end
function typeof(v) if type(v)=="table" and v.ClassName then return "Instance" end;return type(v) end
local broken=true
function writefile(path,value) if broken then error("disk full") end;files[path]=value end
function readfile(path)return files[path] end
Instance={new=function(class)local o=object(class,class);if class=="TextButton" then buttons[#buttons+1]=o end;return o end}
UDim2={fromOffset=function() return {} end};Color3={fromRGB=function() return {} end,new=function() return {} end};Enum={Font={Gotham="Gotham"}}
local path=arg[1] or "workshop/animation_catalog.luau"
assert(loadfile(path))();local state=env.ZeroJJSAnimationCatalog
local ok=pcall(state.read);assert(not ok and calls==1 and state.report and not state.pending and not state.saved)
assert(not pcall(state.read) and calls==1,"query must never be repeated by save retry")
broken=false;state.save();assert(calls==1 and state.saved and files[state.path])
local report=state.report
assert(report.Format=="ZeroJJSAnimationCatalogV1" and report.OutgoingRequests==1 and not report.Hooks and report.SkillsPlayed==0)
assert(#report.NativeAnimations==2 and #report.Emotes==4 and #report.Errors==0)
local uses={};for _,r in ipairs(report.NativeAnimations) do uses[r.Use[2]]=r.AssetId end
assert(uses[1]=="123" and uses[3]=="456","sparse native indices must remain native indices")
local emotes={};for _,r in ipairs(report.Emotes)do emotes[r.Name]=r end
assert(emotes.Named.AssetId=="789" and emotes.Numeric.AssetId=="321" and emotes.Url.AssetId=="987")
assert(#emotes.Long.Raw==220000 and not emotes.Long.AssetId)
buttons[3].Click();assert(state.closed)
failure=true;assert(loadfile(path))();state=env.ZeroJJSAnimationCatalog
state.read();assert(state.saved and calls==2 and #state.report.Errors==1 and not state.pending)
print("PASS animation catalog: one normal EmoteList query, no skill calls/hooks, sparse index preservation, full strings/raw response, disk retry without repeated query, server failure report")
