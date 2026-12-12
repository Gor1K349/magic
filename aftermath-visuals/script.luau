-- zero Aftermath Visuals 0.1.0 | measured profile: place 112237800564065, build 353.
local PROFILE = {PlaceId = 112237800564065, Build = 353, FOV = 40,
    GuiName = "ZeroAftermathVisuals", RenderName = "ZeroAftermathVisualsFOV"}
assert(game.PlaceId == PROFILE.PlaceId, "Aftermath Visuals: wrong place")
local Players = game:GetService("Players")
local Run = game:GetService("RunService")
local Input = game:GetService("UserInputService")
local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui", 15)
assert(pg, "Aftermath Visuals: no PlayerGui")
local previous = pg:FindFirstChild(PROFILE.GuiName)
if previous then
    local stop = previous:FindFirstChild("Stop")
    if stop then stop:Fire() end
    previous:Destroy()
end
local function make(class, parent, properties)
    local x = Instance.new(class)
    for k, v in pairs(properties or {}) do x[k] = v end
    x.Parent = parent
    return x
end
local gui = make("ScreenGui", pg, {Name = PROFILE.GuiName, ResetOnSpawn = false})
local stop = make("BindableEvent", gui, {Name = "Stop"})
local command = make("BindableFunction", gui, {Name = "Command"})
local connections, snapshots = {}, {Leaves = {}, Bushes = {}}
local modes = {Leaves = false, Bushes = false, Zoom = false}
local busy, generation = {Leaves = false, Bushes = false}, {Leaves = 0, Bushes = 0}
local closed, minimized, targetFOV = false, false, PROFILE.FOV
local zoomCamera, originalFOV, lastFOV
local function connect(signal, fn)
    local c = signal:Connect(fn); table.insert(connections, c); return c
end
local function roots(kind)
    local world = workspace:FindFirstChild("world_assets")
    local static = world and world:FindFirstChild("StaticObjects")
    local out = {}
    if kind == "Leaves" then
        for _, name in ipairs({"TreeVisuals", "TreeLod"}) do
            local root = workspace:FindFirstChild(name)
            if root then table.insert(out, root) end
        end
        local trees = static and static:FindFirstChild("Trees")
        if trees then table.insert(out, trees) end
    else
        for _, name in ipairs({"Bushes", "Foliage"}) do
            local root = static and static:FindFirstChild(name)
            if root then table.insert(out, root) end
        end
    end
    return out
end
local function matches(part, kind)
    if not part:IsA("BasePart") then return false end
    if kind == "Leaves" then
        local name = string.lower(part.Name)
        if not string.find(name, "leaf", 1, true) and not string.find(name, "leaves", 1, true) then return false end
    end
    for _, root in ipairs(roots(kind)) do if part:IsDescendantOf(root) then return true end end
    return false
end
local function hide(part, kind)
    local saved = snapshots[kind]
    if saved[part] == nil then saved[part] = part.LocalTransparencyModifier end
    part.LocalTransparencyModifier = 1
end
local function restore(kind)
    for part, value in pairs(snapshots[kind]) do
        if part.Parent and part.LocalTransparencyModifier == 1 then part.LocalTransparencyModifier = value end
    end
    table.clear(snapshots[kind])
end
local function restoreZoom()
    if zoomCamera and zoomCamera.Parent and zoomCamera.FieldOfView == lastFOV then
        zoomCamera.FieldOfView = originalFOV
    end
    zoomCamera, originalFOV, lastFOV = nil, nil, nil
end
local panel = make("Frame", gui, {Size = UDim2.fromOffset(310, 306), Position = UDim2.fromOffset(24, 48),
    BackgroundColor3 = Color3.fromRGB(24, 27, 35), BorderSizePixel = 0, Active = true})
make("UICorner", panel, {CornerRadius = UDim.new(0, 10)})
local title = make("TextLabel", panel, {Size = UDim2.fromOffset(220, 40), Position = UDim2.fromOffset(10, 0),
    Text = "zero | Aftermath Visuals", BackgroundTransparency = 1, TextSize = 15,
    Font = Enum.Font.GothamBold, TextColor3 = Color3.fromRGB(235, 240, 255), Active = true})
