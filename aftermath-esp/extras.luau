-- Local presentation extensions; all data comes from replicated Instances and tags.
return function(D)
local E = {TextSize=14, BoxStyle=0, Thickness=2, Hover=true, Gold=Color3.fromRGB(255,196,65), Fill=true, FillAlpha=.7, OutlineAlpha=0, HP=false}
local M, B, C = D.Make, D.Button, D.Connect
local Run=game:GetService("RunService")
local Tags=game:GetService("CollectionService")
local Lighting=game:GetService("Lighting")
local GuiService=game:GetService("GuiService")
local modes={Leaves=false,Bushes=false,Zoom=false,Time=false,Bright=false,NoFog=false}
local fogSaved={}
local saved={Leaves={},Bushes={},Light={}}
local fov,clock=40,12
local camera,oldFov,lastFov
local stopped=false
local lootOn,lootRadius,lootText,lootLimit=false,75,14,300
local search,exclude,minQuantity="","",1
local lootX,lootY=0,0
local categories={"Weapons","Ammo","Medicine","Food","Gear","Other","Containers"}
local filters,colors={}, {}
for i,k in ipairs(categories)do filters[k]=true;colors[k]=i%4+1 end
local lootMarks,boxes={},{}
local tracerFrames={}
E.Tracers=false;E.TracerMode="Crosshair";E.TracerColor=Color3.fromRGB(180,100,255)
local y=350
E.Sections={Characters=0}
local page,groupName,column="Visuals","Character appearance",1
local rowRecords={}
local function row(text,fn)
    local b=D.UI.Action(page,groupName,text,fn,column,"extra:"..groupName..":"..text)
    table.insert(rowRecords,{Base=text,Button=b});return b
end
local function numberRow(label,value,lo,hi,fn)
    return D.UI.Number(page,groupName,label,value,lo,hi,hi<=1 and .01 or 1,fn,column,"extra:"..groupName..":"..label)
end
local function textRow(label,fn)
    return D.UI.Text(page,groupName,label,function(text)fn(string.lower(text))end,column)
end
local manifest,knownNames,selectedNames={}, {}, {}
local onlySelected=false
local lootElapsed=0
local refreshPicker,selectionButton
local function displayName(x)
    local id=x:GetAttribute("CId")
    return tostring(x:GetAttribute("DisplayName")or x:GetAttribute("ItemName")or manifest[id]or (id and "Item #"..tostring(id))or x.Name)
end
local function names()
    knownNames={}
    for _,name in pairs(manifest)do knownNames[name]=true end
    for _,tag in ipairs({"GROUND_ITEMS","CONTAINERS"})do for _,x in ipairs(Tags:GetTagged(tag))do
        if x:IsDescendantOf(workspace)then knownNames[displayName(x)]=true end
    end end
    local seen,out={},{}
    for name in pairs(knownNames)do local key=string.lower(name);if not seen[key]then seen[key]=true;table.insert(out,name)end end
    for name,on in pairs(selectedNames)do if on and not seen[name]then seen[name]=true;table.insert(out,name)end end
    table.sort(out);return out
end
-- Public replicated catalog only; no decompilation, hidden tables or remote calls.
task.spawn(function()
    local module=game:GetService("ReplicatedStorage"):FindFirstChild("ItemIdManifest")
    if not module or not module:IsA("ModuleScript")then return end
    local ok,data=pcall(require,module);if not ok or type(data)~="table"then return end
    local function read(t,depth)
        for k,v in pairs(t)do
            if type(k)=="number"and type(v)=="string"then manifest[k]=v
            elseif type(k)=="string"and type(v)=="number"then manifest[v]=k
            elseif type(v)=="table"then
                local id=v.CId or v.Id;local name=v.DisplayName or v.Name
                if type(id)=="number"and type(name)=="string"then manifest[id]=name end
                if depth<2 then read(v,depth+1)end
            end
        end
    end
    if type(data.Items)=="table"then
        for key,id in pairs(data.Items)do if type(key)=="string"and type(id)=="number"then
            manifest[id]=key:gsub("%.item$",""):gsub("(%l)(%u)","%1 %2")
        end end
    else read(data,0)end
end)
local function point(x)
    if x:IsA("BasePart")then return x,x.Position end
    if x:IsA("Model")then local p=x.PrimaryPart or x:FindFirstChildWhichIsA("BasePart",true);if p then return p,p.Position end end
    local p=x.Parent
    if p and p:IsA("BasePart")then local cf=x:GetAttribute("CFrame");return p,typeof(cf)=="CFrame" and cf.Position or p.Position end
