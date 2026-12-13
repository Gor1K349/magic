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
