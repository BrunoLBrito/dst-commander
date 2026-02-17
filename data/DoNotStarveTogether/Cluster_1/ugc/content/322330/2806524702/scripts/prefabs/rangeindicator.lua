local assets =
{
    Asset("ANIM", "anim/winona_catapult_placement.zip"),
}

local Aura = require("aura")
local easing = require("easing")

local function BlinkOut(inst)
    inst.AnimState:SetAddColour(unpack(inst.blinkoutcolor))
	inst._blinktask = inst:DoTaskInTime(inst.blinktime, function() inst:BlinkIn() end)
end

local function BlinkIn(inst)
    inst.AnimState:SetAddColour(unpack(inst.blinkincolor))
	inst._blinktask = inst:DoTaskInTime(inst.blinktime, function() inst:BlinkOut() end)
end

local function ConfigureRange(inst, radius, color, expiretime, aura, blink)
    color = color or {1, 1, 1, 1}
    inst.AnimState:SetAddColour(unpack(color))
    radius = radius or 1
    local scale = math.sqrt(radius/9.5)
    inst.Transform:SetScale(scale, scale, scale)
    if aura then
        inst.rangeaura = Aura(inst, aura.name, radius, aura.enterfn, aura.tickfn, aura.exitfn, aura.testfn, aura.musttags, aura.canttags, aura.oneoftags)
        inst.rangeaura:EnableAura()
    end
    if expiretime ~= nil then
        inst:DoTaskInTime(expiretime, function() inst:Remove() end)
    end
    if blink ~= nil then
        inst.blinkoutcolor = color
        inst.blinkincolor = blink.color
        inst.blinktime = blink.time
        inst._blinktask = inst:DoTaskInTime(inst.blinktime, function() inst:BlinkIn() end)
    end
end

local function UpdatePosition(inst)
    if inst and inst.followtarget and inst.followtarget:IsValid() then
        inst.Transform:SetPosition(inst.followtarget.Transform:GetWorldPosition())
    else    
        inst:Remove()
    end
end

local function AttachToEntity(inst, ent, radius, color, expiretime, aura, blink, dontfollowsymbol)
    if not dontfollowsymbol then
        inst.entity:AddFollower():FollowSymbol(ent.GUID, ent.components.combat and ent.components.combat.hiteffectsymbol or nil, 0, 0, 0)
    else
        inst.followtarget = ent
        inst:DoPeriodicTask(0, UpdatePosition)
    end
    inst:ConfigureRange(radius, color, expiretime, aura, blink)
end

local function scannerfn()
    local inst = CreateEntity()

    inst.entity:AddTransform()
    inst.entity:AddSoundEmitter()
    inst.entity:AddMiniMapEntity()
    inst.entity:AddNetwork()
    inst.entity:AddAnimState()

    inst.entity:SetCanSleep(false)
    inst.persists = false

    inst:AddTag("NOBLOCK")
    inst:AddTag("CLASSIFIED")
    inst:AddTag("DECOR")
    inst:AddTag("NOCLICK")

    inst.AnimState:SetBank("winona_catapult_placement")
    inst.AnimState:SetBuild("winona_catapult_placement")
    inst.AnimState:PlayAnimation("idle")
	inst.AnimState:SetMultColour(0, 0, 0, 1)

    inst.AnimState:Hide("inner")

    inst.AnimState:SetLightOverride(1)
    inst.AnimState:SetOrientation(ANIM_ORIENTATION.OnGroundFixed)
    inst.AnimState:SetLayer(LAYER_BACKGROUND)
    inst.AnimState:SetSortOrder(1)

    -- inst._showringfx = net_tinybyte(inst.GUID, "showringfx", "OnShowRingFXDirty")
    -- if not TheNet:IsDedicated() then
        -- inst:ListenForEvent("OnShowRingFXDirty", OnShowRingFXDirty)
    -- end
    -- inst._showringfx:set_local(0)

    inst.entity:SetPristine()
    if not TheWorld.ismastersim then
        return inst
    end
    
    inst.AttachToEntity = AttachToEntity
    inst.ConfigureRange = ConfigureRange
    inst.BlinkIn = BlinkIn
    inst.BlinkOut = BlinkOut

    return inst
end

return Prefab("rangeindicator", scannerfn, assets)
