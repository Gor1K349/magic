-- Rectangular, keyboard-bindable controls shared by every feature.
return function(D)
local M,C=D.Make,D.Connect
local I=game:GetService("UserInputService")
local G=game:GetService("GuiService")
local U={Open=true,Cursor=true,Focused=true,Bindings={},HoldIds={},Controls={},Pages={},Active="Aimbot",Capture=nil,UserScale=1,WindowWidth=1024,WindowHeight=650}
local accent=Color3.fromRGB(161,65,242)
local function text(parent,value,pos,size)
    return M("TextLabel",parent,{Text=value,Position=pos,Size=size,BackgroundTransparency=1,TextSize=14,
        Font=Enum.Font.Code,TextColor3=Color3.fromRGB(233,232,238),TextXAlignment=Enum.TextXAlignment.Left})
end
local function button(parent,value,pos,size)
    return M("TextButton",parent,{Text=value,Position=pos,Size=size,BackgroundColor3=Color3.fromRGB(23,22,30),
        BorderSizePixel=1,BorderColor3=Color3.fromRGB(108,103,122),TextSize=14,Font=Enum.Font.Code,TextColor3=Color3.new(1,1,1)})
end
U.Panel=M("Frame",D.Gui,{Name="Menu",Size=UDim2.fromOffset(1024,650),Position=UDim2.fromOffset(24,48),
    BackgroundColor3=Color3.fromRGB(10,9,15),BorderSizePixel=2,BorderColor3=accent,Active=true,ZIndex=20})
