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
