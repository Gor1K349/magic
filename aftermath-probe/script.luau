-- zero Aftermath probe 0.1.0: bounded, read-only scene diagnostics.
-- Does not execute game modules, invoke remotes, or change gameplay state.
local LIMIT = {Nodes = 30000, Models = 240, Details = 80, Vegetation = 120, Fields = 120}
local Players = game:GetService("Players")
local Http = game:GetService("HttpService")
local Tags = game:GetService("CollectionService")
local player = Players.LocalPlayer
assert(player, "Aftermath probe requires a client")
local report = {Schema = "ZeroAftermathProbe1", Time = os.time(), PlaceId = game.PlaceId,
    PlaceVersion = game.PlaceVersion, Players = {}, Models = {}, Vegetation = {}, Fields = {},
    WorkspaceChildren = {}, Counts = {}, Limits = LIMIT, Notes = {}}
local function path(x) return x and x:GetFullName() or nil end
local function vec(v) return {v.X, v.Y, v.Z} end
local function basic(x)
    local kind = typeof(x)
    if kind == "string" then return string.sub(x, 1, 160) end
    if kind == "boolean" then return x end
    if kind == "number" and x == x and math.abs(x) < math.huge then return x end
    if kind == "Vector3" then return vec(x) end
    return "<" .. kind .. ">"
end
local function attributes(x)
    local out, n = {}, 0
    for k, v in pairs(x:GetAttributes()) do
        n = n + 1
        if n > 24 then out.Truncated = true; break end
        out[k] = basic(v)
    end
    return out
end
local function describe(x)
    local d = {Name = x.Name, Class = x.ClassName, Path = path(x), Attributes = attributes(x),
        Tags = Tags:GetTags(x)}
    if x:IsA("BasePart") then
        d.Position, d.Size = vec(x.Position), vec(x.Size)
        d.Transparency, d.Anchored = x.Transparency, x.Anchored
    elseif x:IsA("Model") then
        d.PrimaryPart = path(x.PrimaryPart)
    elseif x:IsA("ObjectValue") then d.Value = path(x.Value)
    elseif x:IsA("ValueBase") then
        local ok, value = pcall(function() return x.Value end)
        if ok then d.Value = basic(value) end
    end
    return d
end
local identities = {}
for _, p in ipairs(Players:GetPlayers()) do
    identities[string.lower(p.Name)] = true
    identities[tostring(p.UserId)] = true
    local d = describe(p)
    d.UserId, d.LocalPlayer, d.Character = p.UserId, p == player, path(p.Character)
    d.Children = {}
    for _, child in ipairs(p:GetChildren()) do
        if #d.Children < 32 then table.insert(d.Children, describe(child)) end
    end
    table.insert(report.Players, d)
end
local camera = workspace.CurrentCamera
if camera then
    report.Camera = {Path = path(camera), Type = tostring(camera.CameraType),
        Subject = path(camera.CameraSubject), Position = vec(camera.CFrame.Position),
        Focus = vec(camera.Focus.Position), FOV = camera.FieldOfView,
        MinZoom = player.CameraMinZoomDistance, MaxZoom = player.CameraMaxZoomDistance,
        Mode = tostring(player.CameraMode)}
end
for _, child in ipairs(workspace:GetChildren()) do
    table.insert(report.WorkspaceChildren, describe(child))
end
local function staminaName(name)
    name = string.lower(name)
    return string.find(name, "stamina", 1, true) or string.find(name, "energy", 1, true)
        or string.find(name, "sprint", 1, true) or string.find(name, "exhaust", 1, true)
end
local function field(x)
    if #report.Fields >= LIMIT.Fields then return end
    local matched = staminaName(x.Name)
    for key in pairs(x:GetAttributes()) do if staminaName(key) then matched = true end end
    if matched then
        local d = describe(x)
        if x:IsA("TextLabel") or x:IsA("TextBox") then d.Text = string.sub(x.Text, 1, 120) end
        if x:IsA("GuiObject") then d.Visible = x.Visible; d.Size = tostring(x.Size) end
        table.insert(report.Fields, d)
    end
