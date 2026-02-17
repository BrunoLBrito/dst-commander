--Add inverse of restricted tag for equipables: players with canthavetag can't equip.
AddClassPostConstruct("components/equippable", function(self)
    if not TheNet:GetIsServer() then return end
    local function oncanthavetag(self, canthavetag)
        assert(canthavetag ~= self.restrictedtag or self.restrictedtag == nil, "restrictedtag can't be the same as canthavetag! Paradox!")
        if self.inst.replica.inventoryitem ~= nil then
            self.inst.replica.inventoryitem:SetEquipCantHaveTag(canthavetag)
        end
    end
    self._.canthavetag = { nil, oncanthavetag }
    
    function self:IsRestricted(target)
        return (self.restrictedtag ~= nil and self.restrictedtag:len() > 0 and not target:HasTag(self.restrictedtag))
            or (self.canthavetag ~= nil and self.canthavetag:len() > 0 and target:HasTag(self.canthavetag))
    end
end)

AddPrefabPostInit("inventoryitem_classified", function(inst)
    inst.equipcanthavetag = net_hash(inst.GUID, "equippable.canthavetag")
    inst.equipcanthavetag:set(0)
end)

AddClassPostConstruct("components/inventoryitem_replica", function(self)
    function self:SetEquipCantHaveTag(canthavetag)
        self.classified.equipcanthavetag:set(canthavetag or 0)
    end
    
    function self:GetEquipCantHaveTag()
        return self.classified ~= nil
            and self.classified.equipcanthavetag:value() ~= 0
            and self.classified.equipcanthavetag:value()
            or nil
    end
end)

