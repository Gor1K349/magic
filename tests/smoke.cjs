const fs=require('node:fs'),path=require('node:path');
const root=path.resolve(__dirname,'..');
const fengari=process.env.FENGARI_DIR || path.dirname(require.resolve('fengari/package.json'));
const lua=require(fengari+'/src/lua.js'),laux=require(fengari+'/src/lauxlib.js');
const{to_luastring,to_jsstring}=require(fengari+'/src/fengaricore.js');
const L=laux.luaL_newstate();
for(const[n,f,e]of[['_G','lbaselib','luaopen_base'],['string','lstrlib','luaopen_string'],['table','ltablib','luaopen_table'],['math','lmathlib','luaopen_math']]){
    laux.luaL_requiref(L,to_luastring(n),require(fengari+'/src/'+f+'.js')[e],1);lua.lua_pop(L,1);
}
function push(v){
    if(v===null||v===undefined)return lua.lua_pushnil(L);
    if(typeof v==='boolean')return lua.lua_pushboolean(L,v);
    if(typeof v==='number')return lua.lua_pushnumber(L,v);
    if(typeof v==='string')return lua.lua_pushstring(L,to_luastring(v));
    lua.lua_newtable(L);
    for(let[k,x]of Object.entries(v)){if(Array.isArray(v))lua.lua_pushinteger(L,+k+1);else lua.lua_pushstring(L,to_luastring(k));push(x);lua.lua_settable(L,-3);}
}
function fromLua(index){
    index=lua.lua_absindex(L,index);
    switch(lua.lua_type(L,index)){
        case lua.LUA_TNIL:return null;
        case lua.LUA_TBOOLEAN:return lua.lua_toboolean(L,index);
        case lua.LUA_TNUMBER:return lua.lua_tonumber(L,index);
        case lua.LUA_TSTRING:return to_jsstring(lua.lua_tolstring(L,index));
        case lua.LUA_TTABLE:{
            const object={};let count=0,max=0,array=true;
            lua.lua_pushnil(L);
            while(lua.lua_next(L,index)){
                const k=fromLua(-2);object[k]=fromLua(-1);count++;
                if(typeof k!=='number'||k<1||k%1!==0)array=false;else max=Math.max(max,k);
                lua.lua_pop(L,1);
            }
            if(array&&max===count)return Array.from({length:max},(_,i)=>object[i+1]);
            return Object.fromEntries(Object.keys(object).sort().map(k=>[k,object[k]]));
        }
        default:throw Error('Unsupported Lua bridge type');
    }
}
const data=JSON.parse(fs.readFileSync(process.argv[2] || path.join(__dirname,'fixture.autov2'),'utf8'));
push(JSON.parse(fs.readFileSync(path.join(__dirname,'geometry-3695.json'),'utf8')));lua.lua_setglobal(L,to_luastring('GEOMETRY'));
// Cover captured editability fields absent from the older geometry-only save.
for(let i=0;i<data.Parts.length;i++){
    data.Parts[i].Breakable=i<19;data.Parts[i].CastShadow=i%3!==0;
    if(data.Parts[i].ClassName==='SpawnLocation')data.Parts[i].Neutral=false;
}
push(data);lua.lua_setglobal(L,to_luastring('DATA'));
push({Parts:data.Parts.length,LogicBlocks:data.LogicBlocks.Blocks.length,Dicts:data.LogicBlocks.Blocks.filter(b=>b.Attributes.Dict!==undefined).length});lua.lua_setglobal(L,to_luastring('EXPECT'));
for(const[name,fn]of[['DECODE',s=>JSON.parse(s)],['ENCODE',v=>JSON.stringify(v)]]){
    lua.lua_pushjsfunction(L,()=>{try{const arg=fromLua(1);push(fn(arg));return 1}catch(e){return laux.luaL_error(L,to_luastring(e.message))}});
    lua.lua_setglobal(L,to_luastring(name));
}
const src=name=>fs.readFileSync(path.join(root,'src',name+'.luau'),'utf8');
const runtime=src('Runtime');
const geometryReadback=runtime.slice(runtime.indexOf('local function geometryMatches('),runtime.indexOf('Journal=makeCheckpoint('));
const fixture=String.raw`
local CF={};CF.__index=CF
local function cf(v)return setmetatable({type="CFrame",values=v},CF)end
function CF.__mul(a,b)
    local aa,bb=a.values,b.values;local c={}
    for i=0,2 do
        c[i+1]=aa[i+1]
        for k=0,2 do c[i+1]=c[i+1]+aa[4+i*3+k]*bb[k+1]end
        for j=0,2 do local n=0;for k=0,2 do n=n+aa[4+i*3+k]*bb[4+k*3+j]end;c[4+i*3+j]=n end
    end
    return cf(c)
end
local transform=cf({102,-35,7,0,0,-1,0,1,0,1,0,0})
local Logic=PROFILE({decode=DECODE,compress=function(s)return "Z:"..s end,cf=cf,vec=function(v)return {type="Vector3",values=v}end})
`+geometryReadback+String.raw`
assert(not Logic.Equal(6494549693,6494549694),"Large numeric IDs were compared with a relative tolerance")
local D,commands,parts,logic,nativeCalls={},0,{},{},{}
D.cf=cf;D.vec=function(v)return{type="Vector3",values=v}end;D.color=function(v)return{type="Color3",values=v}end
D.pack=function(v)return v end;D.gate=function()end;D.await=function(f)return f()end
D.encode=ENCODE;D.valueKey=ENCODE;D.batchSize=function()return 48 end
D.materialExists=function()return true end;D.isBreakable=function(p)return p.Breakable end
D.poseMatches=function(p,pose,size)return Logic.Equal(p.CFrame,pose)and Logic.Equal(p.Size,size)end
local progressEvents={}
D.progress=function(phase,i,n)progressEvents[#progressEvents+1]={Phase=phase,Done=i,Total=n}end
D.decalMatches=function(p,d)return p.ClassName=="SpawnLocation"and d.Texture=="rbxasset://textures/SpawnLocation.png"end
D.createMany=function(requests)
    local result={}
    for _,r in ipairs(requests)do
        local p={Name=r.Name,ClassName=r.ClassName,CFrame=r.CFrame,Attributes={},Sound={},Events={}}
        function p:GetAttribute(k)return self.Attributes[k]end
        result[#result+1]=p
        if r.Kind=="geometry"then parts[#parts+1]=p else logic[#logic+1]=p end
    end
    return result
end
D.logicMatches=function(p,plan,L)
    if plan.SoundProperty then return L.Equal(p.Sound[plan.SoundProperty],plan.Expected)end
    if plan.Destination then return L.Equal(p.Destination,plan.Value)end
    if plan.Attribute=="Des"then return L.Equal(p.Attributes.Des,plan.Value)end
    if plan.Attribute=="Dict"then return L.Equal(DECODE(p.Attributes.Dict),DECODE(plan.Expected))end
    return L.Equal(p.Attributes[plan.Attribute],plan.Expected)
end
D.verifyReferences=function(bundle,objects)
    local ids={};for i,b in ipairs(bundle.Blocks)do ids[b.SourceId]=objects[i]end
    for _,r in ipairs(bundle.References)do assert(ids[r.TargetSourceId].Attributes.MoveNameFt==r.Name)end
end
D.apply=function(label,args,verify)
    commands=commands+1
    local command,selection,key,value=args[1],args[2],args[3],args[4]
    nativeCalls[command]=(nativeCalls[command]or 0)+1
    if command=="LogicProp"then
        for _,p in ipairs(selection)do assert(p.Name==selection[1].Name,"Mixed-type LogicProp selection")end
        local event=progressEvents[#progressEvents]
        assert(event and string.find(event.Phase,"Заполнение ID",1,true),"Settings progress starts too late")
    end
    if command=="Move"then for _,v in ipairs(selection)do v[1].CFrame,v[1].Size=v[2],v[3].values end
    else for _,p in ipairs(selection)do
        if command=="Color"then p.Color=key
        elseif command=="Material"then p.Material={Name=key}
        elseif command=="Transparency"then p.Transparency=tonumber(key)
        elseif command=="Collide"then if key==true then p.CastShadow=value else p.CanCollide=value end
        elseif command=="Breakable"then p.Breakable=key
        elseif command=="Neutral"then p.Neutral=key
        elseif command=="Inputs"then p.Attributes.I,p.Attributes.O=key,value
        elseif command=="LogicProp"then
            p.Events[#p.Events+1]=key
            if key=="Dict"then assert(#selection==1);assert(value:sub(1,2)=="Z:");p.Attributes.Dict=value:sub(3)
            elseif key=="Destination"then p.Attributes.Des=value;p.Destination=value
            elseif key=="SoundId"then p.Sound.SoundId="rbxassetid://"..value
            elseif key=="SoundVol"then p.Sound.Volume=tonumber(value)
            elseif key=="SoundRange"then p.Sound.RollOffMaxDistance=tonumber(value)
            elseif key=="SoundLoop"then p.Sound.Looped=value
            else
                local found=false
                for attribute,cmd in pairs(Logic.Mappings[p.Name])do if cmd==key then
                    if attribute=="IMG"or attribute=="MoveName"or attribute=="MoveNameFt"or attribute=="ToolTip"then p.Attributes[attribute]=value
                    else p.Attributes[attribute]=type(value)=="string"and tonumber(value)or value end
                    found=true;break
                end end
                assert(found,"Unknown command "..key)
            end
        else error("Unexpected command "..command)end
    end end
    assert(verify(),"Mock acknowledgment failed: "..label)
end
local T=TRANSFER(D,Logic)
local result=T.Build(DATA,transform,true)
assert(result.Success and result.Parts==EXPECT.Parts and result.LogicBlocks==EXPECT.LogicBlocks)
assert(result.SettingsVerified==result.SettingsExpected and result.SettingsExpected>0)
assert(progressEvents[#progressEvents].Phase=="Финальная проверка свойств")
local dictionaryCount=0
for i,b in ipairs(DATA.LogicBlocks.Blocks)do
    local p=logic[i]
    assert(p.Attributes.I==(b.Attributes.I or"")and p.Attributes.O==(b.Attributes.O or""))
    if b.Attributes.Dict then assert(p.Attributes.Dict==b.Attributes.Dict);assert(p.Events[#p.Events]=="Dict");dictionaryCount=dictionaryCount+1 end
end
assert(dictionaryCount==EXPECT.Dicts)
for i,p in ipairs(parts)do
    assert(p.Breakable==DATA.Parts[i].Breakable)
    assert(p.CastShadow==DATA.Parts[i].CastShadow)
    if p.ClassName=="SpawnLocation"then assert(p.Neutral==false)end
end
local batchCommands=commands
-- The same real map in Normal must have identical results, with more calls.
D.batchSize=function()return 1 end
commands=0;parts={};logic={}
local normal=T.Build(DATA,transform,true)
assert(normal.Success and commands>batchCommands)
local normalCommands=commands
-- Audit the full map without issuing any native commands, including overlaps.
local auditCandidates={}
for i,p in ipairs(parts)do auditCandidates[#auditCandidates+1]={Part=p,Kind="geometry",Name=p.Name,ClassName=p.ClassName,Tag="test|g:"..i}end
for i,p in ipairs(logic)do auditCandidates[#auditCandidates+1]={Part=p,Kind="logic",Name=p.Name,ClassName=p.ClassName,Tag="test|l:"..i}end
D.position=function(v)local a=v.CFrame and v.CFrame.values or v.values;return {a[1],a[2],a[3]}end
D.near=function(p,pose)local a,b=p.CFrame.values,pose.values;return math.abs(a[1]-b[1])<0.025 and math.abs(a[2]-b[2])<0.025 and math.abs(a[3]-b[3])<0.025 end
D.geometryRead=function(p,key)if key=="Color"then return p.Color.values elseif key=="Material"then return p.Material.Name else return p[key]end end
D.logicRead=function(p,plan)if plan.SoundProperty then return p.Sound[plan.SoundProperty]else return p.Attributes[plan.Attribute]end end
local reconciler=RECONCILE(D,Logic)
local audit=reconciler.Scan(DATA,transform,true,auditCandidates,{Token="test"})
assert(audit.Counts.Matched==EXPECT.Parts+EXPECT.LogicBlocks and audit.Counts.Differences==0)
assert(commands==normalCommands,"Audit issued native writes")
-- Settings-only uses the existing logic instances and issues no geometry moves.
local existingParts,existingLogic=parts,logic
local oldApply=D.apply
D.apply=function(label,args,verify)assert(args[1]~="Move","Settings-only moved geometry");return oldApply(label,args,verify)end
D.acquire=function(requests)
    local result={}
    for i,r in ipairs(requests)do assert(r.Kind=="logic");result[i]=existingLogic[r.SourceIndex]end
    return result
end
local settingsOnly=T.Build(DATA,transform,true,{SettingsOnly=true})
assert(settingsOnly.Success and settingsOnly.Parts==0 and settingsOnly.LogicBlocks==EXPECT.LogicBlocks)
assert(parts==existingParts and logic==existingLogic)
D.apply=oldApply;D.acquire=nil
-- Resume reuses acknowledged slots; only genuinely missing slots are created.
table.remove(parts,#parts);table.remove(logic,#logic)
local reused,createdOnResume={},0
D.reused=function(p)return reused[p]end
D.acquire=function(requests)
    local result={}
    for i,r in ipairs(requests)do
        local pool=r.Kind=="geometry"and parts or logic
        local existing=pool[r.SourceIndex]
        if existing then result[i]=existing;reused[existing]=true
        else result[i]=D.createMany({r})[1];createdOnResume=createdOnResume+1 end
    end
    return result
end
D.apply=function(label,args,verify)
    if label=="Disconnect inputs"then for _,p in ipairs(args[2])do assert(not reused[p],"Resume disconnected a completed block")end end
    return oldApply(label,args,verify)
end
local resumed=T.Build(DATA,transform,true,{Resume=true})
assert(resumed.Success and createdOnResume==2 and #parts==EXPECT.Parts and #logic==EXPECT.LogicBlocks)
D.acquire=nil;D.reused=nil;D.apply=oldApply
-- A user edit after successful setters is reported, never a deletion trigger.
local priorReferences=D.verifyReferences
D.verifyReferences=function(bundle,objects)
    priorReferences(bundle,objects)
    for _,p in ipairs(objects)do if p.Name=="Sound"then p.Sound.RollOffMaxDistance=777;break end end
end
parts={};logic={}
local edited=T.Build(DATA,transform,true)
assert(not edited.Success and edited.CompletedWithChanges and #edited.Changes==1)
assert(edited.Changes[1].Name=="Sound"and edited.Changes[1].Property=="SoundRange")
assert(#parts==EXPECT.Parts and #logic==EXPECT.LogicBlocks)
D.verifyReferences=priorReferences
-- Unknown settings, classes, unsupported decals and drift fail before creates.
local beforeParts=#parts
DATA.Parts[1].Reflectance=0.1
assert(not pcall(T.Build,DATA,transform,true));assert(#parts==beforeParts)
DATA.Parts[1].Reflectance=0
DATA.Parts[1].ClassName="MeshPart"
assert(not pcall(T.Build,DATA,transform,true));assert(#parts==beforeParts)
DATA.Parts[1].ClassName="Part"
DATA.LogicBlocks.Source.PlaceVersion=3696
assert(not pcall(T.Build,DATA,transform,true));assert(#parts==beforeParts)
DATA.LogicBlocks.Source.PlaceVersion=3695
local priorTexture=DATA.Decals[1].Texture;DATA.Decals[1].Texture="custom"
assert(not pcall(T.Build,DATA,transform,true));assert(#parts==beforeParts)
DATA.Decals[1].Texture=priorTexture
-- Partial builds retain original source indices, spawn parents and logic links.
local originalData=ENCODE(DATA)
DATA.Parts[1].ClassName="MeshPart";DATA.Parts[2].Shape="Ball";DATA.Parts[3].Reflectance=0.1
DATA.Decals[#DATA.Decals+1]={PartIndex=2,Texture="custom",Face="Top"}
DATA.Decals[#DATA.Decals+1]={PartIndex=4,Texture="custom",Face="Top"}
local unchanged=ENCODE(DATA)
local _,partialPlan=T.Validate(DATA,{SkipUnsupportedParts=true})
assert(partialPlan.SkippedParts==3 and partialPlan.SkippedDecals==2 and partialPlan.Parts==EXPECT.Parts-3)
assert(not partialPlan.Geometry[1]and partialPlan.Geometry[4])
local checked=false
D.preflight=function(plan)assert(plan.SkippedParts==3);checked=true end
local createMany=D.createMany
local slots={}
D.createMany=function(requests)
    assert(checked,"Creation preceded preflight")
    for _,r in ipairs(requests)do if r.Kind=="geometry"then assert(r.SourceIndex>3 and r.Key=="g:"..r.SourceIndex)end end
    local created=createMany(requests)
    for i,r in ipairs(requests)do slots[r.Key]=created[i]end
    return created
end
parts={};logic={}
local partial=T.Build(DATA,transform,true,{SkipUnsupportedParts=true})
assert(partial.Success and partial.Partial and partial.SkippedParts==3 and partial.SkippedDecals==2)
assert(#parts==EXPECT.Parts-3 and #logic==EXPECT.LogicBlocks and slots["g:4"]and not slots["g:1"])
assert(ENCODE(DATA)==unchanged,"Filtering changed saved source records or decal indices")
local partialCandidates={}
for key,p in pairs(slots)do partialCandidates[#partialCandidates+1]={Part=p,Kind=key:sub(1,1)=="g"and"geometry"or"logic",Name=p.Name,ClassName=p.ClassName,Tag="partial|"..key}end
local beforeAudit=commands
local partialAudit=reconciler.Scan(DATA,transform,true,partialCandidates,{Token="partial",Geometry=partialPlan.Geometry,Skipped=partialPlan.Skipped})
assert(partialAudit.Counts.Matched==EXPECT.Parts-3+EXPECT.LogicBlocks and partialAudit.Counts.Differences==0)
assert(not partialAudit.Matches["g:1"]and partialAudit.Matches["g:4"].Status=="Matched"and commands==beforeAudit)
assert(#reconciler.Report(partialAudit).Skipped==5)
-- Resume requests the same g:N keys and never recreates skipped geometry.
slots["g:5"]=nil;slots["l:1"]=nil
local createdMissing=0
D.acquire=function(requests)
    local result={}
    for i,r in ipairs(requests)do
        if slots[r.Key]then result[i]=slots[r.Key]
        else assert(r.Key=="g:5"or r.Key=="l:1");result[i]=D.createMany({r})[1];createdMissing=createdMissing+1 end
    end
    return result
end
local partialResume=T.Build(DATA,transform,true,{Resume=true,SkipUnsupportedParts=true})
assert(partialResume.Success and createdMissing==2 and partialResume.SkippedParts==3)
D.acquire=nil
local createdBefore=#parts+#logic
DATA.Parts[4].Size[1]=0
assert(not pcall(T.Build,DATA,transform,true,{SkipUnsupportedParts=true}))
assert(#parts+#logic==createdBefore,"Malformed geometry sent a Create")
DATA=DECODE(unchanged)
DATA.LogicBlocks.Blocks[1].Name="UnknownLogic"
assert(not pcall(T.Build,DATA,transform,true,{SkipUnsupportedParts=true}))
assert(#parts+#logic==createdBefore,"Unsupported logic was partially connected")
DATA=DECODE(originalData);D.createMany=createMany;D.preflight=nil
-- Regression: the reported Dummy 32 DMG=inf must load and build in partial mode.
local regression={UseWorldCoordinates=true,Parts={DATA.Parts[1]},Decals={},LogicBlocks={Format="ZeroPhysicalLogicV1",Source={PlaceId=9391468976,PlaceVersion=3695},Blocks={},References={}}}
for i=1,32 do
    local pose={i*1000,0,0,1,0,0,0,1,0,0,0,1}
    regression.LogicBlocks.Blocks[i]={SourceId=i,Name="Not",ClassName="Part",WorldCFrame=pose,Size={1,1,1},Attributes={I="001",O="002"}}
end
local blocks=regression.LogicBlocks.Blocks
blocks[32].Name="Dummy";blocks[32].Attributes.DMG={type="nonfinite-number",value="inf"};blocks[32].Attributes.Shirt=321;blocks[32].Attributes.MoveNameFt="kept";blocks[32].Attributes.Flip=true
blocks[31].Name="NPC";blocks[31].Attributes.DMG={type="nonfinite-number",value="-inf"}
blocks[30].Attributes.FutureSetting="captured"
blocks[29].Name="Sound";blocks[29].Sound={SoundId="rbxassetid://123",Volume={type="nonfinite-number",value="nan"},RollOffMaxDistance=10,Looped=false}
blocks[28].Name="Moveset";blocks[28].Attributes.MoveName=false;blocks[28].Attributes.Dict="{}";blocks[28].Attributes.CD=3
local rawRegression=ENCODE(regression)
assert(not pcall(T.Validate,regression))
local _,prepared=T.Validate(regression,{SkipUnsupportedParts=true})
assert(prepared.SkippedSettings==6 and prepared.SkippedParts==0)
assert(prepared.LogicBundle.Blocks[32].Attributes.DMG==nil and blocks[32].Attributes.DMG.value=="inf")
local skippedDummy=false
for _,entry in ipairs(prepared.Skipped)do if entry.Index==32 then assert(entry.Attribute=="DMG"and entry.Value.value=="inf");skippedDummy=true end end
assert(skippedDummy)
parts={};logic={}
local applyNormal=D.apply
D.apply=function(label,args,verify)
    assert(not(args[1]=="LogicProp"and args[3]=="Damage"),"Unsupported health reached native setter")
    return applyNormal(label,args,verify)
end
local repaired=T.Build(regression,transform,true,{SkipUnsupportedParts=true})
assert(repaired.Success and repaired.Partial and repaired.SkippedSettings==6 and #logic==32)
assert(logic[32].Name=="Dummy"and logic[32].Attributes.Shirt==321 and logic[32].Attributes.MoveNameFt=="kept"and logic[32].Attributes.Flip==true)
assert(logic[32].Attributes.I=="001"and logic[32].Attributes.O=="002"and logic[32].Attributes.DMG==nil)
assert(logic[29].Sound.RollOffMaxDistance==10 and logic[29].Sound.Looped==false and logic[29].Sound.Volume==nil)
assert(ENCODE(regression)==rawRegression,"Partial logic validation rewrote source values")
local rparts,rlogic=parts,logic
logic[32].Attributes.DMG=42
D.acquire=function(requests)local result={};for i,r in ipairs(requests)do result[i]=assert((r.Kind=="geometry"and rparts or rlogic)[r.SourceIndex])end;return result end
D.apply=function(label,args,verify)assert(args[1]~="Move");return applyNormal(label,args,verify)end
local settings=T.Build(regression,transform,true,{SettingsOnly=true,SkipUnsupportedParts=true})
assert(settings.Success and settings.SkippedSettings==6 and logic[32].Attributes.DMG==42)
D.apply=applyNormal;D.acquire=nil
local selectedCandidates={}
for _,p in ipairs(parts)do selectedCandidates[#selectedCandidates+1]={Part=p,Kind="geometry",Name=p.Name,ClassName=p.ClassName}end
for _,p in ipairs(logic)do selectedCandidates[#selectedCandidates+1]={Part=p,Kind="logic",Name=p.Name,ClassName=p.ClassName}end
local readOnlyBefore=commands
local selective=reconciler.Scan(regression,transform,true,selectedCandidates,{Geometry=prepared.Geometry,LogicBundle=prepared.LogicBundle,Skipped=prepared.Skipped})
assert(selective.Counts.Matched==33 and selective.Counts.Differences==0 and commands==readOnlyBefore)
assert(#reconciler.Report(selective).Skipped==6 and selective.Matches["l:32"].Part==logic[32])
-- Native timeout regression: rejected NPC Shirt/Pants are skipped per target.
blocks[30].Name="NPC";blocks[30].Attributes.Shirt="11217133426"
blocks[31].Attributes.Shirt="11217133426";blocks[31].Attributes.Pants="11217133426"
local rawWithClothes=ENCODE(regression)
local nativeCreate=D.createMany
D.createMany=function(requests)
    local result=nativeCreate(requests)
    for i,r in ipairs(requests)do result[i].SourceId=r.Record.SourceId end
    return result
end
local taggedCreate=D.createMany
local warnings,mode,cancelled={},"clothes",false
local operationWarnings=0
local gateOriginal=D.gate
D.gate=function()assert(not cancelled,"cancelled")end
D.live=function(p)return p.Alive~=false end
D.preflight=function()operationWarnings=0 end
D.skipped=function(entry,total)warnings[#warnings+1]=entry;operationWarnings=operationWarnings+1;assert(total>=operationWarnings)end
local function nativeApply(label,args,verify,allow)
    local property=args[1]=="LogicProp"and args[3]
    local clothes=(property=="Shirt"or property=="Pants")and args[2][1].Name=="NPC"
    local registry=mode=="registry"and property=="MoveNameFt"
    local moveset=mode=="moveset"and args[2][1].Name=="Moveset"
    if moveset and property=="Dict"then error("Dependent Dict reached native setter")end
    if clothes or registry or(moveset and property=="MoveName")then
        for _,p in ipairs(args[2])do
            local reject=(clothes and p.SourceId==31 and(mode=="clothes"or mode=="cancel"or mode=="disappeared"))or(registry and p.SourceId==31)or(moveset and property=="MoveName")
            if not reject then p.Attributes[property]=args[4]
            elseif mode=="cancel"then cancelled=true
            elseif mode=="disappeared"then p.Alive=false end
        end
        if verify()then return end
        assert(allow,"strict unconfirmed setter")
        return false,{Reason="Modeled bounded-retry timeout"}
    end
    return applyNormal(label,args,verify)
end
D.apply=nativeApply;parts={};logic={}
local rejected=T.Build(regression,transform,true,{SkipUnsupportedParts=true})
assert(rejected.Success and rejected.Partial and rejected.UnconfirmedSettings==2 and rejected.SkippedDuringBuild==2 and rejected.SkippedSettings==8)
assert(rejected.SettingsVerified+2==rejected.SettingsExpected and rejected.SettingsProcessed==rejected.SettingsExpected)
assert(logic[30].Attributes.Shirt=="11217133426"and logic[31].Attributes.Shirt==nil)
assert(logic[31].Attributes.I=="001"and logic[31].Attributes.O=="002"and #rejected.Changes==0)
assert(#warnings==2 and warnings[1].Index==31 and warnings[1].Attribute=="Shirt"and warnings[1].Actual.Type=="nil")
assert(warnings[2].Attribute=="Pants"and warnings[1].Value=="11217133426")
assert(ENCODE(regression)==rawWithClothes)
-- Resume reuses all objects; settings-only never creates or moves geometry.
local keptParts,keptLogic=parts,logic
D.acquire=function(requests)local result={};for i,r in ipairs(requests)do result[i]=assert((r.Kind=="geometry"and keptParts or keptLogic)[r.SourceIndex])end;return result end
D.reused=function()return true end
D.createMany=function()error("Resume/Only settings created a duplicate")end
local resumedWithSkips=T.Build(regression,transform,true,{Resume=true,SkipUnsupportedParts=true})
assert(resumedWithSkips.Success and resumedWithSkips.UnconfirmedSettings==2)
D.apply=function(label,args,verify,allow)assert(args[1]~="Move");return nativeApply(label,args,verify,allow)end
assert(T.Build(regression,transform,true,{SettingsOnly=true,SkipUnsupportedParts=true}).UnconfirmedSettings==2)
D.acquire=nil;D.reused=nil;D.createMany=taggedCreate;D.apply=nativeApply
local strict={UseWorldCoordinates=true,Parts={},Decals={},LogicBlocks={Format="ZeroPhysicalLogicV1",Source=regression.LogicBlocks.Source,References={},Blocks={{SourceId=31,Name="NPC",ClassName="Part",WorldCFrame=blocks[31].WorldCFrame,Size={1,1,1},Attributes={Shirt="11217133426"}}}}}
assert(not pcall(T.Build,strict,transform,true),"Strict native failure was swallowed")
mode="cancel";cancelled=false;local beforeWarnings=#warnings
assert(not pcall(T.Build,strict,transform,true,{SkipUnsupportedParts=true})and #warnings==beforeWarnings)
cancelled=false;mode="disappeared"
assert(not pcall(T.Build,strict,transform,true,{SkipUnsupportedParts=true})and #warnings==beforeWarnings)
mode="registry";blocks[31].Attributes.MoveNameFt="registry-name";regression.LogicBlocks.References={{TargetSourceId=31,Name="registry-name"}}
assert(not pcall(T.Build,regression,transform,true,{SkipUnsupportedParts=true}),"Required CustomChar name timeout was skipped")
regression.LogicBlocks.References={};blocks[31].Attributes.MoveNameFt=nil
mode="moveset";blocks[28].Attributes.MoveName="Custom"
local dependency=T.Build(regression,transform,true,{SkipUnsupportedParts=true})
assert(dependency.Success and dependency.UnconfirmedSettings==1 and dependency.SkippedDuringBuild==2)
blocks[28].Attributes.MoveName=false
D.apply=applyNormal;D.createMany=nativeCreate;D.live=nil;D.skipped=nil;D.preflight=nil;D.gate=gateOriginal
blocks[32].Attributes.MoveNameFt=false;regression.LogicBlocks.References={{Name="kept",TargetSourceId=32}}
assert(not pcall(T.Validate,regression,{SkipUnsupportedParts=true}),"Skipped mandatory registry name left an invalid CustomChar link")
blocks[32].Attributes.MoveNameFt="kept";regression.LogicBlocks.References={}
blocks[32].Attributes.I=true
assert(not pcall(T.Validate,regression,{SkipUnsupportedParts=true}),"Malformed channels were silently dropped")
blocks[32].Attributes.I="001";blocks[32].Size[1]=0
assert(not pcall(T.Validate,regression,{SkipUnsupportedParts=true}),"Invalid root size was silently accepted")
D.apply=applyNormal
-- Replay the measured geometry contract through the real transfer engine.
do
    local shapeData={UseWorldCoordinates=true,Parts={DECODE(ENCODE(GEOMETRY.Cases[1].Final)),DECODE(ENCODE(GEOMETRY.Cases[2].Final))},Decals={}}
    local originalShapes=ENCODE(shapeData)
    local constructorByName={}
    for _,sample in ipairs(GEOMETRY.Cases)do constructorByName[sample.CreateName]=sample end
    local objects,creates={},0
    local nativeCreate=D.createMany
    D.createMany=function(requests)
        local result={}
        for i,r in ipairs(requests)do
            local sample=assert(constructorByName[r.Name],"Unmeasured geometry Create name: "..r.Name)
            local v=r.CFrame.values
            local p={Name=r.Name,ClassName=sample.ClassName,Parent=true,CFrame=cf({v[1],v[2],v[3],1,0,0,0,1,0,0,0,1}),Size=sample.InitialSize,Attributes={},Sound={},Events={}}
            p.Style=sample.Final.TrussStyle and{Name=sample.Final.TrussStyle}or nil
            result[i]=p;objects[r.SourceIndex]=p;creates=creates+1
        end
        return result
    end
    D.geometryMatches=geometryMatches
    local built=T.Build(shapeData,transform,false)
    assert(built.Success and built.Parts==2 and built.SkippedParts==0 and not built.Partial)
    assert(objects[1].Name=="Wedge"and objects[1].ClassName=="WedgePart")
    assert(objects[2].Name=="Truss"and objects[2].ClassName=="TrussPart"and objects[2].Style.Name=="AlternatingSupports")
    assert(D.poseMatches(objects[1],transform*cf(shapeData.Parts[1].CFrame),shapeData.Parts[1].Size))
    assert(D.poseMatches(objects[2],transform*cf(shapeData.Parts[2].CFrame),shapeData.Parts[2].Size))
    assert(Logic.Equal(objects[2].Color.values,shapeData.Parts[2].Color))
    local requests=reconciler.Requests(shapeData,transform,false,false)
    assert(requests[1].Key=="g:1"and requests[1].Name=="Wedge"and requests[2].Name=="Truss")
    local candidates={}
    for _,p in ipairs(objects)do candidates[#candidates+1]={Part=p,Name=p.Name,ClassName=p.ClassName,Kind="geometry"}end
    local oldRead=D.geometryRead
    D.geometryRead=function(p,key)if key=="GeometryKind"then return{ClassName=p.ClassName,TrussStyle=p.Style and p.Style.Name}end;return oldRead(p,key)end
    local before=commands
    assert(reconciler.Scan(shapeData,transform,false,candidates).Counts.Differences==0 and commands==before)
    objects[2].Style.Name="BridgeStyleSupports"
    local drift=reconciler.Scan(shapeData,transform,false,candidates)
    assert(drift.Counts.Differences==1 and drift.Rows[1].Property=="Class/Shape/Style"and not drift.Rows[1].Args and commands==before)
    objects[2].Style.Name="AlternatingSupports"
    -- Old archives lack Style; use the observed native default without editing them.
    shapeData.Parts[2].TrussStyle=nil
    local _,legacy=T.Validate(shapeData)
    assert(#legacy.GeometryDefaults==1 and legacy.GeometryDefaults[1].Index==2 and legacy.SkippedParts==0)
    objects[2]=nil
    D.acquire=function(reqs)
        local result={}
        for i,r in ipairs(reqs)do result[i]=objects[r.SourceIndex]or D.createMany({r})[1]end
        return result
    end
    assert(T.Build(shapeData,transform,false,{Resume=true}).Success and creates==3)
    -- An unsupported style is not replaced silently or sent to an invented setter.
    shapeData.Parts[2].TrussStyle="BridgeStyleSupports"
    assert(not pcall(T.Validate,shapeData))
    local _,unsupported=T.Validate(shapeData,{SkipUnsupportedParts=true})
    assert(unsupported.SkippedParts==1 and unsupported.Geometry[1]and not unsupported.Geometry[2])
    shapeData=DECODE(originalShapes)
    local other={Name="Truss",ClassName="Part",CFrame=objects[2].CFrame,Size=objects[2].Size}
    local missing=reconciler.Match({requests[2]},{{Part=other,Name=other.Name,ClassName=other.ClassName,Kind="geometry"}},{Records={["g:2"]={CFrame=shapeData.Parts[2].CFrame,Size=shapeData.Parts[2].Size}}})
    assert(missing["g:2"].Status=="Unresolved","Wrong class was adopted or considered safe to recreate")
    D.createMany=nativeCreate;D.acquire=nil;D.geometryMatches=nil;D.geometryRead=oldRead
end
-- Queue tests: bounded window, identical-position serialization, late/missing ack.
local clock,listener,pending,owned,sends,windowMax=0,nil,{},{},0,0
local disconnected,unacked=0,nil
local missing,cancelled=false,false
local QD={
    gate=function()assert(not cancelled,"cancelled")end,clock=function()return clock end,
    timeout=function()return 2 end,window=function()return 4 end,
    subscribe=function(fn)listener=fn;return function()listener=nil;disconnected=disconnected+1 end end,
    matches=function(p,r)return p.Kind==r.Kind and p.Position==r.Position end,
    overlaps=function(a,b)return a.Kind==b.Kind and a.Position==b.Position end,
    owned=function(p)owned[#owned+1]=p end,
    unacknowledged=function(p)unacked=p end,progress=function()end,
    create=function(r)sends=sends+1;pending[#pending+1]={Due=clock+0.2,Request=r};windowMax=math.max(windowMax,#pending)end,
    sleep=function()
        clock=clock+0.05
        if missing then return end
        for i=#pending,1,-1 do if pending[i].Due<=clock then
            local r=pending[i].Request;table.remove(pending,i)
            listener({Kind=r.Kind,Position=r.Position})
        end end
    end,
}
local queue=QUEUE(QD)
local requests={}
for i=1,20 do requests[i]={Name="Part",Kind="geometry",Position=math.floor((i-1)/2)}end
local objects=queue(requests)
assert(#objects==20 and #owned==20 and sends==20 and windowMax<=4 and disconnected==1)
assert(objects[1]~=objects[2],"Coincident requests reused one instance")
pending={};owned={};sends=0
local unique={};for i=1,20 do unique[i]={Name="Part",Kind="geometry",Position=i*10+1000}end
queue(unique)
assert(#owned==20 and sends==20 and windowMax==4 and disconnected==2)
missing=true;pending={};owned={};sends=0
assert(not pcall(queue,{{Name="Part",Kind="geometry",Position=100}}))
assert(sends==1 and #unacked==1 and disconnected==3)
cancelled=true;missing=false;pending={};sends=0
assert(not pcall(queue,requests));assert(sends==0 and disconnected==4)
cancelled=false;pending={};owned={};sends=0
QD.owned=function(p)owned[#owned+1]=p;if #owned==3 then cancelled=true end end
assert(not pcall(queue,unique));assert(#owned==4 and sends==4 and disconnected==5)
cancelled=false;missing=false;pending={};owned={};sends=0
QD.owned=function(p)owned[#owned+1]=p end
QD.matches=function(p,r)return p.Kind==r.Kind and p.Position==r.Position and p.ClassName==r.ClassName end
QD.overlaps=function(a,b)return a.Kind==b.Kind and a.Position==b.Position and a.ClassName==b.ClassName end
QD.create=function(r)
    sends=sends+1;pending[#pending+1]={Due=clock+0.2,Request=r}
    listener({Kind="geometry",Position=r.Position,ClassName="Part"})
end
QD.sleep=function()
    clock=clock+0.05
    for i=#pending,1,-1 do if pending[i].Due<=clock then local r=pending[i].Request;table.remove(pending,i);listener({Kind=r.Kind,Position=r.Position,ClassName=r.ClassName})end end
end
local mixed=queue({{Name="Wedge",Kind="geometry",ClassName="WedgePart",Position=100},{Name="Truss",Kind="geometry",ClassName="TrussPart",Position=100}})
assert(#owned==2 and sends==2 and mixed[1].ClassName=="WedgePart"and mixed[2].ClassName=="TrussPart")
return ENCODE({Success=true,Geometry=EXPECT.Parts,LogicBlocks=EXPECT.LogicBlocks,DictionaryByteExact=EXPECT.Dicts,BatchPropertyCommands=batchCommands,NormalPropertyCommands=normalCommands,QueueWindowMax=windowMax,CoincidentCreations="serialized",CreateRetryCount=0,RejectionPreflight=true,QueueCancellationCleanup=true,PartialBuildSkips=3,PartialDecalSkips=2,StableSourceIndices=true,PartialResumeOnlyMissing=true,PartialAuditNoWrites=true,Dummy32InfinityRegression=true,UnsupportedLogicSettingsSkipped=6,SettingsOnlyPreservesSkippedValue=true,FilteredLogicAudit=true,NativeShirtTimeoutSkippedPerTarget=true,ResumeSkipsWithoutDuplicateCreates=true,RuntimeDependencySkip=true,RequiredReferenceTimeoutFatal=true,MeasuredWedgeTrussContracts=true,ExactGeometryClasses=true,TrussStyleGuard=true,ShapeResumeOnlyMissing=true,WrongClassArrivalIgnored=true,Environment="Fengari Lua 5.3 with modeled server; not Roblox"})
`;
const code=`local PROFILE=(function()\n${src('LogicProfile')}\nend)()\nlocal QUEUE=(function()\n${src('CreateQueue')}\nend)()\nlocal TRANSFER=(function()\n${src('Transfer')}\nend)()\nlocal RECONCILE=(function()\n${src('Reconcile')}\nend)()\n${fixture}`;

let status=laux.luaL_loadstring(L,to_luastring(code));if(status===lua.LUA_OK)status=lua.lua_pcall(L,0,1,0);
if(status!==lua.LUA_OK)throw Error(to_jsstring(lua.lua_tolstring(L,-1)));
const result=to_jsstring(lua.lua_tolstring(L,-1));console.log(result);


