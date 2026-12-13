-- Observe the game's active tracer models/bones; never manufacture a shot from a mouse click.
return function(D)
local X={BulletTrails=false,TrailColor="#2080FF",TrailWidth=.12,TrailLife=.35,TrailAlpha=.1,TrailBrightness=3,TrailRange=1000,TrailLimit=64,HideRadiation=false}
local M,C,U=D.Make,D.Connect,D.UI
local active,anchors,suppressed={},{},{};local stopped=false;local observed=0;local elapsed=0;local radNote
local function tint()return Color3.fromHex(X.TrailColor)end
local function retire(model)
    local row=active[model];if not row then return end;active[model]=nil
    if row.Connection then row.Connection:Disconnect()end
    row.Trail.Enabled=false;game:GetService("Debris"):AddItem(row.Anchor,X.TrailLife+.1)
end
local function candidate(model)
    if stopped or not X.BulletTrails or model.Parent~=workspace or not model:IsA("Model")or not model:FindFirstChild("TracerController")or not model.PrimaryPart then return end
    if active[model]then return end
    local count=0;for _ in pairs(active)do count=count+1 end;if count>=X.TrailLimit then return end
    local root=model.PrimaryPart;local bone=root:FindFirstChild("Root")
    local frame=bone and bone:IsA("Bone")and bone.TransformedWorldCFrame or root.CFrame
    local cam=workspace.CurrentCamera;if not cam or (frame.Position-cam.CFrame.Position).Magnitude/D.Units()>X.TrailRange then return end
    local anchor=M("Part",workspace,{Name="ZeroBulletTrail",Size=Vector3.new(.05,.05,.05),Transparency=1,Anchored=true,CanCollide=false,CanTouch=false,CanQuery=false,CFrame=frame})
    local a=M("Attachment",anchor,{Position=Vector3.new(-X.TrailWidth*.5,0,0)})
    local b=M("Attachment",anchor,{Position=Vector3.new(X.TrailWidth*.5,0,0)})
    local trail=M("Trail",anchor,{Name="ObservedBulletTrail",Attachment0=a,Attachment1=b,FaceCamera=true,Color=ColorSequence.new(tint()),Lifetime=X.TrailLife,MinLength=.01,LightEmission=1,Brightness=X.TrailBrightness,Transparency=NumberSequence.new(X.TrailAlpha)})
    local row={Anchor=anchor,Root=root,Bone=bone,Trail=trail,A=a,B=b,Last=frame.Position};active[model]=row;anchors[anchor]=true;observed=observed+1
    row.Connection=model:GetPropertyChangedSignal("Parent"):Connect(function()if model.Parent~=workspace then retire(model)end end)
end
local function radiationName(x)
    local node=x
    for _=1,6 do if not node then break end
        local name=node.Name:lower();if name:find("radiat",1,true)or name:find("irradi",1,true)or name:find("geiger",1,true)then return true end
        for _,key in ipairs({"EffectType","EffectName","StatusEffect"})do local a=node:GetAttribute(key);if type(a)=="string"then a=a:lower();if a:find("radiat",1,true)or a:find("irradi",1,true)then return true end end end
        node=node.Parent
    end
    return false
end
local function suppress(x)
    if not X.HideRadiation or not radiationName(x)then return end
    local prop,value
    if x:IsA("PostEffect")or x:IsA("ParticleEmitter")or x:IsA("Beam")or x:IsA("Trail")then prop="Enabled";value=false
    elseif x:IsA("Sound")then prop="Volume";value=0
    elseif x:IsA("GuiObject")then local cam=workspace.CurrentCamera
        if cam and x.AbsoluteSize.X*x.AbsoluteSize.Y>=cam.ViewportSize.X*cam.ViewportSize.Y*.15 then prop="Visible";value=false end
    end
    if not prop then return end
    local entry=suppressed[x]
    if not entry then entry={Property=prop,Original=x[prop],Value=value};suppressed[x]=entry
    elseif x[prop]~=entry.Value then entry.Original=x[prop]end
    if x[prop]~=value then x[prop]=value end
end
local function restoreRadiation()
    for x,row in pairs(suppressed)do if x.Parent and x[row.Property]==row.Value then x[row.Property]=row.Original end end;table.clear(suppressed)
end
local function scanRadiation()
    local roots={game:GetService("Lighting"),game.Players.LocalPlayer.PlayerGui,workspace.CurrentCamera}
    for _,root in ipairs(roots)do if root then for _,x in ipairs(root:GetDescendants())do suppress(x)end end end
