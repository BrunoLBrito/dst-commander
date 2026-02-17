local SmokeEmitter = Class(function(self, inst)
	self.inst = inst
    self.smoketrail = nil
	self.time_since_last_puff = 0
end)

function SmokeEmitter:Enable(withheat, heatfn)
	if not self.smoketrail then
		self.smoketrail = SpawnPrefab( "smoketrail" )
		if withheat and heatfn ~= nil then 
			self.smoketrail:AddComponent("heater")
			self.smoketrail.components.heater.heatfn = heatfn
		end
		self.inst:AddChild(self.smoketrail)
		if self.inst.smoke_emitter_offset then
			self.smoketrail.entity:SetParent(self.inst.entity)
			self.smoketrail.entity:AddFollower()
			self.smoketrail.Follower:FollowSymbol(self.inst.GUID, "symbol0",
				self.inst.smoke_emitter_offset.x, self.inst.smoke_emitter_offset.y, 0)
		else
			self.smoketrail.Transform:SetPosition(0, 0.25, 0)
		end
	end
end

function SmokeEmitter:TransferTo(target)
	assert(target.components.smokeemitter ~= nil, "Smoke tranfer target must have the smokeemitter component.")
	target.components.smokeemitter.smoketrail = self.smoketrail
	target:AddChild(self.smoketrail)
	self.smoketrail = nil
end

function SmokeEmitter:Disable(immediate)
	if self.smoketrail then
		self.smoketrail:CancelAllPendingTasks()
		local time = immediate and 0 or 15
        self.smoketrail:StartFading()
		self.smoketrail:DoTaskInTime(time, function(inst)
			self.inst:RemoveChild(inst)
			inst:Remove()
		end)
		self.smoketrail = nil
	end
end

return SmokeEmitter