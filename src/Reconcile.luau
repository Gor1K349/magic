-- Read-only matching and difference planning. No Create/Delete command lives here.
return function(D,Logic)
    local R={}
    function R.Requests(data,shift,copyLogic,onlyLogic,geometry,logicBundle)
        local requests={}
        if not onlyLogic then
            for i,p in ipairs(data.Parts)do if not geometry or geometry[i]then requests[#requests+1]={Key="g:"..i,Kind="geometry",Index=i,Name=assert(Logic.GeometrySpec(p)).Name,ClassName=p.ClassName,CFrame=shift*D.cf(p.CFrame),Size=p.Size,Record=p}end end
        end
        local bundle=logicBundle or data.LogicBlocks
        if copyLogic and bundle then
            for i,p in ipairs(bundle.Blocks)do requests[#requests+1]={Key="l:"..i,Kind="logic",Index=i,Name=p.Name,ClassName=p.ClassName,CFrame=shift*D.cf(p.WorldCFrame),Size=p.Size,Record=p}end
        end
        return requests
    end
    local function compatible(c,r)
        return c.Kind==r.Kind and c.ClassName==r.ClassName and(r.Kind~="logic"or c.Name==r.Name)
    end
    function R.Match(requests,candidates,options)
        options=options or{}
        local matches,uses={},{}
        local grid,tags={},{}
        local function prefix(kind,class,name)return kind..":"..class..":"..(kind=="logic"and name or"")..":"end
        local function cell(v)return math.floor(v/0.1)end
        if D.position then
            for _,c in ipairs(candidates)do
                local v=D.position(c.Part)
                local key=prefix(c.Kind,c.ClassName,c.Name)..cell(v[1])..":"..cell(v[2])..":"..cell(v[3])
                grid[key]=grid[key]or{};grid[key][#grid[key]+1]=c
                if c.Tag then tags[c.Tag]=tags[c.Tag]or{};tags[c.Tag][#tags[c.Tag]+1]=c end
            end
        end
        local function nearby(r,hint)
            if not D.position then return candidates end
            local result,seen={},{}
            local function add(c)if not seen[c.Part]then result[#result+1]=c;seen[c.Part]=true end end
            local function around(pose)
                local v=D.position(pose);local x,y,z=cell(v[1]),cell(v[2]),cell(v[3])
                local root=prefix(r.Kind,r.ClassName,r.Name)
                for a=-1,1 do for b=-1,1 do for c=-1,1 do
                    for _,candidate in ipairs(grid[root..(x+a)..":"..(y+b)..":"..(z+c)]or{})do add(candidate)end
                end end end
            end
            around(r.CFrame)
            if hint then around(D.cf(hint.CFrame))end
            for _,candidate in ipairs(options.Token and tags[options.Token.."|"..r.Key]or{})do add(candidate)end
            return result
        end
        for i,r in ipairs(requests)do
            D.gate()
            local exact,tagged,occupied={},{},false
            local hint=options.Records and options.Records[r.Key]
            for _,c in ipairs(nearby(r,hint))do
                if compatible(c,r)then
                    local mine=options.Token and c.Tag==options.Token.."|"..r.Key
                    if mine then tagged[#tagged+1]=c end
                    local foreign=options.Token and c.Tag and not mine
                    if D.near(c.Part,r.CFrame)then occupied=true end
                    if not foreign and(D.poseMatches(c.Part,r.CFrame,r.Size)or(hint and D.poseMatches(c.Part,D.cf(hint.CFrame),hint.Size)))then exact[#exact+1]=c end
                end
            end
            local found=#tagged>0 and tagged or exact
            local status
            if #found==0 then status=(hint or occupied)and"Unresolved"or"Missing"
            elseif #found==1 then status="Matched"
            else status="Ambiguous"end
            local entry={Key=r.Key,Request=r,Status=status,Candidates=found,Part=#found==1 and found[1].Part or nil}
            matches[r.Key]=entry
            for _,c in ipairs(found)do uses[c.Part]=(uses[c.Part]or 0)+1 end
            if D.yield and i%25==0 then D.yield()end
        end
        -- Reject many-to-one assignment, even when each individual search had one hit.
        for _,m in pairs(matches)do
            if m.Part and uses[m.Part]>1 then m.Status="Ambiguous";m.Part=nil end
        end
        return matches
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
            else blocked[#blocked+1]={Key=r.Key,Status=m.Status,Name=r.Name}end
            if D.yield and i%100==0 then D.yield()end
        end
        return{DeferredGeometry=deferred,Offered=offered,Blocked=blocked,CanContinue=#offered==0 and #blocked==0}
    end
    function R.Scan(data,shift,copyLogic,candidates,options)
        options=options or{}
        local requests=R.Requests(data,shift,copyLogic,options.OnlyLogic,options.Geometry,options.LogicBundle)
        local matches=R.Match(requests,candidates,options)
        local scan={Matches=matches,Rows={},Counts={Matched=0,Missing=0,Ambiguous=0,Unresolved=0,Differences=0},Shift=shift,Skipped=options.Skipped or{}}
        local function row(m,op,expected,actual,args,check,prepare)
            scan.Rows[#scan.Rows+1]={Id=m.Key.."/"..op,Key=m.Key,Kind=m.Request.Kind,Index=m.Request.Index,Name=m.Request.Name,Property=op,Status=m.Status,Expected=brief(expected),Actual=brief(actual),Part=m.Part,Request=m.Request,Args=args,Check=check,Prepare=prepare}
            if args then scan.Counts.Differences=scan.Counts.Differences+1 end
        end
        for _,r in ipairs(requests)do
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