end
-- Breadth-first traversal avoids a single unbounded GetDescendants allocation.
local queue, head, inspected, models = {workspace, player}, 1, 0, {}
local vegetationMatches, modelMatches = 0, 0
while head <= #queue and inspected < LIMIT.Nodes do
    local x = queue[head]
    head, inspected = head + 1, inspected + 1
    field(x)
    local name = string.lower(x.Name)
    local foliage = string.find(name, "leaf", 1, true) or string.find(name, "leaves", 1, true)
        or string.find(name, "foliage", 1, true) or string.find(name, "bush", 1, true)
        or string.find(name, "shrub", 1, true) or string.find(name, "tree", 1, true)
    for _, tag in ipairs(Tags:GetTags(x)) do
        local t = string.lower(tag)
        if string.find(t, "foliage", 1, true) or string.find(t, "vegetation", 1, true) then foliage = true end
    end
    if foliage then
        vegetationMatches = vegetationMatches + 1
        if #report.Vegetation < LIMIT.Vegetation then table.insert(report.Vegetation, describe(x)) end
    end
    if x:IsA("Model") then
        modelMatches = modelMatches + 1
        local score = identities[name] and 100 or 0
        if x:FindFirstChildOfClass("Humanoid") then score = score + 20 end
        if x:FindFirstChildOfClass("AnimationController") then score = score + 20 end
        if x:FindFirstChild("Head") then score = score + 10 end
        if x.PrimaryPart then score = score + 5 end
        if string.find(name, "character", 1, true) or string.find(name, "player", 1, true) then score = score + 10 end
        local candidate = {Object = x, Score = score, Sequence = inspected}
        table.insert(models, candidate)
    end
    for _, child in ipairs(x:GetChildren()) do
        if #queue < LIMIT.Nodes then table.insert(queue, child) else report.QueueTruncated = true; break end
    end
    if inspected % 300 == 0 then task.wait() end
end
table.sort(models, function(a, b)
    if a.Score == b.Score then return a.Sequence < b.Sequence end
    return a.Score > b.Score
end)
for i = 1, math.min(#models, LIMIT.Models) do
    local candidate = models[i]
    local d = describe(candidate.Object)
    d.Score, d.Sample = candidate.Score, {}
    local pending, index = {candidate.Object}, 1
    while index <= #pending and index <= LIMIT.Details do
        local x = pending[index]
        index = index + 1
        if x ~= candidate.Object then table.insert(d.Sample, describe(x)) end
        for _, child in ipairs(x:GetChildren()) do
            if #pending < LIMIT.Details then table.insert(pending, child) else d.SampleTruncated = true; break end
        end
    end
    table.insert(report.Models, d)
    if i % 20 == 0 then task.wait() end
end
report.Counts = {Inspected = inspected, ModelsSeen = modelMatches, ModelsReported = #report.Models,
    VegetationMatches = vegetationMatches, Players = #report.Players, Fields = #report.Fields}
report.ScanTruncated = report.QueueTruncated or head <= #queue
table.insert(report.Notes, "Model scores are search heuristics, not verified player associations.")
table.insert(report.Notes, "Only client-visible instances; no module execution or hidden runtime access.")
local json = Http:JSONEncode(report)
local filename = "zero_aftermath_probe_" .. tostring(game.PlaceVersion) .. "_" .. tostring(report.Time) .. ".json"
local saved = false
if type(writefile) == "function" then
    saved = pcall(writefile, filename, json)
end
print("[zero Aftermath probe] " .. Http:JSONEncode({File = filename, Saved = saved,
    Counts = report.Counts, Truncated = report.ScanTruncated, Bytes = #json}))
-- Indexed chunks allow collection even when executor file writing is unavailable.
local size, count = 12000, math.ceil(#json / 12000)
for i = 1, count do
    print("[AFPROBE " .. tostring(report.Time) .. " " .. tostring(i) .. "/" .. tostring(count) .. "] "
        .. string.sub(json, (i - 1) * size + 1, i * size))
    if i % 5 == 0 then task.wait() end
end
