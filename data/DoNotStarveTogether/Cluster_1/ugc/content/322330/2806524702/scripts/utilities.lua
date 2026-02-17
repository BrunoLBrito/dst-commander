AddGlobalClassPostConstruct("entityscript", "EntityScript", function(self)
	function self:IsInAura(auraname)
		return auraname ~= nil and self._auras ~= nil and self._auras[auraname] ~= nil and self._auras[auraname]:Get()
	end
end)

--Add an extra parameter to GetModActualName that makes it only check mods that are enabled.
function KnownModIndex:GetModActualName(fancyname, only_enabled)
	for k,v in pairs(self.savedata.known_mods) do
		if v and v.modinfo and v.modinfo.name then
			if v.modinfo.name == fancyname and (not only_enabled or self:IsModEnabledAny(k)) then
				print("Actual mod folder name is '", k, "' for fancy name '", fancyname, "'");
				return k
			end
		end
	end
end

if not TheNet:GetIsServer() then return end

-------Detects if a player is in combat and adds/removes a tag indicating so. Uses a similar method to the one that is used to play combat music.

--Push an event to the player when they are targeted, and by what. This lets us start combat when targeted instead of waiting to be attacked.
AddClassPostConstruct("components/combat", function(self)
	local function PushTargetedEvent(inst, data)
		if data and data.target then
			data.target:PushEvent("targeted", {attacker = inst})
		end
	end
	self.inst:ListenForEvent("newcombattarget", PushTargetedEvent, self.inst)
end)

local function HostilesNearby(player)
	local pt = player:GetPosition()
	local ents = TheSim:FindEntities(pt.x,pt.y,pt.z, 30, {"_combat", }, {"player",}, nil)
	for i,v in ipairs(ents) do
		if v.components and v.components.health and not v.components.health:IsDead() then
			if v.components and v.components.combat and v.components.combat:TargetIs(player) then
				return true
			end
		end
	end
	return false
end

local function StopCombat(player)
    if player ~= nil and player:HasTag("in_combat") then
		--If time is up, make one final check to see if any nearby enemies are still targetting the player
		if player.extend_time <= 0 and HostilesNearby(player) then
			player.extend_time = GetTime() + 5
		end
        if player.extend_time > 0 then
            local time = GetTime()
            if time < player.extend_time then
                player.danger_task = player:DoTaskInTime(player.extend_time - time, StopCombat)
                player.extend_time = 0
                return
            end
        end
        player.danger_task = nil
        player.extend_time = 0
		player:RemoveTag("in_combat")
		player:PushEvent("end_combat")
    end
end

local function StartCombat(player, enemy)
    if player:HasTag("in_combat") then
		--Already in combat, extend tag by 10 seconds.
        player.extend_time = GetTime() + 5
    else
        player.danger_task = player:DoTaskInTime(5, StopCombat)
        player.extend_time = 0
		player:AddTag("in_combat")
		player:PushEvent("start_combat", {enemy = enemy})
    end
end

local function CheckAttacking(player, data)
	--Check if the player attacked something that fights back.
    if data and data.target then
        local target = data.target
        if target ~= nil and target.components.combat then
            if target:HasTag("shadowminion") or target:HasTag("abigail") then
                local follower = target.replica.follower
                if not (follower ~= nil and follower:GetLeader() == player) then
                    StartCombat(player, target)
                    return
                end
            elseif target.components.combat.defaultdamage > 0 then
                StartCombat(player, target)
                return
            end
        end
    end
end

local function CheckTargeted(player, data)
    if data ~= nil and data.attacker ~= nil 
	and not (data.attacker:HasTag("thorny") or data.attacker:HasTag("smolder")) and data.attacker.components.combat and data.attacker.components.combat.defaultdamage > 0 then
		StartCombat(player, data.attacker)
    end
end

local function CheckKilled(player, data)
	local victim = data ~= nil and data.victim or nil
    if victim == nil then return end
	
	if player.danger_task ~= nil then
		player.danger_task:Cancel()
		player.danger_task = nil
	end
	StopCombat(player)
end