end
local function health(c)
    local h=c:FindFirstChildOfClass("Humanoid")
    if h then return h.Health,h.MaxHealth end
    local n=c:GetAttribute("Health");local max=c:GetAttribute("MaxHealth")
    if type(n)=="number" then return n,type(max)=="number" and max or nil end
end
function E.Label(c,distance)
    local s=string.format("%d m",math.floor(distance+.5))
    if E.HP then local h,max=health(c);if h then s=s..string.format(" | HP %.0f%s",h,max and "/"..math.floor(max) or "")else s=s.." | HP n/a" end end
    return s
end
function E.Decorate(mark)
    mark.Label.TextSize=E.TextSize
    mark.Label.Font=Enum.Font.Code;mark.Label.TextStrokeTransparency=.3
    mark.Billboard.StudsOffsetWorldSpace=Vector3.new(0,3.5,0)
    mark.Label.Position=UDim2.fromOffset(E.TextX or 0,E.TextY or 0)
    mark.Billboard.Size=UDim2.fromOffset(math.max(240,E.TextSize*18),E.TextSize*4)
    mark.Highlight.FillTransparency=E.Fill and E.FillAlpha or 1
    mark.Highlight.OutlineTransparency=E.OutlineAlpha
end
local overlay=M("Frame",D.Gui,{Name="Overlay",BackgroundTransparency=1,Size=UDim2.fromScale(1,1),ZIndex=1})
local circle=M("Frame",overlay,{Name="ReferenceFOV",BackgroundTransparency=1,Visible=false,AnchorPoint=Vector2.new(.5,.5)})
M("UICorner",circle,{CornerRadius=UDim.new(1,0)})
local circleStroke=M("UIStroke",circle,{Thickness=1.5,Color=Color3.new(1,1,1)})
local circleOn,circleRadius=false,100
function E.CircleRadius()return circleRadius end
function E.SelectTracer(cam,marks)
    if not E.Tracers or not cam then E.LastTracer=nil;return nil end
    local center=cam.ViewportSize*.5
    local best,bestScore
    for model,mark in pairs(marks)do
        local head=model.Parent and model:FindFirstChild("Head")
        if head and head:IsA("BasePart")then
            local p,on=cam:WorldToViewportPoint(head.Position)
            if on and p.Z>0 then
                local point=Vector2.new(p.X,p.Y)
                local score=E.TracerMode=="Nearest"and mark.Distance or (point-center).Magnitude
                if not bestScore or score<bestScore or (score==bestScore and model==E.LastTracer)then
                    bestScore=score
                    best={Model=model,Part=head,Point=point,Distance=mark.Distance}
                end
            end
        end
    end
    E.LastTracer=best and best.Model
    return best
