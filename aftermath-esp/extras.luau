-- Local presentation extensions; all data comes from replicated Instances and tags.
return function(D)
local E = {TextSize=14, BoxStyle=0, Fill=true, HP=false}
local M, B, C = D.Make, D.Button, D.Connect
local Run=game:GetService("RunService")
local Tags=game:GetService("CollectionService")
local Lighting=game:GetService("Lighting")
local GuiService=game:GetService("GuiService")
local modes={Leaves=false,Bushes=false,Zoom=false,Time=false,Bright=false}
local saved={Leaves={},Bushes={},Light={}}
local fov,clock=40,12
local camera,oldFov,lastFov
local stopped=false
local lootOn,lootRadius,lootText,lootLimit=false,75,14,300
local search,exclude,minQuantity="","",1
local categories={"Weapons","Ammo","Medicine","Food","Gear","Other","Containers"}
local filters,colors,ranges={}, {}, {}
for i,k in ipairs(categories)do filters[k]=true;colors[k]=i%4+1;ranges[k]=75 end
local lootMarks,boxes={},{}
local y=350
E.Sections={Characters=0}
local function row(text,fn)
    local b=B(D.Body,text,0,y,316,32);y=y+38
    C(b.Activated,function()fn(b)end);return b
end
local function numberRow(label,value,lo,hi,fn)
    M("TextLabel",D.Body,{Text=label,Position=UDim2.fromOffset(0,y),Size=UDim2.fromOffset(184,30),
        BackgroundTransparency=1,TextSize=13,Font=Enum.Font.Gotham,TextColor3=Color3.fromRGB(195,215,230)})
    local t=M("TextBox",D.Body,{Text=tostring(value),Position=UDim2.fromOffset(188,y),Size=UDim2.fromOffset(126,30),
        BackgroundColor3=Color3.fromRGB(35,40,52),TextColor3=Color3.new(1,1,1),TextSize=14,ClearTextOnFocus=false})
    C(t.FocusLost,function()local n=tonumber(t.Text);if n and n==n and math.abs(n)<math.huge then value=math.clamp(n,lo,hi);fn(value)end;t.Text=tostring(value)end)
    y=y+36;return t
end
local function textRow(label,fn)
    local t=M("TextBox",D.Body,{Text="",PlaceholderText=label,Position=UDim2.fromOffset(0,y),Size=UDim2.fromOffset(316,30),
        BackgroundColor3=Color3.fromRGB(35,40,52),TextColor3=Color3.new(1,1,1),TextSize=13,ClearTextOnFocus=false})
    C(t.FocusLost,function()fn(string.lower(t.Text))end);y=y+36
end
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
    mark.Billboard.Size=UDim2.fromOffset(math.max(240,E.TextSize*18),E.TextSize*3)
    if not E.Fill then mark.Highlight.FillTransparency=1 end
