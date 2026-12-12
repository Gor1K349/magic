-- zero Aftermath ESP 0.3.1 | observed place 112237800564065/build 353.
-- Unnamed body-model display; ownership and alive state are not inferred.
assert(game.PlaceId == 112237800564065, "Aftermath ESP: wrong place")
local CONFIG = {Version = "0.3.1", Radius = 215, MinRadius = 5, MaxRadius = 1000, StudsPerMeter = 7,
    RadiusStep = 25, UpdateInterval = 0.15, MaxTargets = math.huge, GuiName = "ZeroAftermathESP"}
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Input = game:GetService("UserInputService")
local Tweens = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")
local renderName="ZeroAftermathESPCursor_"..game:GetService("HttpService"):GenerateGUID(false)
local extras = {Cleanup=function()end, Update=function()end, Render=function()end, SceneRender=function()end, Decorate=function()end}
local player = Players.LocalPlayer
assert(player, "Aftermath ESP requires a client session")
local playerGui = player:WaitForChild("PlayerGui", 15)
assert(playerGui, "Aftermath ESP: PlayerGui unavailable")
local previous = playerGui:FindFirstChild(CONFIG.GuiName)
if previous then
    local stop = previous:FindFirstChild("Stop")
    if stop and stop:IsA("BindableEvent") then stop:Fire() end
    previous:Destroy()
end
local connections, marks = {}, {}
local enabled, closed, minimized = false, false, false
local radius, elapsed = CONFIG.Radius, 0
local menuOpen, unlockCursor, focused = true, false, true
local labelsOn, outlineOnly, colorIndex = true, false, 1
local palette = {
    {Name = "Coral", Color = Color3.fromRGB(255, 95, 110)},
    {Name = "Cyan", Color = Color3.fromRGB(75, 220, 245)},
    {Name = "Gold", Color = Color3.fromRGB(255, 205, 70)},
    {Name = "Violet", Color = Color3.fromRGB(190, 130, 255)},
}
local cursorSaved, panelTween, scaleTween
local menuGeneration = 0
local function releaseCursor()
    if not cursorSaved then return end
    if Input.MouseBehavior == Enum.MouseBehavior.Default then Input.MouseBehavior = cursorSaved.Behavior end
    if Input.MouseIconEnabled then Input.MouseIconEnabled = cursorSaved.Icon end
    cursorSaved = nil
end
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
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 2147483647})
local stop = make("BindableEvent", gui, {Name = "Stop"})
local pointer=make("Frame",gui,{Name="Pointer",Visible=false,Size=UDim2.fromOffset(18,18),BackgroundTransparency=1,ZIndex=1000})
make("Frame",pointer,{Size=UDim2.fromOffset(18,2),Position=UDim2.fromOffset(0,8),BackgroundColor3=Color3.new(1,1,1),BorderSizePixel=1,BorderColor3=Color3.new(0,0,0),ZIndex=1000})
make("Frame",pointer,{Size=UDim2.fromOffset(2,18),Position=UDim2.fromOffset(8,0),BackgroundColor3=Color3.new(1,1,1),BorderSizePixel=1,BorderColor3=Color3.new(0,0,0),ZIndex=1000})
local panel = make("CanvasGroup", gui, {Name = "Panel", ZIndex=10, Size = UDim2.fromOffset(340, 540),
    Position = UDim2.fromOffset(24, 48), Active = true, BorderSizePixel = 0,
    BackgroundColor3 = Color3.fromRGB(17, 21, 30)})
make("UICorner", panel, {CornerRadius = UDim.new(0, 12)})
make("UIStroke", panel, {Color = Color3.fromRGB(80, 175, 190), Transparency = 0.35, Thickness = 1})
local panelScale = make("UIScale", panel, {Scale = 1})
local title = make("TextLabel", panel, {Position = UDim2.fromOffset(12, 0),
    Size = UDim2.fromOffset(244, 40), BackgroundTransparency = 1, Active = true,
    Text = "zero / AFTERMATH  0.3.1", TextSize = 14, Font = Enum.Font.GothamBold,
    TextColor3 = Color3.fromRGB(235, 240, 255), TextXAlignment = Enum.TextXAlignment.Left})
local function button(parent, text, x, y, w, h)
    local b = make("TextButton", parent, {Text = text, Position = UDim2.fromOffset(x, y),
        Size = UDim2.fromOffset(w, h), BorderSizePixel = 0, TextSize = 15,
        Font = Enum.Font.Gotham, TextColor3 = Color3.fromRGB(240, 243, 255),
        BackgroundColor3 = Color3.fromRGB(48, 54, 69)})
    make("UICorner", b, {CornerRadius = UDim.new(0, 6)})
    return b
