-- Camera assistance and read-only scene overlays. No shot/remote interception.
return function(D)
local M,C,U=D.Make,D.Connect,D.UI
local P=game:GetService("Players");local I=game:GetService("UserInputService")
local me=P.LocalPlayer
-- Measured in build 355: Default ignores the AntiClipGroup character meshes.
local RAY_PROFILE={Group="BulletGroup",BodyGroup="AntiClipGroup",Ready=false,Reason="Ray collision profile unavailable"}
do
    local ok,valid=pcall(function()
        local physics=game:GetService("PhysicsService")
        return physics:CollisionGroupsAreCollidable(RAY_PROFILE.Group,RAY_PROFILE.BodyGroup)
            and physics:CollisionGroupsAreCollidable(RAY_PROFILE.Group,"Default")
    end)
    RAY_PROFILE.Ready=ok and valid==true
end
local function rayParams()
    if not RAY_PROFILE.Ready then return nil end
    local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude
    params.CollisionGroup=RAY_PROFILE.Group
    return params
end
local F={Aim=false,Trigger=false,MouseAim=type(mousemoverel)=="function",InputGain=1,LeadPoint=false,Skeleton=false,Info=false,Visibility=true,Cars=false,AutoPrediction=true,Scanner=false,ScannerX=20,ScannerY=300,ScannerRange=500,
    Smooth=8,VelocityResponse=8,PredictionEnabled=true,PredictionMinimum=20,LeadMs=0,BulletSpeed=0,Drop=0,Reaction=120,TriggerDelay=160,
    Range=250,Minimum=0,InfoFOV=180,TextSize=14,TextX=0,TextY=0,TargetPart="Head",TriggerMode="Crosshair",TriggerFOV=35,SyncTolerance=4,
    InfoScale=1,InfoX=24,InfoY=120,WeaponChams=false,WeaponAlpha=0,WeaponMaterial=false,WeaponColor=2,CarRange=500}
local samples,lines,cars,weaponSaved={},{},{},{}
local stopped=false;local selected,selectedAt,lastShot=nil,0,-math.huge
local published={Visible=nil,Target=false,Reason="No target"}
local rayCount,selectionCount=0,0
local automatic={Name="No weapon",Speed=0,Gravity=0,Valid=false,Ammo=nil,Reserve=nil,Reason="No weapon reference"}
local autoText,aimStatus,triggerStatus
local weaponTint
local aimRotation,lastAimPoint
local mouseRemainder=Vector2.zero
local ballisticHelper
local activeDefinition
local staffOn=false;local manualStaff={}
local playerList
local owners,localBody,localCollider,playerPositions={},nil,nil,{}
local selfReference=M("ObjectValue",D.Gui,{Name="LocalBody"})
function F.RememberSelf(model)
    if typeof(model)=="Instance"and model:IsA("Model")and model.Parent==workspace and model:FindFirstChild("HumanoidRootPart")then localBody=model;selfReference.Value=model end
end
F.RememberSelf(D.CarrySelf)
task.spawn(function()
    local root=game.ReplicatedStorage:FindFirstChild("CustomCharacter");local module=root and root:FindFirstChild("PlayerList")
    if module then local ok,t=pcall(require,module);if ok and type(t)=="table"and type(t.GetCharacterFromPlayer)=="function"then playerList=t end end
end)
function F.RefreshIdentity()
    if not playerList then return end
    local previousCollider=localCollider
    local colliders={};localCollider=nil;table.clear(playerPositions)
    if playerList then for _,p in ipairs(P:GetPlayers())do
        local ok,entity=pcall(playerList.GetCharacterFromPlayer,playerList,p)
        local part=ok and typeof(entity)=="Instance"and (entity:FindFirstChild("ServerCollider")or entity:FindFirstChild("TouchPart"))
        if not part and p==me and workspace.CurrentCamera then part=workspace.CurrentCamera:FindFirstChild("ReplicationPart_"..tostring(me.UserId))end
        if part and part:IsA("BasePart")then table.insert(colliders,{Player=p,Part=part});playerPositions[p]=part.Position;if p==me then localCollider=part end end
    end end
    local resolved={}
    if localBody and not localBody.Parent then localBody=nil end
    if localCollider and previousCollider and previousCollider~=localCollider then localBody=nil end
    if localBody and localCollider then local r=localBody:FindFirstChild("HumanoidRootPart");if not r or (r.Position-localCollider.Position).Magnitude>8 then localBody=nil end end
    -- This build renders separate, anonymous models. Match only a nearby unique collider.
    for _,model in ipairs(workspace:GetChildren())do
        local r=model:IsA("Model")and model:FindFirstChild("HumanoidRootPart")
        if r and r:IsA("BasePart")and model:FindFirstChildOfClass("AnimationController")then
            local best,nextBest,candidate=math.huge,math.huge,nil
            for _,entry in ipairs(colliders)do local delta=r.Position-entry.Part.Position
                if Vector2.new(delta.X,delta.Z).Magnitude<=2.5 and math.abs(delta.Y)<=5 then
                    local d=delta.Magnitude;if d<best then nextBest=best;best=d;candidate=entry.Player else nextBest=math.min(nextBest,d)end
                end
            end
            if candidate and nextBest-best>.75 then resolved[model]=candidate;if candidate==me then localBody=model end end
        end
    end
    owners=resolved
    if localBody and resolved[localBody]and resolved[localBody]~=me then localBody=nil end
    selfReference.Value=localBody
end
function F.IsSelf(c)return c==me.Character or c==localBody or owners[c]==me end
task.spawn(function()
    local system=game:GetService("ReplicatedStorage"):FindFirstChild("GunSystem")
    local library=system and system:FindFirstChild("GunLibrary");local module=library and library:FindFirstChild("BulletModule")
    if module then local ok,v=pcall(require,module);if ok and type(v)=="table"then ballisticHelper=v end end
end)
local function value(x)
    if x and (x:IsA("NumberValue")or x:IsA("IntValue")or x:IsA("BoolValue")or x:IsA("StringValue"))then return x.Value end
end
local function weaponProfile()
    local selectedRef=me:FindFirstChild("CurrentSelectedObject")
    local inventory=selectedRef and selectedRef:IsA("ObjectValue")and selectedRef.Value
    local definition=inventory
    for _=1,4 do if definition and definition:IsA("ObjectValue")then definition=definition.Value else break end end
    local stats=definition and definition:FindFirstChild("Stats")
    activeDefinition=definition
    local bullet=stats and stats:FindFirstChild("BulletSettings")
    local speed=value(bullet and bullet:FindFirstChild("BulletSpeed"))
    local melee=value(stats and stats:FindFirstChild("Melee"))
    local gravity=value(bullet and bullet:FindFirstChild("BulletGravity"))
    local acceleration=0;local helperValid=false
    if ballisticHelper and definition then
        local okSpeed,s=pcall(ballisticHelper.GetBulletSpeed,ballisticHelper,definition)
        local okGravity,g=pcall(ballisticHelper.GetBulletGravity,ballisticHelper,definition)
        if okSpeed and okGravity and type(s)=="number"and s>0 and s<1000000 and type(g)=="number"and g==g and math.abs(g)<100000 then
            speed=s;acceleration=g;helperValid=true
        end
    end
    automatic={Name=tostring(value(definition and definition:FindFirstChild("DisplayName"))or (definition and definition.Name)or "No weapon"),
        Speed=melee==true and 0 or (type(speed)=="number"and speed or 0),Gravity=acceleration,
        Valid=helperValid and melee~=true,Ammo=value(inventory and inventory:FindFirstChild("BulletsInMagazine")),
        Reserve=value(inventory and inventory:FindFirstChild("BulletsInReserve")),Reloading=inventory and inventory:GetAttribute("Reloading")==true,
        Reason=melee==true and "Melee: ballistic prediction disabled"or helperValid and "Game ballistic helper / active GunData"or "Waiting for verified ballistic profile"}
    if autoText then autoText.Text=string.format("Auto weapon: %s\nSpeed: %.0f studs/s | ammo %s\n%s",automatic.Name,automatic.Speed,tostring(automatic.Ammo or "n/a"),automatic.Reason)end