end
function E.Render(marks,selected)
    local cam=workspace.CurrentCamera;if not cam then return end
    local inset=GuiService:GetGuiInset();overlay.Position=UDim2.fromOffset(-inset.X,-inset.Y)
    circle.Visible=circleOn or E.CircleForce==true;circle.Position=UDim2.fromOffset(cam.ViewportSize.X/2,cam.ViewportSize.Y/2)
    circle.Size=UDim2.fromOffset(circleRadius*2,circleRadius*2);circleStroke.Color=E.FOVColor or D.Color()
    local origin=cam.ViewportSize*.5
    local endpoint=selected and selected.Point
    local line=tracerFrames[1]
    if not line then line=M("Frame",overlay,{Name="PlayerTracer",BorderSizePixel=0,AnchorPoint=Vector2.new(.5,.5),Visible=false});tracerFrames[1]=line end
    line.Visible=endpoint~=nil
    if endpoint then
        local delta=endpoint-origin
        line.Position=UDim2.fromOffset((origin.X+endpoint.X)/2,(origin.Y+endpoint.Y)/2);line.Size=UDim2.fromOffset(delta.Magnitude,1)
        line.Rotation=math.deg(math.atan2(delta.Y,delta.X));line.BackgroundColor3=E.TracerColor
    end
    for model,b in pairs(boxes)do if not marks[model]then b:Destroy();boxes[model]=nil end end
    for model in pairs(marks)do
        local mark=marks[model]
        local tint=model==D.UI.HoverModel and E.Gold or D.Color()
        mark.Highlight.FillColor=tint;mark.Highlight.OutlineColor=tint;mark.Label.TextColor3=tint
        local holder=boxes[model]
        if not holder then
            holder=M("Frame",overlay,{BackgroundTransparency=1,Size=UDim2.fromScale(1,1),Name="Bounds"});boxes[model]=holder
            for _,name in ipairs({"Above","Below"})do
                M("TextLabel",holder,{Name=name,Font=Enum.Font.Code,BackgroundTransparency=1,TextStrokeTransparency=.3,Text="",Visible=false})
            end
            for i=1,8 do M("Frame",holder,{Name=tostring(i),BorderSizePixel=1,BorderColor3=Color3.new(0,0,0)})end
        end
        holder.Visible=E.BoxStyle~=0 and model.Parent~=nil;mark.Label.Visible=true
        if holder.Visible then
            local cf,size=model:GetBoundingBox();local x0,y0,x1,y1=math.huge,math.huge,-math.huge,-math.huge
            local valid=true
            for _,x in ipairs({-1,1})do for _,y1v in ipairs({-1,1})do for _,z in ipairs({-1,1})do
                local p=cam:WorldToViewportPoint(cf:PointToWorldSpace(size*Vector3.new(x,y1v,z)*.5))
                if p.Z<=.1 then valid=false end
                x0=math.min(x0,p.X);y0=math.min(y0,p.Y);x1=math.max(x1,p.X);y1=math.max(y1,p.Y)
            end end end
            valid=valid and x1>=0 and y1>=0 and x0<=cam.ViewportSize.X and y0<=cam.ViewportSize.Y
            holder.Visible=valid;mark.Label.Visible=not valid
            if valid then
                local w,h=x1-x0,y1-y0;local len=E.BoxStyle==1 and 1 or .25
                local top,bottom=holder.Above,holder.Below
                top.Visible=mark.Billboard.Enabled;bottom.Visible=top.Visible
                if top.Visible then
                    local x=(x0+x1)*.5+(E.TextX or 0)
                    local y=E.TextY or 0
                    local upper,lower=mark.Label.Text:match("^(.*)\n([^\n]+)$")
                    top.Text=upper or "";bottom.Text=lower or mark.Label.Text
                    top.TextColor3=tint;bottom.TextColor3=tint
                    top.TextSize=E.TextSize;bottom.TextSize=E.TextSize
                    top.AnchorPoint=Vector2.new(.5,1);bottom.AnchorPoint=Vector2.new(.5,0)
                    top.Size=UDim2.fromOffset(380,E.TextSize*2+6);bottom.Size=UDim2.fromOffset(380,E.TextSize+4)
                    local height=cam.ViewportSize.Y
                    top.Position=UDim2.fromOffset(x,math.max(E.TextSize*2+6,y0-2+y))
                    bottom.Position=UDim2.fromOffset(x,math.min(height-E.TextSize-4,y1+2+y))
                end
                local t=math.min(E.Thickness,w,h)
                local dx,dy=math.max(t,w*len),math.max(t,h*len)
                local seg={{x0,y0,dx,t},{x1-dx,y0,dx,t},{x0,y1-t,dx,t},{x1-dx,y1-t,dx,t},
                    {x0,y0,t,dy},{x1-t,y0,t,dy},{x0,y1-dy,t,dy},{x1-t,y1-dy,t,dy}}
                for i,a in ipairs(seg)do local f=holder[tostring(i)];f.Position=UDim2.fromOffset(a[1],a[2]);f.Size=UDim2.fromOffset(a[3],a[4]);f.BackgroundColor3=tint end
            end
        end
    end