end
local overlay=M("Frame",D.Gui,{Name="Overlay",BackgroundTransparency=1,Size=UDim2.fromScale(1,1),ZIndex=1})
local circle=M("Frame",overlay,{Name="ReferenceFOV",BackgroundTransparency=1,Visible=false,AnchorPoint=Vector2.new(.5,.5)})
M("UICorner",circle,{CornerRadius=UDim.new(1,0)})
local circleStroke=M("UIStroke",circle,{Thickness=1.5,Color=Color3.new(1,1,1)})
local circleOn,circleRadius=false,100
function E.Render(marks)
    local cam=workspace.CurrentCamera;if not cam then return end
    local inset=GuiService:GetGuiInset();overlay.Position=UDim2.fromOffset(-inset.X,-inset.Y)
    circle.Visible=circleOn;circle.Position=UDim2.fromOffset(cam.ViewportSize.X/2,cam.ViewportSize.Y/2)
    circle.Size=UDim2.fromOffset(circleRadius*2,circleRadius*2);circleStroke.Color=D.Color()
    for model,b in pairs(boxes)do if not marks[model]then b:Destroy();boxes[model]=nil end end
    for model in pairs(marks)do
        local holder=boxes[model]
        if not holder then
            holder=M("Frame",overlay,{BackgroundTransparency=1,Size=UDim2.fromScale(1,1),Name="Bounds"});boxes[model]=holder
            for i=1,8 do M("Frame",holder,{Name=tostring(i),BorderSizePixel=1,BorderColor3=Color3.new(0,0,0)})end
        end
        holder.Visible=E.BoxStyle~=0
        if holder.Visible then
            local cf,size=model:GetBoundingBox();local x0,y0,x1,y1=math.huge,math.huge,-math.huge,-math.huge
            local valid=true
            for _,x in ipairs({-1,1})do for _,y1v in ipairs({-1,1})do for _,z in ipairs({-1,1})do
                local p=cam:WorldToViewportPoint(cf:PointToWorldSpace(size*Vector3.new(x,y1v,z)*.5))
                if p.Z<=.1 then valid=false end
                x0=math.min(x0,p.X);y0=math.min(y0,p.Y);x1=math.max(x1,p.X);y1=math.max(y1,p.Y)
            end end end
            valid=valid and x1>=0 and y1>=0 and x0<=cam.ViewportSize.X and y0<=cam.ViewportSize.Y
            holder.Visible=valid
            if valid then
                local w,h=x1-x0,y1-y0;local len=E.BoxStyle==1 and 1 or .25
                local seg={{x0,y0,w*len,2},{x1-w*len,y0,w*len,2},{x0,y1-2,w*len,2},{x1-w*len,y1-2,w*len,2},
                    {x0,y0,2,h*len},{x1-2,y0,2,h*len},{x0,y1-h*len,2,h*len},{x1-2,y1-h*len,2,h*len}}
                for i,a in ipairs(seg)do local f=holder[tostring(i)];f.Position=UDim2.fromOffset(a[1],a[2]);f.Size=UDim2.fromOffset(a[3],a[4]);f.BackgroundColor3=D.Color() end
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
                local p,pos=point(x)
                if p then
                    local cat=tag=="CONTAINERS"and "Containers"or category(x)
                    local id=x:GetAttribute("CId")
                    local name=tostring(x:GetAttribute("DisplayName")or x:GetAttribute("ItemName")or (id and "Item #"..tostring(id))or x.Name)
                    local dist=(pos-cam.CFrame.Position).Magnitude / D.Units()
                    local n=tonumber(x:GetAttribute("Quantity"))or 1
                    local lower=string.lower(name)
                    if filters[cat]and dist<=math.min(lootRadius,ranges[cat])and n>=minQuantity
                        and (search==""or string.find(lower,search,1,true))and (exclude==""or not string.find(lower,exclude,1,true))then
                        table.insert(candidates,{Object=x,Part=p,Pos=pos,Category=cat,Name=name,Distance=dist,Quantity=n})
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
            m={Gui=g,Label=M("TextLabel",g,{BackgroundTransparency=1,Size=UDim2.fromScale(1,1),TextStrokeTransparency=.2,TextWrapped=true,Font=Enum.Font.GothamBold})};lootMarks[q.Object]=m
        end
        m.Gui.Adornee=q.Part;m.Gui.StudsOffsetWorldSpace=q.Pos-q.Part.Position+Vector3.new(0,1.5,0)
        m.Label.Text=string.format("%s x%d\n%d m",q.Name,q.Quantity,math.floor(q.Distance+.5))
        m.Label.TextSize=lootText;m.Label.TextColor3=D.Palette[colors[q.Category]].Color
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
    lootUpdate()
    E.LightUpdate()
end
function E.LightUpdate()
    lightSet("ClockTime",clock,modes.Time)
    for k,v in pairs({Brightness=2,Ambient=Color3.new(1,1,1),OutdoorAmbient=Color3.new(1,1,1),GlobalShadows=false,ExposureCompensation=0})do lightSet(k,v,modes.Bright)end
end
function E.Inspect()
    local count=0;for _ in pairs(lootMarks)do count=count+1 end
    local originals={};for k,s in pairs(saved.Light)do originals[k]=s.Original end
    return {DistanceUnit="m",StudsPerMeter=D.Units(),TextSize=E.TextSize,BoxStyle=E.BoxStyle,Fill=E.Fill,HP=E.HP,Loot=lootOn,LootCount=count,Clock=Lighting.ClockTime,TimeLock=modes.Time,Fullbright=modes.Bright,LightingOriginal=originals}