local function button(parent, name, text, x, y, w, h)
    local b = make("TextButton", parent, {Name = name, Text = text, Position = UDim2.fromOffset(x, y),
        Size = UDim2.fromOffset(w, h), BackgroundColor3 = Color3.fromRGB(48, 54, 69), BorderSizePixel = 0,
        TextSize = 14, Font = Enum.Font.Gotham, TextColor3 = Color3.fromRGB(240, 243, 255)})
    make("UICorner", b, {CornerRadius = UDim.new(0, 6)}); return b
end
local minimize = button(panel, "Minimize", "-", 232, 6, 30, 28)
local close = button(panel, "Close", "X", 268, 6, 30, 28)
local body = make("Frame", panel, {Size = UDim2.fromOffset(286, 254), Position = UDim2.fromOffset(12, 46), BackgroundTransparency = 1})
local buttons = {Leaves = button(body, "Leaves", "Hide leaves: OFF", 0, 0, 286, 36),
    Bushes = button(body, "Bushes", "Hide bushes: OFF", 0, 44, 286, 36),
    Zoom = button(body, "Zoom", "Zoom: OFF", 0, 88, 286, 36)}
local less = button(body, "LessFOV", "-", 0, 132, 36, 32)
local fovBox = make("TextBox", body, {Name = "FOV", Size = UDim2.fromOffset(198, 32),
    Position = UDim2.fromOffset(44, 132), Text = tostring(targetFOV), ClearTextOnFocus = false,
    BackgroundColor3 = Color3.fromRGB(35, 40, 52), TextColor3 = Color3.fromRGB(240, 243, 255),
    BorderSizePixel = 0, TextSize = 16, Font = Enum.Font.Gotham})
local more = button(body, "MoreFOV", "+", 250, 132, 36, 32)
local status = make("TextLabel", body, {Name = "Status", Size = UDim2.fromOffset(286, 78),
    Position = UDim2.fromOffset(0, 170), BackgroundTransparency = 1, TextWrapped = true,
    TextSize = 12, Font = Enum.Font.Gotham, TextColor3 = Color3.fromRGB(190, 205, 230)})
local labels = {Leaves = "Hide leaves", Bushes = "Hide bushes", Zoom = "Zoom"}
local function inspect()
    local counts = {Leaves = 0, Bushes = 0}
    for kind, saved in pairs(snapshots) do
        for part in pairs(saved) do
            if part.Parent then counts[kind] = counts[kind] + 1 else saved[part] = nil end
        end
    end
    return {Leaves = modes.Leaves, Bushes = modes.Bushes, Zoom = modes.Zoom,
        Counts = counts, Busy = {Leaves = busy.Leaves, Bushes = busy.Bushes}, DesiredFOV = targetFOV,
        ActualFOV = workspace.CurrentCamera and workspace.CurrentCamera.FieldOfView, Build = game.PlaceVersion}
end
local function refresh()
    local d = inspect()
    for kind, b in pairs(buttons) do
        b.Text = labels[kind] .. ": " .. (modes[kind] and "ON" or "OFF")
        b.BackgroundColor3 = modes[kind] and Color3.fromRGB(38, 111, 92) or Color3.fromRGB(48, 54, 69)
    end
    status.Text = string.format("Hidden: %d leaves / %d bush parts\nFOV %.1f | lower FOV = more zoom\nRightAlt: panel | build %d%s",
        d.Counts.Leaves, d.Counts.Bushes, d.ActualFOV or 0, game.PlaceVersion,
        game.PlaceVersion ~= PROFILE.Build and " (unverified)" or "")
end
local function setMode(kind, value)
    modes[kind] = value == true
    if kind == "Zoom" then if not modes.Zoom then restoreZoom() end; refresh(); return end
    generation[kind] = generation[kind] + 1
    local token = generation[kind]
    busy[kind] = false
    if not modes[kind] then restore(kind); refresh(); return end
    busy[kind] = true
    task.spawn(function()
        local pending, index = roots(kind), 1
        while index <= #pending and not closed and modes[kind] and generation[kind] == token do
            local x = pending[index]; index = index + 1
            if x.Parent then
                if matches(x, kind) then hide(x, kind) end
                for _, child in ipairs(x:GetChildren()) do table.insert(pending, child) end
            end
            if index % 200 == 0 then task.wait() end
        end
        if generation[kind] == token then busy[kind] = false end
        if not closed then refresh() end
    end)
    refresh()