local scale=M("UIScale",U.Panel,{Scale=1})
local title=text(U.Panel,"ZERO / AFTERMATH   |   0.4.2",UDim2.fromOffset(16,0),UDim2.new(1,-140,0,42));title.Active=true
local close=button(U.Panel,"X",UDim2.new(1,-46,0,8),UDim2.fromOffset(32,26))
local mini=button(U.Panel,"_",UDim2.new(1,-86,0,8),UDim2.fromOffset(32,26))
C(close.Activated,D.Unload)
local names={"Aimbot","Visuals","Triggerbot","Loot","Misc","World","Config"}
local tabButtons={}
for index,name in ipairs(names)do
    local key=name
    local b=button(U.Panel,name,UDim2.new((index-1)/#names,12,0,48),UDim2.new(1/#names,-18,0,32));tabButtons[name]=b
    local page=M("ScrollingFrame",U.Panel,{Name=name,Position=UDim2.fromOffset(12,92),Size=UDim2.new(1,-24,1,-136),
        BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=4,CanvasSize=UDim2.fromOffset(0,514),Visible=name==U.Active})
    U.Pages[name]={Frame=page,Groups={},Height={0,0,0}}
    C(b.Activated,function()U.Active=key;for n,p in pairs(U.Pages)do p.Frame.Visible=n==key;tabButtons[n].BackgroundColor3=n==key and accent or Color3.fromRGB(23,22,30)end end)
end
tabButtons[U.Active].BackgroundColor3=accent
U.Footer=text(U.Panel,"RightShift: menu  |  Hold RMB: camera  |  Bind buttons: click, then press a key; Esc clears",UDim2.new(0,12,1,-38),UDim2.new(1,-24,0,28))
U.UserScale=math.clamp(math.min(1,(D.Gui.AbsoluteSize.X-32)/1024,(D.Gui.AbsoluteSize.Y-60)/650),.45,1.5)
local function fit()
    scale.Scale=U.UserScale
    U.Panel.Size=UDim2.fromOffset(U.WindowWidth,U.WindowHeight)
end
C(D.Gui:GetPropertyChangedSignal("AbsoluteSize"),fit);fit()
local function group(page,name,column)
    local p=U.Pages[page];column=column or 1;local key=column..":"..name
    if not p.Groups[key]then
        local y=p.Height[column]
        local f=M("Frame",p.Frame,{Position=UDim2.new((column-1)/3,0,0,y),Size=UDim2.new(1/3,-8,0,42),
            BackgroundColor3=Color3.fromRGB(15,14,22),BorderSizePixel=1,BorderColor3=Color3.fromRGB(100,95,115)})
        text(f,name,UDim2.fromOffset(10,4),UDim2.new(1,-20,0,26))
        p.Groups[key]={Frame=f,Y=36,Column=column,Top=y}
    end
    return p,p.Groups[key]
end
local function grow(p,g,height)
    g.Y=g.Y+height;g.Frame.Size=UDim2.new(1/3,-8,0,g.Y+8)
    p.Height[g.Column]=g.Top+g.Y+20
    p.Frame.CanvasSize=UDim2.fromOffset(0,math.max(514,unpack(p.Height)))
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
    if not key or U.Open or not U.Focused or I:GetFocusedTextBox()then return false end
    if key.EnumType==Enum.KeyCode then return I:IsKeyDown(key)end
    return I:IsMouseButtonPressed(key)
end
local function bindButton(parent,id,y,fn)
    local b=button(parent,"[none]",UDim2.new(1,-82,0,y),UDim2.fromOffset(72,26))
    U.Controls[id]=U.Controls[id]or {};U.Controls[id].Bind=b;U.Controls[id].Invoke=fn
    C(b.Activated,function()U.Capture={Id=id,Button=b,Fn=fn,Armed=false};b.Text="[press]";task.defer(function()if U.Capture then U.Capture.Armed=true end end)end)
end
function U.Action(page,groupName,label,fn,column,id)
    id=id or page.."/"..groupName.."/"..label
    local p,g=group(page,groupName,column);local y=g.Y
    local b=button(g.Frame,label,UDim2.fromOffset(10,y),UDim2.new(1,id and -100 or -20,0,28))
    C(b.Activated,function()fn(b)end)
    if id then bindButton(g.Frame,id,y,function()fn(b)end)end
    U.Controls[id]=U.Controls[id]or {};U.Controls[id].Button=b
    grow(p,g,36);return b
end
function U.Toggle(page,groupName,label,initial,fn,column,id)
    id=id or page.."/"..groupName.."/"..label
    local value=initial==true;local b
    local function set(v)
        value=v==true;local actual=fn(value);if type(actual)=="boolean"then value=actual end
        b.Text=(value and "[x] "or "[ ] ")..label
    end
    b=U.Action(page,groupName,(value and "[x] "or "[ ] ")..label,function()set(not value)end,column,id)
    if id then U.Controls[id].Set=set;U.Controls[id].Get=function()return value end end
    return {Set=set,Get=function()return value end,Button=b}
end
local dragging
function U.Number(page,groupName,label,initial,lo,hi,step,fn,column,id)
    id=id or page.."/"..groupName.."/"..label
    local p,g=group(page,groupName,column);local y=g.Y;local value=initial;step=step or 1
    text(g.Frame,label,UDim2.fromOffset(10,y),UDim2.new(1,-122,0,24))
    local input=M("TextBox",g.Frame,{Text=tostring(value),Position=UDim2.new(1,-100,0,y),Size=UDim2.fromOffset(90,24),ClearTextOnFocus=false,
        BackgroundColor3=Color3.fromRGB(9,8,13),BorderSizePixel=1,BorderColor3=Color3.fromRGB(95,90,109),Font=Enum.Font.Code,TextSize=14,TextColor3=Color3.new(1,1,1)})
    local bar=button(g.Frame,"",UDim2.fromOffset(10,y+30),UDim2.new(1,-20,0,8))
    local fill=M("Frame",bar,{Size=UDim2.new((value-lo)/(hi-lo),0,1,0),BackgroundColor3=accent,BorderSizePixel=0,Active=false})
    local function set(n)
        n=tonumber(n);if n and n==n and math.abs(n)<math.huge then value=math.clamp(math.floor(n/step+.5)*step,lo,hi);fn(value)end
        input.Text=step>=1 and tostring(math.floor(value+.5))or string.format("%.2f",value);fill.Size=UDim2.new((value-lo)/(hi-lo),0,1,0)
    end
    C(input.FocusLost,function()set(input.Text)end)
    local function atMouse()
        local inset=G:GetGuiInset();local x=I:GetMouseLocation().X-inset.X
        set(lo+math.clamp((x-bar.AbsolutePosition.X)/bar.AbsoluteSize.X,0,1)*(hi-lo))
    end
    C(bar.InputBegan,function(e)if e.UserInputType==Enum.UserInputType.MouseButton1 then dragging={Update=atMouse};atMouse()end end)
    if id then U.Controls[id]={Set=set,Get=function()return value end,Box=input}end
    grow(p,g,50);return input
end
function U.Text(page,groupName,label,fn,column)
    local p,g=group(page,groupName,column);local y=g.Y
    local t=M("TextBox",g.Frame,{Text="",PlaceholderText=label,Position=UDim2.fromOffset(10,y),Size=UDim2.new(1,-20,0,28),ClearTextOnFocus=false,
        BackgroundColor3=Color3.fromRGB(9,8,13),TextColor3=Color3.new(1,1,1),Font=Enum.Font.Code,TextSize=14})
    C(t.FocusLost,function()fn(t.Text)end);grow(p,g,36);return t
end
function U.Note(page,groupName,value,column)
    local p,g=group(page,groupName,column);local t=text(g.Frame,value,UDim2.fromOffset(10,g.Y),UDim2.new(1,-20,0,60));t.TextWrapped=true;t.TextSize=12;grow(p,g,66);return t
end
function U.Multi(page,groupName,provider,selected,column,onChange)
    local p,g=group(page,groupName,column);local y=g.Y
    local input=M("TextBox",g.Frame,{PlaceholderText="Search item names / IDs",Text="",ClearTextOnFocus=false,
        Position=UDim2.fromOffset(10,y),Size=UDim2.new(1,-20,0,26),Font=Enum.Font.Code,TextSize=13,TextColor3=Color3.new(1,1,1),BackgroundColor3=Color3.fromRGB(9,8,13)})
    local list=M("ScrollingFrame",g.Frame,{Position=UDim2.fromOffset(10,y+32),Size=UDim2.new(1,-20,0,180),ScrollBarThickness=3,
        BackgroundColor3=Color3.fromRGB(9,8,13),BorderSizePixel=1,CanvasSize=UDim2.fromOffset(0,0)})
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
function U.SetOpen(value)
    U.Open=value==true;U.Panel.Visible=U.Open;dragging=nil
    if not U.Open then local box=I:GetFocusedTextBox();if box and box:IsDescendantOf(D.Gui)then box:ReleaseFocus()end end
end
local moving,start,origin,resizing,resizeStart,resizeWidth,resizeHeight
local grip=button(U.Panel,"//",UDim2.new(1,-24,1,-24),UDim2.fromOffset(20,20));grip.Name="ResizeGrip"
C(grip.InputBegan,function(e)if e.UserInputType==Enum.UserInputType.MouseButton1 then resizing=true;resizeStart=e.Position;resizeWidth=U.WindowWidth;resizeHeight=U.WindowHeight end end)
C(title.InputBegan,function(e)if e.UserInputType==Enum.UserInputType.MouseButton1 then moving=e;start=e.Position;origin=U.Panel.Position end end)
C(I.InputChanged,function(e)
    if e.UserInputType~=Enum.UserInputType.MouseMovement then return end
    if dragging then dragging.Update()end
    if resizing then local delta=(e.Position-resizeStart)/scale.Scale
        U.Controls.WindowWidth.Set(math.clamp(resizeWidth+delta.X,900,2200))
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
    if e.KeyCode==Enum.KeyCode.RightShift then U.SetOpen(not U.Open);return end
    if I:GetFocusedTextBox()then return end
    if processed then return end
    for id,key in pairs(U.Bindings)do if identity(e)==key and not U.Open and not U.HoldIds[id]then local entry=U.Controls[id];if entry and entry.Invoke then entry.Invoke()end end end
end)
C(I.WindowFocusReleased,function()U.Focused=false;dragging=nil;moving=nil;resizing=nil end)
C(I.WindowFocused,function()U.Focused=true end)
local small=false
C(mini.Activated,function()small=not small;U.Panel.Size=UDim2.fromOffset(U.WindowWidth,small and 42 or U.WindowHeight);for _,p in pairs(U.Pages)do p.Frame.Visible=not small and p==U.Pages[U.Active]end;for _,b in pairs(tabButtons)do b.Visible=not small end;U.Footer.Visible=not small;grip.Visible=not small end)
function U.Export()
    local values,binds={},{}
    for id,entry in pairs(U.Controls)do if entry.Get then values[id]=entry.Get()end end
    for id,key in pairs(U.Bindings)do binds[id]={Type=key.EnumType==Enum.KeyCode and "KeyCode"or "UserInputType",Name=key.Name}end
    return {Values=values,Bindings=binds,Scale=U.UserScale,Width=U.WindowWidth,Height=U.WindowHeight,X=U.Panel.Position.X.Offset,Y=U.Panel.Position.Y.Offset}
end
function U.Import(data)
    if type(data)~="table"then return end
    for id,value in pairs(data.Values or {})do local entry=U.Controls[id];if entry and entry.Set and (type(value)=="number"or type(value)=="boolean")then entry.Set(value)end end
    for id in pairs(U.Bindings)do U.Bindings[id]=nil end
    for id,b in pairs(data.Bindings or {})do
        if type(b)=="table"and (b.Type=="KeyCode"or b.Type=="UserInputType")and type(b.Name)=="string"then
            local ok,key=pcall(function()return Enum[b.Type][b.Name]end)
            if ok and key and key~=Enum.KeyCode.RightShift and U.Controls[id]then U.Bindings[id]=key;local btn=U.Controls[id].Bind;if btn then btn.Text="["..keyName(key).."]"end end
        end
    end
    for id,entry in pairs(U.Controls)do if entry.Bind and not U.Bindings[id]then entry.Bind.Text="[none]"end end
    if type(data.Scale)=="number"then U.UserScale=math.clamp(data.Scale,.45,1.5);fit()end
    if type(data.Width)=="number"then U.WindowWidth=math.clamp(data.Width,900,2200)end
    if type(data.Height)=="number"then U.WindowHeight=math.clamp(data.Height,300,1600)end;fit()
    if type(data.X)=="number"and type(data.Y)=="number"then U.Panel.Position=UDim2.fromOffset(data.X,data.Y)end
end
U.Number("Config","Window","Interface scale (%)",math.floor(U.UserScale*100),45,150,1,function(n)U.UserScale=n/100;fit()end,3,"WindowScale")
U.Number("Config","Window","Width",1024,900,2200,1,function(n)U.WindowWidth=n;fit()end,3,"WindowWidth")
U.Number("Config","Window","Height",650,300,1600,1,function(n)U.WindowHeight=n;fit()end,3,"WindowHeight")
return U
end
