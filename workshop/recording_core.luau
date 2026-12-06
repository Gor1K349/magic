-- Pure conversion of explicitly labelled takes. No inference of server gameplay.
local Core={}
local function finite(n) return type(n)=="number" and n==n and math.abs(n)<math.huge end
local function set(s)
    local out={};for key in string.gmatch(s,"[^|]+") do out[key]=true end;return out
end
local fields={
    SFX=set("K_NAME|CANCEL|CLIENT SIDED|END|FADE IN|FADE OUT|GLOBAL|ID|LAST HIT|PROJECTILE TAG|SPEED|START|VOLUME"),
    PARTICLE=set("K_NAME|ACCELERATION|BODY PART|BRIGHTNESS|CANCEL|CANCEL ON INTERRUPT|CANCEL TAG|CLIENT SIDED|COLOR|DRAG|DURATION|EMISSION DIRECTION|EMIT COUNT|FLIPBOOK FRAMERATE|FLIPBOOK MODE|FLIPBOOK SIZE|LAST HIT|LIFETIME|LIGHT EMISSION|LIGHT INFLUENCE|LOCK TO PART|ORIENTATION TYPE|PART SIZE|POSITION|PROJECTILE TAG|RATE|ROT SPEED|ROTATION|RUN IN SERVER|RUN ON SERVER|SHAPE|SHAPE INOUT|SHAPE PARTIAL|SIZE|SPEED|SPREAD ANGLE|SQUASH|TEXTURE|TRANSPARENCY|ZOFFSET"),
    VISUAL=set("K_NAME|ALT COLOR|ALT OPACITY|ALT POSITION|ALT ROTATION|ALT SIZE|ALT SIZE 2|AMOUNT|BODY PART|CAN COLLIDE|CANCEL ON INTERRUPT|CLIENT SIDED|COLOR|EASING DIRECTION|EASING STYLE|EFFECT|LAST HIT|OPACITY|POSITION|PROJECTILE TAG|RELATIVE FROM BRANCH|ROTATION|RUN ON SERVER|SIZE|SIZE 2|TEXTURE|TIME|VISUAL TAG"),
    LOOK=set("K_NAME|TIME|SMOOTHNESS|HORIZONTAL ONLY|LAST HIT|RELATIVE FROM BRANCH|PROJECTILE TAG|CAMERA DIRECTION|GROUNDED"),
}
-- HandicapController.customFX indexes the current SkillDefault.LineItems.VISUAL,
-- replacing both false/nil and the flower sentinel with the native default.
-- Build an independent schema; never retain or mutate the game's defaults.
function Core.fxSchema(items)
    if type(items)~="table" or #items<2 then return nil,"Нет нативной схемы VISUAL" end
    local schema,seen={},{}
    for i,item in ipairs(items) do
        if type(item)~="table" or type(item[1])~="string" or not fields.VISUAL[item[1]] or seen[item[1]] then
            return nil,"Неподдерживаемая нативная схема VISUAL"
        end
        local default=item[3]
        if default~=nil and type(default)~="string" and type(default)~="boolean" and not finite(default) then
            return nil,"Нескалярный default VISUAL"
        end
        seen[item[1]]=true;schema[i]={Name=item[1],Default=default}
    end
    if not seen.EFFECT or not seen.TIME or not seen["PROJECTILE TAG"] then return nil,"Неполная нативная схема VISUAL" end
    return schema
