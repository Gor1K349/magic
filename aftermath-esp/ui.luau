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
--[[ZERO_PICKERS]]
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
