-- zero JJS Movement 0.1.7 | standalone; no builder dependencies.
-- Uses public character physics APIs; target runtime compatibility is unverified.
local CONFIG = {Speed = 60, MinSpeed = 10, MaxSpeed = 200, Boost = 1.75,
    GuiName = "ZeroJJSMovement", Version = "0.1.7"}
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Input = game:GetService("UserInputService")
local player = Players.LocalPlayer
assert(player, "JJS Movement: a client session is required")
local playerGui = player:WaitForChild("PlayerGui", 15)
assert(playerGui, "JJS Movement: PlayerGui was not available within 15 seconds")
local previous = playerGui:FindFirstChild(CONFIG.GuiName)
if previous then
    local stop = previous:FindFirstChild("Stop")
    if stop and stop:IsA("BindableEvent") then stop:Fire() end
    previous:Destroy()
end

local connections, collisions, movers = {}, {}, {}
local character, humanoid, root, savedHumanoid
local flying, noclip, closed, focused = false, false, false, true
local speed = CONFIG.Speed
local clickTP, tpButton, tpPanelButton = false, nil, nil
local function connect(signal, callback)
    local c = signal:Connect(callback)
    table.insert(connections, c)
    return c
end

-- Snapshot only properties changed by these controls; do not overwrite newer game changes on cleanup.
local statModes = {
    Walk = {Enabled = false, Value = 32, Min = 8, Max = 150, Step = 8, Label = "Walk", Saved = {}},
    Jump = {Enabled = false, Value = 14, Min = 2, Max = 60, Step = 2, Label = "Jump h", Saved = {}},
}
local refreshStats = function() end
local function restoreStat(mode)
    for property, saved in pairs(mode.Saved) do
        if saved.Object.Parent and saved.Object[property] == saved.Last then
            saved.Object[property] = saved.Original
        end
    end
    table.clear(mode.Saved)
    mode.Enabled = false
end
local function restoreStats()
    for _, mode in pairs(statModes) do restoreStat(mode) end
    refreshStats()
end

local function restoreCollisions()
    for part, original in pairs(collisions) do
        if not part.CanCollide then part.CanCollide = original end
    end
    table.clear(collisions)
end
local function stopFlight()
    for _, object in ipairs(movers) do object:Destroy() end
    table.clear(movers)
    if savedHumanoid then
        local h = savedHumanoid.Object
        if h.Parent then
            h.PlatformStand = savedHumanoid.PlatformStand
            h.AutoRotate = savedHumanoid.AutoRotate
        end
        savedHumanoid = nil
    end
    if flying and root and root.Parent and not root.Anchored
        and humanoid and humanoid.Health > 0 and not humanoid.SeatPart
        and root.AssemblyRootPart and root.AssemblyRootPart:IsDescendantOf(character) then
        root.AssemblyLinearVelocity = Vector3.zero
        root.AssemblyAngularVelocity = Vector3.zero
    end
    flying = false
end

local function make(className, parent, properties)
    local object = Instance.new(className)
    local ok, err = pcall(function()
        for key, value in pairs(properties or {}) do object[key] = value end
        object.Parent = parent
    end)
    if not ok then object:Destroy(); error(err, 2) end
    return object
end
local gui = make("ScreenGui", playerGui, {Name = CONFIG.GuiName,
    ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling})
local stopEvent = make("BindableEvent", gui, {Name = "Stop"})
local panel = make("Frame", gui, {Size = UDim2.fromOffset(310, math.clamp(gui.AbsoluteSize.Y - 48, 180, 548)),
    Position = UDim2.fromOffset(24, 24), BackgroundColor3 = Color3.fromRGB(24, 27, 35),
    BorderSizePixel = 0, Active = true})
make("UICorner", panel, {CornerRadius = UDim.new(0, 10)})
local title = make("TextLabel", panel, {Size = UDim2.new(1, -88, 0, 40),
    Position = UDim2.fromOffset(12, 0), BackgroundTransparency = 1,
    Text = "zero | JJS v0.1.7", TextColor3 = Color3.fromRGB(235, 240, 255),
    TextSize = 17, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left,
    Active = true})
local body = make("ScrollingFrame", panel, {Position = UDim2.fromOffset(12, 46),
    Size = UDim2.new(1, -24, 1, -54), BackgroundTransparency = 1,
    BorderSizePixel = 0, CanvasSize = UDim2.fromOffset(0, 486),
    ScrollBarThickness = 4, ScrollingDirection = Enum.ScrollingDirection.Y})
