--Add utility to show action stat costs (similar to food values)

-- These values are dynamically assigned by the server (calculated specific to the player) and sent to the owner's client in order to preview the stat cost of an action. 
AddClassPostConstruct("components/hunger_replica", function(self)
	function self:SetActionHunger(actionid, val, overtime)
		overtime = overtime or false
		local low = 0 < val and val < 0.8
		val = RoundToNearest(val, 1)
		if self.classified ~= nil then
			self.classified.actioncosts[actionid].actionhungerval:set(val)
			self.classified.actioncosts[actionid].actionlow_hungerval:set(low)
			self.classified.actioncosts[actionid].actionhungerovertime:set(overtime)
		end
	end

	function self:GetActionHunger(actionid)
		return self.classified ~= nil and self.classified.actioncosts[actionid].actionhungerval:value() or 0
	end
	
	function self:IsActionHungerLow(actionid)
		return self.classified ~= nil and self.classified.actioncosts[actionid].actionlow_hungerval:value() or false
	end
	
	function self:IsActionHungerOvertime(actionid)
		return self.classified ~= nil and self.classified.actioncosts[actionid].actionhungerovertime:value() or false
	end
end)

AddClassPostConstruct("components/sanity_replica", function(self)
	function self:SetActionSanity(actionid, val, overtime)
		overtime = overtime or false
        local mod = TUNING.SANITY_VOLATILITY_FACTOR or 1
        val = val * mod
		local low = 0 < val and val < 0.8
		val = RoundToNearest(val, 1)
		if self.classified ~= nil then
			self.classified.actioncosts[actionid].actionsanityval:set(val)
			self.classified.actioncosts[actionid].actionlow_sanityval:set(low)
			self.classified.actioncosts[actionid].actionsanityovertime:set(overtime)
		end
	end

	function self:GetActionSanity(actionid)
		return self.classified ~= nil and self.classified.actioncosts[actionid].actionsanityval:value() or 0
	end
	
	function self:IsActionSanityLow(actionid)
		return self.classified ~= nil and self.classified.actioncosts[actionid].actionlow_sanityval:value() or false
	end
	
	function self:IsActionSanityOvertime(actionid)
		return self.classified ~= nil and self.classified.actioncosts[actionid].actionsanityovertime:value() or false
	end
end)

AddClassPostConstruct("components/health_replica", function(self)
	function self:SetActionHealth(actionid, val, overtime)
		overtime = overtime or false
		local low = 0 < val and val < 0.8
		val = RoundToNearest(val, 1)
		if self.classified ~= nil then
			self.classified.actioncosts[actionid].actionhealthval:set(val)
			self.classified.actioncosts[actionid].actionlow_healthval:set(low)
			self.classified.actioncosts[actionid].actionhealthovertime:set(overtime)
			
		end
	end

	function self:GetActionHealth(actionid)
		return self.classified ~= nil and self.classified.actioncosts[actionid].actionhealthval:value() or 0
	end
	
	function self:IsActionHealthLow(actionid)
		return self.classified ~= nil and self.classified.actioncosts[actionid].actionlow_healthval:value() or false
	end
	
	function self:IsActionHealthOvertime(actionid)
		return self.classified ~= nil and self.classified.actioncosts[actionid].actionhealthovertime:value() or false
	end
end)

COST_ACTIONS = {}

GLOBAL.EnableActionCost = function(actionid)
    ACTIONS[actionid].statcost = true
    table.insert(COST_ACTIONS, actionid)
end

AddPrefabPostInit("player_classified", function(classified)
    classified.actioncosts = {}
    for _, actionid in ipairs(COST_ACTIONS) do
        print("CREATING ACTION COSTS FOR "..tostring(actionid))
        classified.actioncosts[actionid] = {}
        classified.actioncosts[actionid].actionhungerval = net_shortint(classified.GUID, actionid.."_actionhungerval")
        classified.actioncosts[actionid].actionsanityval = net_shortint(classified.GUID, actionid.."_actionsanityval")
        classified.actioncosts[actionid].actionhealthval = net_shortint(classified.GUID, actionid.."_actionhealthval")
        classified.actioncosts[actionid].actionlow_hungerval = net_bool(classified.GUID, actionid.."_actionlow_hungerval")
        classified.actioncosts[actionid].actionlow_sanityval = net_bool(classified.GUID, actionid.."_actionlow_sanityval")
        classified.actioncosts[actionid].actionlow_healthval = net_bool(classified.GUID, actionid.."_actionlow_healthval")
        
        classified.actioncosts[actionid].actionhungerovertime = net_bool(classified.GUID, actionid.."_actionhungerovertime")
        classified.actioncosts[actionid].actionsanityovertime = net_bool(classified.GUID, actionid.."_actionsanityovertime")
        classified.actioncosts[actionid].actionhealthovertime = net_bool(classified.GUID, actionid.."_actionhealthovertime")
        
        classified.actioncosts[actionid].actionhungerval:set(0)
        classified.actioncosts[actionid].actionsanityval:set(0)
        classified.actioncosts[actionid].actionhealthval:set(0)
        
        classified.actioncosts[actionid].actionlow_hungerval:set(false)
        classified.actioncosts[actionid].actionlow_sanityval:set(false)
        classified.actioncosts[actionid].actionlow_healthval:set(false)
        
        classified.actioncosts[actionid].actionhungerovertime:set(false)
        classified.actioncosts[actionid].actionsanityovertime:set(false)
        classified.actioncosts[actionid].actionhealthovertime:set(false)
    end
end)

if TheNet:IsDedicated() then return end

local ActionInfo = require("widgets/actioninfo")
local base_h = 1440 - 1050
local easing = require("easing")

AddClassPostConstruct("widgets/controls",function(self)
    if not self.owner.HUD then return end

	self.leftactioninfo = self:AddChild(ActionInfo(self.owner, true))
    self.rightactioninfo = self:AddChild(ActionInfo(self.owner, false))
	--make the widget follow the mouse with an offset
	if self.leftactioninfo.followhandler == nil then
        local offset_1440 = 110
        local offset_1050 = 70
        self.leftactioninfo.followhandler = TheInput:AddMoveHandler(function(x, y)
            local w, h = TheSim:GetScreenSize()
            local offset = math.max(easing.linear(h - 1050, offset_1050, offset_1440 - offset_1050, base_h), 65)
            self.leftactioninfo:UpdatePosition(x, y + offset)
        end)
    end
	if self.rightactioninfo.followhandler == nil then
        local offset_1440 = -145
        local offset_1050 = -115
        self.rightactioninfo.followhandler = TheInput:AddMoveHandler(function(x, y)
            local w, h = TheSim:GetScreenSize()
            local offset = math.min(easing.linear(h - 1050, offset_1050, offset_1440 - offset_1050, base_h), -110)
            self.rightactioninfo:UpdatePosition(x, y + offset)
        end)
    end

    self.leftactioninfo:StartUpdating()
    self.rightactioninfo:StartUpdating()
end)