AddPlayerPostInit(function(player)
	if not TheWorld.ismastersim then
		return 
	end
	
    player:ListenForEvent("onattackother", CheckAttacking)
	player:ListenForEvent("attacked", CheckTargeted) --Required for cases of AoE attacks where a player may not be the enemy's target.
	player:ListenForEvent("targeted", CheckTargeted)
	player:ListenForEvent("ms_becameghost", StopCombat)
	player:ListenForEvent("killed", CheckKilled)
	--Debug
	-- player:DoPeriodicTask(0.25, function(player)
		-- if player:HasTag("in_combat") then
			-- player.AnimState:SetMultColour(1, 0.4, 0.4, 1)
		-- else
			-- player.AnimState:SetMultColour(1, 1, 1, 1)
		-- end
	-- end)
end)

-------Add functionality to shadowdominance component to grant shadowcreature immunity to players

AddClassPostConstruct("components/shadowsubmissive", function(self)
	function self:TargetHasDominance(target)
		return target ~= nil
			and target:IsValid()
			and ((target.components.inventory ~= nil and target.components.inventory:EquipHasTag("shadowdominance")) 
				or target:HasTag("shadowdominance") or target:HasTag("shadow_warded"))
	end
end)

-------Add functionally to easily add criteria for certain mobs to target something in combat
AddClassPostConstruct("components/combat", function(self)
	self.isvalidfn = nil
	function self:IsValidTarget(target)
		if self.isvalidfn ~= nil then
			return self.inst.replica.combat:IsValidTarget(target) and self.isvalidfn(self.inst, target)
		else
			return self.inst.replica.combat:IsValidTarget(target)
		end
	end
end)

--Make a line of points from a starting point to an ending point. Step dist is the distance between points on the line.
GLOBAL.MakeLineOfPoints = function(start_pos, end_pos, step_dist, y, ignore_origin, ignore_dest)
	y = y or 0
	local angle = math.atan2(start_pos.z - end_pos.z, end_pos.x - start_pos.x)
	local dist = math.sqrt(distsq(start_pos, end_pos))
	local num_steps = math.floor(dist/step_dist) - (ignore_dest and 1 or 0)
	local x = start_pos.x
	local z = start_pos.z
	
	local points = {}
	if not ignore_origin then
		local point = Point(x, y, z)
		table.insert(points, point)
	end
	
	for i = 1, num_steps do
		x = x + step_dist * math.cos(angle)
		z = z - step_dist * math.sin(angle)
		local point = Point(x, y, z)
		table.insert(points, point)
	end
	
	return points
end
env.MakeLineOfPoints = GLOBAL.MakeLineOfPoints

--Push back functions
function Slope(x1, x2, z1, z2)
	return (z2 - z1) / (x2 - x1)
end

function PointsOnLine(x0, z0, slope, toX, step)
	-- z = mx + b
	local b = z0 - slope * x0
	step = step or 1
	if toX < x0 then
		step = step * -1
	end

	local points = {}	
	local x = x0 + step
	while (toX < x0 and x > toX) or (toX > x0 and x < toX) do
		local z = slope * x + b
		table.insert(points, {x = x, z = z})
		x = x + step
    end
	local toZ = slope * toX + b
	table.insert(points, {x = toX, z = toZ})

	return points
end