end
function Core.decodeFX(packet,schema,effects)
    if type(packet)~="table" or type(schema)~="table" then return nil,"Нет packed FX или схемы" end
    local out={}
    for i,item in ipairs(schema) do
        local value=packet[i]
        if value=="✿" or not value then value=item.Default end
        out[item.Name]=value
    end
    if packet[#schema+1] then out.RELATIVE=packet[#schema+1] end
    if type(out.EFFECT)~="string" or not effects or not effects[out.EFFECT] then return nil,"Неизвестная функция BuilderFX" end
    return out
end
function Core.slot(meta)
    local kind,phase=meta.Kind,meta.Phase
    assert(kind=="SKILL" or kind=="SPECIAL" or kind=="AWAKENING" or kind=="MELEE" or kind=="CHASE" or kind=="SPAWN","Неизвестный тип слота")
    assert(phase=="BASE" or phase=="AWAKE" or phase=="BOTH","Выбери фазу")
    local function numeric(value,default)
        if value==nil or value=="" then return default end
        return tonumber(value)
    end
    local key=numeric(meta.Key,1)
    if kind=="SKILL" or kind=="MELEE" then assert(finite(key) and key>=1 and key%1==0,"Номер слота — целое число от 1") end
    if kind~="SKILL" and kind~="MELEE" then key=1 end
    local cooldown=numeric(meta.Cooldown,0)
    assert(finite(cooldown) and cooldown>=0,"Некорректный кулдаун")
    local duration=numeric(meta.Duration,60)
    assert(finite(duration) and duration>0,"Длительность авейка должна быть больше 0")
    local name=meta.Name
    if type(name)~="string" or not string.find(name,"%S") then name=kind.." "..key end
    return {Kind=kind,Phase=kind=="AWAKENING" and "BOTH" or phase,Key=key,Name=name,Cooldown=cooldown,Duration=duration}
end
function Core.slotId(meta)
    return meta.Kind..":"..meta.Phase..":"..((meta.Kind=="SKILL" or meta.Kind=="MELEE") and tostring(meta.Key) or "-")
end
function Core.node(kind,data,effect,resolvedSelf)
    if type(data)~="table" or not fields[kind] then return nil,"Нет таблицы параметров" end
    if data.K_NAME and data.K_NAME~=kind then return nil,"Тип параметров не совпал с каналом" end
    if kind=="LOOK" then
        if not finite(data.TIME) or data.TIME<=0 then return nil,"LOOK: нет конечного положительного TIME" end
        if data["RELATIVE FROM BRANCH"] then return nil,"LOOK: исходная точка ветки не восстановлена" end
    end
    -- BuilderFX receives an already resolved actor; it does not read PROJECTILE TAG.
    -- Only the literal nil sentinel on a self-anchored decoded VISUAL is normalised.
    local nilTag=kind=="VISUAL" and data["PROJECTILE TAG"]=="nil" and data.RELATIVE==nil
    -- customSFX/customParticle use the actor supplied by CustomService and do
    -- not resolve PROJECTILE TAG again. Only the recorder's verified self actor
    -- may opt in. A tag on a projectile actor still cannot become a body effect.
    local resolvedTag=resolvedSelf==true and (kind=="PARTICLE" or kind=="SFX")
        and type(data["PROJECTILE TAG"])=="string" and data["PROJECTILE TAG"]~="" and data.RELATIVE==nil
    if kind=="VISUAL" and data.RELATIVE~=nil then return nil,"Отдельная runtime-точка RELATIVE не восстановлена" end
    if data["PROJECTILE TAG"] and data["PROJECTILE TAG"]~="" and not nilTag and not resolvedTag then return nil,"Ссылка на незаписанный снаряд" end
    local out={K_NAME=kind};local count=0
    for key in pairs(fields[kind]) do
        local value=data[key]
        if value~=nil and key~="K_NAME" then
            if type(value)~="string" and type(value)~="boolean" and not finite(value) then return nil,"Нескалярное поле: "..key end
            out[key]=value;count=count+1
        end
    end
    if nilTag or resolvedTag then out["PROJECTILE TAG"]=nil end
    if kind=="SFX" and type(out.ID)~="string" and not finite(out.ID) then return nil,"Нет ID звука" end
    if kind=="PARTICLE" and not out.CANCEL and out.TEXTURE==nil then return nil,"Нет текстуры частиц" end
    if kind=="VISUAL" then
        if type(effect)~="string" or count<2 then return nil,"Распакованная схема FX не подтверждена" end
        if out.EFFECT and out.EFFECT~=effect then return nil,"Имя функции и EFFECT не совпали" end
        out.EFFECT=effect
    end
    -- Native SkillDefault defines LAST HIT as a lookback window in seconds.
    -- The original hit history is absent; this replay uses its recorded self actor.
    local rewrite=out["LAST HIT"]~=nil and out["LAST HIT"]~=-1
    out["LAST HIT"]=-1
    local warnings={}
    if kind=="LOOK" then warnings[#warnings+1]="LOOK: TIME взят из пакета; досрочное удаление runtime-объекта не воспроизведено" end
    if nilTag then warnings[#warnings+1]='Строковый PROJECTILE TAG="nil" удалён из декодированного VISUAL без RELATIVE' end
    if resolvedTag then warnings[#warnings+1]="PROJECTILE TAG удалён только из SFX/PARTICLE с подтверждённым собственным actor; исходный снаряд этим не восстановлен" end
    if rewrite then warnings[#warnings+1]="LAST HIT — окно выбора цели; история попаданий не восстановлена, используется записанный персонаж" end
    return out,nil,#warnings>0 and table.concat(warnings,"; ") or nil
end
function Core.build(takes,encode)
    local latest,order={},{}
    for _,take in ipairs(takes) do
        local id=Core.slotId(take.Meta)
        if not latest[id] then order[#order+1]=id end
        latest[id]=take
    end
    assert(#order>0,"Нет записанных дублей")
    local occupied={}
    for _,id in ipairs(order) do
        local meta=latest[id].Meta
        if meta.Kind~="AWAKENING" then
            local kind=meta.Kind=="SPAWN" and "SKILL" or meta.Kind
            local key=meta.Kind=="SPAWN" and 100 or ((kind=="SKILL" or kind=="MELEE") and meta.Key or "-")
            for _,phase in ipairs({"BASE","AWAKE"}) do
                if meta.Phase==phase or meta.Phase=="BOTH" then
                    local address=kind..":"..phase..":"..key
                    assert(not occupied[address],"Два определения одного слота: "..address.."; отложи лишний дубль")
                    occupied[address]=true
                end
            end
        end
    end
    local output,report={},{OriginalMovesetRecovered=false,GameplayRecovered=false,AnimationNodesRecovered=false,
        PhaseFlagsSource="Native ToolController.ReturnKey/updateVisibility: AWK hides in ult, AWK2 hides outside ult; both flags hide always",
        TimingSource="First observed actor effect/animation; client receive clock, nearest 1/60 second",Slots={}}
    for _,id in ipairs(order) do
        local take=latest[id];local meta=take.Meta
        assert(#take.Rows>0,"В слоте "..meta.Name.." нет преобразуемых команд; сохрани отчёт или перезапиши слот")
        local rows={};for i,row in ipairs(take.Rows) do rows[i]=row end
        table.sort(rows,function(a,b) return a.Time==b.Time and a.Order<b.Order or a.Time<b.Time end)
        local origin=take.Origin or rows[1].Time
        local line,previous,trimmed={},0,0
        for _,row in ipairs(rows) do
            local frame=math.max(previous,math.floor((row.Time-origin)*60+0.5))
            if frame>previous then line[#line+1]={K_NAME="WAIT",TIME=(frame-previous)/60} end
            previous=frame
            local node={};for k,v in pairs(row.Node) do node[k]=v end
            if node.K_NAME=="SFX" then
                local speed=tonumber(node.SPEED) or 1;local start=tonumber(node.START) or 0
                if speed>0 then
                    local limit=start+math.max(0.25,take.Duration-row.Time+3)*speed
                    if (tonumber(node.END) or 500)>limit then node.END=limit;trimmed=trimmed+1 end
                end
            end
            line[#line+1]=node
        end
        local prop={}
        if meta.Phase=="BASE" then prop.AWK=true end
        if meta.Phase=="AWAKE" then prop.AWK2=true end
        -- A shared visible skill uses neither restriction. A startup-only helper
        -- uses both restrictions so it cannot occupy/select a normal input slot.
        if meta.Kind=="SPAWN" then prop.USE=true;prop.AWK=true;prop.AWK2=true end
        local record={NAME=meta.Name,K_NAME=meta.Kind=="SPAWN" and "SKILL" or meta.Kind,
            DATA=encode({Req={},Line=line,Prop=prop})}
        if record.K_NAME=="SKILL" then
            record.KEY=meta.Kind=="SPAWN" and 100 or meta.Key;record.ADD=false;record["TOOL TIP"]=""
            record.COOLDOWN=meta.Cooldown
        elseif record.K_NAME=="SPECIAL" or record.K_NAME=="CHASE" then record.COOLDOWN=meta.Cooldown
        elseif record.K_NAME=="AWAKENING" then
            record.DURATION=meta.Duration;record.DELAY=0
            -- AWK/AWK2 gate ordinary entries; activation itself is not gated.
            record.DATA=encode({Req={},Line=line,Prop={}})
        end
        output[#output+1]=record
        report.Slots[#report.Slots+1]={Id=id,Name=meta.Name,Nodes=#line,Commands=#rows,Take=take.Id,
            PackedFX=take.Counts.FX or 0,DecodedFX=take.Counts.DecodedFX or 0,FXMode=take.FXMode,
            ObservedAnimations=#(take.Animations or {}),AudioEndsBounded=trimmed,Issues=take.Issues}
    end
    return output,report
end
return Core
