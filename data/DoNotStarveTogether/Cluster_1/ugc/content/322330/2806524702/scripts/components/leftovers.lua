local Leftovers = Class(function(self, inst)
    self.inst = inst

	inst:AddTag("leftovers")
end)

function Leftovers:CombineWith(doer, used_leftovers)
	
	self.inst.components.perishable:SetPercent((self.inst.components.perishable:GetPercent() + used_leftovers.components.perishable:GetPercent())/2)
	self.inst.components.inventoryitemmoisture:SetMoisture((self.inst.components.inventoryitem:GetMoisture() + used_leftovers.components.inventoryitem:GetMoisture())/2)

	--This doesn't work because leftovers aren't stackable, but I guess it doesn't really matter.
	self.inst.components.edible:DiluteChill(used_leftovers, 1)
	
	self.inst.components.edible.hungervalue = self.inst.components.edible.hungervalue + used_leftovers.components.edible.hungervalue
	
	used_leftovers.components.inventoryitem:RemoveFromOwner()
	
	if self.inst.UpdateValues ~= nil then self.inst:UpdateValues() end
    
    doer.SoundEmitter:PlaySound("dontstarve/common/together/packaged")
end

function Leftovers:OnSave()
	local data = {}
	
	data.hungervalue = self.inst.components.edible.hungervalue
	data.foodtype = self.inst.components.edible.foodtype
	data.secondaryfoodtype = self.inst.components.edible.secondaryfoodtype
	
    return data
end

function Leftovers:OnLoad(data)
    if data and data.hungervalue and data.foodtype then
		self.inst.components.edible.hungervalue = data.hungervalue
		self.inst.components.edible.foodtype = data.foodtype
		self.inst.components.edible.secondaryfoodtype = data.secondaryfoodtype
    end
end


return Leftovers