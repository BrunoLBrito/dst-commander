require "prefabutil"

local modenv = require "infinitepumpkinlantern.modenv"
local lightradius = modenv.GetModConfigData("lightradius")

local assets =
{
    Asset("ANIM", "anim/pumpkin_lantern.zip"),
}

local prefabs =
{
    "fireflies",
}

local INTENSITY = 0.8

local function flicker_stop(inst)
    if inst.flickertask then
        inst.flickertask:Cancel()
        inst.flickertask = nil
    end
end

local function flicker_update(inst)
    local time = GetTime()*30
    local flicker = ( math.sin( time ) + math.sin( time + 2 ) + math.sin( time + 0.7777 ) ) / 2.0 -- range = [-1 , 1]
    flicker = ( 1.0 + flicker ) / 2.0 -- range = 0:1
    inst.Light:SetRadius( lightradius + 0.1 * flicker)
    inst.flickertask = inst:DoTaskInTime(0.1, function() flicker_update(inst) end)
end

local function fade_in(inst)
    inst.components.fader:StopAll()
    inst.AnimState:PlayAnimation("idle_night_pre")
    inst.AnimState:PushAnimation("idle_night_loop", true)
    inst.Light:Enable(true)
    flicker_stop(inst)
    flicker_update(inst)
    inst.components.fader:Fade(0, INTENSITY, 5*FRAMES, function(v) inst.Light:SetIntensity(v) end)
end

local function fade_out(inst)
    inst.components.fader:StopAll()
    inst.AnimState:PlayAnimation("idle_night_pst")
    inst.AnimState:PushAnimation("idle_day", false)
    flicker_stop(inst)
    inst.components.fader:Fade(INTENSITY, 0, 5*FRAMES, function(v) inst.Light:SetIntensity(v) end, function() inst.Light:Enable(false) end)
end

local function cleanup(inst)
	inst.components.fader:StopAll()
	inst.Light:Enable(false)
	inst.components.lootdropper:SpawnLootPrefab("fireflies")
	inst:Remove()
end

local function onhammered(inst, worker)
	inst.components.fader:StopAll()
	inst.Light:Enable(false)
	inst.AnimState:PlayAnimation("broken")
        inst.SoundEmitter:PlaySound("dontstarve/common/vegi_smash")
        inst:DoTaskInTime(2, function() cleanup(inst) end)
end

local function OnIsDay(inst, isday)
        if isday then
            inst:DoTaskInTime(2 + math.random() * 1, function()
                if TheWorld.state.isday and inst.flickertask then
                    fade_out(inst)
                end
            end)
        else
            inst:DoTaskInTime(2 + math.random() * 1, function()
                if not TheWorld.state.isday and not inst.flickertask then
                    fade_in(inst)
                end
            end)
        end
end

local function onbuilt(inst)
	if not TheWorld.state.isday then
        	fade_in(inst)
	end
end

local function fn()
    local inst = CreateEntity()

    inst.entity:AddTransform()
    inst.entity:AddAnimState()
    inst.entity:AddSoundEmitter()
    inst.entity:AddLight()
    inst.entity:AddNetwork()

    inst:AddTag("veggie")
    inst:AddTag("structure")

    inst.Light:SetFalloff(1.0)
    inst.Light:SetIntensity(INTENSITY)
    inst.Light:SetRadius(lightradius)
    inst.Light:Enable(false)
    inst.Light:SetColour(200/255, 100/255, 170/255)

    inst.AnimState:SetBank("pumpkin")
    inst.AnimState:SetBuild("pumpkin_lantern")
    inst.AnimState:PlayAnimation("idle_day")

    MakeObstaclePhysics(inst, .2)

    inst.entity:SetPristine()

    if not TheWorld.ismastersim then
        return inst
    end

    inst:AddComponent("fader")

    inst:AddComponent("inspectable")

    inst:AddComponent("lootdropper")
    inst:AddComponent("workable")
    inst.components.workable:SetWorkAction(ACTIONS.HAMMER)
    inst.components.workable:SetWorkLeft(1)
	inst.components.workable:SetOnFinishCallback(onhammered)

    inst:WatchWorldState("isday", OnIsDay)
    inst:ListenForEvent("onbuilt", onbuilt)

    inst:AddComponent("hauntable")
    inst.components.hauntable:SetOnHauntFn(function(inst, haunter)
	local ret = false
            if inst.flickertask then 
		fade_out(inst)
                inst.components.hauntable.hauntvalue = TUNING.HAUNT_SMALL
                ret = true
            else
        	fade_in(inst)
                inst.components.hauntable.hauntvalue = TUNING.HAUNT_SMALL
                ret = true
            end
        return ret
    end)

    if not TheWorld.state.isday then
        fade_in(inst)
    end

    return inst
end

return Prefab("common/objects/pumpkin_lantern", fn, assets, prefabs),
	MakePlacer("common/pumpkin_lantern_placer", "pumpkin", "pumpkin_lantern", "idle_day")