-- Local JSON presets and configuration library. Never evaluates config text as code.
return function(D)
local U=D.UI;local H=game:GetService("HttpService")
local directory="zero_aftermath/configs/"
local current="my_config";local files={};local index=0
local function status(s)U.Footer.Text=s end
local function safe(s)
    return type(s)=="string"and #s>=1 and #s<=40 and string.match(s,"^[%w_-]+$")~=nil
end
local function prepare()
    if type(writefile)~="function"or type(readfile)~="function"then status("Executor file API unavailable");return false end
    if type(makefolder)=="function"then pcall(makefolder,"zero_aftermath");pcall(makefolder,"zero_aftermath/configs")end
    return true
end
local name=U.Text("Config","Local library","Config name: letters, digits, _ or -",function(s)if safe(s)then current=s else status("Invalid config name")end end,1)
name.Text=current
local function refresh()
    files={};index=0
    if type(listfiles)=="function"then
        local ok,paths=pcall(listfiles,directory)
        if ok then for _,p in ipairs(paths)do local base=string.match(p,"([^/\\]+)%.json$");if safe(base)then table.insert(files,base)end end end
    end
    table.sort(files);status(tostring(#files).." local configs found")
end
U.Action("Config","Local library","Save / overwrite named config",function()
    current=name.Text;if not safe(current)or not prepare()then return end
    local payload={Schema="ZeroAftermathConfig1",PlaceId=game.PlaceId,Settings=D.Snapshot()}
    local ok,err=pcall(writefile,directory..current..".json",H:JSONEncode(payload));status(ok and "Saved "..current or "Save failed: "..tostring(err))
end,1)
U.Action("Config","Local library","Load named config",function()
    current=name.Text;if not safe(current)or not prepare()then return end
    local ok,data=pcall(function()return H:JSONDecode(readfile(directory..current..".json"))end)
    if not ok or type(data)~="table"or data.Schema~="ZeroAftermathConfig1"or data.PlaceId~=game.PlaceId then status("Invalid or incompatible config");return end
    local loaded,err=pcall(D.Apply,data.Settings);status(loaded and "Loaded "..current or "Load failed: "..tostring(err))
end,1)
U.Action("Config","Local library","Refresh library",refresh,1)
U.Action("Config","Local library","Select next saved config",function()
    if #files==0 then refresh()end;if #files==0 then return end
    index=index%#files+1;current=files[index];name.Text=current;status("Selected "..current)
end,1)
U.Note("Config","Local library","JSON files are saved locally under zero_aftermath/configs. No player/session reports or license keys are stored in configs.",1)
for _,preset in ipairs({"Visuals light","Lead guide","Low load"})do local key=preset
    U.Action("Config","Presets",key,function()D.Preset(key);status("Applied preset: "..key)end,2)
end
U.Note("Config","Presets","Presets describe behavior and load. They make no claim about detection or ban probability. Aim/trigger stay disabled unless you enable them.",2)
function D.RoundTrip()
    local before=D.Snapshot();local serialized=H:JSONEncode(before);local restored=H:JSONDecode(serialized)
    D.Apply(restored);return {Schema=true,Bytes=#serialized}
end
return {Refresh=refresh,RoundTrip=D.RoundTrip}
end
