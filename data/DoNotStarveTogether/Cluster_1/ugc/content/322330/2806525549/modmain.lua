---------------------------------------------------------------------
--[[ This block needs to be at the top of every DST Minus modmain. ]]
---------------------------------------------------------------------
PrefabFiles = {}
Assets = {}

local DST_MINUS = false
for k,v in pairs(GLOBAL.KnownModIndex.savedata.known_mods) do
	if v and v.modinfo and v.modinfo.DST_MINUS and GLOBAL.KnownModIndex:IsModEnabledAny(k) then
		DST_MINUS = true
	end
end
GLOBAL.assert(DST_MINUS, "You have one or more mods that require \"DST Minus API\" to be enabled.")
local Kraken = GLOBAL.require("release_the_kraken")
Kraken:IndexGlobals(env)
AddPrefabPostInit("world", function() Kraken:IndexPostInitGlobals(env) end)
AddPlayerPostInit(function(player) Kraken:IndexThePlayer(env, player) end)

--Useful for getting mod config data outside of modmain and modworldgenmain - GetModConfigData("config_key", DST_MINUS_MODS[modname])
DST_MINUS_MODS["Synchronized Food Values"] = KnownModIndex:GetModActualName("Synchronized Food Values", true) --Replace with this mod's name.

---------------------------------------------------------------------

local FoodInfo = require("widgets/foodinfo")

--The images used for the tooltip were borrowed from Ryuu's "Item Info" mod: https://steamcommunity.com/sharedfiles/filedetails/?id=836583293
table.insert(Assets, Asset( "ATLAS", "images/foodvalue_images.xml" ))
table.insert(Assets, Asset( "IMAGE", "images/foodvalue_images.tex" ))

local function UpdateValues(food, eater)
	eater = eater or food.components.inventoryitem.owner or food._viewer or nil
	
	if food == nil or eater == nil or eater.components.eater == nil then
		return nil
	end
	
	if not eater.components.eater:PrefersToEat(food) then
		food.replica.inventoryitem:SetFoodHunger(0)
		food.replica.inventoryitem:SetFoodSanity(0)
		food.replica.inventoryitem:SetFoodHealth(0)
		return
	end
	
	local base_mult = eater.components.foodmemory ~= nil and eater.components.foodmemory:GetFoodMultiplier(food.prefab) or 1

	local hunger = food.components.edible:GetHunger(eater)
	local hunger_val = hunger * base_mult * eater.components.eater.hungerabsorption

	local penalty_mod = (food.components.edible.sanityvalue >= 0 or eater.components.eater:DoFoodEffects(food)) and 1 or 0
	local volatility_mod = TUNING.SANITY_VOLATILITY and TUNING.SANITY_VOLATILITY_FACTOR or 1
	local sanity_val = food.components.edible:GetSanity(eater) * base_mult * eater.components.eater.sanityabsorption * penalty_mod
	
	local penalty_mod = (food.components.edible.healthvalue >= 0 or eater.components.eater:DoFoodEffects(food)) and 1 or 0
	local health_val = food.components.edible:GetHealth(eater) * base_mult * eater.components.eater.healthabsorption * penalty_mod
    
    if eater.components.eater.custom_stats_mod_fn ~= nil then
        health_val, hunger_val, sanity_val = eater.components.eater.custom_stats_mod_fn(eater, health_val, hunger_val, sanity_val, food, eater)
    end
    
    food.replica.inventoryitem:SetFoodHunger(hunger_val, food.components.edible.fullhunger)
    food.replica.inventoryitem:SetFoodSanity(sanity_val*volatility_mod, food.components.edible.fullsanity)
    food.replica.inventoryitem:SetFoodHealth(health_val, food.components.edible.fullhealth)
end

local function StopWatchingForOpener(inst)
    if inst._openerwatching ~= nil then
        inst:RemoveEventCallback("onopen", inst.OnContainerOpened, inst._openerwatching)
		inst:RemoveEventCallback("onclose", inst.OnContainerClosed, inst._openerwatching)
        inst._openerwatching = nil
    end
end

local function WatchForOpener(inst, container)
    StopWatchingForOpener(inst)
    if container ~= nil then
        inst:ListenForEvent("onopen", inst.OnContainerOpened, container)
		inst:ListenForEvent("onclose", inst.OnContainerClosed, container)
        inst._openerwatching = container
    end
end

