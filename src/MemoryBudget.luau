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