local function button(parent, text, x, y, w, h)
    local b = make("TextButton", parent, {Text = text, Position = UDim2.fromOffset(x, y),
        Size = UDim2.fromOffset(w, h), BackgroundColor3 = Color3.fromRGB(48, 54, 69),
        BorderSizePixel = 0, TextColor3 = Color3.fromRGB(240, 243, 255),
        TextSize = 15, Font = Enum.Font.Gotham})
    make("UICorner", b, {CornerRadius = UDim.new(0, 6)})
    return b
end
local minimize = button(panel, "-", 232, 6, 30, 28)
local close = button(panel, "X", 268, 6, 30, 28)
local flyButton = button(body, "Fly [F]: OFF", 0, 0, 286, 36)
local clipButton = button(body, "Noclip [N]: OFF", 0, 44, 286, 36)
local minus = button(body, "-", 0, 90, 36, 32)
local speedBox = make("TextBox", body, {Position = UDim2.fromOffset(44, 90),
    Size = UDim2.fromOffset(198, 32), BackgroundColor3 = Color3.fromRGB(35, 40, 52),
    TextColor3 = Color3.fromRGB(240, 243, 255), Text = tostring(speed), TextSize = 16,
    Font = Enum.Font.Gotham, ClearTextOnFocus = false, BorderSizePixel = 0})
local plus = button(body, "+", 250, 90, 36, 32)
make("TextLabel", body, {Position = UDim2.fromOffset(0, 130),
    Size = UDim2.fromOffset(286, 66), BackgroundTransparency = 1,
    Text = "Speed: 10-200 studs/s\nWASD | Space: up | Ctrl: down\nShift: boost | RightShift: panel",
    TextColor3 = Color3.fromRGB(170, 184, 210), TextSize = 13,
    Font = Enum.Font.Gotham, TextWrapped = true})
local status = make("TextLabel", body, {Position = UDim2.fromOffset(0, 198),
    Size = UDim2.fromOffset(286, 52), BackgroundTransparency = 1,
    TextColor3 = Color3.fromRGB(170, 184, 210), TextSize = 12,
    Font = Enum.Font.Gotham, TextWrapped = true})
local function refresh(message)
    flyButton.Text = "Fly [F]: " .. (flying and "ON" or "OFF")
    clipButton.Text = "Noclip [N]: " .. (noclip and "ON" or "OFF")
    flyButton.BackgroundColor3 = flying and Color3.fromRGB(38, 111, 92) or Color3.fromRGB(48, 54, 69)
    clipButton.BackgroundColor3 = noclip and Color3.fromRGB(38, 111, 92) or Color3.fromRGB(48, 54, 69)
    status.Text = (message or "Ready") .. "\nPlace " .. tostring(game.PlaceId)
        .. " / build " .. tostring(game.PlaceVersion)
end
local function reset(message)
    restoreStats()
    clickTP = false
    if tpButton then tpButton.Text = "Click TP: OFF (Ctrl + click)" end
    if tpPanelButton then tpPanelButton.Text = "Click TP: OFF (Ctrl + click)" end
    stopFlight()
    noclip = false
    restoreCollisions()
    refresh(message)
end
local function cleanup()
    if closed then return end
    closed = true
    for _, c in ipairs(connections) do c:Disconnect() end
    reset("Stopped")
    gui:Destroy()
end
connect(stopEvent.Event, cleanup)
connect(gui.Destroying, cleanup)
connect(close.Activated, cleanup)
local minimized = false
connect(minimize.Activated, function()
    minimized = not minimized
    body.Visible = not minimized
    panel.Size = UDim2.fromOffset(310, minimized and 40 or math.clamp(gui.AbsoluteSize.Y - 48, 180, 548))
    minimize.Text = minimized and "+" or "-"
end)

local function setSpeed(value)
    local number = tonumber(value)
    if number and number == number and math.abs(number) < math.huge then
        speed = math.clamp(math.floor(number), CONFIG.MinSpeed, CONFIG.MaxSpeed)
    end
    speedBox.Text = tostring(speed)
end
connect(speedBox.FocusLost, function() setSpeed(speedBox.Text) end)
connect(minus.Activated, function() setSpeed(speed - 10) end)
connect(plus.Activated, function() setSpeed(speed + 10) end)

