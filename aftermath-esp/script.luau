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
local makeUI=(function()
-- Rectangular, keyboard-bindable controls shared by every feature.
return function(D)
local M,C=D.Make,D.Connect
local I=game:GetService("UserInputService")
local G=game:GetService("GuiService")
local U={Open=true,Minimized=false,Cursor=true,Focused=true,Bindings={},HoldIds={},Controls={},Pages={},Active="Visuals",Capture=nil,UserScale=1,WindowWidth=1024,WindowHeight=650}
function U.MenuActive()return U.Open and not U.Minimized end
local accent=Color3.fromRGB(173,213,223)
local accentFills={}
U.Accent=accent
local strip=M("Frame",D.Gui,{Name="Summary",AnchorPoint=Vector2.new(.5,0),Position=UDim2.new(.5,0,0,6),Size=UDim2.fromOffset(420,22),BackgroundColor3=Color3.fromRGB(14,14,16),BorderSizePixel=0,BorderColor3=accent,Visible=false,ZIndex=18})
M("UICorner",strip,{CornerRadius=UDim.new(0,3)})
local edge=M("UIStroke",strip,{Color=accent,Thickness=1})
local summary=M("TextLabel",strip,{Text="",Font=Enum.Font.Code,TextSize=13,TextColor3=Color3.fromRGB(222,222,222),Size=UDim2.fromScale(1,1),BackgroundTransparency=1})
summary.Text="Zero Aftermath  |  Local  |  v"..D.Version
summary.TextTruncate=Enum.TextTruncate.AtEnd
local started,frames,elapsed=os.clock(),0,0
C(game:GetService("RunService").RenderStepped,function(dt)
    frames=frames+1;elapsed=elapsed+dt
    if elapsed<.5 then return end
    local seconds=math.floor(os.clock()-started)
    local config=U.ConfigName or "Default"
    if #config>24 then config=config:sub(1,21).."..."end
    summary.Text=string.format("Zero Aftermath | %s | Local | v%s | %d fps | %dm %02ds",config,D.Version,math.floor(frames/elapsed+.5),math.floor(seconds/60),seconds%60)
    strip.Size=UDim2.fromOffset(math.min(math.max(1,D.Gui.AbsoluteSize.X-12),#summary.Text*7+20),22)
    elapsed=0;frames=0
end)
local function text(parent,value,pos,size)
    return M("TextLabel",parent,{Text=value,Position=pos,Size=size,BackgroundTransparency=1,TextSize=13,
        Font=Enum.Font.Code,TextColor3=Color3.fromRGB(222,222,222),TextXAlignment=Enum.TextXAlignment.Left})
end
local function button(parent,value,pos,size)
    return M("TextButton",parent,{Text=value,Position=pos,Size=size,BackgroundColor3=Color3.fromRGB(24,24,26),
        BorderSizePixel=1,BorderColor3=Color3.fromRGB(48,48,52),TextSize=13,TextTruncate=Enum.TextTruncate.AtEnd,Font=Enum.Font.Code,TextColor3=Color3.fromRGB(222,222,222)})
end
U.Panel=M("Frame",D.Gui,{Name="Menu",Size=UDim2.fromOffset(1024,650),Position=UDim2.fromOffset(24,48),
    BackgroundColor3=Color3.fromRGB(20,20,22),BorderSizePixel=1,BorderColor3=accent,Active=true,ZIndex=20})
M("Frame",U.Panel,{Name="InnerBorder",Position=UDim2.fromOffset(3,3),Size=UDim2.new(1,-6,1,-6),BorderSizePixel=1,BorderColor3=Color3.fromRGB(48,48,52),BackgroundTransparency=1,Active=false})
local scale=M("UIScale",U.Panel,{Scale=1})
local title=text(U.Panel,"Zero  |  Aftermath  v"..D.Version,UDim2.fromOffset(10,0),UDim2.new(1,-100,0,29));title.Active=true
local close=button(U.Panel,"X",UDim2.new(1,-34,0,6),UDim2.fromOffset(24,18))
local mini=button(U.Panel,"_",UDim2.new(1,-62,0,6),UDim2.fromOffset(24,18))
C(close.Activated,D.Unload)
local names={"Visuals","Aimbot","Triggerbot","Loot","World","Misc","Config"}
local tabButtons={}
for index,name in ipairs(names)do
    local key=name
    local b=button(U.Panel,name,UDim2.new((index-1)/#names,12,0,48),UDim2.new(1/#names,-18,0,32));tabButtons[name]=b
    local page=M("ScrollingFrame",U.Panel,{Name=name,Position=UDim2.fromOffset(12,92),Size=UDim2.new(1,-24,1,-136),
        BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=4,CanvasSize=UDim2.fromOffset(0,514),Visible=name==U.Active})
    U.Pages[name]={Frame=page,Groups={},Height={0,0,0}}
    C(b.Activated,function()U.Active=key;for n,p in pairs(U.Pages)do p.Frame.Visible=n==key;tabButtons[n].BackgroundColor3=n==key and Color3.fromRGB(46,59,63) or Color3.fromRGB(24,24,26)end end)
end
tabButtons[U.Active].BackgroundColor3=Color3.fromRGB(46,59,63)
U.Footer=text(U.Panel,"RightShift: menu  |  Hold RMB: camera  |  Bind buttons: click, then press a key; Esc clears",UDim2.new(0,10,1,-25),UDim2.new(1,-38,0,20))
U.Footer.TextColor3=Color3.fromRGB(144,144,144);U.Footer.TextTruncate=Enum.TextTruncate.AtEnd
U.UserScale=math.clamp(math.min(1,(D.Gui.AbsoluteSize.X-32)/1024,(D.Gui.AbsoluteSize.Y-60)/650),.45,1.5)
local function fit()
    scale.Scale=U.UserScale
    U.Panel.Size=UDim2.fromOffset(U.WindowWidth,U.Minimized and 30 or U.WindowHeight)
    if U.Reflow then U.Reflow()end
end
C(D.Gui:GetPropertyChangedSignal("AbsoluteSize"),fit);fit()
local function group(page,name,column)
    local p=U.Pages[page];column=column or 1;local key=column..":"..name
    if not p.Groups[key]then
        local y=p.Height[column]
        local f=M("Frame",p.Frame,{Position=UDim2.new((column-1)/3,0,0,y),Size=UDim2.new(1/3,-8,0,42),
            BackgroundColor3=Color3.fromRGB(28,28,30),BorderSizePixel=1,BorderColor3=Color3.fromRGB(48,48,52)})
        table.insert(accentFills,M("Frame",f,{Size=UDim2.new(1,0,0,2),BackgroundColor3=accent,BorderSizePixel=0}))
        text(f,name,UDim2.fromOffset(8,2),UDim2.new(1,-16,0,20))
        p.Groups[key]={Frame=f,Y=22,Column=column,Top=y,Order=#p.Groups+1}
    end
    return p,p.Groups[key]
end
local function grow(p,g,height)
    g.Y=g.Y+height;g.Frame.Size=UDim2.new(1/3,-8,0,g.Y+5)
    p.Height[g.Column]=g.Top+g.Y+10
    p.Frame.CanvasSize=UDim2.fromOffset(0,math.max(514,unpack(p.Height)))
end
-- Repack entire groups at narrow widths instead of clipping three fixed columns.
function U.Reflow()
    local columns=U.WindowWidth<620 and 1 or U.WindowWidth<950 and 2 or 3
    local tabColumns=U.WindowWidth<750 and 4 or 7;local tabRows=math.ceil(#names/tabColumns)
    for index,name in ipairs(names)do local b=tabButtons[name]
        b.Position=UDim2.new((index-1)%tabColumns/tabColumns,10,0,30+math.floor((index-1)/tabColumns)*23)
        b.Size=UDim2.new(1/tabColumns,-12,0,20)
    end
    for _,p in pairs(U.Pages)do
        local top=30+tabRows*23+5;p.Frame.Position=UDim2.fromOffset(12,top);p.Frame.Size=UDim2.new(1,-24,1,-top-28)
        local ordered={};for key,g in pairs(p.Groups)do table.insert(ordered,{Key=key,G=g})end
        table.sort(ordered,function(a,b)if a.G.Column==b.G.Column then return a.G.Top<b.G.Top end;return a.G.Column<b.G.Column end)
        local heights={0,0,0}
        for _,entry in ipairs(ordered)do local g=entry.G;local col=math.min(g.Column,columns)
            if columns==2 and g.Column==3 then col=heights[1]<=heights[2]and 1 or 2 end
            g.Frame.Position=UDim2.new((col-1)/columns,0,0,heights[col]);g.Frame.Size=UDim2.new(1/columns,-8,0,g.Y+5)
            heights[col]=heights[col]+g.Y+10
        end
        p.Frame.CanvasSize=UDim2.fromOffset(0,math.max(0,unpack(heights)))
    end
end
local function identity(input)
    if input.UserInputType==Enum.UserInputType.Keyboard then return input.KeyCode end
    return input.UserInputType
end
local function keyName(key)
    return key.Name:gsub("MouseButton","M"):gsub("Left","L"):gsub("Right","R"):gsub("Control","Ctrl")
end
function U.Held(id)
    local key=U.Bindings[id]
    if not key or U.MenuActive()or not U.Focused or I:GetFocusedTextBox()then return false end
    if key.EnumType==Enum.KeyCode then return I:IsKeyDown(key)end
    return I:IsMouseButtonPressed(key)
end
local function bindButton(parent,id,y,fn)
    local b=button(parent,"[none]",UDim2.new(1,-82,0,y),UDim2.fromOffset(72,18))
    U.Controls[id]=U.Controls[id]or {};U.Controls[id].Bind=b;U.Controls[id].Invoke=fn
    C(b.Activated,function()U.Capture={Id=id,Button=b,Fn=fn,Armed=false};b.Text="[press]";task.defer(function()if U.Capture then U.Capture.Armed=true end end)end)
end
function U.Action(page,groupName,label,fn,column,id)
    id=id or page.."/"..groupName.."/"..label
    local p,g=group(page,groupName,column);local y=g.Y
    local b=button(g.Frame,label,UDim2.fromOffset(10,y),UDim2.new(1,id and -100 or -20,0,19))
    C(b.Activated,function()fn(b)end)
    if id then bindButton(g.Frame,id,y,function()fn(b)end)end
    U.Controls[id]=U.Controls[id]or {};U.Controls[id].Button=b
    grow(p,g,23);return b
end
function U.Toggle(page,groupName,label,initial,fn,column,id)
    id=id or page.."/"..groupName.."/"..label
    local value=initial==true;local b
    local function set(v)
        value=v==true;local actual=fn(value);if type(actual)=="boolean"then value=actual end
        b.Mark.BackgroundTransparency=value and 0 or 1
    end
    b=U.Action(page,groupName,"   "..label,function()set(not value)end,column,id)
    b.TextXAlignment=Enum.TextXAlignment.Left;b.BackgroundTransparency=1;b.BorderSizePixel=0
    M("Frame",b,{Position=UDim2.fromOffset(1,4),Size=UDim2.fromOffset(11,11),BackgroundColor3=Color3.fromRGB(19,19,23),BorderColor3=Color3.fromRGB(56,56,63)})
    table.insert(accentFills,M("Frame",b,{Name="Mark",Position=UDim2.fromOffset(2,5),Size=UDim2.fromOffset(9,9),BackgroundColor3=accent,BackgroundTransparency=value and 0 or 1,BorderSizePixel=0,ZIndex=2}))
    if id then U.Controls[id].Set=set;U.Controls[id].Get=function()return value end end
    return {Set=set,Get=function()return value end,Button=b}
end
local dragging
function U.Number(page,groupName,label,initial,lo,hi,step,fn,column,id)
    id=id or page.."/"..groupName.."/"..label
    local p,g=group(page,groupName,column);local y=g.Y;local value=initial;step=step or 1
    text(g.Frame,label,UDim2.fromOffset(10,y),UDim2.new(1,-96,0,17))
    local input=M("TextBox",g.Frame,{Text=tostring(value),Position=UDim2.new(1,-80,0,y),Size=UDim2.fromOffset(70,16),ClearTextOnFocus=false,
        BackgroundColor3=Color3.fromRGB(20,20,22),BorderSizePixel=1,BorderColor3=Color3.fromRGB(48,48,52),Font=Enum.Font.Code,TextSize=13,TextColor3=Color3.fromRGB(222,222,222)})
    local bar=button(g.Frame,"",UDim2.fromOffset(10,y+18),UDim2.new(1,-20,0,13))
    local fill=M("Frame",bar,{Size=UDim2.new((value-lo)/(hi-lo),0,1,0),BackgroundColor3=accent,BorderSizePixel=0,Active=false})
    local caption=text(bar,input.Text,UDim2.fromOffset(0,0),UDim2.fromScale(1,1))
    caption.TextXAlignment=Enum.TextXAlignment.Center;caption.TextSize=12;caption.TextStrokeTransparency=.05;caption.ZIndex=3
    table.insert(accentFills,fill)
    local function set(n)
        if step<1 and type(n)=="string"then n=n:gsub(",",".")end
        n=tonumber(n);if n and n==n and math.abs(n)<math.huge then value=math.clamp(math.floor(n/step+.5)*step,lo,hi);fn(value)end
        input.Text=step>=1 and tostring(math.floor(value+.5))or string.format("%.2f",value);caption.Text=input.Text;fill.Size=UDim2.new((value-lo)/(hi-lo),0,1,0)
    end
    C(input.FocusLost,function()set(input.Text)end)
    local function atMouse()
        local inset=G:GetGuiInset();local x=I:GetMouseLocation().X-inset.X
        set(lo+math.clamp((x-bar.AbsolutePosition.X)/bar.AbsoluteSize.X,0,1)*(hi-lo))
    end
    C(bar.InputBegan,function(e)if e.UserInputType==Enum.UserInputType.MouseButton1 then dragging={Update=atMouse};atMouse()end end)
    if id then U.Controls[id]={Set=set,Get=function()return value end,Box=input}end
    grow(p,g,35);return input
end
function U.Text(page,groupName,label,fn,column)
    local p,g=group(page,groupName,column);local y=g.Y
    local t=M("TextBox",g.Frame,{Text="",PlaceholderText=label,Position=UDim2.fromOffset(10,y),Size=UDim2.new(1,-20,0,22),ClearTextOnFocus=false,
        BackgroundColor3=Color3.fromRGB(20,20,22),TextColor3=Color3.fromRGB(222,222,222),Font=Enum.Font.Code,TextSize=13})
    C(t.FocusLost,function()fn(t.Text)end);grow(p,g,36);return t
end
function U.Note(page,groupName,value,column)
    local p,g=group(page,groupName,column);local t=text(g.Frame,value,UDim2.fromOffset(10,g.Y),UDim2.new(1,-20,0,60));t.TextWrapped=true;t.TextSize=12;grow(p,g,66);return t
end
(function()
-- Shared floating controls; no external image assets.
return function(U,D)
local M,C=D.Make,D.Connect
local I=game:GetService("UserInputService");local G=game:GetService("GuiService")
local popup=M("Frame",D.Gui,{Name="ColorPalette",Size=UDim2.fromOffset(350,322),Position=UDim2.new(.5,-175,.5,-161),BackgroundColor3=Color3.fromRGB(28,28,30),BorderColor3=Color3.fromRGB(173,213,223),Visible=false,ZIndex=200})
local function label(parent,text,pos,size)return M("TextLabel",parent,{Text=text,Position=pos,Size=size,BackgroundTransparency=1,TextColor3=Color3.new(1,1,1),Font=Enum.Font.Code,TextSize=13,ZIndex=202})end
local title=label(popup,"Color palette",UDim2.fromOffset(10,4),UDim2.fromOffset(285,25))
local close=M("TextButton",popup,{Text="X",Position=UDim2.fromOffset(315,4),Size=UDim2.fromOffset(28,25),BackgroundColor3=Color3.fromRGB(43,43,49),TextColor3=Color3.new(1,1,1),ZIndex=203})
local sv=M("Frame",popup,{Position=UDim2.fromOffset(12,38),Size=UDim2.fromOffset(280,224),BackgroundColor3=Color3.new(1,0,0),Active=true,ZIndex=201})
local white=M("Frame",sv,{Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.new(1,1,1),BorderSizePixel=0,ZIndex=202})
M("UIGradient",white,{Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,0),NumberSequenceKeypoint.new(1,1)})})
local black=M("Frame",sv,{Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.new(0,0,0),BorderSizePixel=0,ZIndex=203})
M("UIGradient",black,{Rotation=90,Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(1,0)})})
local selector=M("Frame",sv,{Size=UDim2.fromOffset(8,8),AnchorPoint=Vector2.new(.5,.5),BackgroundTransparency=1,ZIndex=205})
M("UIStroke",selector,{Color=Color3.new(1,1,1),Thickness=2});M("UICorner",selector,{CornerRadius=UDim.new(1,0)})
local hue=M("Frame",popup,{Position=UDim2.fromOffset(306,38),Size=UDim2.fromOffset(24,224),BackgroundColor3=Color3.new(1,1,1),Active=true,ZIndex=204})
local hueKeys={};for i=0,6 do table.insert(hueKeys,ColorSequenceKeypoint.new(i/6,Color3.fromHSV(i/6,1,1)))end
M("UIGradient",hue,{Rotation=90,Color=ColorSequence.new(hueKeys)})
local hueMark=M("Frame",hue,{Size=UDim2.new(1,6,0,3),Position=UDim2.fromOffset(-3,0),BackgroundColor3=Color3.new(1,1,1),ZIndex=205})
local preview=M("Frame",popup,{Position=UDim2.fromOffset(12,278),Size=UDim2.fromOffset(72,30),ZIndex=202})
local hex=M("TextBox",popup,{Position=UDim2.fromOffset(94,278),Size=UDim2.fromOffset(140,30),Text="#FFFFFF",ClearTextOnFocus=false,BackgroundColor3=Color3.fromRGB(8,8,12),TextColor3=Color3.new(1,1,1),Font=Enum.Font.Code,TextSize=16,ZIndex=203})
label(popup,"Live preview",UDim2.fromOffset(238,278),UDim2.fromOffset(100,30))
local h,s,v=0,0,1;local apply,drag,activeId
local choicePopup=M("ScrollingFrame",D.Gui,{Name="ChoicePopup",Visible=false,BackgroundColor3=Color3.fromRGB(28,28,30),BorderColor3=Color3.fromRGB(173,213,223),ScrollBarThickness=4,CanvasSize=UDim2.new(),ZIndex=210})
local choiceRows={}
local function parse(value)
    if typeof(value)=="Color3"then return value end
    if type(value)~="string"then return nil end
    local code=value:gsub("#",""):gsub("%s","");if #code~=6 or not code:match("^%x+$")then return nil end
    return Color3.fromRGB(tonumber(code:sub(1,2),16),tonumber(code:sub(3,4),16),tonumber(code:sub(5,6),16))
end
local function redraw(notify)
    local color=Color3.fromHSV(h,s,v);sv.BackgroundColor3=Color3.fromHSV(h,1,1)
    selector.Position=UDim2.fromScale(s,1-v);hueMark.Position=UDim2.new(0,-3,h,-1)
    preview.BackgroundColor3=color;hex.Text="#"..color:ToHex():upper()
    if notify and apply then apply(color)end
end
function U.ClosePopups()
    popup.Visible=false;choicePopup.Visible=false;drag=nil;apply=nil;activeId=nil;U.PaletteActive=false
end
C(close.Activated,U.ClosePopups)
local function dragAt(kind)
    local pos=I:GetMouseLocation();local f=kind=="Hue"and hue or sv
    local delta=pos-f.AbsolutePosition
    if kind=="Hue"then h=math.clamp(delta.Y/math.max(1,f.AbsoluteSize.Y),0,1)
    else s=math.clamp(delta.X/math.max(1,f.AbsoluteSize.X),0,1);v=1-math.clamp(delta.Y/math.max(1,f.AbsoluteSize.Y),0,1)end
    redraw(true)
end
for _,entry in ipairs({{sv,"SV"},{hue,"Hue"}})do local f,kind=entry[1],entry[2]
    C(f.InputBegan,function(e)if e.UserInputType==Enum.UserInputType.MouseButton1 then drag=kind;dragAt(kind)end end)
end
C(I.InputChanged,function(e)if drag and e.UserInputType==Enum.UserInputType.MouseMovement then dragAt(drag)end end)
C(I.InputEnded,function(e)if e.UserInputType==Enum.UserInputType.MouseButton1 then drag=nil end end)
C(I.WindowFocusReleased,function()drag=nil end)
C(I.InputBegan,function(e)if e.KeyCode==Enum.KeyCode.Escape and (popup.Visible or choicePopup.Visible)then U.ClosePopups()end end)
C(hex.FocusLost,function()local color=parse(hex.Text);if color then h,s,v=color:ToHSV();redraw(true)else redraw(false)end end)
function U.Color(page,groupName,name,initial,fn,column,id)
    id=id or page.."/"..groupName.."/"..name
    local p,g=D.Group(page,groupName,column);local y=g.Y;local current="#FFFFFF"
    D.Text(g.Frame,name,UDim2.fromOffset(10,y),UDim2.new(1,-135,0,20))
    local swatch=D.Button(g.Frame,"",UDim2.new(1,-120,0,y+3),UDim2.fromOffset(24,14))
    local input=M("TextBox",g.Frame,{Text=initial,Position=UDim2.new(1,-87,0,y),Size=UDim2.fromOffset(77,19),ClearTextOnFocus=false,BackgroundColor3=Color3.fromRGB(20,20,22),TextColor3=Color3.new(1,1,1),Font=Enum.Font.Code,TextSize=13})
    local function set(value)local color=parse(value)
        if color then current="#"..color:ToHex():upper();swatch.BackgroundColor3=color;fn(color)end
        input.Text=current
    end
    C(input.FocusLost,function()set(input.Text)end)
    C(swatch.Activated,function()
        if popup.Visible and activeId==id then U.ClosePopups();return end
        U.ClosePopups();activeId=id;apply=set;h,s,v=parse(current):ToHSV();title.Text=name;popup.Visible=true;U.PaletteActive=true;redraw(false)
    end)
    U.Controls[id]={Set=set,Get=function()return current end,Box=input,Swatch=swatch}
    D.Grow(p,g,25);set(initial);return set
end
function U.Choice(page,groupName,name,options,initial,fn,column,id)
    id=id or page.."/"..groupName.."/"..name
    local p,g=D.Group(page,groupName,column);local current=initial
    local b=D.Button(g.Frame,name..": "..initial,UDim2.fromOffset(10,g.Y),UDim2.new(1,-20,0,21))
    local function set(value)if type(value)=="string"and table.find(options,value)then current=value;b.Text=name..": "..current;fn(current)end end
    C(b.Activated,function()
        U.ClosePopups();local inset=G:GetGuiInset();local pos=b.AbsolutePosition-inset;local viewport=workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1920,1080)
        local height=math.min(230,#options*28+4);local width=math.max(160,b.AbsoluteSize.X)
        choicePopup.Position=UDim2.fromOffset(math.clamp(pos.X,0,math.max(0,viewport.X-width)),math.clamp(pos.Y+b.AbsoluteSize.Y+2,0,math.max(0,viewport.Y-height)))
        choicePopup.Size=UDim2.fromOffset(width,height);choicePopup.CanvasSize=UDim2.fromOffset(0,#options*28);choicePopup.CanvasPosition=Vector2.zero
        for index,value in ipairs(options)do local row=choiceRows[index]
            if not row then row=M("TextButton",choicePopup,{Size=UDim2.new(1,-6,0,26),BackgroundColor3=Color3.fromRGB(34,34,39),TextColor3=Color3.new(1,1,1),Font=Enum.Font.Code,TextSize=13,ZIndex=211});choiceRows[index]=row end
            row.Text=value;row.Position=UDim2.fromOffset(0,(index-1)*28);row.Visible=true
            row:SetAttribute("ChoiceValue",value)
        end
        for index=#options+1,#choiceRows do choiceRows[index].Visible=false end
        U.ChoiceApply=set;choicePopup.Visible=true
    end)
    -- Each pooled row gets exactly one connection, even when several pickers reuse it.
    C(choicePopup.ChildAdded,function(row)if row:IsA("TextButton")and not row:GetAttribute("Connected")then
        row:SetAttribute("Connected",true);C(row.Activated,function()if U.ChoiceApply then U.ChoiceApply(row:GetAttribute("ChoiceValue"))end;U.ClosePopups()end)
    end end)
    U.Controls[id]={Set=set,Get=function()return current end,Button=b};D.Grow(p,g,25);set(initial);return set
end
end

end)()(U,{Gui=D.Gui,Make=M,Connect=C,Group=group,Text=text,Button=button,Grow=grow})
function U.SetAccent(color)
    accent=color;U.Accent=color;edge.Color=color;U.Panel.BorderColor3=color
    for name,b in pairs(tabButtons)do b.BackgroundColor3=name==U.Active and Color3.fromRGB(46,59,63) or Color3.fromRGB(24,24,26)end
    for _,f in ipairs(accentFills)do f.BackgroundColor3=color end
end
function U.Multi(page,groupName,provider,selected,column,onChange)
    local p,g=group(page,groupName,column);local y=g.Y
    local input=M("TextBox",g.Frame,{PlaceholderText="Search item names / IDs",Text="",ClearTextOnFocus=false,
        Position=UDim2.fromOffset(10,y),Size=UDim2.new(1,-20,0,26),Font=Enum.Font.Code,TextSize=13,TextColor3=Color3.fromRGB(222,222,222),BackgroundColor3=Color3.fromRGB(20,20,22)})
    local list=M("ScrollingFrame",g.Frame,{Position=UDim2.fromOffset(10,y+32),Size=UDim2.new(1,-20,0,180),ScrollBarThickness=3,
        BackgroundColor3=Color3.fromRGB(20,20,22),BorderSizePixel=1,CanvasSize=UDim2.fromOffset(0,0)})
    local pool={}
    local function rebuild()
        local n=0;local query=string.lower(input.Text)
        for _,name in ipairs(provider())do if query==""or string.find(string.lower(name),query,1,true)then
            n=n+1;local row=pool[n]
            if not row then
                row={};pool[n]=row
                row.Button=button(list,"",UDim2.fromOffset(0,(n-1)*26),UDim2.new(1,-6,0,24));row.Button.TextXAlignment=Enum.TextXAlignment.Left
                C(row.Button.Activated,function()
                    selected[row.Key]=not selected[row.Key]
                    row.Button.Text=(selected[row.Key]and "[x] "or "[ ] ")..row.Name
                    if onChange then onChange(row.Key,selected[row.Key])end
                end)
            end
            row.Name=name;row.Key=string.lower(name);row.Button.Visible=true
            row.Button.Text=(selected[row.Key]and "[x] "or "[ ] ")..name
        end end
        for index=n+1,#pool do pool[index].Button.Visible=false end
        list.CanvasSize=UDim2.fromOffset(0,n*26)
    end
    C(input:GetPropertyChangedSignal("Text"),rebuild);grow(p,g,220)
    rebuild();return rebuild
end
function U.ConfigList(page,groupName,column,choose)
    local p,g=group(page,groupName,column)
    local header=text(g.Frame,"Saved configs",UDim2.fromOffset(10,g.Y),UDim2.new(1,-20,0,20))
    local list=M("ScrollingFrame",g.Frame,{Position=UDim2.fromOffset(10,g.Y+22),Size=UDim2.new(1,-20,0,142),
        BackgroundColor3=Color3.fromRGB(20,20,22),BorderSizePixel=1,ScrollBarThickness=4,CanvasSize=UDim2.fromOffset(0,0)})
    local rows={}
    grow(p,g,174)
    return function(files,current,reveal,warning)
        header.Text=warning or (#files==0 and "No saved configs"or "Saved configs ("..#files..")")
        local selected
        for i,key in ipairs(files)do
            local row=rows[i]
            if not row then
                row=button(list,"",UDim2.fromOffset(2,2+(i-1)*28),UDim2.new(1,-10,0,25))
                rows[i]=row;row.TextXAlignment=Enum.TextXAlignment.Left;row.TextTruncate=Enum.TextTruncate.AtEnd
                C(row.Activated,function()choose(row.Name)end)
            end
            local active=key:lower()==current:lower()
            row.Name=key;row.Visible=true;row.Text=(active and " > "or "   ")..key
            row.TextColor3=active and Color3.new(1,1,1)or Color3.fromRGB(202,205,210)
            row.BackgroundColor3=active and Color3.fromRGB(54,80,87)or Color3.fromRGB(29,29,34)
            if active then selected=i end
        end
        for i=#files+1,#rows do rows[i].Visible=false end
        list.CanvasSize=UDim2.fromOffset(0,#files*28+3)
        if reveal and selected then list.CanvasPosition=Vector2.new(0,math.max(0,(selected-3)*28))end
    end
end
function U.SetOpen(value)
    if not value and U.ClosePopups then U.ClosePopups()end
    if value==true and U.Minimized and U.SetMinimized then U.SetMinimized(false)end
    U.Open=value==true;U.Panel.Visible=U.Open;strip.Visible=not U.Open;dragging=nil
    if not U.Open then U.FreeCursor=false;if U.Controls.FreeCursor then U.Controls.FreeCursor.Set(false)end;U.Capture=nil;local box=I:GetFocusedTextBox();if box and box:IsDescendantOf(D.Gui)then box:ReleaseFocus()end end
end
local moving,start,origin,resizing,resizeStart,resizeWidth,resizeHeight
local grip=button(U.Panel,"//",UDim2.new(1,-24,1,-24),UDim2.fromOffset(20,20));grip.Name="ResizeGrip"
C(grip.InputBegan,function(e)if e.UserInputType==Enum.UserInputType.MouseButton1 then resizing=true;resizeStart=e.Position;resizeWidth=U.WindowWidth;resizeHeight=U.WindowHeight end end)
C(title.InputBegan,function(e)if e.UserInputType==Enum.UserInputType.MouseButton1 then moving=e;start=e.Position;origin=U.Panel.Position end end)
C(I.InputChanged,function(e)
    if e.UserInputType~=Enum.UserInputType.MouseMovement then return end
    if dragging then dragging.Update()end
    if resizing then local delta=(e.Position-resizeStart)/scale.Scale
        U.Controls.WindowWidth.Set(math.clamp(resizeWidth+delta.X,420,2200))
        U.Controls.WindowHeight.Set(math.clamp(resizeHeight+delta.Y,300,1600))
    end
    if moving then local delta=e.Position-start;U.Panel.Position=UDim2.fromOffset(origin.X.Offset+delta.X,origin.Y.Offset+delta.Y)end
end)
C(I.InputEnded,function(e)if e.UserInputType==Enum.UserInputType.MouseButton1 then dragging=nil;moving=nil;resizing=nil end end)
C(I.InputBegan,function(e,processed)
    local capture=U.Capture
    if capture and capture.Armed then
        if e.KeyCode==Enum.KeyCode.RightShift then return end
        if e.UserInputType~=Enum.UserInputType.Keyboard and e.UserInputType~=Enum.UserInputType.MouseButton1
            and e.UserInputType~=Enum.UserInputType.MouseButton2 and e.UserInputType~=Enum.UserInputType.MouseButton3 then return end
        local key
        if e.KeyCode~=Enum.KeyCode.Escape then key=identity(e)end
        U.Bindings[capture.Id]=key;capture.Button.Text=key and "["..keyName(key).."]"or "[none]"
        if U.Controls[capture.Id]then U.Controls[capture.Id].Invoke=capture.Fn end
        U.Capture=nil;return
    end
    if e.KeyCode==Enum.KeyCode.RightShift then U.SetOpen(U.Minimized or not U.Open);return end
    if I:GetFocusedTextBox()then return end
    if processed then return end
    for id,key in pairs(U.Bindings)do if identity(e)==key and not U.MenuActive()and not U.HoldIds[id]then local entry=U.Controls[id];if entry and entry.Invoke then entry.Invoke()end end end
end)
C(I.WindowFocusReleased,function()U.Focused=false;dragging=nil;moving=nil;resizing=nil end)
C(I.WindowFocused,function()U.Focused=true end)
function U.SetMinimized(value)
    if value and U.ClosePopups then U.ClosePopups()end
    U.Minimized=value==true;dragging=nil;moving=nil;resizing=nil;U.Capture=nil
    if U.Minimized then U.FreeCursor=false;if U.Controls.FreeCursor then U.Controls.FreeCursor.Set(false)end;local box=I:GetFocusedTextBox();if box and box:IsDescendantOf(D.Gui)then box:ReleaseFocus()end end
    U.Panel.Size=UDim2.fromOffset(U.WindowWidth,U.Minimized and 30 or U.WindowHeight)
    for _,p in pairs(U.Pages)do p.Frame.Visible=not U.Minimized and p==U.Pages[U.Active]end
    for _,b in pairs(tabButtons)do b.Visible=not U.Minimized end
    U.Footer.Visible=not U.Minimized;grip.Visible=not U.Minimized
end
C(mini.Activated,function()U.SetMinimized(not U.Minimized)end)
function U.Export()
    local values,binds={},{}
    for id,entry in pairs(U.Controls)do if entry.Get then values[id]=entry.Get()end end
    for id,key in pairs(U.Bindings)do binds[id]={Type=key.EnumType==Enum.KeyCode and "KeyCode"or "UserInputType",Name=key.Name}end
    return {Values=values,Bindings=binds,Scale=U.UserScale,Width=U.WindowWidth,Height=U.WindowHeight,X=U.Panel.Position.X.Offset,Y=U.Panel.Position.Y.Offset}
end
function U.Import(data)
    if type(data)~="table"then return end
    for id,value in pairs(data.Values or {})do local entry=U.Controls[id];if entry and entry.Set and (type(value)=="number"or type(value)=="boolean"or type(value)=="string")then entry.Set(value)end end
    for id in pairs(U.Bindings)do U.Bindings[id]=nil end
    for id,b in pairs(data.Bindings or {})do
        if type(b)=="table"and (b.Type=="KeyCode"or b.Type=="UserInputType")and type(b.Name)=="string"then
            local ok,key=pcall(function()return Enum[b.Type][b.Name]end)
            if ok and key and key~=Enum.KeyCode.RightShift and U.Controls[id]then U.Bindings[id]=key;local btn=U.Controls[id].Bind;if btn then btn.Text="["..keyName(key).."]"end end
        end
    end
    for id,entry in pairs(U.Controls)do if entry.Bind and not U.Bindings[id]then entry.Bind.Text="[none]"end end
    if type(data.Scale)=="number"then U.UserScale=math.clamp(data.Scale,.45,1.5);fit()end
    if type(data.Width)=="number"then U.WindowWidth=math.clamp(data.Width,420,2200)end
    if type(data.Height)=="number"then U.WindowHeight=math.clamp(data.Height,300,1600)end;fit()
    if type(data.X)=="number"and type(data.Y)=="number"then U.Panel.Position=UDim2.fromOffset(data.X,data.Y)end
end
U.Number("Config","Window","Interface scale (%)",math.floor(U.UserScale*100),45,150,1,function(n)U.UserScale=n/100;fit()end,3,"WindowScale")
U.Number("Config","Window","Width",1024,420,2200,1,function(n)U.WindowWidth=n;fit()end,3,"WindowWidth")
U.Number("Config","Window","Height",650,300,1600,1,function(n)U.WindowHeight=n;fit()end,3,"WindowHeight")
U.Color("Config","Theme","Accent #RRGGBB","#ADD5DF",U.SetAccent,3,"ThemeAccent")
return U
end

end)()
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
E=(function()
-- Local presentation extensions; all data comes from replicated Instances and tags.
return function(D)
local E = {TextSize=14, BoxStyle=0, Thickness=2, Hover=true, Gold=Color3.fromRGB(255,196,65), Fill=true, FillAlpha=.7, OutlineAlpha=0, HP=false}
local M, B, C = D.Make, D.Button, D.Connect
local Run=game:GetService("RunService")
local Tags=game:GetService("CollectionService")
local Lighting=game:GetService("Lighting")
local GuiService=game:GetService("GuiService")
local modes={Leaves=false,Bushes=false,Zoom=false,Time=false,Bright=false,NoFog=false}
local fogSaved={}
local saved={Leaves={},Bushes={},Light={}}
local fov,clock=40,12
local camera,oldFov,lastFov
local stopped=false
local lootOn,lootRadius,lootText,lootLimit=false,75,14,300
local search,exclude,minQuantity="","",1
local lootX,lootY=0,0
local categories={"Weapons","Ammo","Medicine","Food","Gear","Other","Containers"}
local filters,colors={}, {}
for i,k in ipairs(categories)do filters[k]=true;colors[k]=i%4+1 end
local lootMarks,boxes={},{}
local tracerFrames={}
E.Tracers=false;E.TracerMode="Crosshair";E.TracerColor=Color3.fromRGB(180,100,255)
local y=350
E.Sections={Characters=0}
local page,groupName,column="Visuals","Character appearance",1
local rowRecords={}
local function row(text,fn)
    local b=D.UI.Action(page,groupName,text,fn,column,"extra:"..groupName..":"..text)
    table.insert(rowRecords,{Base=text,Button=b});return b
end
local function numberRow(label,value,lo,hi,fn)
    return D.UI.Number(page,groupName,label,value,lo,hi,hi<=1 and .01 or 1,fn,column,"extra:"..groupName..":"..label)
end
local function textRow(label,fn)
    return D.UI.Text(page,groupName,label,function(text)fn(string.lower(text))end,column)
end
local manifest,knownNames,selectedNames={}, {}, {}
local onlySelected=false
local lootElapsed=0
local refreshPicker,selectionButton
local function displayName(x)
    local id=x:GetAttribute("CId")
    return tostring(x:GetAttribute("DisplayName")or x:GetAttribute("ItemName")or manifest[id]or (id and "Item #"..tostring(id))or x.Name)
end
local function names()
    knownNames={}
    for _,name in pairs(manifest)do knownNames[name]=true end
    for _,tag in ipairs({"GROUND_ITEMS","CONTAINERS"})do for _,x in ipairs(Tags:GetTagged(tag))do
        if x:IsDescendantOf(workspace)then knownNames[displayName(x)]=true end
    end end
    local seen,out={},{}
    for name in pairs(knownNames)do local key=string.lower(name);if not seen[key]then seen[key]=true;table.insert(out,name)end end
    for name,on in pairs(selectedNames)do if on and not seen[name]then seen[name]=true;table.insert(out,name)end end
    table.sort(out);return out
end
-- Public replicated catalog only; no decompilation, hidden tables or remote calls.
task.spawn(function()
    local module=game:GetService("ReplicatedStorage"):FindFirstChild("ItemIdManifest")
    if not module or not module:IsA("ModuleScript")then return end
    local ok,data=pcall(require,module);if not ok or type(data)~="table"then return end
    local function read(t,depth)
        for k,v in pairs(t)do
            if type(k)=="number"and type(v)=="string"then manifest[k]=v
            elseif type(k)=="string"and type(v)=="number"then manifest[v]=k
            elseif type(v)=="table"then
                local id=v.CId or v.Id;local name=v.DisplayName or v.Name
                if type(id)=="number"and type(name)=="string"then manifest[id]=name end
                if depth<2 then read(v,depth+1)end
            end
        end
    end
    if type(data.Items)=="table"then
        for key,id in pairs(data.Items)do if type(key)=="string"and type(id)=="number"then
            manifest[id]=key:gsub("%.item$",""):gsub("(%l)(%u)","%1 %2")
        end end
    else read(data,0)end
end)
local function point(x)
    if x:IsA("BasePart")then return x,x.Position end
    if x:IsA("Model")then local p=x.PrimaryPart or x:FindFirstChildWhichIsA("BasePart",true);if p then return p,p.Position end end
    local p=x.Parent
    if p and p:IsA("BasePart")then local cf=x:GetAttribute("CFrame");return p,typeof(cf)=="CFrame" and cf.Position or p.Position end
end
local function health(c)
    local h=c:FindFirstChildOfClass("Humanoid")
    if h then return h.Health,h.MaxHealth end
    local n=c:GetAttribute("Health");local max=c:GetAttribute("MaxHealth")
    if type(n)=="number" then return n,type(max)=="number" and max or nil end
end
function E.Label(c,distance)
    local s=string.format("%d m",math.floor(distance+.5))
    if E.HP then local h,max=health(c);if h then s=s..string.format(" | HP %.0f%s",h,max and "/"..math.floor(max) or "")else s=s.." | HP n/a" end end
    return s
end
function E.Decorate(mark)
    mark.Label.TextSize=E.TextSize
    mark.Label.Font=Enum.Font.Code;mark.Label.TextStrokeTransparency=.3
    mark.Billboard.StudsOffsetWorldSpace=Vector3.new(0,3.5,0)
    mark.Label.Position=UDim2.fromOffset(E.TextX or 0,E.TextY or 0)
    mark.Billboard.Size=UDim2.fromOffset(math.max(240,E.TextSize*18),E.TextSize*4)
    mark.Highlight.FillTransparency=E.Fill and E.FillAlpha or 1
    mark.Highlight.OutlineTransparency=E.OutlineAlpha
end
local overlay=M("Frame",D.Gui,{Name="Overlay",BackgroundTransparency=1,Size=UDim2.fromScale(1,1),ZIndex=1})
local circle=M("Frame",overlay,{Name="ReferenceFOV",BackgroundTransparency=1,Visible=false,AnchorPoint=Vector2.new(.5,.5)})
M("UICorner",circle,{CornerRadius=UDim.new(1,0)})
local circleStroke=M("UIStroke",circle,{Thickness=1.5,Color=Color3.new(1,1,1)})
local circleOn,circleRadius=false,100
function E.CircleRadius()return circleRadius end
function E.SelectTracer(cam,marks)
    if not E.Tracers or not cam then E.LastTracer=nil;return nil end
    local center=cam.ViewportSize*.5
    local best,bestScore
    for model,mark in pairs(marks)do
        local head=model.Parent and model:FindFirstChild("Head")
        if head and head:IsA("BasePart")then
            local p,on=cam:WorldToViewportPoint(head.Position)
            if on and p.Z>0 then
                local point=Vector2.new(p.X,p.Y)
                local score=E.TracerMode=="Nearest"and mark.Distance or (point-center).Magnitude
                if not bestScore or score<bestScore or (score==bestScore and model==E.LastTracer)then
                    bestScore=score
                    best={Model=model,Part=head,Point=point,Distance=mark.Distance}
                end
            end
        end
    end
    E.LastTracer=best and best.Model
    return best
end
function E.Render(marks,selected)
    local cam=workspace.CurrentCamera;if not cam then return end
    local inset=GuiService:GetGuiInset();overlay.Position=UDim2.fromOffset(-inset.X,-inset.Y)
    circle.Visible=circleOn or E.CircleForce==true;circle.Position=UDim2.fromOffset(cam.ViewportSize.X/2,cam.ViewportSize.Y/2)
    circle.Size=UDim2.fromOffset(circleRadius*2,circleRadius*2);circleStroke.Color=E.FOVColor or D.Color()
    local origin=cam.ViewportSize*.5
    local endpoint=selected and selected.Point
    local line=tracerFrames[1]
    if not line then line=M("Frame",overlay,{Name="PlayerTracer",BorderSizePixel=0,AnchorPoint=Vector2.new(.5,.5),Visible=false});tracerFrames[1]=line end
    line.Visible=endpoint~=nil
    if endpoint then
        local delta=endpoint-origin
        line.Position=UDim2.fromOffset((origin.X+endpoint.X)/2,(origin.Y+endpoint.Y)/2);line.Size=UDim2.fromOffset(delta.Magnitude,1)
        line.Rotation=math.deg(math.atan2(delta.Y,delta.X));line.BackgroundColor3=E.TracerColor
    end
    for model,b in pairs(boxes)do if not marks[model]then b:Destroy();boxes[model]=nil end end
    for model in pairs(marks)do
        local mark=marks[model]
        local tint=model==D.UI.HoverModel and E.Gold or D.Color()
        mark.Highlight.FillColor=tint;mark.Highlight.OutlineColor=tint;mark.Label.TextColor3=tint
        local holder=boxes[model]
        if not holder then
            holder=M("Frame",overlay,{BackgroundTransparency=1,Size=UDim2.fromScale(1,1),Name="Bounds"});boxes[model]=holder
            for _,name in ipairs({"Above","Below"})do
                M("TextLabel",holder,{Name=name,Font=Enum.Font.Code,BackgroundTransparency=1,TextStrokeTransparency=.3,Text="",Visible=false})
            end
            for i=1,8 do M("Frame",holder,{Name=tostring(i),BorderSizePixel=1,BorderColor3=Color3.new(0,0,0)})end
        end
        holder.Visible=E.BoxStyle~=0 and model.Parent~=nil;mark.Label.Visible=true
        if holder.Visible then
            local cf,size=model:GetBoundingBox();local x0,y0,x1,y1=math.huge,math.huge,-math.huge,-math.huge
            local valid=true
            for _,x in ipairs({-1,1})do for _,y1v in ipairs({-1,1})do for _,z in ipairs({-1,1})do
                local p=cam:WorldToViewportPoint(cf:PointToWorldSpace(size*Vector3.new(x,y1v,z)*.5))
                if p.Z<=.1 then valid=false end
                x0=math.min(x0,p.X);y0=math.min(y0,p.Y);x1=math.max(x1,p.X);y1=math.max(y1,p.Y)
            end end end
            valid=valid and x1>=0 and y1>=0 and x0<=cam.ViewportSize.X and y0<=cam.ViewportSize.Y
            holder.Visible=valid;mark.Label.Visible=not valid
            if valid then
                local w,h=x1-x0,y1-y0;local len=E.BoxStyle==1 and 1 or .25
                local top,bottom=holder.Above,holder.Below
                top.Visible=mark.Billboard.Enabled;bottom.Visible=top.Visible
                if top.Visible then
                    local x=(x0+x1)*.5+(E.TextX or 0)
                    local y=E.TextY or 0
                    local upper,lower=mark.Label.Text:match("^(.*)\n([^\n]+)$")
                    top.Text=upper or "";bottom.Text=lower or mark.Label.Text
                    top.TextColor3=tint;bottom.TextColor3=tint
                    top.TextSize=E.TextSize;bottom.TextSize=E.TextSize
                    top.AnchorPoint=Vector2.new(.5,1);bottom.AnchorPoint=Vector2.new(.5,0)
                    top.Size=UDim2.fromOffset(380,E.TextSize*2+6);bottom.Size=UDim2.fromOffset(380,E.TextSize+4)
                    local height=cam.ViewportSize.Y
                    top.Position=UDim2.fromOffset(x,math.max(E.TextSize*2+6,y0-2+y))
                    bottom.Position=UDim2.fromOffset(x,math.min(height-E.TextSize-4,y1+2+y))
                end
                local t=math.min(E.Thickness,w,h)
                local dx,dy=math.max(t,w*len),math.max(t,h*len)
                local seg={{x0,y0,dx,t},{x1-dx,y0,dx,t},{x0,y1-t,dx,t},{x1-dx,y1-t,dx,t},
                    {x0,y0,t,dy},{x1-t,y0,t,dy},{x0,y1-dy,t,dy},{x1-t,y1-dy,t,dy}}
                for i,a in ipairs(seg)do local f=holder[tostring(i)];f.Position=UDim2.fromOffset(a[1],a[2]);f.Size=UDim2.fromOffset(a[3],a[4]);f.BackgroundColor3=tint end
            end
        end
    end
end
local function eraseLoot(x)
    local m=lootMarks[x];if m then m.Gui:Destroy();lootMarks[x]=nil end
end
local function category(x)
    local parent=x.Parent
    local name=string.lower(tostring(x:GetAttribute("ItemType") or "").." "..tostring(parent and parent:GetAttribute("SpawnerData")or ""))
    for _,pair in ipairs({{"weapon","Weapons"},{"gun","Weapons"},{"ammo","Ammo"},{"medic","Medicine"},{"food","Food"},{"drink","Food"},{"cloth","Gear"},{"equipment","Gear"}})do
        if string.find(name,pair[1],1,true)then return pair[2]end
    end
    return "Other"
end
local function lootUpdate()
    if not lootOn then for x in pairs(lootMarks)do eraseLoot(x)end;return end
    local cam=workspace.CurrentCamera;if not cam then return end
    local candidates={}
    for _,tag in ipairs({"GROUND_ITEMS","CONTAINERS"})do
        for _,x in ipairs(Tags:GetTagged(tag))do
            if x:IsDescendantOf(workspace)then
                local id=x:GetAttribute("CId")
                local name=displayName(x);local lower=string.lower(name)
                -- Reject unselected types before positions, distances, category checks or labels.
                if not onlySelected or selectedNames[lower]or id and selectedNames["item #"..tostring(id)]then
                local p,pos=point(x)
                if p then
                    local cat=tag=="CONTAINERS"and "Containers"or category(x)
                    knownNames[name]=true
                    local dist=(pos-cam.CFrame.Position).Magnitude / D.Units()
                    local n=tonumber(x:GetAttribute("Quantity"))or 1
                    if filters[cat]and dist<=lootRadius and n>=minQuantity
                        and (not onlySelected or selectedNames[lower]or id and selectedNames["item #"..tostring(id)])and (search==""or string.find(lower,search,1,true))and (exclude==""or not string.find(lower,exclude,1,true))then
                        table.insert(candidates,{Object=x,Part=p,Pos=pos,Category=cat,Name=name,Distance=dist,Quantity=n})
                    end
                end
                end
            end
        end
    end
    table.sort(candidates,function(a,b)return a.Distance<b.Distance end)
    local wanted={}
    for i=1,math.min(#candidates,lootLimit)do local q=candidates[i];wanted[q.Object]=true end
    for x in pairs(lootMarks)do if not wanted[x]then eraseLoot(x)end end
    for i=1,math.min(#candidates,lootLimit)do
        local q=candidates[i];local m=lootMarks[q.Object]
        if not m then
            local g=M("BillboardGui",D.Gui,{Name="LootLabel",Size=UDim2.fromOffset(320,60),AlwaysOnTop=true,MaxDistance=0})
            m={Gui=g,Label=M("TextLabel",g,{BackgroundTransparency=1,Size=UDim2.fromScale(1,1),TextStrokeTransparency=1,TextWrapped=true,Font=Enum.Font.Arial})};lootMarks[q.Object]=m
        end
        m.Gui.Adornee=q.Part;m.Gui.StudsOffsetWorldSpace=q.Pos-q.Part.Position+Vector3.new(0,1.5,0)
        m.Label.Text=string.format("%s x%d\n%d m",q.Name,q.Quantity,math.floor(q.Distance+.5))
        m.Label.TextSize=lootText;m.Label.TextColor3=D.Palette[colors[q.Category]].Color
        m.Label.Position=UDim2.fromOffset(lootX,lootY)
    end
end
local function sceneRoots(kind)
    local w=workspace:FindFirstChild("world_assets");local s=w and w:FindFirstChild("StaticObjects");local r={}
    if kind=="Leaves"then
        for _,name in ipairs({"TreeVisuals","TreeLod"})do local x=workspace:FindFirstChild(name);if x then table.insert(r,x)end end
        if s and s:FindFirstChild("Trees")then table.insert(r,s.Trees)end
    elseif s then for _,name in ipairs({"Bushes","Foliage"})do local x=s:FindFirstChild(name);if x then table.insert(r,x)end end end
    return r
end
local function restoreParts(kind)
    for p,n in pairs(saved[kind])do if p.Parent and p.LocalTransparencyModifier==1 then p.LocalTransparencyModifier=n end end;table.clear(saved[kind])
end
local function scanPart(p,kind)
    if not p:IsA("BasePart")then return end
    local n=string.lower(p.Name);if kind=="Leaves"and not string.find(n,"leaf",1,true)and not string.find(n,"leaves",1,true)then return end
    for _,root in ipairs(sceneRoots(kind))do if p:IsDescendantOf(root)then
        if saved[kind][p]==nil then saved[kind][p]=p.LocalTransparencyModifier end;p.LocalTransparencyModifier=1;return
    end end
end
local function setScene(kind,on)
    modes[kind]=on==true
    if kind=="Leaves"or kind=="Bushes"then
        if not on then restoreParts(kind);return end
        task.spawn(function()for _,root in ipairs(sceneRoots(kind))do local i=0;for _,p in ipairs(root:GetDescendants())do
            if stopped or not modes[kind]then return end;scanPart(p,kind);i=i+1;if i%200==0 then task.wait()end
        end end end)
    end
end
C(workspace.DescendantAdded,function(p)for _,k in ipairs({"Leaves","Bushes"})do if modes[k]then scanPart(p,k)end end end)
local function restoreZoom()
    if camera and camera.Parent and camera.FieldOfView==lastFov then camera.FieldOfView=oldFov end;camera,oldFov,lastFov=nil,nil,nil
end
function E.SceneRender()
    if E.LightUpdate then E.LightUpdate() end
    local cam=workspace.CurrentCamera
    if not modes.Zoom or not cam then restoreZoom();return end
    if camera~=cam then restoreZoom();camera=cam;oldFov=cam.FieldOfView end
    if lastFov and math.abs(cam.FieldOfView-lastFov)>.01 then oldFov=cam.FieldOfView end
    cam.FieldOfView=fov;lastFov=cam.FieldOfView
end
local function lightSet(property,value,active)
    local s=saved.Light[property]
    if active then
        if not s then s={Original=Lighting[property]};saved.Light[property]=s end
        Lighting[property]=value;s.Last=Lighting[property]
    elseif s then if Lighting[property]==s.Last then Lighting[property]=s.Original end;saved.Light[property]=nil end
end
function E.Update()
    lootElapsed=lootElapsed+.15
    if lootElapsed>=.75 then
        lootElapsed=0;lootUpdate()
        if refreshPicker and D.UI.Open and D.UI.Active=="Loot"then refreshPicker()end
    end
    E.LightUpdate()
end
function E.LightUpdate()
    lightSet("ClockTime",clock,modes.Time)
    for k,v in pairs({Brightness=2,Ambient=Color3.new(1,1,1),OutdoorAmbient=Color3.new(1,1,1),GlobalShadows=false,ExposureCompensation=0})do lightSet(k,v,modes.Bright)end
    lightSet("FogStart",1000000,modes.NoFog);lightSet("FogEnd",1000000,modes.NoFog)
    if modes.NoFog then
        for _,x in ipairs(Lighting:GetDescendants())do if x:IsA("Atmosphere")then
            local s=fogSaved[x];if not s then s={Density=x.Density,Haze=x.Haze};fogSaved[x]=s end
            x.Density=0;x.Haze=0
        end end
    else
        for x,s in pairs(fogSaved)do if x.Parent then if x.Density==0 then x.Density=s.Density end;if x.Haze==0 then x.Haze=s.Haze end end;fogSaved[x]=nil end
    end
end
function E.Inspect()
    local count=0;for _ in pairs(lootMarks)do count=count+1 end
    local originals={};for k,s in pairs(saved.Light)do originals[k]=s.Original end
    return {DistanceUnit="m",StudsPerMeter=D.Units(),TextSize=E.TextSize,BoxStyle=E.BoxStyle,Fill=E.Fill,HP=E.HP,Loot=lootOn,LootCount=count,Clock=Lighting.ClockTime,TimeLock=modes.Time,Fullbright=modes.Bright,NoFog=modes.NoFog,LightingOriginal=originals}
end
function E.Action(action,value)
    if action=="Units"then local n=tonumber(value);if n and n==n and math.abs(n)<math.huge then D.UI.Controls["extra:Units:Studs per meter"].Set(n)end
    elseif action=="TextSize"then E.TextSize=math.clamp(tonumber(value)or 14,10,30)
    elseif action=="BoxStyle"then E.BoxStyle=math.clamp(math.floor(tonumber(value)or 0),0,2)
    elseif action=="Fill"then E.Fill=value==true
    elseif action=="HP"then E.HP=value==true
    elseif action=="Loot"then lootOn=value==true;lootUpdate()
    elseif action=="LootRadius"then lootRadius=math.clamp(tonumber(value)or 75,5,5000)
    elseif action=="Clock"then clock=math.clamp(tonumber(value)or 12,0,24)
    elseif action=="FOV"then fov=math.clamp(tonumber(value)or 40,15,100)
    elseif modes[action]~=nil then setScene(action,value)
    else return false end
    return true
end
page,groupName,column="Config","Units",1
D.UI.Number(page,groupName,"Studs per meter",D.Units(),1,20,.01,D.SetUnits,column,"extra:Units:Studs per meter")
page,groupName,column="Visuals","Character appearance",1
 D.UI.Toggle("Visuals","Tracers","Lines from crosshair",false,function(v)E.Tracers=v end,2,"Tracers")
 D.UI.Toggle("Visuals","Tracers","Nearest by distance",false,function(v)E.TracerMode=v and "Nearest"or "Crosshair"end,2,"TracerNearest")
 D.UI.Color("Visuals","Tracers","Line color #RRGGBB","#B464FF",function(v)E.TracerColor=v end,2,"TracerTint")
numberRow("Character text size",14,10,30,function(n)E.Action("TextSize",n)end)
page,groupName,column="Aimbot","Selection FOV",3
row("Shared FOV circle: OFF",function(b)circleOn=not circleOn;b.Text="Reference FOV circle: "..(circleOn and "ON"or "OFF")end)
numberRow("Shared FOV radius (px)",100,20,600,function(n)circleRadius=n end)
D.UI.Color("Aimbot","Selection FOV","FOV color #RRGGBB","#FFFFFF",function(c)E.FOVColor=c end,3,"FOVTint")
page,groupName,column="Visuals","Character appearance",1
numberRow("Label X offset (px)",0,-500,500,function(n)E.TextX=n end)
numberRow("Label Y offset (px)",0,-500,500,function(n)E.TextY=n end)
numberRow("Fill transparency",.7,0,1,function(n)E.FillAlpha=n end)
numberRow("Outline transparency",0,0,1,function(n)E.OutlineAlpha=n end)
D.UI.Number(page,groupName,"Frame thickness (px)",2,1,5,1,function(n)E.Thickness=n end,1,"FrameThickness")
D.UI.Toggle(page,groupName,"Highlight selected player",true,function(v)E.Hover=v end,1,"HoverEnabled")
D.UI.Color(page,groupName,"Highlight color","#FFC441",function(c)E.Gold=c end,1,"HoverColor")
row("Frame: OFF",function(b)E.BoxStyle=(E.BoxStyle+1)%3;b.Text="Frame: "..({"OFF","Box","Corners"})[E.BoxStyle+1]end)
row("Character fill: ON",function(b)E.Fill=not E.Fill;b.Text="Character fill: "..(E.Fill and "ON"or "OFF")end)
row("HP if available: OFF",function(b)E.HP=not E.HP;b.Text="HP if available: "..(E.HP and "ON"or "OFF")end)
E.Sections.Loot=y
page,groupName,column="Loot","General",1
row("Loot ESP: OFF",function(b)lootOn=not lootOn;b.Text="Loot ESP: "..(lootOn and "ON"or "OFF");lootUpdate()end)
numberRow("Loot radius (m)",75,5,5000,function(n)lootRadius=n end)
D.UI.Note("Loot","General","One shared search radius for weapons, ammunition, gear, supplies and containers. Category filters only select types; they do not impose another radius.",1)
numberRow("Loot text size",14,10,30,function(n)lootText=n end)
numberRow("Loot text X (px)",0,-500,500,function(n)lootX=n end)
numberRow("Loot text Y (px)",0,-500,500,function(n)lootY=n end)
numberRow("Maximum loot labels",300,25,2000,function(n)lootLimit=math.floor(n)end)
numberRow("Minimum quantity",1,1,1000,function(n)minQuantity=n end)
textRow("Include name or Item #ID",function(s)search=s end)
textRow("Exclude name or Item #ID",function(s)exclude=s end)
for i,cat in ipairs(categories)do local key=cat
    page,groupName,column="Loot",cat,i%2+2
    row(key..": ON",function(b)filters[key]=not filters[key];b.Text=key..": "..(filters[key]and "ON"or "OFF")end)
    row(key.." color",function(b)colors[key]=colors[key]%#D.Palette+1;b.Text=key..": "..D.Palette[colors[key]].Name end)
end
page,groupName,column="Loot","Specific items",1
selectionButton=row("Selected items only: OFF",function(b)onlySelected=not onlySelected;b.Text="Selected items only: "..(onlySelected and "ON"or "OFF");lootUpdate()end)
refreshPicker=D.UI.Multi("Loot","Specific items",names,selectedNames,1,function()
    onlySelected=true;selectionButton.Text="Selected items only: ON";lootUpdate()
end)
E.Sections.World=y
page,groupName,column="World","Environment",1
for _,kind in ipairs({"Leaves","Bushes","Zoom","Time","Bright","NoFog"})do local k=kind
    local label=({Leaves="Hide leaves",Bushes="Hide bushes",Zoom="Zoom",Time="Lock time",Bright="Fullbright",NoFog="NoFog"})[k]
    row(label..": OFF",function(b)setScene(k,not modes[k]);b.Text=label..": "..(modes[k]and "ON"or "OFF")end)
end
numberRow("Zoom FOV",40,15,100,function(n)fov=n end)
numberRow("Time of day (0-24)",12,0,24,function(n)clock=n end)

function E.Cleanup()
    stopped=true;for _,k in ipairs({"Leaves","Bushes"})do modes[k]=false;restoreParts(k)end;restoreZoom()
    modes.NoFog=false;for x,s in pairs(fogSaved)do if x.Parent then if x.Density==0 then x.Density=s.Density end;if x.Haze==0 then x.Haze=s.Haze end end end;table.clear(fogSaved)
    for k,s in pairs(saved.Light)do if Lighting[k]==s.Last then Lighting[k]=s.Original end end
    for x in pairs(lootMarks)do eraseLoot(x)end
    overlay:Destroy()
end
function E.Export()
    return {Tracers=E.Tracers,TracerMode=E.TracerMode,TextSize=E.TextSize,BoxStyle=E.BoxStyle,Fill=E.Fill,FillAlpha=E.FillAlpha,OutlineAlpha=E.OutlineAlpha,HP=E.HP,TextX=E.TextX or 0,TextY=E.TextY or 0,
        Modes=modes,FOV=fov,Clock=clock,Loot=lootOn,LootRadius=lootRadius,LootText=lootText,LootLimit=lootLimit,Search=search,Exclude=exclude,MinimumQuantity=minQuantity,
        Filters=filters,Colors=colors,Selected=selectedNames,OnlySelected=onlySelected,Circle=circleOn,CircleRadius=circleRadius,LootX=lootX,LootY=lootY}
end
function E.Import(data)
    if type(data)~="table"then return end
    local function number(key,low,high,old)local n=data[key];return type(n)=="number"and n==n and math.abs(n)<math.huge and math.clamp(n,low,high)or old end
    E.TextSize=number("TextSize",10,30,E.TextSize);E.BoxStyle=math.floor(number("BoxStyle",0,2,E.BoxStyle))
    E.FillAlpha=number("FillAlpha",0,1,E.FillAlpha);E.OutlineAlpha=number("OutlineAlpha",0,1,E.OutlineAlpha)
    E.TextX=number("TextX",-500,500,0);E.TextY=number("TextY",-500,500,0)
    if type(data.Tracers)=="boolean"then E.Tracers=data.Tracers end
    if data.TracerMode=="Crosshair"or data.TracerMode=="Nearest"then E.TracerMode=data.TracerMode end
    if type(data.Fill)=="boolean"then E.Fill=data.Fill end;if type(data.HP)=="boolean"then E.HP=data.HP end
    if type(data.Loot)=="boolean"then lootOn=data.Loot end
    if type(data.OnlySelected)=="boolean"then onlySelected=data.OnlySelected end
    lootRadius=number("LootRadius",5,5000,lootRadius);lootText=number("LootText",10,30,lootText);lootLimit=math.floor(number("LootLimit",25,2000,lootLimit))
    lootX=number("LootX",-500,500,0);lootY=number("LootY",-500,500,0);minQuantity=number("MinimumQuantity",1,1000,minQuantity)
    fov=number("FOV",15,100,fov);clock=number("Clock",0,24,clock);circleRadius=number("CircleRadius",20,600,circleRadius)
    if type(data.Circle)=="boolean"then circleOn=data.Circle end
    if type(data.Search)=="string"then search=string.sub(data.Search,1,200)end;if type(data.Exclude)=="string"then exclude=string.sub(data.Exclude,1,200)end
    for _,key in ipairs(categories)do
        if type(data.Filters)=="table"and type(data.Filters[key])=="boolean"then filters[key]=data.Filters[key]end
        if type(data.Colors)=="table"and type(data.Colors[key])=="number"then colors[key]=math.clamp(math.floor(data.Colors[key]),1,#D.Palette)end
    end
    if type(data.Selected)=="table"then table.clear(selectedNames);for key,v in pairs(data.Selected)do if type(key)=="string"and v==true then selectedNames[key]=true end end end
    if type(data.Modes)=="table"then for k in pairs(modes)do if type(data.Modes[k])=="boolean"then setScene(k,data.Modes[k])end end end
    for _,row in ipairs(rowRecords)do
        local base=row.Base:match("^(.-):")or row.Base
        local values={Frame=({"OFF","Box","Corners"})[E.BoxStyle+1],["Character fill"]=E.Fill and "ON"or "OFF",["HP if available"]=E.HP and "ON"or "OFF",
            ["Loot ESP"]=lootOn and "ON"or "OFF",["Selected items only"]=onlySelected and "ON"or "OFF",["Shared FOV circle"]=circleOn and "ON"or "OFF"}
        for _,cat in ipairs(categories)do values[cat]=filters[cat]and "ON"or "OFF"end
        for k,label in pairs({Leaves="Hide leaves",Bushes="Hide bushes",Zoom="Zoom",Time="Lock time",Bright="Fullbright",NoFog="NoFog"})do values[label]=modes[k]and "ON"or "OFF"end
        if values[base]then row.Button.Text=base..": "..values[base]end
    end
end
return E
end

end)()({Gui=gui,Make=make,Connect=connect,UI=U,Color=function()return playerTint or palette[state.Color].Color end,Units=function()return CONFIG.StudsPerMeter end,Palette=palette,SetUnits=function(n)CONFIG.StudsPerMeter=n end})
local itemData=(function()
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

end)()()
F=(function()
-- Camera assistance and read-only scene overlays. No shot/remote interception.
return function(D)
local M,C,U=D.Make,D.Connect,D.UI
local P=game:GetService("Players");local I=game:GetService("UserInputService")
local me=P.LocalPlayer
-- Measured in build 355: Default ignores the AntiClipGroup character meshes.
local RAY_PROFILE={Group="BulletGroup",BodyGroup="AntiClipGroup",Ready=false,Reason="Ray collision profile unavailable"}
do
    local ok,valid=pcall(function()
        local physics=game:GetService("PhysicsService")
        return physics:CollisionGroupsAreCollidable(RAY_PROFILE.Group,RAY_PROFILE.BodyGroup)
            and physics:CollisionGroupsAreCollidable(RAY_PROFILE.Group,"Default")
    end)
    RAY_PROFILE.Ready=ok and valid==true
end
local function rayParams()
    if not RAY_PROFILE.Ready then return nil end
    local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude
    params.CollisionGroup=RAY_PROFILE.Group
    return params
end
local F={Aim=false,Trigger=false,MouseAim=type(mousemoverel)=="function",InputGain=1,LeadPoint=false,Skeleton=false,Info=false,Visibility=true,Cars=false,AutoPrediction=true,Scanner=false,ScannerX=20,ScannerY=300,ScannerRange=500,
    Smooth=8,VelocityResponse=8,PredictionEnabled=true,PredictionMinimum=20,LeadMs=0,BulletSpeed=0,Drop=0,Reaction=120,TriggerDelay=160,
    Range=250,Minimum=0,InfoFOV=180,TextSize=14,TextX=0,TextY=0,TargetPart="Head",TriggerMode="Crosshair",TriggerFOV=35,SyncTolerance=4,
    InfoScale=1,InfoX=24,InfoY=120,WeaponChams=false,WeaponAlpha=0,WeaponMaterial=false,WeaponColor=2,CarRange=500}
local samples,lines,cars,weaponSaved={},{},{},{}
local stopped=false;local selected,selectedAt,lastShot=nil,0,-math.huge
local published={Visible=nil,Target=false,Reason="No target"}
local rayCount,selectionCount=0,0
local automatic={Name="No weapon",Speed=0,Gravity=0,Valid=false,Ammo=nil,Reserve=nil,Reason="No weapon reference"}
local autoText,aimStatus,triggerStatus
local weaponTint
local aimRotation,lastAimPoint
local mouseRemainder=Vector2.zero
local ballisticHelper
local activeDefinition
local staffOn=false;local manualStaff={}
local playerList
local owners,localBody,localCollider,playerPositions={},nil,nil,{}
local selfReference=M("ObjectValue",D.Gui,{Name="LocalBody"})
function F.RememberSelf(model)
    if typeof(model)=="Instance"and model:IsA("Model")and model.Parent==workspace and model:FindFirstChild("HumanoidRootPart")then localBody=model;selfReference.Value=model end
end
F.RememberSelf(D.CarrySelf)
task.spawn(function()
    local root=game.ReplicatedStorage:FindFirstChild("CustomCharacter");local module=root and root:FindFirstChild("PlayerList")
    if module then local ok,t=pcall(require,module);if ok and type(t)=="table"and type(t.GetCharacterFromPlayer)=="function"then playerList=t end end
end)
function F.RefreshIdentity()
    if not playerList then return end
    local previousCollider=localCollider
    local colliders={};localCollider=nil;table.clear(playerPositions)
    if playerList then for _,p in ipairs(P:GetPlayers())do
        local ok,entity=pcall(playerList.GetCharacterFromPlayer,playerList,p)
        local part=ok and typeof(entity)=="Instance"and (entity:FindFirstChild("ServerCollider")or entity:FindFirstChild("TouchPart"))
        if not part and p==me and workspace.CurrentCamera then part=workspace.CurrentCamera:FindFirstChild("ReplicationPart_"..tostring(me.UserId))end
        if part and part:IsA("BasePart")then table.insert(colliders,{Player=p,Part=part});playerPositions[p]=part.Position;if p==me then localCollider=part end end
    end end
    local resolved={}
    if localBody and not localBody.Parent then localBody=nil end
    if localCollider and previousCollider and previousCollider~=localCollider then localBody=nil end
    if localBody and localCollider then local r=localBody:FindFirstChild("HumanoidRootPart");if not r or (r.Position-localCollider.Position).Magnitude>8 then localBody=nil end end
    -- This build renders separate, anonymous models. Match only a nearby unique collider.
    for _,model in ipairs(workspace:GetChildren())do
        local r=model:IsA("Model")and model:FindFirstChild("HumanoidRootPart")
        if r and r:IsA("BasePart")and model:FindFirstChildOfClass("AnimationController")then
            local best,nextBest,candidate=math.huge,math.huge,nil
            for _,entry in ipairs(colliders)do local delta=r.Position-entry.Part.Position
                if Vector2.new(delta.X,delta.Z).Magnitude<=2.5 and math.abs(delta.Y)<=5 then
                    local d=delta.Magnitude;if d<best then nextBest=best;best=d;candidate=entry.Player else nextBest=math.min(nextBest,d)end
                end
            end
            if candidate and nextBest-best>.75 then resolved[model]=candidate;if candidate==me then localBody=model end end
        end
    end
    owners=resolved
    if localBody and resolved[localBody]and resolved[localBody]~=me then localBody=nil end
    selfReference.Value=localBody
end
function F.IsSelf(c)return c==me.Character or c==localBody or owners[c]==me end
task.spawn(function()
    local system=game:GetService("ReplicatedStorage"):FindFirstChild("GunSystem")
    local library=system and system:FindFirstChild("GunLibrary");local module=library and library:FindFirstChild("BulletModule")
    if module then local ok,v=pcall(require,module);if ok and type(v)=="table"then ballisticHelper=v end end
end)
local function value(x)
    if x and (x:IsA("NumberValue")or x:IsA("IntValue")or x:IsA("BoolValue")or x:IsA("StringValue"))then return x.Value end
end
local function weaponProfile()
    local selectedRef=me:FindFirstChild("CurrentSelectedObject")
    local inventory=selectedRef and selectedRef:IsA("ObjectValue")and selectedRef.Value
    local definition=inventory
    for _=1,4 do if definition and definition:IsA("ObjectValue")then definition=definition.Value else break end end
    local stats=definition and definition:FindFirstChild("Stats")
    activeDefinition=definition
    local bullet=stats and stats:FindFirstChild("BulletSettings")
    local speed=value(bullet and bullet:FindFirstChild("BulletSpeed"))
    local melee=value(stats and stats:FindFirstChild("Melee"))
    local gravity=value(bullet and bullet:FindFirstChild("BulletGravity"))
    local acceleration=0;local helperValid=false
    if ballisticHelper and definition then
        local okSpeed,s=pcall(ballisticHelper.GetBulletSpeed,ballisticHelper,definition)
        local okGravity,g=pcall(ballisticHelper.GetBulletGravity,ballisticHelper,definition)
        if okSpeed and okGravity and type(s)=="number"and s>0 and s<1000000 and type(g)=="number"and g==g and math.abs(g)<100000 then
            speed=s;acceleration=g;helperValid=true
        end
    end
    automatic={Name=tostring(value(definition and definition:FindFirstChild("DisplayName"))or (definition and definition.Name)or "No weapon"),
        Speed=melee==true and 0 or (type(speed)=="number"and speed or 0),Gravity=acceleration,
        Valid=helperValid and melee~=true,Ammo=value(inventory and inventory:FindFirstChild("BulletsInMagazine")),
        Reserve=value(inventory and inventory:FindFirstChild("BulletsInReserve")),Reloading=inventory and inventory:GetAttribute("Reloading")==true,
        Reason=melee==true and "Melee: ballistic prediction disabled"or helperValid and "Game ballistic helper / active GunData"or "Waiting for verified ballistic profile"}
    if autoText then autoText.Text=string.format("Auto weapon: %s\nSpeed: %.0f studs/s | ammo %s\n%s",automatic.Name,automatic.Speed,tostring(automatic.Ammo or "n/a"),automatic.Reason)end
end
local cachedTarget,cachedNearby,cachedTrigger,selectionElapsed,carElapsed=nil,nil,nil,0,0
local cachedVisibility
local layer=M("Frame",D.Gui,{Name="TargetingLayer",Size=UDim2.fromScale(1,1),BackgroundTransparency=1,Active=false,ZIndex=2})
local function label(text,x,y,w,h)
    return M("TextLabel",layer,{Text=text,Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h),BackgroundTransparency=1,
        Font=Enum.Font.Arial,TextSize=14,TextColor3=Color3.new(1,1,1),TextStrokeTransparency=1,TextXAlignment=Enum.TextXAlignment.Left,TextWrapped=true})
end
local visibleText=label("",0,0,200,24)
local automationText=label("",20,80,440,42);automationText.Font=Enum.Font.Code;automationText.TextSize=12;automationText.Visible=false
local scanText=label("",20,300,400,200);scanText.Visible=false;scanText.RichText=true;scanText.Font=Enum.Font.Code;scanText.TextYAlignment=Enum.TextYAlignment.Top
scanText.BackgroundTransparency=.15;scanText.BackgroundColor3=Color3.fromRGB(10,9,15)
local rarityFilters={};for _,r in ipairs({"Unique","Exclusive","Mythic","Legendary","Epic","Rare","Uncommon","Common","Crafted","Freebie","Unknown"})do rarityFilters[r]=true end
local scannerElapsed=0
local function escape(s)return tostring(s):gsub("&","&amp;"):gsub("<","&lt;"):gsub(">","&gt;")end
local function updateScanner()
    scanText.Visible=F.Scanner;if not F.Scanner then return end
    local cam=workspace.CurrentCamera;if not cam then return end
    local rows={"ITEM SCANNER / replicated equipment"};local near={}
    for p,pos in pairs(playerPositions)do if p~=me then local d=(pos-cam.CFrame.Position).Magnitude/D.Units();if d<=F.ScannerRange then table.insert(near,{Player=p,Distance=d})end end end
    table.sort(near,function(a,b)return a.Distance<b.Distance end)
    for _,entry in ipairs(near)do local names={}
        for _,item in ipairs(D.Items.Read(entry.Player))do if rarityFilters[item.Rarity]~=false then
            table.insert(names,"["..item.Rarity.."] "..item.Name)
        end end
        if #names>0 then table.insert(rows,"@"..entry.Player.Name..string.format(" (%.0f m)",entry.Distance))
            for _,name in ipairs(names)do table.insert(rows,"  "..name);if #rows>=22 then break end end
        end
        if #rows>=22 then break end
    end
    if #rows==1 then table.insert(rows,"No matching replicated items in range")end
    for i,v in ipairs(rows)do rows[i]=escape(v)end
    scanText.Text=table.concat(rows,"\n");scanText.Position=UDim2.fromOffset(F.ScannerX,F.ScannerY);scanText.Size=UDim2.fromOffset(450,#rows*17+12);scanText.TextSize=F.TextSize
end
local card=M("Frame",layer,{ZIndex=5,BackgroundColor3=Color3.fromRGB(29,29,34),BorderSizePixel=1,BorderColor3=Color3.fromRGB(155,70,230),Size=UDim2.fromOffset(260,126),Visible=false})
local cardText=M("TextLabel",card,{Size=UDim2.new(1,-16,1,-12),Position=UDim2.fromOffset(8,6),BackgroundTransparency=1,TextWrapped=true,
    TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Top,Font=Enum.Font.Code,TextSize=13,TextColor3=Color3.new(1,1,1)})
local lead=M("Frame",layer,{Size=UDim2.fromOffset(8,8),AnchorPoint=Vector2.new(.5,.5),BackgroundColor3=Color3.fromRGB(245,210,70),BorderSizePixel=1,Visible=false})
local triggerCircle=M("Frame",layer,{BackgroundTransparency=1,AnchorPoint=Vector2.new(.5,.5),Visible=false})
M("UICorner",triggerCircle,{CornerRadius=UDim.new(1,0)});M("UIStroke",triggerCircle,{Color=Color3.fromRGB(245,180,60),Thickness=1})
local notifications={}
local feed=label("",20,40,450,100);feed.Font=Enum.Font.Code;feed.TextYAlignment=Enum.TextYAlignment.Top
feed.Visible=false;feed.BackgroundColor3=Color3.fromRGB(13,11,23);feed.BackgroundTransparency=.12;feed.BorderSizePixel=1;feed.BorderColor3=Color3.fromRGB(155,70,230)
local notificationOn=false;local notificationSources=0
local function notify(s)
    table.insert(notifications,{Time=os.clock(),Text=s});while #notifications>5 do table.remove(notifications,1)end
end
local function rig(c)
    if not c:IsA("Model")or c.Parent~=workspace then return nil end
    local h=c:FindFirstChild("Head");local r=c:FindFirstChild("HumanoidRootPart")
    if c:FindFirstChildOfClass("AnimationController")and h and h:IsA("BasePart")and r and r:IsA("BasePart")then return h,r end
end
local function visible(c,pos,origin)
    rayCount=rayCount+1
    local params=rayParams();if not params then return false end
    local exclude={workspace.CurrentCamera}
    if me.Character then table.insert(exclude,me.Character)end
    if localBody then table.insert(exclude,localBody)end
    if localCollider and localCollider.Parent then table.insert(exclude,localCollider.Parent)end
    params.FilterDescendantsInstances=exclude
    local hit=workspace:Raycast(origin,pos-origin,params)
    return hit==nil or hit.Instance:IsDescendantOf(c)
end
local function owner(c)
    if owners[c]then return owners[c]end
    local id=c:GetAttribute("UserId")or c:GetAttribute("OwnerUserId")
    if type(id)=="number"then return P:GetPlayerByUserId(id)end
    local v=c:FindFirstChild("Player")or c:FindFirstChild("Owner")
    if v and v:IsA("ObjectValue")and v.Value and v.Value:IsA("Player")then return v.Value end
end
-- Positive intercept root; returns nil when the configured projectile cannot catch the target.
function F.Intercept(relative,velocity,speed)
    if speed<=0 then return nil end
    local a=velocity:Dot(velocity)-speed*speed;local b=2*relative:Dot(velocity);local c=relative:Dot(relative)
    if math.abs(a)<1e-6 then if math.abs(b)<1e-6 then return nil end;local t=-c/b;return t>0 and t or nil end
    local disc=b*b-4*a*c;if disc<0 then return nil end
    local t1=(-b-math.sqrt(disc))/(2*a);local t2=(-b+math.sqrt(disc))/(2*a)
    if t1>0 and t2>0 then return math.min(t1,t2)end
    return t1>0 and t1 or (t2>0 and t2 or nil)
end
local function predict(c,pos,cam)
    if not F.PredictionEnabled or (pos-cam.CFrame.Position).Magnitude/D.Units()<F.PredictionMinimum then return nil end
    local v=samples[c]and samples[c].Velocity or Vector3.zero
    local flight=0
    local speed=F.AutoPrediction and automatic.Speed or F.BulletSpeed*D.Units()
    if F.AutoPrediction and not automatic.Valid then return nil end
    if speed>0 then local solved=F.Intercept(pos-cam.CFrame.Position,v,speed);if not solved then return nil end;flight=math.min(solved,2)end
    local time=math.min(flight+F.LeadMs/1000,2)
    local drop=.5*F.Drop*D.Units()*flight*flight
    if F.AutoPrediction then
        if not ballisticHelper or not activeDefinition then return nil end
        local ok,measured=pcall(ballisticHelper.GetBulletDrop,ballisticHelper,activeDefinition,speed*flight)
        if not ok or type(measured)~="number"or measured~=measured or math.abs(measured)>100000 then return nil end
        drop=measured
    end
    return pos+v*time+Vector3.yAxis*drop
end
local function choose(cam,radius,needVisible,maxRange)
    selectionCount=selectionCount+1
    local center=cam.ViewportSize*.5;local best,bestD
    for c in pairs(samples)do
        local h,r=rig(c)
        if h then
            local distance=(r.Position-cam.CFrame.Position).Magnitude/D.Units()
            local own=F.IsSelf(c)or owner(c)==me
            if not own and distance>=F.Minimum and distance<=(maxRange or F.Range)then
                local part=F.TargetPart=="Head"and h or c:FindFirstChild("UpperTorso")or r
                local p,onScreen=cam:WorldToViewportPoint(part.Position)
                if onScreen and p.Z>0 then
                    local delta=(Vector2.new(p.X,p.Y)-center).Magnitude
                    if delta<=radius and (not bestD or delta<bestD)then
                        local seen=visible(c,part.Position,cam.CFrame.Position)
                        if not needVisible or seen then best={Model=c,Part=part,Position=part.Position,Visible=seen,Distance=distance};bestD=delta end
                    end
                end
            end
        end
    end
    return best
end
local function validateAimTarget(cam,target,radius)
    if not target or not target.Model.Parent then return nil end
    local h,r=rig(target.Model)
    if not h or F.IsSelf(target.Model)or owner(target.Model)==me then return nil end
    local part=F.TargetPart=="Head"and h or target.Model:FindFirstChild("UpperTorso")or r
    local distance=(r.Position-cam.CFrame.Position).Magnitude/D.Units()
    if distance<F.Minimum or distance>F.Range or not F.InFOV(cam,part.Position,radius)or not visible(target.Model,part.Position,cam.CFrame.Position)then return nil end
    target.Part=part;target.Position=part.Position;target.Distance=distance;target.Visible=true
    return target
end
function F.InFOV(cam,position,radius)
    local p,on=cam:WorldToViewportPoint(position)
    return on and p.Z>0 and (Vector2.new(p.X,p.Y)-cam.ViewportSize*.5).Magnitude<=radius
end
local BODY_PARTS={"Head","UpperTorso","LowerTorso","LeftUpperArm","LeftLowerArm","LeftHand","RightUpperArm","RightLowerArm","RightHand","LeftUpperLeg","LeftLowerLeg","LeftFoot","RightUpperLeg","RightLowerLeg","RightFoot"}
function F.PartInFOV(cam,part,radius)
    local center=cam.ViewportSize*.5;local x0,y0,x1,y1=math.huge,math.huge,-math.huge,-math.huge
    local half=part.Size*.5
    for _,x in ipairs({-1,1})do for _,y in ipairs({-1,1})do for _,z in ipairs({-1,1})do
        local p=cam:WorldToViewportPoint(part.CFrame:PointToWorldSpace(Vector3.new(half.X*x,half.Y*y,half.Z*z)))
        if p.Z>0 then x0=math.min(x0,p.X);y0=math.min(y0,p.Y);x1=math.max(x1,p.X);y1=math.max(y1,p.Y)end
    end end end
    if x0==math.huge or x1<0 or y1<0 or x0>cam.ViewportSize.X or y0>cam.ViewportSize.Y then return false end
    return (Vector2.new(math.clamp(center.X,x0,x1),math.clamp(center.Y,y0,y1))-center).Magnitude<=radius
end
local function bodyInFOV(cam,radius)
    local best,bestScore
    for model in pairs(samples)do
        if rig(model)and not F.IsSelf(model)and owner(model)~=me then
            for _,name in ipairs(BODY_PARTS)do local part=model:FindFirstChild(name)
                if part and part:IsA("BasePart")then
                    local distance=(part.Position-cam.CFrame.Position).Magnitude/D.Units()
                    if distance>=F.Minimum and distance<=F.Range and F.PartInFOV(cam,part,radius)and visible(model,part.Position,cam.CFrame.Position)then
                        local p=cam:WorldToViewportPoint(part.Position);local score=(Vector2.new(p.X,p.Y)-cam.ViewportSize*.5).Magnitude
                        if not bestScore or score<bestScore then bestScore=score;best={Model=model,Part=part,Position=part.Position,Distance=distance,Visible=true}end
                    end
                end
            end
        end
    end
    return best
end
local function pauseReason()
    if not RAY_PROFILE.Ready then return RAY_PROFILE.Reason end
    if me:GetAttribute("Dead")==true then return "Character dead: paused"end
    if U.MenuActive()then return "Menu open: paused"end
    if not U.Focused then return "Game window inactive"end
    if U.FreeCursor then return "Free cursor: paused"end
    if I:GetFocusedTextBox()then return "Text input: paused"end
    if I.MouseBehavior==Enum.MouseBehavior.Default then return "Game cursor released: paused"end
end
local function activated(id)
    if pauseReason()then return false end
    return U.Bindings[id]==nil or U.Held(id)
end
local bonePairs={{"Head","UpperTorso"},{"UpperTorso","LowerTorso"},{"UpperTorso","LeftUpperArm"},{"LeftUpperArm","LeftLowerArm"},{"LeftLowerArm","LeftHand"},
    {"UpperTorso","RightUpperArm"},{"RightUpperArm","RightLowerArm"},{"RightLowerArm","RightHand"},{"LowerTorso","LeftUpperLeg"},{"LeftUpperLeg","LeftLowerLeg"},{"LeftLowerLeg","LeftFoot"},
    {"LowerTorso","RightUpperLeg"},{"RightUpperLeg","RightLowerLeg"},{"RightLowerLeg","RightFoot"}}
local function drawLine(f,a,b)
    local delta=b-a;f.Size=UDim2.fromOffset(delta.Magnitude,1);f.Position=UDim2.fromOffset((a.X+b.X)/2,(a.Y+b.Y)/2)
    f.Rotation=math.deg(math.atan2(delta.Y,delta.X));f.Visible=true
end
local function skeletons(cam)
    for c,segments in pairs(lines)do if not samples[c]or not F.Skeleton then for _,l in ipairs(segments)do l:Destroy()end;lines[c]=nil end end
    if not F.Skeleton then return end
    for c in pairs(samples)do
        local segments=lines[c]or {};lines[c]=segments
        for index,pair in ipairs(bonePairs)do
            local f=segments[index];if not f then f=M("Frame",layer,{AnchorPoint=Vector2.new(.5,.5),BorderSizePixel=0,BackgroundColor3=Color3.new(1,1,1),Visible=false});segments[index]=f end
            f.BackgroundColor3=c==U.HoverModel and U.HoverColor or Color3.new(1,1,1)
            local a,b=c:FindFirstChild(pair[1]),c:FindFirstChild(pair[2]);f.Visible=false
            if a and b and a:IsA("BasePart")and b:IsA("BasePart")then
                local p,ok=cam:WorldToViewportPoint(a.Position);local q,ok2=cam:WorldToViewportPoint(b.Position)
                if ok and ok2 and p.Z>0 and q.Z>0 then drawLine(f,Vector2.new(p.X,p.Y),Vector2.new(q.X,q.Y))end
            end
        end
    end
end
local portrait=M("ImageLabel",card,{Position=UDim2.new(1,-72,0,7),Size=UDim2.fromOffset(64,64),BackgroundTransparency=1,Visible=false})
local cardScale=M("UIScale",card,{Scale=1})
local cardRows={}
cardText.Visible=false
for i=1,12 do
    local row=cardText:Clone()
    row.Position=UDim2.fromOffset(10,6+(i-1)*18)
    row.Size=UDim2.new(1,i<=4 and -86 or -20,0,18)
    row.TextWrapped=false;row.TextTruncate=Enum.TextTruncate.AtEnd
    row.TextSize=i==1 and 17 or 15;row.Parent=card;cardRows[i]=row
end
local function info(target)
    card.Visible=F.Info and target~=nil and target.Model.Parent~=nil
    if not card.Visible then return end
    local p=owner(target.Model)
    local image=p and p.UserId>0 and ("rbxthumb://type=AvatarHeadShot&id="..p.UserId.."&w=150&h=150")or ""
    if portrait.Image~=image then portrait.Image=image end
    portrait.Visible=image~=""
    local count=0
    local function line(str,gold)
        if count>=#cardRows then return end
        count=count+1
        local row=cardRows[count];row.Text=str;row.Visible=true
        row.TextColor3=gold and Color3.fromRGB(224,196,112)or Color3.fromRGB(238,238,244)
    end
    line(p and p.Name or "Identity unavailable")
    if p then
        local gear={};local guns=0
        for _,entry in ipairs(D.Items.Read(p))do
            if entry.Source=="GunInventory"and guns<6 then
                line(string.format("%s [%s | %s]",entry.Name,tostring(entry.Ammo or "?"),tostring(entry.Reserve or "?")))
                guns=guns+1
            elseif entry.Source=="Equipment"then gear[entry.Slot]=entry.Name end
        end
        for _,slot in ipairs({"Hat","Vest","Backpack"})do
            if gear[slot]then line((slot=="Hat"and "Helmet"or slot)..": "..gear[slot],true)end
        end
        local active=D.Items.Equipped(p)
        if active then line("In hand: "..active.Name)end
    end
    line(string.format("%.0f m  |  %s",target.Distance,target.Visible and "VISIBLE"or "NOT VISIBLE"))
    for i=count+1,#cardRows do cardRows[i].Visible=false end
    local h=math.max(80,14+count*18)
    local size=D.Gui.AbsoluteSize
    local scale=math.min(F.InfoScale or 1,size.X/340,size.Y/h)
    cardScale.Scale=scale;card.Size=UDim2.fromOffset(340,h)
    local inset=game:GetService("GuiService"):GetGuiInset()
    card.Position=UDim2.fromOffset(inset.X+math.clamp(F.InfoX,0,math.max(0,size.X-340*scale)),inset.Y+math.clamp(F.InfoY,0,math.max(0,size.Y-h*scale)))
end
function F.VisualLabel(model,dist)
    local p=owner(model)
    if not p then return "[ "..dist.." ]" end
    local item=D.Items.Equipped(p)
    return (item and (item.Name.."\n")or "").."[ "..p.Name.." ]\n[ "..dist.." ]"
end
local function weaponChams()end -- Legacy settings migrate to chams.luau.
local carsOn=false
local function updateCars()
    if not F.Cars then for m,b in pairs(cars)do b:Destroy();cars[m]=nil end;return end
    -- VehicleSeat is a positive signal; scenery meshes called 'Car' are not treated as driveable cars.
    local seen={}
    for _,x in ipairs(game:GetService("CollectionService"):GetTagged("VEHICLES"))do if x:IsDescendantOf(workspace)and x:IsA("Model")then seen[x]=true end end
    local entities=workspace:FindFirstChild("game_assets");entities=entities and entities:FindFirstChild("Entities")
    if entities then for _,m in ipairs(entities:GetChildren())do if m:IsA("Model")and m:FindFirstChildWhichIsA("VehicleSeat",true)then seen[m]=true end end end
    for m,b in pairs(cars)do if not seen[m]then b:Destroy();cars[m]=nil end end
    local cam=workspace.CurrentCamera
    for m in pairs(seen)do local p=m.PrimaryPart or m:FindFirstChildWhichIsA("BasePart",true);if p and cam then
        local b=cars[m];if not b then b=M("BillboardGui",D.Gui,{Name="CarESP",AlwaysOnTop=true,Size=UDim2.fromOffset(240,40)});M("TextLabel",b,{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,Font=Enum.Font.Arial,TextStrokeTransparency=1,TextSize=F.TextSize,TextColor3=Color3.fromRGB(110,220,255)});cars[m]=b end
        local distance=(p.Position-cam.CFrame.Position).Magnitude/D.Units()
        b.Enabled=distance<=F.CarRange;b.Adornee=p;b.TextLabel.TextSize=F.TextSize
        b.TextLabel.Text=string.format("%s | %.0f m",tostring(m:GetAttribute("DisplayName")or m.Name),distance)
    end end
end
function F.Update(dt)
    weaponProfile()
    card.BorderColor3=U.Accent or card.BorderColor3;feed.BorderColor3=U.Accent or feed.BorderColor3
    scannerElapsed=scannerElapsed+(dt or .15);if scannerElapsed>=.75 then scannerElapsed=0;updateScanner()end
    carElapsed=carElapsed+(dt or .15)
    if not (F.Aim or F.Trigger or F.LeadPoint or F.Skeleton or F.Info or F.Visibility)then
        table.clear(samples);cachedTarget=nil;cachedNearby=nil;weaponChams()
        if carElapsed>=.75 then carElapsed=0;updateCars()end
        return
    end
    local now=os.clock();local active={}
    for _,c in ipairs(workspace:GetChildren())do local h,r=rig(c);if h and not F.IsSelf(c)then
        active[c]=true;local old=samples[c]
        if old then local elapsed=now-old.Time;if elapsed>.001 then local raw=(r.Position-old.Position)/elapsed
            if raw.Magnitude<500 then old.Velocity=old.Velocity:Lerp(raw,1-math.exp(-F.VelocityResponse*elapsed))else old.Velocity=Vector3.zero end
            old.Position=r.Position;old.Time=now
        end else samples[c]={Position=r.Position,Time=now,Velocity=Vector3.zero}end
    end end
    for c in pairs(samples)do if not active[c]then samples[c]=nil end end
    weaponChams();if carElapsed>=.75 then carElapsed=0;updateCars()end
end
local pressed=false
local releaseAt=0
local shotsSent,inputError=0,nil
local function release()
    if pressed and type(mouse1release)=="function"then pcall(mouse1release)end;pressed=false
end
-- Select the body actually intersected by the crosshair, independently of head proximity.
function F.ModelFromHit(part)
    local model=part
    while model and model~=workspace do
        if rig(model)then
            if not F.IsSelf(model)and owner(model)~=me then return model end
            return nil
        end
        model=model.Parent
    end
end
local function crosshairTarget(cam)
    local params=rayParams();if not params then return nil end
    local exclude={cam};if me.Character then table.insert(exclude,me.Character)end
    if localBody then table.insert(exclude,localBody)end
    if localCollider and localCollider.Parent then table.insert(exclude,localCollider.Parent)end
    params.FilterDescendantsInstances=exclude
    rayCount=rayCount+1
    local hit=workspace:Raycast(cam.CFrame.Position,cam.CFrame.LookVector*F.Range*D.Units(),params)
    if not hit then return nil end
    local model=F.ModelFromHit(hit.Instance)
    if not model then return nil,hit end
    local distance=hit.Distance/D.Units()
    if distance<F.Minimum or distance>F.Range then return nil,hit end
    return {Model=model,Part=hit.Instance,Position=hit.Position,Distance=distance,Visible=true},hit
end
local focusParams=RaycastParams.new()
focusParams.FilterType=Enum.RaycastFilterType.Exclude
function F.VisualFocus(cam,meters)
    if not cam then return nil end
    local skip={cam}
    if me.Character then table.insert(skip,me.Character)end
    if localBody then table.insert(skip,localBody)end
    if localCollider and localCollider.Parent then table.insert(skip,localCollider.Parent)end
    focusParams.FilterDescendantsInstances=skip
    local hit=workspace:Raycast(cam.CFrame.Position,cam.CFrame.LookVector*math.min(15000,meters*D.Units()),focusParams)
    if hit then return F.ModelFromHit(hit.Instance)end
end
local lastVisual,visualSeen,visualTime
function F.Render(dt,selected,highlight,followingLine)
    local cam=workspace.CurrentCamera;if not cam then release();return end
    local held=F.Aim and activated("AimHold")
    if not held then mouseRemainder=Vector2.zero end
    -- Start from the game's current camera each frame; a cached rotation cancels player input.
    aimRotation=nil
    local inset=game:GetService("GuiService"):GetGuiInset();layer.Position=UDim2.fromOffset(-inset.X,-inset.Y)
    local center=cam.ViewportSize*.5;local shared=D.CircleRadius()
    selectionElapsed=selectionElapsed+dt
    if selectionElapsed>=.075 then
        selectionElapsed=0
        cachedTarget=(F.Aim or F.TriggerMode=="Aim"and F.Trigger or F.LeadPoint)and (validateAimTarget(cam,cachedTarget,shared)or choose(cam,shared,true))or nil
        cachedNearby=not followingLine and (F.Info or F.Visibility)and choose(cam,F.InfoFOV,false)or nil
        cachedVisibility=not followingLine and F.Visibility and choose(cam,cam.ViewportSize.Magnitude,false,D.VisibilityRange and D.VisibilityRange()or F.Range)or nil
        cachedTrigger=F.Trigger and F.TriggerMode=="FOV"and activated("TriggerHold")and bodyInFOV(cam,F.TriggerFOV)or nil
    end
    local target=validateAimTarget(cam,cachedTarget,shared);local nearby=cachedNearby
    if nearby and (not nearby.Model.Parent or not nearby.Part:IsDescendantOf(nearby.Model))then nearby=nil end
    if followingLine then
        nearby=selected
        if selected and (F.Info or F.Visibility)then
            local now=os.clock()
            if not visualTime or lastVisual~=selected.Model or now-visualTime>=.075 then
                visualSeen=visible(selected.Model,selected.Part.Position,cam.CFrame.Position)
                lastVisual=selected.Model;visualTime=now
            end
            selected.Visible=visualSeen
        else lastVisual=nil end
    else lastVisual=nil end
    U.HoverModel=nil
    if highlight then
        if followingLine or F.Info then U.HoverModel=nearby and nearby.Model
        else U.HoverModel=F.VisualFocus(cam,D.VisibilityRange())end
    end
    if not target then cachedTarget=nil end
    local visibilityTarget=cachedVisibility
    if followingLine or (F.Info and nearby)then visibilityTarget=nearby end
    if visibilityTarget and (not visibilityTarget.Model.Parent or not visibilityTarget.Part.Parent)then visibilityTarget=nil end
    visibleText.Visible=F.Visibility
    visibleText.Text=not visibilityTarget and "NO TARGET"or visibilityTarget.Visible and "VISIBLE"or "NOT VISIBLE"
    visibleText.TextColor3=not visibilityTarget and Color3.fromRGB(170,170,180)or visibilityTarget.Visible and Color3.fromRGB(80,235,115)or Color3.fromRGB(245,70,70)
    visibleText.Position=UDim2.fromOffset(center.X-100+F.TextX,center.Y+45+F.TextY);visibleText.TextSize=F.TextSize
    local ballistic=target and predict(target.Model,target.Position,cam)
    -- An obstructed lead point must not suppress a currently visible body.
    if ballistic and not visible(target.Model,ballistic,cam.CFrame.Position)then ballistic=nil end
    local predicted=ballistic or (target and target.Position)
    lead.Visible=F.LeadPoint and ballistic~=nil
    local targetModel=target and target.Model
    if targetModel~=selected then selected=targetModel;selectedAt=os.clock()end
    published={Target=targetModel~=nil,TargetModel=targetModel and targetModel.Name,Visible=target and target.Visible,
        NearbyVisible=nearby and nearby.Visible,NearbyModel=nearby and nearby.Model.Name,
        Reason=target and "Visible target in FOV"or "No visible target in FOV",PredictionConfigured=F.AutoPrediction and automatic.Valid or F.LeadMs>0 or F.BulletSpeed>0,NotificationSources=notificationSources}
    local reason=not F.Aim and "Aim OFF"or pauseReason()or not held and "Hold the assigned aim bind"or not target and "No visible body in FOV"or "Reaction delay"
    if held and target and predicted and os.clock()-selectedAt>=F.Reaction/1000 then
        -- Current-position visibility was checked above; the lead path is checked separately.
        if target.Visible then
            local alpha=1-math.exp(-F.Smooth*dt)
            local inputOK,inputProblem=true,nil
            if F.MouseAim then
                local screen=cam:WorldToViewportPoint(predicted)
                local delta=(Vector2.new(screen.X,screen.Y)-cam.ViewportSize*.5)*alpha*F.InputGain+mouseRemainder
                local dx,dy=math.round(math.clamp(delta.X,-80,80)),math.round(math.clamp(delta.Y,-80,80))
                mouseRemainder=Vector2.new(math.clamp(delta.X,-80,80)-dx,math.clamp(delta.Y,-80,80)-dy)
                if type(mousemoverel)~="function"then inputOK=false;inputProblem="Relative mouse API unavailable"
                elseif dx~=0 or dy~=0 then inputOK,inputProblem=pcall(mousemoverel,dx,dy)end
            else
                local desired=CFrame.lookAt(Vector3.zero,predicted-cam.CFrame.Position)
                aimRotation=cam.CFrame.Rotation:Lerp(desired,alpha)
                cam.CFrame=CFrame.new(cam.CFrame.Position)*aimRotation
            end
            reason=not inputOK and tostring(inputProblem)or (F.MouseAim and "Mouse tracking"or "Camera tracking")..(ballistic and " / prediction"or " / current position")
            lastAimPoint=predicted;local q=cam:WorldToViewportPoint(predicted);published.RenderAimError=(Vector2.new(q.X,q.Y)-cam.ViewportSize*.5).Magnitude
        else reason="Predicted path is obstructed"end
    end
    if not target or not predicted then aimRotation=nil;mouseRemainder=Vector2.zero end
    published.AimStatus=reason;if aimStatus then aimStatus.Text=reason end
    published.VisibilityStatus=visibleText.Text;published.VisibilityModel=visibilityTarget and visibilityTarget.Model.Name
    info(nearby);skeletons(cam)
    if ballistic and F.LeadPoint then local p,on=cam:WorldToViewportPoint(ballistic);lead.Visible=on and p.Z>0;lead.Position=UDim2.fromOffset(p.X,p.Y)end
    triggerCircle.Visible=F.Trigger and F.TriggerMode=="FOV";triggerCircle.Position=UDim2.fromOffset(center.X,center.Y);triggerCircle.Size=UDim2.fromOffset(F.TriggerFOV*2,F.TriggerFOV*2)
    local triggerActive=F.Trigger and activated("TriggerHold")
    local now=os.clock()
    if pressed and (now>=releaseAt or not triggerActive)then release()end
    local tt,triggerHit,modeReason
    if triggerActive then
        if F.TriggerMode=="Aim"then
            if not held then modeReason="Sync: aim is inactive"
            elseif not target or not predicted then modeReason="Sync: no aim target"
            elseif now-selectedAt<F.Reaction/1000 then modeReason="Sync: reaction delay"
            elseif not F.InFOV(cam,predicted,F.SyncTolerance)then modeReason="Sync: waiting for aim alignment"
            else tt=target end
        elseif F.TriggerMode=="FOV"then
            tt=cachedTrigger
            if tt and (not tt.Part.Parent or not tt.Model.Parent or not F.PartInFOV(cam,tt.Part,F.TriggerFOV)or not visible(tt.Model,tt.Part.Position,cam.CFrame.Position))then tt=nil end
            if not tt then modeReason="No visible body in trigger FOV"end
        else tt,triggerHit=crosshairTarget(cam)end
    end
    local status=not F.Trigger and "Trigger OFF"or pauseReason()or not triggerActive and "Hold the assigned trigger bind"
        or modeReason or not tt and "Crosshair is not on a visible body"or automatic.Reloading and "Reloading"
        or automatic.Ammo~=nil and automatic.Ammo<=0 and "Magazine empty"
        or now-lastShot<F.TriggerDelay/1000 and "Click interval"or "Ready"
    if status=="Ready"and not pressed then
        local ok,err
        if type(mouse1press)=="function"and type(mouse1release)=="function"then
            ok,err=pcall(mouse1press)
            if ok then pressed=true;releaseAt=now+.035 else pcall(mouse1release)end
        elseif type(mouse1click)=="function"then ok,err=pcall(mouse1click)
        else err="Mouse input API unavailable"end
        if ok then lastShot=now;shotsSent=shotsSent+1;inputError=nil;status="Click sent"
        else inputError=tostring(err);status=inputError end
    end
    published.TriggerStatus=status;published.TriggerTarget=tt and tt.Model.Name
    published.TriggerMode=F.TriggerMode
    published.TriggerPart=tt and tt.Part.Name
    published.TriggerRayHit=triggerHit and triggerHit.Instance:GetFullName()
    published.TriggerRayDistance=triggerHit and triggerHit.Distance
    published.ShotsSent=shotsSent;published.InputError=inputError
    if triggerStatus then triggerStatus.Text=status end
    automationText.Visible=not U.MenuActive()and (F.Aim or F.Trigger)
    automationText.Text=(F.Aim and "Aim: "..reason or "")..(F.Aim and F.Trigger and "\n"or "")..(F.Trigger and "Trigger: "..status or "")
    local rows={};for i=#notifications,1,-1 do local n=notifications[i];if os.clock()-n.Time>6 then table.remove(notifications,i)end end
    for _,n in ipairs(notifications)do table.insert(rows,n.Text)end
    feed.Visible=notificationOn and #rows>0;feed.Text=notificationOn and "kill / hit feed\n"..table.concat(rows,"\n")or ""
    feed.Size=UDim2.fromOffset(450,28+#rows*18)
end
function F.Inspect()
    published.RayGroup=RAY_PROFILE.Group;published.RayProfileReady=RAY_PROFILE.Ready
    if lastAimPoint and workspace.CurrentCamera then local cam=workspace.CurrentCamera;local p=cam:WorldToViewportPoint(lastAimPoint);published.ObservedAimError=(Vector2.new(p.X,p.Y)-cam.ViewportSize*.5).Magnitude end
    published.MouseMoveAvailable=type(mousemoverel)=="function";published.Weapon=automatic;published.SelfResolved=localBody~=nil;published.IdentitySource="Unique collider proximity";published.CatalogReady=D.Items.Ready;published.Performance={Rays=rayCount,Selections=selectionCount};return published
end
function F.Export()
    local out={};for k,v in pairs(F)do if type(v)=="boolean"or type(v)=="number"or type(v)=="string"then out[k]=v end end
    out.RarityFilters=rarityFilters;out.StaffIds={};for id,v in pairs(manualStaff)do if v then table.insert(out.StaffIds,id)end end;return out
end
function F.Import(data)
    if type(data)~="table"then return end
    for k,v in pairs(data)do if type(F[k])==type(v)and (type(v)=="boolean"or type(v)=="number"or type(v)=="string")then
        if type(v)~="number"or v==v and math.abs(v)<100000 then F[k]=v end
    end end
    local limits={PredictionMinimum={0,250},InputGain={.05,5},Smooth={1,40},VelocityResponse={1,40},LeadMs={0,500},BulletSpeed={0,3000},Drop={0,100},Reaction={0,1000},TriggerDelay={60,1500},
        Range={5,5000},Minimum={0,20},InfoFOV={10,500},TextSize={10,30},TextX={-800,800},TextY={-600,600},InfoX={0,7680},InfoY={0,4320},InfoScale={.6,1.6},ScannerX={0,3000},ScannerY={0,2000},ScannerRange={5,5000},
        TriggerFOV={1,600},SyncTolerance={1,30},WeaponAlpha={0,.9},WeaponColor={1,#D.Palette},CarRange={5,1000}}
    for k,bounds in pairs(limits)do F[k]=math.clamp(F[k],bounds[1],bounds[2])end
    F.WeaponColor=math.floor(F.WeaponColor)
    if F.TargetPart~="Head"and F.TargetPart~="UpperTorso"then F.TargetPart="Head"end
    if F.TriggerMode~="Crosshair"and F.TriggerMode~="FOV"and F.TriggerMode~="Aim"then F.TriggerMode="Crosshair"end
    if U.Controls.TriggerMode and U.Controls.TriggerMode.Set then U.Controls.TriggerMode.Set(F.TriggerMode)end
    if type(data.StaffIds)=="table"then table.clear(manualStaff);for _,id in ipairs(data.StaffIds)do if type(id)=="number"and id>0 then manualStaff[id]=true end end end
    if type(data.RarityFilters)=="table"then for k,v in pairs(data.RarityFilters)do if rarityFilters[k]~=nil and type(v)=="boolean"then rarityFilters[k]=v end end end
    release();cachedTrigger=nil;selectionElapsed=1
end
function F.Cleanup()stopped=true;release();F.WeaponChams=false;weaponChams();layer:Destroy();for _,b in pairs(cars)do b:Destroy()end end
U.HoldIds.AimHold=true;U.HoldIds.TriggerHold=true
U.Toggle("Aimbot","Camera aim","Enable camera aim",false,function(v)F.Aim=v end,1,"AimHold")
U.Toggle("Aimbot","Camera aim","Use relative mouse input",F.MouseAim,function(v)F.MouseAim=v;mouseRemainder=Vector2.zero end,1,"MouseAim")
U.Number("Aimbot","Camera aim","Mouse input gain",1,.05,5,.05,function(n)F.InputGain=n end,1,"InputGain")
U.Note("Aimbot","Camera aim","Enable, then close the menu. Assigned bind = hold to aim; [none] = automatic. Click the bind and press Esc to clear it. Range and FOV limit selection.",1)
U.Toggle("Aimbot","Camera aim","Show lead point",false,function(v)F.LeadPoint=v end,1,"LeadPoint")
U.Action("Aimbot","Camera aim","Target: Head",function(b)F.TargetPart=F.TargetPart=="Head"and "UpperTorso"or "Head";b.Text="Target: "..F.TargetPart end,1)
U.Number("Aimbot","Camera aim","Range (m)",250,5,5000,1,function(n)F.Range=n end,1)
U.Number("Aimbot","Camera aim","Minimum range (m)",0,0,20,.1,function(n)F.Minimum=n end,1)
U.Number("Aimbot","Camera aim","Response rate",8,1,40,.1,function(n)F.Smooth=n end,1)
aimStatus=U.Note("Aimbot","Camera aim","Aim OFF",1)
U.Number("Aimbot","Prediction","Manual lead (ms)",0,0,500,1,function(n)F.LeadMs=n end,2)
U.Toggle("Aimbot","Prediction","Enable prediction",true,function(v)F.PredictionEnabled=v end,2,"PredictionEnabled")
U.Number("Aimbot","Prediction","Disable prediction below (m)",20,0,250,1,function(n)F.PredictionMinimum=n end,2,"PredictionMinimum")
U.Note("Aimbot","Prediction","Below this distance aim and synced trigger use the current body position. Manual lead affects target movement only; gravity compensation uses projectile flight time.",2)
U.Toggle("Aimbot","Prediction","Automatic weapon profile",true,function(v)F.AutoPrediction=v end,2,"AutoPrediction")
U.Number("Aimbot","Prediction","Projectile speed (m/s)",0,0,3000,1,function(n)F.BulletSpeed=n end,2)
U.Number("Aimbot","Prediction","Projectile drop (m/s2)",0,0,100,.1,function(n)F.Drop=n end,2)
U.Number("Aimbot","Prediction","Velocity response",8,1,40,.1,function(n)F.VelocityResponse=n end,2)
U.Number("Aimbot","Prediction","Reaction delay (ms)",120,0,1000,1,function(n)F.Reaction=n end,2)
autoText=U.Note("Aimbot","Data limits","Waiting for the selected weapon profile",3)
U.Note("Aimbot","Data limits","Auto uses the game's GetBulletSpeed/GetBulletGravity on active GunData. Unknown/melee profiles are not guessed. Team identity is not available for every model.",3)
U.Toggle("Triggerbot","Trigger","Enable visible trigger",false,function(v)F.Trigger=v end,1,"TriggerHold")
U.Note("Triggerbot","Trigger","Full body: head, torso, arms, hands, legs and feet. Independent of the aimbot Target setting; crosshair must intersect the body.",1)
triggerStatus=U.Note("Triggerbot","Trigger","Trigger OFF",1)
local triggerModes={"Crosshair","FOV","Aim"}
local modeNames={Crosshair="Under crosshair",FOV="Fire on FOV entry",Aim="Sync with aimbot"}
local modeButton
local function setTriggerMode(mode)
    if not modeNames[mode]then return end
    release();cachedTrigger=nil;selectionElapsed=1;F.TriggerMode=mode
    if modeButton then modeButton.Text="Mode: "..modeNames[mode]end
end
modeButton=U.Action("Triggerbot","Trigger","Mode: Under crosshair",function()
    local index=table.find(triggerModes,F.TriggerMode)or 1;setTriggerMode(triggerModes[index%#triggerModes+1])
end,1,"TriggerMode")
U.Controls.TriggerMode.Set=setTriggerMode;U.Controls.TriggerMode.Get=function()return F.TriggerMode end
U.Number("Triggerbot","Trigger","Trigger FOV (px)",35,1,600,1,function(n)F.TriggerFOV=n end,1)
U.Number("Triggerbot","Trigger","Sync alignment (px)",4,1,30,1,function(n)F.SyncTolerance=n end,1,"SyncTolerance")
U.Number("Triggerbot","Trigger","Click interval (ms)",160,60,1500,1,function(n)F.TriggerDelay=n end,1)
U.Note("Triggerbot","Checks","Assigned trigger bind = hold to fire; [none] = automatic while enabled. Independent of the aim bind. Click the bind and press Esc to clear it. Paused in menus or with free cursor.",2)
U.Note("Triggerbot","Checks","Under crosshair: any body part under the center ray. FOV entry: fires immediately when a visible body part enters the circle, without aiming. Sync: uses the aim target and waits for alignment with its predicted aim point.",2)
U.Toggle("Visuals","Skeleton / info","Simple skeletons",false,function(v)F.Skeleton=v end,2,"Skeleton")
U.Toggle("Visuals","Skeleton / info","Visibility text",true,function(v)F.Visibility=v end,2,"Visibility")
U.Toggle("Visuals","Skeleton / info","Target information",false,function(v)F.Info=v end,2,"Info")
U.Number("Visuals","Skeleton / info","Info radius (px)",180,10,500,1,function(n)F.InfoFOV=n end,2)
U.Number("Visuals","Skeleton / info","Info scale (%)",100,60,160,1,function(n)F.InfoScale=n/100 end,2,"CardScale")
U.Number("Visuals","Skeleton / info","Info X",24,0,7680,1,function(n)F.InfoX=n end,2)
U.Number("Visuals","Skeleton / info","Info Y",120,0,4320,1,function(n)F.InfoY=n end,2)
U.Number("Visuals","Skeleton / info","Visibility text X",0,-800,800,1,function(n)F.TextX=n end,2)
U.Number("Visuals","Skeleton / info","Visibility text Y",0,-600,600,1,function(n)F.TextY=n end,2)
U.Number("Visuals","Skeleton / info","Overlay font size",14,10,30,1,function(n)F.TextSize=n end,2)
U.Toggle("Visuals","Weapon / vehicles","Car ESP",false,function(v)F.Cars=v end,3,"Cars")
U.Number("Visuals","Weapon / vehicles","Car range (m)",500,5,1000,1,function(n)F.CarRange=n end,3)
U.Toggle("Misc","Item scanner","Player equipment scanner",false,function(v)F.Scanner=v end,3,"Scanner")
U.Number("Misc","Item scanner","Scanner range (m)",500,5,5000,1,function(n)F.ScannerRange=n end,3)
U.Number("Misc","Item scanner","Scanner X",20,0,3000,1,function(n)F.ScannerX=n end,3)
U.Number("Misc","Item scanner","Scanner Y",300,0,2000,1,function(n)F.ScannerY=n end,3)
for _,r in ipairs({"Unique","Exclusive","Mythic","Legendary","Epic","Rare","Uncommon","Common","Crafted","Freebie","Unknown"})do local key=r
    U.Toggle("Misc","Rarity filters",key,true,function(v)rarityFilters[key]=v end,3,"Rarity:"..key)
end
U.Note("Misc","Item scanner","Base item rarity from the game catalog. Reads replicated guns and equipped gear only. A hidden backpack inventory is not reported as scanned.",3)
U.Note("Misc","Notifications","Hit/kill notifications require a confirmed game event. No events are fabricated from proximity or disappearing models.",1)
U.Toggle("Misc","Notifications","Mirror confirmed feed",false,function(v)
    if v and notificationSources==0 then U.Footer.Text="No confirmed hit/kill text source yet; event capture required";notificationOn=false;return false end
    notificationOn=v;return v
end,1,"Notifications")
local staffResults={};local staffQueue={};local checking=false
local staffText=label("",20,200,420,160);staffText.Font=Enum.Font.Code;staffText.TextColor3=Color3.fromRGB(255,180,70)
staffText.Visible=false;staffText.BackgroundColor3=Color3.fromRGB(13,11,23);staffText.BackgroundTransparency=.12;staffText.BorderSizePixel=1;staffText.BorderColor3=Color3.fromRGB(155,70,230)
local function enqueue(p)if not staffResults[p.UserId]then table.insert(staffQueue,p)end end
U.Toggle("Misc","Staff presence","Public staff roles",false,function(v)
    staffOn=v
    if v then for _,p in ipairs(P:GetPlayers())do enqueue(p)end end
end,2,"Staff")
U.Text("Misc","Staff presence","Additional staff user IDs, comma separated",function(s)
    manualStaff={};for id in string.gmatch(s,"%d+")do manualStaff[tonumber(id)]=true end
end,2)
U.Note("Misc","Staff presence","Uses public creator-group role names and your ID list. Does not claim to detect hidden staff or undisclosed permissions.",2)
C(P.PlayerAdded,function(p)if staffOn then enqueue(p)end end)
local staffTimer=0
C(game:GetService("RunService").Heartbeat,function(dt)
    staffTimer=staffTimer+dt;if staffTimer<1 then return end;staffTimer=0
    if staffOn and not checking and #staffQueue>0 then
        local p=table.remove(staffQueue,1);checking=true
        task.spawn(function()
            local role=""
            if game.CreatorType==Enum.CreatorType.Group then local ok,value=pcall(function()return p:GetRoleInGroup(game.CreatorId)end);if ok then role=value end end
            local lower=string.lower(role)
            staffResults[p.UserId]={Role=role,Match=string.find(lower,"moder",1,true)or string.find(lower,"admin",1,true)or string.find(lower,"owner",1,true)or string.find(lower,"developer",1,true)}
            checking=false
        end)
    end
    local list={};if staffOn then for _,p in ipairs(P:GetPlayers())do local r=staffResults[p.UserId]
        if manualStaff[p.UserId]or r and r.Match then table.insert(list,"STAFF: @"..p.Name.." "..(r and r.Role or "manual ID"))end
    end end
    staffText.Visible=staffOn and #list>0;staffText.Text=table.concat(list,"\n");staffText.Size=UDim2.fromOffset(420,12+#list*18)
end)
-- Public existing feed text only; do not infer a kill from an entity disappearing.
local function watch(x)
    if x:IsDescendantOf(D.Gui)then return end
    if x:IsA("GuiObject")and x.Name=="Hitmarker"and x.Parent and x.Parent.Name=="HitmarkerGui"then
        notificationSources=notificationSources+1
        local last=x.Visible
        C(x:GetPropertyChangedSignal("Visible"),function()
            local now=x.Visible;if now and not last then notify("HIT - game hitmarker")end;last=now
        end)
        C(x.Destroying,function()notificationSources=math.max(0,notificationSources-1)end)
        return
    end
    if not x:IsA("TextLabel")then return end
    local path=string.lower(x:GetFullName())
    if not string.find(path,"killfeed",1,true)and not string.find(path,"hitnotification",1,true)then return end
    notificationSources=notificationSources+1
    local last=x.Text
    C(x:GetPropertyChangedSignal("Text"),function()if x.Text~=""and x.Text~=last then last=x.Text;notify(x.Text)end end)
    C(x.Destroying,function()notificationSources=math.max(0,notificationSources-1)end)
end
local pg=me:FindFirstChild("PlayerGui");if pg then for _,x in ipairs(pg:GetDescendants())do watch(x)end;C(pg.DescendantAdded,watch)end
local function killCounter(x)
    if not (x:IsA("IntValue")or x:IsA("NumberValue"))or (x.Name~="Kills"and x.Name~="PlayerKills")then return end
    local previous=x.Value;notificationSources=notificationSources+1
    C(x:GetPropertyChangedSignal("Value"),function()
        local now=x.Value;if now>previous then notify("Kills counter +"..tostring(now-previous))end;previous=now
    end)
    C(x.Destroying,function()notificationSources=math.max(0,notificationSources-1)end)
end
local function watchDeath(p)
    if p==me then return end
    local wasDead=p:GetAttribute("Dead")==true
    C(p:GetAttributeChangedSignal("Dead"),function()
        local dead=p:GetAttribute("Dead")==true
        if dead and not wasDead then
            local victim=p;task.delay(.15,function()
                if stopped then return end
                local last=victim:FindFirstChild("LastDamager")
                if last and last:IsA("ObjectValue")and last.Value==me then notify("DEATH: @"..victim.Name.." | last damage: you")end
            end)
        end
        wasDead=dead
    end)
end
for _,p in ipairs(P:GetPlayers())do watchDeath(p)end
C(P.PlayerAdded,watchDeath)
for _,rootName in ipairs({"leaderstats","Stats"})do local root=me:FindFirstChild(rootName);if root then for _,x in ipairs(root:GetChildren())do killCounter(x)end end end
C(me.DescendantAdded,function(x)if x:IsA("IntValue")or x:IsA("NumberValue")then killCounter(x)end end)
return F
end

end)()({Gui=gui,Make=make,Connect=connect,UI=U,Color=function()return playerTint or palette[state.Color].Color end,Units=function()return CONFIG.StudsPerMeter end,Palette=palette,CarrySelf=carrySelf,Items=itemData,VisibilityRange=function()return state.Range end,CircleRadius=function()return E.CircleRadius()end})
V=(function()
return function(D)
local V={};local U,M,C=D.UI,D.Make,D.Connect
local profiles={};local saved={};local elapsed=1;local stopped=false
local materialNames={"Original"};local materials={}
for _,item in ipairs(Enum.Material:GetEnumItems())do if item.Name~="Air"and item.Name~="Water"then table.insert(materialNames,item.Name);materials[item.Name]=item end end
table.sort(materialNames)
local armNames={leftarm=true,rightarm=true,leftupperarm=true,rightupperarm=true,leftlowerarm=true,rightlowerarm=true,lefthand=true,righthand=true}
local function isArm(part,limit)
    local x=part
    while x and x~=limit do if armNames[x.Name:lower():gsub("[%s_]","")]then return true end;x=x.Parent end
    return false
end
local function color(hex)local ok,v=pcall(Color3.fromHex,hex);return ok and v or Color3.new(1,1,1)end
local function restore(p,s)
    if p.Parent then
        for prop,entry in pairs(s.Properties)do if p[prop]==entry.Last then p[prop]=entry.Original end end
        for mesh,entry in pairs(s.Meshes)do if mesh.Parent and mesh.TextureId==""then mesh.TextureId=entry end end
    end
    for appearance,parent in pairs(s.Appearances)do
        if appearance.Parent==nil then if p.Parent and parent.Parent then appearance.Parent=parent else appearance:Destroy()end end
    end
    if s.Highlight then s.Highlight:Destroy()end
end
local function put(p,s,prop,value)
    local entry=s.Properties[prop]
    if not entry then entry={Original=p[prop]};s.Properties[prop]=entry
    elseif entry.Last~=nil and p[prop]~=entry.Last then entry.Original=p[prop]end
    if p[prop]~=value then p[prop]=value end;entry.Last=p[prop]
end
local function apply(p,profile)
    local s=saved[p]
    if not s then s={Properties={},Meshes={},Appearances={}};saved[p]=s end
    local tint=profile.Blue and Color3.fromRGB(0,100,255)or color(profile.Color)
    put(p,s,"Color",tint)
    local mat=profile.Blue and Enum.Material.Neon or materials[profile.Material]
    if mat then put(p,s,"Material",mat);put(p,s,"MaterialVariant","")
    elseif s.Properties.Material then local e=s.Properties.Material;if p.Material==e.Last then p.Material=e.Original end;s.Properties.Material=nil
        local variant=s.Properties.MaterialVariant;if variant and p.MaterialVariant==variant.Last then p.MaterialVariant=variant.Original end;s.Properties.MaterialVariant=nil
    end
    local alpha=s.Properties.Transparency
    if alpha and alpha.Last~=nil and p.Transparency~=alpha.Last then alpha.Original=p.Transparency end
    put(p,s,"Transparency",math.max(profile.Transparency,alpha and alpha.Original or p.Transparency))
    if p:IsA("MeshPart")then put(p,s,"TextureID","")end
    for _,x in ipairs(p:GetChildren())do
        if x:IsA("SpecialMesh")then if s.Meshes[x]==nil then s.Meshes[x]=x.TextureId elseif x.TextureId~=""then s.Meshes[x]=x.TextureId end;x.TextureId=""
        elseif x:IsA("SurfaceAppearance")then s.Appearances[x]=p;x.Parent=nil end
    end
    local baseAlpha=s.Properties.Transparency and s.Properties.Transparency.Original or p.Transparency
    if profile.Outline and baseAlpha<1 and p.LocalTransparencyModifier<1 then
        if not s.Highlight then s.Highlight=M("Highlight",D.Gui,{Name="ChamsOutline",Adornee=p,FillTransparency=1,DepthMode=Enum.HighlightDepthMode.Occluded})end
        s.Highlight.OutlineColor=color(profile.OutlineColor);s.Highlight.OutlineTransparency=0
    elseif s.Highlight then s.Highlight:Destroy();s.Highlight=nil end
end
function V.Update(dt)
    if stopped then return end
    elapsed=elapsed+(dt or .1);if elapsed<.1 then return end;elapsed=0
    local wanted={};local cam=workspace.CurrentCamera;local body=D.LocalBody()
    local function collect(root,kind)
        if not root then return end
        for _,p in ipairs(root:GetDescendants())do if p:IsA("BasePart")and (p.Transparency<1 or saved[p])then
            local arm=isArm(p,root);local profile
            if arm and profiles.Arms.Enabled then profile=profiles.Arms
            elseif kind=="Self"and profiles.Self.Enabled then profile=profiles.Self
            elseif kind=="Weapon"and not arm and profiles.Weapon.Enabled then profile=profiles.Weapon end
            if profile then wanted[p]=profile end
        end end
    end
    collect(body,"Self")
    collect(cam and cam:FindFirstChild("CurrentWeapon"),"Weapon")
    collect(body and body:FindFirstChild("CurrentWeapon"),"Weapon")
    for p,s in pairs(saved)do if not p.Parent or not wanted[p]then restore(p,s);saved[p]=nil end end
    for p,profile in pairs(wanted)do apply(p,profile)end
end
function V.Export()
    local out={};for name,p in pairs(profiles)do out[name]=table.clone(p)end;return out
end
function V.Import(data)
    if type(data)~="table"then return end
    for name,p in pairs(profiles)do local row=data[name]
        if type(row)=="table"then
            for _,key in ipairs({"Enabled","Blue","Outline"})do if type(row[key])=="boolean"then p[key]=row[key]end end
            for _,key in ipairs({"Color","OutlineColor"})do if type(row[key])=="string"and row[key]:match("^#%x%x%x%x%x%x$")then p[key]=row[key]end end
            if type(row.Transparency)=="number"and row.Transparency==row.Transparency then p.Transparency=math.clamp(row.Transparency,0,1)end
            if row.Material=="Original"or materials[row.Material]then p.Material=row.Material end
        end
        for field,suffix in pairs({Enabled="Enabled",Color="Color",Material="Material",Transparency="Transparency",Outline="Outline",OutlineColor="OutlineColor",Blue="Blue"})do
            local control=U.Controls and U.Controls["Chams"..name..suffix]
            if control and control.Set then control.Set(p[field])end
        end
    end
    elapsed=1
end
function V.Inspect()
    local parts,outlines=0,0;for _,s in pairs(saved)do parts=parts+1;if s.Highlight then outlines=outlines+1 end end
    local cam=workspace.CurrentCamera
    return {Parts=parts,Outlines=outlines,SelfResolved=D.LocalBody()~=nil,WeaponAvailable=cam and cam:FindFirstChild("CurrentWeapon")~=nil}
end
function V.Cleanup()stopped=true;for p,s in pairs(saved)do restore(p,s)end;table.clear(saved)end
for index,name in ipairs({"Self","Weapon","Arms"})do
    local key=name;local p={Enabled=false,Color="#50DCF5",Material="SmoothPlastic",Transparency=0,Outline=false,OutlineColor="#0055FF",Blue=false};profiles[key]=p
    local group=key.." Chams";local prefix="Chams"..key
    U.Toggle("Visuals",group,"Enable "..key:lower().." chams",false,function(v)p.Enabled=v;elapsed=1 end,index,prefix.."Enabled")
    U.Color("Visuals",group,"Color / palette",p.Color,function(c)p.Color="#"..c:ToHex();elapsed=1 end,index,prefix.."Color")
    U.Choice("Visuals",group,"Material",materialNames,p.Material,function(v)p.Material=v;elapsed=1 end,index,prefix.."Material")
    U.Number("Visuals",group,"Transparency",0,0,1,.01,function(v)p.Transparency=v;elapsed=1 end,index,prefix.."Transparency")
    U.Toggle("Visuals",group,"Outline",false,function(v)p.Outline=v;elapsed=1 end,index,prefix.."Outline")
    U.Color("Visuals",group,"Outline color",p.OutlineColor,function(c)p.OutlineColor="#"..c:ToHex();elapsed=1 end,index,prefix.."OutlineColor")
    U.Toggle("Visuals",group,"Blue material preset",false,function(v)p.Blue=v;elapsed=1 end,index,prefix.."Blue")
    local function preset(material)
        V.Import({[key]={Enabled=true,Blue=false,Material=material,Transparency=.45,Outline=true,OutlineColor="#101018"}})
    end
    U.Action("Visuals",group,"Glass + dark outline",function()preset("Glass")end,index,prefix.."GlassPreset")
    U.Action("Visuals",group,"ForceField + dark outline",function()preset("ForceField")end,index,prefix.."ForceFieldPreset")
end
U.Note("Visuals","Arms Chams","Arm settings override self settings on arms, including first-person Skin meshes. Camera hiding is preserved. Switching camera or respawning rebuilds the affected set.",3)
C(workspace:GetPropertyChangedSignal("CurrentCamera"),function()elapsed=1 end)
return V
end

end)()({Gui=gui,Make=make,Connect=connect,UI=U,Color=function()return playerTint or palette[state.Color].Color end,Units=function()return CONFIG.StudsPerMeter end,LocalBody=function()local ref=gui:FindFirstChild("LocalBody");return ref and ref.Value end})
X=(function()
-- Observe the game's active tracer models/bones; never manufacture a shot from a mouse click.
return function(D)
local X={BulletTrails=false,TrailColor="#2080FF",TrailWidth=.12,TrailLife=.35,TrailAlpha=.1,TrailBrightness=3,TrailRange=1000,TrailLimit=64,HideRadiation=false}
local M,C,U=D.Make,D.Connect,D.UI
local active,anchors,suppressed={},{},{};local stopped=false;local observed=0;local elapsed=0;local radNote
local function tint()return Color3.fromHex(X.TrailColor)end
local function retire(model)
    local row=active[model];if not row then return end;active[model]=nil
    if row.Connection then row.Connection:Disconnect()end
    row.Trail.Enabled=false;game:GetService("Debris"):AddItem(row.Anchor,X.TrailLife+.1)
end
local function candidate(model)
    if stopped or not X.BulletTrails or model.Parent~=workspace or not model:IsA("Model")or not model:FindFirstChild("TracerController")or not model.PrimaryPart then return end
    if active[model]then return end
    local count=0;for _ in pairs(active)do count=count+1 end;if count>=X.TrailLimit then return end
    local root=model.PrimaryPart;local bone=root:FindFirstChild("Root")
    local frame=bone and bone:IsA("Bone")and bone.TransformedWorldCFrame or root.CFrame
    local cam=workspace.CurrentCamera;if not cam or (frame.Position-cam.CFrame.Position).Magnitude/D.Units()>X.TrailRange then return end
    local anchor=M("Part",workspace,{Name="ZeroBulletTrail",Size=Vector3.new(.05,.05,.05),Transparency=1,Anchored=true,CanCollide=false,CanTouch=false,CanQuery=false,CFrame=frame})
    local a=M("Attachment",anchor,{Position=Vector3.new(-X.TrailWidth*.5,0,0)})
    local b=M("Attachment",anchor,{Position=Vector3.new(X.TrailWidth*.5,0,0)})
    local trail=M("Trail",anchor,{Name="ObservedBulletTrail",Attachment0=a,Attachment1=b,FaceCamera=true,Color=ColorSequence.new(tint()),Lifetime=X.TrailLife,MinLength=.01,LightEmission=1,Brightness=X.TrailBrightness,Transparency=NumberSequence.new(X.TrailAlpha)})
    local row={Anchor=anchor,Root=root,Bone=bone,Trail=trail,A=a,B=b,Last=frame.Position};active[model]=row;anchors[anchor]=true;observed=observed+1
    row.Connection=model:GetPropertyChangedSignal("Parent"):Connect(function()if model.Parent~=workspace then retire(model)end end)
end
local function radiationName(x)
    local node=x
    for _=1,6 do if not node then break end
        local name=node.Name:lower();if name:find("radiat",1,true)or name:find("irradi",1,true)or name:find("geiger",1,true)then return true end
        for _,key in ipairs({"EffectType","EffectName","StatusEffect"})do local a=node:GetAttribute(key);if type(a)=="string"then a=a:lower();if a:find("radiat",1,true)or a:find("irradi",1,true)then return true end end end
        node=node.Parent
    end
    return false
end
local function suppress(x)
    if not X.HideRadiation or not radiationName(x)then return end
    local prop,value
    if x:IsA("PostEffect")or x:IsA("ParticleEmitter")or x:IsA("Beam")or x:IsA("Trail")then prop="Enabled";value=false
    elseif x:IsA("Sound")then prop="Volume";value=0
    elseif x:IsA("GuiObject")then local cam=workspace.CurrentCamera
        if cam and x.AbsoluteSize.X*x.AbsoluteSize.Y>=cam.ViewportSize.X*cam.ViewportSize.Y*.15 then prop="Visible";value=false end
    end
    if not prop then return end
    local entry=suppressed[x]
    if not entry then entry={Property=prop,Original=x[prop],Value=value};suppressed[x]=entry
    elseif x[prop]~=entry.Value then entry.Original=x[prop]end
    if x[prop]~=value then x[prop]=value end
end
local function restoreRadiation()
    for x,row in pairs(suppressed)do if x.Parent and x[row.Property]==row.Value then x[row.Property]=row.Original end end;table.clear(suppressed)
end
local function scanRadiation()
    local roots={game:GetService("Lighting"),game.Players.LocalPlayer.PlayerGui,workspace.CurrentCamera}
    for _,root in ipairs(roots)do if root then for _,x in ipairs(root:GetDescendants())do suppress(x)end end end
end
function X.Update(dt)
    if stopped then return end
    -- Cached tracer models can stay parented to Workspace between allocations.
    -- Recheck their animated bone after the game's simulation has positioned it.
    if X.BulletTrails then for _,model in ipairs(workspace:GetChildren())do candidate(model)end end
    for model,row in pairs(active)do
        if not X.BulletTrails or model.Parent~=workspace or not row.Root.Parent then retire(model)
        else
            local frame=row.Bone and row.Bone.Parent and row.Bone:IsA("Bone")and row.Bone.TransformedWorldCFrame or row.Root.CFrame
            if (frame.Position-row.Last).Magnitude>512 then row.Trail:Clear()end
            row.Anchor.CFrame=frame;row.Last=frame.Position
            row.A.Position=Vector3.new(-X.TrailWidth*.5,0,0);row.B.Position=Vector3.new(X.TrailWidth*.5,0,0)
            row.Trail.Color=ColorSequence.new(tint());row.Trail.Lifetime=X.TrailLife;row.Trail.Brightness=X.TrailBrightness;row.Trail.Transparency=NumberSequence.new(X.TrailAlpha)
        end
    end
    for anchor in pairs(anchors)do if not anchor.Parent then anchors[anchor]=nil end end
    elapsed=elapsed+dt;if elapsed>=.2 then elapsed=0
        if X.HideRadiation then
            for x,row in pairs(suppressed)do if not x.Parent then suppressed[x]=nil else suppress(x)end end
        elseif next(suppressed)then restoreRadiation()end
        if radNote then local count=0;for _ in pairs(suppressed)do count=count+1 end;radNote.Text=X.HideRadiation and (count>0 and "Radiation visual objects suppressed: "..count or "No radiation visual matched in this location")or "Radiation visual filter OFF"end
    end
end
function X.Export()
    local out={};for k,v in pairs(X)do if type(v)=="boolean"or type(v)=="string"or type(v)=="number"then out[k]=v end end;return out
end
function X.Import(data)
    if type(data)~="table"then return end
    for _,key in ipairs({"BulletTrails","HideRadiation"})do if type(data[key])=="boolean"then X[key]=data[key]end end
    if type(data.TrailColor)=="string"and data.TrailColor:match("^#%x%x%x%x%x%x$")then X.TrailColor=data.TrailColor end
    for key,bounds in pairs({TrailWidth={.02,1},TrailLife={.05,3},TrailAlpha={0,1},TrailBrightness={0,10},TrailRange={10,5000},TrailLimit={8,256}})do local v=data[key];if type(v)=="number"and v==v then X[key]=math.clamp(v,bounds[1],bounds[2])end end
    X.TrailLimit=math.floor(X.TrailLimit)
    if X.HideRadiation then scanRadiation()else restoreRadiation()end
end
function X.Inspect()
    local live,rad=0,0;for _ in pairs(active)do live=live+1 end;for _ in pairs(suppressed)do rad=rad+1 end
    return {ObservedBulletModels=observed,ActiveTrails=live,RadiationVisuals=rad,Source="Active TracerController model / Root bone"}
end
function X.Cleanup()
    stopped=true;for _,row in pairs(active)do if row.Connection then row.Connection:Disconnect()end end;table.clear(active)
    for anchor in pairs(anchors)do anchor:Destroy()end;table.clear(anchors);restoreRadiation()
end
C(workspace.ChildAdded,function(x)task.defer(function()if not stopped then candidate(x)end end)end)
C(workspace.DescendantAdded,function(x)if X.HideRadiation then suppress(x)end end)
C(game.Players.LocalPlayer.PlayerGui.DescendantAdded,function(x)if X.HideRadiation then task.defer(function()if not stopped then suppress(x)end end)end end)
C(game:GetService("Lighting").DescendantAdded,function(x)if X.HideRadiation then suppress(x)end end)
U.Toggle("Visuals","Bullet tracers","Flying bullet trails",false,function(v)X.BulletTrails=v;if v then for _,x in ipairs(workspace:GetChildren())do candidate(x)end end end,3,"BulletTrails")
U.Color("Visuals","Bullet tracers","Trail color",X.TrailColor,function(c)X.TrailColor="#"..c:ToHex()end,3,"BulletTrailColor")
U.Number("Visuals","Bullet tracers","Width (studs)",X.TrailWidth,.02,1,.01,function(v)X.TrailWidth=v end,3,"BulletTrailWidth")
U.Number("Visuals","Bullet tracers","Lifetime (seconds)",X.TrailLife,.05,3,.05,function(v)X.TrailLife=v end,3,"BulletTrailLife")
U.Number("Visuals","Bullet tracers","Transparency",X.TrailAlpha,0,1,.01,function(v)X.TrailAlpha=v end,3,"BulletTrailAlpha")
U.Number("Visuals","Bullet tracers","Brightness",X.TrailBrightness,0,10,.1,function(v)X.TrailBrightness=v end,3,"BulletTrailBrightness")
U.Number("Visuals","Bullet tracers","Range (m)",X.TrailRange,10,5000,10,function(v)X.TrailRange=v end,3,"BulletTrailRange")
U.Note("Visuals","Bullet tracers","Follows the game's flying tracer object, including its animated Root bone. Shots without a streamed tracer object cannot be shown. No click-based fake trajectory is generated.",3)
U.Toggle("World","Radiation visuals","Hide radiation visuals",false,function(v)X.HideRadiation=v;if v then scanRadiation()else restoreRadiation()end end,2,"HideRadiation")
radNote=U.Note("World","Radiation visuals","Radiation visual filter OFF",2)
U.Note("World","Radiation visuals","Filters matched radiation/irradiation overlays, post effects, particles and Geiger audio. Irradiation health drain and the status HUD are unchanged. Enter the zone to verify the matched count.",2)
return X
end

end)()({Gui=gui,Make=make,Connect=connect,UI=U,Color=function()return playerTint or palette[state.Color].Color end,Units=function()return CONFIG.StudsPerMeter end})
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
local configLibrary=(function()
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

end)()({UI=U,Snapshot=snapshot,Apply=apply,Preset=preset})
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


