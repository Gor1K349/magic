local geometry={ClassName="Part",Shape="Block",CFrame={0,0,0,1,0,0,0,1,0,0,0,1},Size={1,1,1},Color={0,0,0},Material="ForceField",Transparency=0,Reflectance=0,CanCollide=false}
local function record(value)
    local p={};for k,v in pairs(geometry)do p[k]=v end;p.Transparency=value;return p
end
local function bundle(value)
    return{UseWorldCoordinates=true,Parts={record(0),record(value),record(1)}}
end
local T=makeTransfer({materialExists=function(v)return v=="ForceField"end},{
    GeometrySpec=function()return{Name="Part",Shape="Block"}end,
    Equal=function()return true end,
})
for _,value in ipairs({0,0.5,1})do
    local data=bundle(value)
    local ok,plan=T.Validate(data)
    assert(ok and plan.Parts==3 and plan.SkippedParts==0)
end
for _,value in ipairs({-10000,-0.01,1.01,math.huge,-math.huge,0/0,"0.5",false})do
    local data=bundle(value)
    local ok,err=pcall(T.Validate,data)
    assert(not ok and tostring(err):find("Part 2: invalid transparency",1,true))
    local valid,plan=T.Validate(data,{SkipUnsupportedParts=true})
    assert(valid and plan.Parts==2 and plan.SkippedParts==1)
    assert(plan.Geometry[1] and not plan.Geometry[2] and plan.Geometry[3])
    assert(#data.Parts==3 and (data.Parts[2].Transparency==value or value~=value))
    assert(#plan.Skipped==1 and plan.Skipped[1].Index==2)
    assert(plan.Skipped[1].Reason:find("invalid transparency",1,true))
end
local missing=bundle(nil)
assert(not pcall(T.Validate,missing))
local _,missingPlan=T.Validate(missing,{SkipUnsupportedParts=true})
assert(missingPlan.SkippedParts==1 and missing.Parts[2].Transparency==nil)
local broken=bundle(0)
broken.Parts[2].CanCollide="false"
assert(not pcall(T.Validate,broken,{SkipUnsupportedParts=true}))
local parent=bundle(-10000)
parent.Decals={{PartIndex=2,Texture="x",Face="Top"}}
local _,plan=T.Validate(parent,{SkipUnsupportedParts=true})
assert(plan.SkippedParts==1 and plan.SkippedDecals==1)
return "Transparency regression: passed (valid endpoints, strict errors, partial skips, original data, decal parent, collision validation)"
