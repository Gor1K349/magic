return function(D)
local V={};local U,M,C=D.UI,D.Make,D.Connect
local profiles={};local saved={};local elapsed=1;local stopped=false
local materialNames={"Original"};local materials={}
for _,item in ipairs(Enum.Material:GetEnumItems())do if item.Name~="Air"and item.Name~="Water"then table.insert(materialNames,item.Name);materials[item.Name]=item end end
table.sort(materialNames)
local armNames={leftarm=true,rightarm=true,leftupperarm=true,rightupperarm=true,leftlowerarm=true,rightlowerarm=true,lefthand=true,righthand=true}
local function isArm(part,limit)
    local x=part
    while x and x~=limit do if armNames[x.Name:lower():gsub("[%s_]","")]then return true end;x=x.Parent end
    return false
end
local function color(hex)local ok,v=pcall(Color3.fromHex,hex);return ok and v or Color3.new(1,1,1)end
local function restore(p,s)
    if p.Parent then
        for prop,entry in pairs(s.Properties)do if p[prop]==entry.Last then p[prop]=entry.Original end end
        for mesh,entry in pairs(s.Meshes)do if mesh.Parent and mesh.TextureId==""then mesh.TextureId=entry end end
    end
    for appearance,parent in pairs(s.Appearances)do
        if appearance.Parent==nil then if p.Parent and parent.Parent then appearance.Parent=parent else appearance:Destroy()end end
    end
    if s.Highlight then s.Highlight:Destroy()end
end
local function put(p,s,prop,value)
    local entry=s.Properties[prop]
    if not entry then entry={Original=p[prop]};s.Properties[prop]=entry
    elseif entry.Last~=nil and p[prop]~=entry.Last then entry.Original=p[prop]end
    if p[prop]~=value then p[prop]=value end;entry.Last=p[prop]
end
local function apply(p,profile)
    local s=saved[p]
    if not s then s={Properties={},Meshes={},Appearances={}};saved[p]=s end
    local tint=profile.Blue and Color3.fromRGB(0,100,255)or color(profile.Color)
    put(p,s,"Color",tint)
    local mat=profile.Blue and Enum.Material.Neon or materials[profile.Material]
    if mat then put(p,s,"Material",mat);put(p,s,"MaterialVariant","")
    elseif s.Properties.Material then local e=s.Properties.Material;if p.Material==e.Last then p.Material=e.Original end;s.Properties.Material=nil
        local variant=s.Properties.MaterialVariant;if variant and p.MaterialVariant==variant.Last then p.MaterialVariant=variant.Original end;s.Properties.MaterialVariant=nil
    end
    local alpha=s.Properties.Transparency
    if alpha and alpha.Last~=nil and p.Transparency~=alpha.Last then alpha.Original=p.Transparency end
    put(p,s,"Transparency",math.max(profile.Transparency,alpha and alpha.Original or p.Transparency))
    if p:IsA("MeshPart")then put(p,s,"TextureID","")end
    for _,x in ipairs(p:GetChildren())do
        if x:IsA("SpecialMesh")then if s.Meshes[x]==nil then s.Meshes[x]=x.TextureId elseif x.TextureId~=""then s.Meshes[x]=x.TextureId end;x.TextureId=""
        elseif x:IsA("SurfaceAppearance")then s.Appearances[x]=p;x.Parent=nil end
    end
    local baseAlpha=s.Properties.Transparency and s.Properties.Transparency.Original or p.Transparency
    if profile.Outline and baseAlpha<1 and p.LocalTransparencyModifier<1 then
        if not s.Highlight then s.Highlight=M("Highlight",D.Gui,{Name="ChamsOutline",Adornee=p,FillTransparency=1,DepthMode=Enum.HighlightDepthMode.Occluded})end
        s.Highlight.OutlineColor=color(profile.OutlineColor);s.Highlight.OutlineTransparency=0
    elseif s.Highlight then s.Highlight:Destroy();s.Highlight=nil end