end
local function eraseLoot(x)
    local m=lootMarks[x];if m then m.Gui:Destroy();lootMarks[x]=nil end
end
local function category(x)
    local parent=x.Parent
    local name=string.lower(tostring(x:GetAttribute("ItemType") or "").." "..tostring(parent and parent:GetAttribute("SpawnerData")or ""))
    for _,pair in ipairs({{"weapon","Weapons"},{"gun","Weapons"},{"ammo","Ammo"},{"medic","Medicine"},{"food","Food"},{"drink","Food"},{"cloth","Gear"},{"equipment","Gear"}})do
        if string.find(name,pair[1],1,true)then return pair[2]end
    end
    return "Other"
end
local function lootUpdate()
    if not lootOn then for x in pairs(lootMarks)do eraseLoot(x)end;return end
    local cam=workspace.CurrentCamera;if not cam then return end
    local candidates={}
    for _,tag in ipairs({"GROUND_ITEMS","CONTAINERS"})do
        for _,x in ipairs(Tags:GetTagged(tag))do
            if x:IsDescendantOf(workspace)then
                local id=x:GetAttribute("CId")
                local name=displayName(x);local lower=string.lower(name)
                -- Reject unselected types before positions, distances, category checks or labels.
                if not onlySelected or selectedNames[lower]or id and selectedNames["item #"..tostring(id)]then
                local p,pos=point(x)
                if p then
                    local cat=tag=="CONTAINERS"and "Containers"or category(x)
                    knownNames[name]=true
                    local dist=(pos-cam.CFrame.Position).Magnitude / D.Units()
                    local n=tonumber(x:GetAttribute("Quantity"))or 1
                    if filters[cat]and dist<=lootRadius and n>=minQuantity
                        and (not onlySelected or selectedNames[lower]or id and selectedNames["item #"..tostring(id)])and (search==""or string.find(lower,search,1,true))and (exclude==""or not string.find(lower,exclude,1,true))then
                        table.insert(candidates,{Object=x,Part=p,Pos=pos,Category=cat,Name=name,Distance=dist,Quantity=n})
                    end
                end
                end
            end
        end
    end
    table.sort(candidates,function(a,b)return a.Distance<b.Distance end)
    local wanted={}
    for i=1,math.min(#candidates,lootLimit)do local q=candidates[i];wanted[q.Object]=true end
    for x in pairs(lootMarks)do if not wanted[x]then eraseLoot(x)end end
    for i=1,math.min(#candidates,lootLimit)do
        local q=candidates[i];local m=lootMarks[q.Object]
        if not m then
            local g=M("BillboardGui",D.Gui,{Name="LootLabel",Size=UDim2.fromOffset(320,60),AlwaysOnTop=true,MaxDistance=0})
            m={Gui=g,Label=M("TextLabel",g,{BackgroundTransparency=1,Size=UDim2.fromScale(1,1),TextStrokeTransparency=1,TextWrapped=true,Font=Enum.Font.Arial})};lootMarks[q.Object]=m
        end
        m.Gui.Adornee=q.Part;m.Gui.StudsOffsetWorldSpace=q.Pos-q.Part.Position+Vector3.new(0,1.5,0)
        m.Label.Text=string.format("%s x%d\n%d m",q.Name,q.Quantity,math.floor(q.Distance+.5))
        m.Label.TextSize=lootText;m.Label.TextColor3=D.Palette[colors[q.Category]].Color
        m.Label.Position=UDim2.fromOffset(lootX,lootY)
    end
end
local function sceneRoots(kind)
    local w=workspace:FindFirstChild("world_assets");local s=w and w:FindFirstChild("StaticObjects");local r={}
    if kind=="Leaves"then
        for _,name in ipairs({"TreeVisuals","TreeLod"})do local x=workspace:FindFirstChild(name);if x then table.insert(r,x)end end
        if s and s:FindFirstChild("Trees")then table.insert(r,s.Trees)end
    elseif s then for _,name in ipairs({"Bushes","Foliage"})do local x=s:FindFirstChild(name);if x then table.insert(r,x)end end end
    return r
end
local function restoreParts(kind)
    for p,n in pairs(saved[kind])do if p.Parent and p.LocalTransparencyModifier==1 then p.LocalTransparencyModifier=n end end;table.clear(saved[kind])
end
local function scanPart(p,kind)
    if not p:IsA("BasePart")then return end
    local n=string.lower(p.Name);if kind=="Leaves"and not string.find(n,"leaf",1,true)and not string.find(n,"leaves",1,true)then return end
    for _,root in ipairs(sceneRoots(kind))do if p:IsDescendantOf(root)then
        if saved[kind][p]==nil then saved[kind][p]=p.LocalTransparencyModifier end;p.LocalTransparencyModifier=1;return
    end end
end
local function setScene(kind,on)
    modes[kind]=on==true
    if kind=="Leaves"or kind=="Bushes"then
        if not on then restoreParts(kind);return end
        task.spawn(function()for _,root in ipairs(sceneRoots(kind))do local i=0;for _,p in ipairs(root:GetDescendants())do
            if stopped or not modes[kind]then return end;scanPart(p,kind);i=i+1;if i%200==0 then task.wait()end
        end end end)
    end
end
C(workspace.DescendantAdded,function(p)for _,k in ipairs({"Leaves","Bushes"})do if modes[k]then scanPart(p,k)end end end)
local function restoreZoom()
    if camera and camera.Parent and camera.FieldOfView==lastFov then camera.FieldOfView=oldFov end;camera,oldFov,lastFov=nil,nil,nil
end
function E.SceneRender()
    if E.LightUpdate then E.LightUpdate() end
    local cam=workspace.CurrentCamera
    if not modes.Zoom or not cam then restoreZoom();return end
    if camera~=cam then restoreZoom();camera=cam;oldFov=cam.FieldOfView end
    if lastFov and math.abs(cam.FieldOfView-lastFov)>.01 then oldFov=cam.FieldOfView end
    cam.FieldOfView=fov;lastFov=cam.FieldOfView
end
local function lightSet(property,value,active)
    local s=saved.Light[property]
    if active then
        if not s then s={Original=Lighting[property]};saved.Light[property]=s end
        Lighting[property]=value;s.Last=Lighting[property]
    elseif s then if Lighting[property]==s.Last then Lighting[property]=s.Original end;saved.Light[property]=nil end
end
function E.Update()
    lootElapsed=lootElapsed+.15
    if lootElapsed>=.75 then
        lootElapsed=0;lootUpdate()
        if refreshPicker and D.UI.Open and D.UI.Active=="Loot"then refreshPicker()end
    end
    E.LightUpdate()
end
function E.LightUpdate()
    lightSet("ClockTime",clock,modes.Time)
    for k,v in pairs({Brightness=2,Ambient=Color3.new(1,1,1),OutdoorAmbient=Color3.new(1,1,1),GlobalShadows=false,ExposureCompensation=0})do lightSet(k,v,modes.Bright)end
    lightSet("FogStart",1000000,modes.NoFog);lightSet("FogEnd",1000000,modes.NoFog)
    if modes.NoFog then
        for _,x in ipairs(Lighting:GetDescendants())do if x:IsA("Atmosphere")then
            local s=fogSaved[x];if not s then s={Density=x.Density,Haze=x.Haze};fogSaved[x]=s end
            x.Density=0;x.Haze=0
        end end
    else
        for x,s in pairs(fogSaved)do if x.Parent then if x.Density==0 then x.Density=s.Density end;if x.Haze==0 then x.Haze=s.Haze end end;fogSaved[x]=nil end
    end
end
function E.Inspect()
    local count=0;for _ in pairs(lootMarks)do count=count+1 end
    local originals={};for k,s in pairs(saved.Light)do originals[k]=s.Original end
    return {DistanceUnit="m",StudsPerMeter=D.Units(),TextSize=E.TextSize,BoxStyle=E.BoxStyle,Fill=E.Fill,HP=E.HP,Loot=lootOn,LootCount=count,Clock=Lighting.ClockTime,TimeLock=modes.Time,Fullbright=modes.Bright,NoFog=modes.NoFog,LightingOriginal=originals}
end
function E.Action(action,value)
    if action=="Units"then local n=tonumber(value);if n and n==n and math.abs(n)<math.huge then D.UI.Controls["extra:Units:Studs per meter"].Set(n)end
    elseif action=="TextSize"then E.TextSize=math.clamp(tonumber(value)or 14,10,30)
    elseif action=="BoxStyle"then E.BoxStyle=math.clamp(math.floor(tonumber(value)or 0),0,2)
    elseif action=="Fill"then E.Fill=value==true
    elseif action=="HP"then E.HP=value==true
    elseif action=="Loot"then lootOn=value==true;lootUpdate()
    elseif action=="LootRadius"then lootRadius=math.clamp(tonumber(value)or 75,5,5000)
    elseif action=="Clock"then clock=math.clamp(tonumber(value)or 12,0,24)
    elseif action=="FOV"then fov=math.clamp(tonumber(value)or 40,15,100)
    elseif modes[action]~=nil then setScene(action,value)
    else return false end
    return true
end
page,groupName,column="Config","Units",1
D.UI.Number(page,groupName,"Studs per meter",D.Units(),1,20,.01,D.SetUnits,column,"extra:Units:Studs per meter")
page,groupName,column="Visuals","Character appearance",1
 D.UI.Toggle("Visuals","Tracers","Lines from crosshair",false,function(v)E.Tracers=v end,2,"Tracers")
 D.UI.Toggle("Visuals","Tracers","Nearest by distance",false,function(v)E.TracerMode=v and "Nearest"or "Crosshair"end,2,"TracerNearest")
 D.UI.Color("Visuals","Tracers","Line color #RRGGBB","#B464FF",function(v)E.TracerColor=v end,2,"TracerTint")
numberRow("Character text size",14,10,30,function(n)E.Action("TextSize",n)end)
page,groupName,column="Aimbot","Selection FOV",3
row("Shared FOV circle: OFF",function(b)circleOn=not circleOn;b.Text="Reference FOV circle: "..(circleOn and "ON"or "OFF")end)
numberRow("Shared FOV radius (px)",100,20,600,function(n)circleRadius=n end)
D.UI.Color("Aimbot","Selection FOV","FOV color #RRGGBB","#FFFFFF",function(c)E.FOVColor=c end,3,"FOVTint")
page,groupName,column="Visuals","Character appearance",1
numberRow("Label X offset (px)",0,-500,500,function(n)E.TextX=n end)
numberRow("Label Y offset (px)",0,-500,500,function(n)E.TextY=n end)
numberRow("Fill transparency",.7,0,1,function(n)E.FillAlpha=n end)
numberRow("Outline transparency",0,0,1,function(n)E.OutlineAlpha=n end)
D.UI.Number(page,groupName,"Frame thickness (px)",2,1,5,1,function(n)E.Thickness=n end,1,"FrameThickness")
D.UI.Toggle(page,groupName,"Highlight selected player",true,function(v)E.Hover=v end,1,"HoverEnabled")
D.UI.Color(page,groupName,"Highlight color","#FFC441",function(c)E.Gold=c end,1,"HoverColor")
row("Frame: OFF",function(b)E.BoxStyle=(E.BoxStyle+1)%3;b.Text="Frame: "..({"OFF","Box","Corners"})[E.BoxStyle+1]end)
row("Character fill: ON",function(b)E.Fill=not E.Fill;b.Text="Character fill: "..(E.Fill and "ON"or "OFF")end)
row("HP if available: OFF",function(b)E.HP=not E.HP;b.Text="HP if available: "..(E.HP and "ON"or "OFF")end)
E.Sections.Loot=y
page,groupName,column="Loot","General",1
row("Loot ESP: OFF",function(b)lootOn=not lootOn;b.Text="Loot ESP: "..(lootOn and "ON"or "OFF");lootUpdate()end)
numberRow("Loot radius (m)",75,5,5000,function(n)lootRadius=n end)
D.UI.Note("Loot","General","One shared search radius for weapons, ammunition, gear, supplies and containers. Category filters only select types; they do not impose another radius.",1)
numberRow("Loot text size",14,10,30,function(n)lootText=n end)
numberRow("Loot text X (px)",0,-500,500,function(n)lootX=n end)
numberRow("Loot text Y (px)",0,-500,500,function(n)lootY=n end)
numberRow("Maximum loot labels",300,25,2000,function(n)lootLimit=math.floor(n)end)
numberRow("Minimum quantity",1,1,1000,function(n)minQuantity=n end)
textRow("Include name or Item #ID",function(s)search=s end)
textRow("Exclude name or Item #ID",function(s)exclude=s end)
for i,cat in ipairs(categories)do local key=cat
    page,groupName,column="Loot",cat,i%2+2
    row(key..": ON",function(b)filters[key]=not filters[key];b.Text=key..": "..(filters[key]and "ON"or "OFF")end)
    row(key.." color",function(b)colors[key]=colors[key]%#D.Palette+1;b.Text=key..": "..D.Palette[colors[key]].Name end)
end
page,groupName,column="Loot","Specific items",1
selectionButton=row("Selected items only: OFF",function(b)onlySelected=not onlySelected;b.Text="Selected items only: "..(onlySelected and "ON"or "OFF");lootUpdate()end)
refreshPicker=D.UI.Multi("Loot","Specific items",names,selectedNames,1,function()
    onlySelected=true;selectionButton.Text="Selected items only: ON";lootUpdate()
end)
E.Sections.World=y
page,groupName,column="World","Environment",1
for _,kind in ipairs({"Leaves","Bushes","Zoom","Time","Bright","NoFog"})do local k=kind
    local label=({Leaves="Hide leaves",Bushes="Hide bushes",Zoom="Zoom",Time="Lock time",Bright="Fullbright",NoFog="NoFog"})[k]
    row(label..": OFF",function(b)setScene(k,not modes[k]);b.Text=label..": "..(modes[k]and "ON"or "OFF")end)
end
numberRow("Zoom FOV",40,15,100,function(n)fov=n end)
numberRow("Time of day (0-24)",12,0,24,function(n)clock=n end)

function E.Cleanup()
    stopped=true;for _,k in ipairs({"Leaves","Bushes"})do modes[k]=false;restoreParts(k)end;restoreZoom()
    modes.NoFog=false;for x,s in pairs(fogSaved)do if x.Parent then if x.Density==0 then x.Density=s.Density end;if x.Haze==0 then x.Haze=s.Haze end end end;table.clear(fogSaved)
    for k,s in pairs(saved.Light)do if Lighting[k]==s.Last then Lighting[k]=s.Original end end
    for x in pairs(lootMarks)do eraseLoot(x)end
    overlay:Destroy()
end
function E.Export()
    return {Tracers=E.Tracers,TracerMode=E.TracerMode,TextSize=E.TextSize,BoxStyle=E.BoxStyle,Fill=E.Fill,FillAlpha=E.FillAlpha,OutlineAlpha=E.OutlineAlpha,HP=E.HP,TextX=E.TextX or 0,TextY=E.TextY or 0,
        Modes=modes,FOV=fov,Clock=clock,Loot=lootOn,LootRadius=lootRadius,LootText=lootText,LootLimit=lootLimit,Search=search,Exclude=exclude,MinimumQuantity=minQuantity,
        Filters=filters,Colors=colors,Selected=selectedNames,OnlySelected=onlySelected,Circle=circleOn,CircleRadius=circleRadius,LootX=lootX,LootY=lootY}
end
function E.Import(data)
    if type(data)~="table"then return end
    local function number(key,low,high,old)local n=data[key];return type(n)=="number"and n==n and math.abs(n)<math.huge and math.clamp(n,low,high)or old end
    E.TextSize=number("TextSize",10,30,E.TextSize);E.BoxStyle=math.floor(number("BoxStyle",0,2,E.BoxStyle))
    E.FillAlpha=number("FillAlpha",0,1,E.FillAlpha);E.OutlineAlpha=number("OutlineAlpha",0,1,E.OutlineAlpha)
    E.TextX=number("TextX",-500,500,0);E.TextY=number("TextY",-500,500,0)
    if type(data.Tracers)=="boolean"then E.Tracers=data.Tracers end
    if data.TracerMode=="Crosshair"or data.TracerMode=="Nearest"then E.TracerMode=data.TracerMode end
    if type(data.Fill)=="boolean"then E.Fill=data.Fill end;if type(data.HP)=="boolean"then E.HP=data.HP end
    if type(data.Loot)=="boolean"then lootOn=data.Loot end
    if type(data.OnlySelected)=="boolean"then onlySelected=data.OnlySelected end
    lootRadius=number("LootRadius",5,5000,lootRadius);lootText=number("LootText",10,30,lootText);lootLimit=math.floor(number("LootLimit",25,2000,lootLimit))
    lootX=number("LootX",-500,500,0);lootY=number("LootY",-500,500,0);minQuantity=number("MinimumQuantity",1,1000,minQuantity)
    fov=number("FOV",15,100,fov);clock=number("Clock",0,24,clock);circleRadius=number("CircleRadius",20,600,circleRadius)
    if type(data.Circle)=="boolean"then circleOn=data.Circle end
    if type(data.Search)=="string"then search=string.sub(data.Search,1,200)end;if type(data.Exclude)=="string"then exclude=string.sub(data.Exclude,1,200)end
    for _,key in ipairs(categories)do
        if type(data.Filters)=="table"and type(data.Filters[key])=="boolean"then filters[key]=data.Filters[key]end
        if type(data.Colors)=="table"and type(data.Colors[key])=="number"then colors[key]=math.clamp(math.floor(data.Colors[key]),1,#D.Palette)end
    end
    if type(data.Selected)=="table"then table.clear(selectedNames);for key,v in pairs(data.Selected)do if type(key)=="string"and v==true then selectedNames[key]=true end end end
    if type(data.Modes)=="table"then for k in pairs(modes)do if type(data.Modes[k])=="boolean"then setScene(k,data.Modes[k])end end end
    for _,row in ipairs(rowRecords)do
        local base=row.Base:match("^(.-):")or row.Base
        local values={Frame=({"OFF","Box","Corners"})[E.BoxStyle+1],["Character fill"]=E.Fill and "ON"or "OFF",["HP if available"]=E.HP and "ON"or "OFF",
            ["Loot ESP"]=lootOn and "ON"or "OFF",["Selected items only"]=onlySelected and "ON"or "OFF",["Shared FOV circle"]=circleOn and "ON"or "OFF"}
        for _,cat in ipairs(categories)do values[cat]=filters[cat]and "ON"or "OFF"end
        for k,label in pairs({Leaves="Hide leaves",Bushes="Hide bushes",Zoom="Zoom",Time="Lock time",Bright="Fullbright",NoFog="NoFog"})do values[label]=modes[k]and "ON"or "OFF"end
        if values[base]then row.Button.Text=base..": "..values[base]end
    end
end
return E
end