local function ready()
    return character and character == player.Character and character.Parent
        and humanoid and humanoid.Parent and humanoid.Health > 0
        and root and root.Parent and not root.Anchored
end
local function startFlight()
    if not ready() then refresh("Character not ready, dead or anchored"); return end
    if humanoid.SeatPart then refresh("Leave the seat before enabling Fly"); return end
    local ok, err = pcall(function()
        savedHumanoid = {Object = humanoid, AutoRotate = humanoid.AutoRotate,
            PlatformStand = humanoid.PlatformStand}
        local attachment = make("Attachment", root, {Name = "ZeroMovementAttachment"})
        table.insert(movers, attachment)
        local velocity = make("LinearVelocity", root, {Name = "ZeroMovementVelocity",
            Attachment0 = attachment, RelativeTo = Enum.ActuatorRelativeTo.World,
            VelocityConstraintMode = Enum.VelocityConstraintMode.Vector,
            ForceLimitsEnabled = false, VectorVelocity = Vector3.zero})
        table.insert(movers, velocity)
        local orientation = make("AlignOrientation", root, {Name = "ZeroMovementOrientation",
            Attachment0 = attachment, Mode = Enum.OrientationAlignmentMode.OneAttachment,
            MaxTorque = math.huge, Responsiveness = 30, CFrame = root.CFrame.Rotation})
        table.insert(movers, orientation)
        humanoid.AutoRotate = false
        humanoid.PlatformStand = true
        flying = true
    end)
    if not ok then
        stopFlight()
        warn("[zero JJS Movement] " .. tostring(err))
        refresh("Fly initialization failed; see console")
        return
    end
    refresh()
end
local function toggleFly()
    if flying then stopFlight(); refresh() else startFlight() end
end
local function toggleClip()
    if not noclip and not ready() then refresh("Character not ready"); return end
    if not noclip and humanoid.SeatPart then refresh("Leave the seat before enabling Noclip"); return end
    noclip = not noclip
    if not noclip then restoreCollisions() end
    refresh()
end
connect(flyButton.Activated, toggleFly)
connect(clipButton.Activated, toggleClip)
connect(Input.InputBegan, function(input, processed)
    if processed or Input:GetFocusedTextBox() then return end
    if input.KeyCode == Enum.KeyCode.F then toggleFly()
    elseif input.KeyCode == Enum.KeyCode.N then toggleClip()
    elseif input.KeyCode == Enum.KeyCode.RightShift then panel.Visible = not panel.Visible end
end)
connect(Input.WindowFocusReleased, function() focused = false end)
connect(Input.WindowFocused, function() focused = true end)
local function held(key)
    return focused and not Input:GetFocusedTextBox() and Input:IsKeyDown(key)
end

-- Drag only the title, so interacting with controls never moves the panel.
local dragInput, dragStart, panelStart
connect(title.InputBegan, function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
        dragInput, dragStart, panelStart = input, input.Position, panel.Position
    end
end)
connect(Input.InputEnded, function(input)
    if input == dragInput then dragInput = nil end
end)
connect(Input.InputChanged, function(input)
    if not dragInput then return end
    if input ~= dragInput and input.UserInputType ~= Enum.UserInputType.MouseMovement then return end
    local delta = input.Position - dragStart
    local bounds = gui.AbsoluteSize
    panel.Position = UDim2.fromOffset(
        math.clamp(panelStart.X.Offset + delta.X, 0, math.max(0, bounds.X - 310)),
        math.clamp(panelStart.Y.Scale * bounds.Y + panelStart.Y.Offset + delta.Y,
            0, math.max(0, bounds.Y - panel.AbsoluteSize.Y)))
end)

