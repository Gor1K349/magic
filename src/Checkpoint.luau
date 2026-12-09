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
