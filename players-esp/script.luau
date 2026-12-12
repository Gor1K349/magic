-- zero Players ESP 0.1.0 | standalone client script; no movement dependencies.
local CONFIG = {Version = "0.1.0", Radius = 500, MinRadius = 25, MaxRadius = 5000,
    RadiusStep = 100, UpdateInterval = 0.15, MaxTargets = 64, GuiName = "ZeroPlayersESP"}
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Input = game:GetService("UserInputService")
local player = Players.LocalPlayer
assert(player, "Players ESP requires a client session")
local playerGui = player:WaitForChild("PlayerGui", 15)
assert(playerGui, "Players ESP: PlayerGui unavailable")
local previous = playerGui:FindFirstChild(CONFIG.GuiName)
if previous then
    local stop = previous:FindFirstChild("Stop")
    if stop and stop:IsA("BindableEvent") then stop:Fire() end
    previous:Destroy()
end
local connections, marks = {}, {}
local enabled, closed, minimized = false, false, false
local radius, elapsed = CONFIG.Radius, 0
local function connect(signal, callback)
    local connection = signal:Connect(callback)
    table.insert(connections, connection)
    return connection
end
local function make(class, parent, properties)
    local object = Instance.new(class)
    local ok, err = pcall(function()
        for key, value in pairs(properties or {}) do object[key] = value end
        object.Parent = parent
    end)
    if not ok then object:Destroy(); error(err, 2) end
    return object
end
local gui = make("ScreenGui", playerGui, {Name = CONFIG.GuiName, ResetOnSpawn = false,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling})
local stop = make("BindableEvent", gui, {Name = "Stop"})
local panel = make("Frame", gui, {Size = UDim2.fromOffset(310, 246),
    Position = UDim2.fromOffset(24, 48), Active = true, BorderSizePixel = 0,
    BackgroundColor3 = Color3.fromRGB(24, 27, 35)})
make("UICorner", panel, {CornerRadius = UDim.new(0, 10)})
local title = make("TextLabel", panel, {Position = UDim2.fromOffset(12, 0),
    Size = UDim2.fromOffset(214, 40), BackgroundTransparency = 1, Active = true,
    Text = "zero | Players ESP v0.1.0", TextSize = 14, Font = Enum.Font.GothamBold,
    TextColor3 = Color3.fromRGB(235, 240, 255), TextXAlignment = Enum.TextXAlignment.Left})
local function button(parent, text, x, y, w, h)
    local b = make("TextButton", parent, {Text = text, Position = UDim2.fromOffset(x, y),
        Size = UDim2.fromOffset(w, h), BorderSizePixel = 0, TextSize = 15,
        Font = Enum.Font.Gotham, TextColor3 = Color3.fromRGB(240, 243, 255),
        BackgroundColor3 = Color3.fromRGB(48, 54, 69)})
    make("UICorner", b, {CornerRadius = UDim.new(0, 6)})
    return b
end
local minimize = button(panel, "-", 232, 6, 30, 28)
local close = button(panel, "X", 268, 6, 30, 28)
local body = make("Frame", panel, {Position = UDim2.fromOffset(12, 46),
    Size = UDim2.fromOffset(286, 192), BackgroundTransparency = 1})
local toggle = button(body, "Players ESP: OFF", 0, 0, 286, 36)
make("TextLabel", body, {Position = UDim2.fromOffset(0, 44), Size = UDim2.fromOffset(286, 20),
    BackgroundTransparency = 1, Text = "Radius from your character (studs)", TextSize = 13,
    Font = Enum.Font.Gotham, TextColor3 = Color3.fromRGB(190, 205, 230)})
local less = button(body, "-", 0, 70, 36, 32)
local box = make("TextBox", body, {Position = UDim2.fromOffset(44, 70),
    Size = UDim2.fromOffset(198, 32), Text = tostring(radius), ClearTextOnFocus = false,
    BorderSizePixel = 0, TextSize = 16, Font = Enum.Font.Gotham,
    TextColor3 = Color3.fromRGB(240, 243, 255), BackgroundColor3 = Color3.fromRGB(35, 40, 52)})
