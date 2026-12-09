-- zero physical-logic engine 0.1.0; contracts from JJS place 9391468976/3695.
-- Dependency injection keeps the importer testable without executing the game.
return function(D)
    local E = {}
    local PROFILE = {PlaceId=9391468976, PlaceVersion=3695, Format="ZeroPhysicalLogicV1"}
    E.Profile = PROFILE
    -- Native Create names confirmed on place version 3695 by geometry trace.
    local geometry={
        -- Native staged Part size observed in 3695 checkpoint records and live
        -- restored replica, before the separate Move/size phase.
        Part={Name="Part",Shape="Block",InitialSize={1,1,1}},
        SpawnLocation={Name="Spawn",Shape="Block"},
        WedgePart={Name="Wedge"},
        TrussPart={Name="Truss",TrussStyle="AlternatingSupports"},
    }
    function E.GeometrySpec(record)
        local spec=geometry[record.ClassName]
        if not spec or(record.Shape~=nil and record.Shape~=spec.Shape)then return nil,"no measured Create contract for this class/shape"end
        if spec.TrussStyle and record.TrussStyle~=nil and record.TrussStyle~=spec.TrussStyle then return nil,"no observed setter for TrussStyle "..tostring(record.TrussStyle)end
        return spec
    end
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
    function E.ColorSupported(name)return colors[name]==true end
    local function finite(v) return type(v)=="number" and v==v and math.abs(v)<math.huge end
    function E.EncodeNumber(v)
        if type(v)~="number"or finite(v)then return v end
        return {type="nonfinite-number",value=v~=v and"nan"or(v>0 and"inf"or"-inf")}
    end
    local function special(v)
        if type(v)~="table"or v.type~="nonfinite-number"or type(v.value)~="string"then return nil end
        local text=string.lower(v.value):gsub("^%+","")
        if text=="inf"or text=="infinity"then return "inf"end
        if text=="-inf"or text=="-infinity"then return "-inf"end
        if text=="nan"or text=="-nan"then return "nan"end
        return nil
    end
    function E.NumericText(v)
        local kind=special(v)
        assert(not kind,"Non-finite number captured; no measured editor setter can restore it")
        return type(v)=="number"and tostring(v)or v
    end
    local function scalar(v,label,allowString)
        local kind=special(v)
        assert(not kind,label..": "..tostring(kind).." captured; restoration is unsupported")
        assert(finite(v)or(allowString and type(v)=="string"),label..": invalid scalar (Lua type="..type(v)..", tag="..tostring(type(v)=="table"and v.type or v)..")")
    end
    local function vector(v,n)
        assert(type(v)=="table" and #v==n,"Invalid vector length")
        for i=1,n do assert(finite(v[i]),"Non-finite component") end
    end
    local function same(a,b,seen)
        a,b=E.EncodeNumber(a),E.EncodeNumber(b)
        local sa,sb=special(a),special(b)
        if sa or sb then return sa~=nil and sa==sb end
        if type(a)=="number" and type(b)=="number" then
            if a%1==0 and b%1==0 then return a==b end
            return math.abs(a-b)<=1e-4*math.max(1,math.abs(a),math.abs(b))
        end
        if type(a)~=type(b) then return false end
        if type(a)~="table" then return a==b end
        seen=seen or {}; if seen[a]==b then return true end; seen[a]=b
        for k,v in pairs(a) do if not same(v,b[k],seen) then return false end end
        for k in pairs(b) do if a[k]==nil then return false end end
        return true
    end
    E.Equal=same
    local function copy(t)
        local result={};for k,v in pairs(t)do result[k]=v end;return result
    end
    local function validateAttribute(b,k,v,label)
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
            scalar(v,label.."."..k,true)
        end
    end
    function E.Validate(bundle,options)
        options=options or{}
        local partial=options.SkipUnsupportedSettings==true
        assert(type(bundle)=="table" and bundle.Format==PROFILE.Format,"No physical logic bundle")
        assert(bundle.Source and bundle.Source.PlaceId==PROFILE.PlaceId,"Wrong source place")
        assert(bundle.Source.PlaceVersion==PROFILE.PlaceVersion,"Source game build differs")
        assert(type(bundle.Blocks)=="table","Missing logic blocks array")
        local notes,skipped={},{ }
        local effective=partial and copy(bundle)or bundle
        if partial then effective.Blocks={}end
        for i,b in ipairs(bundle.Blocks) do
            assert(type(b)=="table","Invalid logic record "..i)
            local label="Block "..i.." ("..tostring(b.Name)..")"
            assert(map[b.Name],label..": no measured editor mapping")
            assert(b.ClassName=="Part",label..": unsupported root class")
            vector(b.WorldCFrame,12); vector(b.Size,3)
            for _,v in ipairs(b.Size) do assert(v>0,label..": non-positive size") end
            assert(type(b.Attributes)=="table",label..": missing attributes")
            local clean=partial and copy(b)or b
            if partial then clean.Attributes=copy(b.Attributes);effective.Blocks[i]=clean end
            local function omit(attribute,value,reason)
                skipped[#skipped+1]={Kind="logic-setting",Index=i,Name=b.Name,Attribute=attribute,Value=value,Reason=tostring(reason)}
            end
            local function setting(attribute,value,validate)
                if not partial then validate();return true end
                local ok,reason=pcall(validate)
                if not ok then omit(attribute,value,reason)end
                return ok
            end
            for k,v in pairs(b.Attributes) do
                if common[k] then
                    assert(type(v)=="string",label..": channel must remain a string")
                elseif capturedOnly[b.Name] and capturedOnly[b.Name][k] then
                    notes[#notes+1]={Block=i,Name=b.Name,Attribute=k,Reason="Captured; no editor setter observed"}
                else
                    if not setting(k,v,function()validateAttribute(b,k,v,label)end)then clean.Attributes[k]=nil end
                end
            end
            if partial and b.Name=="Moveset"and b.Attributes.MoveName~=nil and clean.Attributes.MoveName==nil and clean.Attributes.Dict~=nil then
                omit("Dict",b.Attributes.Dict,"MoveName was skipped; dependent Dict was not applied")
                clean.Attributes.Dict=nil
            end
            if b.Name=="Sound" then
                assert(type(b.Sound)=="table",label..": missing child sound settings")
                if partial then clean.Sound=copy(b.Sound)end
                for _,key in ipairs({"SoundId","Volume","RollOffMaxDistance","Looped"})do
                    local v=b.Sound[key]
                    if not setting("Sound."..key,v,function()
                        if key=="SoundId"then assert(type(v)=="string",label..": invalid sound ID")
                        elseif key=="Looped"then assert(type(v)=="boolean",label..": invalid sound loop flag")
                        else scalar(v,label..".Sound."..key,false)end
                    end)then clean.Sound[key]=nil end
                end
            end
            if b.Destination and not setting("Destination",b.Destination,function()vector(b.Destination,12)end)then clean.Destination=nil end
            if b.Color and not setting("Color",b.Color,function()vector(b.Color,3)end)then clean.Color=nil end
        end
        if partial then
            local required={}
            for _,reference in ipairs(bundle.References or{})do required[reference.TargetSourceId]=true end
            for i,b in ipairs(bundle.Blocks)do
                assert(not(required[b.SourceId]and b.Attributes.MoveNameFt~=nil and effective.Blocks[i].Attributes.MoveNameFt==nil),"Block "..i..": cannot skip name required by a CustomChar reference")
            end
        end
        return notes,effective,skipped
    end
    local order={"MoveName","MoveNameFt","IMG","Mesh","Acc","Shirt","Pants","CD","Time","DMG","Key","ToolTip","OutfitDelay","Boost","Flip","Flip2","Flip3","Des","Dict"}
    function E.Plan(b,transform,prepare)
        local commands={}
        for _,k in ipairs(order) do
            local v=b.Attributes[k]
            if v~=nil and map[b.Name][k] then
                local payload=v
                if k=="Dict" then payload=prepare==false and v or D.compress(v)
                elseif k=="Des" then payload=transform*D.cf(v.values)
                elseif k=="Boost" then payload=D.vec(v.values)
                elseif type(v)=="number"or special(v)then payload=E.NumericText(v)end
                commands[#commands+1]={Command=map[b.Name][k],Value=payload,Attribute=k,Expected=v}
            end
        end
        if b.Destination and b.Attributes.Des==nil then
            commands[#commands+1]={Command="Destination",Value=transform*D.cf(b.Destination),Destination=true}
        end
        if b.Sound then
            for _,p in ipairs({{"SoundId","SoundId"},{"Volume","SoundVol"},{"RollOffMaxDistance","SoundRange"},{"Looped","SoundLoop"}}) do
                local v=b.Sound[p[1]]
                if v~=nil then
                if p[1]=="SoundId" then v=string.gsub(v,"^rbxassetid://","") end
                if type(v)=="number"or special(v)then v=E.NumericText(v)end
                commands[#commands+1]={Command=p[2],Value=v,SoundProperty=p[1],Expected=b.Sound[p[1]]}
                end
            end
        end
        return commands
    end
    return E
end
