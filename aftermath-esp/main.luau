-- zero Aftermath 0.5.0 | public Instance profile: place 112237800564065/build 353.
assert(game.PlaceId==112237800564065,"Aftermath: wrong place")
local CONFIG={Version="0.5.0",StudsPerMeter=7,Radius=5000,GuiName="ZeroAftermathESP"}
local P=game:GetService("Players");local Run=game:GetService("RunService");local I=game:GetService("UserInputService")
local G=game:GetService("GuiService");local me=P.LocalPlayer;assert(me,"Client required")
local pg=me:WaitForChild("PlayerGui",15);assert(pg,"PlayerGui unavailable")
local previous=pg:FindFirstChild(CONFIG.GuiName)
local carry,carrySnapshot,carrySelf
if previous then
    local ref=previous:FindFirstChild("LocalBody");if ref and ref:IsA("ObjectValue")then carrySelf=ref.Value end
    local command=previous:FindFirstChild("Command")
    if command then
        local ok,data=pcall(function()return command:Invoke("Snapshot")end)
        if ok and type(data)=="table"and data.State then carrySnapshot=data
        else local success,current=pcall(function()return command:Invoke("Inspect")end);if success then carry=current end end
    end
    local stop=previous:FindFirstChild("Stop");if stop then stop:Fire()end;previous:Destroy()
end
local connections,marks={},{}
local U,E,F,V,X;local stopped,focused=false,true
local renderName="ZeroAftermath_"..game:GetService("HttpService"):GenerateGUID(false)
local state={Enabled=false,Labels=true,Color=1,Range=5000}
local palette={{Name="White",Color=Color3.fromRGB(240,240,245)},{Name="Cyan",Color=Color3.fromRGB(80,220,245)},
    {Name="Gold",Color=Color3.fromRGB(255,205,70)},{Name="Violet",Color=Color3.fromRGB(180,100,255)}}
local function make(class,parent,props)
    local x=Instance.new(class);local ok,err=pcall(function()for k,v in pairs(props or {})do x[k]=v end;x.Parent=parent end)
    if not ok then x:Destroy();error(err,2)end;return x
end
local function connect(signal,fn)local c=signal:Connect(fn);table.insert(connections,c);return c end
local gui=make("ScreenGui",pg,{Name=CONFIG.GuiName,ResetOnSpawn=false,DisplayOrder=2147483647,ZIndexBehavior=Enum.ZIndexBehavior.Sibling})
local stop=make("BindableEvent",gui,{Name="Stop"})
local function remove(c)local m=marks[c];if not m then return end;if m.Highlight then m.Highlight:Destroy()end;if m.Billboard then m.Billboard:Destroy()end;marks[c]=nil end
local cursorSaved
local cursorModal=make("TextButton",gui,{Name="CursorRelease",Text="",BackgroundTransparency=1,Size=UDim2.fromOffset(1,1),Position=UDim2.fromOffset(1,1),Visible=false,Modal=true,Active=false})
local function releaseCursor()
    if not cursorSaved then return end
    if I.MouseBehavior==Enum.MouseBehavior.Default then I.MouseBehavior=cursorSaved.Behavior end
    if I.MouseIconEnabled then I.MouseIconEnabled=cursorSaved.Icon end;cursorSaved=nil
end
local function cleanup()
    if stopped then return end;stopped=true
    for _,c in ipairs(connections)do c:Disconnect()end;Run:UnbindFromRenderStep(renderName);Run:UnbindFromRenderStep(renderName.."_cursor")
    releaseCursor();if X then X.Cleanup()end;if V then V.Cleanup()end;if F then F.Cleanup()end;if E then E.Cleanup()end
    for c in pairs(marks)do remove(c)end;gui:Destroy()
