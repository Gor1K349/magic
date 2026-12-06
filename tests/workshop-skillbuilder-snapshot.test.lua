-- Model of the available editor; no gameplay mutations or unknown module calls.
local buttons,files,encoded={},{},{}
local methods={}
function methods:FindFirstChild(name)for _,c in ipairs(self.Children)do if c.Name==name then return c end end end
function methods:GetChildren()return self.Children end
function methods:GetAttributes()return self.Attributes or {} end
function methods:GetAttribute(name)return (self.Attributes or {})[name] end
function methods:GetFullName()return self.Parent and self.Parent:GetFullName().."."..self.Name or self.Name end
function methods:IsA(class)return self.ClassName==class or class=="BasePart" and self.ClassName=="Part" end
function methods:Destroy()self.Destroyed=true end
local function object(class,name,parent)
 local o=setmetatable({ClassName=class,Name=name,Children={},Parent=parent,MouseButton1Click={}}, {__index=methods})
 function o.MouseButton1Click:Connect(fn)o.Click=fn;return {Disconnect=function()end} end
 if parent then parent.Children[#parent.Children+1]=o end;return o
end
local player=object("Player","Player");local pg=object("PlayerGui","PlayerGui",player)
local rs=object("ReplicatedStorage","ReplicatedStorage");local modules=object("Folder","Modules",rs)
local known={};for _,name in ipairs({"SkillDefault","ListData","BuilderFX","Base64"})do known[name]=object("ModuleScript",name,modules) end
local trap=object("ModuleScript","CustomSkillTrap",modules)
local remotes=object("Folder","Remotes",rs);local remote=object("RemoteFunction","EmoteList",remotes)
local calls=0;function remote:InvokeServer(...)assert(select('#',...)==0);calls=calls+1;return nil,{SecondReturn="preserved"} end
workspace=object("Workspace","Workspace");local logic=object("Folder","Logic",workspace)
local char=object("Part","Character",logic);char.Attributes={Dict="character-json",MoveName="Gojo"}
local field=object("StringValue","Stored",char);field.Value=string.rep("A",220000)
local Http={};function Http:GenerateGUID()return "guid" end
function Http:JSONEncode(v)encoded[#encoded+1]=v;return "json:"..#encoded end
function Http:JSONDecode(v)
 if v=="character-json"then return {{K_NAME="SKILL",NAME="Known",DATA="body-json"}} end
 assert(v=="body-json");return {Line={{K_NAME="HITBOX",DAMAGE=12}},Req={},Branch={Hit={Line={{K_NAME="TELEPORT"}}}}}
end
game={PlaceId=9391468976,PlaceVersion=3695}
function game:GetService(name)return ({ReplicatedStorage=rs,HttpService=Http,Players={LocalPlayer=player}})[name] end
local env={};function getgenv()return env end
function typeof(v)if type(v)=="table"and v.ClassName then return "Instance"end;return type(v)end
local requires={};local oldRequire=require
function require(m)
 requires[#requires+1]=m
 assert(m~=trap,"unknown matching modules must not execute")
 if m==known.SkillDefault then local t={LineItems={HITBOX={{"DAMAGE",2,10}},BRANCH={{"BRANCH",3,"Hit"}}},defaultProp={DMG=1}};t.Self=t;return t end
 if m==known.ListData then local a=object("Animation","Test");a.AnimationId="rbxassetid://123";return {AnimList={{a}}} end
 if m==known.BuilderFX then return {Mesh=function()error("must not execute")end} end
 if m==known.Base64 then return {to_base64=function()error("must not execute")end} end
 return oldRequire(m)
end
local sourceCalls=0
function decompile(o)sourceCalls=sourceCalls+1;return o.Name=="Builder" and string.rep("x",2200000) or "return {}"end
local broken=true;function writefile(p,v)if broken then error("full disk")end;files[p]=v end
function readfile(p)return files[p]end
Instance={new=function(class)local o=object(class,class);if class=="TextButton"then buttons[#buttons+1]=o end;return o end}
UDim2={fromOffset=function()return {}end};Color3={fromRGB=function()return {}end,new=function()return {}end};Enum={Font={Gotham="Gotham"}}
local failYield=false;task={wait=function()if failYield then error("interrupted")end end}
local path=arg[1] or "workshop/skillbuilder_snapshot.luau"
assert(loadfile(path))();local s=env.ZeroJJSSkillBuilderSnapshot
assert(not pcall(s.read) and not s.started and calls==0 and #requires==0,"no editor: no calls and a retry remains possible")
local editor=object("ScreenGui","BuildTools",pg);editor.Enabled=true
local main=object("LocalScript","Main",editor);object("ModuleScript","Builder",main);object("ModuleScript","Properties",main)
local textBox=object("TextBox","Code",editor);textBox.Text=string.rep("B",220000)
assert(not pcall(s.read) and s.started and not s.pending and not s.saved)
assert(calls==1 and #requires==4 and sourceCalls==8)
assert(not pcall(s.read) and calls==1 and #requires==4)
broken=false;s.save();assert(s.saved and files[s.path])
local r=s.report
assert(r.Format=="ZeroJJSSkillBuilderSnapshotV1" and r.OutgoingRequests==1 and r.GameEdits==0 and not r.Hooks)
assert(#r.FunctionSchemas==2 and #r.ModuleData==4 and #r.Characters==1 and #r.Characters[1].DecodedEntries==1)
assert(r.EmoteListResult.FirstType=="nil" and r.EmoteListResult.ReturnCount==2 and r.EmoteListResult.Response.Type=="table")
local big=0;for _,x in ipairs(r.Sources)do if x.Name=="Builder"then big=#x.Source end end;assert(big==2200000)
local savedText;for _,x in ipairs(r.EditorObjects)do if x.Name=="Code"then savedText=x.Text end end;assert(#savedText==220000)
local hasTrap=false;for _,x in ipairs(r.Sources)do if x.Name=="CustomSkillTrap"then hasTrap=true end end;assert(hasTrap)
buttons[3].Click();assert(s.closed)
-- Unexpected interruption preserves partial results for a write-only retry.
assert(loadfile(path))();s=env.ZeroJJSSkillBuilderSnapshot;failYield=true
assert(not pcall(s.read) and not s.pending and s.report.Incomplete)
failYield=false;local before=calls;s.save();assert(s.saved and calls==before)
print("PASS SkillBuilder snapshot: editor preflight, full schemas/source/text, Character DATA/Branch, cycles, unknown modules never required, nil/multi-return query, one request, disk retry, partial interruption")
