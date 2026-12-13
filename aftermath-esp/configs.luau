-- Local JSON presets and configuration library. Never evaluates config text as code.
return function(D)
local U=D.UI;local H=game:GetService("HttpService")
local directory="zero_aftermath/configs/"
local files={}
local function status(s)U.Footer.Text=s end
local function safe(s)
    return type(s)=="string"and #s>=1 and #s<=40 and s:match("^[%w_-]+$")~=nil
end
local function prepare()
    if type(makefolder)=="function"then
        pcall(makefolder,"zero_aftermath");pcall(makefolder,"zero_aftermath/configs")
    end
end
local group="Local library"
local name=U.Text("Config",group,"New config name",function(s)
    if s~=""and not safe(s)then status("Use 1-40 letters A-Z, digits, _ or -")end
end,1)
local warning
local draw
local function selectName(key)
    name.Text=key;draw(files,key,true,warning);status("Selected "..key.."  |  Load to apply")
end
local function refresh(saved,quiet)
    local ok,paths=false,nil
    if type(listfiles)=="function"then
        ok,paths=pcall(listfiles,directory)
        if not ok or type(paths)~="table"then ok,paths=pcall(listfiles,directory:sub(1,-2))end
    end
    local byName={}
    if ok and type(paths)=="table"then
        warning=nil
        for _,path in ipairs(paths)do
            local key=type(path)=="string"and path:match("([^/\\]+)%.[jJ][sS][oO][nN]$")
            if safe(key)then byName[key:lower()]=key end
        end
    else
        warning="Listing unavailable | session only"
        for _,key in ipairs(files)do byName[key:lower()]=key end
    end
    if saved then byName[saved:lower()]=saved end
    files={}
    for _,key in pairs(byName)do table.insert(files,key)end
    table.sort(files,function(a,b)return a:lower()<b:lower()end)
    draw(files,name.Text,true,warning)
    if not quiet then status(warning or (#files.." saved configs"))end
end
local function keyName()
    local key=name.Text
    if not safe(key)then status("Enter a name or select a config first (A-Z, 0-9, _ or -)");return end
    for _,k in ipairs(files)do if k:lower()==key:lower()then return k end end
    return key
end
local function save()
    local key=keyName();if not key then return end
    if type(writefile)~="function"then status("Saving unavailable: writefile missing");return end
    prepare()
    local ok,err=pcall(function()
        local payload=H:JSONEncode({Schema="ZeroAftermathConfig1",PlaceId=game.PlaceId,Settings=D.Snapshot()})
        local path=directory..key..".json"
        writefile(path,payload)
        if type(readfile)=="function"and readfile(path)~=payload then error("File verification failed")end
    end)
    if not ok then status("Save failed: "..tostring(err));return end
    U.ConfigName=key;name.Text=key;refresh(key,true);status("Saved "..key)
end
local function loadSelected()
    local key=keyName();if not key then return end
    if type(readfile)~="function"then status("Loading unavailable: readfile missing");return end
    local ok,data=pcall(function()return H:JSONDecode(readfile(directory..key..".json"))end)
    if not ok or type(data)~="table"or data.Schema~="ZeroAftermathConfig1"or data.PlaceId~=game.PlaceId or type(data.Settings)~="table"then
        status("Missing, invalid or incompatible config: "..key);return
    end
    local loaded,err=pcall(D.Apply,data.Settings)
    if loaded then U.ConfigName=key;name.Text=key;refresh(key,true);status("Loaded "..key)else status("Load failed: "..tostring(err))end
end
local function action(label,old,fn)
    U.Action("Config",group,label,fn,1,"Config/Local library/"..old)
end
action("Save / overwrite","Save / overwrite named config",save)
action("Load selected","Load named config",loadSelected)
draw=U.ConfigList("Config",group,1,selectName)
name:GetPropertyChangedSignal("Text"):Connect(function()draw(files,name.Text,false,warning)end)
action("Refresh","Refresh library",function()refresh()end)
action("Next config","Select next saved config",function()
    if #files==0 then refresh()end
    if #files==0 then return end
    for i,key in ipairs(files)do
        if key:lower()==name.Text:lower()then selectName(files[i%#files+1]);return end
    end
    selectName(files[1])
end)
prepare();refresh(nil,true)
for _,preset in ipairs({"Visuals light","Lead guide","Low load"})do local key=preset
    U.Action("Config","Presets",key,function()D.Preset(key);U.ConfigName=key;status("Applied preset: "..key)end,2)
end
U.Note("Config","Presets","Presets describe behavior and load. They make no claim about detection or ban probability. Aim/trigger stay disabled unless you enable them.",2)
function D.RoundTrip()
    local before=D.Snapshot();local serialized=H:JSONEncode(before);local restored=H:JSONDecode(serialized)
    D.Apply(restored);return {Schema=true,Bytes=#serialized}
end
return {Refresh=refresh,RoundTrip=D.RoundTrip}
end