connect(player.CharacterRemoving, function()
    reset("Respawning; modes reset")
    character, humanoid, root = nil, nil, nil
end)
connect(RunService.PreSimulation, function()
    if closed then return end
    local current = player.Character
    local h = current and current:FindFirstChildOfClass("Humanoid")
    local r = current and current:FindFirstChild("HumanoidRootPart")
    if current ~= character or h ~= humanoid or r ~= root then
        reset("Character updated; modes reset")
        character, humanoid, root = current, h, r
    end
    if not ready() then
        if flying or noclip or statModes.Walk.Enabled or statModes.Jump.Enabled then reset("Character unavailable; modes reset") end
        return
    end
    if (noclip or flying) and humanoid.SeatPart then
        reset("Seated; modes reset")
        return
    end
    if noclip then
        for _, part in ipairs(character:GetDescendants()) do
            if part:IsA("BasePart") and part.CanCollide then
                collisions[part] = true
                part.CanCollide = false
            end
        end
        for part, original in pairs(collisions) do
            if not part:IsDescendantOf(character) then
                if not part.CanCollide then part.CanCollide = original end
                collisions[part] = nil
            end
        end
    end
    if flying then
        local camera = workspace.CurrentCamera
        local velocity, orientation = movers[2], movers[3]
        if not velocity or not velocity.Parent or not orientation or not orientation.Parent
            or not movers[1].Parent or humanoid.SeatPart then
            stopFlight(); refresh("Flight interrupted; enable again"); return
        end
        local direction = Vector3.zero
        if camera then
            local forward = (held(Enum.KeyCode.W) and 1 or 0) - (held(Enum.KeyCode.S) and 1 or 0)
            local right = (held(Enum.KeyCode.D) and 1 or 0) - (held(Enum.KeyCode.A) and 1 or 0)
            local up = (held(Enum.KeyCode.Space) and 1 or 0)
                - ((held(Enum.KeyCode.LeftControl) or held(Enum.KeyCode.RightControl)) and 1 or 0)
            direction = camera.CFrame.LookVector * forward + camera.CFrame.RightVector * right
                + Vector3.yAxis * up
            local look = camera.CFrame.LookVector * Vector3.new(1, 0, 1)
            if look.Magnitude > 0.001 then orientation.CFrame = CFrame.lookAt(Vector3.zero, look) end
        end
        if direction.Magnitude > 1 then direction = direction.Unit end
        velocity.VectorVelocity = direction * speed * (held(Enum.KeyCode.LeftShift) and CONFIG.Boost or 1)
        humanoid.PlatformStand = true
        humanoid.AutoRotate = false
    end
end)

-- NPC ESP: client-visible humanoid models only; players are excluded.
local espEnabled, espElapsed = false, 0
local espMarks = {}
local espFolder = make("Folder", gui, {Name = "NPCMarkers"})
local espButton = button(body, "NPC ESP: OFF", 0, 252, 286, 36)
local function clearESP()
    for model, mark in pairs(espMarks) do mark:Destroy(); espMarks[model] = nil end
end
local function npc(model)
    if not model:IsA("Model") or not model:IsDescendantOf(workspace) then return false end
    for _, p in ipairs(Players:GetPlayers()) do
        if p.Character and (model == p.Character or model:IsDescendantOf(p.Character)) then return false end
    end
    local h = model:FindFirstChildOfClass("Humanoid")
    return h and h.Health > 0
end
local function scanESP()
    for model, mark in pairs(espMarks) do
        if not npc(model) then mark:Destroy(); espMarks[model] = nil end
    end
    local count = 0
    for _ in pairs(espMarks) do count = count + 1 end
    for _, object in ipairs(workspace:GetDescendants()) do
        if object:IsA("Humanoid") then
            local model = object.Parent
            if model and not espMarks[model] and count < 24 and npc(model) then
                espMarks[model] = make("Highlight", espFolder, {
                    Name = "NPC", Adornee = model,
                    DepthMode = Enum.HighlightDepthMode.AlwaysOnTop,
                    FillColor = Color3.fromRGB(255, 170, 40),
                    OutlineColor = Color3.fromRGB(255, 235, 160),
                    FillTransparency = 0.65, OutlineTransparency = 0})
                count = count + 1
            end
        end
    end
    espButton.Text = "NPC ESP: ON (" .. tostring(count) .. "/24)"
end
connect(espButton.Activated, function()
    espEnabled = not espEnabled
    espElapsed = 0
    if espEnabled then scanESP() else clearESP(); espButton.Text = "NPC ESP: OFF" end
end)
connect(RunService.Heartbeat, function(dt)
    if closed or not espEnabled then return end
    espElapsed = espElapsed + dt
    if espElapsed >= 1 then espElapsed = 0; scanESP() end
end)


