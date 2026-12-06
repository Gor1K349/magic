-- Source-only read, exact target selection, retry without repeating decompilation.
local buttons,files,encoded={},{},{}
local methods={}
function methods:FindFirstChild(name)for _,v in ipairs(self.Children)do if v.Name==name then return v end end end
function methods:GetFullName()return self.Name end
function methods:Destroy()self.Destroyed=true end
local function object(name,parent)
    local o=setmetatable({Name=name,Children={},MouseButton1Click={}}, {__index=methods})
    function o.MouseButton1Click:Connect(fn)o.Click=fn;return {Disconnect=function()end} end
    if parent then parent.Children[#parent.Children+1]=o end;return o
end
local player=object("Player");object("PlayerGui",player)
local ps=object("PlayerScripts",player);local cs=object("Controllers",ps)
local combat=object("Combat",cs);local handicap=object("HandicapController",combat);local debugModule=object("DebugController",cs)
object("PrivateModule",cs)
local Http={}
function Http:GenerateGUID()return "guid" end
function Http:JSONEncode(v)encoded[#encoded+1]=v;return "json:"..#encoded end
game={PlaceId=9391468976,PlaceVersion=3695,GetService=function(_,n)return n=="HttpService" and Http or {LocalPlayer=player} end}
local env={};function getgenv()return env end
local broken=true
function writefile(name,text)if broken then files[name]="partial";error("full disk") end;files[name]=text end
function readfile(name)return files[name] end
function isfile(name)return files[name]~=nil end
local calls=0
function decompile(module)
    assert(module==handicap or module==debugModule);calls=calls+1;return string.rep("x",2200000)
end
Instance={new=function(class)local o=object(class);if class=="TextButton" then buttons[#buttons+1]=o end;return o end}
UDim2={fromOffset=function()return {} end};Color3={fromRGB=function()return {} end,new=function()return {} end}
Enum={Font={Gotham="Gotham"}};task={wait=function()end}
assert(loadfile(arg[1] or "workshop/dispatch_sources.luau"))()
buttons[1].Click();local state=env.ZeroJJSDispatchSources
assert(state.pending and not state.saved and calls==2)
assert(not pcall(state.close))
broken=false;buttons[1].Click();assert(state.saved and calls==2 and files[state.saved]==state.pending.Raw)
local report=encoded[1];assert(#report.Sources==2 and #report.Sources[1].Source==2200000 and not report.RequiresModules and not report.Hooks and report.OutgoingRequests==0)
buttons[2].Click();assert(state.closed and not env.ZeroJJSDispatchSources)
print("PASS dispatch sources: exact modules, no require/calls, complete text, partial-write retry, preserve unsaved data, cleanup")
