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