local function OnPutInInventory(inst, owner)
	inst:RemoveEventCallback("forceperishchange", UpdateValues)
    if owner.components.container ~= nil then
        WatchForOpener(inst, owner)
		inst._viewer = owner.components.container.opener or inst.components.inventoryitem:GetGrandOwner()
		UpdateValues(inst, inst._viewer)
		inst.update_value_task = inst:DoPeriodicTask(3, function(inst)
			UpdateValues(inst, inst._viewer)
		end)
	elseif owner:HasTag("player") then
		StopWatchingForOpener(inst)
		UpdateValues(inst, owner)
		inst:ListenForEvent("forceperishchange", UpdateValues)
		if inst.update_value_task ~= nil then
			inst.update_value_task:Cancel()
			inst.update_value_task = nil
		end
		inst._viewer = nil
	end
end

local function OnDropped(inst)
	inst:RemoveEventCallback("forceperishchange", UpdateValues)
	if inst.update_value_task ~= nil then
		inst.update_value_task:Cancel()
		inst.update_value_task = nil
	end
	inst._viewer = nil
end

-- These values are dynamically assigned by the server (calculated specific to the food's owner) and sent to the owner's client in order to preview the stat values of food. 
AddClassPostConstruct("components/inventoryitem_replica", function(self)
	function self:SetFoodHunger(val, max)
		max = max or false
		local low = 0 < val and val < 0.8
		val = RoundToNearest(val, 1)
		if self.classified ~= nil then
			self.classified.hungerval:set(val)
			self.classified.low_hungerval:set(low)
			self.classified.fullhunger:set(max)
		end
	end

	function self:GetFoodHunger()
		return self.classified ~= nil and self.classified.hungerval:value() or 0
	end
	
	function self:IsHungerLow()
		return self.classified ~= nil and self.classified.low_hungerval:value() or false
	end
	
	function self:IsFullHungerRestore()
		return self.classified ~= nil and self.classified.fullhunger:value() or false
	end

	function self:SetFoodSanity(val, max)
		max = max or false
		local low = 0 < val and val < 0.8
		val = RoundToNearest(val, 1)
		if self.classified ~= nil then
			self.classified.sanityval:set(val)
			self.classified.low_sanityval:set(low)
			self.classified.fullsanity:set(max)
		end
	end

	function self:GetFoodSanity()
		return self.classified ~= nil and self.classified.sanityval:value() or 0
	end
	
	function self:IsSanityLow()
		return self.classified ~= nil and self.classified.low_sanityval:value() or false
	end
	
	function self:IsFullSanityRestore()
		return self.classified ~= nil and self.classified.fullsanity:value() or false
	end

	function self:SetFoodHealth(val, max)
		max = max or false
		local low = 0 < val and val < 0.8
		val = RoundToNearest(val, 1)
		if self.classified ~= nil then
			self.classified.healthval:set(val)
			self.classified.low_healthval:set(low)
			self.classified.fullhealth:set(max)
			
		end
	end

	function self:GetFoodHealth()
		return self.classified ~= nil and self.classified.healthval:value() or 0
	end
	
	function self:IsHealthLow()
		return self.classified ~= nil and self.classified.low_healthval:value() or false
	end
	
	function self:IsFullHealthRestore()
		return self.classified ~= nil and self.classified.fullhealth:value() or false
	end
end)

AddPrefabPostInit("inventoryitem_classified", function(inst)
	inst.hungerval = net_shortint(inst.GUID, "hungerval")
	inst.sanityval = net_shortint(inst.GUID, "sanityval")
	inst.healthval = net_shortint(inst.GUID, "healthval")
	
	inst.low_hungerval = net_bool(inst.GUID, "low_hungerval")
	inst.low_sanityval = net_bool(inst.GUID, "low_sanityval")
	inst.low_healthval = net_bool(inst.GUID, "low_healthval")
	
	inst.fullhunger = net_bool(inst.GUID, "fullhunger")
	inst.fullsanity = net_bool(inst.GUID, "fullsanity")
	inst.fullhealth = net_bool(inst.GUID, "fullhealth")
	
	inst.hungerval:set(0)
	inst.sanityval:set(0)
	inst.healthval:set(0)
	
	inst.low_hungerval:set(false)
	inst.low_sanityval:set(false)
	inst.low_healthval:set(false)
	
	inst.fullhunger:set(false)
	inst.fullsanity:set(false)
	inst.fullhealth:set(false)
end)

AddPrefabPostInitAny(function(inst)
	if not TheNet:GetIsServer() then return end
	if inst.components.edible then
		inst._openerwatching = nil
		inst._viewer = nil
		
		inst.OnContainerOpened = function(container, data)
			if data.doer and data.doer:HasTag("player") then
				inst._viewer = data.doer
				UpdateValues(inst, data.doer)
				--can't get the forceperish event to trigger in open containers (particularly important for backpacks) so a periodic update is necessary
				inst.update_value_task = inst:DoPeriodicTask(5, function(inst)
					UpdateValues(inst, inst._viewer)
				end)
			end
		end
		
		inst.OnContainerClosed = function()
			if inst.update_value_task ~= nil then
				inst.update_value_task:Cancel()
				inst.update_value_task = nil
			end
			inst._viewer = nil
		end
		
		inst:ListenForEvent("ondropped", OnDropped)
		inst:ListenForEvent("onputininventory", OnPutInInventory)
		
		inst.UpdateValues = UpdateValues
	end
end)

--Add a function to players to automatically refresh their food value displays.
AddPlayerPostInit(function(player)
	if not TheNet:GetIsServer() then return end
	local function UpdateFoodValues(player)
		local food = player.components.inventory:FindItems( function(item) return item.components.edible and item.UpdateValues ~= nil end)
		for i, v in ipairs (food) do
			v.UpdateValues(v, player)
		end
	end
	
	player.UpdateFoodValues = UpdateFoodValues
    --player:ListenForEvent("oneat", function() player:UpdateFoodValues() end)
end)

--Update food values whenever foodmemory is updated (Warly)
if TheNet:GetIsServer() then
    local UpvalueHacker = require("tools/upvaluehacker")
    AddClassPostConstruct("components/foodmemory", function(self)
        local _RememberFood = self.RememberFood
        function self:RememberFood(prefab)
            _RememberFood(self, prefab)
            self.inst:UpdateFoodValues()
        end
        local function OnForgetFood(inst, self, prefab)
            self.foods[prefab] = nil
            self.inst:UpdateFoodValues()
        end
        UpvalueHacker.SetUpvalue(self.OnLoad, OnForgetFood, "OnForgetFood")
    end)
end

if TheNet:IsDedicated() then return end

local easing = require("easing")

local function AddFoodInfo(slot, owner)
    if not (ThePlayer and ThePlayer == owner) then return end
	slot.foodinfo = ThePlayer.HUD.controls:AddChild(FoodInfo(slot, owner))

	--make the widget follow the mouse with an offset
	if slot.foodinfo.followhandler == nil then
        local offset_1440 = 135
        local offset_1050 = 85
        local base_h = 1440 - 1050
        slot.foodinfo.followhandler = TheInput:AddMoveHandler(function(x, y)
            local w, h = TheSim:GetScreenSize()
            local offset = math.max(easing.outQuart(h - 1050, offset_1050, offset_1440 - offset_1050, base_h), 80)
            slot.foodinfo:UpdatePosition(x, y + offset) 
        end)
    end
    
	slot.foodinfo.relative_scale = 1
	slot.foodinfo:Hide()
	
	local oldOnGainFocus = slot.OnGainFocus
	slot.OnGainFocus = function(slot)
		if slot.tile and slot.tile.item then
			slot.foodinfo.item = slot.tile.item
			slot.foodinfo:ShowInfo()
		end
		
		slot.foodinfo:StartUpdating()

		if oldOnGainFocus then return oldOnGainFocus(slot) end
	end
	
	local oldOnLoseFocus = slot.OnLoseFocus
	slot.OnLoseFocus = function(slot)
		slot.foodinfo:SetInactive()
		
		if oldOnLoseFocus then return oldOnLoseFocus(slot) end
	end
end

AddClassPostConstruct("widgets/invslot", function(self)
	
	AddFoodInfo(self, self.owner)
	
    if self.foodinfo then
        local oldClick = self.Click
        self.Click = function(self, stack_mod)
            local res = oldClick(self, stack_mod)
            if self.tile and self.tile.item then
                self.foodinfo.item = self.tile.item
                self.foodinfo:ShowInfo()
                self.foodinfo:StartUpdating()
            end
            return res
        end
    end
end)

AddClassPostConstruct("widgets/equipslot", function(self)
	
	AddFoodInfo(self, self.owner)
	
    if self.foodinfo then
        local oldClick = self.Click
        self.Click = function(self, stack_mod)
            local res = oldClick(self, stack_mod)
            if self.tile and self.tile.item then
                self.foodinfo.item = self.tile.item
                self.foodinfo:ShowInfo()
                self.foodinfo:StartUpdating()
            end
            return res
        end
    end
end)