-- Pure conversion contract, using definitions already observed in native exports.
local Core=assert(loadfile(arg[1] or "workshop/recording_core.luau"))()
local definitions={}
local function encode(value) definitions[#definitions+1]=value;return tostring(#definitions) end
local function take(id,kind,phase,key,name)
    return {Id=id,Meta=Core.slot({Kind=kind,Phase=phase,Key=key,Name=name,Cooldown=12,Duration=70}),
        Duration=4,Origin=1,Rows={{Time=1,Order=1,Node={K_NAME="PARTICLE",TEXTURE=123}},
            {Time=1.5,Order=2,Node={K_NAME="SFX",ID=456,START=2,SPEED=0.5,END=500}}},
        Counts={FX=4,DecodedFX=2},Issues={},Animations={}}
end
local takes={take(1,"SKILL","BASE",1,"Old"),take(2,"SKILL","BASE",1,"Blue"),
    take(3,"SPECIAL","BASE",1,"R"),take(4,"AWAKENING","BASE",1,"Awakening"),
    take(5,"SKILL","AWAKE",1,"Awake one"),take(6,"SPECIAL","AWAKE",1,"Awake R")}
local out,report=Core.build(takes,encode)
assert(#out==5 and out[1].NAME=="Blue" and out[1].KEY==1)
assert(out[2].K_NAME=="SPECIAL" and out[3].K_NAME=="AWAKENING" and out[3].DURATION==70)
assert(out[4].KEY==1 and out[5].K_NAME=="SPECIAL")
local normal=definitions[tonumber(out[1].DATA)];local awake=definitions[tonumber(out[4].DATA)]
assert(normal.Prop.AWK and not normal.Prop.AWK2 and awake.Prop.AWK2 and not awake.Prop.AWK)
assert(not next(definitions[tonumber(out[3].DATA)].Prop))
assert(#normal.Line==3 and normal.Line[2].K_NAME=="WAIT" and normal.Line[2].TIME==0.5)
assert(normal.Line[3].END==4.75,"sound must be bounded in this take's time coordinate")
assert(not report.OriginalMovesetRecovered and not report.GameplayRecovered and not report.AnimationNodesRecovered)
assert(takes[2].Rows[2].Node.END==500,"export must not mutate recorded properties")
local node,reason,rewrite=Core.node("PARTICLE",{TEXTURE=321,UID=987,DONE_FOR={},["LAST HIT"]=2})
assert(node and node.K_NAME=="PARTICLE" and not node.UID and not node.DONE_FOR and node["LAST HIT"]==-1 and rewrite)
assert(Core.node("PARTICLE",{CANCEL=true,["CANCEL TAG"]="x"}))
assert(not Core.node("PARTICLE",{TEXTURE={1,2,3}}))
assert(not Core.node("SFX",{ID=0/0}))
assert(not Core.node("VISUAL",{"Mesh",1,2},"Mesh"),"packed field order must never be guessed")
assert(not Core.node("VISUAL",{EFFECT="Camera",TIME=1},"Mesh"))
assert(not Core.node("VISUAL",{TIME=1,["PROJECTILE TAG"]="Blue"},"Mesh"))
local visual=Core.node("VISUAL",{TIME=1,TEXTURE=999,SIZE=2,["BODY PART"]="Head"},"Mesh")
assert(visual and visual.EFFECT=="Mesh" and visual.TEXTURE==999)
local sentinel={TIME=1,TEXTURE=999,["PROJECTILE TAG"]="nil"}
local normalised,_,note=Core.node("VISUAL",sentinel,"Mesh")
assert(normalised and not normalised["PROJECTILE TAG"] and note and sentinel["PROJECTILE TAG"]=="nil")
assert(not Core.node("PARTICLE",{TEXTURE=123,["PROJECTILE TAG"]="nil"}),"particle sentinel remains unverified")
local tagged={TEXTURE=123,["BODY PART"]="Right Arm",["PROJECTILE TAG"]="HP"}
assert(not Core.node("PARTICLE",tagged),"unresolved projectile tags must still be rejected")
local bodyParticle=assert(Core.node("PARTICLE",tagged,nil,true))
assert(bodyParticle.TEXTURE==123 and bodyParticle["BODY PART"]=="Right Arm" and not bodyParticle["PROJECTILE TAG"])
assert(tagged["PROJECTILE TAG"]=="HP","normalisation must not change the recorded packet")
assert(Core.node("SFX",{ID=123,["PROJECTILE TAG"]="HP"},nil,true))
assert(not Core.node("PARTICLE",{TEXTURE=123,["PROJECTILE TAG"]="HP",RELATIVE={}},nil,true))
assert(not Core.node("VISUAL",{TIME=1,TEXTURE=999,RELATIVE={}},"Mesh"),"runtime anchors must not be silently lost")
local nativeItems={{"EFFECT",3,"Mesh"},{"TIME",2,1},{"PROJECTILE TAG",3,nil},{"CAN COLLIDE",1,true}}
local schema=assert(Core.fxSchema(nativeItems))
nativeItems[1][3]="Changed"
local packet={[1]="✿",[2]=0,[3]="✿",[4]=false,[5]={Anchor=true}}
local decoded=assert(Core.decodeFX(packet,schema,{Mesh=true}))
assert(decoded.EFFECT=="Mesh" and decoded.TIME==0 and decoded["CAN COLLIDE"]==true)
assert(decoded.RELATIVE==packet[5] and decoded["PROJECTILE TAG"]==nil)
assert(packet[1]=="✿" and packet[4]==false,"decoding must not mutate packets")
assert(not Core.decodeFX({"Unknown"},schema,{Mesh=true}))
assert(not Core.fxSchema({{"EFFECT",3,"Mesh"},{"Unknown",2,0}}))
local look=assert(Core.node("LOOK",{TIME=2,SMOOTHNESS=40,["CAMERA DIRECTION"]=true}))
assert(look.K_NAME=="LOOK" and look["LAST HIT"]==-1)
assert(not Core.node("LOOK",{TIME=math.huge}))
assert(not Core.node("LOOK",{TIME=1,["RELATIVE FROM BRANCH"]=true}))
local spawn=take(7,"SPAWN","BOTH",1,"Spawn")
local spawnOut=Core.build({spawn},encode)
local spawnDef=definitions[tonumber(spawnOut[1].DATA)]
assert(spawnOut[1].KEY==100 and spawnDef.Prop.USE and spawnDef.Prop.AWK and spawnDef.Prop.AWK2)
local sharedOut=Core.build({take(8,"SKILL","BOTH",1,"Shared")},encode)
local sharedDef=definitions[tonumber(sharedOut[1].DATA)]
assert(not sharedDef.Prop.AWK and not sharedDef.Prop.AWK2 and sharedOut[1]["TOOL TIP"]=="")
-- This eligibility rule is independently taken from native ToolController.
local function nativeVisible(prop,inUlt) return not(prop.AWK and inUlt or prop.AWK2 and not inUlt) end
assert(nativeVisible(normal.Prop,false) and not nativeVisible(normal.Prop,true))
assert(not nativeVisible(awake.Prop,false) and nativeVisible(awake.Prop,true))
assert(nativeVisible(sharedDef.Prop,false) and nativeVisible(sharedDef.Prop,true))
assert(not nativeVisible(spawnDef.Prop,false) and not nativeVisible(spawnDef.Prop,true))
local conflict=take(8,"SKILL","BOTH",1,"Conflict")
assert(not pcall(Core.build,{takes[2],conflict},encode),"shared and base slots must not overlap")
local empty=take(9,"SKILL","BASE",1,"Empty");empty.Rows={}
assert(not pcall(Core.build,{takes[2],empty},encode),"an empty replacement must not silently export the old take")
assert(not pcall(Core.slot,{Kind="SKILL",Phase="BASE",Key=-1}))
assert(not pcall(Core.slot,{Kind="SKILL",Phase="BASE",Key=1.5}))
assert(not pcall(Core.slot,{Kind="SKILL",Phase="BASE",Key="wrong"}))
assert(not pcall(Core.slot,{Kind="SKILL",Phase="BASE",Cooldown="wrong"}))
assert(not pcall(Core.slot,{Kind="SKILL",Phase="BASE",Cooldown=math.huge}))
local big=string.rep("A",300000)
local full=Core.node("VISUAL",{TIME=1,TEXTURE=big},"Mesh")
assert(#full.TEXTURE==300000,"properties must not be truncated")
print("PASS recording core: phase grouping, R/awakening, last take, native schema, timelines, sound bounds, mesh properties, runtime exclusion, conflicts, no truncation")
