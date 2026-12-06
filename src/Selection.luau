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