local more = button(body, "+", 250, 70, 36, 32)
local status = make("TextLabel", body, {Position = UDim2.fromOffset(0, 110),
    Size = UDim2.fromOffset(286, 46), BackgroundTransparency = 1, TextWrapped = true,
    Text = "Ready | radius 25-5000 studs", TextSize = 12, Font = Enum.Font.Gotham,
    TextColor3 = Color3.fromRGB(190, 205, 230)})
make("TextLabel", body, {Position = UDim2.fromOffset(0, 160), Size = UDim2.fromOffset(286, 28),
    BackgroundTransparency = 1, Text = "RightCtrl: panel | X: stop and remove", TextSize = 12,
    Font = Enum.Font.Gotham, TextColor3 = Color3.fromRGB(170, 184, 210)})
local function removeMark(p)
    local mark = marks[p]
    if not mark then return end
    if mark.Highlight then mark.Highlight:Destroy() end
    if mark.Billboard then mark.Billboard:Destroy() end
    marks[p] = nil
end
local function clearMarks()
    for p in pairs(marks) do removeMark(p) end
end
local function cleanup()
    if closed then return end
    closed = true
    for _, connection in ipairs(connections) do connection:Disconnect() end
    clearMarks()
    gui:Destroy()
end
connect(stop.Event, cleanup)
connect(gui.Destroying, cleanup)
connect(close.Activated, cleanup)
local function livingCharacter(p)
    local c = p.Character
    if not c or not c:IsDescendantOf(workspace) then return nil end
    local h = c:FindFirstChildOfClass("Humanoid")
    local r = c:FindFirstChild("HumanoidRootPart")
    if not h or h.Health <= 0 or not r or not r:IsA("BasePart") then return nil end
    return c, r
end
local function createMark(p, c, r)
    -- Register before allocation, so partial failures also get cleaned up.
    local mark = {Character = c}
    marks[p] = mark
    mark.Highlight = make("Highlight", c, {Name = "ZeroPlayersESPHighlight", Adornee = c,
        DepthMode = Enum.HighlightDepthMode.AlwaysOnTop, FillTransparency = 0.7,
        OutlineTransparency = 0, FillColor = Color3.fromRGB(255, 95, 110),
        OutlineColor = Color3.fromRGB(255, 220, 225)})
    mark.Billboard = make("BillboardGui", gui, {Name = "PlayerLabel", Adornee = r,
        Size = UDim2.fromOffset(240, 44), StudsOffsetWorldSpace = Vector3.new(0, 3.5, 0),
        AlwaysOnTop = true, LightInfluence = 0, MaxDistance = 0})
    mark.Label = make("TextLabel", mark.Billboard, {Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1, TextSize = 13, Font = Enum.Font.GothamBold,
        TextColor3 = Color3.fromRGB(255, 235, 240), TextStrokeTransparency = 0.25,
        TextStrokeColor3 = Color3.fromRGB(0, 0, 0), TextWrapped = true, RichText = false})
    return mark
