-- Read replicated equipped slots and gun references. Never request another inventory from the server.
return function()
local A={Ready=false,Definitions=0,Rarities={}}
local moduleByName,byGun,cache={},{},{}
local readCache=setmetatable({},{__mode="k"})
local root=game.ReplicatedStorage:FindFirstChild("EmberSharedLibrary")
root=root and root:FindFirstChild("GameShared")
local items=root and root:FindFirstChild("Item");items=items and items:FindFirstChild("Items")
if items then for _,m in ipairs(items:GetDescendants())do if m:IsA("ModuleScript")then moduleByName[m.Name:gsub("%.item$","")]=m end end end
local function load(name)
    if type(name)~="string"then return end;name=name:gsub("%.item$","")
    if cache[name]~=nil then return cache[name]or nil end
    local m=moduleByName[name];if not m then return end
    local ok,t=pcall(require,m)
    if ok and type(t)=="table"and type(t.ClassName)=="string"then cache[name]=t;A.Definitions=A.Definitions+1;return t end
    cache[name]=false
end
task.spawn(function()
    local utility=root and root:FindFirstChild("Utilities");utility=utility and utility:FindFirstChild("RarityUtility")
    if utility then local ok,t=pcall(require,utility);if ok and type(t)=="table"and type(t.Rarities)=="table"then A.Rarities=t.Rarities end end
    local equipment=items and items:FindFirstChild("Equipment");local weapons=equipment and equipment:FindFirstChild("Weapon")
    if weapons then local n=0;for _,m in ipairs(weapons:GetDescendants())do if m:IsA("ModuleScript")then
        local t=load(m.Name);if t and type(t.GunName)=="string"then
            local old=byGun[t.GunName]
            if old==nil then byGun[t.GunName]=t elseif old and old.Rarity~=t.Rarity then byGun[t.GunName]=false end
        end
        n=n+1;if n%10==0 then task.wait()end
    end end end
    A.Ready=true
end)
local function json(s)
    if type(s)~="string"or s==""then return end
    local ok,t=pcall(game.HttpService.JSONDecode,game.HttpService,s);if ok and type(t)=="table"then return t end
end
local function record(t,fallback,source,slot)
    return {Name=t and t.DisplayName or fallback,Rarity=t and type(t.Rarity)=="string"and t.Rarity or "Unknown",Source=source,Slot=slot}
end
function A.Read(p)
    local previous=readCache[p];if previous and os.clock()-previous.Time<.5 then return previous.Items end
    local out={};local inventory=p:FindFirstChild("GunInventory")
    if inventory then for _,v in ipairs(inventory:GetChildren())do if v:IsA("ObjectValue")and v.Value then
        local gun=v.Value;local t=byGun[gun.Name]or load(gun.Name)
        local r=record(t,gun.Name,"GunInventory",v.Name)
        local a=v:FindFirstChild("BulletsInMagazine");local b=v:FindFirstChild("BulletsInReserve")
        r.Ammo=a and a.Value;r.Reserve=b and b.Value;r.Reference=v
        if gun.Name~="Fists"and gun.Name~="GenericItemThrow"then table.insert(out,r)end
    end end end
    local equipment=p:FindFirstChild("Equipment")
    if equipment then for _,v in ipairs(equipment:GetChildren())do if v:IsA("StringValue")then
        local data=json(v.Value);if data and type(data.ClassName)=="string"then
            table.insert(out,record(load(data.ClassName),data.ClassName:gsub("%.item$",""),"Equipment",v.Name))
        end
    end end end
    table.sort(out,function(a,b)if a.Rarity==b.Rarity then return a.Name<b.Name end;return a.Rarity<b.Rarity end)
    readCache[p]={Time=os.clock(),Items=out};return out
end
function A.Equipped(p)
    local selected=p:FindFirstChild("CurrentSelectedObject");local ref=selected and selected:IsA("ObjectValue")and selected.Value
    for _,r in ipairs(A.Read(p))do if r.Reference==ref then return r end end
    local gun=ref and ref:IsA("ObjectValue")and ref.Value
    return gun and record(nil,gun.Name,"GunInventory",ref.Name)or nil
end
return A
end