end
local minimize = button(panel, "-", 262, 6, 30, 28)
local close = button(panel, "X", 298, 6, 30, 28)
local body = make("ScrollingFrame", panel, {Name = "Body", Position = UDim2.fromOffset(12, 86),
    Size = UDim2.new(1, -24, 1, -94), BackgroundTransparency = 1, BorderSizePixel = 0,
    CanvasSize = UDim2.fromOffset(0, 350), ScrollBarThickness = 3,
    ScrollingDirection = Enum.ScrollingDirection.Y})
for i,key in ipairs({"Characters","Loot","World"})do
    local section=key
    local tab=button(panel,key,12+(i-1)*108,46,100,30)
    connect(tab.Activated,function()body.CanvasPosition=Vector2.new(0,extras.Sections and extras.Sections[section]or 0)end)
end
local toggle = button(body, "Aftermath ESP: OFF", 0, 0, 316, 36)
make("TextLabel", body, {Position = UDim2.fromOffset(0, 44), Size = UDim2.fromOffset(316, 20),
    BackgroundTransparency = 1, Text = "Radius from camera (m)", TextSize = 13,
    Font = Enum.Font.Gotham, TextColor3 = Color3.fromRGB(190, 205, 230)})
local less = button(body, "-", 0, 70, 36, 32)
local box = make("TextBox", body, {Position = UDim2.fromOffset(44, 70),
    Size = UDim2.fromOffset(228, 32), Text = tostring(radius), ClearTextOnFocus = false,
    BorderSizePixel = 0, TextSize = 16, Font = Enum.Font.Gotham,
    TextColor3 = Color3.fromRGB(240, 243, 255), BackgroundColor3 = Color3.fromRGB(35, 40, 52)})
local more = button(body, "+", 280, 70, 36, 32)
local status = make("TextLabel", body, {Position = UDim2.fromOffset(0, 110),
    Size = UDim2.fromOffset(316, 46), BackgroundTransparency = 1, TextWrapped = true,
    Text = "Ready | radius 5-1000 m", TextSize = 12, Font = Enum.Font.Gotham,
    TextColor3 = Color3.fromRGB(190, 205, 230)})
local cursorButton = button(body, "Unlock cursor [RightCtrl]: OFF", 0, 160, 316, 36)
cursorButton.Name = "Cursor"
local colorButton = button(body, "Color: Coral", 0, 204, 154, 36)
local labelsButton = button(body, "Distances: ON", 162, 204, 154, 36)
local outlineButton = button(body, "Outline only: OFF", 0, 248, 316, 36)
make("TextLabel", body, {Position = UDim2.fromOffset(0, 294), Size = UDim2.fromOffset(316, 48),
    BackgroundTransparency = 1, Text = "RightShift: menu  /  RightCtrl: cursor\nX: unload  /  Radius is measured from camera", TextSize = 12,
    TextWrapped = true, Font = Enum.Font.Gotham, TextColor3 = Color3.fromRGB(155, 175, 195)})
local function setCursor(value)
    unlockCursor = value == true
    cursorButton.Text = "Unlock cursor [RightCtrl]: " .. (unlockCursor and "ON" or "OFF")
    if not unlockCursor then cursorButton.Modal = false; releaseCursor() end
end
local function setMenu(value)
    menuOpen = value == true
    menuGeneration = menuGeneration + 1
    local token = menuGeneration
    if panelTween then panelTween:Cancel() end
    if scaleTween then scaleTween:Cancel() end
    if menuOpen then panel.Visible = true
    else
        if Input:GetFocusedTextBox() == box then box:ReleaseFocus() end
        cursorButton.Modal = false
        releaseCursor()
    end
    panelTween = Tweens:Create(panel, TweenInfo.new(0.14, Enum.EasingStyle.Quad), {GroupTransparency = menuOpen and 0 or 1})
    scaleTween = Tweens:Create(panelScale, TweenInfo.new(0.14, Enum.EasingStyle.Quad), {Scale = menuOpen and 1 or 0.97})
    panelTween:Play(); scaleTween:Play()
    if not menuOpen then task.delay(0.15, function()
        if not closed and token == menuGeneration and not menuOpen then panel.Visible = false end
    end) end
end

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
    RunService:UnbindFromRenderStep(renderName)
    if panelTween then panelTween:Cancel() end
    if scaleTween then scaleTween:Cancel() end
    cursorButton.Modal = false
    releaseCursor()
    extras.Cleanup()
    clearMarks()
    gui:Destroy()
end
connect(stop.Event, cleanup)
connect(gui.Destroying, cleanup)
connect(close.Activated, cleanup)
local function bodyRoot(c)
    if not c:IsA("Model") or c.Parent ~= workspace then return nil end
    local controller = c:FindFirstChildOfClass("AnimationController")
    local head = c:FindFirstChild("Head")
    local root = c:FindFirstChild("HumanoidRootPart")
    if not controller or not head or not head:IsA("BasePart") or not root or not root:IsA("BasePart") then return nil end
    return root