end
local function update()
    if not enabled then clearMarks(); status.Text = "OFF | radius " .. tostring(radius) .. " studs"; return end
    local _, ownRoot = livingCharacter(player)
    if not ownRoot then clearMarks(); status.Text = "Waiting for your live character"; return end
    local candidates = {}
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= player then
            local c, r = livingCharacter(p)
            if c then
                local distance = (r.Position - ownRoot.Position).Magnitude
                if distance <= radius then
                    table.insert(candidates, {Player = p, Character = c, Root = r, Distance = distance})
                end
            end
        end
    end
    table.sort(candidates, function(a, b)
        if a.Distance == b.Distance then return a.Player.UserId < b.Player.UserId end
        return a.Distance < b.Distance
    end)
    local wanted = {}
    local count = math.min(#candidates, CONFIG.MaxTargets)
    for i = 1, count do wanted[candidates[i].Player] = true end
    -- Release old slots before creating the new nearest set.
    for p in pairs(marks) do if not wanted[p] then removeMark(p) end end
    for i = 1, count do
        local target = candidates[i]
        local p, c, r = target.Player, target.Character, target.Root
        local mark = marks[p]
        if mark and (mark.Character ~= c or not mark.Highlight.Parent or not mark.Billboard.Parent) then
            removeMark(p); mark = nil
        end
        if not mark then mark = createMark(p, c, r) end
        mark.Billboard.Adornee = r
        mark.Label.Text = string.format("%s (@%s)\n%d studs", p.DisplayName, p.Name,
            math.floor(target.Distance + 0.5))
    end
    status.Text = string.format("%d shown / %d in radius | %d studs\nClient-loaded characters only",
        count, #candidates, radius)
end
local function refresh()
    if closed then return end
    toggle.Text = "Players ESP: " .. (enabled and "ON" or "OFF")
    toggle.BackgroundColor3 = enabled and Color3.fromRGB(38, 111, 92) or Color3.fromRGB(48, 54, 69)
    local ok, err = pcall(update)
    if not ok then
        enabled = false
        clearMarks()
        toggle.Text = "Players ESP: OFF"
        toggle.BackgroundColor3 = Color3.fromRGB(48, 54, 69)
        status.Text = "ESP error; see console"
        warn("[zero Players ESP] " .. tostring(err))
    end
end
local function setRadius(value)
    local n = tonumber(value)
    if not n or n ~= n or math.abs(n) == math.huge then
        box.Text = tostring(radius); status.Text = "Enter a radius from 25 to 5000"; return
    end
    radius = math.clamp(math.floor(n), CONFIG.MinRadius, CONFIG.MaxRadius)
    box.Text = tostring(radius)
    refresh()
end
connect(toggle.Activated, function() enabled = not enabled; refresh() end)
connect(box.FocusLost, function() setRadius(box.Text) end)
connect(less.Activated, function() setRadius(radius - CONFIG.RadiusStep) end)
connect(more.Activated, function() setRadius(radius + CONFIG.RadiusStep) end)
connect(Players.PlayerRemoving, removeMark)
connect(player.CharacterRemoving, function() clearMarks() end)
connect(RunService.Heartbeat, function(dt)
    elapsed = elapsed + dt
    if elapsed >= CONFIG.UpdateInterval then elapsed = 0; refresh() end
end)
local function fitPanel()
    local bounds, position = gui.AbsoluteSize, panel.Position
    panel.Position = UDim2.fromOffset(
        math.clamp(position.X.Offset, 0, math.max(0, bounds.X - panel.AbsoluteSize.X)),
        math.clamp(position.Y.Offset, 0, math.max(0, bounds.Y - panel.AbsoluteSize.Y)))
end
connect(minimize.Activated, function()
    minimized = not minimized
    body.Visible = not minimized
    panel.Size = UDim2.fromOffset(310, minimized and 40 or 246)
    minimize.Text = minimized and "+" or "-"
    fitPanel()
end)
connect(Input.InputBegan, function(input, processed)
    if processed or Input:GetFocusedTextBox() then return end
    if input.KeyCode == Enum.KeyCode.RightControl then panel.Visible = not panel.Visible end
end)
local dragInput, dragStart, panelStart
connect(title.InputBegan, function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
        dragInput, dragStart, panelStart = input, input.Position, panel.Position
    end
end)
connect(Input.InputEnded, function(input) if input == dragInput then dragInput = nil end end)
connect(Input.WindowFocusReleased, function() dragInput = nil end)
connect(Input.InputChanged, function(input)
    if not dragInput then return end
    if input ~= dragInput and input.UserInputType ~= Enum.UserInputType.MouseMovement then return end
    local delta = input.Position - dragStart
    panel.Position = UDim2.fromOffset(panelStart.X.Offset + delta.X, panelStart.Y.Offset + delta.Y)
    fitPanel()
end)
connect(gui:GetPropertyChangedSignal("AbsoluteSize"), fitPanel)
fitPanel()
refresh()
print("[zero Players ESP] v" .. CONFIG.Version .. " | Place " .. tostring(game.PlaceId)
    .. " / build " .. tostring(game.PlaceVersion) .. " | RightCtrl: panel")