end
function E.Action(action,value)
    if action=="Units"then local n=tonumber(value);if n and n==n and math.abs(n)<math.huge then D.SetUnits(math.clamp(n,1,20))end
    elseif action=="TextSize"then E.TextSize=math.clamp(tonumber(value)or 14,10,30)
    elseif action=="BoxStyle"then E.BoxStyle=math.clamp(math.floor(tonumber(value)or 0),0,2)
    elseif action=="Fill"then E.Fill=value==true
    elseif action=="HP"then E.HP=value==true
    elseif action=="Loot"then lootOn=value==true;lootUpdate()
    elseif action=="LootRadius"then lootRadius=math.clamp(tonumber(value)or 75,5,1000)
    elseif action=="Clock"then clock=math.clamp(tonumber(value)or 12,0,24)
    elseif action=="FOV"then fov=math.clamp(tonumber(value)or 40,15,100)
    elseif modes[action]~=nil then setScene(action,value)
    else return false end
    return true
end
numberRow("Studs per meter",D.Units(),1,20,function(n)D.SetUnits(n)end)
numberRow("Character text size",14,10,30,function(n)E.Action("TextSize",n)end)
row("Reference FOV circle: OFF",function(b)circleOn=not circleOn;b.Text="Reference FOV circle: "..(circleOn and "ON"or "OFF")end)
numberRow("Reference FOV radius (px)",100,20,600,function(n)circleRadius=n end)
row("Frame: OFF",function(b)E.BoxStyle=(E.BoxStyle+1)%3;b.Text="Frame: "..({"OFF","Box","Corners"})[E.BoxStyle+1]end)
row("Character fill: ON",function(b)E.Fill=not E.Fill;b.Text="Character fill: "..(E.Fill and "ON"or "OFF")end)
row("HP if available: OFF",function(b)E.HP=not E.HP;b.Text="HP if available: "..(E.HP and "ON"or "OFF")end)
E.Sections.Loot=y
row("Loot ESP: OFF",function(b)lootOn=not lootOn;b.Text="Loot ESP: "..(lootOn and "ON"or "OFF");lootUpdate()end)
numberRow("Loot radius (m)",75,5,1000,function(n)lootRadius=n end)
numberRow("Loot text size",14,10,30,function(n)lootText=n end)
numberRow("Maximum loot labels",300,25,2000,function(n)lootLimit=math.floor(n)end)
numberRow("Minimum quantity",1,1,1000,function(n)minQuantity=n end)
textRow("Include name or Item #ID",function(s)search=s end)
textRow("Exclude name or Item #ID",function(s)exclude=s end)
for _,cat in ipairs(categories)do local key=cat
    row(key..": ON",function(b)filters[key]=not filters[key];b.Text=key..": "..(filters[key]and "ON"or "OFF")end)
    numberRow(key.." radius (m)",75,5,1000,function(n)ranges[key]=n end)
    row(key.." color",function(b)colors[key]=colors[key]%#D.Palette+1;b.Text=key..": "..D.Palette[colors[key]].Name end)
end
E.Sections.World=y
for _,kind in ipairs({"Leaves","Bushes","Zoom","Time","Bright"})do local k=kind
    local label=({Leaves="Hide leaves",Bushes="Hide bushes",Zoom="Zoom",Time="Lock time",Bright="Fullbright"})[k]
    row(label..": OFF",function(b)setScene(k,not modes[k]);b.Text=label..": "..(modes[k]and "ON"or "OFF")end)
end
numberRow("Zoom FOV",40,15,100,function(n)fov=n end)
numberRow("Time of day (0-24)",12,0,24,function(n)clock=n end)
D.Body.CanvasSize=UDim2.fromOffset(0,y+8)
function E.Cleanup()
    stopped=true;for _,k in ipairs({"Leaves","Bushes"})do modes[k]=false;restoreParts(k)end;restoreZoom()
    for k,s in pairs(saved.Light)do if Lighting[k]==s.Last then Lighting[k]=s.Original end end
    for x in pairs(lootMarks)do eraseLoot(x)end
    overlay:Destroy()
end
return E
end
