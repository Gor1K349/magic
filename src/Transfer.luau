-- Pure transfer engine. Roblox acquisition, networking and UI live in Runtime.
return function(D,Logic)
    local T={}
    local function finite(v)return type(v)=="number" and v==v and math.abs(v)<math.huge end
    function T.CheckCount(parts,logic,maxObjects)
        if maxObjects==nil then maxObjects=0 end
        assert(finite(maxObjects)and maxObjects>=0 and maxObjects%1==0,"MaxObjects must be a non-negative integer; 0 disables the count limit")
        local total=parts+logic
        assert(maxObjects==0 or total<=maxObjects,"Map object limit exceeded: "..total.." > "..maxObjects.." (geometry="..parts..", logic="..logic.."). Change the object limit in Options; no truncated save was written.")
        return total
    end
    local function tuple(v,n)
        assert(type(v)=="table" and #v==n,"Invalid vector length")
        for i=1,n do assert(finite(v[i]),"Invalid vector component")end
    end
    function T.Validate(data,options)
        options=options or{}
        local plan={Geometry={},GeometryDefaults={},Decals={},Skipped={},SkippedParts=0,SkippedDecals=0,SkippedSettings=0,Parts=0}
        local function skipped(kind,index,reason,record)
            assert(options.SkipUnsupportedParts,reason)
            plan.Skipped[#plan.Skipped+1]={Kind=kind,Index=index,Reason=reason,ClassName=record and record.ClassName,Shape=record and record.Shape,PartIndex=record and record.PartIndex}
            local key=kind=="geometry"and"SkippedParts"or"SkippedDecals"
            plan[key]=plan[key]+1
        end
        assert(type(data)=="table" and type(data.Parts)=="table","Missing Parts")
        local logicCount=type(data.LogicBlocks)=="table"and type(data.LogicBlocks.Blocks)=="table"and #data.LogicBlocks.Blocks or 0
        T.CheckCount(#data.Parts,logicCount,options.MaxObjects)
        assert(data.UseWorldCoordinates==true,"Only world-coordinate .autov2 files are supported")
        for i,p in ipairs(data.Parts)do
            local label="Part "..i
            assert(type(p)=="table",label..": invalid record")
            local spec,reason=Logic.GeometrySpec(p)
            local unsupported=not spec and(label..": "..reason)or nil
            tuple(p.CFrame,12);tuple(p.Size,3);tuple(p.Color,3)
            for _,x in ipairs(p.Size)do assert(x>0,label..": non-positive size")end
            for _,x in ipairs(p.Color)do assert(x>=0 and x<=1,label..": invalid color")end
            assert(type(p.Material)=="string" and D.materialExists(p.Material),label..": invalid material")
            if not(finite(p.Transparency) and p.Transparency>=0 and p.Transparency<=1)then
                unsupported=unsupported or(label..": invalid transparency ("..tostring(p.Transparency).."; expected finite number in [0, 1])")
            end
            if(p.Reflectance or 0)~=0 then unsupported=unsupported or(label..": no observed setter for Reflectance")end
            assert(type(p.CanCollide)=="boolean",label..": invalid collision flag")
            for _,key in ipairs({"CastShadow","Breakable","Neutral"})do
                assert(p[key]==nil or type(p[key])=="boolean",label..": invalid "..key)
            end
            if unsupported then skipped("geometry",i,unsupported,p)
            else
                plan.Geometry[i]=true;plan.Parts=plan.Parts+1
                if spec.TrussStyle and p.TrussStyle==nil then plan.GeometryDefaults[#plan.GeometryDefaults+1]={Index=i,Property="TrussStyle",Value=spec.TrussStyle,Reason="Not captured in legacy save; using measured native default"}end
            end
        end
        for i,d in ipairs(data.Decals or {})do
            assert(type(d.PartIndex)=="number" and d.PartIndex%1==0 and data.Parts[d.PartIndex],"Invalid decal parent")
            -- The measured Spawn Create reproduces its default decal. There is
            -- no captured arbitrary-decal setter; fail before mutating anything.
            local reason
            if not plan.Geometry[d.PartIndex]then reason="Parent geometry was skipped"
            elseif not(data.Parts[d.PartIndex].ClassName=="SpawnLocation" and d.Texture=="rbxasset://textures/SpawnLocation.png" and d.Face=="Top" and (d.Transparency or 0)==0)then reason="No measured server contract for this decal"end
            if d.Color3 then tuple(d.Color3,3);if not Logic.Equal(d.Color3,{1,1,1})then reason=reason or"Non-default spawn decal color"end end
            if reason then skipped("decal",i,reason,d)else plan.Decals[#plan.Decals+1]=d end
        end
        if data.LogicBlocks then
            local notes,bundle,settings=Logic.Validate(data.LogicBlocks,{SkipUnsupportedSettings=options.SkipUnsupportedParts})
            plan.LogicBundle,plan.CapturedOnly=bundle,notes
            plan.SkippedSettings=#settings
            for _,entry in ipairs(settings)do plan.Skipped[#plan.Skipped+1]=entry end
        end
        return true,plan
    end
    local function groups(list,key)
        local result,index={},{}
        for _,entry in ipairs(list)do
            local k=key(entry)
            local group=index[k]
            if not group then group={};result[#result+1]=group;index[k]=group end
            group[#group+1]=entry
        end
        return result
    end
    local function chunks(list)
        local result={}
        local size=D.batchSize()
        for i=1,#list,size do
            local chunk={}
            for j=i,math.min(i+size-1,#list)do chunk[#chunk+1]=list[j]end
            result[#result+1]=chunk
        end
        return result
    end
    local function selection(entries)
        local result={}
        for _,e in ipairs(entries)do result[#result+1]=e.Part end
        return result
    end
    local function command(label,args,predicate,allowUnconfirmed)
        D.gate();return D.apply(label,args,predicate,allowUnconfirmed)
    end
    local function move(entries)
        for _,chunk in ipairs(chunks(entries))do
            local payload={}
            for _,e in ipairs(chunk)do payload[#payload+1]={e.Part,e.CFrame,D.vec(e.Size)}end
            command("Move",{n=2,"Move",payload},function()
                for _,e in ipairs(chunk)do if not D.poseMatches(e.Part,e.CFrame,e.Size)then return false end end
                return true
            end)
        end
    end
    local function property(entries,label,value,read,expected)
        for _,chunk in ipairs(chunks(entries))do
            local args={n=3,label,selection(chunk),value}
            if label=="Collide"then args={n=4,"Collide",selection(chunk),expected=="CastShadow" and true or nil,value}end
            command(label,args,function()
                for _,e in ipairs(chunk)do if not Logic.Equal(read(e.Part),value)then return false end end
                return true
            end)
        end
    end
    function T.Build(data,transform,copyLogic,options)
        options=options or{}
        local _,preflight=T.Validate(data,options)
        preflight.DeferredGeometry={};preflight.DeferredParts=0;preflight.DeferredDecals=0
        if options.DeferredGeometry then
            assert(options.Resume and not options.SettingsOnly,"Deferral is available only for an explicit Resume")
            for index,key in pairs(options.DeferredGeometry)do
                assert(type(index)=="number"and index%1==0 and data.Parts[index]and key=="g:"..index,"Invalid deferred geometry slot")
                if preflight.Geometry[index]then
                    preflight.Geometry[index]=nil;preflight.Parts=preflight.Parts-1
                    preflight.DeferredParts=preflight.DeferredParts+1
                    preflight.DeferredGeometry[#preflight.DeferredGeometry+1]={Index=index,Key=key,Reason="Unconfirmed Create explicitly deferred; no retry sent"}
                end
            end
            local decals={}
            for _,d in ipairs(preflight.Decals)do
                if options.DeferredGeometry[d.PartIndex]then preflight.DeferredDecals=preflight.DeferredDecals+1
                else decals[#decals+1]=d end
            end
            preflight.Decals=decals
        end
        if D.preflight then D.preflight(preflight)end
        local bundle=copyLogic and preflight.LogicBundle or nil
        -- Validate/encode every Dict before the first Create.
        local plans={}
        if bundle then for i,b in ipairs(bundle.Blocks)do D.gate();plans[i]=Logic.Plan(b,transform)end end
        local requests={}
        if not options.SettingsOnly then
        for i,p in ipairs(data.Parts)do if preflight.Geometry[i]then requests[#requests+1]={Key="g:"..i,SourceIndex=i,Kind="geometry",Name=assert(Logic.GeometrySpec(p)).Name,ClassName=p.ClassName,CFrame=transform*D.cf(p.CFrame),Size=p.Size,Record=p}end end
        end
        D.progress("Создание геометрии",0,#requests)
        local acquire=D.acquire or D.createMany
        local geometry=acquire(requests)
        local entries,geometryByIndex={},{}
        for i,r in ipairs(requests)do
            assert(not D.geometryMatches or D.geometryMatches(geometry[i],r.Record),"Created/reused geometry class, shape or style differs: g:"..r.SourceIndex)
            entries[i]={Part=geometry[i],CFrame=r.CFrame,Size=r.Size,Record=r.Record,SourceIndex=r.SourceIndex}
            geometryByIndex[r.SourceIndex]=geometry[i]
        end
        move(entries)
        local specs={
            {"Color",function(p)return D.color(p.Color)end,function(p)return D.pack(p.Color).values end,function(p)return p.Color end},
            {"Material",function(p)return p.Material end,function(p)return p.Material.Name end,function(p)return p.Material end},
            {"Transparency",function(p)return tostring(p.Transparency)end,function(p)return p.Transparency end,function(p)return p.Transparency end},
            {"Collide",function(p)return p.CanCollide end,function(p)return p.CanCollide end,function(p)return p.CanCollide end},
        }
        for _,spec in ipairs(specs)do
            local grouped=groups(entries,function(e)return D.encode(spec[4](e.Record))end)
            for _,group in ipairs(grouped)do
                for _,chunk in ipairs(chunks(group))do
                    local record=chunk[1].Record
                    local payload=spec[2](record)
                    local args={n=3,spec[1],selection(chunk),payload}
                    if spec[1]=="Collide"then args={n=4,"Collide",selection(chunk),nil,payload}end
                    command(spec[1],args,function()
                        for _,e in ipairs(chunk)do if not Logic.Equal(spec[3](e.Part),spec[4](e.Record))then return false end end
                        return true
                    end)
                end
            end
        end
        for _,key in ipairs({"Breakable","CastShadow","Neutral"})do
            local subset={}
            for _,e in ipairs(entries)do if e.Record[key]~=nil then subset[#subset+1]=e end end
            for _,group in ipairs(groups(subset,function(e)return tostring(e.Record[key])end))do
                property(group,key=="CastShadow" and "Collide" or key,group[1].Record[key],function(p)
                    if key=="Breakable"then return D.isBreakable(p)end
                    return p[key]
                end,key)
            end
        end
        for _,d in ipairs(not options.SettingsOnly and preflight.Decals or{})do
            assert(D.await(function()return D.decalMatches(geometryByIndex[d.PartIndex],d)end),"Spawn decal differs from the save")
        end
        local logicParts={}
        local settingsTotal,settingsApplied,settingsSkipped,unconfirmed=0,0,0,0
        if bundle then
            local failedAttributes,requiredNames={},{}
            for _,r in ipairs(bundle.References or{})do requiredNames[r.TargetSourceId]=true end
            local function skipSetting(e,reason,issue)
                D.gate()
                assert(not D.live or D.live(e.Part),"Logic block disappeared before property skip: l:"..e.Index)
                assert(not(e.Plan.Attribute=="MoveNameFt"and requiredNames[bundle.Blocks[e.Index].SourceId]),"Server did not confirm name required by CustomChar reference: l:"..e.Index)
                local actual=D.logicRead and D.logicRead(e.Part,e.Plan)
                local entry={Kind="logic-setting",Index=e.Index,Name=e.Name,Attribute=e.Plan.Attribute or e.Plan.SoundProperty or"Destination",Command=e.Plan.Command,Value=e.Plan.Expected,Actual=not D.logicRead and{Type="unavailable"}or(actual==nil and{Type="nil"}or actual),Reason=reason,DuringBuild=true,Issue=issue}
                e.Plan.Skipped=true
                failedAttributes[e.Index]=failedAttributes[e.Index]or{}
                if e.Plan.Attribute then failedAttributes[e.Index][e.Plan.Attribute]=true end
                preflight.Skipped[#preflight.Skipped+1]=entry
                preflight.SkippedSettings=preflight.SkippedSettings+1;settingsSkipped=settingsSkipped+1
                if D.skipped then D.skipped(entry,preflight.SkippedSettings)end
            end
            local logicRequests={}
            for i,b in ipairs(bundle.Blocks)do logicRequests[i]={Key="l:"..i,SourceIndex=i,Kind="logic",Name=b.Name,ClassName=b.ClassName,CFrame=transform*D.cf(b.WorldCFrame),Size=b.Size,Record=b}end
            D.progress("Создание logic blocks",0,#logicRequests)
            logicParts=acquire(logicRequests)
            local le={}
            for i,b in ipairs(bundle.Blocks)do le[i]={Part=logicParts[i],CFrame=logicRequests[i].CFrame,Size=b.Size,Record=b}end
            local disconnect={}
            if not options.SettingsOnly then for _,e in ipairs(le)do
                if not(options.Resume and D.reused and D.reused(e.Part))then disconnect[#disconnect+1]=e end
            end end
            for _,chunk in ipairs(chunks(disconnect))do
                command("Disconnect inputs",{n=4,"Inputs",selection(chunk),"",""},function()
                    for _,e in ipairs(chunk)do if (e.Part:GetAttribute("I")or"")~="" or (e.Part:GetAttribute("O")or"")~=""then return false end end
                    return true
                end)
            end
            if not options.SettingsOnly then move(le)end
            local colorTypes={Mesh=true,Team=true,Move=true,PointLight=true,SpotLight=true,SurfaceLight=true}
            local colored={}
            for _,e in ipairs(le)do if colorTypes[e.Record.Name] and e.Record.Color then colored[#colored+1]=e end end
            for _,group in ipairs(groups(colored,function(e)return D.encode(e.Record.Color)end))do
                for _,chunk in ipairs(chunks(group))do
                    local values=chunk[1].Record.Color
                    command("Logic color",{n=3,"Color",selection(chunk),D.color(values)},function()
                        for _,e in ipairs(chunk)do if not Logic.Equal(D.pack(e.Part.Color).values,values)then return false end end
                        return true
                    end)
                end
            end
            local max=0
            for _,plan in ipairs(plans)do max=math.max(max,#plan);settingsTotal=settingsTotal+#plan end
            D.progress("Заполнение ID и настроек logic blocks",0,settingsTotal)
            for wave=1,max do
                local items={}
                for i,plan in ipairs(plans)do if plan[wave]then items[#items+1]={Part=logicParts[i],Plan=plan[wave],Index=i,Name=bundle.Blocks[i].Name}end end
                local grouped=groups(items,function(e)
                    -- Dict is single-selection in the measured native editor.
                    if e.Plan.Command=="Dict"then return "Dict:"..e.Index end
                    -- Native Handle hides the property editor for mixed types.
                    return e.Name..":"..e.Plan.Command..":"..D.valueKey(e.Plan.Value)
                end)
                for _,group in ipairs(grouped)do
                    for _,chunk in ipairs(chunks(group))do
                        local active={}
                        for _,e in ipairs(chunk)do
                            if e.Name=="Moveset"and e.Plan.Attribute=="Dict"and failedAttributes[e.Index]and failedAttributes[e.Index].MoveName then
                                skipSetting(e,"MoveName was not confirmed; dependent Dict was not applied")
                            else active[#active+1]=e end
                        end
                        if #active>0 then
                        local p=active[1].Plan
                        D.progress("Заполнение ID и настроек: "..p.Command,settingsApplied+settingsSkipped,settingsTotal)
                        local confirmed,issue=command("LogicProp "..p.Command,{n=4,"LogicProp",selection(active),p.Command,p.Value},function()
                            for _,e in ipairs(active)do if not D.logicMatches(e.Part,e.Plan,Logic)then return false end end
                            return true
                        end,options.SkipUnsupportedParts==true)
                        if confirmed==false then
                            assert(options.SkipUnsupportedParts,"Server did not confirm property")
                            for _,e in ipairs(active)do
                                D.gate()
                                if D.logicMatches(e.Part,e.Plan,Logic)then settingsApplied=settingsApplied+1
                                else
                                    unconfirmed=unconfirmed+1
                                    skipSetting(e,"Property was not confirmed within retry budget",issue)
                                end
                            end
                        else settingsApplied=settingsApplied+#active end
                        end
                        D.progress("Заполнение ID и настроек: "..chunk[1].Plan.Command,settingsApplied+settingsSkipped,settingsTotal)
                    end
                end
            end
            local channelsApplied=0
            D.progress("Подключение каналов",0,#le)
            for _,group in ipairs(groups(le,function(e)return D.encode({e.Record.Attributes.I or "",e.Record.Attributes.O or ""})end))do
                for _,chunk in ipairs(chunks(group))do
                    local attrs=chunk[1].Record.Attributes
                    local input,output=attrs.I or "",attrs.O or ""
                    command("Inputs",{n=4,"Inputs",selection(chunk),input,output},function()
                        for _,e in ipairs(chunk)do if (e.Part:GetAttribute("I")or"")~=input or (e.Part:GetAttribute("O")or"")~=output then return false end end
                        return true
                    end)
                    channelsApplied=channelsApplied+#chunk
                    D.progress("Подключение каналов",channelsApplied,#le)
                end
            end
            D.verifyReferences(bundle,logicParts)
        end
        -- Final readback catches later changes as well as command acknowledgments.
        -- A later edit is a conflict to review, not a reason to delete the map.
        local changes={}
        local function changed(kind,index,name,property)
            changes[#changes+1]={Kind=kind,Index=index,Name=name,Property=property}
        end
        D.progress("Финальная проверка свойств",0,#entries+#logicParts)
        for i,e in ipairs(entries)do
            D.gate()
            if D.geometryMatches and not D.geometryMatches(e.Part,e.Record)then changed("geometry",e.SourceIndex,e.Record.ClassName,"Class/Shape/Style")end
            if not D.poseMatches(e.Part,e.CFrame,e.Size)then changed("geometry",e.SourceIndex,e.Record.ClassName,"CFrame/Size")end
            for _,spec in ipairs(specs)do if not Logic.Equal(spec[3](e.Part),spec[4](e.Record))then changed("geometry",e.SourceIndex,e.Record.ClassName,spec[1])end end
            for _,key in ipairs({"Breakable","CastShadow","Neutral"})do
                if e.Record[key]~=nil then
                    local actual
                    if key=="Breakable"then actual=D.isBreakable(e.Part)else actual=e.Part[key]end
                    if actual~=e.Record[key]then changed("geometry",e.SourceIndex,e.Record.ClassName,key)end
                end
            end
        end
        if bundle then
            for i,b in ipairs(bundle.Blocks)do
                D.gate();local part=logicParts[i]
                if not D.poseMatches(part,transform*D.cf(b.WorldCFrame),b.Size)then changed("logic",i,b.Name,"CFrame/Size")end
                for _,p in ipairs(plans[i])do if not p.Skipped and not D.logicMatches(part,p,Logic)then changed("logic",i,b.Name,p.Command)end end
                if (part:GetAttribute("I")or"")~=(b.Attributes.I or"")or(part:GetAttribute("O")or"")~=(b.Attributes.O or"")then changed("logic",i,b.Name,"Inputs")end
            end
        end
        D.progress("Финальная проверка свойств",#entries+#logicParts,#entries+#logicParts)
        return {Parts=#geometry,LogicBlocks=#logicParts,GeometryDefaults=preflight.GeometryDefaults,SettingsVerified=settingsApplied,SettingsExpected=settingsTotal,SettingsProcessed=settingsApplied+settingsSkipped,UnconfirmedSettings=unconfirmed,SkippedDuringBuild=settingsSkipped,CapturedOnly=bundle and preflight.CapturedOnly or{},Success=#changes==0,CompletedWithChanges=#changes>0,Changes=changes,Skipped=preflight.Skipped,SkippedParts=preflight.SkippedParts,SkippedDecals=preflight.SkippedDecals,SkippedSettings=preflight.SkippedSettings,DeferredGeometry=preflight.DeferredGeometry,DeferredParts=preflight.DeferredParts,DeferredDecals=preflight.DeferredDecals,Complete=preflight.DeferredParts+preflight.SkippedParts+preflight.SkippedDecals+preflight.SkippedSettings==0 and #changes==0,Partial=preflight.SkippedParts+preflight.SkippedDecals+preflight.SkippedSettings+preflight.DeferredParts>0}
    end
    return T
end