AddClassPostConstruct("components/equippable_replica", function(self)
    function self:IsRestricted(target)
        --return true if restricted (can't equip)
        if self.inst.components.equippable ~= nil then
            return self.inst.components.equippable:IsRestricted(target)
        end
        local restrictedtag = self.inst.replica.inventoryitem ~= nil and self.inst.replica.inventoryitem:GetEquipRestrictedTag() or nil
        local canthavetag = self.inst.replica.inventoryitem ~= nil and self.inst.replica.inventoryitem:GetEquipCantHaveTag() or nil
        return (restrictedtag ~= nil and not target:HasTag(restrictedtag)) or (canthavetag ~= nil and target:HasTag(canthavetag))
    end
end)

--Add a multitude of states and actionhandlers that are used by various mods.

AddStategraphState("wilson", State{
    name = "medium_short_action",

    onenter = function(inst)
        inst.sg:GoToState("dolongaction", 1/3)
    end,
})

AddStategraphState("wilson_client", State{
    name = "medium_short_action",

    onenter = function(inst)
        inst.sg:GoToState("dolongaction")
    end,
})

AddStategraphState("wilson", State{
	name = "dosuperlongaction",

	onenter = function(inst)
		inst.sg:GoToState("dolongaction", 2)
	end,
})

AddStategraphState("wilson_client", State{
	name = "dosuperlongaction",

	onenter = function(inst)
		inst.sg:GoToState("dolongaction")
	end,
})

AddStategraphActionHandler("wilson", ActionHandler(ACTIONS.PICK,
    function(inst, action)
        return action.target ~= nil
            and action.target.components.pickable ~= nil
            and (   (action.target.components.pickable.jostlepick and "dojostleaction") or
                    (action.target.components.pickable.quickpick and "doshortaction") or
                    (inst:HasTag("fastpicker") and "doshortaction") or
                    (inst:HasTag("quagmire_fasthands") and "domediumaction") or
                    (inst:HasTag("mighty_fast") and "medium_short_action") or
					(inst:HasTag("precision_servos") and "medium_short_action") or
					((inst:HasTag("superslowhands") or inst:HasTag("wimpy_slow")) and "dosuperlongaction") or
                    "dolongaction" )
            or nil
    end)
)

AddStategraphActionHandler("wilson_client", ActionHandler(ACTIONS.PICK,
    function(inst, action)
        return (action.target:HasTag("jostlepick") and "dojostleaction")
            or (action.target:HasTag("quickpick") and "doshortaction")
            or (inst:HasTag("fastpicker") and "doshortaction")
            or (inst:HasTag("quagmire_fasthands") and "domediumaction")
            or (inst:HasTag("mighty_fast") and "medium_short_action")
			or (inst:HasTag("precision_servos") and "medium_short_action")
			or ((inst:HasTag("superslowhands") or inst:HasTag("wimpy_slow")) and "dosuperlongaction")
            or "dolongaction"
    end)
)

AddStategraphActionHandler("wilson",
    ActionHandler(ACTIONS.HARVEST,
        function(inst)
            return inst:HasTag("quagmire_fasthands") and "domediumaction" or
            (inst:HasTag("mighty_fast") and "medium_short_action") or
			(inst:HasTag("precision_servos") and "medium_short_action") or
			((inst:HasTag("superslowhands") or inst:HasTag("wimpy_slow")) and "dosuperlongaction") or
			"dolongaction"
        end)
)

AddStategraphActionHandler("wilson_client",
    ActionHandler(ACTIONS.HARVEST,
        function(inst)
            return inst:HasTag("quagmire_fasthands") and "domediumaction" or
            (inst:HasTag("mighty_fast") and "medium_short_action") or
			(inst:HasTag("precision_servos") and "medium_short_action") or
			((inst:HasTag("superslowhands") or inst:HasTag("wimpy_slow")) and "dosuperlongaction") or
			"dolongaction"
        end)
)

AddStategraphActionHandler("wilson",
    ActionHandler(ACTIONS.PLANTSOIL,
        function(inst, action)
            return (inst:HasTag("quagmire_farmhand") and "doshortaction")
                or (inst:HasTag("quagmire_fasthands") and "domediumaction")
                or (inst:HasTag("mighty_fast") and "medium_short_action")
                or (inst:HasTag("precision_servos") and "medium_short_action")
                or ((inst:HasTag("superslowhands") or inst:HasTag("wimpy_slow")) and "dosuperlongaction")
                or "dolongaction"
        end)
)

AddStategraphActionHandler("wilson_client",
    ActionHandler(ACTIONS.PLANTSOIL,
        function(inst, action)
            return (inst:HasTag("quagmire_farmhand") and "doshortaction")
                or (inst:HasTag("quagmire_fasthands") and "domediumaction")
                or (inst:HasTag("mighty_fast") and "medium_short_action")
                or (inst:HasTag("precision_servos") and "medium_short_action")
                or ((inst:HasTag("superslowhands") or inst:HasTag("wimpy_slow")) and "dosuperlongaction")
                or "dolongaction"
        end)
)

AddStategraphActionHandler("wilson",
    ActionHandler(ACTIONS.SMOTHER,
        function(inst)
            return inst:HasTag("pyromaniac") and "domediumaction" or
			(inst:HasTag("precision_servos") and "medium_short_action") or
			(inst:HasTag("superslowhands") and "dosuperlongaction") or "dolongaction"
        end)
)
	
AddStategraphActionHandler("wilson_client",
    ActionHandler(ACTIONS.SMOTHER,
        function(inst)
            return inst:HasTag("pyromaniac") and "domediumaction" or
			(inst:HasTag("precision_servos") and "medium_short_action") or
			(inst:HasTag("superslowhands") and "dosuperlongaction") or "dolongaction"
        end)
)
	
AddStategraphActionHandler("wilson",
   ActionHandler(ACTIONS.MANUALEXTINGUISH,
        function(inst)
            return inst:HasTag("pyromaniac") and "domediumaction" or 
			(inst:HasTag("precision_servos") and "medium_short_action") or
			(inst:HasTag("superslowhands") and "dosuperlongaction") or "dolongaction"
        end)
)
		
AddStategraphActionHandler("wilson_client",
   ActionHandler(ACTIONS.MANUALEXTINGUISH,
        function(inst)
            return inst:HasTag("pyromaniac") and "domediumaction" or 
			(inst:HasTag("precision_servos") and "medium_short_action") or
			(inst:HasTag("superslowhands") and "dosuperlongaction") or "dolongaction"
        end)
)

AddStategraphActionHandler("wilson",
    ActionHandler(ACTIONS.MURDER,
        function(inst)
            return inst:HasTag("quagmire_fasthands") and "domediumaction" or 
			(inst:HasTag("precision_servos") and "medium_short_action") or
			(inst:HasTag("superslowhands") and "dosuperlongaction") or "dolongaction"
        end)
)

AddStategraphActionHandler("wilson_client",
    ActionHandler(ACTIONS.MURDER,
        function(inst)
            return inst:HasTag("quagmire_fasthands") and "domediumaction" or 
			(inst:HasTag("precision_servos") and "medium_short_action") or
			(inst:HasTag("superslowhands") and "dosuperlongaction") or "dolongaction"
        end)
)

AddStategraphActionHandler("wilson",
	ActionHandler(ACTIONS.BUILD,
        function(inst, action)
            local rec = GetValidRecipe(action.recipe)
            return (rec ~= nil and rec.sg_state)
                or (action.recipe == "livinglog" and inst:HasTag("plantkin") and "form_log")
                or (inst:HasTag("hungrybuilder") and "dohungrybuild")
                or (inst:HasTag("fastbuilder") and "domediumaction")
				or (inst:HasTag("precision_servos") and "medium_short_action")
				or (inst:HasTag("superslowhands") and "dosuperlongaction")
                or "dolongaction"
        end)
)

AddStategraphActionHandler("wilson_client",
	ActionHandler(ACTIONS.BUILD,
        function(inst, action)
            local rec = GetValidRecipe(action.recipe)
            return (rec ~= nil and rec.sg_state)
                or (action.recipe == "livinglog" and inst:HasTag("plantkin") and "form_log")
                or (inst:HasTag("hungrybuilder") and "dohungrybuild")
                or (inst:HasTag("fastbuilder") and "domediumaction")
				or (inst:HasTag("precision_servos") and "medium_short_action")
				or (inst:HasTag("superslowhands") and "dosuperlongaction")
                or "dolongaction"
        end)
)

AddStategraphActionHandler("wilson",
    ActionHandler(ACTIONS.COOK,
        function(inst, action)
            return inst:HasTag("expertchef") and "domediumaction" or 
			(inst:HasTag("precision_servos") and "medium_short_action") or
			(inst:HasTag("superslowhands") and "dosuperlongaction") or "dolongaction"
        end)
)

AddStategraphActionHandler("wilson_client",
    ActionHandler(ACTIONS.COOK,
        function(inst, action)
            return inst:HasTag("expertchef") and "domediumaction" or 
			(inst:HasTag("precision_servos") and "medium_short_action") or
			(inst:HasTag("superslowhands") and "dosuperlongaction") or "dolongaction"
        end)
)

AddStategraphActionHandler("wilson",
    ActionHandler(ACTIONS.RESETMINE,
        function(inst, action)
            return (inst:HasTag("precision_servos") and "medium_short_action") or
			(inst:HasTag("superslowhands") and "dosuperlongaction") or "dolongaction"
        end)
)

AddStategraphActionHandler("wilson_client",
    ActionHandler(ACTIONS.RESETMINE,
        function(inst, action)
            return (inst:HasTag("precision_servos") and "medium_short_action") or
			(inst:HasTag("superslowhands") and "dosuperlongaction") or "dolongaction"
        end)
)

AddStategraphActionHandler("wilson",
    ActionHandler(ACTIONS.REPAIR_LEAK,
        function(inst, action)
            return (inst:HasTag("precision_servos") and "medium_short_action") or
			(inst:HasTag("superslowhands") and "dosuperlongaction") or "dolongaction"
        end)
)

AddStategraphActionHandler("wilson_client",
    ActionHandler(ACTIONS.REPAIR_LEAK,
        function(inst, action)
            return (inst:HasTag("precision_servos") and "medium_short_action") or
			(inst:HasTag("superslowhands") and "dosuperlongaction") or "dolongaction"
        end)
)

AddStategraphActionHandler("wilson",
    ActionHandler(ACTIONS.FEED,
        function(inst, action)
            return (inst:HasTag("precision_servos") and "medium_short_action") or
			(inst:HasTag("superslowhands") and "dosuperlongaction") or "dolongaction"
        end)
)

AddStategraphActionHandler("wilson_client",
    ActionHandler(ACTIONS.FEED,
        function(inst, action)
            return
			(inst:HasTag("precision_servos") and "medium_short_action") or
			(inst:HasTag("superslowhands") and "dosuperlongaction") or "dolongaction"
        end)
)

AddStategraphActionHandler("wilson",
    ActionHandler(ACTIONS.HEAL,
        function(inst, action)
            return
			(inst:HasTag("precision_servos") and "medium_short_action") or
			(inst:HasTag("superslowhands") and "dosuperlongaction") or "dolongaction"
        end)
)

AddStategraphActionHandler("wilson_client",
    ActionHandler(ACTIONS.HEAL,
        function(inst, action)
            return
			(inst:HasTag("precision_servos") and "medium_short_action") or
			(inst:HasTag("superslowhands") and "dosuperlongaction") or "dolongaction"
        end)
)

AddStategraphActionHandler("wilson",
    ActionHandler(ACTIONS.SEW,
        function(inst, action)
            return
			(inst:HasTag("precision_servos") and "medium_short_action") or
			(inst:HasTag("superslowhands") and "dosuperlongaction") or "dolongaction"
        end)
)

AddStategraphActionHandler("wilson_client",
    ActionHandler(ACTIONS.SEW,
        function(inst, action)
            return
			(inst:HasTag("precision_servos") and "medium_short_action") or
			(inst:HasTag("superslowhands") and "dosuperlongaction") or "dolongaction"
        end)
)

--Show a down arrow on hunger when sick (pestilence) and an up arrow when WX78 is charging via Overcharged Motor .
AddClassPostConstruct("widgets/hungerbadge", function(self)
	function self:OnUpdate(dt)
		local sick = self.owner and self.owner.player_classified and self.owner.player_classified.sickness ~= nil and self.owner.player_classified.sickness:value()
		local anim = "neutral"
		if  self.owner ~= nil and
			(self.owner:HasTag("sleeping") or sick) and
			self.owner.replica.hunger ~= nil and
			self.owner.replica.hunger:GetPercent() > 0 then
			
			anim = "arrow_loop_decrease" 
		end

		if self.owner.components.debuffable and self.owner.components.debuffable:HasDebuff("wintersfeastbuff") then
			anim = "arrow_loop_increase"
		end

		if self.arrowdir ~= anim then
			self.arrowdir = anim
			self.hungerarrow:GetAnimState():PlayAnimation(anim, true)
		end
	end
end)

--Combine leftovers action
local COMBINE_LEFTOVERS = AddAction("COMBINE_LEFTOVERS", "Combine", function(act)
	if act.invobject and act.invobject.components.leftovers and act.target and act.target.components.leftovers and 
	act.target.replica.inventoryitem then --and act.doer and item.replica.inventoryitem:IsGrandOwner(doer)
		act.target.components.leftovers:CombineWith(act.doer, act.invobject)
		return true
	end
end)

COMBINE_LEFTOVERS.instant = true

AddComponentAction("USEITEM", "leftovers", function(inst, doer, target, actions, right)
	if right and target:HasTag("leftovers") then
		table.insert(actions, COMBINE_LEFTOVERS)
	end
end)

if not TheNet:GetIsServer() then return end

--Initialize color sets
AddPrefabPostInitAny(function(inst)
	if inst.AnimState ~= nil then
		if inst.components.color == nil then
			inst:AddComponent("color")
		end
		inst.components.color:SaveColorSet(148/255, 178/255, 28/255, 1, "sick", 2)
		inst.components.color:SaveColorSet(0, 0, 0, 0, "invisible", 10)
		inst.components.color:SaveColorSet(1, 0, 0, 1, "bleeding", 3)
		inst.components.color:SaveColorSet(0, 0, 0, 1, "black", 9)
	end
end)

AddPlayerPostInit(function(player)
    --Set the default color set for players to normal
    player.components.color:SaveColorSet(1, 1, 1, 1, "default")
    --local r, g, b, a = player.AnimState:GetMultColour()
    --print("Current color: r: "..tostring(r).." g: "..tostring(g).." b: "..tostring(b))
end)

--Add a SourceModifierList for insulation.

local SourceModifierList = require("util/sourcemodifierlist")

AddClassPostConstruct("components/temperature", function(self)
	self.winterinsulationmodifiers = SourceModifierList(self.inst, 0, SourceModifierList.additive)
	self.summerinsulationmodifiers = SourceModifierList(self.inst, 0, SourceModifierList.additive)
	
	function self:GetInsulation()
		local winterInsulation = self.inherentinsulation + self.winterinsulationmodifiers:Get()
		local summerInsulation = self.inherentsummerinsulation + self.summerinsulationmodifiers:Get()

		if self.inst.components.inventory ~= nil then
			for k, v in pairs(self.inst.components.inventory.equipslots) do
				if v.components.insulator ~= nil then
					local insulationValue, insulationType = v.components.insulator:GetInsulation()
					
					if insulationType == SEASONS.WINTER then
						winterInsulation = winterInsulation + insulationValue
					elseif insulationType == SEASONS.SUMMER then
						summerInsulation = summerInsulation + insulationValue
					else
						print(v, " has invalid insulation type: ", insulationType)
					end
				end
			end
		end

		if self.inst.components.beard ~= nil then
			--Beards help winterInsulation but hurt summerInsulation
			winterInsulation = winterInsulation + self.inst.components.beard:GetInsulation()
			summerInsulation = summerInsulation - self.inst.components.beard:GetInsulation()
		end

		if self.sheltered then
			summerInsulation = summerInsulation + self.shelterinsulation
		end

		if TheWorld.state.isdusk then
			summerInsulation = summerInsulation + TUNING.DUSK_INSULATION_BONUS
		elseif TheWorld.state.isnight then
			summerInsulation = summerInsulation + TUNING.NIGHT_INSULATION_BONUS
		end

		return math.max(0, winterInsulation), math.max(0, summerInsulation)
	end
end)

--Add full restore utility to foods.
local function FullRestore(inst, data)
	local eater = data.eater
	if eater.components.health and not eater.components.health:IsDead() then
		if inst.components.edible.fullhunger and eater.components.hunger then
			eater.components.hunger:SetPercent(1)
		end
		if inst.components.edible.fullsanity and eater.components.sanity then
			eater.components.sanity:SetPercent(1)
		end
		if inst.components.edible.fullhealth then
			eater.components.health:SetPercent(1)
		end
		if eater.components.talker then
			eater.components.talker:Say(GetString(eater, "ANNOUNCE_FULLRESTORE"))
		end
	end
end

AddClassPostConstruct("components/edible", function(self)
	function self:MakeFullRestore(hunger, sanity, health)
		if self.fullrestore then
			self.inst:RemoveEventCallback("oneaten", FullRestore)
		end
		if hunger then
			self.fullhunger = true
		end
		if sanity then
			self.fullsanity = true
		end
		if health then
			self.fullhealth = true
		end
		
		if hunger or sanity or health then
			self.fullrestore = true
			self.inst:ListenForEvent("oneaten", FullRestore)
		else
			self.fullrestore = nil
		end
	end
end)