end
local function createMark(p, c, r)
    -- Register before allocation, so partial failures also get cleaned up.
    local mark = {Character = c}
    marks[p] = mark
    mark.Highlight = make("Highlight", c, {Name = "ZeroAftermathESPHighlight", Adornee = c,
        DepthMode = Enum.HighlightDepthMode.AlwaysOnTop, FillTransparency = outlineOnly and 1 or 0.7,
        OutlineTransparency = 0, FillColor = palette[colorIndex].Color,
        OutlineColor = palette[colorIndex].Color})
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
    if not enabled then clearMarks(); status.Text = "OFF | radius " .. tostring(radius) .. " m"; return end
    local camera = workspace.CurrentCamera
    if not camera then clearMarks(); status.Text = "Waiting for camera"; return end
    local candidates = {}
    for _, c in ipairs(workspace:GetChildren()) do
        local r = bodyRoot(c)
        if r then
            local distance = (r.Position - camera.CFrame.Position).Magnitude / CONFIG.StudsPerMeter
            if distance <= radius then
                table.insert(candidates, {Character = c, Root = r, Distance = distance})
            end
        end
    end
    table.sort(candidates, function(a, b) return a.Distance < b.Distance end)
    local wanted = {}
    local count = math.min(#candidates, CONFIG.MaxTargets)
    for i = 1, count do wanted[candidates[i].Character] = true end
    for c in pairs(marks) do if not wanted[c] then removeMark(c) end end
    for i = 1, count do
        local target = candidates[i]
        local c, r = target.Character, target.Root
        local mark = marks[c]
        if mark and (not mark.Highlight.Parent or not mark.Billboard.Parent) then
            removeMark(c); mark = nil
        end
        if not mark then mark = createMark(c, c, r) end
        mark.Billboard.Adornee = r
        mark.Label.Text = extras.Label and extras.Label(c,target.Distance) or string.format("%d m", math.floor(target.Distance + 0.5))
        mark.Distance = target.Distance
        mark.Highlight.FillColor = palette[colorIndex].Color
        mark.Highlight.OutlineColor = palette[colorIndex].Color
        mark.Highlight.FillTransparency = outlineOnly and 1 or 0.7
        mark.Billboard.Enabled = labelsOn
        mark.Label.TextColor3 = palette[colorIndex].Color
        extras.Decorate(mark)
    end
    status.Text = string.format("%d body models | radius %d m\nDistance from camera; no player names",
        count, radius)
end
local function refresh()
    if closed then return end
    extras.Update()
    toggle.Text = "Aftermath ESP: " .. (enabled and "ON" or "OFF")
    toggle.BackgroundColor3 = enabled and Color3.fromRGB(38, 111, 92) or Color3.fromRGB(48, 54, 69)
    local ok, err = pcall(update)
    if not ok then
        enabled = false
        clearMarks()
        toggle.Text = "Aftermath ESP: OFF"
        toggle.BackgroundColor3 = Color3.fromRGB(48, 54, 69)
        status.Text = "ESP error; see console"
        warn("[zero Aftermath ESP] " .. tostring(err))
    end
end
local function setRadius(value)
    local n = tonumber(value)
    if not n or n ~= n or math.abs(n) == math.huge then
        box.Text = tostring(radius); status.Text = "Enter a radius from 5 to 1000"; return
    end
    radius = math.clamp(math.floor(n), CONFIG.MinRadius, CONFIG.MaxRadius)
    box.Text = tostring(radius)
    refresh()
end
--[[ZERO_EXTRAS]]
local command = make("BindableFunction", gui, {Name = "Command"})
local function inspect()
    local out = {DistanceUnit="m", StudsPerMeter=CONFIG.StudsPerMeter, Enabled = enabled, Radius = radius, Targets = {}, Build = game.PlaceVersion,
        Extras=extras.Inspect and extras.Inspect(), MenuOpen = menuOpen, PanelVisible = panel.Visible, CursorUnlocked = unlockCursor, PointerVisible=pointer.Visible,
        MouseBehavior = tostring(Input.MouseBehavior), MouseIconEnabled = Input.MouseIconEnabled,
        DisplayOrder = gui.DisplayOrder, Color = palette[colorIndex].Name, Labels = labelsOn, OutlineOnly = outlineOnly}
    for c, mark in pairs(marks) do
        table.insert(out.Targets, {Model = c.Name, Distance = mark.Distance, Text = mark.Label.Text,
            HighlightParent = mark.Highlight.Parent and mark.Highlight.Parent:GetFullName(),
            BillboardAdornee = mark.Billboard.Adornee and mark.Billboard.Adornee:GetFullName()})
    end
    return out
end
command.OnInvoke = function(action, value)
    if closed then return {Error = "Closed"} end
    if action == "Enabled" then enabled = value == true; refresh()
    elseif action == "Radius" then setRadius(value)
    elseif action == "Menu" then setMenu(value)
    elseif action == "Cursor" then setCursor(value)
    elseif action == "Color" then colorIndex = colorIndex % #palette + 1; colorButton.Text = "Color: " .. palette[colorIndex].Name; refresh()
    elseif action == "Labels" then labelsOn = value == true; labelsButton.Text = "Distances: " .. (labelsOn and "ON" or "OFF"); refresh()
    elseif action == "Outline" then outlineOnly = value == true; outlineButton.Text = "Outline only: " .. (outlineOnly and "ON" or "OFF"); refresh()
    elseif action == "Stop" then cleanup(); return {Stopped = true}
    elseif action == "Inspect" then refresh()
    elseif extras.Action and extras.Action(action,value) then refresh()
    else return {Error = "Unknown command"} end
    return inspect()
end
connect(cursorButton.Activated, function() setCursor(not unlockCursor) end)
connect(colorButton.Activated, function() command:Invoke("Color") end)
connect(labelsButton.Activated, function() command:Invoke("Labels", not labelsOn) end)
connect(outlineButton.Activated, function() command:Invoke("Outline", not outlineOnly) end)
connect(toggle.Activated, function() enabled = not enabled; refresh() end)
connect(box.FocusLost, function() setRadius(box.Text) end)
connect(less.Activated, function() setRadius(radius - CONFIG.RadiusStep) end)
connect(more.Activated, function() setRadius(radius + CONFIG.RadiusStep) end)
connect(RunService.Heartbeat, function(dt)
    elapsed = elapsed + dt
    if elapsed >= CONFIG.UpdateInterval then elapsed = 0; refresh() end
end)
local function fitPanel()
    local bounds, position = gui.AbsoluteSize, panel.Position
    panel.Size = UDim2.fromOffset(340, minimized and 40 or math.clamp(bounds.Y - 48, 180, 540))
    panel.Position = UDim2.fromOffset(
        math.clamp(position.X.Offset, 0, math.max(0, bounds.X - panel.AbsoluteSize.X)),
        math.clamp(position.Y.Offset, 0, math.max(0, bounds.Y - panel.AbsoluteSize.Y)))
end
connect(minimize.Activated, function()
    minimized = not minimized
    body.Visible = not minimized
    panel.Size = UDim2.fromOffset(340, minimized and 40 or math.clamp(gui.AbsoluteSize.Y - 48, 180, 540))
    minimize.Text = minimized and "+" or "-"
    fitPanel()
end)
connect(Input.InputBegan, function(input, processed)
    if Input:GetFocusedTextBox() then return end
    if input.KeyCode == Enum.KeyCode.RightShift then setMenu(not menuOpen)
    elseif input.KeyCode == Enum.KeyCode.RightControl then setCursor(not unlockCursor) end
end)
local dragInput, dragStart, panelStart
connect(title.InputBegan, function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
        dragInput, dragStart, panelStart = input, input.Position, panel.Position
    end
end)
connect(Input.InputEnded, function(input) if input == dragInput then dragInput = nil end end)
connect(Input.WindowFocusReleased, function()
    dragInput = nil; focused = false; cursorButton.Modal = false; releaseCursor()
end)
connect(Input.WindowFocused, function() focused = true end)
RunService:BindToRenderStep(renderName, Enum.RenderPriority.Last.Value + 2, function()
    if closed then return end
    local active = menuOpen and unlockCursor and focused and not Input:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
    if active then
        if not cursorSaved then cursorSaved = {Behavior = Input.MouseBehavior, Icon = Input.MouseIconEnabled} end
        if Input.MouseBehavior ~= Enum.MouseBehavior.Default then cursorSaved.Behavior = Input.MouseBehavior end
        if not Input.MouseIconEnabled then cursorSaved.Icon = false end
        cursorButton.Modal = false
        Input.MouseBehavior = Enum.MouseBehavior.Default
        Input.MouseIconEnabled = true
        local inset=GuiService:GetGuiInset();local pos=Input:GetMouseLocation()-inset
        pointer.Position=UDim2.fromOffset(pos.X-9,pos.Y-9);pointer.Visible=true
    else pointer.Visible=false;cursorButton.Modal = false; releaseCursor() end
    extras.Render(marks);extras.SceneRender()
end)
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
print("[zero Aftermath ESP] v" .. CONFIG.Version .. " | Place " .. tostring(game.PlaceId)
    .. " / build " .. tostring(game.PlaceVersion) .. " | RightShift: panel, RightCtrl: cursor")