-- Click teleport is a single local move, without retries or server bypass.
local mouse = player:GetMouse()
local lastTP = -math.huge
tpButton = button(gui, "Click TP: OFF (Ctrl + click)", 0, 0, 250, 40)
tpButton.Position = UDim2.new(1, -266, 0.5, -20)
tpButton.ZIndex = 10
tpPanelButton = button(body, "Click TP: OFF (Ctrl + click)", 0, 296, 286, 36)
local function toggleClickTP()
    clickTP = not clickTP
    local text = "Click TP: " .. (clickTP and "ON" or "OFF") .. " (Ctrl + click)"
    tpButton.Text = text
    tpPanelButton.Text = text
end
connect(tpButton.Activated, toggleClickTP)
connect(tpPanelButton.Activated, toggleClickTP)
connect(Input.InputBegan, function(input, processed)
    if closed or not clickTP or processed or not focused or Input:GetFocusedTextBox() then return end
    if input.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
    if not (Input:IsKeyDown(Enum.KeyCode.LeftControl) or Input:IsKeyDown(Enum.KeyCode.RightControl)) then return end
    if not ready() or humanoid.SeatPart then refresh("TP: character unavailable or seated"); return end
    if os.clock() - lastTP < 0.4 then return end
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = {character}
    params.RespectCanCollide = true
    local ray = mouse.UnitRay
    local hit = workspace:Raycast(ray.Origin, ray.Direction * 2000, params)
    if not hit then refresh("TP: aim at a loaded surface"); return end
    -- Stand above floors; leave space outside vertical surfaces.
    local legs = character:FindFirstChild("Left Leg")
    local height = humanoid.HipHeight + root.Size.Y * 0.5
    if humanoid.RigType == Enum.HumanoidRigType.R6 and legs then height = height + legs.Size.Y end
    local destination = hit.Position + Vector3.yAxis * (height + 0.3)
    if hit.Normal.Y < 0.5 then
        destination = destination + hit.Normal * (math.max(root.Size.X, root.Size.Z) + 0.5)
    end
    if (destination - root.Position).Magnitude > 2000 then refresh("TP: target too far"); return end
    lastTP = os.clock()
    local ok, err = pcall(function()
        stopFlight()
        character:PivotTo(character:GetPivot() + (destination - root.Position))
        root.AssemblyLinearVelocity = Vector3.zero
        root.AssemblyAngularVelocity = Vector3.zero
    end)
    if ok then refresh("TP: local move sent")
    else warn("[zero JJS Movement] TP: " .. tostring(err)); refresh("TP failed; see console") end
end)


-- Explicit property controls: absolute speed/height, never a multiplier of a possibly zero baseline.
local statsMessage = "Walk: studs/s | Jump h: target height"
local statReadout = make("TextLabel", body, {Position = UDim2.fromOffset(0, 428),
    Size = UDim2.fromOffset(280, 54), BackgroundTransparency = 1,
    TextColor3 = Color3.fromRGB(190, 205, 230), TextSize = 11, TextWrapped = true,
    Font = Enum.Font.Gotham, Text = statsMessage})
local function statCharacter()
    -- Resolve at the time of the click, rather than waiting for the simulation callback.
    local c = player.Character
    local h = c and c:FindFirstChildOfClass("Humanoid")
    if not h or h.Health <= 0 then return nil end
    return h
end
local function applyStat(mode, key)
    if flying then stopFlight(); refresh("Fly disabled for walking/jumping") end
    local h = statCharacter()
    if not h or h.SeatPart then
        restoreStat(mode)
        statsMessage = "Character unavailable or seated"
        refreshStats()
        return
    end
    local property = key == "Walk" and "WalkSpeed" or (h.UseJumpPower and "JumpPower" or "JumpHeight")
    local saved = mode.Saved[property]
    if saved and saved.Object ~= h then restoreStat(mode); saved = nil end
    -- If the game changed jump mode, retire the previous property's snapshot.
    for other in pairs(mode.Saved) do
        if other ~= property then restoreStat(mode); saved = nil; break end
    end
    local value = mode.Value
    if property == "JumpPower" then
        if workspace.Gravity <= 0 then
            statsMessage = "Jump height requires positive gravity"
            refreshStats()
            return
        end
        value = math.sqrt(2 * workspace.Gravity * mode.Value)
    end
    local ok, err = pcall(function()
        if not saved then
            saved = {Object = h, Original = h[property]}
            mode.Saved[property] = saved
        end
        h[property] = value
        saved.Last = h[property]
    end)
    if not ok then
        restoreStat(mode)
        statsMessage = "Apply failed; see console"
        warn("[zero JJS Movement] stats: " .. tostring(err))
    else
        mode.Enabled = true
        statsMessage = "Applied locally; walk or jump to check"
    end
    refreshStats()