end
local function setFOV(value)
    local n = tonumber(value)
    if n and n == n and math.abs(n) < math.huge then targetFOV = math.clamp(n, 15, 100) end
    fovBox.Text = tostring(targetFOV)
end
local function cleanup()
    if closed then return end
    closed = true
    for _, c in ipairs(connections) do c:Disconnect() end
    Run:UnbindFromRenderStep(PROFILE.RenderName)
    restore("Leaves"); restore("Bushes"); restoreZoom()
    gui:Destroy()
end
connect(stop.Event, cleanup)
connect(gui.Destroying, cleanup)
connect(close.Activated, cleanup)
command.OnInvoke = function(action, value)
    if action == "Inspect" then return inspect() end
    if closed then return {Error = "Closed"} end
    if action == "Leaves" or action == "Bushes" or action == "Zoom" then setMode(action, value)
    elseif action == "FOV" then setFOV(value)
    elseif action == "Stop" then cleanup(); return {Stopped = true}
    else return {Error = "Unknown command"} end
    return inspect()
end
for kind, b in pairs(buttons) do
    local key = kind
    connect(b.Activated, function() setMode(key, not modes[key]) end)
end
connect(fovBox.FocusLost, function() setFOV(fovBox.Text) end)
connect(less.Activated, function() setFOV(targetFOV - 5) end)
connect(more.Activated, function() setFOV(targetFOV + 5) end)
connect(workspace.DescendantAdded, function(x)
    if not x:IsA("BasePart") then return end
    for _, kind in ipairs({"Leaves", "Bushes"}) do
        if modes[kind] and matches(x, kind) then hide(x, kind) end
    end
end)
local elapsed = 0
connect(Run.Heartbeat, function(dt) elapsed = elapsed + dt; if elapsed >= 0.5 then elapsed = 0; refresh() end end)
Run:BindToRenderStep(PROFILE.RenderName, Enum.RenderPriority.Last.Value + 1, function()
    local cam = workspace.CurrentCamera
    if not modes.Zoom or not cam then restoreZoom(); return end
    if zoomCamera ~= cam then restoreZoom(); zoomCamera = cam; originalFOV = cam.FieldOfView end
    if lastFOV and math.abs(cam.FieldOfView - lastFOV) > 0.01 then originalFOV = cam.FieldOfView end
    cam.FieldOfView = targetFOV
    lastFOV = cam.FieldOfView
end)
connect(minimize.Activated, function()
    minimized = not minimized; body.Visible = not minimized
    panel.Size = UDim2.fromOffset(310, minimized and 40 or 306)
end)
connect(Input.InputBegan, function(input, processed)
    if not processed and not Input:GetFocusedTextBox() and input.KeyCode == Enum.KeyCode.RightAlt then panel.Visible = not panel.Visible end
end)
local drag, start, origin
connect(title.InputBegan, function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        drag, start, origin = input, input.Position, panel.Position
    end
end)
connect(Input.InputEnded, function(input) if input == drag then drag = nil end end)
connect(Input.WindowFocusReleased, function() drag = nil end)
connect(Input.InputChanged, function(input)
    if not drag or (input ~= drag and input.UserInputType ~= Enum.UserInputType.MouseMovement) then return end
    local delta = input.Position - start
    panel.Position = UDim2.fromOffset(math.clamp(origin.X.Offset + delta.X, 0, math.max(0, gui.AbsoluteSize.X - 310)),
        math.clamp(origin.Y.Offset + delta.Y, 0, math.max(0, gui.AbsoluteSize.Y - panel.AbsoluteSize.Y)))
end)
refresh()
print("[zero Aftermath Visuals] loaded; all modes OFF; build " .. tostring(game.PlaceVersion))
