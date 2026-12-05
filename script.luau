-- zero JJS Builder 0.1.1 | generated from src/ | JJS place 9391468976/3695
local makeLogicProfile=(function()
-- zero physical-logic engine 0.1.0; contracts from JJS place 9391468976/3695.
-- Dependency injection keeps the importer testable without executing the game.
return function(D)
    local E = {}
    local PROFILE = {PlaceId=9391468976, PlaceVersion=3695, Format="ZeroPhysicalLogicV1"}
    E.Profile = PROFILE
    local common = {I=true, O=true}
    local map = {
        Not={}, Touch={}, And={DMG="Damage"}, XOR={DMG="Damage"},
        Prompt={MoveNameFt="MoveNameFt", DMG="Damage"},
        Relay={DMG="Damage",Time="Delay",CD="Cooldown",Des="Destination"},
        Timer={Time="Delay"}, Light={Flip="Flip"}, Damage={DMG="Damage",Flip="Flip"},
        Sound={Time="Delay",CD="Cooldown",DMG="Damage"}, Boost={Boost="Boost"},
        Moveset={MoveName="MoveName",CD="Cooldown",Key="Key",Flip="Flip",MoveNameFt="MoveNameFt",ToolTip="ToolTip",Dict="Dict"},
        Special={MoveNameFt="MoveNameFt",CD="Cooldown",Dict="Dict"},
        Awakening={MoveNameFt="MoveNameFt",CD="Cooldown",OutfitDelay="OutfitDelay",Dict="Dict"},
        Character={MoveNameFt="MoveNameFt",MoveName="MoveName",IMG="Image",Flip="Flip",Dict="Dict"},
        MovesetClear={}, Teleport={Des="Destination"}, Image={IMG="Image",Flip="Flip"},
        Texture={IMG="Image",DMG="Damage",Time="Delay",Flip="Flip"}, Scale={DMG="Damage"},
        Jeep={MoveName="MoveName",DMG="Damage"}, Horse={MoveName="MoveName",DMG="Damage"},
        Team={MoveNameFt="MoveNameFt"}, Item={MoveName="MoveName",CD="Cooldown",Flip="Flip",Flip2="Flip2"},
        Move={Time="Delay",CD="Cooldown",Des="Destination"}, Fun={MoveName="MoveName",Flip="Flip"},
        Camera={Des="Destination"},
        Dummy={Shirt="Shirt",Pants="Pants",DMG="Damage",MoveNameFt="MoveNameFt",Flip="Flip",Flip2="Flip2"},
        NPC={Shirt="Shirt",Pants="Pants",DMG="Damage",MoveNameFt="MoveNameFt",Flip="Flip",Flip2="Flip2",Flip3="Flip3",MoveName="MoveName"},
        Speed={DMG="Damage",CD="Cooldown",Time="Delay"}, Connect={MoveName="MoveName",DMG="Damage"},
        Accessory={Acc="Acc"}, Mesh={IMG="Image",Mesh="Mesh",DMG="Damage"}, Water={},
        PointLight={CD="Cooldown",Time="Delay",Flip="Flip"},
        SpotLight={CD="Cooldown",Time="Delay",DMG="Damage",Flip="Flip"},
        SurfaceLight={CD="Cooldown",Time="Delay",DMG="Damage",Flip="Flip"},
    }
    E.Mappings=map
    -- Trig is present on NPCs in the snapshot; no editor setter was observed.
    -- Keep it in the save/report, never invent a remote command for it.
    local capturedOnly={NPC={Trig=true}}
    local colors={Mesh=true,Team=true,Move=true,PointLight=true,SpotLight=true,SurfaceLight=true}
    local function finite(v) return type(v)=="number" and v==v and math.abs(v)<math.huge end
    local function vector(v,n)
        assert(type(v)=="table" and #v==n,"Invalid vector length")
        for i=1,n do assert(finite(v[i]),"Non-finite component") end
    end
    local function same(a,b,seen)
        if type(a)=="number" and type(b)=="number" then return math.abs(a-b)<=1e-4*math.max(1,math.abs(a),math.abs(b)) end
        if type(a)~=type(b) then return false end
        if type(a)~="table" then return a==b end
        seen=seen or {}; if seen[a]==b then return true end; seen[a]=b
        for k,v in pairs(a) do if not same(v,b[k],seen) then return false end end
        for k in pairs(b) do if a[k]==nil then return false end end
        return true
    end
    E.Equal=same
    function E.Validate(bundle)
        assert(type(bundle)=="table" and bundle.Format==PROFILE.Format,"No physical logic bundle")
        assert(bundle.Source and bundle.Source.PlaceId==PROFILE.PlaceId,"Wrong source place")
        assert(bundle.Source.PlaceVersion==PROFILE.PlaceVersion,"Source game build differs")
        assert(type(bundle.Blocks)=="table" and #bundle.Blocks<=10000,"Invalid logic count")
        local notes={}
        for i,b in ipairs(bundle.Blocks) do
            local label="Block "..i.." ("..tostring(b.Name)..")"
            assert(map[b.Name],label..": no measured editor mapping")
            assert(b.ClassName=="Part",label..": unsupported root class")
            vector(b.WorldCFrame,12); vector(b.Size,3)
            for _,v in ipairs(b.Size) do assert(v>0,label..": non-positive size") end
            assert(type(b.Attributes)=="table",label..": missing attributes")
            for k,v in pairs(b.Attributes) do
                if common[k] then
                    assert(type(v)=="string",label..": channel must remain a string")
                elseif capturedOnly[b.Name] and capturedOnly[b.Name][k] then
                    notes[#notes+1]={Block=i,Name=b.Name,Attribute=k,Reason="Captured; no editor setter observed"}
                else
                    assert(map[b.Name][k],label..": unknown attribute "..k)
                    if k=="Dict" then
                        assert(type(v)=="string" and type(D.decode(v))=="table",label..": invalid Dict JSON")
                    elseif k=="Des" then
                        assert(type(v)=="table" and v.type=="CFrame",label..": invalid destination")
                        vector(v.values,12)
                    elseif k=="Boost" then
                        assert(type(v)=="table" and v.type=="Vector3",label..": invalid boost")
                        vector(v.values,3)
                    elseif string.sub(k,1,4)=="Flip" then
                        assert(type(v)=="boolean",label..": invalid boolean")
                    else
                        assert(type(v)=="string" or finite(v),label..": invalid scalar "..k)
                    end
                end
            end
            if b.Name=="Sound" then
                assert(type(b.Sound)=="table" and type(b.Sound.SoundId)=="string",label..": missing child sound settings")
                assert(finite(b.Sound.Volume) and finite(b.Sound.RollOffMaxDistance) and type(b.Sound.Looped)=="boolean",label..": invalid sound")
            end
            if b.Destination then vector(b.Destination,12) end
            if b.Color then vector(b.Color,3) end
        end
        return notes
    end
    local order={"MoveName","MoveNameFt","IMG","Mesh","Acc","Shirt","Pants","CD","Time","DMG","Key","ToolTip","OutfitDelay","Boost","Flip","Flip2","Flip3","Des","Dict"}
    function E.Plan(b,transform)
        local commands={}
        for _,k in ipairs(order) do
            local v=b.Attributes[k]
            if v~=nil and map[b.Name][k] then
                local payload=v
                if k=="Dict" then payload=D.compress(v)
                elseif k=="Des" then payload=transform*D.cf(v.values)
                elseif k=="Boost" then payload=D.vec(v.values)
                elseif type(v)=="number" then payload=tostring(v) end
                commands[#commands+1]={Command=map[b.Name][k],Value=payload,Attribute=k,Expected=v}
            end
        end
        if b.Destination and b.Attributes.Des==nil then
            commands[#commands+1]={Command="Destination",Value=transform*D.cf(b.Destination),Destination=true}
        end
        if b.Sound then
            for _,p in ipairs({{"SoundId","SoundId"},{"Volume","SoundVol"},{"RollOffMaxDistance","SoundRange"},{"Looped","SoundLoop"}}) do
                local v=b.Sound[p[1]]
                if p[1]=="SoundId" then v=string.gsub(v,"^rbxassetid://","") end
                if type(v)=="number" then v=tostring(v) end
                commands[#commands+1]={Command=p[2],Value=v,SoundProperty=p[1],Expected=b.Sound[p[1]]}
            end
        end
        return commands
    end
    return E
end


end)()
local makeCreateQueue=(function()
-- Bounded creation window; correlation uses new instances and measured positions.
-- No automatic Create retries: a late acknowledgment must never create a duplicate.
return function(D)
    return function(requests)
        local pending,arrivals,seen,result={},{},{},{}
        local nextIndex,done=1,0
        local close=D.subscribe(function(part)
            if not seen[part]then seen[part]=true;arrivals[#arrivals+1]=part end
        end)
        local ok,err=pcall(function()
            while done<#requests do
                D.gate()
                -- Match only instances observed after the listeners were installed.
                for a=#arrivals,1,-1 do
                    local part=arrivals[a]
                    local matches={}
                    for _,p in ipairs(pending)do if D.matches(part,p.Request)then matches[#matches+1]=p end end
                    assert(#matches<=1,"Ambiguous creation ownership; transfer stopped")
                    if #matches==1 then
                        local p=matches[1]
                        assert(not result[p.Index],"Duplicate creation acknowledgment")
                        result[p.Index]=part;D.owned(part)
                        for k,v in ipairs(pending)do if v==p then table.remove(pending,k);break end end
                        table.remove(arrivals,a);done=done+1
                        D.progress(done,#requests)
                    end
                end
                while nextIndex<=#requests and #pending<D.window()do
                    D.gate()
                    local r=requests[nextIndex]
                    local collision=false
                    for _,p in ipairs(pending)do
                        if D.overlaps(r,p.Request)then collision=true;break end
                    end
                    if collision then break end
                    local entry={Index=nextIndex,Request=r,SentAt=D.clock()}
                    pending[#pending+1]=entry
                    D.create(r);nextIndex=nextIndex+1
                end
                for _,p in ipairs(pending)do
                    assert(D.clock()-p.SentAt<D.timeout(),"Create timeout at item "..p.Index.." ("..p.Request.Name.."); no retry sent")
                end
                if done<#requests then D.sleep()end
            end
        end)
        close()
        if not ok then
            D.unacknowledged(pending)
            error(err)
        end
        return result
    end
end


end)()
local makeTransfer=(function()
-- Pure transfer engine. Roblox acquisition, networking and UI live in Runtime.
return function(D,Logic)
    local T={}
    local function finite(v)return type(v)=="number" and v==v and math.abs(v)<math.huge end
    local function tuple(v,n)
        assert(type(v)=="table" and #v==n,"Invalid vector length")
        for i=1,n do assert(finite(v[i]),"Invalid vector component")end
    end
    function T.Validate(data)
        assert(type(data)=="table" and type(data.Parts)=="table","Missing Parts")
        assert(#data.Parts<=20000,"Geometry count exceeds configured limit")
        assert(data.UseWorldCoordinates==true,"Only world-coordinate .autov2 files are supported")
        for i,p in ipairs(data.Parts)do
            local label="Part "..i
            assert((p.ClassName=="Part" or p.ClassName=="SpawnLocation") and (p.Shape==nil or p.Shape=="Block"),label..": no measured Create contract for this class/shape")
            tuple(p.CFrame,12);tuple(p.Size,3);tuple(p.Color,3)
            for _,x in ipairs(p.Size)do assert(x>0,label..": non-positive size")end
            for _,x in ipairs(p.Color)do assert(x>=0 and x<=1,label..": invalid color")end
            assert(type(p.Material)=="string" and D.materialExists(p.Material),label..": invalid material")
            assert(finite(p.Transparency) and p.Transparency>=0 and p.Transparency<=1,label..": invalid transparency")
            assert((p.Reflectance or 0)==0,label..": no observed setter for Reflectance")
            assert(type(p.CanCollide)=="boolean",label..": invalid collision flag")
            for _,key in ipairs({"CastShadow","Breakable","Neutral"})do
                assert(p[key]==nil or type(p[key])=="boolean",label..": invalid "..key)
            end
        end
        for _,d in ipairs(data.Decals or {})do
            assert(type(d.PartIndex)=="number" and d.PartIndex%1==0 and data.Parts[d.PartIndex],"Invalid decal parent")
            -- The measured Spawn Create reproduces its default decal. There is
            -- no captured arbitrary-decal setter; fail before mutating anything.
            assert(data.Parts[d.PartIndex].ClassName=="SpawnLocation" and d.Texture=="rbxasset://textures/SpawnLocation.png" and d.Face=="Top" and (d.Transparency or 0)==0,"No measured server contract for this decal")
            if d.Color3 then tuple(d.Color3,3);assert(Logic.Equal(d.Color3,{1,1,1}),"Non-default spawn decal color")end
        end
        if data.LogicBlocks then Logic.Validate(data.LogicBlocks)end
        return true
    end
    local function groups(list,key)
        local result,index={},{}
        for _,entry in ipairs(list)do
            local k=key(entry)
            local group=index[k]
            if not group then group={};result[#result+1]=group;index[k]=group end
            group[#group+1]=entry
        end
        return result
    end
    local function chunks(list)
        local result={}
        local size=D.batchSize()
        for i=1,#list,size do
            local chunk={}
            for j=i,math.min(i+size-1,#list)do chunk[#chunk+1]=list[j]end
            result[#result+1]=chunk
        end
        return result
    end
    local function selection(entries)
        local result={}
        for _,e in ipairs(entries)do result[#result+1]=e.Part end
        return result
    end
    local function command(label,args,predicate)
        D.gate();D.apply(label,args,predicate)
    end
    local function move(entries)
        for _,chunk in ipairs(chunks(entries))do
            local payload={}
            for _,e in ipairs(chunk)do payload[#payload+1]={e.Part,e.CFrame,D.vec(e.Size)}end
            command("Move",{n=2,"Move",payload},function()
                for _,e in ipairs(chunk)do if not D.poseMatches(e.Part,e.CFrame,e.Size)then return false end end
                return true
            end)
        end
    end
    local function property(entries,label,value,read,expected)
        for _,chunk in ipairs(chunks(entries))do
            local args={n=3,label,selection(chunk),value}
            if label=="Collide"then args={n=4,"Collide",selection(chunk),expected=="CastShadow" and true or nil,value}end
            command(label,args,function()
                for _,e in ipairs(chunk)do if not Logic.Equal(read(e.Part),value)then return false end end
                return true
            end)
        end
    end
    function T.Build(data,transform,copyLogic)
        T.Validate(data)
        local bundle=copyLogic and data.LogicBlocks or nil
        -- Validate/encode every Dict before the first Create.
        local plans={}
        if bundle then for i,b in ipairs(bundle.Blocks)do D.gate();plans[i]=Logic.Plan(b,transform)end end
        local requests={}
        for i,p in ipairs(data.Parts)do requests[i]={Kind="geometry",Name=p.ClassName=="SpawnLocation" and "Spawn" or "Part",ClassName=p.ClassName,CFrame=transform*D.cf(p.CFrame),Size=p.Size,Record=p}end
        D.progress("Создание геометрии",0,#requests)
        local geometry=D.createMany(requests)
        local entries={}
        for i,r in ipairs(requests)do entries[i]={Part=geometry[i],CFrame=r.CFrame,Size=r.Size,Record=r.Record}end
        move(entries)
        local specs={
            {"Color",function(p)return D.color(p.Color)end,function(p)return D.pack(p.Color).values end,function(p)return p.Color end},
            {"Material",function(p)return p.Material end,function(p)return p.Material.Name end,function(p)return p.Material end},
            {"Transparency",function(p)return tostring(p.Transparency)end,function(p)return p.Transparency end,function(p)return p.Transparency end},
            {"Collide",function(p)return p.CanCollide end,function(p)return p.CanCollide end,function(p)return p.CanCollide end},
        }
        for _,spec in ipairs(specs)do
            local grouped=groups(entries,function(e)return D.encode(spec[4](e.Record))end)
            for _,group in ipairs(grouped)do
                for _,chunk in ipairs(chunks(group))do
                    local record=chunk[1].Record
                    local payload=spec[2](record)
                    local args={n=3,spec[1],selection(chunk),payload}
                    if spec[1]=="Collide"then args={n=4,"Collide",selection(chunk),nil,payload}end
                    command(spec[1],args,function()
                        for _,e in ipairs(chunk)do if not Logic.Equal(spec[3](e.Part),spec[4](e.Record))then return false end end
                        return true
                    end)
                end
            end
        end
        for _,key in ipairs({"Breakable","CastShadow","Neutral"})do
            local subset={}
            for _,e in ipairs(entries)do if e.Record[key]~=nil then subset[#subset+1]=e end end
            for _,group in ipairs(groups(subset,function(e)return tostring(e.Record[key])end))do
                property(group,key=="CastShadow" and "Collide" or key,group[1].Record[key],function(p)
                    if key=="Breakable"then return D.isBreakable(p)end
                    return p[key]
                end,key)
            end
        end
        for _,d in ipairs(data.Decals or {})do
            assert(D.await(function()return D.decalMatches(geometry[d.PartIndex],d)end),"Spawn decal differs from the save")
        end
        local logicParts={}
        local settingsTotal,settingsApplied=0,0
        if bundle then
            local logicRequests={}
            for i,b in ipairs(bundle.Blocks)do logicRequests[i]={Kind="logic",Name=b.Name,ClassName=b.ClassName,CFrame=transform*D.cf(b.WorldCFrame),Size=b.Size}end
            D.progress("Создание logic blocks",0,#logicRequests)
            logicParts=D.createMany(logicRequests)
            local le={}
            for i,b in ipairs(bundle.Blocks)do le[i]={Part=logicParts[i],CFrame=logicRequests[i].CFrame,Size=b.Size,Record=b}end
            for _,chunk in ipairs(chunks(le))do
                command("Disconnect inputs",{n=4,"Inputs",selection(chunk),"",""},function()
                    for _,e in ipairs(chunk)do if (e.Part:GetAttribute("I")or"")~="" or (e.Part:GetAttribute("O")or"")~=""then return false end end
                    return true
                end)
            end
            move(le)
            local colorTypes={Mesh=true,Team=true,Move=true,PointLight=true,SpotLight=true,SurfaceLight=true}
            local colored={}
            for _,e in ipairs(le)do if colorTypes[e.Record.Name] and e.Record.Color then colored[#colored+1]=e end end
            for _,group in ipairs(groups(colored,function(e)return D.encode(e.Record.Color)end))do
                for _,chunk in ipairs(chunks(group))do
                    local values=chunk[1].Record.Color
                    command("Logic color",{n=3,"Color",selection(chunk),D.color(values)},function()
                        for _,e in ipairs(chunk)do if not Logic.Equal(D.pack(e.Part.Color).values,values)then return false end end
                        return true
                    end)
                end
            end
            local max=0
            for _,plan in ipairs(plans)do max=math.max(max,#plan);settingsTotal=settingsTotal+#plan end
            D.progress("Заполнение ID и настроек logic blocks",0,settingsTotal)
            for wave=1,max do
                local items={}
                for i,plan in ipairs(plans)do if plan[wave]then items[#items+1]={Part=logicParts[i],Plan=plan[wave],Index=i,Name=bundle.Blocks[i].Name}end end
                local grouped=groups(items,function(e)
                    -- Dict is single-selection in the measured native editor.
                    if e.Plan.Command=="Dict"then return "Dict:"..e.Index end
                    -- Native Handle hides the property editor for mixed types.
                    return e.Name..":"..e.Plan.Command..":"..D.valueKey(e.Plan.Value)
                end)
                for _,group in ipairs(grouped)do
                    for _,chunk in ipairs(chunks(group))do
                        local p=chunk[1].Plan
                        D.progress("Заполнение ID и настроек: "..p.Command,settingsApplied,settingsTotal)
                        command("LogicProp "..p.Command,{n=4,"LogicProp",selection(chunk),p.Command,p.Value},function()
                            for _,e in ipairs(chunk)do if not D.logicMatches(e.Part,e.Plan,Logic)then return false end end
                            return true
                        end)
                        settingsApplied=settingsApplied+#chunk
                        D.progress("Заполнение ID и настроек: "..p.Command,settingsApplied,settingsTotal)
                    end
                end
            end
            local channelsApplied=0
            D.progress("Подключение каналов",0,#le)
            for _,group in ipairs(groups(le,function(e)return D.encode({e.Record.Attributes.I or "",e.Record.Attributes.O or ""})end))do
                for _,chunk in ipairs(chunks(group))do
                    local attrs=chunk[1].Record.Attributes
                    local input,output=attrs.I or "",attrs.O or ""
                    command("Inputs",{n=4,"Inputs",selection(chunk),input,output},function()
                        for _,e in ipairs(chunk)do if (e.Part:GetAttribute("I")or"")~=input or (e.Part:GetAttribute("O")or"")~=output then return false end end
                        return true
                    end)
                    channelsApplied=channelsApplied+#chunk
                    D.progress("Подключение каналов",channelsApplied,#le)
                end
            end
            D.verifyReferences(bundle,logicParts)
        end
        -- Final readback catches later changes as well as command acknowledgments.
        -- A later edit is a conflict to review, not a reason to delete the map.
        local changes={}
        local function changed(kind,index,name,property)
            changes[#changes+1]={Kind=kind,Index=index,Name=name,Property=property}
        end
        D.progress("Финальная проверка свойств",0,#entries+#logicParts)
        for i,e in ipairs(entries)do
            D.gate()
            if not D.poseMatches(e.Part,e.CFrame,e.Size)then changed("geometry",i,e.Record.ClassName,"CFrame/Size")end
            for _,spec in ipairs(specs)do if not Logic.Equal(spec[3](e.Part),spec[4](e.Record))then changed("geometry",i,e.Record.ClassName,spec[1])end end
            for _,key in ipairs({"Breakable","CastShadow","Neutral"})do
                if e.Record[key]~=nil then
                    local actual
                    if key=="Breakable"then actual=D.isBreakable(e.Part)else actual=e.Part[key]end
                    if actual~=e.Record[key]then changed("geometry",i,e.Record.ClassName,key)end
                end
            end
        end
        if bundle then
            for i,b in ipairs(bundle.Blocks)do
                D.gate();local part=logicParts[i]
                if not D.poseMatches(part,transform*D.cf(b.WorldCFrame),b.Size)then changed("logic",i,b.Name,"CFrame/Size")end
                for _,p in ipairs(plans[i])do if not D.logicMatches(part,p,Logic)then changed("logic",i,b.Name,p.Command)end end
                if (part:GetAttribute("I")or"")~=(b.Attributes.I or"")or(part:GetAttribute("O")or"")~=(b.Attributes.O or"")then changed("logic",i,b.Name,"Inputs")end
            end
        end
        D.progress("Финальная проверка свойств",#entries+#logicParts,#entries+#logicParts)
        return {Parts=#geometry,LogicBlocks=#logicParts,SettingsVerified=settingsApplied,SettingsExpected=settingsTotal,CapturedOnly=bundle and Logic.Validate(bundle)or{},Success=#changes==0,CompletedWithChanges=#changes>0,Changes=changes}
    end
    return T
end


end)()
-- zero JJS Builder 0.1.1; standalone, no upstream AutoBuilder code or UI library.
local PROFILE={PlaceId=9391468976,PlaceVersion=3695,Timeout=8,RetryCount=2,MaxParts=20000}
local MODES={Normal={Delay=0.08,Window=1,Batch=1},Rapid={Delay=0.04,Window=2,Batch=16},Batch={Delay=0.03,Window=4,Batch=48}}
assert(game.PlaceId==PROFILE.PlaceId,"zero: открой Jujutsu Shenanigans")
assert(game.PlaceVersion==PROFILE.PlaceVersion,"zero: версия игры отличается от проверенного профиля 3695")
local env=type(getgenv)=="function"and getgenv()or _G
local old=env.ZeroJJSBuilder
assert(not(old and old.busy),"zero: сначала останови текущую постройку")
if old and old.close then old.close()end
assert(not(env.ZeroJJSLogicFix or(env.RobloxCore and env.RobloxCore.State and env.RobloxCore.State.isBuilding)),"zero: закрой панель старого исправления и останови старый AutoBuilder")
assert(type(readfile)=="function"and type(writefile)=="function","zero: нужны readfile/writefile")
local Http=game:GetService("HttpService")
local Players=game:GetService("Players")
local UIS=game:GetService("UserInputService")
local RS=game:GetService("ReplicatedStorage")
local player=assert(Players.LocalPlayer,"Client required")
local remote=assert(RS:WaitForChild("Remotes",10),"Remotes missing"):WaitForChild("BuildEvent",10)
assert(remote and remote:IsA("RemoteEvent"),"BuildEvent missing")
local modules=assert(RS:WaitForChild("Modules",10),"Modules missing")
local codec=require(assert(modules:WaitForChild("Base64",10),"Base64 missing"))
assert(type(codec.to_zstd)=="function","Base64.to_zstd missing")
local map=assert(workspace:FindFirstChild("Map"),"Workspace.Map missing")
local coreRoot=assert(map:FindFirstChild("Core"),"Map.Core missing"):FindFirstChild("Buildable")
local destructRoot=assert(map:FindFirstChild("Destructible"),"Map.Destructible missing"):FindFirstChild("Buildable")
local logicRoot=assert(workspace:FindFirstChild("Logic"),"Workspace.Logic missing")
assert(coreRoot and destructRoot,"Buildable folders missing")
local config={Mode="Batch",Delay=0.03,CopyLogicBlocks=true,SaveWorldPosition=true,OriginalPosition=true,PreviewEnabled=true,Offset={0,0,-25},Rotation=0,RollbackOnError=false,GroundSnap=false,RollbackPolicyVersion=2}
local configPath="zero_jjs_builder_config.json"
if type(isfile)=="function"and isfile(configPath)then
    local ok,saved=pcall(function()return Http:JSONDecode(readfile(configPath))end)
    if ok and type(saved)=="table"then
        if MODES[saved.Mode]then config.Mode=saved.Mode;config.Delay=MODES[saved.Mode].Delay end
        if type(saved.Delay)=="number"and saved.Delay>=0.01 and saved.Delay<=2 then config.Delay=saved.Delay end
        if type(saved.Rotation)=="number"and saved.Rotation==saved.Rotation and math.abs(saved.Rotation)<=36000 then config.Rotation=saved.Rotation end
        if type(saved.Offset)=="table"and #saved.Offset==3 then
            local valid=true;for _,n in ipairs(saved.Offset)do if type(n)~="number"or n~=n or math.abs(n)>100000 then valid=false end end
            if valid then config.Offset=saved.Offset end
        end
        for k,v in pairs(config)do
            if type(v)=="boolean"and type(saved[k])=="boolean"and(k~="RollbackOnError"or saved.RollbackPolicyVersion==2)then config[k]=saved[k]end
        end
    end
end
local state={busy=false,paused=false,cancel=false,created={},data=nil,preview=nil,connections={},lastReport=nil}
env.ZeroJJSBuilder=state
local gui=Instance.new("ScreenGui")
gui.Name,gui.ResetOnSpawn,gui.DisplayOrder="ZeroJJSBuilder",false,104
local panel=Instance.new("Frame")
panel.Size,panel.Position=UDim2.fromOffset(530,600),UDim2.fromOffset(28,85)
panel.BackgroundColor3,panel.BorderSizePixel=Color3.fromRGB(20,23,30),0
panel.Parent=gui
local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(0,12);corner.Parent=panel
local function widget(parent,class,text,x,y,w,h)
    local v=Instance.new(class)
    v.Size,v.Position=UDim2.fromOffset(w,h),UDim2.fromOffset(x,y)
    v.BackgroundColor3,v.BorderSizePixel=Color3.fromRGB(43,49,62),0
    v.TextColor3,v.Font,v.TextSize=Color3.new(0.94,0.96,1),Enum.Font.Gotham,14
    v.Text,v.TextWrapped,v.Parent=text,true,parent
    return v
end
local title=widget(panel,"TextButton","zero | JJS Builder 0.1.1",14,10,448,34)
title.BackgroundTransparency=1
local closeButton=widget(panel,"TextButton","×",478,10,36,34)
local status=widget(panel,"TextLabel","Готово. Загрузи файл или сохрани текущую карту.",14,478,502,62)
status.BackgroundTransparency=1
local details=widget(panel,"TextLabel","",14,542,502,45);details.BackgroundTransparency=1
local bodies,tabs={},{ }
for i,name in ipairs({"Build","Stealer","Options"})do
    tabs[name]=widget(panel,"TextButton",name,14+(i-1)*169,54,164,36)
    local body=Instance.new("Frame");body.Size,body.Position=UDim2.fromOffset(502,370),UDim2.fromOffset(14,100)
    body.BackgroundTransparency,body.Visible,body.Parent=1,name=="Build",panel;bodies[name]=body
end
local function connect(signal,fn)local c=signal:Connect(fn);state.connections[#state.connections+1]=c;return c end
for name,b in pairs(tabs)do connect(b.MouseButton1Click,function()for n,body in pairs(bodies)do body.Visible=n==name end end)end
local function log(text)
    state.message=text
    if gui.Parent then status.Text=text end
    print("[zero builder] "..text)
end
local lastProgress=0
local lastCheckpoint=0
local function checkpoint(force)
    if not state.job then return end
    if not force and os.clock()-lastCheckpoint<2 then return end
    lastCheckpoint=os.clock()
    state.job.Created=#state.created
    state.job.Running=state.busy
    local ok,err=pcall(function()writefile("zero_jjs_live_report.json",Http:JSONEncode(state.job))end)
    if not ok then warn("zero: live report write failed: "..tostring(err))end
end
local function progress(phase,i,n)
    local changed=state.phase~=phase
    state.phase=phase
    if state.job then state.job.Progress={Phase=phase,Done=i,Total=n}end
    if changed or os.clock()-lastProgress>0.15 or i==n then lastProgress=os.clock();log(phase..": "..i.." / "..n)end
    checkpoint(false)
end
local function cf(v)return CFrame.new(table.unpack(v))end
local function vec(v)return Vector3.new(table.unpack(v))end
local function color(v)return Color3.new(table.unpack(v))end
local function components(v)return {v:GetComponents()}end
local function pack(v)
    local t=typeof(v)
    if t=="CFrame"then return {type=t,values=components(v)}end
    if t=="Vector3"then return {type=t,values={v.X,v.Y,v.Z}}end
    if t=="Color3"then return {type=t,values={v.R,v.G,v.B}}end
    assert(t=="nil"or t=="boolean"or t=="number"or t=="string","Unsupported attribute: "..t)
    return v
end
local function cframeMatches(a,b)
    if typeof(a)~="CFrame"then return false end
    local aa,bb=components(a),components(b)
    for i=1,12 do if math.abs(aa[i]-bb[i])>(i<=3 and 0.025 or 0.001)then return false end end
    return true
end
local Logic=makeLogicProfile({decode=function(s)return Http:JSONDecode(s)end,compress=function(s)return codec.to_zstd(s)end,cf=cf,vec=vec})
local function gate()
    if state.cleanup then return end
    local start=os.clock()
    while state.paused and not state.cancel do task.wait(0.05)end
    if state.job then state.job.PausedSeconds=state.job.PausedSeconds+(os.clock()-start)end
    assert(not state.cancel,"Отменено пользователем")
end
local function activeClock()return os.clock()-(state.job and state.job.PausedSeconds or 0)end
local function awaitRead(predicate)
    local deadline=activeClock()+PROFILE.Timeout
    repeat
        gate()
        local ok,value=pcall(predicate)
        if ok and value then return true end
        task.wait()
    until activeClock()>=deadline
    return false
end
local nextSend=0
local function send(args)
    gate()
    local delay=nextSend-os.clock()
    if delay>0 then task.wait(delay)end
    local interval=math.max(config.Delay,state.job and state.job.AdaptiveDelay or 0)
    nextSend=os.clock()+interval
    remote:FireServer(table.unpack(args,1,args.n))
    if state.job then state.job.Commands=state.job.Commands+1 end
end
local function apply(label,args,predicate)
    local selected=args[2]
    state.job.LastCommand={Label=label,Command=args[1],Property=args[1]=="LogicProp"and args[3]or nil,SelectionCount=type(selected)=="table"and #selected or 0}
    for attempt=0,PROFILE.RetryCount do
        send(args)
        if awaitRead(predicate)then state.job.LastMismatch=nil;return end
        gate()
        -- These are absolute setters. Retry acknowledged/partially-applied batches
        -- one item at a time; never use this path for Create or toggle actions.
        local setters={Move=true,Color=true,Material=true,Transparency=true,Collide=true,Breakable=true,Neutral=true,Inputs=true,LogicProp=true}
        if attempt==0 and setters[args[1]]and type(selected)=="table"and #selected>1 then
            state.job.FallbackBatches=(state.job.FallbackBatches or 0)+1
            log(label..": проверяю установку свойств по одному блоку")
            for _,entry in ipairs(selected)do
                local single={n=args.n}
                for i=1,args.n do single[i]=args[i]end
                single[2]={entry};send(single)
            end
            if awaitRead(predicate)then state.job.LastMismatch=nil;return end
        end
        checkpoint(true)
        if attempt==PROFILE.RetryCount then break end
        state.job.AdaptiveDelay=math.min(0.5,math.max(0.05,state.job.AdaptiveDelay*2))
        state.job.Retries=state.job.Retries+1
        log(label..": нет подтверждения; замедление и повтор "..(attempt+1))
    end
    error(label..": сервер не подтвердил изменение")
end
local function poseMatches(p,pose,size)return p.Parent and cframeMatches(p.CFrame,pose)and(p.Size-vec(size)).Magnitude<0.025 end
local function sound(p)local a=p:FindFirstChild("Core");return a and a:FindFirstChild("Sound")end
local function logicMatches(part,p,L)
    local function result(ok,actual,expected)
        if not ok and state.job then
            local function brief(value)
                if value==nil then return {Type="nil"}end
                if type(value)=="table"then return value end
                if type(value)=="string"and #value>200 then return {Type="string",Bytes=#value,Prefix=string.sub(value,1,96)}end
                return pack(value)
            end
            state.job.LastMismatch={Block=part.Name,Command=p.Command,Attribute=p.Attribute,Actual=brief(actual),Expected=brief(expected)}
        end
        return ok
    end
    if p.SoundProperty then local s=sound(part);local actual=s and s[p.SoundProperty];return result(s and L.Equal(actual,p.Expected)or false,actual,p.Expected)end
    if p.Destination then local d=part:FindFirstChild("Dest");return result(d and cframeMatches(d.CFrame,p.Value)or false,d and d.CFrame,p.Value)end
    if p.Attribute=="Des"then local actual=part:GetAttribute("Des");return result(cframeMatches(actual,p.Value),actual,p.Value)end
    local actual=pack(part:GetAttribute(p.Attribute))
    if p.Attribute=="Dict"then
        if actual==p.Expected then return true end
        if type(actual)~="string"then return result(false,actual,p.Expected)end
        if p.ComparedDict==actual then return result(p.ComparedEqual,actual,p.Expected)end
        if not p.DecodedExpected then p.DecodedExpected=Http:JSONDecode(p.Expected)end
        local ok,a=pcall(function()return Http:JSONDecode(actual)end)
        p.ComparedDict,p.ComparedEqual=actual,ok and L.Equal(a,p.DecodedExpected)
        return result(p.ComparedEqual,actual,p.Expected)
    end
    -- Preserve the native value for diagnostics; pack() above may create a table.
    return result(L.Equal(actual,p.Expected),part:GetAttribute(p.Attribute),p.Expected)
end
local createMany=makeCreateQueue({
    gate=gate,clock=activeClock,timeout=function()return PROFILE.Timeout end,sleep=function()task.wait()end,
    window=function()return MODES[config.Mode].Window end,
    subscribe=function(arrived)
        local connections={}
        for _,root in ipairs({coreRoot,destructRoot,logicRoot})do connections[#connections+1]=root.ChildAdded:Connect(arrived)end
        return function()for _,c in ipairs(connections)do c:Disconnect()end end
    end,
    matches=function(p,r)
        if not p:IsA("BasePart")or p.ClassName~=r.ClassName then return false end
        if r.Kind=="logic"then if p.Parent~=logicRoot or p.Name~=r.Name then return false end
        elseif p.Parent~=coreRoot and p.Parent~=destructRoot then return false end
        return(p.Position-r.CFrame.Position).Magnitude<0.025
    end,
    overlaps=function(a,b)return a.Kind==b.Kind and a.ClassName==b.ClassName and(a.CFrame.Position-b.CFrame.Position).Magnitude<0.06 end,
    create=function(r)send({n=3,"Create",r.Name,r.CFrame.Position})end,
    owned=function(p)state.created[#state.created+1]=p;state.job.ConfirmedCreated=(state.job.ConfirmedCreated or 0)+1 end,
    progress=function(i,n)progress(state.phase or "Создание",i,n)end,
    unacknowledged=function(pending)
        state.job.PendingCreate={}
        for _,p in ipairs(pending)do
            state.job.PendingCreate[#state.job.PendingCreate+1]={Index=p.Index,Name=p.Request.Name,Kind=p.Request.Kind,Position=pack(p.Request.CFrame.Position)}
        end
    end,
})
local function references(bundle,parts)
    local targets={};for i,b in ipairs(bundle.Blocks)do targets[b.SourceId]=parts[i]end
    assert(awaitRead(function()
        local root=workspace:FindFirstChild("LogicData");root=root and root:FindFirstChild("CustomChar")
        for _,r in ipairs(bundle.References or{})do
            if not root then return false end
            local found=false
            for _,obj in ipairs(root:GetChildren())do if obj:IsA("ObjectValue")and obj.Name==r.Name and obj.Value==targets[r.TargetSourceId]then found=true;break end end
            if not found then return false end
        end
        return true
    end),"Сервер не восстановил реестр Character")
end
local Transfer=makeTransfer({
    cf=cf,vec=vec,color=color,pack=pack,gate=gate,await=awaitRead,apply=apply,progress=progress,createMany=createMany,
    encode=function(v)return Http:JSONEncode(v)end,valueKey=function(v)return Http:JSONEncode(pack(v))end,
    batchSize=function()return MODES[config.Mode].Batch end,
    materialExists=function(name)return Enum.Material[name]~=nil end,
    poseMatches=poseMatches,logicMatches=logicMatches,verifyReferences=references,
    isBreakable=function(p)return p:IsDescendantOf(destructRoot)end,
    decalMatches=function(p,d)
        for _,v in ipairs(p:GetChildren())do
            if v:IsA("Decal")and v.Texture==d.Texture and v.Face.Name==d.Face and math.abs(v.Transparency-(d.Transparency or 0))<0.001 and(not d.Color3 or Logic.Equal(pack(v.Color3).values,d.Color3))then return true end
        end
        return false
    end,
},Logic)
local function snapshotLogic()
    local bundle={Format=Logic.Profile.Format,Source={PlaceId=game.PlaceId,PlaceVersion=game.PlaceVersion,ClientVisibleOnly=true},Blocks={},References={}}
    local ids={}
    for _,p in ipairs(logicRoot:GetChildren())do
        gate();assert(p:IsA("Part"),"Unsupported logic root: "..p.ClassName)
        local b={Name=p.Name,ClassName=p.ClassName,SourceId=#bundle.Blocks+1,WorldCFrame=components(p.CFrame),Size=pack(p.Size).values,Color=pack(p.Color).values,Attributes={}}
        for k,v in pairs(p:GetAttributes())do b.Attributes[k]=pack(v)end
        local dest=p:FindFirstChild("Dest");if dest and dest:IsA("BasePart")then b.Destination=components(dest.CFrame)end
        if p.Name=="Sound"then
            local s=assert(sound(p),"Core.Sound missing")
            b.Sound={SoundId=s.SoundId,Volume=s.Volume,RollOffMaxDistance=s.RollOffMaxDistance,Looped=s.Looped}
        end
        bundle.Blocks[#bundle.Blocks+1]=b;ids[p]=b.SourceId
        if #bundle.Blocks%100==0 then task.wait()end
    end
    local folder=workspace:FindFirstChild("LogicData");folder=folder and folder:FindFirstChild("CustomChar")
    if folder then for _,r in ipairs(folder:GetChildren())do if r:IsA("ObjectValue")and ids[r.Value]then bundle.References[#bundle.References+1]={Name=r.Name,TargetSourceId=ids[r.Value]}end end end
    Logic.Validate(bundle);return bundle
end
local function snapshot()
    assert(not workspace.StreamingEnabled,"StreamingEnabled: полнота карты не подтверждена; сохранение остановлено")
    local data={Format="ZeroJJSMapV1",Source={PlaceId=game.PlaceId,PlaceVersion=game.PlaceVersion},UseWorldCoordinates=true,Parts={},Decals={}}
    for _,root in ipairs({coreRoot,destructRoot})do
        for _,p in ipairs(root:GetDescendants())do
            gate()
            if p:IsA("BasePart")then
                local rec={ClassName=p.ClassName,CFrame=components(p.CFrame),Size=pack(p.Size).values,Color=pack(p.Color).values,Material=p.Material.Name,Transparency=p.Transparency,Reflectance=p.Reflectance,CanCollide=p.CanCollide,CastShadow=p.CastShadow,Breakable=root==destructRoot}
                if p:IsA("Part")then rec.Shape=p.Shape.Name end
                if p:IsA("SpawnLocation")then rec.Neutral=p.Neutral;rec.Shape=p.Shape.Name end
                data.Parts[#data.Parts+1]=rec
                for _,ch in ipairs(p:GetChildren())do
                    if ch:IsA("Decal")then data.Decals[#data.Decals+1]={PartIndex=#data.Parts,ClassName="Decal",Face=ch.Face.Name,Texture=ch.Texture,Transparency=ch.Transparency,Color3=pack(ch.Color3).values}end
                end
                assert(#data.Parts<=PROFILE.MaxParts,"Too many parts")
                if #data.Parts%100==0 then task.wait()end
            end
        end
    end
    if config.CopyLogicBlocks then data.LogicBlocks=snapshotLogic()end
    Transfer.Validate(data)
    if not config.SaveWorldPosition then
        -- Normalize the complete map together while retaining compatible world CFs.
        local origin=data.Parts[1]and cf(data.Parts[1].CFrame)or(data.LogicBlocks and data.LogicBlocks.Blocks[1]and cf(data.LogicBlocks.Blocks[1].WorldCFrame))or CFrame.new()
        local shift=origin:Inverse()
        for _,p in ipairs(data.Parts)do p.CFrame=components(shift*cf(p.CFrame))end
        for _,b in ipairs(data.LogicBlocks and data.LogicBlocks.Blocks or{})do
            b.WorldCFrame=components(shift*cf(b.WorldCFrame))
            if b.Attributes.Des then b.Attributes.Des.values=components(shift*cf(b.Attributes.Des.values))end
            if b.Destination then b.Destination=components(shift*cf(b.Destination))end
        end
        data.ZeroNormalized=true
    end
    return data
end
local function previewClear()if state.preview then state.preview:Destroy();state.preview=nil end;state.previewShift=nil end
local function transform()
    if config.OriginalPosition then return CFrame.new()end
    local character=assert(player.Character,"Character missing")
    local root=assert(character:FindFirstChild("HumanoidRootPart"),"HumanoidRootPart missing")
    local data=assert(state.data,"Load a map first")
    local first=data.Parts[1]and cf(data.Parts[1].CFrame)or(data.LogicBlocks and data.LogicBlocks.Blocks[1]and cf(data.LogicBlocks.Blocks[1].WorldCFrame))or CFrame.new()
    local shift=root.CFrame*CFrame.new(table.unpack(config.Offset))*CFrame.Angles(0,math.rad(config.Rotation),0)*first:Inverse()
    if config.GroundSnap then
        local anchor=shift*first
        local params=RaycastParams.new()
        params.FilterType=Enum.RaycastFilterType.Exclude
        params.FilterDescendantsInstances={character,coreRoot,destructRoot,logicRoot}
        local hit=workspace:Raycast(anchor.Position+Vector3.new(0,200,0),Vector3.new(0,-1200,0),params)
        assert(hit,"Ground Snap: поверхность не найдена")
        local minimum=math.huge
        local function bounds(pose,size)
            for _,x in ipairs({-0.5,0.5})do for _,y in ipairs({-0.5,0.5})do for _,z in ipairs({-0.5,0.5})do
                minimum=math.min(minimum,(pose*Vector3.new(size[1]*x,size[2]*y,size[3]*z)).Y)
            end end end
        end
        for _,p in ipairs(data.Parts)do bounds(shift*cf(p.CFrame),p.Size)end
        if minimum==math.huge then minimum=anchor.Position.Y end
        shift=CFrame.new(0,hit.Position.Y-minimum,0)*shift
    end
    return shift
end
local function preview()
    previewClear()
    if not(config.PreviewEnabled and state.data)then return end
    local model=Instance.new("Model");model.Name="ZeroJJSPreview";state.preview=model;model.Parent=workspace
    local shift=transform()
    state.previewShift=shift
    local total=#state.data.Parts
    local stride=math.max(1,math.ceil(total/1500))
    for i=1,total,stride do
        local r=state.data.Parts[i];local p=Instance.new("Part")
        p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery=true,false,false,false
        p.Transparency,p.Material=math.max(0.65,r.Transparency),Enum.Material.ForceField
        p.Color,p.CFrame,p.Size=color(r.Color),shift*cf(r.CFrame),vec(r.Size);p.Parent=model
    end
end
local function rollback(startIndex)
    startIndex=startIndex or 1
    state.cleanup=true
    local ok,err=pcall(function()
        for start=startIndex,#state.created,48 do
            local chunk={}
            for i=start,math.min(start+47,#state.created)do if state.created[i].Parent then chunk[#chunk+1]=state.created[i]end end
            if #chunk>0 then send({n=2,"Delete",chunk})end
        end
        assert(awaitRead(function()for i=startIndex,#state.created do if state.created[i].Parent then return false end end;return true end),"Delete not acknowledged")
    end)
    state.cleanup=false
    if ok then for i=#state.created,startIndex,-1 do table.remove(state.created,i)end end
    return ok,err
end
local function run(label,fn,isBuild)
    if state.busy then log("Дождись завершения текущей операции");return end
    state.busy,state.cancel,state.paused=true,false,false
    state.job={Format="ZeroJJSReportV1",Operation=label,PlaceId=game.PlaceId,PlaceVersion=game.PlaceVersion,StartedAt=os.time(),PausedSeconds=0,Commands=0,Retries=0,AdaptiveDelay=config.Delay,Success=false,OwnedAtStart=#state.created}
    local started=os.clock()
    task.spawn(function()
        local ok,result=pcall(fn)
        if ok then
            state.job.Success=not(type(result)=="table"and result.Success==false);state.job.Result=result
            if type(result)=="table"and result.CompletedWithChanges then
                state.job.Preserved=true;state.job.RequiresReview=true
                log("Постройка создана. Расхождений при финальной проверке: "..#result.Changes..". Объекты сохранены.")
            elseif type(result)=="table"and result.SettingsExpected then
                log(label..": завершено. Настроек проверено: "..result.SettingsVerified.." / "..result.SettingsExpected)
            else log(label..": завершено")end
        else
            state.job.Error=tostring(result)
            if isBuild and config.RollbackOnError and #state.created>state.job.OwnedAtStart then
                log("Ошибка: удаление подтверждённых новых блоков...")
                state.job.RolledBack,state.job.RollbackError=rollback(state.job.OwnedAtStart+1)
                if state.job.RollbackError then state.job.RollbackError=tostring(state.job.RollbackError)end
            elseif isBuild and #state.created>state.job.OwnedAtStart then
                state.job.Preserved=true
            end
            log(label..": "..tostring(result)..(state.job.Preserved and ". Созданные объекты оставлены в игре."or""))
        end
        state.job.Duration=os.clock()-started-state.job.PausedSeconds
        state.job.Created=#state.created
        state.job.Running=false
        state.lastReport=state.job
        local file="zero_jjs_report_"..os.time()..".json"
        local saved,err=pcall(function()writefile(file,Http:JSONEncode(state.job))end)
        if not saved then warn("zero: report write failed: "..tostring(err))end
        details.Text="Команд: "..state.job.Commands.." | повторов: "..state.job.Retries.." | "..string.format("%.1f",state.job.Duration).." с | "..file
        state.busy,state.paused=false,false
        checkpoint(true)
    end)
end
local build=bodies.Build
local filename=widget(build,"TextBox","zero_jjs_recovered.autov2",0,0,502,36);filename.ClearTextOnFocus=false
local loadButton=widget(build,"TextButton","Load File",0,44,246,36)
local listButton=widget(build,"TextButton","List Files",256,44,246,36)
local modeButton=widget(build,"TextButton","Build Mode: Batch",0,88,502,36)
local originalPosition=widget(build,"TextButton","[✓] Original Position",0,132,246,36)
local previewButton=widget(build,"TextButton","Preview / обновить",256,132,246,36)
local buildButton=widget(build,"TextButton","BUILD",0,178,502,55);buildButton.BackgroundColor3=Color3.fromRGB(27,107,87)
local pauseButton=widget(build,"TextButton","Pause / Resume",0,244,160,40)
local stopButton=widget(build,"TextButton","Stop",171,244,160,40)
local destroyButton=widget(build,"TextButton","Destroy created",342,244,160,40)
local hideButton=widget(build,"TextButton","Скрыть предпросмотр",0,294,502,36)
local stealer=bodies.Stealer
local stealerHint=widget(stealer,"TextLabel","Сохраняет Buildable и физические logic blocks текущей загруженной карты.",0,0,502,70);stealerHint.BackgroundTransparency=1
local saveWorld=widget(stealer,"TextButton","[✓] Save World Position",0,84,502,40)
local copyLogic=widget(stealer,"TextButton","[✓] Copy Logic Blocks",0,134,502,40)
local saveButton=widget(stealer,"TextButton","STEAL CURRENT BUILD",0,190,502,60);saveButton.BackgroundColor3=Color3.fromRGB(160,49,58)
local saveName=widget(stealer,"TextBox","",0,264,502,36);saveName.PlaceholderText="Имя файла (пусто — автоматически)";saveName.ClearTextOnFocus=false
local options=bodies.Options
local delayBox=widget(options,"TextBox","0.03",256,0,246,36);delayBox.ClearTextOnFocus=false
local delayLabel=widget(options,"TextLabel","Build Delay, секунды",0,0,246,36);delayLabel.BackgroundTransparency=1
local offsetBox=widget(options,"TextBox","0, 0, -25",256,48,246,36);offsetBox.ClearTextOnFocus=false
local offsetLabel=widget(options,"TextLabel","Offset X, Y, Z",0,48,246,36);offsetLabel.BackgroundTransparency=1
local rotationBox=widget(options,"TextBox","0",256,96,246,36);rotationBox.ClearTextOnFocus=false
local rotationLabel=widget(options,"TextLabel","Rotation Y, градусы",0,96,246,36);rotationLabel.BackgroundTransparency=1
local previewToggle=widget(options,"TextButton","[✓] Preview Enabled",0,142,502,32)
local rollbackToggle=widget(options,"TextButton","[ ] Rollback On Error",0,182,502,32)
local groundToggle=widget(options,"TextButton","[ ] Ground Snap",0,222,502,32)
local settingsButton=widget(options,"TextButton","Save Settings",0,262,502,32)
local optionHint=widget(options,"TextLabel","Normal: 1 / 1 · Rapid: 2 / 16 · Batch: 4 / 48\nОчередь создания / размер групп. NPC.Trig только сохраняется.",0,302,502,64);optionHint.BackgroundTransparency=1;optionHint.TextSize=13
local function idle(fn)return function(...)if state.busy then log("Настройки заблокированы до завершения операции");return end;local ok,err=pcall(fn,...);if not ok then log(tostring(err))end end end
local function flag(button,key,label)
    button.Text=(config[key]and"[✓] "or"[ ] ")..label
    connect(button.MouseButton1Click,idle(function()config[key]=not config[key];button.Text=(config[key]and"[✓] "or"[ ] ")..label;previewClear()end))
end
flag(originalPosition,"OriginalPosition","Original Position");flag(saveWorld,"SaveWorldPosition","Save World Position")
flag(copyLogic,"CopyLogicBlocks","Copy Logic Blocks");flag(previewToggle,"PreviewEnabled","Preview Enabled");flag(rollbackToggle,"RollbackOnError","Rollback On Error")
flag(groundToggle,"GroundSnap","Ground Snap")
modeButton.Text="Build Mode: "..config.Mode;delayBox.Text=tostring(config.Delay)
rotationBox.Text=tostring(config.Rotation);offsetBox.Text=table.concat(config.Offset,", ")
connect(settingsButton.MouseButton1Click,idle(function()writefile(configPath,Http:JSONEncode(config));log("Настройки сохранены")end))
local function speedDelay(value)
    local previous=config.Delay
    config.Delay=value
    -- Preserve automatic slowdown if it was triggered by a missing ack.
    if state.job and state.job.AdaptiveDelay<=previous then state.job.AdaptiveDelay=value end
    delayBox.Text=tostring(value)
end
connect(modeButton.MouseButton1Click,function()
    local nextMode={Normal="Rapid",Rapid="Batch",Batch="Normal"}
    config.Mode=nextMode[config.Mode];speedDelay(MODES[config.Mode].Delay)
    modeButton.Text="Build Mode: "..config.Mode
    if state.busy then log("Режим "..config.Mode.." применён к оставшейся очереди")end
end)
connect(delayBox.FocusLost,function()
    local n=tonumber(delayBox.Text)
    if not(n and n>=0.01 and n<=2)then delayBox.Text=tostring(config.Delay);log("Build Delay: 0.01–2 секунды");return end
    speedDelay(n)
end)
connect(rotationBox.FocusLost,idle(function()local n=tonumber(rotationBox.Text);assert(n and n==n and math.abs(n)<=36000,"Некорректный угол");config.Rotation=n;previewClear()end))
connect(offsetBox.FocusLost,idle(function()
    local values={};for value in string.gmatch(offsetBox.Text,"[^,]+")do local n=tonumber(value);assert(n,"Offset: некорректное число");values[#values+1]=n end
    assert(#values==3,"Offset: три числа через запятую")
    for _,n in ipairs(values)do assert(n==n and math.abs(n)<=100000,"Некорректный Offset")end
    config.Offset=values
    previewClear()
end))
connect(loadButton.MouseButton1Click,function()run("Загрузка",function()
    local path=filename.Text:match("^%s*(.-)%s*$");assert(path~="","Укажи имя файла")
    local data=Http:JSONDecode(readfile(path));Transfer.Validate(data)
    state.data=data
    if data.ZeroNormalized then config.OriginalPosition=false;originalPosition.Text="[ ] Original Position"end
    preview()
    return {File=path,Parts=#data.Parts,LogicBlocks=data.LogicBlocks and #data.LogicBlocks.Blocks or 0}
end)end)
connect(listButton.MouseButton1Click,idle(function()
    assert(type(listfiles)=="function","listfiles unavailable")
    local names={};for _,path in ipairs(listfiles(""))do if path:match("%.autov2$")or path:match("%.zerojjs$")then names[#names+1]=path end end
    table.sort(names);state.files=names
    if #names==0 then log("Файлы .autov2 не найдены");return end
    state.fileIndex=((state.fileIndex or 0)%#names)+1;filename.Text=names[state.fileIndex]
    log("Файл "..state.fileIndex.." / "..#names..". Нажми List Files ещё раз для следующего.")
end))
connect(saveButton.MouseButton1Click,function()run("Сохранение",function()
    local data=snapshot()
    local name=saveName.Text:match("^%s*(.-)%s*$")
    if name==""then name="zero_jjs_map_"..os.time()..".autov2"end
    assert(not name:find("[/\\:]"),"Укажи только имя файла без папки")
    if not name:match("%.autov2$")then name=name..".autov2"end
    if type(isfile)=="function"then assert(not isfile(name),"Файл уже существует; выбери другое имя")end
    writefile(name,Http:JSONEncode(data));filename.Text=name
    log("Сохранён файл: "..name)
    return {File=name,Parts=#data.Parts,LogicBlocks=data.LogicBlocks and #data.LogicBlocks.Blocks or 0}
end)end)
connect(buildButton.MouseButton1Click,function()run("Постройка",function()
    assert(state.data,"Сначала Load File")
    local stats={Parts=#state.data.Parts,LogicBlocks=0,ImageIDs=0,Dicts=0}
    for _,b in ipairs(state.data.LogicBlocks and state.data.LogicBlocks.Blocks or{})do
        stats.LogicBlocks=stats.LogicBlocks+1
        if b.Attributes.IMG~=nil then stats.ImageIDs=stats.ImageIDs+1 end
        if b.Attributes.Dict~=nil then stats.Dicts=stats.Dicts+1 end
    end
    state.job.LoadedMap=stats;state.job.CopyLogicBlocks=config.CopyLogicBlocks
    assert(#state.created==0,"Остались блоки прошлой постройки: сначала Destroy created или перезапуск скрипта")
    local shift=state.previewShift or transform();previewClear()
    return Transfer.Build(state.data,shift,config.CopyLogicBlocks)
end,true)end)
connect(previewButton.MouseButton1Click,idle(preview));connect(hideButton.MouseButton1Click,idle(previewClear))
connect(pauseButton.MouseButton1Click,function()if state.busy then state.paused=not state.paused;log(state.paused and "Пауза"or"Продолжение")end end)
connect(stopButton.MouseButton1Click,function()if state.busy then state.cancel=true;state.paused=false;log("Остановка...")end end)
connect(destroyButton.MouseButton1Click,function()run("Удаление созданных блоков",function()local ok,err=rollback();assert(ok,err);return {Success=true}end)end)
-- Dragging and folding keep controls usable without external UI dependencies.
local drag
connect(title.InputBegan,function(input)if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then drag={At=input.Position,Origin=panel.Position,Type=input.UserInputType}end end)
connect(UIS.InputChanged,function(input)
    if drag and(input.UserInputType==Enum.UserInputType.MouseMovement or input.UserInputType==Enum.UserInputType.Touch)then
        local delta=input.Position-drag.At
        local camera=workspace.CurrentCamera;local viewport=camera and camera.ViewportSize or Vector2.new(1920,1080)
        panel.Position=UDim2.fromOffset(math.clamp(drag.Origin.X.Offset+delta.X,0,math.max(0,viewport.X-80)),math.clamp(drag.Origin.Y.Offset+delta.Y,0,math.max(0,viewport.Y-40)))
    end
end)
connect(UIS.InputEnded,function(input)if drag and input.UserInputType==drag.Type then drag=nil end end)
local folded=false
connect(title.MouseButton2Click,function()
    folded=not folded;panel.Size=UDim2.fromOffset(530,folded and 50 or 600)
    for _,v in ipairs(panel:GetChildren())do if v:IsA("GuiObject")and v~=title and v~=closeButton then
        if folded then v:SetAttribute("ZeroWasVisible",v.Visible);v.Visible=false
        else v.Visible=v:GetAttribute("ZeroWasVisible")~=false end
    end end
end)
state.close=function()
    if state.busy then state.cancel=true;state.paused=false;log("Остановка; после завершения нажми закрыть ещё раз");return end
    previewClear();for _,c in ipairs(state.connections)do c:Disconnect()end
    gui:Destroy();if env.ZeroJJSBuilder==state then env.ZeroJJSBuilder=nil end
end
connect(closeButton.MouseButton1Click,state.close)
gui.Parent=assert(player:WaitForChild("PlayerGui",10),"PlayerGui missing")
log("Готово. Stealer сохраняет карту; Build загружает .autov2. Режим Batch.")