end
refreshStats = function()
    for _, mode in pairs(statModes) do
        if mode.Button then
            mode.Button.Text = mode.Label .. ": " .. (mode.Enabled and "ON" or "OFF")
            mode.Button.BackgroundColor3 = mode.Enabled and Color3.fromRGB(38, 111, 92)
                or Color3.fromRGB(48, 54, 69)
            if Input:GetFocusedTextBox() ~= mode.Box then mode.Box.Text = tostring(mode.Value) end
        end
    end
end
local function statRow(key, y)
    local mode = statModes[key]
    mode.Button = button(body, mode.Label .. ": OFF", 0, y, 120, 36)
    local less = button(body, "-", 126, y, 30, 36)
    mode.Box = make("TextBox", body, {Position = UDim2.fromOffset(162, y),
        Size = UDim2.fromOffset(82, 36), BackgroundColor3 = Color3.fromRGB(35, 40, 52),
        TextColor3 = Color3.fromRGB(240, 243, 255), Text = tostring(mode.Value), TextSize = 15,
        Font = Enum.Font.Gotham, ClearTextOnFocus = false, BorderSizePixel = 0})
    local more = button(body, "+", 250, y, 36, 36)
    local function setValue(value)
        local n = tonumber(value)
        if n and n == n and math.abs(n) < math.huge then
            mode.Value = math.clamp(math.floor(n * 10 + 0.5) / 10, mode.Min, mode.Max)
            if mode.Enabled then applyStat(mode, key) end
        else
            statsMessage = "Enter a finite number"
        end
        mode.Box.Text = tostring(mode.Value)
        refreshStats()
    end
    connect(mode.Button.Activated, function()
        if mode.Enabled then
            restoreStat(mode); statsMessage = "Original properties restored"; refreshStats()
        else
            setValue(mode.Box.Text); applyStat(mode, key)
        end
    end)
    connect(mode.Box.FocusLost, function() setValue(mode.Box.Text) end)
    connect(less.Activated, function() setValue(mode.Value - mode.Step) end)
    connect(more.Activated, function() setValue(mode.Value + mode.Step) end)
end
statRow("Walk", 340)
statRow("Jump", 384)
local statsElapsed = 0
connect(RunService.Heartbeat, function(dt)
    if closed then return end
    statsElapsed = statsElapsed + dt
    if statsElapsed < 0.25 then return end
    statsElapsed = 0
    local h = statCharacter()
    for key, mode in pairs(statModes) do
        if mode.Enabled then
            local changed = not h
            for property, saved in pairs(mode.Saved) do
                if saved.Object ~= h or not saved.Object.Parent
                    or math.abs(saved.Object[property] - saved.Last) > 0.01 then changed = true end
                if key == "Jump" and h and ((h.UseJumpPower and property ~= "JumpPower")
                    or (not h.UseJumpPower and property ~= "JumpHeight")) then changed = true end
            end
            if changed then
                restoreStat(mode)
                statsMessage = key .. ": value changed externally; mode OFF"
            end
        end
    end
    local r = h and h.RootPart
    local measured = r and (r.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude or 0
    statReadout.Text = h and string.format("WS %.1f | JP %.1f | JH %.1f | %s | move %.1f\n%s",
        h.WalkSpeed, h.JumpPower, h.JumpHeight, h.UseJumpPower and "power" or "height",
        measured, statsMessage) or "Waiting for a live character"
    refreshStats()
end)
connect(gui:GetPropertyChangedSignal("AbsoluteSize"), function()
    panel.Size = UDim2.fromOffset(310, minimized and 40 or math.clamp(gui.AbsoluteSize.Y - 48, 180, 548))
    local pos = panel.AbsolutePosition
    panel.Position = UDim2.fromOffset(math.clamp(pos.X, 0, math.max(0, gui.AbsoluteSize.X - 310)),
        math.clamp(pos.Y, 0, math.max(0, gui.AbsoluteSize.Y - panel.AbsoluteSize.Y)))
end)
refreshStats()

refresh("Loaded v" .. CONFIG.Version)
print("[zero JJS Movement] v" .. CONFIG.Version .. " | Place " .. tostring(game.PlaceId)
    .. " / build " .. tostring(game.PlaceVersion) .. " | F: Fly, N: Noclip, RightShift: panel")