end
local cachedTarget,cachedNearby,cachedTrigger,selectionElapsed,carElapsed=nil,nil,nil,0,0
local cachedVisibility
local layer=M("Frame",D.Gui,{Name="TargetingLayer",Size=UDim2.fromScale(1,1),BackgroundTransparency=1,Active=false,ZIndex=2})
local function label(text,x,y,w,h)
    return M("TextLabel",layer,{Text=text,Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h),BackgroundTransparency=1,
        Font=Enum.Font.Arial,TextSize=14,TextColor3=Color3.new(1,1,1),TextStrokeTransparency=1,TextXAlignment=Enum.TextXAlignment.Left,TextWrapped=true})
end
local visibleText=label("",0,0,200,24)
local automationText=label("",20,80,440,42);automationText.Font=Enum.Font.Code;automationText.TextSize=12;automationText.Visible=false
local scanText=label("",20,300,400,200);scanText.Visible=false;scanText.RichText=true;scanText.Font=Enum.Font.Code;scanText.TextYAlignment=Enum.TextYAlignment.Top
scanText.BackgroundTransparency=.15;scanText.BackgroundColor3=Color3.fromRGB(10,9,15)
local rarityFilters={};for _,r in ipairs({"Unique","Exclusive","Mythic","Legendary","Epic","Rare","Uncommon","Common","Crafted","Freebie","Unknown"})do rarityFilters[r]=true end
local scannerElapsed=0
local function escape(s)return tostring(s):gsub("&","&amp;"):gsub("<","&lt;"):gsub(">","&gt;")end
local function updateScanner()
    scanText.Visible=F.Scanner;if not F.Scanner then return end
    local cam=workspace.CurrentCamera;if not cam then return end
    local rows={"ITEM SCANNER / replicated equipment"};local near={}
    for p,pos in pairs(playerPositions)do if p~=me then local d=(pos-cam.CFrame.Position).Magnitude/D.Units();if d<=F.ScannerRange then table.insert(near,{Player=p,Distance=d})end end end
    table.sort(near,function(a,b)return a.Distance<b.Distance end)
    for _,entry in ipairs(near)do local names={}
        for _,item in ipairs(D.Items.Read(entry.Player))do if rarityFilters[item.Rarity]~=false then
            table.insert(names,"["..item.Rarity.."] "..item.Name)
        end end
        if #names>0 then table.insert(rows,"@"..entry.Player.Name..string.format(" (%.0f m)",entry.Distance))
            for _,name in ipairs(names)do table.insert(rows,"  "..name);if #rows>=22 then break end end
        end
        if #rows>=22 then break end
    end
    if #rows==1 then table.insert(rows,"No matching replicated items in range")end
    for i,v in ipairs(rows)do rows[i]=escape(v)end
    scanText.Text=table.concat(rows,"\n");scanText.Position=UDim2.fromOffset(F.ScannerX,F.ScannerY);scanText.Size=UDim2.fromOffset(450,#rows*17+12);scanText.TextSize=F.TextSize
end
local card=M("Frame",layer,{ZIndex=5,BackgroundColor3=Color3.fromRGB(29,29,34),BorderSizePixel=1,BorderColor3=Color3.fromRGB(155,70,230),Size=UDim2.fromOffset(260,126),Visible=false})
local cardText=M("TextLabel",card,{Size=UDim2.new(1,-16,1,-12),Position=UDim2.fromOffset(8,6),BackgroundTransparency=1,TextWrapped=true,
    TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Top,Font=Enum.Font.Code,TextSize=13,TextColor3=Color3.new(1,1,1)})
local lead=M("Frame",layer,{Size=UDim2.fromOffset(8,8),AnchorPoint=Vector2.new(.5,.5),BackgroundColor3=Color3.fromRGB(245,210,70),BorderSizePixel=1,Visible=false})
local triggerCircle=M("Frame",layer,{BackgroundTransparency=1,AnchorPoint=Vector2.new(.5,.5),Visible=false})
M("UICorner",triggerCircle,{CornerRadius=UDim.new(1,0)});M("UIStroke",triggerCircle,{Color=Color3.fromRGB(245,180,60),Thickness=1})
local notifications={}
local feed=label("",20,40,450,100);feed.Font=Enum.Font.Code;feed.TextYAlignment=Enum.TextYAlignment.Top
feed.Visible=false;feed.BackgroundColor3=Color3.fromRGB(13,11,23);feed.BackgroundTransparency=.12;feed.BorderSizePixel=1;feed.BorderColor3=Color3.fromRGB(155,70,230)
local notificationOn=false;local notificationSources=0
local function notify(s)
    table.insert(notifications,{Time=os.clock(),Text=s});while #notifications>5 do table.remove(notifications,1)end
end
local function rig(c)
    if not c:IsA("Model")or c.Parent~=workspace then return nil end
    local h=c:FindFirstChild("Head");local r=c:FindFirstChild("HumanoidRootPart")
    if c:FindFirstChildOfClass("AnimationController")and h and h:IsA("BasePart")and r and r:IsA("BasePart")then return h,r end
end
local function visible(c,pos,origin)
    rayCount=rayCount+1
    local params=rayParams();if not params then return false end
    local exclude={workspace.CurrentCamera}
    if me.Character then table.insert(exclude,me.Character)end
    if localBody then table.insert(exclude,localBody)end
    if localCollider and localCollider.Parent then table.insert(exclude,localCollider.Parent)end
    params.FilterDescendantsInstances=exclude
    local hit=workspace:Raycast(origin,pos-origin,params)
    return hit==nil or hit.Instance:IsDescendantOf(c)
end
local function owner(c)
    if owners[c]then return owners[c]end
    local id=c:GetAttribute("UserId")or c:GetAttribute("OwnerUserId")
    if type(id)=="number"then return P:GetPlayerByUserId(id)end
    local v=c:FindFirstChild("Player")or c:FindFirstChild("Owner")
    if v and v:IsA("ObjectValue")and v.Value and v.Value:IsA("Player")then return v.Value end
end
-- Positive intercept root; returns nil when the configured projectile cannot catch the target.
function F.Intercept(relative,velocity,speed)
    if speed<=0 then return nil end
    local a=velocity:Dot(velocity)-speed*speed;local b=2*relative:Dot(velocity);local c=relative:Dot(relative)
    if math.abs(a)<1e-6 then if math.abs(b)<1e-6 then return nil end;local t=-c/b;return t>0 and t or nil end
    local disc=b*b-4*a*c;if disc<0 then return nil end
    local t1=(-b-math.sqrt(disc))/(2*a);local t2=(-b+math.sqrt(disc))/(2*a)
    if t1>0 and t2>0 then return math.min(t1,t2)end
    return t1>0 and t1 or (t2>0 and t2 or nil)
end
local function predict(c,pos,cam)
    if not F.PredictionEnabled or (pos-cam.CFrame.Position).Magnitude/D.Units()<F.PredictionMinimum then return nil end
    local v=samples[c]and samples[c].Velocity or Vector3.zero
    local flight=0
    local speed=F.AutoPrediction and automatic.Speed or F.BulletSpeed*D.Units()
    if F.AutoPrediction and not automatic.Valid then return nil end
    if speed>0 then local solved=F.Intercept(pos-cam.CFrame.Position,v,speed);if not solved then return nil end;flight=math.min(solved,2)end
    local time=math.min(flight+F.LeadMs/1000,2)
    local drop=.5*F.Drop*D.Units()*flight*flight
    if F.AutoPrediction then
        if not ballisticHelper or not activeDefinition then return nil end
        local ok,measured=pcall(ballisticHelper.GetBulletDrop,ballisticHelper,activeDefinition,speed*flight)
        if not ok or type(measured)~="number"or measured~=measured or math.abs(measured)>100000 then return nil end
        drop=measured
    end
    return pos+v*time+Vector3.yAxis*drop
end
local function choose(cam,radius,needVisible,maxRange)
    selectionCount=selectionCount+1
    local center=cam.ViewportSize*.5;local best,bestD
    for c in pairs(samples)do
        local h,r=rig(c)
        if h then
            local distance=(r.Position-cam.CFrame.Position).Magnitude/D.Units()
            local own=F.IsSelf(c)or owner(c)==me
            if not own and distance>=F.Minimum and distance<=(maxRange or F.Range)then
                local part=F.TargetPart=="Head"and h or c:FindFirstChild("UpperTorso")or r
                local p,onScreen=cam:WorldToViewportPoint(part.Position)
                if onScreen and p.Z>0 then
                    local delta=(Vector2.new(p.X,p.Y)-center).Magnitude
                    if delta<=radius and (not bestD or delta<bestD)then
                        local seen=visible(c,part.Position,cam.CFrame.Position)
                        if not needVisible or seen then best={Model=c,Part=part,Position=part.Position,Visible=seen,Distance=distance};bestD=delta end
                    end
                end
            end
        end
    end
    return best
end
local function validateAimTarget(cam,target,radius)
    if not target or not target.Model.Parent then return nil end
    local h,r=rig(target.Model)
    if not h or F.IsSelf(target.Model)or owner(target.Model)==me then return nil end
    local part=F.TargetPart=="Head"and h or target.Model:FindFirstChild("UpperTorso")or r
    local distance=(r.Position-cam.CFrame.Position).Magnitude/D.Units()
    if distance<F.Minimum or distance>F.Range or not F.InFOV(cam,part.Position,radius)or not visible(target.Model,part.Position,cam.CFrame.Position)then return nil end
    target.Part=part;target.Position=part.Position;target.Distance=distance;target.Visible=true
    return target
end
function F.InFOV(cam,position,radius)
    local p,on=cam:WorldToViewportPoint(position)
    return on and p.Z>0 and (Vector2.new(p.X,p.Y)-cam.ViewportSize*.5).Magnitude<=radius
end
local BODY_PARTS={"Head","UpperTorso","LowerTorso","LeftUpperArm","LeftLowerArm","LeftHand","RightUpperArm","RightLowerArm","RightHand","LeftUpperLeg","LeftLowerLeg","LeftFoot","RightUpperLeg","RightLowerLeg","RightFoot"}
function F.PartInFOV(cam,part,radius)
    local center=cam.ViewportSize*.5;local x0,y0,x1,y1=math.huge,math.huge,-math.huge,-math.huge
    local half=part.Size*.5
    for _,x in ipairs({-1,1})do for _,y in ipairs({-1,1})do for _,z in ipairs({-1,1})do
        local p=cam:WorldToViewportPoint(part.CFrame:PointToWorldSpace(Vector3.new(half.X*x,half.Y*y,half.Z*z)))
        if p.Z>0 then x0=math.min(x0,p.X);y0=math.min(y0,p.Y);x1=math.max(x1,p.X);y1=math.max(y1,p.Y)end
    end end end
    if x0==math.huge or x1<0 or y1<0 or x0>cam.ViewportSize.X or y0>cam.ViewportSize.Y then return false end
    return (Vector2.new(math.clamp(center.X,x0,x1),math.clamp(center.Y,y0,y1))-center).Magnitude<=radius
end
local function bodyInFOV(cam,radius)
    local best,bestScore
    for model in pairs(samples)do
        if rig(model)and not F.IsSelf(model)and owner(model)~=me then
            for _,name in ipairs(BODY_PARTS)do local part=model:FindFirstChild(name)
                if part and part:IsA("BasePart")then
                    local distance=(part.Position-cam.CFrame.Position).Magnitude/D.Units()
                    if distance>=F.Minimum and distance<=F.Range and F.PartInFOV(cam,part,radius)and visible(model,part.Position,cam.CFrame.Position)then
                        local p=cam:WorldToViewportPoint(part.Position);local score=(Vector2.new(p.X,p.Y)-cam.ViewportSize*.5).Magnitude
                        if not bestScore or score<bestScore then bestScore=score;best={Model=model,Part=part,Position=part.Position,Distance=distance,Visible=true}end
                    end
                end
            end
        end
    end
    return best
end
local function pauseReason()
    if not RAY_PROFILE.Ready then return RAY_PROFILE.Reason end
    if me:GetAttribute("Dead")==true then return "Character dead: paused"end
    if U.MenuActive()then return "Menu open: paused"end
    if not U.Focused then return "Game window inactive"end
    if U.FreeCursor then return "Free cursor: paused"end
    if I:GetFocusedTextBox()then return "Text input: paused"end
    if I.MouseBehavior==Enum.MouseBehavior.Default then return "Game cursor released: paused"end
end
local function activated(id)
    if pauseReason()then return false end
    return U.Bindings[id]==nil or U.Held(id)
end
local bonePairs={{"Head","UpperTorso"},{"UpperTorso","LowerTorso"},{"UpperTorso","LeftUpperArm"},{"LeftUpperArm","LeftLowerArm"},{"LeftLowerArm","LeftHand"},
    {"UpperTorso","RightUpperArm"},{"RightUpperArm","RightLowerArm"},{"RightLowerArm","RightHand"},{"LowerTorso","LeftUpperLeg"},{"LeftUpperLeg","LeftLowerLeg"},{"LeftLowerLeg","LeftFoot"},
    {"LowerTorso","RightUpperLeg"},{"RightUpperLeg","RightLowerLeg"},{"RightLowerLeg","RightFoot"}}
local function drawLine(f,a,b)
    local delta=b-a;f.Size=UDim2.fromOffset(delta.Magnitude,1);f.Position=UDim2.fromOffset((a.X+b.X)/2,(a.Y+b.Y)/2)
    f.Rotation=math.deg(math.atan2(delta.Y,delta.X));f.Visible=true
end
local function skeletons(cam)
    for c,segments in pairs(lines)do if not samples[c]or not F.Skeleton then for _,l in ipairs(segments)do l:Destroy()end;lines[c]=nil end end
    if not F.Skeleton then return end
    for c in pairs(samples)do
        local segments=lines[c]or {};lines[c]=segments
        for index,pair in ipairs(bonePairs)do
            local f=segments[index];if not f then f=M("Frame",layer,{AnchorPoint=Vector2.new(.5,.5),BorderSizePixel=0,BackgroundColor3=Color3.new(1,1,1),Visible=false});segments[index]=f end
            f.BackgroundColor3=c==U.HoverModel and U.HoverColor or Color3.new(1,1,1)
            local a,b=c:FindFirstChild(pair[1]),c:FindFirstChild(pair[2]);f.Visible=false
            if a and b and a:IsA("BasePart")and b:IsA("BasePart")then
                local p,ok=cam:WorldToViewportPoint(a.Position);local q,ok2=cam:WorldToViewportPoint(b.Position)
                if ok and ok2 and p.Z>0 and q.Z>0 then drawLine(f,Vector2.new(p.X,p.Y),Vector2.new(q.X,q.Y))end
            end
        end
    end
end
local portrait=M("ImageLabel",card,{Position=UDim2.new(1,-72,0,7),Size=UDim2.fromOffset(64,64),BackgroundTransparency=1,Visible=false})
local cardScale=M("UIScale",card,{Scale=1})
local cardRows={}
cardText.Visible=false
for i=1,12 do
    local row=cardText:Clone()
    row.Position=UDim2.fromOffset(10,6+(i-1)*18)
    row.Size=UDim2.new(1,i<=4 and -86 or -20,0,18)
    row.TextWrapped=false;row.TextTruncate=Enum.TextTruncate.AtEnd
    row.TextSize=i==1 and 17 or 15;row.Parent=card;cardRows[i]=row
end
local function info(target)
    card.Visible=F.Info and target~=nil and target.Model.Parent~=nil
    if not card.Visible then return end
    local p=owner(target.Model)
    local image=p and p.UserId>0 and ("rbxthumb://type=AvatarHeadShot&id="..p.UserId.."&w=150&h=150")or ""
    if portrait.Image~=image then portrait.Image=image end
    portrait.Visible=image~=""
    local count=0
    local function line(str,gold)
        if count>=#cardRows then return end
        count=count+1
        local row=cardRows[count];row.Text=str;row.Visible=true
        row.TextColor3=gold and Color3.fromRGB(224,196,112)or Color3.fromRGB(238,238,244)
    end
    line(p and p.Name or "Identity unavailable")
    if p then
        local gear={};local guns=0
        for _,entry in ipairs(D.Items.Read(p))do
            if entry.Source=="GunInventory"and guns<6 then
                line(string.format("%s [%s | %s]",entry.Name,tostring(entry.Ammo or "?"),tostring(entry.Reserve or "?")))
                guns=guns+1
            elseif entry.Source=="Equipment"then gear[entry.Slot]=entry.Name end
        end
        for _,slot in ipairs({"Hat","Vest","Backpack"})do
            if gear[slot]then line((slot=="Hat"and "Helmet"or slot)..": "..gear[slot],true)end
        end
        local active=D.Items.Equipped(p)
        if active then line("In hand: "..active.Name)end
    end
    line(string.format("%.0f m  |  %s",target.Distance,target.Visible and "VISIBLE"or "NOT VISIBLE"))
    for i=count+1,#cardRows do cardRows[i].Visible=false end
    local h=math.max(80,14+count*18)
    local size=D.Gui.AbsoluteSize
    local scale=math.min(F.InfoScale or 1,size.X/340,size.Y/h)
    cardScale.Scale=scale;card.Size=UDim2.fromOffset(340,h)
    local inset=game:GetService("GuiService"):GetGuiInset()
    card.Position=UDim2.fromOffset(inset.X+math.clamp(F.InfoX,0,math.max(0,size.X-340*scale)),inset.Y+math.clamp(F.InfoY,0,math.max(0,size.Y-h*scale)))
end
function F.VisualLabel(model,dist)
    local p=owner(model)
    if not p then return "[ "..dist.." ]" end
    local item=D.Items.Equipped(p)
    return (item and (item.Name.."\n")or "").."[ "..p.Name.." ]\n[ "..dist.." ]"
end
local function weaponChams()end -- Legacy settings migrate to chams.luau.
local carsOn=false
local function updateCars()
    if not F.Cars then for m,b in pairs(cars)do b:Destroy();cars[m]=nil end;return end
    -- VehicleSeat is a positive signal; scenery meshes called 'Car' are not treated as driveable cars.
    local seen={}
    for _,x in ipairs(game:GetService("CollectionService"):GetTagged("VEHICLES"))do if x:IsDescendantOf(workspace)and x:IsA("Model")then seen[x]=true end end
    local entities=workspace:FindFirstChild("game_assets");entities=entities and entities:FindFirstChild("Entities")
    if entities then for _,m in ipairs(entities:GetChildren())do if m:IsA("Model")and m:FindFirstChildWhichIsA("VehicleSeat",true)then seen[m]=true end end end
    for m,b in pairs(cars)do if not seen[m]then b:Destroy();cars[m]=nil end end
    local cam=workspace.CurrentCamera
    for m in pairs(seen)do local p=m.PrimaryPart or m:FindFirstChildWhichIsA("BasePart",true);if p and cam then
        local b=cars[m];if not b then b=M("BillboardGui",D.Gui,{Name="CarESP",AlwaysOnTop=true,Size=UDim2.fromOffset(240,40)});M("TextLabel",b,{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,Font=Enum.Font.Arial,TextStrokeTransparency=1,TextSize=F.TextSize,TextColor3=Color3.fromRGB(110,220,255)});cars[m]=b end
        local distance=(p.Position-cam.CFrame.Position).Magnitude/D.Units()
        b.Enabled=distance<=F.CarRange;b.Adornee=p;b.TextLabel.TextSize=F.TextSize
        b.TextLabel.Text=string.format("%s | %.0f m",tostring(m:GetAttribute("DisplayName")or m.Name),distance)
    end end
end
function F.Update(dt)
    weaponProfile()
    card.BorderColor3=U.Accent or card.BorderColor3;feed.BorderColor3=U.Accent or feed.BorderColor3
    scannerElapsed=scannerElapsed+(dt or .15);if scannerElapsed>=.75 then scannerElapsed=0;updateScanner()end
    carElapsed=carElapsed+(dt or .15)
    if not (F.Aim or F.Trigger or F.LeadPoint or F.Skeleton or F.Info or F.Visibility)then
        table.clear(samples);cachedTarget=nil;cachedNearby=nil;weaponChams()
        if carElapsed>=.75 then carElapsed=0;updateCars()end
        return
    end
    local now=os.clock();local active={}
    for _,c in ipairs(workspace:GetChildren())do local h,r=rig(c);if h and not F.IsSelf(c)then
        active[c]=true;local old=samples[c]
        if old then local elapsed=now-old.Time;if elapsed>.001 then local raw=(r.Position-old.Position)/elapsed
            if raw.Magnitude<500 then old.Velocity=old.Velocity:Lerp(raw,1-math.exp(-F.VelocityResponse*elapsed))else old.Velocity=Vector3.zero end
            old.Position=r.Position;old.Time=now
        end else samples[c]={Position=r.Position,Time=now,Velocity=Vector3.zero}end
    end end
    for c in pairs(samples)do if not active[c]then samples[c]=nil end end
    weaponChams();if carElapsed>=.75 then carElapsed=0;updateCars()end
end
local pressed=false
local releaseAt=0
local shotsSent,inputError=0,nil
local function release()
    if pressed and type(mouse1release)=="function"then pcall(mouse1release)end;pressed=false
end
-- Select the body actually intersected by the crosshair, independently of head proximity.
function F.ModelFromHit(part)
    local model=part
    while model and model~=workspace do
        if rig(model)then
            if not F.IsSelf(model)and owner(model)~=me then return model end
            return nil
        end
        model=model.Parent
    end
end
local function crosshairTarget(cam)
    local params=rayParams();if not params then return nil end
    local exclude={cam};if me.Character then table.insert(exclude,me.Character)end
    if localBody then table.insert(exclude,localBody)end
    if localCollider and localCollider.Parent then table.insert(exclude,localCollider.Parent)end
    params.FilterDescendantsInstances=exclude
    rayCount=rayCount+1
    local hit=workspace:Raycast(cam.CFrame.Position,cam.CFrame.LookVector*F.Range*D.Units(),params)
    if not hit then return nil end
    local model=F.ModelFromHit(hit.Instance)
    if not model then return nil,hit end
    local distance=hit.Distance/D.Units()
    if distance<F.Minimum or distance>F.Range then return nil,hit end
    return {Model=model,Part=hit.Instance,Position=hit.Position,Distance=distance,Visible=true},hit
end
local focusParams=RaycastParams.new()
focusParams.FilterType=Enum.RaycastFilterType.Exclude
function F.VisualFocus(cam,meters)
    if not cam then return nil end
    local skip={cam}
    if me.Character then table.insert(skip,me.Character)end
    if localBody then table.insert(skip,localBody)end
    if localCollider and localCollider.Parent then table.insert(skip,localCollider.Parent)end
    focusParams.FilterDescendantsInstances=skip
    local hit=workspace:Raycast(cam.CFrame.Position,cam.CFrame.LookVector*math.min(15000,meters*D.Units()),focusParams)
    if hit then return F.ModelFromHit(hit.Instance)end
end
local lastVisual,visualSeen,visualTime
function F.Render(dt,selected,highlight,followingLine)
    local cam=workspace.CurrentCamera;if not cam then release();return end
    local held=F.Aim and activated("AimHold")
    if not held then mouseRemainder=Vector2.zero end
    -- Start from the game's current camera each frame; a cached rotation cancels player input.
    aimRotation=nil
    local inset=game:GetService("GuiService"):GetGuiInset();layer.Position=UDim2.fromOffset(-inset.X,-inset.Y)
    local center=cam.ViewportSize*.5;local shared=D.CircleRadius()
    selectionElapsed=selectionElapsed+dt
    if selectionElapsed>=.075 then
        selectionElapsed=0
        cachedTarget=(F.Aim or F.TriggerMode=="Aim"and F.Trigger or F.LeadPoint)and (validateAimTarget(cam,cachedTarget,shared)or choose(cam,shared,true))or nil
        cachedNearby=not followingLine and (F.Info or F.Visibility)and choose(cam,F.InfoFOV,false)or nil
        cachedVisibility=not followingLine and F.Visibility and choose(cam,cam.ViewportSize.Magnitude,false,D.VisibilityRange and D.VisibilityRange()or F.Range)or nil
        cachedTrigger=F.Trigger and F.TriggerMode=="FOV"and activated("TriggerHold")and bodyInFOV(cam,F.TriggerFOV)or nil
    end
    local target=validateAimTarget(cam,cachedTarget,shared);local nearby=cachedNearby
    if nearby and (not nearby.Model.Parent or not nearby.Part:IsDescendantOf(nearby.Model))then nearby=nil end
    if followingLine then
        nearby=selected
        if selected and (F.Info or F.Visibility)then
            local now=os.clock()
            if not visualTime or lastVisual~=selected.Model or now-visualTime>=.075 then
                visualSeen=visible(selected.Model,selected.Part.Position,cam.CFrame.Position)
                lastVisual=selected.Model;visualTime=now
            end
            selected.Visible=visualSeen
        else lastVisual=nil end
    else lastVisual=nil end
    U.HoverModel=nil
    if highlight then
        if followingLine or F.Info then U.HoverModel=nearby and nearby.Model
        else U.HoverModel=F.VisualFocus(cam,D.VisibilityRange())end
    end
    if not target then cachedTarget=nil end
    local visibilityTarget=cachedVisibility
    if followingLine or (F.Info and nearby)then visibilityTarget=nearby end
    if visibilityTarget and (not visibilityTarget.Model.Parent or not visibilityTarget.Part.Parent)then visibilityTarget=nil end
    visibleText.Visible=F.Visibility
    visibleText.Text=not visibilityTarget and "NO TARGET"or visibilityTarget.Visible and "VISIBLE"or "NOT VISIBLE"
    visibleText.TextColor3=not visibilityTarget and Color3.fromRGB(170,170,180)or visibilityTarget.Visible and Color3.fromRGB(80,235,115)or Color3.fromRGB(245,70,70)
    visibleText.Position=UDim2.fromOffset(center.X-100+F.TextX,center.Y+45+F.TextY);visibleText.TextSize=F.TextSize
    local ballistic=target and predict(target.Model,target.Position,cam)
    -- An obstructed lead point must not suppress a currently visible body.
    if ballistic and not visible(target.Model,ballistic,cam.CFrame.Position)then ballistic=nil end
    local predicted=ballistic or (target and target.Position)
    lead.Visible=F.LeadPoint and ballistic~=nil
    local targetModel=target and target.Model
    if targetModel~=selected then selected=targetModel;selectedAt=os.clock()end
    published={Target=targetModel~=nil,TargetModel=targetModel and targetModel.Name,Visible=target and target.Visible,
        NearbyVisible=nearby and nearby.Visible,NearbyModel=nearby and nearby.Model.Name,
        Reason=target and "Visible target in FOV"or "No visible target in FOV",PredictionConfigured=F.AutoPrediction and automatic.Valid or F.LeadMs>0 or F.BulletSpeed>0,NotificationSources=notificationSources}
    local reason=not F.Aim and "Aim OFF"or pauseReason()or not held and "Hold the assigned aim bind"or not target and "No visible body in FOV"or "Reaction delay"
    if held and target and predicted and os.clock()-selectedAt>=F.Reaction/1000 then
        -- Current-position visibility was checked above; the lead path is checked separately.
        if target.Visible then
            local alpha=1-math.exp(-F.Smooth*dt)
            local inputOK,inputProblem=true,nil
            if F.MouseAim then
                local screen=cam:WorldToViewportPoint(predicted)
                local delta=(Vector2.new(screen.X,screen.Y)-cam.ViewportSize*.5)*alpha*F.InputGain+mouseRemainder
                local dx,dy=math.round(math.clamp(delta.X,-80,80)),math.round(math.clamp(delta.Y,-80,80))
                mouseRemainder=Vector2.new(math.clamp(delta.X,-80,80)-dx,math.clamp(delta.Y,-80,80)-dy)
                if type(mousemoverel)~="function"then inputOK=false;inputProblem="Relative mouse API unavailable"
                elseif dx~=0 or dy~=0 then inputOK,inputProblem=pcall(mousemoverel,dx,dy)end
            else
                local desired=CFrame.lookAt(Vector3.zero,predicted-cam.CFrame.Position)
                aimRotation=cam.CFrame.Rotation:Lerp(desired,alpha)
                cam.CFrame=CFrame.new(cam.CFrame.Position)*aimRotation
            end
            reason=not inputOK and tostring(inputProblem)or (F.MouseAim and "Mouse tracking"or "Camera tracking")..(ballistic and " / prediction"or " / current position")
            lastAimPoint=predicted;local q=cam:WorldToViewportPoint(predicted);published.RenderAimError=(Vector2.new(q.X,q.Y)-cam.ViewportSize*.5).Magnitude
        else reason="Predicted path is obstructed"end
    end
    if not target or not predicted then aimRotation=nil;mouseRemainder=Vector2.zero end
    published.AimStatus=reason;if aimStatus then aimStatus.Text=reason end
    published.VisibilityStatus=visibleText.Text;published.VisibilityModel=visibilityTarget and visibilityTarget.Model.Name
    info(nearby);skeletons(cam)
    if ballistic and F.LeadPoint then local p,on=cam:WorldToViewportPoint(ballistic);lead.Visible=on and p.Z>0;lead.Position=UDim2.fromOffset(p.X,p.Y)end
    triggerCircle.Visible=F.Trigger and F.TriggerMode=="FOV";triggerCircle.Position=UDim2.fromOffset(center.X,center.Y);triggerCircle.Size=UDim2.fromOffset(F.TriggerFOV*2,F.TriggerFOV*2)
    local triggerActive=F.Trigger and activated("TriggerHold")
    local now=os.clock()
    if pressed and (now>=releaseAt or not triggerActive)then release()end
    local tt,triggerHit,modeReason
    if triggerActive then
        if F.TriggerMode=="Aim"then
            if not held then modeReason="Sync: aim is inactive"
            elseif not target or not predicted then modeReason="Sync: no aim target"
            elseif now-selectedAt<F.Reaction/1000 then modeReason="Sync: reaction delay"
            elseif not F.InFOV(cam,predicted,F.SyncTolerance)then modeReason="Sync: waiting for aim alignment"
            else tt=target end
        elseif F.TriggerMode=="FOV"then
            tt=cachedTrigger
            if tt and (not tt.Part.Parent or not tt.Model.Parent or not F.PartInFOV(cam,tt.Part,F.TriggerFOV)or not visible(tt.Model,tt.Part.Position,cam.CFrame.Position))then tt=nil end
            if not tt then modeReason="No visible body in trigger FOV"end
        else tt,triggerHit=crosshairTarget(cam)end
    end
    local status=not F.Trigger and "Trigger OFF"or pauseReason()or not triggerActive and "Hold the assigned trigger bind"
        or modeReason or not tt and "Crosshair is not on a visible body"or automatic.Reloading and "Reloading"
        or automatic.Ammo~=nil and automatic.Ammo<=0 and "Magazine empty"
        or now-lastShot<F.TriggerDelay/1000 and "Click interval"or "Ready"
    if status=="Ready"and not pressed then
        local ok,err
        if type(mouse1press)=="function"and type(mouse1release)=="function"then
            ok,err=pcall(mouse1press)
            if ok then pressed=true;releaseAt=now+.035 else pcall(mouse1release)end
        elseif type(mouse1click)=="function"then ok,err=pcall(mouse1click)
        else err="Mouse input API unavailable"end
        if ok then lastShot=now;shotsSent=shotsSent+1;inputError=nil;status="Click sent"
        else inputError=tostring(err);status=inputError end
    end
    published.TriggerStatus=status;published.TriggerTarget=tt and tt.Model.Name
    published.TriggerMode=F.TriggerMode
    published.TriggerPart=tt and tt.Part.Name
    published.TriggerRayHit=triggerHit and triggerHit.Instance:GetFullName()
    published.TriggerRayDistance=triggerHit and triggerHit.Distance
    published.ShotsSent=shotsSent;published.InputError=inputError
    if triggerStatus then triggerStatus.Text=status end
    automationText.Visible=not U.MenuActive()and (F.Aim or F.Trigger)
    automationText.Text=(F.Aim and "Aim: "..reason or "")..(F.Aim and F.Trigger and "\n"or "")..(F.Trigger and "Trigger: "..status or "")
    local rows={};for i=#notifications,1,-1 do local n=notifications[i];if os.clock()-n.Time>6 then table.remove(notifications,i)end end
    for _,n in ipairs(notifications)do table.insert(rows,n.Text)end
    feed.Visible=notificationOn and #rows>0;feed.Text=notificationOn and "kill / hit feed\n"..table.concat(rows,"\n")or ""
    feed.Size=UDim2.fromOffset(450,28+#rows*18)
end
function F.Inspect()
    published.RayGroup=RAY_PROFILE.Group;published.RayProfileReady=RAY_PROFILE.Ready
    if lastAimPoint and workspace.CurrentCamera then local cam=workspace.CurrentCamera;local p=cam:WorldToViewportPoint(lastAimPoint);published.ObservedAimError=(Vector2.new(p.X,p.Y)-cam.ViewportSize*.5).Magnitude end
    published.MouseMoveAvailable=type(mousemoverel)=="function";published.Weapon=automatic;published.SelfResolved=localBody~=nil;published.IdentitySource="Unique collider proximity";published.CatalogReady=D.Items.Ready;published.Performance={Rays=rayCount,Selections=selectionCount};return published
end
function F.Export()
    local out={};for k,v in pairs(F)do if type(v)=="boolean"or type(v)=="number"or type(v)=="string"then out[k]=v end end
    out.RarityFilters=rarityFilters;out.StaffIds={};for id,v in pairs(manualStaff)do if v then table.insert(out.StaffIds,id)end end;return out
end
function F.Import(data)
    if type(data)~="table"then return end
    for k,v in pairs(data)do if type(F[k])==type(v)and (type(v)=="boolean"or type(v)=="number"or type(v)=="string")then
        if type(v)~="number"or v==v and math.abs(v)<100000 then F[k]=v end
    end end
    local limits={PredictionMinimum={0,250},InputGain={.05,5},Smooth={1,40},VelocityResponse={1,40},LeadMs={0,500},BulletSpeed={0,3000},Drop={0,100},Reaction={0,1000},TriggerDelay={60,1500},
        Range={5,5000},Minimum={0,20},InfoFOV={10,500},TextSize={10,30},TextX={-800,800},TextY={-600,600},InfoX={0,7680},InfoY={0,4320},InfoScale={.6,1.6},ScannerX={0,3000},ScannerY={0,2000},ScannerRange={5,5000},
        TriggerFOV={1,600},SyncTolerance={1,30},WeaponAlpha={0,.9},WeaponColor={1,#D.Palette},CarRange={5,1000}}
    for k,bounds in pairs(limits)do F[k]=math.clamp(F[k],bounds[1],bounds[2])end
    F.WeaponColor=math.floor(F.WeaponColor)
    if F.TargetPart~="Head"and F.TargetPart~="UpperTorso"then F.TargetPart="Head"end
    if F.TriggerMode~="Crosshair"and F.TriggerMode~="FOV"and F.TriggerMode~="Aim"then F.TriggerMode="Crosshair"end
    if U.Controls.TriggerMode and U.Controls.TriggerMode.Set then U.Controls.TriggerMode.Set(F.TriggerMode)end
    if type(data.StaffIds)=="table"then table.clear(manualStaff);for _,id in ipairs(data.StaffIds)do if type(id)=="number"and id>0 then manualStaff[id]=true end end end
    if type(data.RarityFilters)=="table"then for k,v in pairs(data.RarityFilters)do if rarityFilters[k]~=nil and type(v)=="boolean"then rarityFilters[k]=v end end end
    release();cachedTrigger=nil;selectionElapsed=1
end
function F.Cleanup()stopped=true;release();F.WeaponChams=false;weaponChams();layer:Destroy();for _,b in pairs(cars)do b:Destroy()end end
U.HoldIds.AimHold=true;U.HoldIds.TriggerHold=true
U.Toggle("Aimbot","Camera aim","Enable camera aim",false,function(v)F.Aim=v end,1,"AimHold")
U.Toggle("Aimbot","Camera aim","Use relative mouse input",F.MouseAim,function(v)F.MouseAim=v;mouseRemainder=Vector2.zero end,1,"MouseAim")
U.Number("Aimbot","Camera aim","Mouse input gain",1,.05,5,.05,function(n)F.InputGain=n end,1,"InputGain")
U.Note("Aimbot","Camera aim","Enable, then close the menu. Assigned bind = hold to aim; [none] = automatic. Click the bind and press Esc to clear it. Range and FOV limit selection.",1)
U.Toggle("Aimbot","Camera aim","Show lead point",false,function(v)F.LeadPoint=v end,1,"LeadPoint")
U.Action("Aimbot","Camera aim","Target: Head",function(b)F.TargetPart=F.TargetPart=="Head"and "UpperTorso"or "Head";b.Text="Target: "..F.TargetPart end,1)
U.Number("Aimbot","Camera aim","Range (m)",250,5,5000,1,function(n)F.Range=n end,1)
U.Number("Aimbot","Camera aim","Minimum range (m)",0,0,20,.1,function(n)F.Minimum=n end,1)
U.Number("Aimbot","Camera aim","Response rate",8,1,40,.1,function(n)F.Smooth=n end,1)
aimStatus=U.Note("Aimbot","Camera aim","Aim OFF",1)
U.Number("Aimbot","Prediction","Manual lead (ms)",0,0,500,1,function(n)F.LeadMs=n end,2)
U.Toggle("Aimbot","Prediction","Enable prediction",true,function(v)F.PredictionEnabled=v end,2,"PredictionEnabled")
U.Number("Aimbot","Prediction","Disable prediction below (m)",20,0,250,1,function(n)F.PredictionMinimum=n end,2,"PredictionMinimum")
U.Note("Aimbot","Prediction","Below this distance aim and synced trigger use the current body position. Manual lead affects target movement only; gravity compensation uses projectile flight time.",2)
U.Toggle("Aimbot","Prediction","Automatic weapon profile",true,function(v)F.AutoPrediction=v end,2,"AutoPrediction")
U.Number("Aimbot","Prediction","Projectile speed (m/s)",0,0,3000,1,function(n)F.BulletSpeed=n end,2)
U.Number("Aimbot","Prediction","Projectile drop (m/s2)",0,0,100,.1,function(n)F.Drop=n end,2)
U.Number("Aimbot","Prediction","Velocity response",8,1,40,.1,function(n)F.VelocityResponse=n end,2)
U.Number("Aimbot","Prediction","Reaction delay (ms)",120,0,1000,1,function(n)F.Reaction=n end,2)
autoText=U.Note("Aimbot","Data limits","Waiting for the selected weapon profile",3)
U.Note("Aimbot","Data limits","Auto uses the game's GetBulletSpeed/GetBulletGravity on active GunData. Unknown/melee profiles are not guessed. Team identity is not available for every model.",3)
U.Toggle("Triggerbot","Trigger","Enable visible trigger",false,function(v)F.Trigger=v end,1,"TriggerHold")
U.Note("Triggerbot","Trigger","Full body: head, torso, arms, hands, legs and feet. Independent of the aimbot Target setting; crosshair must intersect the body.",1)
triggerStatus=U.Note("Triggerbot","Trigger","Trigger OFF",1)
local triggerModes={"Crosshair","FOV","Aim"}
local modeNames={Crosshair="Under crosshair",FOV="Fire on FOV entry",Aim="Sync with aimbot"}
local modeButton
local function setTriggerMode(mode)
    if not modeNames[mode]then return end
    release();cachedTrigger=nil;selectionElapsed=1;F.TriggerMode=mode
    if modeButton then modeButton.Text="Mode: "..modeNames[mode]end
end
modeButton=U.Action("Triggerbot","Trigger","Mode: Under crosshair",function()
    local index=table.find(triggerModes,F.TriggerMode)or 1;setTriggerMode(triggerModes[index%#triggerModes+1])
end,1,"TriggerMode")
U.Controls.TriggerMode.Set=setTriggerMode;U.Controls.TriggerMode.Get=function()return F.TriggerMode end
U.Number("Triggerbot","Trigger","Trigger FOV (px)",35,1,600,1,function(n)F.TriggerFOV=n end,1)
U.Number("Triggerbot","Trigger","Sync alignment (px)",4,1,30,1,function(n)F.SyncTolerance=n end,1,"SyncTolerance")
U.Number("Triggerbot","Trigger","Click interval (ms)",160,60,1500,1,function(n)F.TriggerDelay=n end,1)
U.Note("Triggerbot","Checks","Assigned trigger bind = hold to fire; [none] = automatic while enabled. Independent of the aim bind. Click the bind and press Esc to clear it. Paused in menus or with free cursor.",2)
U.Note("Triggerbot","Checks","Under crosshair: any body part under the center ray. FOV entry: fires immediately when a visible body part enters the circle, without aiming. Sync: uses the aim target and waits for alignment with its predicted aim point.",2)
U.Toggle("Visuals","Skeleton / info","Simple skeletons",false,function(v)F.Skeleton=v end,2,"Skeleton")
U.Toggle("Visuals","Skeleton / info","Visibility text",true,function(v)F.Visibility=v end,2,"Visibility")
U.Toggle("Visuals","Skeleton / info","Target information",false,function(v)F.Info=v end,2,"Info")
U.Number("Visuals","Skeleton / info","Info radius (px)",180,10,500,1,function(n)F.InfoFOV=n end,2)
U.Number("Visuals","Skeleton / info","Info scale (%)",100,60,160,1,function(n)F.InfoScale=n/100 end,2,"CardScale")
U.Number("Visuals","Skeleton / info","Info X",24,0,7680,1,function(n)F.InfoX=n end,2)
U.Number("Visuals","Skeleton / info","Info Y",120,0,4320,1,function(n)F.InfoY=n end,2)
U.Number("Visuals","Skeleton / info","Visibility text X",0,-800,800,1,function(n)F.TextX=n end,2)
U.Number("Visuals","Skeleton / info","Visibility text Y",0,-600,600,1,function(n)F.TextY=n end,2)
U.Number("Visuals","Skeleton / info","Overlay font size",14,10,30,1,function(n)F.TextSize=n end,2)
U.Toggle("Visuals","Weapon / vehicles","Car ESP",false,function(v)F.Cars=v end,3,"Cars")
U.Number("Visuals","Weapon / vehicles","Car range (m)",500,5,1000,1,function(n)F.CarRange=n end,3)
U.Toggle("Misc","Item scanner","Player equipment scanner",false,function(v)F.Scanner=v end,3,"Scanner")
U.Number("Misc","Item scanner","Scanner range (m)",500,5,5000,1,function(n)F.ScannerRange=n end,3)
U.Number("Misc","Item scanner","Scanner X",20,0,3000,1,function(n)F.ScannerX=n end,3)
U.Number("Misc","Item scanner","Scanner Y",300,0,2000,1,function(n)F.ScannerY=n end,3)
for _,r in ipairs({"Unique","Exclusive","Mythic","Legendary","Epic","Rare","Uncommon","Common","Crafted","Freebie","Unknown"})do local key=r
    U.Toggle("Misc","Rarity filters",key,true,function(v)rarityFilters[key]=v end,3,"Rarity:"..key)
end
U.Note("Misc","Item scanner","Base item rarity from the game catalog. Reads replicated guns and equipped gear only. A hidden backpack inventory is not reported as scanned.",3)
U.Note("Misc","Notifications","Hit/kill notifications require a confirmed game event. No events are fabricated from proximity or disappearing models.",1)
U.Toggle("Misc","Notifications","Mirror confirmed feed",false,function(v)
    if v and notificationSources==0 then U.Footer.Text="No confirmed hit/kill text source yet; event capture required";notificationOn=false;return false end
    notificationOn=v;return v
end,1,"Notifications")
local staffResults={};local staffQueue={};local checking=false
local staffText=label("",20,200,420,160);staffText.Font=Enum.Font.Code;staffText.TextColor3=Color3.fromRGB(255,180,70)
staffText.Visible=false;staffText.BackgroundColor3=Color3.fromRGB(13,11,23);staffText.BackgroundTransparency=.12;staffText.BorderSizePixel=1;staffText.BorderColor3=Color3.fromRGB(155,70,230)
local function enqueue(p)if not staffResults[p.UserId]then table.insert(staffQueue,p)end end
U.Toggle("Misc","Staff presence","Public staff roles",false,function(v)
    staffOn=v
    if v then for _,p in ipairs(P:GetPlayers())do enqueue(p)end end
end,2,"Staff")
U.Text("Misc","Staff presence","Additional staff user IDs, comma separated",function(s)
    manualStaff={};for id in string.gmatch(s,"%d+")do manualStaff[tonumber(id)]=true end
end,2)
U.Note("Misc","Staff presence","Uses public creator-group role names and your ID list. Does not claim to detect hidden staff or undisclosed permissions.",2)
C(P.PlayerAdded,function(p)if staffOn then enqueue(p)end end)
local staffTimer=0
C(game:GetService("RunService").Heartbeat,function(dt)
    staffTimer=staffTimer+dt;if staffTimer<1 then return end;staffTimer=0
    if staffOn and not checking and #staffQueue>0 then
        local p=table.remove(staffQueue,1);checking=true
        task.spawn(function()
            local role=""
            if game.CreatorType==Enum.CreatorType.Group then local ok,value=pcall(function()return p:GetRoleInGroup(game.CreatorId)end);if ok then role=value end end
            local lower=string.lower(role)
            staffResults[p.UserId]={Role=role,Match=string.find(lower,"moder",1,true)or string.find(lower,"admin",1,true)or string.find(lower,"owner",1,true)or string.find(lower,"developer",1,true)}
            checking=false
        end)
    end
    local list={};if staffOn then for _,p in ipairs(P:GetPlayers())do local r=staffResults[p.UserId]
        if manualStaff[p.UserId]or r and r.Match then table.insert(list,"STAFF: @"..p.Name.." "..(r and r.Role or "manual ID"))end
    end end
    staffText.Visible=staffOn and #list>0;staffText.Text=table.concat(list,"\n");staffText.Size=UDim2.fromOffset(420,12+#list*18)
end)
-- Public existing feed text only; do not infer a kill from an entity disappearing.
local function watch(x)
    if x:IsDescendantOf(D.Gui)then return end
    if x:IsA("GuiObject")and x.Name=="Hitmarker"and x.Parent and x.Parent.Name=="HitmarkerGui"then
        notificationSources=notificationSources+1
        local last=x.Visible
        C(x:GetPropertyChangedSignal("Visible"),function()
            local now=x.Visible;if now and not last then notify("HIT - game hitmarker")end;last=now
        end)
        C(x.Destroying,function()notificationSources=math.max(0,notificationSources-1)end)
        return
    end
    if not x:IsA("TextLabel")then return end
    local path=string.lower(x:GetFullName())
    if not string.find(path,"killfeed",1,true)and not string.find(path,"hitnotification",1,true)then return end
    notificationSources=notificationSources+1
    local last=x.Text
    C(x:GetPropertyChangedSignal("Text"),function()if x.Text~=""and x.Text~=last then last=x.Text;notify(x.Text)end end)
    C(x.Destroying,function()notificationSources=math.max(0,notificationSources-1)end)
end
local pg=me:FindFirstChild("PlayerGui");if pg then for _,x in ipairs(pg:GetDescendants())do watch(x)end;C(pg.DescendantAdded,watch)end
local function killCounter(x)
    if not (x:IsA("IntValue")or x:IsA("NumberValue"))or (x.Name~="Kills"and x.Name~="PlayerKills")then return end
    local previous=x.Value;notificationSources=notificationSources+1
    C(x:GetPropertyChangedSignal("Value"),function()
        local now=x.Value;if now>previous then notify("Kills counter +"..tostring(now-previous))end;previous=now
    end)
    C(x.Destroying,function()notificationSources=math.max(0,notificationSources-1)end)
end
local function watchDeath(p)
    if p==me then return end
    local wasDead=p:GetAttribute("Dead")==true
    C(p:GetAttributeChangedSignal("Dead"),function()
        local dead=p:GetAttribute("Dead")==true
        if dead and not wasDead then
            local victim=p;task.delay(.15,function()
                if stopped then return end
                local last=victim:FindFirstChild("LastDamager")
                if last and last:IsA("ObjectValue")and last.Value==me then notify("DEATH: @"..victim.Name.." | last damage: you")end
            end)
        end
        wasDead=dead
    end)
end
for _,p in ipairs(P:GetPlayers())do watchDeath(p)end
C(P.PlayerAdded,watchDeath)
for _,rootName in ipairs({"leaderstats","Stats"})do local root=me:FindFirstChild(rootName);if root then for _,x in ipairs(root:GetChildren())do killCounter(x)end end end
C(me.DescendantAdded,function(x)if x:IsA("IntValue")or x:IsA("NumberValue")then killCounter(x)end end)
return F
end
