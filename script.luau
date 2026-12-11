-- zero JJS Builder 0.1.12 | generated from src/ | JJS place 9391468976/3695
local makeLogicProfile=(function()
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

end)()
local makeMemoryBudget=(function()
-- A soft client-memory budget. This cannot cancel asset loads already in flight.
return function(D)
    local M={}
    local last,reading=-math.huge,nil
    function M.Sample(force)
        if force or D.clock()-last>=0.25 then
            last=D.clock()
            local ok,value=pcall(D.read)
            reading=ok and type(value)=="number"and value==value and value>0 and value<math.huge and value or nil
        end
        local job=D.job()
        if job then
            if reading then
                job.MemorySensorUnavailable=nil;job.MemorySensorError=nil
                job.MemoryMB=reading;job.PeakMemoryMB=math.max(job.PeakMemoryMB or 0,reading)
            else job.MemorySensorUnavailable=true end
        end
        return reading
    end
    function M.Allow()
        local used=M.Sample(false)
        local limit=D.limit()
        if used and limit>0 and used>=limit then
            D.pause(used,limit)
            return false
        end
        return true
    end
    return M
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
                        result[p.Index]=part;D.owned(part,p.Request,p.Index)
                        for k,v in ipairs(pending)do if v==p then table.remove(pending,k);break end end
                        table.remove(arrivals,a);done=done+1
                        if D.pendingChanged then D.pendingChanged(#pending)end
                        D.progress(done,#requests)
                    end
                end
                while nextIndex<=#requests and #pending<D.window()and not(D.pausing and D.pausing())do
                    D.gate()
                    local r=requests[nextIndex]
                    local collision=false
                    for _,p in ipairs(pending)do
                        if D.overlaps(r,p.Request)then collision=true;break end
                    end
                    if collision then break end
                    local entry={Index=nextIndex,Request=r,SentAt=D.clock()}
                    pending[#pending+1]=entry
                    if D.pendingChanged then D.pendingChanged(#pending)end
                    D.create(r);nextIndex=nextIndex+1
                end
                for _,p in ipairs(pending)do
                    assert(D.clock()-p.SentAt<D.timeout(),"Create timeout at item "..p.Index.." ("..p.Request.Name.."); no retry sent")
                end
                if done<#requests then D.sleep()end
            end
        end)
        close()
        if D.pendingChanged then D.pendingChanged(0)end
        if not ok then
            D.unacknowledged(pending)
            error(err)
        end
        return result
    end
end

end)()
local makeCheckpoint=(function()
-- Two alternating metadata files; the source bytes are saved once per build.
return function(D)
    local C={}
    local current,refs,sequence,pending=nil,{},0,{}
    local files={"zero_jjs_checkpoint_a.json","zero_jjs_checkpoint_b.json"}
    local function readSlots()
        local found,damaged={},false
        for _,file in ipairs(files)do
            local readable,raw=pcall(D.read,file)
            local ok,value=false,nil
            if readable then ok,value=pcall(D.decode,raw)end
            if ok and type(value)=="table"and value.Format=="ZeroJJSCheckpointV1"and type(value.Sequence)=="number"and type(value.Records)=="table"then
                sequence=math.max(sequence,value.Sequence);found[#found+1]=value
            elseif readable then damaged=true
            end
        end
        table.sort(found,function(a,b)return a.Sequence>b.Sequence end)
        return found,damaged
    end
    local function read(raw,recovery)
        local candidates,damaged=readSlots()
        assert(#candidates>0,"Контрольной точки нет. Для старой постройки используй Compare или Only settings.")
        local cp=candidates[1]
        assert(cp.PlaceId==D.placeId and cp.PlaceVersion==D.placeVersion,"Другая версия игры в контрольной точке")
        if recovery==true then
            assert(type(cp.JobId)=="string"and cp.JobId~=D.jobId,"Сервер не изменился: используй обычный Resume")
        elseif recovery~="either"then
            assert(cp.JobId==D.jobId,"Контрольная точка другого сервера. Используй «После краша: анализ» для сопоставления уже построенного.")
        else
            assert(type(cp.JobId)=="string","Invalid checkpoint server")
        end
        assert(type(cp.SourceShadow)=="string"and cp.SourceShadow:match("^zero_jjs_resume_source_%w+%.autov2$"),"Invalid source snapshot path")
        assert(D.read(cp.SourceShadow)==raw,"Загружен другой файл: исходные байты не совпадают с контрольной точкой")
        assert(type(cp.Token)=="string"and type(cp.Transform)=="table"and #cp.Transform==12,"Invalid checkpoint")
        assert(type(cp.PendingFile)=="string"and cp.PendingFile:match("^zero_jjs_pending_%w+%.json$"),"Invalid pending journal path")
        local pendingOK,outstanding=pcall(function()return D.decode(D.read(cp.PendingFile))end)
        if pendingOK and type(outstanding)=="table"then
            for key,r in pairs(outstanding)do if not cp.Records[key]then r.Pending=true;cp.Records[key]=r end end
        else cp.IncompleteMetadata=true end
        if damaged then cp.IncompleteMetadata=true end
        if recovery==true or(recovery=="either"and cp.JobId~=D.jobId)then
            -- Requests sent to an old JobId cannot be in flight in this server.
            -- Keep only observed confirmed poses as hints; never activate old cp.
            local confirmed,oldPending={},{ };local ignored=0
            for key,r in pairs(cp.Records)do if r.Pending then ignored=ignored+1;oldPending[key]=r else confirmed[key]=r end end
            cp.Records=confirmed;cp.RecoveryPending=oldPending;cp.RecoveryOnly=true;cp.RecoveryJobId=D.jobId;cp.IgnoredOldPending=ignored
        end
        return cp
    end
    function C.Read(raw)return read(raw,false)end
    function C.ReadForRecovery(raw)return read(raw,true)end
    function C.ReadRecoveryContext(raw)return read(raw,"either")end
    function C.Activate(cp)
        assert(not cp.RecoveryOnly and cp.JobId==D.jobId,"Old-server checkpoint cannot be activated")
        current=cp;refs={};pending={}
        for key,r in pairs(cp.Records)do if r.Pending then pending[key]=r end end
        return cp
    end
    function C.BeginRecovery(raw,source,shift,copyLogic,skipUnsupportedParts,seeds,origin)
        assert(origin and origin.RecoveryOnly and origin.JobId~=D.jobId and origin.RecoveryJobId==D.jobId,"Invalid recovery origin")
        readSlots()
        local token=D.token():gsub("%W","")
        local prepared,preparedRefs={},{}
        for _,entry in ipairs(seeds)do
            local p,r=entry.Part,entry.Request
            assert(D.live(p),"Recovery block disappeared: "..r.Key)
            local pose,size=D.pose(p)
            prepared[r.Key]={Kind=r.Kind,Index=r.SourceIndex or r.Index,Name=r.Name,ClassName=r.ClassName,CFrame=pose,Size=size,Created=false,Recovered=true}
            preparedRefs[r.Key]=p
        end
        local shadow="zero_jjs_resume_source_"..token..".autov2"
        local backup="zero_jjs_recovery_origin_"..token..".json"
        D.write(backup,D.encode(origin))
        D.write(shadow,raw);assert(D.read(shadow)==raw,"Recovery source readback failed")
        local pendingFile="zero_jjs_pending_"..token..".json"
        D.write(pendingFile,D.encode({}))
        current={Format="ZeroJJSCheckpointV1",Token=token,SourceFile=source,SourceShadow=shadow,PendingFile=pendingFile,Transform=D.components(shift),CopyLogicBlocks=copyLogic,SkipUnsupportedParts=skipUnsupportedParts==true,PlaceId=D.placeId,PlaceVersion=D.placeVersion,JobId=D.jobId,Records=prepared,Sequence=sequence,RecoveryOriginFile=backup,RecoveredFromOtherServer=true}
        refs,pending=preparedRefs,{}
        -- Persist every reused binding before any new Create or client-side tag.
        C.Save()
        for key,p in pairs(refs)do pcall(D.tag,p,current.Token.."|"..key)end
        return current
    end
    function C.Begin(raw,source,shift,copyLogic,skipUnsupportedParts)
        readSlots()
        local token=D.token():gsub("%W","")
        local shadow="zero_jjs_resume_source_"..token..".autov2"
        D.write(shadow,raw)
        current={Format="ZeroJJSCheckpointV1",Token=token,SourceFile=source,SourceShadow=shadow,PendingFile="zero_jjs_pending_"..token..".json",Transform=D.components(shift),CopyLogicBlocks=copyLogic,PlaceId=D.placeId,PlaceVersion=D.placeVersion,JobId=D.jobId,Records={},Sequence=sequence}
        current.SkipUnsupportedParts=skipUnsupportedParts==true
        refs,pending={},{};D.write(current.PendingFile,D.encode(pending));C.Save();return current
    end
    function C.BeforeCreate(request)
        if not current then return end
        pending[request.Key]={Kind=request.Kind,Index=request.SourceIndex or request.Index,Name=request.Name,ClassName=request.ClassName,CFrame=D.components(request.CFrame),Size=request.Size,Pending=true}
        D.write(current.PendingFile,D.encode(pending))
    end
    function C.Bind(part,request,created)
        if not current then return end
        local record=current.Records[request.Key]or{}
        record.Kind,record.Index,record.Name,record.ClassName=request.Kind,request.SourceIndex or request.Index,request.Name,request.ClassName
        record.Pending=nil
        if created then record.Created=true end
        current.Records[request.Key]=record;refs[request.Key]=part
        pcall(D.tag,part,current.Token.."|"..request.Key)
    end
    function C.Save()
        if not current then return end
        for key,p in pairs(refs)do
            if D.live(p)then
                local pose,size=D.pose(p)
                current.Records[key].CFrame=pose;current.Records[key].Size=size
            end
        end
        -- Don't persist a new binding until its pose has been captured.
        for key,r in pairs(current.Records)do if not r.CFrame or not r.Size then current.Records[key]=nil end end
        sequence=sequence+1;current.Sequence=sequence;current.SavedAt=D.now()
        D.write(files[sequence%2+1],D.encode(current))
        for key in pairs(pending)do if current.Records[key]and not current.Records[key].Pending then pending[key]=nil end end
        D.write(current.PendingFile,D.encode(pending))
    end
    function C.ForgetDeleted(parts)
        if not current then return end
        local deleted={};for _,p in ipairs(parts)do if not D.live(p)then deleted[p]=true end end
        for key,p in pairs(refs)do if deleted[p]then current.Records[key]=nil;pending[key]=nil;refs[key]=nil end end
        C.Save()
    end
    function C.Deactivate()current=nil;refs={};pending={}end
    function C.Current()return current end
    return C
end

end)()
local makeReconcile=(function()
-- Read-only matching and difference planning. No Create/Delete command lives here.
return function(D,Logic)
    local R={}
    local lastYield=0
    local function step(phase,i,n)
        if i%128~=0 and i~=n then return end
        D.gate()
        if D.progress then D.progress(phase,i,n)end
        if D.yield then
            if D.clock then
                if D.clock()-lastYield>=0.004 then D.yield();lastYield=D.clock()end
            elseif i%128==0 then D.yield()end
        end
    end
    function R.Requests(data,shift,copyLogic,onlyLogic,geometry,logicBundle)
        local requests={}
        if not onlyLogic then
            for i,p in ipairs(data.Parts)do if not geometry or geometry[i]then requests[#requests+1]={Key="g:"..i,Kind="geometry",Index=i,Name=assert(Logic.GeometrySpec(p)).Name,ClassName=p.ClassName,CFrame=shift*D.cf(p.CFrame),Size=p.Size,Record=p}end;step("Подготовка геометрии",i,#data.Parts)end
        end
        local bundle=logicBundle or data.LogicBlocks
        if copyLogic and bundle then
            for i,p in ipairs(bundle.Blocks)do requests[#requests+1]={Key="l:"..i,Kind="logic",Index=i,Name=p.Name,ClassName=p.ClassName,CFrame=shift*D.cf(p.WorldCFrame),Size=p.Size,Record=p};step("Подготовка logic",i,#bundle.Blocks)end
        end
        return requests
    end
    local function compatible(c,r)
        return c.Kind==r.Kind and c.ClassName==r.ClassName and(r.Kind~="logic"or c.Name==r.Name)
    end
    function R.Match(requests,candidates,options)
        options=options or{}
        local matches,uses={},{}
        local grid,tags,spatial={},{},{}
        local function prefix(kind,class,name)return kind..":"..class..":"..(kind=="logic"and name or"")..":"end
        local function cell(v)return math.floor(v/0.1)end
        if D.position then
            for i,c in ipairs(candidates)do
                local v=D.position(c.Part)
                local key=prefix(c.Kind,c.ClassName,c.Name)..cell(v[1])..":"..cell(v[2])..":"..cell(v[3])
                grid[key]=grid[key]or{};grid[key][#grid[key]+1]=c
                if options.CheckAllOccupancy then
                    local skey=cell(v[1])..":"..cell(v[2])..":"..cell(v[3])
                    spatial[skey]=spatial[skey]or{};spatial[skey][#spatial[skey]+1]=c
                end
                if c.Tag then tags[c.Tag]=tags[c.Tag]or{};tags[c.Tag][#tags[c.Tag]+1]=c end
                step("Индексирование карты",i,#candidates)
            end
        end
        local function nearby(r,hint)
            if not D.position then return candidates end
            local own={}
            for _,c in ipairs(options.Token and tags[options.Token.."|"..r.Key]or{})do if compatible(c,r)then own[#own+1]=c end end
            if #own>0 then return own end
            local result,seen={},{}
            local function add(c)if not seen[c.Part]then result[#result+1]=c;seen[c.Part]=true end end
            local function around(pose)
                local v=D.position(pose);local x,y,z=cell(v[1]),cell(v[2]),cell(v[3])
                local root=prefix(r.Kind,r.ClassName,r.Name)
                for a=-1,1 do for b=-1,1 do for c=-1,1 do
                    local key=(x+a)..":"..(y+b)..":"..(z+c)
                    for _,candidate in ipairs((options.CheckAllOccupancy and spatial[key]or grid[root..key])or{})do add(candidate)end
                end end end
            end
            around(r.CFrame)
            if hint then around(D.cf(hint.CFrame))end
            for _,candidate in ipairs(options.Token and tags[options.Token.."|"..r.Key]or{})do add(candidate)end
            return result
        end
        for i,r in ipairs(requests)do
            D.gate()
            local exact,tagged,occupied,occupiedParts={},{},false,{}
            local hint=options.Records and options.Records[r.Key]
            local hintPose=hint and D.cf(hint.CFrame)
            local pendingHint=options.SpawnHints and options.SpawnHints[r.Key]
            local initialPose,initialSize
            if pendingHint and pendingHint.Kind==r.Kind and pendingHint.ClassName==r.ClassName and D.initialGeometry then initialPose,initialSize=D.initialGeometry(r)end
            local function positionFits(part,pose)return not options.StrictPosition or D.exactNear(part,pose)end
            for _,c in ipairs(nearby(r,hint))do
                if options.CheckAllOccupancy and(options.StrictPosition and D.exactNear(c.Part,r.CFrame)or not options.StrictPosition and D.near(c.Part,r.CFrame))then occupied=true;occupiedParts[#occupiedParts+1]=c.Part end
                if compatible(c,r)then
                    local mine=options.Token and c.Tag==options.Token.."|"..r.Key
                    if mine then tagged[#tagged+1]=c end
                    local foreign=options.Token and c.Tag and not mine
                    if(options.StrictPosition and D.exactNear(c.Part,r.CFrame)or not options.StrictPosition and D.near(c.Part,r.CFrame))then occupied=true end
                    if not foreign and((positionFits(c.Part,r.CFrame)and D.poseMatches(c.Part,r.CFrame,r.Size))or(hint and positionFits(c.Part,hintPose)and D.poseMatches(c.Part,hintPose,hint.Size))or(initialPose and positionFits(c.Part,initialPose)and D.poseMatches(c.Part,initialPose,initialSize)))then exact[#exact+1]=c end
                end
            end
            local found=#tagged>0 and tagged or exact
            local status
            if #found==0 then status=((hint and not options.AllowMissingRecorded)or occupied)and"Unresolved"or"Missing"
            elseif #found==1 then status="Matched"
            else status="Ambiguous"end
            local entry={Key=r.Key,Request=r,Status=status,Candidates=found,Part=#found==1 and found[1].Part or nil,OccupiedParts=options.CheckAllOccupancy and occupiedParts or nil}
            matches[r.Key]=entry
            for _,c in ipairs(found)do uses[c.Part]=(uses[c.Part]or 0)+1 end
            step("Сопоставление построенного",i,#requests)
        end
        -- Reject many-to-one assignment, even when each individual search had one hit.
        for _,m in pairs(matches)do
            if m.Part and uses[m.Part]>1 then m.Status="Ambiguous";m.Part=nil end
        end
        return matches
    end
    local function recoveryMatch(requests,candidates,checkpoint,crossServer)
        assert(D.exactNear,"Recovery position validator missing")
        local matches=R.Match(requests,candidates,{Token=checkpoint.Token,Records=checkpoint.Records,SpawnHints=crossServer and checkpoint.RecoveryPending or nil,CheckAllOccupancy=true,AllowMissingRecorded=crossServer,StrictPosition=true})
        for _,r in ipairs(requests)do
            local m=matches[r.Key]
            if m.Status=="Matched"and r.Kind=="geometry"and D.geometryMatches and not D.geometryMatches(m.Part,r.Record)then
                m.Status="Unresolved";m.Part=nil;m.Reason="Class/Shape/Style differs"
            end
        end
        -- Symmetric staged geometry can be assigned one-to-one if every edge
        -- is valid and the physical candidates are observably interchangeable.
        -- Surplus duplicates and non-equivalent objects stay ambiguous.
        if D.recoveryEquivalent and D.geometryMatches then
            local byPart,eligible={},{}
            for i,r in ipairs(requests)do
                local m=matches[r.Key]
                if r.Kind=="geometry"and(m.Status=="Matched"or m.Status=="Ambiguous")and #m.Candidates>0 then
                    eligible[r.Key]=true
                    for _,c in ipairs(m.Candidates)do byPart[c.Part]=byPart[c.Part]or{};byPart[c.Part][#byPart[c.Part]+1]=r.Key end
                end
                step("Проверка совпадений",i,#requests)
            end
            local visited={}
            for i,r in ipairs(requests)do if eligible[r.Key]and not visited[r.Key]then
                local keys,parts,partSet={r.Key},{},{}
                visited[r.Key]=true;local cursor=1
                while cursor<=#keys do
                    local key=keys[cursor];cursor=cursor+1
                    for _,c in ipairs(matches[key].Candidates)do if not partSet[c.Part]then
                        partSet[c.Part]=true;parts[#parts+1]=c.Part
                        for _,other in ipairs(byPart[c.Part]or{})do if not visited[other]then visited[other]=true;keys[#keys+1]=other end end
                    end end
                    step("Проверка группы",cursor,#keys)
                end
                local interchangeable=#keys>1 and #keys<=128 and #parts<=#keys and(crossServer or #parts==#keys)
                if interchangeable then
                    for _,key in ipairs(keys)do
                        local m=matches[key]
                        if not crossServer and checkpoint.Records[key]and checkpoint.Records[key].Pending then interchangeable=false;break end
                        if #m.Candidates~=#parts then interchangeable=false;break end
                        for _,c in ipairs(m.Candidates)do if not D.geometryMatches(c.Part,m.Request.Record)or not D.recoveryEquivalent(parts[1],c.Part)then interchangeable=false;break end end
                        if not interchangeable then break end
                    end
                end
                if interchangeable then
                    table.sort(keys,function(a,b)return matches[a].Request.Index<matches[b].Request.Index end)
                    for i,key in ipairs(keys)do
                        local m=matches[key];m.Part=parts[i];m.Status=m.Part and"Matched"or"Missing";m.EquivalentGeometryGroup=true
                    end
                end
            end;step("Сопоставление групп",i,#requests)end
        end
        local claimed={}
        for key,m in pairs(matches)do if m.Status=="Matched"then claimed[m.Part]=key end end
        for i,r in ipairs(requests)do
            local m=matches[r.Key]
            if m.Status=="Unresolved"and not m.Reason and #m.Candidates==0 then
                local occupied=m.OccupiedParts or{}
                local consumed=#occupied>0
                for _,p in ipairs(occupied)do if not claimed[p]then consumed=false;break end end
                if consumed and(crossServer or not(checkpoint.Records and checkpoint.Records[r.Key]))then
                    m.Status="Missing";m.Part=nil;m.ConsumedOccupancy=true
                end
            end
            if not crossServer and checkpoint.IncompleteMetadata and m.Status=="Missing"then m.Status="Unresolved";m.Reason="Checkpoint metadata incomplete"end
            if not crossServer and m.Status=="Unresolved"and not m.Reason and #m.Candidates==0 and checkpoint.Records[r.Key]then
                m.Reason=checkpoint.Records[r.Key].Pending and"Current-server Create unconfirmed"or"Recorded block not found in loaded map"
            end
            step("Проверка отсутствующих",i,#requests)
        end
        return matches
    end
    function R.RecoverMatch(requests,candidates,checkpoint)
        assert(checkpoint.RecoveryOnly and checkpoint.JobId~=checkpoint.RecoveryJobId,"Cross-server recovery requires a checked old checkpoint")
        return recoveryMatch(requests,candidates,checkpoint,true)
    end
    function R.ResumeMatch(requests,candidates,checkpoint)
        assert(not checkpoint.RecoveryOnly,"Old-server checkpoint cannot resume directly")
        return recoveryMatch(requests,candidates,checkpoint,false)
    end
    local function brief(value)
        if type(value)=="string"and #value>160 then return {Type="string",Bytes=#value,Prefix=string.sub(value,1,80)}end
        if value==nil then return {Type="nil"}end
        return value
    end
    -- A missing acknowledgment never proves a Create was rejected. Defer only
    -- explicitly accepted pending geometry; never silently retry or omit logic.
    function R.ResumePlan(requests,matches,checkpoint,accepted)
        local deferred,blocked,offered={},{},{}
        for i,r in ipairs(requests)do
            D.gate()
            local m=assert(matches[r.Key],"Missing reconciliation result: "..r.Key)
            local hint=checkpoint.Records and checkpoint.Records[r.Key]
            if m.Status=="Matched"or(m.Status=="Missing"and not checkpoint.IncompleteMetadata)then
                -- Ordinary matched/missing slots retain the existing behavior.
            elseif m.Status=="Unresolved"and r.Kind=="geometry"and hint and hint.Pending and not checkpoint.IncompleteMetadata then
                if accepted and accepted[r.Key]then deferred[r.Index]=r.Key
                else offered[#offered+1]={Key=r.Key,Status=m.Status,Index=r.Index,Name=r.Name,Reason="Create sent, acknowledgment missing"}end
            else blocked[#blocked+1]={Key=r.Key,Status=m.Status,Name=r.Name,Reason=m.Reason}end
            step("Проверка продолжения",i,#requests)
        end
        return{DeferredGeometry=deferred,Offered=offered,Blocked=blocked,CanContinue=#offered==0 and #blocked==0}
    end
    function R.Scan(data,shift,copyLogic,candidates,options)
        options=options or{}
        local requests=R.Requests(data,shift,copyLogic,options.OnlyLogic,options.Geometry,options.LogicBundle)
        local matches=options.RecoveryCheckpoint and R.RecoverMatch(requests,candidates,options.RecoveryCheckpoint)or R.Match(requests,candidates,options)
        local scan={Matches=matches,Rows={},Counts={Matched=0,Missing=0,Ambiguous=0,Unresolved=0,Differences=0},Shift=shift,Skipped=options.Skipped or{}}
        local function row(m,op,expected,actual,args,check,prepare)
            scan.Rows[#scan.Rows+1]={Id=m.Key.."/"..op,Key=m.Key,Kind=m.Request.Kind,Index=m.Request.Index,Name=m.Request.Name,Property=op,Status=m.Status,Expected=brief(expected),Actual=brief(actual),Part=m.Part,Request=m.Request,Args=args,Check=check,Prepare=prepare}
            if args then scan.Counts.Differences=scan.Counts.Differences+1 end
        end
        for i,r in ipairs(requests)do
            D.gate()
            local m=matches[r.Key]
            scan.Counts[m.Status]=scan.Counts[m.Status]+1
            if m.Status~="Matched"then row(m,m.Status,nil,nil)
            elseif r.Kind=="geometry"then
                local p=m.Part
                if D.geometryMatches and not D.geometryMatches(p,r.Record)then
                    local spec=assert(Logic.GeometrySpec(r.Record))
                    row(m,"Class/Shape/Style",{ClassName=r.ClassName,Shape=spec.Shape,TrussStyle=r.Record.TrussStyle or spec.TrussStyle},D.geometryRead(p,"GeometryKind"))
                    scan.Counts.Differences=scan.Counts.Differences+1
                end
                if not D.poseMatches(p,r.CFrame,r.Size)then
                    row(m,"Move",{CFrame=D.pack(r.CFrame),Size=r.Size},D.geometryRead(p,"Move"),{n=2,"Move",{{p,r.CFrame,D.vec(r.Size)}}},function()return D.poseMatches(p,r.CFrame,r.Size)end)
                end
                local specs={
                    {"Color",r.Record.Color,D.color(r.Record.Color)},
                    {"Material",r.Record.Material,r.Record.Material},
                    {"Transparency",r.Record.Transparency,tostring(r.Record.Transparency)},
                    {"CanCollide",r.Record.CanCollide,r.Record.CanCollide},
                    {"CastShadow",r.Record.CastShadow,r.Record.CastShadow},
                    {"Breakable",r.Record.Breakable,r.Record.Breakable},
                    {"Neutral",r.Record.Neutral,r.Record.Neutral},
                }
                for _,s in ipairs(specs)do
                    local name,expected,payload=s[1],s[2],s[3]
                    if expected~=nil then
                        local actual=D.geometryRead(p,name)
                        if not Logic.Equal(actual,expected)then
                            local args={n=3,name,{p},payload}
                            if name=="CanCollide"or name=="CastShadow"then args={n=4,"Collide",{p},name=="CastShadow"and true or nil,payload}end
                            row(m,name,expected,actual,args,function()return Logic.Equal(D.geometryRead(p,name),expected)end)
                        end
                    end
                end
            else
                local p=m.Part
                -- Audit does not allocate compressed payloads for hundreds of Dicts.
                local plan=Logic.Plan(r.Record,shift,false)
                for _,v in ipairs(plan)do
                    if not D.logicMatches(p,v,Logic)then
                        local args={n=4,"LogicProp",{p},v.Command,v.Value}
                        local prepare
                        if v.Command=="Dict"then prepare=function()args[4]=D.compress(v.Expected)end end
                        row(m,"LogicProp:"..v.Command,v.Expected,D.logicRead(p,v),args,function()return D.logicMatches(p,v,Logic)end,prepare)
                    end
                end
                local input,output=r.Record.Attributes.I or"",r.Record.Attributes.O or""
                local actual={p:GetAttribute("I")or"",p:GetAttribute("O")or""}
                if actual[1]~=input or actual[2]~=output then
                    row(m,"Inputs",{input,output},actual,{n=4,"Inputs",{p},input,output},function()return(p:GetAttribute("I")or"")==input and(p:GetAttribute("O")or"")==output end)
                end
            end
            step("Сравнение настроек",i,#requests)
        end
        return scan
    end
    function R.Report(scan)
        local rows={}
        for _,r in ipairs(scan.Rows)do rows[#rows+1]={Id=r.Id,Key=r.Key,Name=r.Name,Property=r.Property,Status=r.Status,Expected=r.Expected,Actual=r.Actual,Repairable=r.Args~=nil}end
        return {Counts=scan.Counts,Rows=rows,Skipped=scan.Skipped}
    end
    function R.Repair(scan,selected)
        local actions={}
        -- Complete preflight before applying the first selected field.
        for id,enabled in pairs(selected)do
            if enabled then
                local key=id:match("^([^/]+)/")
                local m=scan.Matches[key]
                assert(m and m.Status=="Matched","Выбранный блок не найден однозначно: "..tostring(key))
                assert(D.live(m.Part),"Выбранный блок исчез: "..tostring(key))
            end
        end
        for _,r in ipairs(scan.Rows)do
            if selected[r.Id]then
                assert(r.Args and r.Check,"Расхождение нельзя исправить настройкой: "..r.Id)
                if r.Property=="LogicProp:Dict"and r.Name=="Moveset"then
                    local expected=r.Request.Record.Attributes.MoveName
                    assert(r.Part:GetAttribute("MoveName")==expected or selected[r.Key.."/LogicProp:MoveName"],"Для Dict выбери также MoveName: "..r.Key)
                end
                if r.Prepare then r.Prepare()end
                actions[#actions+1]=r
            end
        end
        local applied=0
        for _,a in ipairs(actions)do
            D.gate()
            assert(D.live(a.Part),"Блок исчез перед применением: "..a.Id)
            if not a.Check()then D.apply(a.Id,a.Args,a.Check)end
            applied=applied+1;D.progress("Восстановление выбранных настроек",applied,#actions)
        end
        return {Success=true,Applied=applied,Created=0,Deleted=0}
    end
    return R
end

end)()
local makeTransfer=(function()
-- Pure transfer engine. Roblox acquisition, networking and UI live in Runtime.
return function(D,Logic)
    local T={}
    local function finite(v)return type(v)=="number" and v==v and math.abs(v)<math.huge end
    function T.CheckCount(parts,logic,maxObjects)
        if maxObjects==nil then maxObjects=0 end
        assert(finite(maxObjects)and maxObjects>=0 and maxObjects%1==0,"MaxObjects must be a non-negative integer; 0 disables the count limit")
        local total=parts+logic
        assert(maxObjects==0 or total<=maxObjects,"Map object limit exceeded: "..total.." > "..maxObjects.." (geometry="..parts..", logic="..logic.."). Change the object limit in Options; no truncated save was written.")
        return total
    end
    local function tuple(v,n)
        assert(type(v)=="table" and #v==n,"Invalid vector length")
        for i=1,n do assert(finite(v[i]),"Invalid vector component")end
    end
    function T.Validate(data,options)
        options=options or{}
        local plan={Geometry={},GeometryDefaults={},Decals={},Skipped={},SkippedParts=0,SkippedDecals=0,SkippedSettings=0,Parts=0}
        local function skipped(kind,index,reason,record)
            assert(options.SkipUnsupportedParts,reason)
            plan.Skipped[#plan.Skipped+1]={Kind=kind,Index=index,Reason=reason,ClassName=record and record.ClassName,Shape=record and record.Shape,PartIndex=record and record.PartIndex}
            local key=kind=="geometry"and"SkippedParts"or"SkippedDecals"
            plan[key]=plan[key]+1
        end
        assert(type(data)=="table" and type(data.Parts)=="table","Missing Parts")
        local logicCount=type(data.LogicBlocks)=="table"and type(data.LogicBlocks.Blocks)=="table"and #data.LogicBlocks.Blocks or 0
        T.CheckCount(#data.Parts,logicCount,options.MaxObjects)
        assert(data.UseWorldCoordinates==true,"Only world-coordinate .autov2 files are supported")
        for i,p in ipairs(data.Parts)do
            local label="Part "..i
            assert(type(p)=="table",label..": invalid record")
            local spec,reason=Logic.GeometrySpec(p)
            local unsupported=not spec and(label..": "..reason)or nil
            tuple(p.CFrame,12);tuple(p.Size,3);tuple(p.Color,3)
            for _,x in ipairs(p.Size)do assert(x>0,label..": non-positive size")end
            for _,x in ipairs(p.Color)do assert(x>=0 and x<=1,label..": invalid color")end
            assert(type(p.Material)=="string" and D.materialExists(p.Material),label..": invalid material")
            if not(finite(p.Transparency) and p.Transparency>=0 and p.Transparency<=1)then
                unsupported=unsupported or(label..": invalid transparency ("..tostring(p.Transparency).."; expected finite number in [0, 1])")
            end
            if(p.Reflectance or 0)~=0 then unsupported=unsupported or(label..": no observed setter for Reflectance")end
            assert(type(p.CanCollide)=="boolean",label..": invalid collision flag")
            for _,key in ipairs({"CastShadow","Breakable","Neutral"})do
                assert(p[key]==nil or type(p[key])=="boolean",label..": invalid "..key)
            end
            if unsupported then skipped("geometry",i,unsupported,p)
            else
                plan.Geometry[i]=true;plan.Parts=plan.Parts+1
                if spec.TrussStyle and p.TrussStyle==nil then plan.GeometryDefaults[#plan.GeometryDefaults+1]={Index=i,Property="TrussStyle",Value=spec.TrussStyle,Reason="Not captured in legacy save; using measured native default"}end
            end
        end
        for i,d in ipairs(data.Decals or {})do
            assert(type(d.PartIndex)=="number" and d.PartIndex%1==0 and data.Parts[d.PartIndex],"Invalid decal parent")
            -- The measured Spawn Create reproduces its default decal. There is
            -- no captured arbitrary-decal setter; fail before mutating anything.
            local reason
            if not plan.Geometry[d.PartIndex]then reason="Parent geometry was skipped"
            elseif not(data.Parts[d.PartIndex].ClassName=="SpawnLocation" and d.Texture=="rbxasset://textures/SpawnLocation.png" and d.Face=="Top" and (d.Transparency or 0)==0)then reason="No measured server contract for this decal"end
            if d.Color3 then tuple(d.Color3,3);if not Logic.Equal(d.Color3,{1,1,1})then reason=reason or"Non-default spawn decal color"end end
            if reason then skipped("decal",i,reason,d)else plan.Decals[#plan.Decals+1]=d end
        end
        if data.LogicBlocks then
            local notes,bundle,settings=Logic.Validate(data.LogicBlocks,{SkipUnsupportedSettings=options.SkipUnsupportedParts})
            plan.LogicBundle,plan.CapturedOnly=bundle,notes
            plan.SkippedSettings=#settings
            for _,entry in ipairs(settings)do plan.Skipped[#plan.Skipped+1]=entry end
        end
        return true,plan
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
    local function command(label,args,predicate,allowUnconfirmed)
        D.gate();return D.apply(label,args,predicate,allowUnconfirmed)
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
    function T.Build(data,transform,copyLogic,options)
        options=options or{}
        local _,preflight=T.Validate(data,options)
        preflight.DeferredGeometry={};preflight.DeferredParts=0;preflight.DeferredDecals=0
        if options.DeferredGeometry then
            assert(options.Resume and not options.SettingsOnly,"Deferral is available only for an explicit Resume")
            for index,key in pairs(options.DeferredGeometry)do
                assert(type(index)=="number"and index%1==0 and data.Parts[index]and key=="g:"..index,"Invalid deferred geometry slot")
                if preflight.Geometry[index]then
                    preflight.Geometry[index]=nil;preflight.Parts=preflight.Parts-1
                    preflight.DeferredParts=preflight.DeferredParts+1
                    preflight.DeferredGeometry[#preflight.DeferredGeometry+1]={Index=index,Key=key,Reason="Unconfirmed Create explicitly deferred; no retry sent"}
                end
            end
            local decals={}
            for _,d in ipairs(preflight.Decals)do
                if options.DeferredGeometry[d.PartIndex]then preflight.DeferredDecals=preflight.DeferredDecals+1
                else decals[#decals+1]=d end
            end
            preflight.Decals=decals
        end
        if D.preflight then D.preflight(preflight)end
        local bundle=copyLogic and preflight.LogicBundle or nil
        -- Validate/encode every Dict before the first Create.
        local plans={}
        if bundle then for i,b in ipairs(bundle.Blocks)do D.gate();plans[i]=Logic.Plan(b,transform)end end
        local requests={}
        if not options.SettingsOnly then
        for i,p in ipairs(data.Parts)do if preflight.Geometry[i]then requests[#requests+1]={Key="g:"..i,SourceIndex=i,Kind="geometry",Name=assert(Logic.GeometrySpec(p)).Name,ClassName=p.ClassName,CFrame=transform*D.cf(p.CFrame),Size=p.Size,Record=p}end end
        end
        D.progress("Создание геометрии",0,#requests)
        local acquire=D.acquire or D.createMany
        local geometry=acquire(requests)
        local entries,geometryByIndex={},{}
        for i,r in ipairs(requests)do
            assert(not D.geometryMatches or D.geometryMatches(geometry[i],r.Record),"Created/reused geometry class, shape or style differs: g:"..r.SourceIndex)
            entries[i]={Part=geometry[i],CFrame=r.CFrame,Size=r.Size,Record=r.Record,SourceIndex=r.SourceIndex}
            geometryByIndex[r.SourceIndex]=geometry[i]
        end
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
        for _,d in ipairs(not options.SettingsOnly and preflight.Decals or{})do
            assert(D.await(function()return D.decalMatches(geometryByIndex[d.PartIndex],d)end),"Spawn decal differs from the save")
        end
        local logicParts={}
        local settingsTotal,settingsApplied,settingsSkipped,unconfirmed=0,0,0,0
        if bundle then
            local failedAttributes,requiredNames={},{}
            for _,r in ipairs(bundle.References or{})do requiredNames[r.TargetSourceId]=true end
            local function skipSetting(e,reason,issue)
                D.gate()
                assert(not D.live or D.live(e.Part),"Logic block disappeared before property skip: l:"..e.Index)
                assert(not(e.Plan.Attribute=="MoveNameFt"and requiredNames[bundle.Blocks[e.Index].SourceId]),"Server did not confirm name required by CustomChar reference: l:"..e.Index)
                local actual=D.logicRead and D.logicRead(e.Part,e.Plan)
                local entry={Kind="logic-setting",Index=e.Index,Name=e.Name,Attribute=e.Plan.Attribute or e.Plan.SoundProperty or"Destination",Command=e.Plan.Command,Value=e.Plan.Expected,Actual=not D.logicRead and{Type="unavailable"}or(actual==nil and{Type="nil"}or actual),Reason=reason,DuringBuild=true,Issue=issue}
                e.Plan.Skipped=true
                failedAttributes[e.Index]=failedAttributes[e.Index]or{}
                if e.Plan.Attribute then failedAttributes[e.Index][e.Plan.Attribute]=true end
                preflight.Skipped[#preflight.Skipped+1]=entry
                preflight.SkippedSettings=preflight.SkippedSettings+1;settingsSkipped=settingsSkipped+1
                if D.skipped then D.skipped(entry,preflight.SkippedSettings)end
            end
            local logicRequests={}
            for i,b in ipairs(bundle.Blocks)do logicRequests[i]={Key="l:"..i,SourceIndex=i,Kind="logic",Name=b.Name,ClassName=b.ClassName,CFrame=transform*D.cf(b.WorldCFrame),Size=b.Size,Record=b}end
            D.progress("Создание logic blocks",0,#logicRequests)
            logicParts=acquire(logicRequests)
            local le={}
            for i,b in ipairs(bundle.Blocks)do le[i]={Part=logicParts[i],CFrame=logicRequests[i].CFrame,Size=b.Size,Record=b}end
            local disconnect={}
            if not options.SettingsOnly then for _,e in ipairs(le)do
                if not(options.Resume and D.reused and D.reused(e.Part))then disconnect[#disconnect+1]=e end
            end end
            for _,chunk in ipairs(chunks(disconnect))do
                command("Disconnect inputs",{n=4,"Inputs",selection(chunk),"",""},function()
                    for _,e in ipairs(chunk)do if (e.Part:GetAttribute("I")or"")~="" or (e.Part:GetAttribute("O")or"")~=""then return false end end
                    return true
                end)
            end
            if not options.SettingsOnly then move(le)end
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
                        local active={}
                        for _,e in ipairs(chunk)do
                            if e.Name=="Moveset"and e.Plan.Attribute=="Dict"and failedAttributes[e.Index]and failedAttributes[e.Index].MoveName then
                                skipSetting(e,"MoveName was not confirmed; dependent Dict was not applied")
                            else active[#active+1]=e end
                        end
                        if #active>0 then
                        local p=active[1].Plan
                        D.progress("Заполнение ID и настроек: "..p.Command,settingsApplied+settingsSkipped,settingsTotal)
                        local confirmed,issue=command("LogicProp "..p.Command,{n=4,"LogicProp",selection(active),p.Command,p.Value},function()
                            for _,e in ipairs(active)do if not D.logicMatches(e.Part,e.Plan,Logic)then return false end end
                            return true
                        end,options.SkipUnsupportedParts==true)
                        if confirmed==false then
                            assert(options.SkipUnsupportedParts,"Server did not confirm property")
                            for _,e in ipairs(active)do
                                D.gate()
                                if D.logicMatches(e.Part,e.Plan,Logic)then settingsApplied=settingsApplied+1
                                else
                                    unconfirmed=unconfirmed+1
                                    skipSetting(e,"Property was not confirmed within retry budget",issue)
                                end
                            end
                        else settingsApplied=settingsApplied+#active end
                        end
                        D.progress("Заполнение ID и настроек: "..chunk[1].Plan.Command,settingsApplied+settingsSkipped,settingsTotal)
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
            if D.geometryMatches and not D.geometryMatches(e.Part,e.Record)then changed("geometry",e.SourceIndex,e.Record.ClassName,"Class/Shape/Style")end
            if not D.poseMatches(e.Part,e.CFrame,e.Size)then changed("geometry",e.SourceIndex,e.Record.ClassName,"CFrame/Size")end
            for _,spec in ipairs(specs)do if not Logic.Equal(spec[3](e.Part),spec[4](e.Record))then changed("geometry",e.SourceIndex,e.Record.ClassName,spec[1])end end
            for _,key in ipairs({"Breakable","CastShadow","Neutral"})do
                if e.Record[key]~=nil then
                    local actual
                    if key=="Breakable"then actual=D.isBreakable(e.Part)else actual=e.Part[key]end
                    if actual~=e.Record[key]then changed("geometry",e.SourceIndex,e.Record.ClassName,key)end
                end
            end
        end
        if bundle then
            for i,b in ipairs(bundle.Blocks)do
                D.gate();local part=logicParts[i]
                if not D.poseMatches(part,transform*D.cf(b.WorldCFrame),b.Size)then changed("logic",i,b.Name,"CFrame/Size")end
                for _,p in ipairs(plans[i])do if not p.Skipped and not D.logicMatches(part,p,Logic)then changed("logic",i,b.Name,p.Command)end end
                if (part:GetAttribute("I")or"")~=(b.Attributes.I or"")or(part:GetAttribute("O")or"")~=(b.Attributes.O or"")then changed("logic",i,b.Name,"Inputs")end
            end
        end
        D.progress("Финальная проверка свойств",#entries+#logicParts,#entries+#logicParts)
        return {Parts=#geometry,LogicBlocks=#logicParts,GeometryDefaults=preflight.GeometryDefaults,SettingsVerified=settingsApplied,SettingsExpected=settingsTotal,SettingsProcessed=settingsApplied+settingsSkipped,UnconfirmedSettings=unconfirmed,SkippedDuringBuild=settingsSkipped,CapturedOnly=bundle and preflight.CapturedOnly or{},Success=#changes==0,CompletedWithChanges=#changes>0,Changes=changes,Skipped=preflight.Skipped,SkippedParts=preflight.SkippedParts,SkippedDecals=preflight.SkippedDecals,SkippedSettings=preflight.SkippedSettings,DeferredGeometry=preflight.DeferredGeometry,DeferredParts=preflight.DeferredParts,DeferredDecals=preflight.DeferredDecals,Complete=preflight.DeferredParts+preflight.SkippedParts+preflight.SkippedDecals+preflight.SkippedSettings==0 and #changes==0,Partial=preflight.SkippedParts+preflight.SkippedDecals+preflight.SkippedSettings+preflight.DeferredParts>0}
    end
    return T
end


end)()
local makeSelection=(function()
-- Client selection is independent of native editor selection and never reparents parts.
return function(D)
    local S={Selected={},Found={},Revision=0}
    local function finite(v)return type(v)=="number"and v==v and math.abs(v)<math.huge end
    local function check()
        if D.gate then D.gate()end
    end
    function S.Prune()
        for p in pairs(S.Selected)do if not D.live(p)then S.Selected[p]=nil;S.Revision=S.Revision+1 end end
        local found={};for _,p in ipairs(S.Found)do if D.live(p)then found[#found+1]=p end end;S.Found=found
    end
    function S.List()
        S.Prune()
        local out={};for p in pairs(S.Selected)do out[#out+1]=p end
        return out
    end
    function S.Find(entries,filter)
        filter=filter or{}
        assert(filter.Scope==nil or filter.Scope=="Map"or filter.Scope=="Radius"or filter.Scope=="Build","Unknown scope")
        if filter.Scope=="Radius"then
            assert(finite(filter.Radius)and filter.Radius>0,"Radius must be positive")
            assert(filter.Center and #filter.Center==3,"Radius center missing")
        end
        if filter.Transparency~=nil then assert(finite(filter.Transparency)and filter.Transparency>=0 and filter.Transparency<=1,"Invalid transparency")end
        if filter.Color then for i=1,3 do assert(finite(filter.Color[i])and filter.Color[i]>=0 and filter.Color[i]<=1,"Invalid color")end end
        local out,seen={},{}
        for i,e in ipairs(entries)do
            check()
            local p=e.Part
            if not seen[p]and D.live(p)then
                seen[p]=true
                local kind=e.Kind=="logic"and("Logic:"..e.Name)or e.ClassName
                local types=filter.Types
                local ok=not types or types[kind]or(e.Kind=="logic"and types.Logic)or(e.Kind=="geometry"and types.Geometry)
                if filter.Scope=="Build"then ok=ok and filter.BuildParts and filter.BuildParts[p]end
                if ok and filter.Scope=="Radius"then
                    local pos=D.position(p);local sum=0
                    for n=1,3 do sum=sum+(pos[n]-filter.Center[n])^2 end
                    ok=sum<=filter.Radius^2
                end
                if ok and filter.Material then ok=D.read(p,"Material")==filter.Material end
                if ok and filter.Transparency~=nil then ok=math.abs(D.read(p,"Transparency")-filter.Transparency)<0.001 end
                if ok and filter.CanCollide~=nil then ok=D.read(p,"CanCollide")==filter.CanCollide end
                if ok and filter.Color then
                    local c=D.read(p,"Color")
                    for n=1,3 do if math.abs(c[n]-filter.Color[n])>1/255+1e-6 then ok=false end end
                end
                if ok then out[#out+1]=p end
            end
            if i%100==0 and D.yield then D.yield()end
        end
        S.Found=out
        return out
    end
    -- Inversion is relative to the current search, preserving selections outside it.
    function S.Change(mode)
        assert(mode=="Replace"or mode=="Add"or mode=="Remove"or mode=="Invert"or mode=="Clear","Unknown selection action")
        if mode=="Clear"or mode=="Replace"then S.Selected={}end
        if mode~="Clear"then for _,p in ipairs(S.Found)do if D.live(p)then
            if mode=="Remove"then S.Selected[p]=nil
            elseif mode=="Invert"then S.Selected[p]=not S.Selected[p]or nil
            else S.Selected[p]=true end
        end end end
        S.Revision=S.Revision+1;S.Prune()
        return S.List()
    end
    function S.Duplicates(entries,key)
        local groups,duplicates={},{}
        for i,e in ipairs(entries)do
            check()
            if D.live(e.Part)then
                local k=key(e);local group=groups[k]
                if not group then groups[k]={e.Part}else group[#group+1]=e.Part end
            end
            if i%100==0 and D.yield then D.yield()end
        end
        for _,g in pairs(groups)do if #g>1 then duplicates[#duplicates+1]=g end end
        return duplicates
    end
    return S
end

end)()
local makeSelectionUI=(function()
-- Selection actions use measured absolute setters; no native tool state is changed.
return function(D,Logic)
    local state,body=D.state,D.body
    local S=makeSelection({live=D.live,gate=D.gate,yield=function()task.wait()end,
        position=function(p)return{p.Position.X,p.Position.Y,p.Position.Z}end,
        read=function(p,k)if k=="Material"then return p.Material.Name elseif k=="Color"then return{p.Color.R,p.Color.G,p.Color.B}else return p[k]end end})
    local function w(class,text,x,y,width,height)return D.widget(body,class,text,x,y,width,height)end
    local function button(text,x,y,width,height,fn)
        local b=w("TextButton",text,x,y,width,height);D.connect(b.MouseButton1Click,D.idle(fn));return b
    end
    local function box(text,hint,x,y,width)
        local b=w("TextBox",text,x,y,width,32);b.PlaceholderText=hint;b.ClearTextOnFocus=false;return b
    end
    local function trim(s)return s:match("^%s*(.-)%s*$")end
    local function number(s,label,minimum,maximum)
        local n=tonumber(trim(s));assert(n and n==n and n>=minimum and n<=maximum,label);return n
    end
    local function triple(s,label,minimum,maximum)
        local a={};for item in string.gmatch(s,"[^,]+")do a[#a+1]=number(item,label,minimum,maximum)end
        assert(#a==3,label);return a
    end
    local types={Part=true,WedgePart=true,TrussPart=true,SpawnLocation=true,Logic=true}
    local scope="Map"
    local scopeButton
    local radius=box("100","Радиус, studs",252,0,242)
    scopeButton=button("Область: вся карта",0,0,244,32,function()
        scope=({Map="Radius",Radius="Build",Build="Map"})[scope]
        scopeButton.Text="Область: "..({Map="вся карта",Radius="радиус от игрока",Build="текущая постройка"})[scope]
    end)
    local y=42
    local names={"Part","WedgePart","TrussPart","SpawnLocation","Logic"}
    local logicNames={};for name in pairs(Logic.Mappings)do logicNames[#logicNames+1]=name end;table.sort(logicNames)
    for _,name in ipairs(logicNames)do names[#names+1]="Logic:"..name end
    for i,key in ipairs(names)do
        local label=key=="Logic"and"Все logic"or key:gsub("Logic:","")
        local b
        b=button((types[key]and"[✓] "or"[ ] ")..label,((i-1)%3)*166,y+math.floor((i-1)/3)*30,160,26,function()
            if key=="Logic"then
                types.Logic=not types.Logic
            else
                types[key]=not types[key]
                if key:sub(1,6)=="Logic:"then
                    -- Individual choices must not be hidden by the all-logic flag.
                    types.Logic=false
                end
            end
            for _,child in ipairs(body:GetChildren())do if child:GetAttribute("SelectionType")then
                local k=child:GetAttribute("SelectionType");local name=k=="Logic"and"Все logic"or k:gsub("Logic:","")
                child.Text=(types[k]and"[✓] "or"[ ] ")..name
            end end
        end)
        b:SetAttribute("SelectionType",key)
    end
    y=y+math.ceil(#names/3)*30+8
    local material=box("","Материал: пусто — любой",0,y,244)
    local rgb=box("","Цвет R,G,B: 0–255",252,y,242);y=y+40
    local transparency=box("","Прозрачность: пусто / 0–1",0,y,244)
    local collide="Any";local collision
    collision=button("Коллизия: любая",252,y,242,32,function()
        collide=({Any="Yes",Yes="No",No="Any"})[collide];collision.Text="Коллизия: "..({Any="любая",Yes="да",No="нет"})[collide]
    end);y=y+40
    local counts=w("TextLabel","Найдено: 0 · выделено: 0",0,y,494,36);counts.BackgroundTransparency=1;y=y+42
    local adornments,previewModel,pendingMove
    local function clearPreview()if previewModel then previewModel:Destroy();previewModel=nil end;pendingMove=nil end
    local function clearHighlights()if adornments then adornments:Destroy();adornments=nil end end
    local function refresh()
        clearPreview();clearHighlights()
        local list=S.List();adornments=Instance.new("Folder");adornments.Name="ZeroJJSSelection";adornments.Parent=workspace
        for i=1,math.min(#list,250)do
            local a=Instance.new("SelectionBox");a.Adornee=list[i];a.Color3=Color3.fromRGB(70,220,255);a.SurfaceTransparency=1;a.LineThickness=0.035;a.Parent=adornments
        end
        counts.Text="Найдено: "..#S.Found.." · выделено: "..#list.." · рамок: "..math.min(#list,250)
        state.selection=S.Selected
    end
    local function find()
        local filter={Types=types,Scope=scope}
        if scope=="Radius"then
            local root=assert(D.player.Character and D.player.Character:FindFirstChild("HumanoidRootPart"),"Персонаж не загружен")
            filter.Center={root.Position.X,root.Position.Y,root.Position.Z};filter.Radius=number(radius.Text,"Укажи радиус 0.1–100000",0.1,100000)
        elseif scope=="Build"then
            filter.BuildParts={}
            for p in pairs(state.currentBuildParts)do if D.live(p)then filter.BuildParts[p]=true else state.currentBuildParts[p]=nil end end
        end
        if trim(material.Text)~=""then assert(Enum.Material[trim(material.Text)],"Неизвестный материал");filter.Material=trim(material.Text)end
        if trim(rgb.Text)~=""then filter.Color=triple(rgb.Text,"Цвет: три числа 0–255",0,255);for i=1,3 do filter.Color[i]=filter.Color[i]/255 end end
        if trim(transparency.Text)~=""then filter.Transparency=number(transparency.Text,"Прозрачность 0–1",0,1)end
        if collide~="Any"then filter.CanCollide=collide=="Yes"end
        return S.Find(D.candidates(),filter)
    end
    button("Найти",0,y,160,34,function()D.run("Поиск блоков",function()find();refresh();return{Found=#S.Found,Selected=#S.List()}end)end)
    button("Выделить",166,y,160,34,function()D.run("Выделение",function()find();S.Change("Replace");refresh();return{Selected=#S.List()}end)end)
    button("Добавить",332,y,162,34,function()D.run("Выделение",function()find();S.Change("Add");refresh();return{Selected=#S.List()}end)end);y=y+42
    button("Снять всё",0,y,160,34,function()S.Change("Clear");refresh()end)
    button("Убрать найденные",166,y,160,34,function()D.run("Снятие выделения",function()find();S.Change("Remove");refresh()end)end)
    button("Инвертировать",332,y,162,34,function()D.run("Инверсия",function()find();S.Change("Invert");refresh()end)end);y=y+44
    local saveName=box("","Имя .autov2 (пусто — авто)",0,y,244)
    button("Сохранить выделенное",252,y,242,32,function()
        local list=S.List();assert(#list>0,"Ничего не выделено")
        local selected={};for _,p in ipairs(list)do selected[p]=true end
        D.save(selected,saveName.Text)
    end);y=y+44
    local propertyNames={"Color","Material","Transparency","CanCollide","CastShadow","Breakable"}
    local propertyIndex=1;local property
    property=button("Свойство: Color",0,y,244,32,function()propertyIndex=propertyIndex%#propertyNames+1;property.Text="Свойство: "..propertyNames[propertyIndex]end)
    local value=box("","RGB / материал / число / true,false",252,y,242);y=y+40
    local function selectedEntries()
        local list=S.List();assert(#list>0,"Ничего не выделено")
        local entries={};for _,p in ipairs(list)do entries[#entries+1]={Part=p,Kind=p.Parent==D.logicRoot and"logic"or"geometry",Name=p.Name,ClassName=p.ClassName}end
        return entries
    end
    button("Применить свойство к выделенному",0,y,494,34,function()
        local entries=selectedEntries();local key=propertyNames[propertyIndex];local text=trim(value.Text)
        local target,argsValue,command=key=="Color"and triple(text,"Color: R,G,B 0–255",0,255)or nil,nil,key
        if key=="Color"then for i=1,3 do target[i]=target[i]/255 end;argsValue=D.color(target)
        elseif key=="Material"then assert(Enum.Material[text],"Неизвестный материал");target=text;argsValue=text
        elseif key=="Transparency"then target=number(text,"Прозрачность 0–1",0,1);argsValue=tostring(target)
        else assert(text=="true"or text=="false","Укажи true или false");target=text=="true";argsValue=target end
        if key=="CanCollide"or key=="CastShadow"then command="Collide"end
        for _,e in ipairs(entries)do
            if e.Kind=="logic"then assert(key=="Color"and Logic.ColorSupported(e.Name),"Свойство "..key.." не подтверждено для logic "..e.Name)end
            if key=="Material"or key=="Breakable"then assert(e.Kind=="geometry","Только обычная геометрия")end
        end
        D.run("Групповое свойство",function()
            for start=1,#entries,48 do
                D.gate();local chunk={}
                for i=start,math.min(start+47,#entries)do local p=entries[i].Part;assert(D.live(p),"Выделенный объект исчез");chunk[#chunk+1]=p end
                local args={n=3,command,chunk,argsValue}
                if command=="Collide"then args={n=4,command,chunk,key=="CastShadow"and true or nil,argsValue}end
                D.apply(key,args,function()
                    for _,p in ipairs(chunk)do
                        if not D.live(p)then return false end
                        local actual
                        if key=="Color"then actual={p.Color.R,p.Color.G,p.Color.B}
                        elseif key=="Material"then actual=p.Material.Name
                        elseif key=="Breakable"then actual=p:IsDescendantOf(D.destructRoot)
                        else actual=p[key]end
                        if not Logic.Equal(actual,target)then return false end
                    end
                    return true
                end)
                D.progress("Изменение свойства",math.min(start+47,#entries),#entries)
            end
            refresh();return{Updated=#entries,Property=key}
        end)
    end);y=y+44
    local attribute=box("","Logic: имя атрибута, например IMG",0,y,244)
    local attributeValue=box("","Значение / JSON для Dict,Boost,Des",252,y,242);y=y+40
    button("Применить атрибут logic (включая I / O)",0,y,494,34,function()
        local entries=selectedEntries();local key=trim(attribute.Text);local text=attributeValue.Text
        assert(key~="","Укажи имя атрибута из сохранения")
        local desired=text
        if key:sub(1,4)=="Flip"then assert(text=="true"or text=="false","Булево: true / false");desired=text=="true"
        elseif key=="Boost"then desired={type="Vector3",values=triple(text,"Boost: X,Y,Z",-100000,100000)}
        elseif key=="Des"then desired={type="CFrame",values=D.decode(text)}end
        -- Asset IDs and channel strings remain exact, including leading zeros.
        local operations={}
        for _,e in ipairs(entries)do
            local p=e.Part;assert(e.Kind=="logic","Выделение содержит обычные детали")
            if key=="I"or key=="O"then
                local input,output=p:GetAttribute("I")or"",p:GetAttribute("O")or""
                operations[#operations+1]={Part=p,Args={n=4,"Inputs",{p},key=="I"and text or input,key=="O"and text or output}}
            else
                assert(Logic.Mappings[e.Name]and Logic.Mappings[e.Name][key],"Атрибут "..key.." недоступен у "..e.Name)
                assert(key~="Dict"or trim(text):sub(1,1)=="{"or trim(text):sub(1,1)=="[","Dict: исходный JSON")
                local expected=desired
                if type(p:GetAttribute(key))=="number"or key=="CD"or key=="Time"or key=="DMG"or key=="OutfitDelay"then
                    expected=number(text,"Для "..key.." требуется конечное число",-1e15,1e15)
                end
                local attrs={[key]=expected}
                if key=="Dict"and e.Name=="Moveset"then
                    assert(type(p:GetAttribute("MoveName"))=="string","Сначала задай MoveName")
                end
                local b={Name=e.Name,ClassName=p.ClassName,WorldCFrame=D.components(p.CFrame),Size={p.Size.X,p.Size.Y,p.Size.Z},Attributes=attrs}
                if e.Name=="Sound"then local core=p:FindFirstChild("Core");local sound=core and core:FindFirstChild("Sound");assert(sound,"Core.Sound отсутствует");b.Sound={SoundId=sound.SoundId,Volume=sound.Volume,RollOffMaxDistance=sound.RollOffMaxDistance,Looped=sound.Looped}end
                Logic.Validate({Format=Logic.Profile.Format,Source={PlaceId=game.PlaceId,PlaceVersion=game.PlaceVersion},Blocks={b},References={}})
                local plans=Logic.Plan(b,CFrame.new())
                local plan;for _,v in ipairs(plans)do if v.Attribute==key then plan=v end end
                assert(plan,"Для атрибута нет подтверждённой команды")
                operations[#operations+1]={Part=p,Plan=plan,Args={n=4,"LogicProp",{p},plan.Command,plan.Value}}
            end
        end
        D.run("Атрибут выделенных logic",function()
            for i,e in ipairs(operations)do
                assert(D.live(e.Part),"Выделенный блок исчез")
                D.apply("Logic "..key,e.Args,function()
                    if not D.live(e.Part)then return false end
                    if e.Plan then return D.logicMatches(e.Part,e.Plan,Logic)end
                    return(e.Part:GetAttribute("I")or"")==e.Args[3]and(e.Part:GetAttribute("O")or"")==e.Args[4]
                end)
                D.progress("Атрибут "..key,i,#operations)
            end
            return{Updated=#operations,Attribute=key}
        end)
    end);y=y+44
    local offset=box("0, 0, 0","Смещение X,Y,Z",0,y,244)
    local rotation=box("0","Поворот Y, градусы",252,y,242);y=y+40
    D.connect(offset.FocusLost,D.idle(clearPreview));D.connect(rotation.FocusLost,D.idle(clearPreview))
    local function prepareMove()
        clearPreview();local entries=selectedEntries()
        local delta=triple(offset.Text,"Смещение: три числа ±100000",-100000,100000)
        local angle=number(rotation.Text,"Угол ±36000",-36000,36000)
        local pivot=Vector3.new()
        for _,e in ipairs(entries)do pivot=pivot+e.Part.Position end;pivot=pivot/#entries
        local shift=CFrame.new(table.unpack(delta))*CFrame.new(pivot)*CFrame.Angles(0,math.rad(angle),0)*CFrame.new(-pivot)
        local plans={}
        for _,e in ipairs(entries)do
            local p=e.Part;e.Before,e.Size,e.After=p.CFrame,p.Size,shift*p.CFrame
            if e.Kind=="logic"then
                local dest=p:FindFirstChild("Dest");local des=p:GetAttribute("Des")
                if des~=nil or dest and dest:IsA("BasePart")then
                    local b={Name=p.Name,ClassName=p.ClassName,WorldCFrame=D.components(p.CFrame),Size={p.Size.X,p.Size.Y,p.Size.Z},Attributes={}}
                    if des~=nil then assert(typeof(des)=="CFrame","Некорректная цель "..p.Name);b.Attributes.Des={type="CFrame",values=D.components(des)}end
                    if dest and dest:IsA("BasePart")then b.Destination=D.components(dest.CFrame)end
                    local bundle={Format=Logic.Profile.Format,Source={PlaceId=game.PlaceId,PlaceVersion=game.PlaceVersion},Blocks={b},References={}}
                    Logic.Validate(bundle)
                    for _,plan in ipairs(Logic.Plan(b,shift))do if plan.Destination or plan.Attribute=="Des"then plans[#plans+1]={Part=p,Plan=plan,BeforeDes=des,BeforeDest=dest and dest:IsA("BasePart")and dest.CFrame or nil}end end
                end
            end
        end
        pendingMove={Entries=entries,Plans=plans,Revision=S.Revision}
        previewModel=Instance.new("Folder");previewModel.Name="ZeroJJSGroupPreview";previewModel.Parent=workspace
        local stride=math.max(1,math.ceil(#entries/300))
        for i=1,#entries,stride do
            local e=entries[i];local p=Instance.new("Part");p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery=true,false,false,false
            p.Transparency,p.Color,p.Material=0.65,Color3.fromRGB(80,240,180),Enum.Material.ForceField
            p.CFrame,p.Size=e.After,e.Size;p.Parent=previewModel
        end
        D.log("Предпросмотр: "..#entries.." объектов. «Применить сдвиг» изменит существующие блоки.")
    end
    button("Предпросмотр сдвига",0,y,244,34,prepareMove)
    button("Применить сдвиг",252,y,242,34,function()
        local pending=assert(pendingMove,"Сначала предпросмотр сдвига")
        assert(pending.Revision==S.Revision,"Выделение изменилось; обнови предпросмотр")
        D.run("Сдвиг выделенного",function()
            for _,e in ipairs(pending.Entries)do assert(D.live(e.Part)and D.poseMatches(e.Part,e.Before,{e.Size.X,e.Size.Y,e.Size.Z}),"Объект изменился; обнови предпросмотр")end
            for _,e in ipairs(pending.Plans)do
                local dest=e.Part:FindFirstChild("Dest")
                assert(e.Part:GetAttribute("Des")==e.BeforeDes and(not e.BeforeDest or dest and dest.CFrame==e.BeforeDest),"Цель logic изменилась; обнови предпросмотр")
            end
            for start=1,#pending.Entries,48 do
                local chunk={}
                for i=start,math.min(start+47,#pending.Entries)do local e=pending.Entries[i];assert(D.live(e.Part)and D.poseMatches(e.Part,e.Before,{e.Size.X,e.Size.Y,e.Size.Z}),"Объект изменён во время сдвига");chunk[#chunk+1]={e.Part,e.After,e.Size}end
                D.apply("Move",{n=2,"Move",chunk},function()for _,e in ipairs(chunk)do if not D.poseMatches(e[1],e[2],{e[3].X,e[3].Y,e[3].Z})then return false end end;return true end)
                D.progress("Сдвиг группы",math.min(start+47,#pending.Entries),#pending.Entries)
            end
            for _,e in ipairs(pending.Plans)do
                local p=e.Plan;D.apply("Logic destination",{n=4,"LogicProp",{e.Part},p.Command,p.Value},function()return D.logicMatches(e.Part,p,Logic)end)
            end
            clearPreview();refresh();return{Moved=#pending.Entries}
        end)
    end);y=y+42
    button("Убрать предпросмотр",0,y,244,34,clearPreview)
    button("Проверить дубликаты",252,y,242,34,function()
        D.run("Поиск совпадающих блоков",function()
            local entries=selectedEntries()
            local groups=S.Duplicates(entries,function(e)
                local p=e.Part
                return D.encode({e.Kind,e.Name,e.ClassName,D.components(p.CFrame),{p.Size.X,p.Size.Y,p.Size.Z},p:IsA("Part")and p.Shape.Name or""})
            end)
            local report={Definition="Exact same kind/name/class/pose/size/shape; overlapping blocks can be intentional",Groups={},Objects=0}
            S.Found={}
            for _,group in ipairs(groups)do
                local row={Count=#group,ClassName=group[1].ClassName,Name=group[1].Name,CFrame=D.components(group[1].CFrame)}
                report.Groups[#report.Groups+1]=row
                for _,p in ipairs(group)do S.Found[#S.Found+1]=p;report.Objects=report.Objects+1 end
            end
            D.write("zero_jjs_selection_problems.json",D.encode(report));S.Change("Replace");refresh()
            D.log("Совпадений: "..#groups.." групп / "..report.Objects.." объектов. Найденные можно выделить; ничего не удалено.")
            return report
        end)
    end);y=y+44
    local hint=w("TextLabel","Выделение zero отдельно от штатного редактора. Радиус — от центра блока. Рамок ≤250, выбор без лимита. Пропуски и отсутствующие объекты проверяются во вкладке Compare. Сохранение учитывает Copy Logic Blocks.",0,y,494,80);hint.BackgroundTransparency=1
    body.CanvasSize=UDim2.fromOffset(0,y+90)
    state.selection=S.Selected
    return{ClearPreview=clearPreview,Release=function()clearPreview();clearHighlights()end,Selection=S}
end

end)()
local makeCrashRecovery=(function()
-- Two-step recovery in a new JobId. Analysis is read-only; source bytes stay exact.
return function(D,R)
    local C={};local offer
    local function inspect()
        D.gate();assert(not D.streaming(),"После краша требуется полная реплика: StreamingEnabled включён")
        if D.validateWorld then D.validateWorld()end
        local raw,data,file=D.source();assert(raw and data,"Сначала Load File исходной полной постройки")
        local cp=D.readCheckpoint(raw)
        assert((cp.RecoveryOnly and cp.RecoveryJobId==D.jobId())or(not cp.RecoveryOnly and cp.JobId==D.jobId()),"Recovery server changed")
        if D.progress then D.progress("Подготовка восстановления",0,1)end
        local requests=D.requests(data,cp)
        local matched
        if cp.RecoveryOnly then matched=R.RecoverMatch(requests,D.candidates(),cp)
        else matched=R.ResumeMatch(requests,D.candidates(),cp)end
        local summary={Matched=0,Missing=0,Ambiguous=0,Unresolved=0,KnownAbsent=0,IgnoredOldPending=cp.IgnoredOldPending or 0,EquivalentGeometry=0,Blocked={}}
        local snapshots={}
        for i,r in ipairs(requests)do
            D.gate();local m=matched[r.Key];summary[m.Status]=summary[m.Status]+1
            if m.EquivalentGeometryGroup then summary.EquivalentGeometry=summary.EquivalentGeometry+1 end
            if m.Reason=="Recorded block not found in loaded map"then summary.KnownAbsent=summary.KnownAbsent+1 end
            if m.Status=="Matched"then snapshots[r.Key]=D.snapshot(m.Part)
            elseif m.Status~="Missing"then summary.Blocked[#summary.Blocked+1]={Key=r.Key,Name=r.Name,Status=m.Status,Reason=m.Reason}end
            if i%256==0 then
                if D.progress then D.progress("Подготовка результата анализа",i,#requests)end
                if D.cooperate then D.cooperate()elseif D.yield and not D.clock then D.yield()end
            end
        end
        summary.CanRecover=#summary.Blocked==0
        return{Raw=raw,Data=data,File=file,Checkpoint=cp,JobId=D.jobId(),Requests=requests,Matches=matched,Snapshots=snapshots,Summary=summary}
    end
    local function review(plan)
        -- Do not retain two full 50k-slot request/candidate graphs while the
        -- user reviews counts; only existing identities and poses are needed.
        local matched={};for key,m in pairs(plan.Matches)do if m.Part then matched[key]=m.Part end end
        return{Raw=plan.Raw,JobId=plan.JobId,Checkpoint={Token=plan.Checkpoint.Token,Sequence=plan.Checkpoint.Sequence,JobId=plan.Checkpoint.JobId},Matched=matched,Snapshots=plan.Snapshots,Summary=plan.Summary}
    end
    function C.Clear()offer=nil end
    function C.Analyze()
        offer=nil;offer=review(inspect())
        return{Success=offer.Summary.CanRecover,RecoveryReview=true,Summary=offer.Summary,Created=0,Deleted=0}
    end
    function C.Apply()
        local approved=assert(offer,"Сначала «После краша: анализ»")
        assert(approved.Summary.CanRecover,"Есть неоднозначные блоки: используй Compare")
        local fresh=inspect()
        local changed=fresh.Raw~=approved.Raw or fresh.JobId~=approved.JobId or fresh.Checkpoint.Token~=approved.Checkpoint.Token or fresh.Checkpoint.Sequence~=approved.Checkpoint.Sequence or fresh.Checkpoint.JobId~=approved.Checkpoint.JobId
        if not changed then
            for _,r in ipairs(fresh.Requests)do
                local oldPart,b=approved.Matched[r.Key],fresh.Matches[r.Key]
                local oldStatus=oldPart and"Matched"or"Missing"
                if oldStatus~=b.Status or oldPart~=b.Part or(b.Part and not D.same(b.Part,approved.Snapshots[r.Key]))then changed=true;break end
            end
        end
        if changed or not fresh.Summary.CanRecover then
            offer=review(fresh)
            return{Success=false,RecoveryReview=true,RecoveryChanged=true,Summary=fresh.Summary,Created=0,Deleted=0}
        end
        local seeds={}
        for _,r in ipairs(fresh.Requests)do
            local m=fresh.Matches[r.Key]
            if m.Part then
                assert(D.same(m.Part,fresh.Snapshots[r.Key]),"Блок изменился до восстановления: "..r.Key)
                seeds[#seeds+1]={Request=r,Part=m.Part}
            end
        end
        D.begin(fresh,seeds)
        for key,snapshot in pairs(fresh.Snapshots)do assert(D.same(fresh.Matches[key].Part,snapshot),"Блок изменился при записи контрольной точки: "..key)end
        offer=nil
        local result=D.build(fresh)
        result.RecoveredExisting=fresh.Summary.Matched
        result.InitiallyMissing=fresh.Summary.Missing
        result.CrossServerRecovery=true
        return result
    end
    return C
end

end)()
-- zero JJS Builder 0.1.12; standalone, no upstream AutoBuilder code or UI library.
local PROFILE={PlaceId=9391468976,PlaceVersion=3695,Timeout=8,RetryCount=2,RecoveryPositionEpsilon=0.001}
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
local Stats=game:GetService("Stats")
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
local config={Mode="Batch",Delay=0.03,CopyLogicBlocks=true,SaveWorldPosition=true,OriginalPosition=true,PreviewEnabled=true,Offset={0,0,-25},Rotation=0,RollbackOnError=false,GroundSnap=false,RollbackPolicyVersion=2,MaxMemoryMB=8192,SkipUnsupportedParts=true,MaxObjects=0}
local configPath="zero_jjs_builder_config.json"
if type(isfile)=="function"and isfile(configPath)then
    local ok,saved=pcall(function()return Http:JSONDecode(readfile(configPath))end)
    if ok and type(saved)=="table"then
        if MODES[saved.Mode]then config.Mode=saved.Mode;config.Delay=MODES[saved.Mode].Delay end
        if type(saved.Delay)=="number"and saved.Delay>=0.01 and saved.Delay<=2 then config.Delay=saved.Delay end
        if type(saved.MaxMemoryMB)=="number"and(saved.MaxMemoryMB==0 or(saved.MaxMemoryMB>=512 and saved.MaxMemoryMB<=32768))then config.MaxMemoryMB=saved.MaxMemoryMB end
        if type(saved.MaxObjects)=="number"and saved.MaxObjects>=0 and saved.MaxObjects<math.huge and saved.MaxObjects%1==0 then config.MaxObjects=saved.MaxObjects end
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
local state={currentBuildParts={},busy=false,paused=false,cancel=false,created={},data=nil,preview=nil,connections={},lastReport=nil}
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
local title=widget(panel,"TextButton","zero | JJS Builder 0.1.12",14,10,406,34)
title.BackgroundTransparency=1
local minimizeButton=widget(panel,"TextButton","—",436,10,36,34)
local closeButton=widget(panel,"TextButton","×",478,10,36,34)
local restoreButton=widget(gui,"TextButton","zero | Открыть",28,85,150,42);restoreButton.Visible=false
local status=widget(panel,"TextLabel","Готово. Загрузи файл или сохрани текущую карту.",14,478,502,62)
status.BackgroundTransparency=1
local details=widget(panel,"TextLabel","",14,542,502,45);details.BackgroundTransparency=1
local bodies,tabs={},{ }
for i,name in ipairs({"Build","Stealer","Select","Photo","Compare","Options"})do
    tabs[name]=widget(panel,"TextButton",name,14+(i-1)*85,54,79,36)
    local body=Instance.new((name=="Options"or name=="Select")and"ScrollingFrame"or"Frame");body.Size,body.Position=UDim2.fromOffset(502,370),UDim2.fromOffset(14,100)
    if name=="Options"or name=="Select"then body.CanvasSize=UDim2.fromOffset(0,540);body.ScrollBarThickness=6;body.BorderSizePixel=0 end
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
local Journal
local safeNumbers
local function checkpoint(force)
    if not state.job then return end
    if not force and os.clock()-lastCheckpoint<2 then return end
    lastCheckpoint=os.clock()
    if Journal then
        local saved,why=pcall(Journal.Save)
        if not saved then state.job.CheckpointError=tostring(why)end
    end
    state.job.Created=#state.created
    state.job.Running=state.busy and not state.finishing
    local ok,err=pcall(function()writefile("zero_jjs_live_report.json",Http:JSONEncode(safeNumbers and safeNumbers(state.job)or state.job))end)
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
local Logic
local function pack(v)
    local t=typeof(v)
    if t=="number"then return Logic.EncodeNumber(v)end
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
Logic=makeLogicProfile({decode=function(s)return Http:JSONDecode(s)end,compress=function(s)return codec.to_zstd(s)end,cf=cf,vec=vec})
safeNumbers=function(value)
    if type(value)=="number"then return Logic.EncodeNumber(value)end
    if type(value)=="table"then for key,v in pairs(value)do value[key]=safeNumbers(v)end end
    return value
end
local function gate()
    if state.cleanup then return end
    if state.pauseRequested and not state.awaitingCommand and(state.pendingCreates or 0)==0 then
        state.pauseRequested=false;state.paused=true
        if state.onPauseReady then state.onPauseReady()end
        log("Пауза подтверждена: отправленные команды обработаны. Теперь можно выключить Build Mode.")
        checkpoint(true)
    end
    local start=os.clock()
    while state.paused and not state.cancel do task.wait(0.05)end
    if state.job then state.job.PausedSeconds=state.job.PausedSeconds+(os.clock()-start)end
    assert(not state.cancel,"Отменено пользователем")
end
local function activeClock()return os.clock()-(state.job and state.job.PausedSeconds or 0)end
local Memory=makeMemoryBudget({
    clock=os.clock,read=function()return Stats:GetTotalMemoryUsageMb()end,
    limit=function()return config.MaxMemoryMB end,job=function()return state.job end,
    pause=function(used,limit)
        state.paused=true
        if state.releaseCaches then state.releaseCaches()end
        if state.job then state.job.MemoryPause={UsedMB=used,LimitMB=limit}end
        if state.onMemoryPause then state.onMemoryPause()end
        log("Пауза по памяти: "..math.floor(used).." / "..limit.." MB. Options → лимит памяти, затем Pause / Resume. Объекты сохранены.")
        checkpoint(true)
    end,
})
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
local function sendGate(args)
    gate()
    while not state.cleanup and args[1]~="Delete"and not Memory.Allow()do gate()end
end
local function send(args,beforeSend)
    sendGate(args)
    local delay=nextSend-os.clock()
    if delay>0 then task.wait(delay)end
    sendGate(args)
    local interval=math.max(config.Delay,state.job and state.job.AdaptiveDelay or 0)
    nextSend=os.clock()+interval
    if beforeSend then beforeSend()end
    remote:FireServer(table.unpack(args,1,args.n))
    if state.job then state.job.Commands=state.job.Commands+1 end
end
local function apply(label,args,predicate,allowUnconfirmed)
    local function execute()
    local selected=args[2]
    state.job.LastCommand={Label=label,Command=args[1],Property=args[1]=="LogicProp"and args[3]or nil,SelectionCount=type(selected)=="table"and #selected or 0}
    local already,correct=pcall(predicate)
    if already and correct then state.job.SkippedCommands=(state.job.SkippedCommands or 0)+1;return end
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
    if allowUnconfirmed and args[1]=="LogicProp"then
        return false,{Reason="Server did not confirm property after bounded retries",Mismatch=state.job.LastMismatch}
    end
    error(label..": сервер не подтвердил изменение")
    end
    gate();state.awaitingCommand=true
    local ok,a,b=pcall(execute)
    state.awaitingCommand=false
    if not ok then error(a)end
    gate()
    return a,b
end
local function poseMatches(p,pose,size)return p.Parent and cframeMatches(p.CFrame,pose)and(p.Size-vec(size)).Magnitude<0.025 end
local function live(p)return p.Parent and(p:IsDescendantOf(coreRoot)or p:IsDescendantOf(destructRoot)or p.Parent==logicRoot)end
local function geometryMatches(p,record)
    local spec=Logic.GeometrySpec(record)
    if not(p.Parent and spec and p.ClassName==record.ClassName)then return false end
    if spec.Shape and p.Shape.Name~=spec.Shape then return false end
    if spec.TrussStyle and p.Style.Name~=(record.TrussStyle or spec.TrussStyle)then return false end
    return true
end
Journal=makeCheckpoint({
    placeId=game.PlaceId,placeVersion=game.PlaceVersion,jobId=game.JobId,
    token=function()return Http:GenerateGUID(false)end,now=os.time,
    read=readfile,write=writefile,encode=function(v)return Http:JSONEncode(v)end,decode=function(v)return Http:JSONDecode(v)end,
    components=components,live=live,
    pose=function(p)return components(p.CFrame),pack(p.Size).values end,
    tag=function(p,value)p:SetAttribute("ZeroJJSBuildSlot",value)end,
})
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
    pausing=function()return state.pauseRequested==true end,
    pendingChanged=function(count)state.pendingCreates=count end,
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
    create=function(r)send({n=3,"Create",r.Name,r.CFrame.Position},function()Journal.BeforeCreate(r)end)end,
    owned=function(p,r)
        state.created[#state.created+1]=p;state.job.ConfirmedCreated=(state.job.ConfirmedCreated or 0)+1
        Journal.Bind(p,r,true);state.currentBuildParts[p]=true
    end,
    progress=function(i,n)progress(state.phase or "Создание",i,n)end,
    unacknowledged=function(pending)
        state.job.PendingCreate={}
        for _,p in ipairs(pending)do
            state.job.PendingCreate[#state.job.PendingCreate+1]={Index=p.Index,Name=p.Request.Name,Kind=p.Request.Kind,Position=pack(p.Request.CFrame.Position)}
        end
    end,
})
local function candidates()
    local result={}
    for _,root in ipairs({coreRoot,destructRoot})do
        for _,p in ipairs(root:GetDescendants())do
            if p:IsA("BasePart")then result[#result+1]={Part=p,Kind="geometry",ClassName=p.ClassName,Name=p.Name,Tag=p:GetAttribute("ZeroJJSBuildSlot")}end
        end
    end
    for _,p in ipairs(logicRoot:GetChildren())do if p:IsA("BasePart")then result[#result+1]={Part=p,Kind="logic",ClassName=p.ClassName,Name=p.Name,Tag=p:GetAttribute("ZeroJJSBuildSlot")}end end
    return result
end
local function logicRead(p,plan)
    if plan.SoundProperty then local s=sound(p);return s and pack(s[plan.SoundProperty])end
    if plan.Destination then local d=p:FindFirstChild("Dest");return d and pack(d.CFrame)end
    return pack(p:GetAttribute(plan.Attribute))
end
local Reconcile=makeReconcile({
    cf=cf,vec=vec,color=color,pack=pack,gate=gate,apply=apply,progress=progress,live=live,
    compress=function(s)return codec.to_zstd(s)end,
    position=function(v)local p=v.Position;return {p.X,p.Y,p.Z}end,
    yield=function()task.wait()end,clock=os.clock,
    near=function(p,pose)return(p.Position-pose.Position).Magnitude<0.025 end,
    exactNear=function(p,pose)return(p.Position-pose.Position).Magnitude<=PROFILE.RecoveryPositionEpsilon end,
    initialGeometry=function(r)
        if r.Kind~="geometry"then return end
        local spec=Logic.GeometrySpec(r.Record)
        if spec and spec.InitialSize then return CFrame.new(r.CFrame.Position),spec.InitialSize end
    end,
    recoveryEquivalent=function(a,b)
        if not(a.Parent and b.Parent and a.ClassName==b.ClassName and a.Name==b.Name and(a.Position-b.Position).Magnitude<=PROFILE.RecoveryPositionEpsilon and poseMatches(a,b.CFrame,{b.Size.X,b.Size.Y,b.Size.Z}))then return false end
        if(a.Size-b.Size).Magnitude>PROFILE.RecoveryPositionEpsilon then return false end
        if #a:GetChildren()>0 or #b:GetChildren()>0 then return false end
        for _,k in ipairs({"Color","Material","Transparency","Reflectance","CanCollide","CanTouch","CanQuery","CastShadow","Anchored","Massless","CollisionGroup"})do if a[k]~=b[k]then return false end end
        if a:IsDescendantOf(destructRoot)~=b:IsDescendantOf(destructRoot)then return false end
        local aa,bb=a:GetAttributes(),b:GetAttributes();aa.ZeroJJSBuildSlot=nil;bb.ZeroJJSBuildSlot=nil
        return Logic.Equal(aa,bb)
    end,
    poseMatches=poseMatches,geometryMatches=geometryMatches,logicMatches=logicMatches,
    geometryRead=function(p,key)
        if key=="GeometryKind"then return{ClassName=p.ClassName,Shape=(p:IsA("Part")or p:IsA("SpawnLocation"))and p.Shape.Name or nil,TrussStyle=p:IsA("TrussPart")and p.Style.Name or nil}end
        if key=="Move"then return {CFrame=components(p.CFrame),Size=pack(p.Size).values}end
        if key=="Color"then return pack(p.Color).values end
        if key=="Material"then return p.Material.Name end
        if key=="Breakable"then return p:IsDescendantOf(destructRoot)end
        return p[key]
    end,
    logicRead=logicRead,
},Logic)
local function acquire(requests)
    if not state.acquireMatches then return createMany(requests)end
    local result,missing,indices={},{},{}
    for i,r in ipairs(requests)do
        local found=assert(state.acquireMatches[r.Key],"Missing reconciliation slot "..r.Key)
        if found.Status=="Matched"then
            assert(live(found.Part),"Existing block disappeared: "..r.Key)
            if state.recoverySnapshots then assert(state.recoverySame(found.Part,state.recoverySnapshots[r.Key]),"Восстанавливаемый блок изменился: "..r.Key)end
            result[i]=found.Part
            state.reusedParts[found.Part]=true;state.currentBuildParts[found.Part]=true
            if not state.settingsOnly then Journal.Bind(found.Part,r,false)end
            state.job.Reused=(state.job.Reused or 0)+1
        else
            assert(found.Status=="Missing"and not state.settingsOnly,"Блок нельзя однозначно восстановить: "..r.Key.." ("..found.Status..")")
            missing[#missing+1]=r;indices[#indices+1]=i
        end
    end
    if #missing>0 then
        local fresh=createMany(missing)
        for i,p in ipairs(fresh)do result[indices[i]]=p end
    end
    return result
end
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
    cf=cf,vec=vec,color=color,pack=pack,gate=gate,await=awaitRead,apply=apply,progress=progress,createMany=createMany,acquire=acquire,reused=function(p)return state.reusedParts and state.reusedParts[p]end,
    encode=function(v)return Http:JSONEncode(v)end,valueKey=function(v)return Http:JSONEncode(pack(v))end,
    batchSize=function()return MODES[config.Mode].Batch end,
    materialExists=function(name)return Enum.Material[name]~=nil end,
    preflight=function(plan)
        state.job.Skipped,state.job.SkippedParts,state.job.SkippedDecals=plan.Skipped,plan.SkippedParts,plan.SkippedDecals
        state.job.GeometryDefaults=plan.GeometryDefaults
        state.job.DeferredGeometry,state.job.DeferredParts,state.job.DeferredDecals=plan.DeferredGeometry,plan.DeferredParts,plan.DeferredDecals
        state.job.SkippedSettings=plan.SkippedSettings
        progress("Пропуск: "..plan.SkippedParts.." деталей, "..plan.SkippedDecals.." декалей, "..plan.SkippedSettings.." настроек",0,plan.Parts)
    end,
    poseMatches=poseMatches,geometryMatches=geometryMatches,logicMatches=logicMatches,logicRead=logicRead,live=live,verifyReferences=references,
    skipped=function(entry,total)
        state.job.SkippedSettings=total;state.job.LastSkippedSetting=entry
        log("Пропуск настройки: "..entry.Name.." #"..entry.Index.." / "..entry.Command..". Продолжаю остальные настройки.")
        checkpoint(true)
    end,
    isBreakable=function(p)return p:IsDescendantOf(destructRoot)end,
    decalMatches=function(p,d)
        for _,v in ipairs(p:GetChildren())do
            if v:IsA("Decal")and v.Texture==d.Texture and v.Face.Name==d.Face and math.abs(v.Transparency-(d.Transparency or 0))<0.001 and(not d.Color3 or Logic.Equal(pack(v.Color3).values,d.Color3))then return true end
        end
        return false
    end,
},Logic)
local function planFor(data,skip)
    if skip==nil then skip=config.SkipUnsupportedParts end
    local _,plan=Transfer.Validate(data,{SkipUnsupportedParts=skip,MaxObjects=config.MaxObjects})
    return plan
end
local function captureCount(parts,logic)
    local total=parts+logic
    state.job.CaptureCounts={Parts=parts,LogicBlocks=logic,Total=total,MaxObjects=config.MaxObjects or 0}
    Transfer.CheckCount(parts,logic,config.MaxObjects)
    if total%100==0 then
        Memory.Sample(false)
        log("Сохранение: "..parts.." деталей, "..logic.." logic blocks")
        checkpoint(false);task.wait()
    end
end
local function snapshotLogic(parts,selected)
    local bundle={Format=Logic.Profile.Format,Source={PlaceId=game.PlaceId,PlaceVersion=game.PlaceVersion,ClientVisibleOnly=true},Blocks={},References={}}
    local ids={}
    for _,p in ipairs(logicRoot:GetChildren())do
        if not selected or selected[p]then
        gate();assert(p:IsA("Part"),"Unsupported logic root: "..p.ClassName)
        local b={Name=p.Name,ClassName=p.ClassName,SourceId=#bundle.Blocks+1,WorldCFrame=components(p.CFrame),Size=pack(p.Size).values,Color=pack(p.Color).values,Attributes={}}
        for k,v in pairs(p:GetAttributes())do if k~="ZeroJJSBuildSlot"then
            b.Attributes[k]=pack(v)
            if type(v)=="number"and(v~=v or math.abs(v)==math.huge)or(k=="DMG"and type(v)~="number"and type(v)~="string")then
                state.job.CaptureDiagnostics=state.job.CaptureDiagnostics or{}
                state.job.CaptureDiagnostics[#state.job.CaptureDiagnostics+1]={Block=b.SourceId,Name=p.Name,Attribute=k,NativeType=typeof(v),Value=b.Attributes[k],Position=components(p.CFrame)}
            end
        end end
        local dest=p:FindFirstChild("Dest");if dest and dest:IsA("BasePart")then b.Destination=components(dest.CFrame)end
        if p.Name=="Sound"then
            local s=assert(sound(p),"Core.Sound missing")
            b.Sound={SoundId=s.SoundId,Volume=s.Volume,RollOffMaxDistance=s.RollOffMaxDistance,Looped=s.Looped}
        end
        bundle.Blocks[#bundle.Blocks+1]=b;ids[p]=b.SourceId
        captureCount(parts or 0,#bundle.Blocks)
        end
    end
    local folder=workspace:FindFirstChild("LogicData");folder=folder and folder:FindFirstChild("CustomChar")
    if folder then for _,r in ipairs(folder:GetChildren())do if r:IsA("ObjectValue")and ids[r.Value]then bundle.References[#bundle.References+1]={Name=r.Name,TargetSourceId=ids[r.Value]}end end end
    return bundle
end
local function snapshot(selected)
    assert(not workspace.StreamingEnabled,"StreamingEnabled: полнота карты не подтверждена; сохранение остановлено")
    local data={Format="ZeroJJSMapV1",Source={PlaceId=game.PlaceId,PlaceVersion=game.PlaceVersion},UseWorldCoordinates=true,Parts={},Decals={}}
    for _,root in ipairs({coreRoot,destructRoot})do
        for _,p in ipairs(root:GetDescendants())do
            gate()
            if p:IsA("BasePart")and(not selected or selected[p])then
                local rec={ClassName=p.ClassName,CFrame=components(p.CFrame),Size=pack(p.Size).values,Color=pack(p.Color).values,Material=p.Material.Name,Transparency=p.Transparency,Reflectance=p.Reflectance,CanCollide=p.CanCollide,CastShadow=p.CastShadow,Breakable=root==destructRoot}
                if p:IsA("Part")then rec.Shape=p.Shape.Name end
                if p:IsA("SpawnLocation")then rec.Neutral=p.Neutral;rec.Shape=p.Shape.Name end
                if p:IsA("TrussPart")then rec.TrussStyle=p.Style.Name end
                data.Parts[#data.Parts+1]=rec
                for _,ch in ipairs(p:GetChildren())do
                    if ch:IsA("Decal")then data.Decals[#data.Decals+1]={PartIndex=#data.Parts,ClassName="Decal",Face=ch.Face.Name,Texture=ch.Texture,Transparency=ch.Transparency,Color3=pack(ch.Color3).values}end
                end
                captureCount(#data.Parts,0)
            end
        end
    end
    if config.CopyLogicBlocks then data.LogicBlocks=snapshotLogic(#data.Parts,selected)end
    if selected then
        local requested=0;for p in pairs(selected)do assert(live(p),"Выделенный объект исчез до сохранения");requested=requested+1 end
        local included=#data.Parts+(data.LogicBlocks and #data.LogicBlocks.Blocks or 0)
        assert(included>0,"Выделение пусто; для logic включи Copy Logic Blocks")
        data.SelectionCapture={Requested=requested,Included=included,ChannelsPreserved=true,ExternalLinksMayBeOmitted=true}
        state.job.SelectionCapture=data.SelectionCapture
    end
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
    return safeNumbers(data)
end
local function previewClear()if state.preview then state.preview:Destroy();state.preview=nil end;state.previewShift=nil end
local function transform()
    if config.OriginalPosition then return CFrame.new()end
    local character=assert(player.Character,"Character missing")
    local root=assert(character:FindFirstChild("HumanoidRootPart"),"HumanoidRootPart missing")
    local data=assert(state.data,"Load a map first")
    local plan=planFor(data)
    local first
    for i,p in ipairs(data.Parts)do if plan.Geometry[i]then first=cf(p.CFrame);break end end
    first=first or(data.LogicBlocks and data.LogicBlocks.Blocks[1]and cf(data.LogicBlocks.Blocks[1].WorldCFrame))or CFrame.new()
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
        for i,p in ipairs(data.Parts)do if plan.Geometry[i]then bounds(shift*cf(p.CFrame),p.Size)end end
        if minimum==math.huge then minimum=anchor.Position.Y end
        shift=CFrame.new(0,hit.Position.Y-minimum,0)*shift
    end
    return shift
end
local function preview()
    previewClear()
    if not(config.PreviewEnabled and state.data)then return end
    local plan=planFor(state.data)
    local model=Instance.new("Model");model.Name="ZeroJJSPreview";state.preview=model;model.Parent=workspace
    local shift=transform()
    state.previewShift=shift
    local total=#state.data.Parts
    local stride=math.max(1,math.ceil(total/1500))
    for i=1,total,stride do
        if plan.Geometry[i]then
        local r=state.data.Parts[i];local p=Instance.new("Part")
        p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery=true,false,false,false
        p.Transparency,p.Material=math.max(0.65,r.Transparency),Enum.Material.ForceField
        p.Color,p.CFrame,p.Size=color(r.Color),shift*cf(r.CFrame),vec(r.Size);p.Parent=model
        end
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
    if ok then
        local deleted={};for i=startIndex,#state.created do deleted[#deleted+1]=state.created[i]end
        local saved,why=pcall(Journal.ForgetDeleted,deleted)
        if not saved and state.job then state.job.CheckpointError=tostring(why)end
        for i=#state.created,startIndex,-1 do table.remove(state.created,i)end
    end
    return ok,err
end
local function run(label,fn,isBuild)
    if state.busy then return false end
    state.busy,state.cancel,state.paused=true,false,false
    state.finishing=false;state.activeLabel=label
    if state.onBusyChanged then pcall(state.onBusyChanged,true)end
    log(label..": подготовка…")
    state.pauseRequested=false
    Journal.Deactivate();state.acquireMatches=nil;state.settingsOnly=false;state.reusedParts={}
    state.recoverySnapshots=nil;state.recoverySame=nil
    state.job={Format="ZeroJJSReportV1",Operation=label,PlaceId=game.PlaceId,PlaceVersion=game.PlaceVersion,StartedAt=os.time(),PausedSeconds=0,Commands=0,Retries=0,AdaptiveDelay=config.Delay,Success=false,OwnedAtStart=#state.created}
    state.job.AppVersion="0.1.12";Memory.Sample(true)
    local started=os.clock()
    task.spawn(function()
        local ok,result=pcall(fn)
        state.finishing=true
        local finished,finishError=pcall(function()
        if ok then
            state.job.Success=not(type(result)=="table"and result.Success==false);state.job.Result=result
            state.job.Incomplete=type(result)=="table"and(result.DeferredParts or 0)>0 or nil
            if type(result)=="table"and result.RecoveryReview then
                local s=result.Summary
                log((result.RecoveryChanged and"Карта изменилась; проверь новый результат. "or"").."После краша: найдено "..s.Matched..", отсутствует "..s.Missing..", спорных "..(s.Ambiguous+s.Unresolved)..". "..((s.KnownAbsent or 0)>0 and"Ранее записанные блоки не найдены: сначала загрузи сохранённую часть карты."or(s.CanRecover and"Нажми «Достроить отсутствующее» для восстановления."or"Ничего не изменено. Проверь спорные блоки в Compare.")))
            elseif type(result)=="table"and result.ContinuationOffered then
                log("Продолжение остановлено: "..#result.Offered.." неподтверждённых Create. Нажми «Продолжить без "..#result.Offered.." спорных», чтобы отложить их и достроить остальное. Эти блоки не будут повторно созданы.")
            elseif type(result)=="table"and result.Saved then
                local note=""
                if not result.Restorable then
                    note=result.CanBuildWithSkips and(". Можно построить с пропуском: "..result.SkippedParts.." деталей, "..result.SkippedDecals.." декалей, "..result.SkippedSettings.." настроек.")or(". Есть ограничения восстановления: "..tostring(result.RestoreError))
                end
                log("Сохранено: "..result.File..note)
            elseif type(result)=="table"and result.Loaded then
                log("Загружено. К постройке деталей: "..result.Parts..". Пропуск: "..result.SkippedParts.." деталей, "..result.SkippedDecals.." декалей, "..result.SkippedSettings.." настроек."..(result.GeometryDefaults and #result.GeometryDefaults>0 and(" Штатный стиль Truss: "..#result.GeometryDefaults..".")or""))
            elseif type(result)=="table"and result.CompletedWithChanges then
                state.job.Preserved=true;state.job.RequiresReview=true
                log("Постройка создана. Расхождений при финальной проверке: "..#result.Changes..". Объекты сохранены."..(result.Partial and(" Пропущено настроек: "..result.SkippedSettings..".")or"")..((result.DeferredParts or 0)>0 and(" Отложено блоков: "..result.DeferredParts..". Карта неполная.")or""))
            elseif type(result)=="table"and result.SettingsExpected then
                log(label..": завершено. Настроек проверено: "..result.SettingsVerified.." / "..result.SettingsExpected..(result.Partial and(". Пропущено: "..result.SkippedParts.." деталей, "..result.SkippedDecals.." декалей, "..result.SkippedSettings.." настроек.")or"")..((result.DeferredParts or 0)>0 and(" Отложено неподтверждённых блоков: "..result.DeferredParts..". Карта неполная; исходник и журнал сохранены.")or""))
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
            log(label..": ошибка — "..tostring(result)..(state.job.Preserved and ". Созданные объекты оставлены в игре."or""))
        end
        state.job.Duration=os.clock()-started-state.job.PausedSeconds
        state.job.Created=#state.created
        state.job.Running=false
        state.lastReport=state.job
        local file="zero_jjs_report_"..os.time()..".json"
        local saved,err=pcall(function()writefile(file,Http:JSONEncode(safeNumbers(state.job)))end)
        if not saved then warn("zero: report write failed: "..tostring(err))end
        details.Text="Команд: "..state.job.Commands.." | повторов: "..state.job.Retries.." | "..string.format("%.1f",state.job.Duration).." с | "..file
        state.pauseRequested=false
        if state.onPauseReset then state.onPauseReset()end
        checkpoint(true)
        end)
        state.recoverySnapshots=nil;state.recoverySame=nil
        state.busy,state.paused,state.pauseRequested,state.finishing=false,false,false,false
        if state.job then state.job.Running=false end
        if state.onBusyChanged then pcall(state.onBusyChanged,false)end
        if not finished then
            if state.job then state.job.FinalizationError=tostring(finishError)end
            log("Ошибка сохранения результата: "..tostring(finishError)..". Операция остановлена; интерфейс разблокирован.")
        end
    end)
    return true
end
local build=bodies.Build
local filename=widget(build,"TextBox",old and type(old.sourceFile)=="string"and old.sourceFile or"zero_jjs_recovered.autov2",0,0,502,36);filename.ClearTextOnFocus=false
local loadButton=widget(build,"TextButton","Load File",0,44,246,36)
local listButton=widget(build,"TextButton","Выбрать файл ▾",256,44,246,36)
local modeButton=widget(build,"TextButton","Build Mode: Batch",0,88,502,36)
local originalPosition=widget(build,"TextButton","[✓] Original Position",0,132,246,36)
local previewButton=widget(build,"TextButton","Preview / обновить",256,132,246,36)
local buildButton=widget(build,"TextButton","BUILD",0,178,502,55);buildButton.BackgroundColor3=Color3.fromRGB(27,107,87)
local pauseButton=widget(build,"TextButton","Pause / Resume",0,244,160,40)
state.onPauseReady=function()pauseButton.Text="Продолжить (Build Mode вкл.)"end
state.onPauseReset=function()pauseButton.Text="Pause / Resume"end
state.onMemoryPause=function()pauseButton.Text="Пауза: память"end
local stopButton=widget(build,"TextButton","Stop",171,244,160,40)
local destroyButton=widget(build,"TextButton","Destroy created",342,244,160,40)
local hideButton=widget(build,"TextButton","Скрыть предпросмотр",0,294,246,36)
local resumeButton=widget(build,"TextButton","Resume / продолжить",0,338,246,30)
local settingsOnlyButton=widget(build,"TextButton","Only settings",256,338,246,30)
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
local memoryLabel=widget(options,"TextLabel","Пауза по памяти, MB (0 — выкл.)",0,378,246,36);memoryLabel.BackgroundTransparency=1
local memoryBox=widget(options,"TextBox",tostring(config.MaxMemoryMB),256,378,238,36);memoryBox.ClearTextOnFocus=false
local skipToggle=widget(options,"TextButton","[✓] Пропускать неподдерживаемые детали/настройки",0,430,494,40)
local objectLabel=widget(options,"TextLabel","Лимит деталей + logic (0 — нет)",0,482,246,36);objectLabel.BackgroundTransparency=1
local objectBox=widget(options,"TextBox",tostring(config.MaxObjects),256,482,238,36);objectBox.ClearTextOnFocus=false
local compareBody=bodies.Compare
local scanButton=widget(compareBody,"TextButton","Сравнить с сохранением",0,0,246,36)
local repairButton=widget(compareBody,"TextButton","Восстановить выбранное",256,0,246,36)
local compareSummary=widget(compareBody,"TextLabel","Только чтение до нажатия «Восстановить выбранное».",0,42,502,40);compareSummary.BackgroundTransparency=1
local rowsFrame=Instance.new("ScrollingFrame")
rowsFrame.Size,rowsFrame.Position=UDim2.fromOffset(502,232),UDim2.fromOffset(0,86)
rowsFrame.BackgroundTransparency,rowsFrame.BorderSizePixel,rowsFrame.ScrollBarThickness=1,0,6
rowsFrame.CanvasSize,rowsFrame.Parent=UDim2.fromOffset(0,0),compareBody
local previousPage=widget(compareBody,"TextButton","← Назад",0,328,160,34)
local nextPage=widget(compareBody,"TextButton","Далее →",171,328,160,34)
local selectPage=widget(compareBody,"TextButton","Выбрать страницу",342,328,160,34)
state.auditSelected={};state.auditPage=1;state.auditConnections={}
local function auditClear()
    for _,c in ipairs(state.auditConnections)do c:Disconnect()end;state.auditConnections={}
    for _,v in ipairs(rowsFrame:GetChildren())do if v:IsA("GuiObject")then v:Destroy()end end
    if state.auditAdornment then state.auditAdornment:Destroy();state.auditAdornment=nil end
end
local function auditHighlight(row)
    if state.auditAdornment then state.auditAdornment:Destroy()end
    local model=Instance.new("Model");model.Name="ZeroJJSComparison";model.Parent=workspace;state.auditAdornment=model
    local target=row.Part
    if not(target and target.Parent)then
        target=Instance.new("Part");target.Anchored=true;target.CanCollide=false;target.CanTouch=false;target.CanQuery=false
        target.CFrame,target.Size=row.Request.CFrame,vec(row.Request.Size);target.Transparency=0.8;target.Color=Color3.fromRGB(255,100,50);target.Parent=model
    end
    local outline=Instance.new("SelectionBox");outline.Adornee=target;outline.Color3=Color3.fromRGB(255,180,40);outline.LineThickness=0.06;outline.Parent=model
end
local function auditRender()
    auditClear()
    local scan=state.auditScan;if not scan then return end
    local pageSize=40;local pages=math.max(1,math.ceil(#scan.Rows/pageSize))
    state.auditPage=math.clamp(state.auditPage,1,pages)
    local first=(state.auditPage-1)*pageSize+1
    local count=0
    for i=first,math.min(first+pageSize-1,#scan.Rows)do
        local row=scan.Rows[i];local y=count*46;count=count+1
        local checked=state.auditSelected[row.Id]
        local label=(row.Args and(checked and"[✓] "or"[ ] ")or"[!] ")..row.Key.." "..row.Name.." · "..row.Property
        local button=widget(rowsFrame,"TextButton",label,0,y,488,40)
        state.auditConnections[#state.auditConnections+1]=button.MouseButton1Click:Connect(function()
            if state.busy then return end
            if row.Args then state.auditSelected[row.Id]=not state.auditSelected[row.Id]end
            auditRender();auditHighlight(row)
            local function textValue(v)
                local ok,s=pcall(function()return Http:JSONEncode(v)end)
                return ok and string.sub(s,1,100)or tostring(v)
            end
            log(row.Key.." "..row.Property.." | сохранено: "..textValue(row.Expected).." | сейчас: "..textValue(row.Actual))
        end)
    end
    rowsFrame.CanvasSize=UDim2.fromOffset(0,count*46)
    local c=scan.Counts
    compareSummary.Text="Сопоставлено: "..c.Matched.." · нет: "..c.Missing.." · неоднозначно: "..(c.Ambiguous+c.Unresolved).." · настроек отличается: "..c.Differences.." | "..state.auditPage.." / "..pages
end
local function auditPlacement()
    local ok,cp=pcall(Journal.Read,state.sourceRaw)
    if ok then return cf(cp.Transform),{Token=cp.Token,Records=cp.Records,SkipUnsupportedParts=cp.SkipUnsupportedParts==true}end
    local recoveryOK,origin=pcall(Journal.ReadForRecovery,state.sourceRaw)
    if recoveryOK then return cf(origin.Transform),{RecoveryCheckpoint=origin,Token=origin.Token,Records=origin.Records,SpawnHints=origin.RecoveryPending,SkipUnsupportedParts=origin.SkipUnsupportedParts==true,CheckAllOccupancy=true,AllowMissingRecorded=true,StrictPosition=true}end
    return state.previewShift or transform(),{}
end
local function auditScan(shift,options)
    assert(state.data and state.sourceRaw,"Сначала Load File")
    options=options or{}
    local plan=planFor(state.data,options.SkipUnsupportedParts)
    options.Geometry,options.Skipped,options.LogicBundle=plan.Geometry,plan.Skipped,plan.LogicBundle
    progress("Сопоставление существующих блоков",0,1)
    local scan=Reconcile.Scan(state.data,shift,config.CopyLogicBlocks,candidates(),options)
    state.auditScan,state.auditShift,state.auditOptions,state.auditRaw=scan,shift,options,state.sourceRaw
    auditRender()
    return scan
end
state.releaseCaches=function()
    previewClear();auditClear();state.auditScan=nil;state.auditSelected={}
end
local function idle(fn)return function(...)if state.busy then return end;local ok,err=pcall(fn,...);if not ok then log(tostring(err))end end end
local function flag(button,key,label)
    button.Text=(config[key]and"[✓] "or"[ ] ")..label
    connect(button.MouseButton1Click,idle(function()
        config[key]=not config[key];button.Text=(config[key]and"[✓] "or"[ ] ")..label;previewClear()
        if key=="OriginalPosition"or key=="CopyLogicBlocks"or key=="GroundSnap"or key=="SkipUnsupportedParts"then state.auditScan=nil;state.auditSelected={};auditRender()end
    end))
end
flag(originalPosition,"OriginalPosition","Original Position");flag(saveWorld,"SaveWorldPosition","Save World Position")
flag(copyLogic,"CopyLogicBlocks","Copy Logic Blocks");flag(previewToggle,"PreviewEnabled","Preview Enabled");flag(rollbackToggle,"RollbackOnError","Rollback On Error")
flag(groundToggle,"GroundSnap","Ground Snap")
flag(skipToggle,"SkipUnsupportedParts","Пропускать неподдерживаемые детали/настройки")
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
connect(memoryBox.FocusLost,function()
    local n=tonumber(memoryBox.Text)
    if not(n and(n==0 or(n>=512 and n<=32768)))then memoryBox.Text=tostring(config.MaxMemoryMB);log("Лимит памяти: 512–32768 MB, либо 0 для отключения");return end
    config.MaxMemoryMB=n
    if state.paused then log("Лимит изменён. Нажми Pause / Resume для продолжения.")end
end)
connect(objectBox.FocusLost,idle(function()
    local n=tonumber(objectBox.Text)
    if not(n and n>=0 and n<math.huge and n%1==0)then objectBox.Text=tostring(config.MaxObjects);log("Лимит объектов: целое число от 0. Значение 0 отключает ограничение количества.");return end
    config.MaxObjects=n
    log("Лимит объектов: "..(n==0 and"без ограничения количества"or tostring(n)))
end))
connect(rotationBox.FocusLost,idle(function()local n=tonumber(rotationBox.Text);assert(n and n==n and math.abs(n)<=36000,"Некорректный угол");config.Rotation=n;previewClear();state.auditScan=nil;state.auditSelected={};auditRender()end))
connect(offsetBox.FocusLost,idle(function()
    local values={};for value in string.gmatch(offsetBox.Text,"[^,]+")do local n=tonumber(value);assert(n,"Offset: некорректное число");values[#values+1]=n end
    assert(#values==3,"Offset: три числа через запятую")
    for _,n in ipairs(values)do assert(n==n and math.abs(n)<=100000,"Некорректный Offset")end
    config.Offset=values
    previewClear();state.auditScan=nil;state.auditSelected={};auditRender()
end))
local function loadCurrent(requestedPath)
    run("Загрузка",function()
    local path=(requestedPath or filename.Text):match("^%s*(.-)%s*$");assert(path~="","Укажи имя файла")
    local raw=readfile(path)
    local data=Http:JSONDecode(raw);local plan=planFor(data)
    state.data,state.sourceRaw,state.sourceFile=data,raw,path;filename.Text=path
    state.resumeOffer=nil;resumeButton.Text="Resume / продолжить"
    if state.invalidateRecovery then state.invalidateRecovery()end
    state.auditScan=nil;state.auditSelected={};auditRender()
    if data.ZeroNormalized then config.OriginalPosition=false;originalPosition.Text="[ ] Original Position"end
    preview()
    return {Loaded=true,File=path,Parts=plan.Parts,LogicBlocks=data.LogicBlocks and #data.LogicBlocks.Blocks or 0,GeometryDefaults=plan.GeometryDefaults,Skipped=plan.Skipped,SkippedParts=plan.SkippedParts,SkippedDecals=plan.SkippedDecals,SkippedSettings=plan.SkippedSettings}
end)
end
connect(loadButton.MouseButton1Click,function()loadCurrent()end)
do
    -- File selection fills the path; Load File retains validation/loading.
    local picker=Instance.new("Frame")
    picker.Name="FilePicker";picker.Size,picker.Position=UDim2.fromOffset(502,284),UDim2.fromOffset(0,84)
    picker.BackgroundColor3,picker.BorderSizePixel=Color3.fromRGB(27,31,40),0
    picker.Active,picker.Visible,picker.ZIndex,picker.Parent=true,false,20,build
    local heading=widget(picker,"TextLabel","Выбери файл",10,4,316,30)
    heading.BackgroundTransparency=1;heading.TextXAlignment=Enum.TextXAlignment.Left;heading.ZIndex=21
    local refresh=widget(picker,"TextButton","Обновить",334,4,116,30);refresh.ZIndex=21
    local close=widget(picker,"TextButton","×",458,4,34,30);close.ZIndex=21
    local search=widget(picker,"TextBox","",10,42,482,32)
    search.Name="FileSearch";search.PlaceholderText="Поиск по имени файла";search.ClearTextOnFocus=false;search.ZIndex=21
    local list=Instance.new("ScrollingFrame")
    list.Name="FileList";list.Size,list.Position=UDim2.fromOffset(482,194),UDim2.fromOffset(10,82)
    list.BackgroundTransparency,list.BorderSizePixel,list.ScrollBarThickness=1,0,8
    list.ScrollingDirection=Enum.ScrollingDirection.Y
    list.CanvasSize,list.ZIndex,list.Parent=UDim2.fromOffset(0,0),21,picker
    local names,rowConnections={},{ }
    local function clearRows()
        for _,c in ipairs(rowConnections)do c:Disconnect()end;rowConnections={}
        for _,v in ipairs(list:GetChildren())do v:Destroy()end
    end
    local function basename(path)return path:match("[^/\\]+$")or path end
    local function hide()picker.Visible=false;search:ReleaseFocus()end
    local function render()
        clearRows()
        local query=string.lower(search.Text):match("^%s*(.-)%s*$")
        local count=0
        for _,path in ipairs(names)do
            if query==""or string.find(string.lower(basename(path)),query,1,true)then
                local selectedPath=path
                local row=widget(list,"TextButton",basename(path),0,count*38,470,34)
                row.Name="FileRow";row.TextWrapped=false;row.TextTruncate=Enum.TextTruncate.AtEnd
                row.TextXAlignment=Enum.TextXAlignment.Left;row.ZIndex=22
                if filename.Text==path then row.BackgroundColor3=Color3.fromRGB(27,107,87)end
                rowConnections[#rowConnections+1]=row.MouseButton1Click:Connect(idle(function()
                    filename.Text=selectedPath;hide()
                    log("Выбран файл: "..selectedPath..". Нажми Load File.")
                end))
                count=count+1
            end
        end
        heading.Text="Файлы: "..count.." / "..#names
        if count==0 then
            local empty=widget(list,"TextLabel",#names==0 and"Нет файлов .autov2 / .zerojjs"or"Совпадений нет",0,0,470,64)
            empty.BackgroundTransparency=1;empty.ZIndex=22
        end
        list.CanvasSize=UDim2.fromOffset(0,count*38)
        list.CanvasPosition=Vector2.new(0,0)
    end
    local function readNames()
        assert(type(listfiles)=="function","listfiles unavailable")
        local found,seen={},{ }
        for _,path in ipairs(listfiles(""))do
            if type(path)=="string"then
                local name=string.lower(basename(path))
                local key=string.lower((path:gsub("\\","/")))
                if(name:match("%.autov2$")or name:match("%.zerojjs$"))and not name:find("zero_jjs_resume_source_",1,true)and not seen[key]then
                    seen[key]=true;found[#found+1]=path
                end
            end
        end
        table.sort(found,function(a,b)
            local aa,bb=string.lower(basename(a)),string.lower(basename(b))
            if aa==bb then return a<b end
            return aa<bb
        end)
        names=found;state.files=found
        render()
    end
    connect(listButton.MouseButton1Click,idle(function()
        if picker.Visible then hide();return end
        readNames();picker.Visible=true
    end))
    connect(refresh.MouseButton1Click,idle(readNames))
    connect(close.MouseButton1Click,hide)
    connect(search:GetPropertyChangedSignal("Text"),render)
    connect(build:GetPropertyChangedSignal("Visible"),function()if not build.Visible then hide()end end)
    connect(panel:GetPropertyChangedSignal("Visible"),function()if not panel.Visible then hide()end end)
    connect(UIS.InputBegan,function(input)if picker.Visible and input.KeyCode==Enum.KeyCode.Escape then hide()end end)
    connect(gui.Destroying,clearRows)
    state.hideFilePicker=hide
end
local function saveCurrent(selected,requestedName)
    run("Сохранение",function()
    state.releaseCaches()
    local data=snapshot(selected)
    local restorable,restoreError=pcall(Transfer.Validate,data,{MaxObjects=config.MaxObjects})
    gate()
    local partialOK,partialPlan=pcall(function()local _,plan=Transfer.Validate(data,{SkipUnsupportedParts=true,MaxObjects=config.MaxObjects});return plan end)
    gate()
    data.ExporterVersion="0.1.12"
    data.RestoreValidation={Pass=restorable,Error=not restorable and tostring(restoreError)or nil}
    data.PartialRestoreValidation={Pass=partialOK,Skipped=partialOK and partialPlan.Skipped or nil,Error=not partialOK and tostring(partialPlan)or nil}
    local name=(requestedName or saveName.Text):match("^%s*(.-)%s*$")
    if name==""then name="zero_jjs_map_"..os.time().."_"..Http:GenerateGUID(false):sub(1,8)..".autov2"end
    assert(not name:find("[/\\:]"),"Укажи только имя файла без папки")
    if not name:match("%.autov2$")then name=name..".autov2"end
    if type(isfile)=="function"then assert(not isfile(name),"Файл уже существует; выбери другое имя")end
    local raw=Http:JSONEncode(data)
    gate()
    writefile(name,raw)
    assert(readfile(name)==raw,"Содержимое сохранённого файла не прошло проверку чтением")
    filename.Text=name
    state.data,state.sourceRaw,state.sourceFile=data,raw,name
    log("Сохранён файл: "..name)
    return {Saved=true,File=name,Parts=#data.Parts,LogicBlocks=data.LogicBlocks and #data.LogicBlocks.Blocks or 0,Restorable=restorable,RestoreError=not restorable and tostring(restoreError)or nil,CanBuildWithSkips=config.SkipUnsupportedParts and partialOK,SkippedParts=partialOK and partialPlan.SkippedParts or 0,SkippedDecals=partialOK and partialPlan.SkippedDecals or 0,SkippedSettings=partialOK and partialPlan.SkippedSettings or 0}
end)
end
connect(saveButton.MouseButton1Click,function()saveCurrent()end)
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
    planFor(state.data)
    local shift=state.previewShift or transform();previewClear()
    Journal.Begin(assert(state.sourceRaw,"Load File again"),state.sourceFile,shift,config.CopyLogicBlocks,config.SkipUnsupportedParts)
    return Transfer.Build(state.data,shift,config.CopyLogicBlocks,{SkipUnsupportedParts=config.SkipUnsupportedParts,MaxObjects=config.MaxObjects})
end,true)end)
connect(resumeButton.MouseButton1Click,function()run("Продолжение",function()
    assert(state.data and state.sourceRaw,"Сначала Load File")
    assert(not workspace.StreamingEnabled,"Resume требует полной реплики карты: StreamingEnabled включён")
    local cp=Journal.Read(state.sourceRaw);local shift=cf(cp.Transform)
    local plan=planFor(state.data,cp.SkipUnsupportedParts==true)
    local requests=Reconcile.Requests(state.data,shift,cp.CopyLogicBlocks,false,plan.Geometry,plan.LogicBundle)
    progress("Поиск блоков контрольной точки",0,#requests)
    local matched=Reconcile.ResumeMatch(requests,candidates(),cp)
    local offer=state.resumeOffer
    local accepted=offer and offer.Raw==state.sourceRaw and offer.Token==cp.Token and offer.Keys or nil
    local recovery=Reconcile.ResumePlan(requests,matched,cp,accepted)
    if #recovery.Blocked>0 then
        state.resumeOffer=nil;resumeButton.Text="Resume / продолжить"
        local m=recovery.Blocked[1]
        error("Продолжение остановлено: "..m.Key.." ("..m.Status.."). "..(m.Reason=="Recorded block not found in loaded map"and"Ранее записанный блок не найден: сначала загрузи сохранённую часть карты."or"Используй Compare; неоднозначные объекты и logic не пропускаются автоматически."))
    end
    if #recovery.Offered>0 then
        local keys={};for _,m in ipairs(recovery.Offered)do keys[m.Key]=true end
        state.resumeOffer={Raw=state.sourceRaw,Token=cp.Token,Keys=keys}
        resumeButton.Text="Продолжить без "..#recovery.Offered.." спорных"
        return{Success=false,ContinuationOffered=true,Offered=recovery.Offered,Created=0,Deleted=0}
    end
    state.resumeOffer=nil;resumeButton.Text="Resume / продолжить"
    Journal.Activate(cp);state.acquireMatches=matched
    previewClear()
    local result=Transfer.Build(state.data,shift,cp.CopyLogicBlocks,{Resume=true,SkipUnsupportedParts=cp.SkipUnsupportedParts==true,MaxObjects=config.MaxObjects,DeferredGeometry=recovery.DeferredGeometry})
    result.Reused=state.job.Reused or 0;return result
end,true)end)
connect(settingsOnlyButton.MouseButton1Click,function()run("Только настройки",function()
    assert(state.data and state.data.LogicBlocks,"В файле нет физических logic blocks")
    assert(not workspace.StreamingEnabled,"Only settings требует полной реплики карты: StreamingEnabled включён")
    local shift,options=auditPlacement();options.OnlyLogic=true
    local plan=planFor(state.data,options.SkipUnsupportedParts)
    local requests=Reconcile.Requests(state.data,shift,true,true,nil,plan.LogicBundle)
    local matched=Reconcile.Match(requests,candidates(),options)
    for _,r in ipairs(requests)do assert(matched[r.Key].Status=="Matched","Только настройки: блок "..r.Key.." не найден однозначно. Сначала Compare.")end
    state.acquireMatches,state.settingsOnly=matched,true;previewClear()
    local skip=options.SkipUnsupportedParts;if skip==nil then skip=config.SkipUnsupportedParts end
    return Transfer.Build(state.data,shift,true,{SettingsOnly=true,SkipUnsupportedParts=skip,MaxObjects=config.MaxObjects})
end)end)
connect(scanButton.MouseButton1Click,function()run("Сравнение",function()
    assert(state.data,"Сначала Load File")
    local shift,options=auditPlacement()
    local scan=auditScan(shift,options)
    local report=Reconcile.Report(scan)
    writefile("zero_jjs_comparison.json",Http:JSONEncode(report))
    return {Success=true,Comparison=report}
end)end)
connect(repairButton.MouseButton1Click,function()run("Выбранные настройки",function()
    assert(state.auditScan and state.auditRaw==state.sourceRaw,"Сначала выполни Compare для загруженного файла")
    local any=false;for _,enabled in pairs(state.auditSelected)do if enabled then any=true;break end end
    assert(any,"Выбери строки настроек в Compare")
    local scan=auditScan(state.auditShift,state.auditOptions)
    local result=Reconcile.Repair(scan,state.auditSelected)
    state.auditSelected={}
    auditScan(state.auditShift,state.auditOptions)
    return result
end)end)
connect(previousPage.MouseButton1Click,idle(function()state.auditPage=state.auditPage-1;auditRender()end))
connect(nextPage.MouseButton1Click,idle(function()state.auditPage=state.auditPage+1;auditRender()end))
connect(selectPage.MouseButton1Click,idle(function()
    if not state.auditScan then return end
    for i=(state.auditPage-1)*40+1,math.min(state.auditPage*40,#state.auditScan.Rows)do local row=state.auditScan.Rows[i];if row.Args then state.auditSelected[row.Id]=true end end
    auditRender()
end))
connect(previewButton.MouseButton1Click,idle(preview));connect(hideButton.MouseButton1Click,idle(previewClear))
connect(pauseButton.MouseButton1Click,function()
    if not state.busy then return end
    if state.paused then
        state.paused=false;state.pauseRequested=false;pauseButton.Text="Pause / Resume";log("Продолжение. Build Mode должен быть включён.")
    elseif state.pauseRequested then
        state.pauseRequested=false;pauseButton.Text="Pause / Resume";log("Запрос паузы отменён")
    else
        state.pauseRequested=true;pauseButton.Text="Ожидание подтверждений…"
        log("Пауза запрошена. Дождись «Пауза подтверждена» перед выключением Build Mode.")
    end
end)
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
local SelectionUI=makeSelectionUI({state=state,body=bodies.Select,widget=widget,connect=connect,idle=idle,run=run,gate=gate,player=player,log=log,progress=progress,candidates=candidates,live=live,apply=apply,logicMatches=logicMatches,poseMatches=poseMatches,color=color,components=components,decode=function(v)return Http:JSONDecode(v)end,encode=function(v)return Http:JSONEncode(v)end,write=writefile,save=saveCurrent,logicRoot=logicRoot,destructRoot=destructRoot},Logic)
local priorRelease=state.releaseCaches
state.releaseCaches=function()priorRelease();SelectionUI.Release()end
do
    local recoveryButton=widget(build,"TextButton","После краша: анализ",256,294,246,36)
    local ready=false
    local function snapshot(p)
        return{CFrame=p.CFrame,Size=p.Size,ClassName=p.ClassName,Name=p.Name,Shape=(p:IsA("Part")or p:IsA("SpawnLocation"))and p.Shape.Name or nil,Style=p:IsA("TrussPart")and p.Style.Name or nil}
    end
    local function same(p,s)
        if not(s and live(p)and p.CFrame==s.CFrame and p.Size==s.Size and p.ClassName==s.ClassName and p.Name==s.Name)then return false end
        if s.Shape and p.Shape.Name~=s.Shape then return false end
        if s.Style and p.Style.Name~=s.Style then return false end
        return true
    end
    local recovery=makeCrashRecovery({
        gate=gate,yield=function()task.wait()end,clock=os.clock,progress=progress,
        cooperate=(function()local last=0;return function()if os.clock()-last>=0.004 then task.wait();last=os.clock()end end end)(),
        streaming=function()return workspace.StreamingEnabled end,jobId=function()return game.JobId end,
        validateWorld=function()
            local current=workspace:FindFirstChild("Map");local core=current and current:FindFirstChild("Core");local destruct=current and current:FindFirstChild("Destructible")
            assert(current==map and core and core:FindFirstChild("Buildable")==coreRoot and destruct and destruct:FindFirstChild("Buildable")==destructRoot and workspace:FindFirstChild("Logic")==logicRoot,"Контейнеры карты заменены: перезапусти скрипт после завершения загрузки карты")
        end,
        source=function()return state.sourceRaw,state.data,state.sourceFile end,readCheckpoint=Journal.ReadRecoveryContext,candidates=candidates,snapshot=snapshot,same=same,
        requests=function(data,cp)
            local plan=planFor(data,cp.SkipUnsupportedParts==true)
            return Reconcile.Requests(data,cf(cp.Transform),cp.CopyLogicBlocks,false,plan.Geometry,plan.LogicBundle)
        end,
        begin=function(fresh,seeds)
            previewClear();auditClear()
            progress("Запись контрольной точки",0,#seeds)
            if fresh.Checkpoint.RecoveryOnly then
                Journal.BeginRecovery(fresh.Raw,fresh.File,cf(fresh.Checkpoint.Transform),fresh.Checkpoint.CopyLogicBlocks,fresh.Checkpoint.SkipUnsupportedParts,seeds,fresh.Checkpoint)
            else
                Journal.Activate(fresh.Checkpoint)
                for i,entry in ipairs(seeds)do Journal.Bind(entry.Part,entry.Request,false);if i%512==0 then gate();task.wait()end end
                Journal.Save()
            end
            state.acquireMatches=fresh.Matches;state.recoverySnapshots=fresh.Snapshots;state.recoverySame=same
            state.job.RecoverySummary=fresh.Summary
        end,
        build=function(fresh)
            return Transfer.Build(fresh.Data,cf(fresh.Checkpoint.Transform),fresh.Checkpoint.CopyLogicBlocks,{Resume=true,SkipUnsupportedParts=fresh.Checkpoint.SkipUnsupportedParts==true,MaxObjects=config.MaxObjects})
        end,
    },Reconcile)
    state.invalidateRecovery=function()recovery.Clear();ready=false;recoveryButton.Text="После краша: анализ"end
    local release=state.releaseCaches
    state.releaseCaches=function()release();state.invalidateRecovery()end
    connect(recoveryButton.MouseButton1Click,function()
        run("Восстановление после краша",function()
            local result
            if ready then result=recovery.Apply()
            else state.releaseCaches();result=recovery.Analyze()end
            ready=result.RecoveryReview and result.Summary.CanRecover or false
            recoveryButton.Text=ready and"Достроить отсутствующее"or"После краша: анализ"
            return result
        end,true)
    end)
end
do
    local photo=bodies.Photo
    local hint=widget(photo,"TextLabel","Фото обрабатывается локальной программой на ПК.\n1. Запусти node photo/server.cjs.\n2. Открой http://127.0.0.1:8765.\n3. Выбери фото → создай → скачай .autov2.\n4. Перенеси файл в Potassium/workspace.",0,0,502,140);hint.BackgroundTransparency=1
    local path=widget(photo,"TextBox","",0,154,502,36)
    path.PlaceholderText="Имя скачанного zero_photo_....autov2";path.ClearTextOnFocus=false
    local find=widget(photo,"TextButton","Найти файл фото в workspace",0,202,502,36)
    local open=widget(photo,"TextButton","Загрузить для Build",0,250,502,40)
    local copy=widget(photo,"TextButton","Скопировать адрес обработчика",0,302,502,36)
    connect(find.MouseButton1Click,idle(function()
        assert(type(listfiles)=="function","listfiles unavailable")
        local files={};for _,p in ipairs(listfiles(""))do if p:match("zero_photo_[^/\\]+%.autov2$")then files[#files+1]=p end end
        table.sort(files);assert(#files>0,"Сначала скачай .autov2 и перенеси в workspace")
        state.photoIndex=((state.photoIndex or 0)%#files)+1;path.Text=files[state.photoIndex]
        log("Фото-файл "..state.photoIndex.." / "..#files)
    end))
    connect(open.MouseButton1Click,idle(function()assert(path.Text~="","Укажи имя файла");loadCurrent(path.Text);for n,b in pairs(bodies)do b.Visible=n=="Build"end end))
    connect(copy.MouseButton1Click,idle(function()assert(type(setclipboard)=="function","Открой http://127.0.0.1:8765 в браузере");setclipboard("http://127.0.0.1:8765");log("Адрес обработчика скопирован")end))
end
do
    local disabled={}
    state.onBusyChanged=function(busy)
        if busy then
            if state.hideFilePicker then state.hideFilePicker()end
            for _,body in pairs(bodies)do for _,button in ipairs(body:GetDescendants())do
                if button:IsA("TextButton")and button~=pauseButton and button~=stopButton and button~=modeButton then
                    local hasInteractable,interactable=pcall(function()return button.Interactable end)
                    disabled[button]={Active=button.Active,Auto=button.AutoButtonColor,Text=button.TextTransparency,Background=button.BackgroundTransparency,Interactable=interactable,HasInteractable=hasInteractable and type(interactable)=="boolean"}
                    if hasInteractable and type(interactable)=="boolean"then button.Interactable=false end
                    button.Active=false;button.AutoButtonColor=false;button.TextTransparency=0.45;button.BackgroundTransparency=0.45
                end
            end end
        else
            for button,prior in pairs(disabled)do if button.Parent then button.Active=prior.Active;button.AutoButtonColor=prior.Auto;button.TextTransparency=prior.Text;button.BackgroundTransparency=prior.Background;if prior.HasInteractable then button.Interactable=prior.Interactable end end end
            disabled={}
        end
    end
end
local minimized=false
local function setMinimized(value)
    minimized=value;panel.Visible=not value;restoreButton.Visible=value
    if value then
        local camera=workspace.CurrentCamera;local viewport=camera and camera.ViewportSize or Vector2.new(1920,1080)
        restoreButton.Position=UDim2.fromOffset(math.clamp(panel.Position.X.Offset,0,math.max(0,viewport.X-150)),math.clamp(panel.Position.Y.Offset,0,math.max(0,viewport.Y-42)))
        drag=nil
    end
end
connect(minimizeButton.MouseButton1Click,function()setMinimized(true)end)
connect(restoreButton.MouseButton1Click,function()setMinimized(false)end)
connect(title.MouseButton2Click,function()setMinimized(not minimized)end)
state.close=function()
    if state.busy then state.cancel=true;state.paused=false;log("Остановка; после завершения нажми закрыть ещё раз");return end
    checkpoint(true);SelectionUI.Release();auditClear();previewClear();for _,c in ipairs(state.connections)do c:Disconnect()end
    gui:Destroy();if env.ZeroJJSBuilder==state then env.ZeroJJSBuilder=nil end
end
connect(closeButton.MouseButton1Click,state.close)
gui.Parent=assert(player:WaitForChild("PlayerGui",10),"PlayerGui missing")
log("Готово. Stealer сохраняет карту; Build загружает .autov2. Режим Batch.")

