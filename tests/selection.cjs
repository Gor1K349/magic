const fs=require('node:fs'),path=require('node:path'),run=require('./lua.cjs');
const root=path.resolve(__dirname,'..'),src=n=>fs.readFileSync(path.join(root,'src',n+'.luau'),'utf8');
run(fs.readFileSync(path.join(root,'script.luau'),'utf8'),true);
const fixture=String.raw`
local entries,alive={},{}
local function part(name,class,kind,x,material,color,collision,transparency)
 local p={Name=name,ClassName=class,Position={X=x,Y=0,Z=0},Material={Name=material or"Plastic"},Color=color or{R=1,G=1,B=1},CanCollide=collision~=false,Transparency=transparency or 0,Parent=true,Attributes={}}
 p.Shape={Name="Block"};p.Size={X=2,Y=2,Z=2};p.CFrame={x,0,0,1,0,0,0,1,0,0,0,1}
 function p:GetAttribute(k)return self.Attributes[k]end
 function p:IsA(k)return k==self.ClassName end
 function p:IsDescendantOf()return self.Breakable==true end
 function p:FindFirstChild()end
 alive[p]=true;entries[#entries+1]={Part=p,Name=name,ClassName=class,Kind=kind};return p
end
local a=part("A","Part","geometry",0)
local b=part("Wedge","WedgePart","geometry",10)
local c=part("NPC","Part","logic",5)
local d=part("Dummy","Part","logic",50,"Metal",{R=1,G=0,B=0},false,0.5)
local e=part("Truss","TrussPart","geometry",100)
local cancellation=false
local S=makeSelection({live=function(p)return alive[p]end,gate=function()assert(not cancellation,"cancelled")end,position=function(p)return{p.Position.X,0,0}end,
 read=function(p,k)if k=="Color"then return{p.Color.R,p.Color.G,p.Color.B}elseif k=="Material"then return p.Material.Name else return p[k]end end})
assert(#S.Find(entries,{Types={Part=true}})==1)
assert(#S.Find(entries,{Types={Logic=true}})==2)
assert(#S.Find(entries,{Types={["Logic:NPC"]=true,WedgePart=true}})==2)
assert(#S.Find(entries,{Scope="Radius",Center={0,0,0},Radius=10})==3)
S.Change("Replace");assert(#S.List()==3)
S.Find(entries,{Types={Logic=true}});S.Change("Invert");assert(#S.List()==3 and not S.Selected[c]and S.Selected[d]and S.Selected[a])
S.Change("Remove");assert(#S.List()==2)
assert(#S.Find(entries,{Scope="Build",BuildParts={[e]=true}})==1)
S.Change("Add");assert(#S.List()==3)
assert(#S.Find(entries,{Material="Metal",Color={1,0,0},Transparency=0.5,CanCollide=false})==1)
S.Change("Replace");assert(S.Selected[d]and #S.List()==1)
alive[d]=false;assert(#S.List()==0);alive[d]=true
assert(not pcall(S.Find,entries,{Scope="Radius",Center={0,0,0},Radius=-1}))
cancellation=true;assert(not pcall(S.Find,entries,{}));cancellation=false
-- Actual UI controllers; network and Roblox primitives modeled, no target execution.
local widgets={}
local function signal()return{Connect=function(self,fn)self.fn=fn;return{Disconnect=function()end}end}end
local function node(class)
 local v={ClassName=class,Attributes={},FocusLost=signal(),MouseButton1Click=signal()}
 function v:SetAttribute(k,x)self.Attributes[k]=x end
 function v:GetAttribute(k)return self.Attributes[k]end
 function v:Destroy()self.Destroyed=true end
 return v
end
Instance={new=node};workspace={};game={PlaceId=9391468976,PlaceVersion=3695};task={wait=function()end};UDim2={fromOffset=function()return{}end}
Color3={fromRGB=function(r,g,b)return{R=r/255,G=g/255,B=b/255}end};Enum={Material={Plastic=true,Metal=true,ForceField=true}}
local body={GetChildren=function()return widgets end}
local commands,files,saved=0,{},nil
local state={created={a,b,e},currentBuildParts={[a]=true,[b]=true,[e]=true}}
local D={state=state,body=body,player={Character={FindFirstChild=function()return{Position={X=0,Y=0,Z=0}}end}},logicRoot={},destructRoot={}}
for _,v in ipairs({c,d})do v.Parent=D.logicRoot end
local function encode(x)
 if type(x)~="table"then return tostring(x)end
 local s="[";for _,v in ipairs(x)do s=s..encode(v)..","end;return s.."]"
end
function D.widget(_,class,text,x,y,w,h)local n=node(class);n.Text=text;widgets[#widgets+1]=n;return n end
function D.connect(s,fn)return s:Connect(fn)end
function D.idle(fn)return fn end
function D.run(_,fn)fn()end
function D.gate()assert(not cancellation)end
function D.log()end
function D.progress()end
function D.candidates()return entries end
function D.live(p)return alive[p]end
function D.components(v)return v end
function D.encode(v)return encode(v)end
function D.write(f,v)files[f]=v end
function D.save(s,name)saved={Selected=s,Name=name}end
function D.color(c)return{R=c[1],G=c[2],B=c[3]}end
function D.apply(_,args,predicate)
 commands=commands+1
 for _,p in ipairs(args[2])do
  if args[1]=="Color"then p.Color=args[3]
  elseif args[1]=="Collide"then if args[3]then p.CastShadow=args[4]else p.CanCollide=args[4]end
  elseif args[1]=="Breakable"then p.Breakable=args[3]
  elseif args[1]=="Material"then p.Material={Name=args[3]}
  elseif args[1]=="Transparency"then p.Transparency=tonumber(args[3])
  else error("unexpected setter")end
 end
 assert(predicate(),"UI readback mismatch")
end
local Logic={Mappings={NPC={},Dummy={}},ColorSupported=function()return false end,Equal=function(a,b)return encode(a)==encode(b)end}
local controller=makeSelectionUI(D,Logic)
local function click(text)for _,w in ipairs(widgets)do if w.Text==text and w.MouseButton1Click.fn then return w.MouseButton1Click.fn()end end;error("Missing button "..text)end
local function set(hint,value)for _,w in ipairs(widgets)do if w.PlaceholderText==hint then w.Text=value;return end end;error("Missing input "..hint)end
click("[✓] Все logic") -- disable logic, select geometry only
click("Выделить");assert(#controller.Selection.List()==3 and commands==0)
click("Сохранить выделенное");assert(saved.Selected[a]and saved.Selected[b]and saved.Selected[e]and not saved.Selected[c])
set("RGB / материал / число / true,false","255,0,0");click("Применить свойство к выделенному");assert(commands==1 and b.Color.R==1 and b.Color.G==0)
for i=1,5 do click("Свойство: "..({"Color","Material","Transparency","CanCollide","CastShadow"})[i])end
set("RGB / материал / число / true,false","false");click("Применить свойство к выделенному");assert(commands==2 and a.Breakable==false)
click("Область: вся карта");set("Радиус, studs","10");click("Выделить");assert(#controller.Selection.List()==2)
click("Инвертировать");assert(#controller.Selection.List()==0)
click("Область: радиус от игрока");click("Выделить");assert(#controller.Selection.List()==3)
click("Проверить дубликаты");assert(files["zero_jjs_selection_problems.json"]and #controller.Selection.List()==0)
-- Full group pose/destination plans through the actual UI and LogicProfile.
local V={};V.__index=V
Vector3={new=function(x,y,z)return setmetatable({X=x or 0,Y=y or 0,Z=z or 0},V)end}
function V.__add(a,b)return Vector3.new(a.X+b.X,a.Y+b.Y,a.Z+b.Z)end
function V.__div(a,n)return Vector3.new(a.X/n,a.Y/n,a.Z/n)end
function V.__unm(a)return Vector3.new(-a.X,-a.Y,-a.Z)end
local CF={}
CF.__index=function(a,k)if k=="Position"then return Vector3.new(a.v[1],a.v[2],a.v[3])end;return CF[k]end
local function cf(v)return setmetatable({v=v},CF)end
CFrame={new=function(x,y,z)if type(x)=="table"then x,y,z=x.X,x.Y,x.Z end;return cf({x or 0,y or 0,z or 0,1,0,0,0,1,0,0,0,1})end,
 Angles=function(_,angle)local c,s=math.cos(angle),math.sin(angle);return cf({0,0,0,c,0,s,0,1,0,-s,0,c})end}
function CF.__mul(a,b)
 local aa,bb=a.v,b.v;local out={}
 for i=0,2 do out[i+1]=aa[i+1];for k=0,2 do out[i+1]=out[i+1]+aa[4+i*3+k]*bb[k+1]end
  for j=0,2 do local n=0;for k=0,2 do n=n+aa[4+i*3+k]*bb[4+k*3+j]end;out[4+i*3+j]=n end
 end;return cf(out)
end
function typeof(v)return getmetatable(v)==CF and"CFrame"or type(v)end
local t=part("Teleport","Part","logic",3);t.Parent=D.logicRoot
t.Attributes.Des=CFrame.new(30,0,0)
local camera=part("Camera","Part","logic",6);camera.Parent=D.logicRoot
camera.Dest={CFrame=CFrame.new(40,0,0),IsA=function(_,c)return c=="BasePart"end}
function camera:FindFirstChild(k)return k=="Dest"and self.Dest or nil end
entries={{Part=a,Name=a.Name,ClassName=a.ClassName,Kind="geometry"},{Part=b,Name=b.Name,ClassName=b.ClassName,Kind="geometry"},{Part=t,Name=t.Name,ClassName=t.ClassName,Kind="logic"},{Part=camera,Name=camera.Name,ClassName=camera.ClassName,Kind="logic"}}
for _,e in ipairs(entries)do local p=e.Part;p.CFrame=cf(p.CFrame);p.Position=p.CFrame.Position;p.Size=Vector3.new(2,2,2)end
function D.components(v)return v.v end
function D.poseMatches(p,pose,size)return realLogic.Equal(p.CFrame.v,pose.v)and realLogic.Equal({p.Size.X,p.Size.Y,p.Size.Z},size)end
function D.logicMatches(p,plan)
 if plan.Destination then return realLogic.Equal(p.Dest.CFrame.v,plan.Value.v)end
 if plan.Attribute=="Des"then return realLogic.Equal(p.Attributes.Des.v,plan.Value.v)end
 return realLogic.Equal(p.Attributes[plan.Attribute],plan.Expected)
end
realLogic=realProfile({cf=cf,vec=function(v)return Vector3.new(table.unpack(v))end})
local previousApply=D.apply
function D.apply(label,args,verify)
 if args[1]=="Move"then commands=commands+1;for _,v in ipairs(args[2])do v[1].CFrame,v[1].Size,v[1].Position=v[2],v[3],v[2].Position end;assert(verify())
 elseif args[1]=="LogicProp"then commands=commands+1;for _,p in ipairs(args[2])do
  if args[3]=="Destination"then if p.Dest then p.Dest.CFrame=args[4]else p.Attributes.Des=args[4]end
  elseif args[3]=="Image"then p.Attributes.IMG=args[4]
  elseif args[3]=="Cooldown"then p.Attributes.CD=tonumber(args[4])else error("Unexpected LogicProp")end
 end;assert(verify())
 elseif args[1]=="Inputs"then commands=commands+1;for _,p in ipairs(args[2])do p.Attributes.I,p.Attributes.O=args[3],args[4]end;assert(verify())
 else previousApply(label,args,verify)end
end
widgets={};controller=makeSelectionUI(D,realLogic)
click("Выделить");assert(#controller.Selection.List()==4)
set("Смещение X,Y,Z","10, 0, 0");set("Поворот Y, градусы","90")
local beforeCommands=commands;click("Предпросмотр сдвига");assert(commands==beforeCommands)
a.CFrame=CFrame.new(99,0,0)
assert(not pcall(click,"Применить сдвиг")and commands==beforeCommands,"Stale group preview mutated map")
a.CFrame=CFrame.new(0,0,0);a.Position=a.CFrame.Position
click("Предпросмотр сдвига");click("Применить сдвиг")
assert(commands==beforeCommands+3,"Group move duplicated Create/Delete or destination command")
assert(math.abs(a.Position.X-14.75)<.001 and math.abs(a.Position.Z-4.75)<.001)
assert(math.abs(t.Attributes.Des.Position.X-14.75)<.001 and math.abs(t.Attributes.Des.Position.Z-(4.75-30))<.001,"Teleport destination did not share group transform")
assert(math.abs(camera.Dest.CFrame.Position.X-14.75)<.001 and math.abs(camera.Dest.CFrame.Position.Z-(4.75-40))<.001,"Camera child target did not share group transform")
-- Exact IDs/channels and numeric expected values use their native types.
entries={{Part=t,Name="Image",ClassName="Part",Kind="logic"}};t.Name="Image";t.Attributes={IMG="123",CD=5,I="001",O="02"}
widgets={};controller=makeSelectionUI(D,realLogic);click("Выделить")
set("Logic: имя атрибута, например IMG","IMG");set("Значение / JSON для Dict,Boost,Des","000123")
click("Применить атрибут logic (включая I / O)");assert(t.Attributes.IMG=="000123")
set("Logic: имя атрибута, например IMG","I");set("Значение / JSON для Dict,Boost,Des","0007")
click("Применить атрибут logic (включая I / O)");assert(t.Attributes.I=="0007"and t.Attributes.O=="02")
t.Name="Moveset";entries[1].Name="Moveset"
set("Logic: имя атрибута, например IMG","CD");set("Значение / JSON для Dict,Boost,Des","7")
click("Применить атрибут logic (включая I / O)");assert(t.Attributes.CD==7)
return "PASS: selection filters/radius/type/stale prune; UI save/mass setters/build scope/group move; rotated Teleport/Camera targets; stale preview sends nothing; exact IDs/channels/numeric attributes; generated script parses"
`;
const code='local realProfile=(function()\n'+src('LogicProfile')+'\nend)()\nlocal makeSelection=(function()\n'+src('Selection')+'\nend)()\nlocal makeSelectionUI=(function()\n'+src('SelectionUI')+'\nend)()\n'+fixture;
console.log(run(code));