local function _PushBack(inst, fromInst, instY, points)
	if #points == 0 then
		fromInst.pushbacktasks[inst.GUID]:Cancel()
		fromInst.pushbacktasks[inst.GUID] = nil
		--print(#fromInst.pushbacktasks)
		return
	end
	local point = table.remove(points, 1)
	local pos = Point(point.x, instY, point.z)	
	if TheWorld.Map:IsPassableAtPoint(point.x, instY, point.z, false, false) and not TheWorld.Map:IsGroundTargetBlocked(pos) then --make sure the new position is not in the ocean
		inst.Physics:Teleport(point.x, instY, point.z)
	else
		points = {}
	end
end

GLOBAL.PushBack = function(inst, fromInst, radius, step, freq)
	--TODO: this function should check the validity of a point before teleporting into it (stop when first invalid point is reached)
    if not inst or not inst.Physics or not inst.Physics:IsActive() or not (inst.components and inst.components.locomotor) or not fromInst then
		return
	end
	--push inst a set radius away from fromInst - using the same angle of the line between them
	local x, y, z = fromInst.Transform:GetWorldPosition()
	local instX, instY, instZ = inst.Transform:GetWorldPosition()
	local angle = fromInst:GetAngleToPoint(Vector3(instX, instY, instZ)) * DEGREES
	local toX = x + math.cos(angle) * radius
	local toZ = z + math.sin(angle) * radius
	local slope = -Slope(x, toX, z, toZ) --slope is negated to fix a translation issue
	local points = PointsOnLine(instX, instZ, slope, toX, step)
	
	if not fromInst.pushbacktasks then
		fromInst.pushbacktasks = {}
	end
	if fromInst.pushbacktasks[inst.GUID] then
		fromInst.pushbacktasks[inst.GUID]:Cancel()
	end 
	fromInst.pushbacktasks[inst.GUID] = inst:DoPeriodicTask(freq, _PushBack, 0, fromInst, instY, points)
end
env.PushBack = GLOBAL.PushBack

GLOBAL.GetRandomSpawnPoint = function(point, min_spawn_dist, max_spawn_dist, fn, allow_water, exclude_boats)
	
	--try up to this many distances x this many angles until a valid position is found
	local try_distances = 10
	local try_angles = 12
	for i=1,try_distances do
		local spawn_dist
		if max_spawn_dist == nil or  min_spawn_dist == max_spawn_dist then
			spawn_dist = min_spawn_dist
			i = try_distances --no other distances to try
		else
			spawn_dist = math.random(min_spawn_dist, max_spawn_dist)
		end
		local offset = FindValidPositionByFan(math.random() * 2 * PI, spawn_dist, try_angles,  function(offset)
			local x = point.x + offset.x
			local y = point.y + offset.y
			local z = point.z + offset.z
			local target_point = Vector3(x, y, z)
			return TheWorld.Map:IsAboveGroundAtPoint(x, y, z, allow_water, exclude_boats) 
				and not TheWorld.Map:IsPointNearHole(target_point)
				and (fn == nil or fn(target_point)) 
		end)
		if offset ~= nil then
			offset.x = offset.x + point.x
			offset.z = offset.z + point.z
			return offset
		end
	end
end
env.GetRandomSpawnPoint = GLOBAL.GetRandomSpawnPoint

--Add functionality to prevent stunlocking.
local function DoHurtSound(inst)
    if inst.hurtsoundoverride ~= nil then
        inst.SoundEmitter:PlaySound(inst.hurtsoundoverride, nil, inst.hurtsoundvolume)
    elseif not inst:HasTag("mime") then
        inst.SoundEmitter:PlaySound((inst.talker_path_override or "dontstarve/characters/")..(inst.soundsname or inst.prefab).."/hurt", nil, inst.hurtsoundvolume)
    end
end

--Stun lock functions are stored as a table of functions, since they can come from any number of sources.
--Each function in the table is evaluated consecutively, if any return false then the whole function returns false and the stunlock is prevented.

local function _AddStunlock(player)
	--Only setup once (for characters that add during prefabpostinits and need different timing).
	if player.stunlockfns ~= nil then return end
	
	player.stunlockfns = {}
	player.stunlockfn = function(inst, data)
		for k, stunlockfn in pairs(player.stunlockfns) do
			if stunlockfn(inst, data) == false then return false end
		end	
		return true
	end
	
	local function AddStunlockFn(player, fn, key)
		--May want to add a source parameter down the road, similar to SourceModifierList. Could also incorporate it into ModifierListExtension.
		if player.stunlockfns[key] == nil then
			player.stunlockfns[key] = fn
		else
			print("Error: Attempted to overwrite a previous stunlockfn on "..tostring(player))
		end
	end
	
	local function RemoveStunlockFn(player, key)
		if player.stunlockfns[key] ~= nil then
			player.stunlockfns[key] = nil
		else
			print("Error: Attempted to remove a nonexistent stunlockfn on "..tostring(player))
		end
	end
	
	player.AddStunlockFn = AddStunlockFn
	player.RemoveStunlockFn = RemoveStunlockFn
end

--Setup for all players.
AddPlayerPostInit(function(player)
	_AddStunlock(player)
end)

--Setup for characters than need to add a StunlockFn in a postinit.
GLOBAL.AddStunlock = function(player)
	_AddStunlock(player)
end
env.AddStunlock = GLOBAL.AddStunlock

AddStategraphEvent("wilson", EventHandler("attacked", function(inst, data)
	if not inst.components.health:IsDead() and not inst.sg:HasStateTag("drowning") then
		if data.weapon ~= nil and data.weapon:HasTag("tranquilizer") and (inst.sg:HasStateTag("bedroll") or inst.sg:HasStateTag("knockout")) then
			return --Do nothing
		elseif inst.sg:HasStateTag("transform") or inst.sg:HasStateTag("dismounting") then
			-- don't interrupt transform or when bucked in the air
			inst.SoundEmitter:PlaySound("dontstarve/wilson/hit")
			DoHurtSound(inst)
		elseif inst.sg:HasStateTag("sleeping") then
			inst.SoundEmitter:PlaySound("dontstarve/wilson/hit")
			DoHurtSound(inst)
			if inst.sleepingbag ~= nil then
				inst.sleepingbag.components.sleepingbag:DoWakeUp()
				inst.sleepingbag = nil
			else
				inst.sg.statemem.iswaking = true
				inst.sg:GoToState("wakeup")
			end
		elseif inst.sg:HasStateTag("parrying") and data.redirected then
			if not inst.sg:HasStateTag("parryhit") then
				inst.sg.statemem.parrying = true
				inst.sg:GoToState("parry_hit", {
					timeleft = inst.sg.statemem.task ~= nil and GetTaskRemaining(inst.sg.statemem.task) or inst.sg.statemem.parrytime,
					pushing = data.attacker ~= nil and data.attacker.sg ~= nil and data.attacker.sg:HasStateTag("pushing"),
				})
			end
		elseif data.attacker ~= nil
			and data.attacker:HasTag("groundspike")
			and not inst.components.rider:IsRiding()
			and not inst:HasTag("wereplayer") then
			inst.sg:GoToState("hit_spike", data.attacker)
		elseif data.attacker ~= nil
			and data.attacker.sg ~= nil
			and data.attacker.sg:HasStateTag("pushing") then
			inst.sg:GoToState("hit_push")
		elseif inst.sg:HasStateTag("shell") then
			inst.sg:GoToState("shell_hit")
		elseif inst.components.pinnable ~= nil and inst.components.pinnable:IsStuck() then
			inst.sg:GoToState("pinned_hit")
		elseif data.stimuli == "darkness" then
			inst.sg:GoToState("hit_darkness")
		elseif data.stimuli == "electric" and not inst.components.inventory:IsInsulated() then
			inst.sg:GoToState("electrocute")
		elseif inst.sg:HasStateTag("nointerrupt") then
			inst.SoundEmitter:PlaySound("dontstarve/wilson/hit")
			DoHurtSound(inst)
		else
			local t = GetTime()
			local stunlock =
				data.stimuli ~= "stun" and
				data.attacker ~= nil and
				--V2C: skip stunlock protection when idle
				-- gjans: we transition to idle for 1 frame after being hit, hence the timeinstate check
				not (inst.sg:HasStateTag("idle") and inst.sg.timeinstate > 0) and
				data.attacker.components.combat ~= nil and
				data.attacker.components.combat.playerstunlock or
				nil
			if (inst.stunlockfn ~= nil and not inst.stunlockfn(inst, data)) or stunlock ~= nil and
				t - (inst.sg.mem.laststuntime or 0) <
				(   (stunlock == PLAYERSTUNLOCK.NEVER and math.huge) or
					(stunlock == PLAYERSTUNLOCK.RARELY and TUNING.STUNLOCK_TIMES.RARELY) or
					(stunlock == PLAYERSTUNLOCK.SOMETIMES and TUNING.STUNLOCK_TIMES.SOMETIMES) or
					(stunlock == PLAYERSTUNLOCK.OFTEN and TUNING.STUNLOCK_TIMES.OFTEN) or
					0 --unsupported case
				) then
				-- don't go to full hit state, just play sounds
				inst.SoundEmitter:PlaySound("dontstarve/wilson/hit")
				DoHurtSound(inst)
			else
				inst.sg.mem.laststuntime = t
				inst.sg:GoToState("hit", data.noimpactsound and "noimpactsound" or nil)
			end
		end
	end
end))