end
connect(stop.Event,cleanup);connect(gui.Destroying,cleanup)
--[[ZERO_UI]]
U=makeUI({Gui=gui,Make=make,Connect=connect,Unload=cleanup,Version=CONFIG.Version})
U.Toggle("Visuals","Models","Body ESP",false,function(v)state.Enabled=v end,1,"BodyESP")
U.Toggle("Visuals","Models","Distance labels",true,function(v)state.Labels=v end,1,"Distances")
U.Number("Visuals","Models","Radius (m)",5000,5,5000,1,function(n)state.Range=n end,1,"Radius")
local playerTint
U.Action("Visuals","Models","Color: White",function(b)state.Color=state.Color%#palette+1;playerTint=nil;b.Text="Color: "..palette[state.Color].Name end,1,"Color")
U.Toggle("Config","Input","Unlock cursor in menu",true,function(v)U.Cursor=v end,2,"Cursor")
U.Toggle("Config","Input","Free cursor outside menu",false,function(v)U.FreeCursor=v end,2,"FreeCursor")
U.Color("Visuals","Models","Custom color #RRGGBB","#F0F0F5",function(c)playerTint=c end,1,"PlayerTint")
U.Note("Config","Input","RightShift is reserved for the menu. Other binds start empty. Hold RMB to return mouse control to the camera.",2)
--[[ZERO_EXTRAS]]
--[[ZERO_INVENTORY]]
--[[ZERO_TARGETING]]
--[[ZERO_CHAMS]]
--[[ZERO_EFFECTS]]
local function snapshot()
    return {State={Enabled=state.Enabled,Labels=state.Labels,Color=state.Color,Range=state.Range},Units=CONFIG.StudsPerMeter,
        UI=U.Export(),Extras=E.Export(),Targeting=F.Export(),Chams=V.Export(),Effects=X.Export()}
end
local function apply(data)
    if type(data)~="table"then error("Invalid settings")end
    if type(data.State)=="table"then
        if type(data.State.Enabled)=="boolean"then state.Enabled=data.State.Enabled end
        if type(data.State.Labels)=="boolean"then state.Labels=data.State.Labels end
        if type(data.State.Color)=="number"then state.Color=math.clamp(math.floor(data.State.Color),1,#palette)end
        if type(data.State.Range)=="number"then state.Range=math.clamp(data.State.Range,5,5000)end
    end
    E.Import(data.Extras);F.Import(data.Targeting);V.Import(data.Chams);X.Import(data.Effects)
    if data.Chams==nil and type(data.Targeting)=="table"then
        local legacy=data.Targeting;local values=data.UI and data.UI.Values or {}
        V.Import({Weapon={Enabled=legacy.WeaponChams==true,Transparency=legacy.WeaponAlpha,Material=legacy.WeaponMaterial and "Neon"or "SmoothPlastic",Color=values.WeaponTint or "#50DCF5"}})
    end
    U.Import(data.UI)
    if type(data.Units)=="number"then U.Controls["extra:Units:Studs per meter"].Set(data.Units)end
    U.Controls.BodyESP.Set(state.Enabled);U.Controls.Distances.Set(state.Labels);U.Controls.Radius.Set(state.Range)
    U.Controls.Color.Button.Text="Color: "..palette[state.Color].Name
end
local function preset(name)
    F.Import({Aim=false,Trigger=false,Skeleton=false,Cars=false,LeadPoint=name=="Lead guide"})
    U.Controls.BodyESP.Set(true);U.Controls.Radius.Set(name=="Low load"and 150 or 250)
    E.Import({BoxStyle=name=="Low load"and 0 or 2,Fill=false,Loot=false})
    if U.Controls.AimHold then U.Controls.AimHold.Set(false)end;if U.Controls.TriggerHold then U.Controls.TriggerHold.Set(false)end
    if U.Controls.LeadPoint then U.Controls.LeadPoint.Set(name=="Lead guide")end
end
--[[ZERO_CONFIGS]]
local pointer=make("Frame",gui,{Name="Pointer",Visible=false,Size=UDim2.fromOffset(16,16),BackgroundTransparency=1,ZIndex=1000})
make("Frame",pointer,{Size=UDim2.fromOffset(16,2),Position=UDim2.fromOffset(0,7),BackgroundColor3=Color3.new(1,1,1),BorderSizePixel=1,ZIndex=1000})
make("Frame",pointer,{Size=UDim2.fromOffset(2,16),Position=UDim2.fromOffset(7,0),BackgroundColor3=Color3.new(1,1,1),BorderSizePixel=1,ZIndex=1000})
local function root(c,character)
    if not c:IsA("Model")or (not character and c.Parent~=workspace)then return end
    local r=c:FindFirstChild("HumanoidRootPart");local h=c:FindFirstChild("Head")
    if (character or c:FindFirstChildOfClass("AnimationController"))and r and r:IsA("BasePart")and h and h:IsA("BasePart")then return r end
end
local function update()
    F.RefreshIdentity()
    local cam=workspace.CurrentCamera;local wanted={}
    if state.Enabled and cam then
        local function visit(c,character)
            if wanted[c]or F.IsSelf(c)then return end
            local r=root(c,character);if not r then return end
            local distance=(r.Position-cam.CFrame.Position).Magnitude/CONFIG.StudsPerMeter
            if distance<=state.Range then
                wanted[c]=true;local mark=marks[c]
                if not mark then mark={}
                    mark.Highlight=make("Highlight",c,{Name="ZeroAftermathESPHighlight",Adornee=c,DepthMode=Enum.HighlightDepthMode.AlwaysOnTop,OutlineTransparency=0})
                    mark.Billboard=make("BillboardGui",gui,{Name="PlayerLabel",Adornee=r,AlwaysOnTop=true,Size=UDim2.fromOffset(260,50),MaxDistance=0})
                    mark.Label=make("TextLabel",mark.Billboard,{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,Font=Enum.Font.Arial,TextSize=14,TextStrokeTransparency=1,TextWrapped=true})
                end
                marks[c]=mark;mark.Distance=distance
                mark.Billboard.Adornee=r;mark.Billboard.Enabled=state.Labels
                mark.Highlight.FillColor=c==U.HoverModel and E.Gold or playerTint or palette[state.Color].Color;mark.Highlight.OutlineColor=mark.Highlight.FillColor
                mark.Highlight.FillTransparency=E.Fill and .7 or 1
                local base=E.Label(c,distance)
                local ok,label=pcall(F.VisualLabel,c,base)
                mark.Label.Text=ok and label or base
                mark.Label.TextColor3=mark.Highlight.FillColor;E.Decorate(mark)
            end
        end
        for _,c in ipairs(workspace:GetChildren())do visit(c,false)end
        for _,player in ipairs(P:GetPlayers())do
            local c=player.Character
            if player~=me and c and c:IsDescendantOf(workspace)then visit(c,true)end
        end
    end
    for c in pairs(marks)do if not wanted[c]then remove(c)end end
    E.Update();F.Update(.15)
end
local command=make("BindableFunction",gui,{Name="Command"})
command.OnInvoke=function(action,value)
    if action=="Snapshot"then return snapshot()end
    if action=="ApplySnapshot"then apply(value);return {Applied=true}end
    if action=="Stop"then cleanup();return {Stopped=true}end
    if action=="Enabled"then U.Controls.BodyESP.Set(value)
    elseif action=="Radius"then U.Controls.Radius.Set(tonumber(value)or 5000)
    elseif action=="Menu"then U.SetOpen(value)
    elseif action=="Minimized"then U.SetMinimized(value)
    elseif action=="Cursor"then U.Cursor=value==true
    elseif action=="Control"and type(value)=="table"then local entry=U.Controls[value.Id];if entry and entry.Set then entry.Set(value.Value)end
    elseif action=="ConfigTest"then return configLibrary.RoundTrip()
    elseif action=="InventoryTest"then
        local total,known=0,0
        for _,p in ipairs(P:GetPlayers())do if p~=me then for _,item in ipairs(itemData.Read(p))do total=total+1;if item.Rarity~="Unknown"then known=known+1 end end end end
        return {CatalogReady=itemData.Ready,Definitions=itemData.Definitions,ReplicatedOtherItems=total,KnownRarity=known}
    elseif action=="InterceptTest"then
        local a=F.Intercept(Vector3.new(100,0,0),Vector3.zero,50)
        local b=F.Intercept(Vector3.new(100,0,0),Vector3.new(10,0,0),50)
        local impossible=F.Intercept(Vector3.new(100,0,0),Vector3.new(100,0,0),50)
        return {Stationary=math.abs(a-2)<1e-6,Receding=math.abs(b-2.5)<1e-6,Impossible=impossible==nil}
    elseif action=="FOVTest"then
        local cam=workspace.CurrentCamera;local mid=cam.ViewportSize*.5;local radius=E.CircleRadius()
        local inside=cam:ViewportPointToRay(mid.X+radius*.5,mid.Y)
        local outside=cam:ViewportPointToRay(mid.X+radius*1.5,mid.Y)
        return {Inside=F.InFOV(cam,inside.Origin+inside.Direction*50,radius),OutsideExcluded=not F.InFOV(cam,outside.Origin+outside.Direction*50,radius),BehindExcluded=not F.InFOV(cam,cam.CFrame.Position-cam.CFrame.LookVector*50,radius)}
    elseif action~="Inspect"then if not E.Action(action,value)then return {Error="Unknown action"}end end
    update();local count=0;for _ in pairs(marks)do count=count+1 end
    return {Version=CONFIG.Version,Marks=count,Menu=U.Open,Minimized=U.Minimized,Pointer=pointer.Visible,CursorBehavior=I.MouseBehavior.Name,CursorModal=cursorModal.Visible,Bindings=U.Bindings,Extras=E.Inspect(),Targeting=F.Inspect(),Chams=V.Inspect(),Effects=X.Inspect()}
end
local elapsed=0
connect(Run.Heartbeat,function(dt)
    elapsed=elapsed+dt;if elapsed<.15 then return end;elapsed=0
    local ok,err=pcall(update);if not ok then warn("[zero update] "..tostring(err))end
end)
connect(I.WindowFocusReleased,function()focused=false;releaseCursor()end)
connect(I.WindowFocused,function()focused=true end)
local lastError
local enforcingCursor=false
local function cursorActive()
    return ((U.MenuActive()and U.Cursor)or U.FreeCursor)and focused and not I:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
end
local function enforceCursor()
    local active=cursorActive();cursorModal.Visible=active
    if active then
        if not cursorSaved then cursorSaved={Behavior=I.MouseBehavior,Icon=I.MouseIconEnabled}end
        if not enforcingCursor then enforcingCursor=true;I.MouseBehavior=Enum.MouseBehavior.Default;I.MouseIconEnabled=true;enforcingCursor=false end
    else releaseCursor()end
end
connect(I:GetPropertyChangedSignal("MouseBehavior"),function()if cursorActive()and not enforcingCursor then enforceCursor()end end)
Run:BindToRenderStep(renderName.."_cursor",Enum.RenderPriority.First.Value-1,enforceCursor)
Run:BindToRenderStep(renderName,Enum.RenderPriority.Last.Value+3,function(dt)
    if stopped then return end
    local active=cursorActive();enforceCursor()
    pointer.Visible=active
    if active then
        local inset=G:GetGuiInset();local pos=I:GetMouseLocation()-inset;pointer.Position=UDim2.fromOffset(pos.X-8,pos.Y-8)
    else releaseCursor()end
    local ok,err=pcall(function()
        E.CircleForce=F.Aim or F.Trigger or F.LeadPoint
        E.SceneRender()
        U.HoverColor=E.Gold
        local selected=E.SelectTracer(workspace.CurrentCamera,marks)
        local hasMarks=next(marks)~=nil
        F.Render(dt,selected,E.Hover and (hasMarks or F.Skeleton),E.Tracers and hasMarks)
        E.Render(marks,selected);V.Update(dt);X.Update(dt)
    end)
    if not ok and tostring(err)~=lastError then lastError=tostring(err);warn("[zero render] "..lastError)end
end)
local ok,err=pcall(update);if not ok then warn("[zero startup] "..tostring(err))end
U.Reflow()
if carrySnapshot then local restored,why=pcall(apply,carrySnapshot);if not restored then warn("[zero config carry] "..tostring(why))end
elseif type(carry)=="table"then
    if type(carry.Extras)=="table"then E.Import(carry.Extras)end
    if type(carry.Marks)=="number"and carry.Marks>0 then U.Controls.BodyESP.Set(true)end
end
-- Reloading restores presentation, while automation and free cursor require explicit activation.
U.Controls.AimHold.Set(false);U.Controls.TriggerHold.Set(false);U.Controls.FreeCursor.Set(false)
print("[zero Aftermath] v"..CONFIG.Version.." | menu open; hold actions paused until menu closes")