end
function V.Update(dt)
    if stopped then return end
    elapsed=elapsed+(dt or .1);if elapsed<.1 then return end;elapsed=0
    local wanted={};local cam=workspace.CurrentCamera;local body=D.LocalBody()
    local function collect(root,kind)
        if not root then return end
        for _,p in ipairs(root:GetDescendants())do if p:IsA("BasePart")and (p.Transparency<1 or saved[p])then
            local arm=isArm(p,root);local profile
            if arm and profiles.Arms.Enabled then profile=profiles.Arms
            elseif kind=="Self"and profiles.Self.Enabled then profile=profiles.Self
            elseif kind=="Weapon"and not arm and profiles.Weapon.Enabled then profile=profiles.Weapon end
            if profile then wanted[p]=profile end
        end end
    end
    collect(body,"Self")
    collect(cam and cam:FindFirstChild("CurrentWeapon"),"Weapon")
    collect(body and body:FindFirstChild("CurrentWeapon"),"Weapon")
    for p,s in pairs(saved)do if not p.Parent or not wanted[p]then restore(p,s);saved[p]=nil end end
    for p,profile in pairs(wanted)do apply(p,profile)end
end
function V.Export()
    local out={};for name,p in pairs(profiles)do out[name]=table.clone(p)end;return out
end
function V.Import(data)
    if type(data)~="table"then return end
    for name,p in pairs(profiles)do local row=data[name]
        if type(row)=="table"then
            for _,key in ipairs({"Enabled","Blue","Outline"})do if type(row[key])=="boolean"then p[key]=row[key]end end
            for _,key in ipairs({"Color","OutlineColor"})do if type(row[key])=="string"and row[key]:match("^#%x%x%x%x%x%x$")then p[key]=row[key]end end
            if type(row.Transparency)=="number"and row.Transparency==row.Transparency then p.Transparency=math.clamp(row.Transparency,0,1)end
            if row.Material=="Original"or materials[row.Material]then p.Material=row.Material end
        end
        for field,suffix in pairs({Enabled="Enabled",Color="Color",Material="Material",Transparency="Transparency",Outline="Outline",OutlineColor="OutlineColor",Blue="Blue"})do
            local control=U.Controls and U.Controls["Chams"..name..suffix]
            if control and control.Set then control.Set(p[field])end
        end
    end
    elapsed=1
end
function V.Inspect()
    local parts,outlines=0,0;for _,s in pairs(saved)do parts=parts+1;if s.Highlight then outlines=outlines+1 end end
    local cam=workspace.CurrentCamera
    return {Parts=parts,Outlines=outlines,SelfResolved=D.LocalBody()~=nil,WeaponAvailable=cam and cam:FindFirstChild("CurrentWeapon")~=nil}
end
function V.Cleanup()stopped=true;for p,s in pairs(saved)do restore(p,s)end;table.clear(saved)end
for index,name in ipairs({"Self","Weapon","Arms"})do
    local key=name;local p={Enabled=false,Color="#50DCF5",Material="SmoothPlastic",Transparency=0,Outline=false,OutlineColor="#0055FF",Blue=false};profiles[key]=p
    local group=key.." Chams";local prefix="Chams"..key
    U.Toggle("Visuals",group,"Enable "..key:lower().." chams",false,function(v)p.Enabled=v;elapsed=1 end,index,prefix.."Enabled")
    U.Color("Visuals",group,"Color / palette",p.Color,function(c)p.Color="#"..c:ToHex();elapsed=1 end,index,prefix.."Color")
    U.Choice("Visuals",group,"Material",materialNames,p.Material,function(v)p.Material=v;elapsed=1 end,index,prefix.."Material")
    U.Number("Visuals",group,"Transparency",0,0,1,.01,function(v)p.Transparency=v;elapsed=1 end,index,prefix.."Transparency")
    U.Toggle("Visuals",group,"Outline",false,function(v)p.Outline=v;elapsed=1 end,index,prefix.."Outline")
    U.Color("Visuals",group,"Outline color",p.OutlineColor,function(c)p.OutlineColor="#"..c:ToHex();elapsed=1 end,index,prefix.."OutlineColor")
    U.Toggle("Visuals",group,"Blue material preset",false,function(v)p.Blue=v;elapsed=1 end,index,prefix.."Blue")
    local function preset(material)
        V.Import({[key]={Enabled=true,Blue=false,Material=material,Transparency=.45,Outline=true,OutlineColor="#101018"}})
    end
    U.Action("Visuals",group,"Glass + dark outline",function()preset("Glass")end,index,prefix.."GlassPreset")
    U.Action("Visuals",group,"ForceField + dark outline",function()preset("ForceField")end,index,prefix.."ForceFieldPreset")
end
U.Note("Visuals","Arms Chams","Arm settings override self settings on arms, including first-person Skin meshes. Camera hiding is preserved. Switching camera or respawning rebuilds the affected set.",3)
C(workspace:GetPropertyChangedSignal("CurrentCamera"),function()elapsed=1 end)
return V
end
