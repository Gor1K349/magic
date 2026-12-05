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
    function C.Read(raw)
        local candidates,damaged=readSlots()
        assert(#candidates>0,"Контрольной точки нет. Для старой постройки используй Compare или Only settings.")
        local cp=candidates[1]
        assert(cp.PlaceId==D.placeId and cp.PlaceVersion==D.placeVersion,"Другая версия игры в контрольной точке")
        assert(cp.JobId==D.jobId,"Контрольная точка другого сервера. Вернись в тот же сервер или начни новую постройку.")
        assert(type(cp.SourceShadow)=="string"and cp.SourceShadow:match("^zero_jjs_resume_source_%w+%.autov2$"),"Invalid source snapshot path")
        assert(D.read(cp.SourceShadow)==raw,"Загружен другой файл: исходные байты не совпадают с контрольной точкой")
        assert(type(cp.Token)=="string"and type(cp.Transform)=="table"and #cp.Transform==12,"Invalid checkpoint")
        assert(type(cp.PendingFile)=="string"and cp.PendingFile:match("^zero_jjs_pending_%w+%.json$"),"Invalid pending journal path")
        local pendingOK,outstanding=pcall(function()return D.decode(D.read(cp.PendingFile))end)
        if pendingOK and type(outstanding)=="table"then
            for key,r in pairs(outstanding)do if not cp.Records[key]then r.Pending=true;cp.Records[key]=r end end
        else cp.IncompleteMetadata=true end
        if damaged then cp.IncompleteMetadata=true end
        return cp
    end
    function C.Activate(cp)
        current=cp;refs={};pending={}
        for key,r in pairs(cp.Records)do if r.Pending then pending[key]=r end end
        return cp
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