end
function X.Update(dt)
    if stopped then return end
    -- Cached tracer models can stay parented to Workspace between allocations.
    -- Recheck their animated bone after the game's simulation has positioned it.
    if X.BulletTrails then for _,model in ipairs(workspace:GetChildren())do candidate(model)end end
    for model,row in pairs(active)do
        if not X.BulletTrails or model.Parent~=workspace or not row.Root.Parent then retire(model)
        else
            local frame=row.Bone and row.Bone.Parent and row.Bone:IsA("Bone")and row.Bone.TransformedWorldCFrame or row.Root.CFrame
            if (frame.Position-row.Last).Magnitude>512 then row.Trail:Clear()end
            row.Anchor.CFrame=frame;row.Last=frame.Position
            row.A.Position=Vector3.new(-X.TrailWidth*.5,0,0);row.B.Position=Vector3.new(X.TrailWidth*.5,0,0)
            row.Trail.Color=ColorSequence.new(tint());row.Trail.Lifetime=X.TrailLife;row.Trail.Brightness=X.TrailBrightness;row.Trail.Transparency=NumberSequence.new(X.TrailAlpha)
        end
    end
    for anchor in pairs(anchors)do if not anchor.Parent then anchors[anchor]=nil end end
    elapsed=elapsed+dt;if elapsed>=.2 then elapsed=0
        if X.HideRadiation then
            for x,row in pairs(suppressed)do if not x.Parent then suppressed[x]=nil else suppress(x)end end
        elseif next(suppressed)then restoreRadiation()end
        if radNote then local count=0;for _ in pairs(suppressed)do count=count+1 end;radNote.Text=X.HideRadiation and (count>0 and "Radiation visual objects suppressed: "..count or "No radiation visual matched in this location")or "Radiation visual filter OFF"end
    end
end
function X.Export()
    local out={};for k,v in pairs(X)do if type(v)=="boolean"or type(v)=="string"or type(v)=="number"then out[k]=v end end;return out
end
function X.Import(data)
    if type(data)~="table"then return end
    for _,key in ipairs({"BulletTrails","HideRadiation"})do if type(data[key])=="boolean"then X[key]=data[key]end end
    if type(data.TrailColor)=="string"and data.TrailColor:match("^#%x%x%x%x%x%x$")then X.TrailColor=data.TrailColor end
    for key,bounds in pairs({TrailWidth={.02,1},TrailLife={.05,3},TrailAlpha={0,1},TrailBrightness={0,10},TrailRange={10,5000},TrailLimit={8,256}})do local v=data[key];if type(v)=="number"and v==v then X[key]=math.clamp(v,bounds[1],bounds[2])end end
    X.TrailLimit=math.floor(X.TrailLimit)
    if X.HideRadiation then scanRadiation()else restoreRadiation()end
end
function X.Inspect()
    local live,rad=0,0;for _ in pairs(active)do live=live+1 end;for _ in pairs(suppressed)do rad=rad+1 end
    return {ObservedBulletModels=observed,ActiveTrails=live,RadiationVisuals=rad,Source="Active TracerController model / Root bone"}
end
function X.Cleanup()
    stopped=true;for _,row in pairs(active)do if row.Connection then row.Connection:Disconnect()end end;table.clear(active)
    for anchor in pairs(anchors)do anchor:Destroy()end;table.clear(anchors);restoreRadiation()
end
C(workspace.ChildAdded,function(x)task.defer(function()if not stopped then candidate(x)end end)end)
C(workspace.DescendantAdded,function(x)if X.HideRadiation then suppress(x)end end)
C(game.Players.LocalPlayer.PlayerGui.DescendantAdded,function(x)if X.HideRadiation then task.defer(function()if not stopped then suppress(x)end end)end end)
C(game:GetService("Lighting").DescendantAdded,function(x)if X.HideRadiation then suppress(x)end end)
U.Toggle("Visuals","Bullet tracers","Flying bullet trails",false,function(v)X.BulletTrails=v;if v then for _,x in ipairs(workspace:GetChildren())do candidate(x)end end end,3,"BulletTrails")
U.Color("Visuals","Bullet tracers","Trail color",X.TrailColor,function(c)X.TrailColor="#"..c:ToHex()end,3,"BulletTrailColor")
U.Number("Visuals","Bullet tracers","Width (studs)",X.TrailWidth,.02,1,.01,function(v)X.TrailWidth=v end,3,"BulletTrailWidth")
U.Number("Visuals","Bullet tracers","Lifetime (seconds)",X.TrailLife,.05,3,.05,function(v)X.TrailLife=v end,3,"BulletTrailLife")
U.Number("Visuals","Bullet tracers","Transparency",X.TrailAlpha,0,1,.01,function(v)X.TrailAlpha=v end,3,"BulletTrailAlpha")
U.Number("Visuals","Bullet tracers","Brightness",X.TrailBrightness,0,10,.1,function(v)X.TrailBrightness=v end,3,"BulletTrailBrightness")
U.Number("Visuals","Bullet tracers","Range (m)",X.TrailRange,10,5000,10,function(v)X.TrailRange=v end,3,"BulletTrailRange")
U.Note("Visuals","Bullet tracers","Follows the game's flying tracer object, including its animated Root bone. Shots without a streamed tracer object cannot be shown. No click-based fake trajectory is generated.",3)
U.Toggle("World","Radiation visuals","Hide radiation visuals",false,function(v)X.HideRadiation=v;if v then scanRadiation()else restoreRadiation()end end,2,"HideRadiation")
radNote=U.Note("World","Radiation visuals","Radiation visual filter OFF",2)
U.Note("World","Radiation visuals","Filters matched radiation/irradiation overlays, post effects, particles and Geiger audio. Irradiation health drain and the status HUD are unchanged. Enter the zone to verify the matched count.",2)
return X
end
