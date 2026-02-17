local SourceModifierList = require("util/sourcemodifierlist")

Aura = Class(function(self, inst, name, radius, enterfn, tickfn, exitfn, testfn, musttags, canttags, oneoftags)
    self.inst = inst

    -- Private members
	self.affected_entities = {}
	self.auratask = nil

	self.name = name or "Default"
	self.radius = radius or 5
	self.enterfn = function(v) 
		if v:IsInAura(self.name) then return end --Entity was already in an identical aura (overlapping).
		v:PushEvent("enteraura", {aura = self.name}) --print(tostring(v).." entering aura.") 
		if enterfn ~= nil then enterfn(v) end
	end
	self.tickfn = tickfn
	self.exitfn = function(v) 
		if v:IsInAura(self.name) then return end --Entity is still in an identical aura (overlapping).
		v:PushEvent("exitaura", {aura = self.name}) --print(tostring(v).." exiting aura.") 
		if exitfn ~= nil then exitfn(v) end
	end
    self.testfn = function(v) return testfn == nil or testfn(v) end
	self.musttags = musttags or {"_combat", "_health"}
	self.canttags = canttags or {"INLIMBO", "shadow", "shadowminion", "ghost", "playerghost", "FX", "invisible"}
	self.oneoftags = oneoftags
    
    self.onremove = function() self:DisableAura() end
end)

local function AuraTick(inst, self)
	local x, y, z = self.inst.Transform:GetWorldPosition()
	local ents = TheSim:FindEntities(x, y, z, self.radius, self.musttags, self.canttags, self.oneoftags)
	for i, v in ipairs(ents) do
		if v and v:IsValid() and self.testfn(v) then
			if self.affected_entities[v] == nil then
				self.affected_entities[v] = true
				self.enterfn(v)
				if v._auras == nil then
					v._auras = {}
				end
				if v._auras[self.name] == nil then
					v._auras[self.name] = SourceModifierList(inst, false, SourceModifierList.boolean)
				end
				v._auras[self.name]:SetModifier(inst, true, self.name)
			end
		end
	end
	for k, v in pairs(self.affected_entities) do
		if not table.contains(ents, k) then
			self.affected_entities[k] = nil
			if k and k:IsValid() then
				k._auras[self.name]:RemoveModifier(inst, self.name)
				self.exitfn(k)
			end
		end
	end
	if self.tickfn ~= nil then 
		self.tickfn(inst)
		for k, v in pairs(self.affected_entities) do
			self.tickfn(inst, k)
		end
	end
end

function Aura:DisableAura()
    self.inst:RemoveEventCallback("onremove", self.onremove)
	if self.auratask ~= nil then
		self.auratask:Cancel()
		self.auratask = nil
	end
	for k, v in pairs(self.affected_entities) do
		self.affected_entities[k] = nil
		if k and k:IsValid() then
			k._auras[self.name]:RemoveModifier(self.inst, self.name)
			self.exitfn(k)
		end
	end
	self.affected_entities = {}
end

function Aura:EnableAura()
	if self.auratask == nil then
        self.inst:ListenForEvent("onremove", self.onremove)
		self.auratask = self.inst:DoPeriodicTask(0.25, AuraTick, nil, self)
	end
end

function Aura:IsEnabled()
	return self.auratask ~= nil
end

function Aura:GetEntities()
	return self.affected_entities
end
return Aura