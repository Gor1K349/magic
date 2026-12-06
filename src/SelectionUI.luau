-- Selection actions use measured absolute setters; no native tool state is changed.
return function(D,Logic)
    local state,body=D.state,D.body
    local S=makeSelection({live=D.live,gate=D.gate,yield=function()task.wait()end,
        position=function(p)return{p.Position.X,p.Position.Y,p.Position.Z}end,
        read=function(p,k)if k=="Material"then return p.Material.Name elseif k=="Color"then return{p.Color.R,p.Color.G,p.Color.B}else return p[k]end end})
    local function w(class,text,x,y,width,height)return D.widget(body,class,text,x,y,width,height)end
    local function button(text,x,y,width,height,fn)
        local b=w("TextButton",text,x,y,width,height);D.connect(b.MouseButton1Click,D.idle(fn));return b
    end
    local function box(text,hint,x,y,width)
        local b=w("TextBox",text,x,y,width,32);b.PlaceholderText=hint;b.ClearTextOnFocus=false;return b
    end
    local function trim(s)return s:match("^%s*(.-)%s*$")end
    local function number(s,label,minimum,maximum)
        local n=tonumber(trim(s));assert(n and n==n and n>=minimum and n<=maximum,label);return n
    end
    local function triple(s,label,minimum,maximum)
        local a={};for item in string.gmatch(s,"[^,]+")do a[#a+1]=number(item,label,minimum,maximum)end
        assert(#a==3,label);return a
    end
    local types={Part=true,WedgePart=true,TrussPart=true,SpawnLocation=true,Logic=true}
    local scope="Map"
    local scopeButton
    local radius=box("100","Радиус, studs",252,0,242)
    scopeButton=button("Область: вся карта",0,0,244,32,function()
        scope=({Map="Radius",Radius="Build",Build="Map"})[scope]
        scopeButton.Text="Область: "..({Map="вся карта",Radius="радиус от игрока",Build="текущая постройка"})[scope]
    end)
    local y=42
    local names={"Part","WedgePart","TrussPart","SpawnLocation","Logic"}
    local logicNames={};for name in pairs(Logic.Mappings)do logicNames[#logicNames+1]=name end;table.sort(logicNames)
    for _,name in ipairs(logicNames)do names[#names+1]="Logic:"..name end
    for i,key in ipairs(names)do
        local label=key=="Logic"and"Все logic"or key:gsub("Logic:","")
        local b
        b=button((types[key]and"[✓] "or"[ ] ")..label,((i-1)%3)*166,y+math.floor((i-1)/3)*30,160,26,function()
            if key=="Logic"then
                types.Logic=not types.Logic
            else
                types[key]=not types[key]
                if key:sub(1,6)=="Logic:"then
                    -- Individual choices must not be hidden by the all-logic flag.
                    types.Logic=false
                end
            end
            for _,child in ipairs(body:GetChildren())do if child:GetAttribute("SelectionType")then
                local k=child:GetAttribute("SelectionType");local name=k=="Logic"and"Все logic"or k:gsub("Logic:","")
                child.Text=(types[k]and"[✓] "or"[ ] ")..name
            end end
        end)
        b:SetAttribute("SelectionType",key)
    end
    y=y+math.ceil(#names/3)*30+8
    local material=box("","Материал: пусто — любой",0,y,244)
    local rgb=box("","Цвет R,G,B: 0–255",252,y,242);y=y+40
    local transparency=box("","Прозрачность: пусто / 0–1",0,y,244)
    local collide="Any";local collision
    collision=button("Коллизия: любая",252,y,242,32,function()
        collide=({Any="Yes",Yes="No",No="Any"})[collide];collision.Text="Коллизия: "..({Any="любая",Yes="да",No="нет"})[collide]
    end);y=y+40
    local counts=w("TextLabel","Найдено: 0 · выделено: 0",0,y,494,36);counts.BackgroundTransparency=1;y=y+42
    local adornments,previewModel,pendingMove
    local function clearPreview()if previewModel then previewModel:Destroy();previewModel=nil end;pendingMove=nil end
    local function clearHighlights()if adornments then adornments:Destroy();adornments=nil end end
    local function refresh()
        clearPreview();clearHighlights()
        local list=S.List();adornments=Instance.new("Folder");adornments.Name="ZeroJJSSelection";adornments.Parent=workspace
        for i=1,math.min(#list,250)do
            local a=Instance.new("SelectionBox");a.Adornee=list[i];a.Color3=Color3.fromRGB(70,220,255);a.SurfaceTransparency=1;a.LineThickness=0.035;a.Parent=adornments
        end
        counts.Text="Найдено: "..#S.Found.." · выделено: "..#list.." · рамок: "..math.min(#list,250)
        state.selection=S.Selected
    end
    local function find()
        local filter={Types=types,Scope=scope}
        if scope=="Radius"then
            local root=assert(D.player.Character and D.player.Character:FindFirstChild("HumanoidRootPart"),"Персонаж не загружен")
            filter.Center={root.Position.X,root.Position.Y,root.Position.Z};filter.Radius=number(radius.Text,"Укажи радиус 0.1–100000",0.1,100000)
        elseif scope=="Build"then
            filter.BuildParts={}
            for p in pairs(state.currentBuildParts)do if D.live(p)then filter.BuildParts[p]=true else state.currentBuildParts[p]=nil end end
        end
        if trim(material.Text)~=""then assert(Enum.Material[trim(material.Text)],"Неизвестный материал");filter.Material=trim(material.Text)end
        if trim(rgb.Text)~=""then filter.Color=triple(rgb.Text,"Цвет: три числа 0–255",0,255);for i=1,3 do filter.Color[i]=filter.Color[i]/255 end end
        if trim(transparency.Text)~=""then filter.Transparency=number(transparency.Text,"Прозрачность 0–1",0,1)end
        if collide~="Any"then filter.CanCollide=collide=="Yes"end
        return S.Find(D.candidates(),filter)
    end
    button("Найти",0,y,160,34,function()D.run("Поиск блоков",function()find();refresh();return{Found=#S.Found,Selected=#S.List()}end)end)
    button("Выделить",166,y,160,34,function()D.run("Выделение",function()find();S.Change("Replace");refresh();return{Selected=#S.List()}end)end)
    button("Добавить",332,y,162,34,function()D.run("Выделение",function()find();S.Change("Add");refresh();return{Selected=#S.List()}end)end);y=y+42
    button("Снять всё",0,y,160,34,function()S.Change("Clear");refresh()end)
    button("Убрать найденные",166,y,160,34,function()D.run("Снятие выделения",function()find();S.Change("Remove");refresh()end)end)
    button("Инвертировать",332,y,162,34,function()D.run("Инверсия",function()find();S.Change("Invert");refresh()end)end);y=y+44
    local saveName=box("","Имя .autov2 (пусто — авто)",0,y,244)
    button("Сохранить выделенное",252,y,242,32,function()
        local list=S.List();assert(#list>0,"Ничего не выделено")
        local selected={};for _,p in ipairs(list)do selected[p]=true end
        D.save(selected,saveName.Text)
    end);y=y+44
    local propertyNames={"Color","Material","Transparency","CanCollide","CastShadow","Breakable"}
    local propertyIndex=1;local property
    property=button("Свойство: Color",0,y,244,32,function()propertyIndex=propertyIndex%#propertyNames+1;property.Text="Свойство: "..propertyNames[propertyIndex]end)
    local value=box("","RGB / материал / число / true,false",252,y,242);y=y+40
    local function selectedEntries()
        local list=S.List();assert(#list>0,"Ничего не выделено")
        local entries={};for _,p in ipairs(list)do entries[#entries+1]={Part=p,Kind=p.Parent==D.logicRoot and"logic"or"geometry",Name=p.Name,ClassName=p.ClassName}end
        return entries
    end
    button("Применить свойство к выделенному",0,y,494,34,function()
        local entries=selectedEntries();local key=propertyNames[propertyIndex];local text=trim(value.Text)
        local target,argsValue,command=key=="Color"and triple(text,"Color: R,G,B 0–255",0,255)or nil,nil,key
        if key=="Color"then for i=1,3 do target[i]=target[i]/255 end;argsValue=D.color(target)
        elseif key=="Material"then assert(Enum.Material[text],"Неизвестный материал");target=text;argsValue=text
        elseif key=="Transparency"then target=number(text,"Прозрачность 0–1",0,1);argsValue=tostring(target)
        else assert(text=="true"or text=="false","Укажи true или false");target=text=="true";argsValue=target end
        if key=="CanCollide"or key=="CastShadow"then command="Collide"end
        for _,e in ipairs(entries)do
            if e.Kind=="logic"then assert(key=="Color"and Logic.ColorSupported(e.Name),"Свойство "..key.." не подтверждено для logic "..e.Name)end
            if key=="Material"or key=="Breakable"then assert(e.Kind=="geometry","Только обычная геометрия")end
        end
        D.run("Групповое свойство",function()
            for start=1,#entries,48 do
                D.gate();local chunk={}
                for i=start,math.min(start+47,#entries)do local p=entries[i].Part;assert(D.live(p),"Выделенный объект исчез");chunk[#chunk+1]=p end
                local args={n=3,command,chunk,argsValue}
                if command=="Collide"then args={n=4,command,chunk,key=="CastShadow"and true or nil,argsValue}end
                D.apply(key,args,function()
                    for _,p in ipairs(chunk)do
                        if not D.live(p)then return false end
                        local actual
                        if key=="Color"then actual={p.Color.R,p.Color.G,p.Color.B}
                        elseif key=="Material"then actual=p.Material.Name
                        elseif key=="Breakable"then actual=p:IsDescendantOf(D.destructRoot)
                        else actual=p[key]end
                        if not Logic.Equal(actual,target)then return false end
                    end
                    return true
                end)
                D.progress("Изменение свойства",math.min(start+47,#entries),#entries)
            end
            refresh();return{Updated=#entries,Property=key}
        end)
    end);y=y+44
    local attribute=box("","Logic: имя атрибута, например IMG",0,y,244)
    local attributeValue=box("","Значение / JSON для Dict,Boost,Des",252,y,242);y=y+40
    button("Применить атрибут logic (включая I / O)",0,y,494,34,function()
        local entries=selectedEntries();local key=trim(attribute.Text);local text=attributeValue.Text
        assert(key~="","Укажи имя атрибута из сохранения")
        local desired=text
        if key:sub(1,4)=="Flip"then assert(text=="true"or text=="false","Булево: true / false");desired=text=="true"
        elseif key=="Boost"then desired={type="Vector3",values=triple(text,"Boost: X,Y,Z",-100000,100000)}
        elseif key=="Des"then desired={type="CFrame",values=D.decode(text)}end
        -- Asset IDs and channel strings remain exact, including leading zeros.
        local operations={}
        for _,e in ipairs(entries)do
            local p=e.Part;assert(e.Kind=="logic","Выделение содержит обычные детали")
            if key=="I"or key=="O"then
                local input,output=p:GetAttribute("I")or"",p:GetAttribute("O")or""
                operations[#operations+1]={Part=p,Args={n=4,"Inputs",{p},key=="I"and text or input,key=="O"and text or output}}
            else
                assert(Logic.Mappings[e.Name]and Logic.Mappings[e.Name][key],"Атрибут "..key.." недоступен у "..e.Name)
                assert(key~="Dict"or trim(text):sub(1,1)=="{"or trim(text):sub(1,1)=="[","Dict: исходный JSON")
                local expected=desired
                if type(p:GetAttribute(key))=="number"or key=="CD"or key=="Time"or key=="DMG"or key=="OutfitDelay"then
                    expected=number(text,"Для "..key.." требуется конечное число",-1e15,1e15)
                end
                local attrs={[key]=expected}
                if key=="Dict"and e.Name=="Moveset"then
                    assert(type(p:GetAttribute("MoveName"))=="string","Сначала задай MoveName")
                end
                local b={Name=e.Name,ClassName=p.ClassName,WorldCFrame=D.components(p.CFrame),Size={p.Size.X,p.Size.Y,p.Size.Z},Attributes=attrs}
                if e.Name=="Sound"then local core=p:FindFirstChild("Core");local sound=core and core:FindFirstChild("Sound");assert(sound,"Core.Sound отсутствует");b.Sound={SoundId=sound.SoundId,Volume=sound.Volume,RollOffMaxDistance=sound.RollOffMaxDistance,Looped=sound.Looped}end
                Logic.Validate({Format=Logic.Profile.Format,Source={PlaceId=game.PlaceId,PlaceVersion=game.PlaceVersion},Blocks={b},References={}})
                local plans=Logic.Plan(b,CFrame.new())
                local plan;for _,v in ipairs(plans)do if v.Attribute==key then plan=v end end
                assert(plan,"Для атрибута нет подтверждённой команды")
                operations[#operations+1]={Part=p,Plan=plan,Args={n=4,"LogicProp",{p},plan.Command,plan.Value}}
            end
        end
        D.run("Атрибут выделенных logic",function()
            for i,e in ipairs(operations)do
                assert(D.live(e.Part),"Выделенный блок исчез")
                D.apply("Logic "..key,e.Args,function()
                    if not D.live(e.Part)then return false end
                    if e.Plan then return D.logicMatches(e.Part,e.Plan,Logic)end
                    return(e.Part:GetAttribute("I")or"")==e.Args[3]and(e.Part:GetAttribute("O")or"")==e.Args[4]
                end)
                D.progress("Атрибут "..key,i,#operations)
            end
            return{Updated=#operations,Attribute=key}
        end)
    end);y=y+44
    local offset=box("0, 0, 0","Смещение X,Y,Z",0,y,244)
    local rotation=box("0","Поворот Y, градусы",252,y,242);y=y+40
    D.connect(offset.FocusLost,D.idle(clearPreview));D.connect(rotation.FocusLost,D.idle(clearPreview))
    local function prepareMove()
        clearPreview();local entries=selectedEntries()
        local delta=triple(offset.Text,"Смещение: три числа ±100000",-100000,100000)
        local angle=number(rotation.Text,"Угол ±36000",-36000,36000)
        local pivot=Vector3.new()
        for _,e in ipairs(entries)do pivot=pivot+e.Part.Position end;pivot=pivot/#entries
        local shift=CFrame.new(table.unpack(delta))*CFrame.new(pivot)*CFrame.Angles(0,math.rad(angle),0)*CFrame.new(-pivot)
        local plans={}
        for _,e in ipairs(entries)do
            local p=e.Part;e.Before,e.Size,e.After=p.CFrame,p.Size,shift*p.CFrame
            if e.Kind=="logic"then
                local dest=p:FindFirstChild("Dest");local des=p:GetAttribute("Des")
                if des~=nil or dest and dest:IsA("BasePart")then
                    local b={Name=p.Name,ClassName=p.ClassName,WorldCFrame=D.components(p.CFrame),Size={p.Size.X,p.Size.Y,p.Size.Z},Attributes={}}
                    if des~=nil then assert(typeof(des)=="CFrame","Некорректная цель "..p.Name);b.Attributes.Des={type="CFrame",values=D.components(des)}end
                    if dest and dest:IsA("BasePart")then b.Destination=D.components(dest.CFrame)end
                    local bundle={Format=Logic.Profile.Format,Source={PlaceId=game.PlaceId,PlaceVersion=game.PlaceVersion},Blocks={b},References={}}
                    Logic.Validate(bundle)
                    for _,plan in ipairs(Logic.Plan(b,shift))do if plan.Destination or plan.Attribute=="Des"then plans[#plans+1]={Part=p,Plan=plan,BeforeDes=des,BeforeDest=dest and dest:IsA("BasePart")and dest.CFrame or nil}end end
                end
            end
        end
        pendingMove={Entries=entries,Plans=plans,Revision=S.Revision}
        previewModel=Instance.new("Folder");previewModel.Name="ZeroJJSGroupPreview";previewModel.Parent=workspace
        local stride=math.max(1,math.ceil(#entries/300))
        for i=1,#entries,stride do
            local e=entries[i];local p=Instance.new("Part");p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery=true,false,false,false
            p.Transparency,p.Color,p.Material=0.65,Color3.fromRGB(80,240,180),Enum.Material.ForceField
            p.CFrame,p.Size=e.After,e.Size;p.Parent=previewModel
        end
        D.log("Предпросмотр: "..#entries.." объектов. «Применить сдвиг» изменит существующие блоки.")
    end
    button("Предпросмотр сдвига",0,y,244,34,prepareMove)
    button("Применить сдвиг",252,y,242,34,function()
        local pending=assert(pendingMove,"Сначала предпросмотр сдвига")
        assert(pending.Revision==S.Revision,"Выделение изменилось; обнови предпросмотр")
        D.run("Сдвиг выделенного",function()
            for _,e in ipairs(pending.Entries)do assert(D.live(e.Part)and D.poseMatches(e.Part,e.Before,{e.Size.X,e.Size.Y,e.Size.Z}),"Объект изменился; обнови предпросмотр")end
            for _,e in ipairs(pending.Plans)do
                local dest=e.Part:FindFirstChild("Dest")
                assert(e.Part:GetAttribute("Des")==e.BeforeDes and(not e.BeforeDest or dest and dest.CFrame==e.BeforeDest),"Цель logic изменилась; обнови предпросмотр")
            end
            for start=1,#pending.Entries,48 do
                local chunk={}
                for i=start,math.min(start+47,#pending.Entries)do local e=pending.Entries[i];assert(D.live(e.Part)and D.poseMatches(e.Part,e.Before,{e.Size.X,e.Size.Y,e.Size.Z}),"Объект изменён во время сдвига");chunk[#chunk+1]={e.Part,e.After,e.Size}end
                D.apply("Move",{n=2,"Move",chunk},function()for _,e in ipairs(chunk)do if not D.poseMatches(e[1],e[2],{e[3].X,e[3].Y,e[3].Z})then return false end end;return true end)
                D.progress("Сдвиг группы",math.min(start+47,#pending.Entries),#pending.Entries)
            end
            for _,e in ipairs(pending.Plans)do
                local p=e.Plan;D.apply("Logic destination",{n=4,"LogicProp",{e.Part},p.Command,p.Value},function()return D.logicMatches(e.Part,p,Logic)end)
            end
            clearPreview();refresh();return{Moved=#pending.Entries}
        end)
    end);y=y+42
    button("Убрать предпросмотр",0,y,244,34,clearPreview)
    button("Проверить дубликаты",252,y,242,34,function()
        D.run("Поиск совпадающих блоков",function()
            local entries=selectedEntries()
            local groups=S.Duplicates(entries,function(e)
                local p=e.Part
                return D.encode({e.Kind,e.Name,e.ClassName,D.components(p.CFrame),{p.Size.X,p.Size.Y,p.Size.Z},p:IsA("Part")and p.Shape.Name or""})
            end)
            local report={Definition="Exact same kind/name/class/pose/size/shape; overlapping blocks can be intentional",Groups={},Objects=0}
            S.Found={}
            for _,group in ipairs(groups)do
                local row={Count=#group,ClassName=group[1].ClassName,Name=group[1].Name,CFrame=D.components(group[1].CFrame)}
                report.Groups[#report.Groups+1]=row
                for _,p in ipairs(group)do S.Found[#S.Found+1]=p;report.Objects=report.Objects+1 end
            end
            D.write("zero_jjs_selection_problems.json",D.encode(report));S.Change("Replace");refresh()
            D.log("Совпадений: "..#groups.." групп / "..report.Objects.." объектов. Найденные можно выделить; ничего не удалено.")
            return report
        end)
    end);y=y+44
    local hint=w("TextLabel","Выделение zero отдельно от штатного редактора. Радиус — от центра блока. Рамок ≤250, выбор без лимита. Пропуски и отсутствующие объекты проверяются во вкладке Compare. Сохранение учитывает Copy Logic Blocks.",0,y,494,80);hint.BackgroundTransparency=1
    body.CanvasSize=UDim2.fromOffset(0,y+90)
    state.selection=S.Selected
    return{ClearPreview=clearPreview,Release=function()clearPreview();clearHighlights()end,Selection=S}
end
