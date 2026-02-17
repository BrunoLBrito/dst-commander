--Basically checks if Chester's eyebone was last picked up by a monster (ie. Webber)
--Then makes chester a "monster" if that was the case
--Basically if spiders ignore the player they will ignore Chester
AddPrefabPostInit("chester_eyebone", function(inst)
	local function MonsterCheck(inst)
		local owner = inst.components.inventoryitem.owner			--get char holding the item
		local chester = TheSim:FindFirstEntityWithTag("chester")	--looks kind of dodgey, but that's what chester_eyebone.lua does.
		--if the owner is a monster, and chester is not a monster make him one
		--if the owner is not a monster make chester a non-monster
		if owner ~= nil and chester ~= nil then						--sanity check
			if not owner:HasTag("monster") then
				--print("chester is owned by a non-monster")
				chester:RemoveTag("monster")
				chester.components.locomotor:SetTriggersCreep(true)
			elseif owner:HasTag("monster") and not chester:HasTag("monster") then
				--print("chester is owned by a monster")
				chester:AddTag("monster")
				chester.components.locomotor:SetTriggersCreep(false)
			end
		else
			return false
		end
		return true
	end
	
	local function MonsterCheckWrapper(inst)
		--if the task fails give it a few more seconds for chester to spawn
		if not inst:DoTaskInTime(2.0, MonsterCheck) then
			inst:DoTaskInTime(6.0, MonsterCheck)
		end
	end
	
	--[[
	--Added to beat race condition, should stop a rare crash.
	if not inst.components.inventoryitem then
		inst:AddComponent("inventoryitem")
	end
	inst.components.inventoryitem:SetOnPickupFn(MonsterCheckWrapper)
	--]]
	
	--Attempt 2 at fixing race
	inst:DoTaskInTime(3, function(inst)
		if inst.components.inventoryitem ~= nil then
			inst.components.inventoryitem:SetOnPickupFn(MonsterCheckWrapper)
		end
	end)
end)

--Do the same thing as above with Hutch
--Pretty sure this should be fine for Don't Starve single player too, as "hutch_fishbowl" will never get called since it doesn't exist
AddPrefabPostInit("hutch_fishbowl", function(inst)
	local function MonsterCheck(inst)
		if inst.components.inventoryitem == nil then
			return false
		end
		local owner = inst.components.inventoryitem.owner
		local hutch = TheSim:FindFirstEntityWithTag("hutch")
		if owner ~= nil and hutch ~= nil then						--sanity check
			if not owner:HasTag("monster") then
				--print("hutch is owned by a non-monster")
				hutch:RemoveTag("monster")
				hutch.components.locomotor:SetTriggersCreep(true)
			elseif owner:HasTag("monster") and not hutch:HasTag("monster") then
				--print("hutch is owned by a monster")
				hutch:AddTag("monster")
				hutch.components.locomotor:SetTriggersCreep(false)
			end
		else
			return false
		end
		return true
	end
	
	local function MonsterCheckWrapper(inst)
		if not inst:DoTaskInTime(2.0, MonsterCheck) then
			inst:DoTaskInTime(6.0, MonsterCheck)
		end
	end
	
	--[[
	--Added to beat race condition, should stop a rare crash.
	if not inst.components.inventoryitem then
		inst:AddComponent("inventoryitem")
	end
	inst.components.inventoryitem:SetOnPickupFn(MonsterCheckWrapper)
	--]]
	
	--Attempt 2 at fixing race
	inst:DoTaskInTime(3, function(inst)
		if inst.components.inventoryitem ~= nil then
			inst.components.inventoryitem:SetOnPickupFn(MonsterCheckWrapper)
		end
	end)
end)



--[[ Testing commands:
c_give("spidereggsack", 8)
c_gonext("chester_eyebone")

print(TheSim:FindFirstEntityWithTag("chester"):HasTag("monster"))
]]--