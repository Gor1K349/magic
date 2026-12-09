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
