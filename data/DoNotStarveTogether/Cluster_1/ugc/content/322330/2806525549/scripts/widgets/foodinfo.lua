local UIAnim = require "widgets/uianim"
local Text = require "widgets/text"
local Image = require "widgets/image"
local Widget = require "widgets/widget"

local easing = require("easing")

local FoodInfo = Class(Widget, function(self, slot, owner)
    Widget._ctor(self, "FoodInfo")
	
	self.owner = owner
    self.slot = slot
	self.container = nil -- Set from containerwidget.Open, hooked from modmain
	
	self.width = 0
	self.height = 48
	
	self.relative_scale = 1
	
	self.time_since_last_update = 0
	
	self.active = false
	
	self:SetClickable(false)
end)

-- Spacing between the image and the text
local Spacing = 5

-- Spacing between same row childs
local ChildSpacing = 10

local ImageWidth = 32
local RowHeight = 48

function FoodInfo:AddChildren(img1, txt1, img2, txt2, img3, txt3, inst)
	if img1 == nil then
		if img2 == nil then
			if img3 ~= nil then
				img1 = img3
				txt1 = txt3
				img3 = nil
				txt3 = nil
			end
		else
			img1 = img2
			txt1 = txt2
			img2 = nil
			txt2 = nil
			if img3 ~= nil then
				img2 = img3
				txt2 = txt3
				img3 = nil
				txt3 = nil
			end
		end
	elseif img2 == nil and img3 ~= nil then
		img2 = img3
		txt2 = txt3
		img3 = nil
		txt3 = nil
	end	

	local height_mod = (TheInput:IsControlPressed(CONTROL_FORCE_INSPECT) or inst.replica.stackable and TheInput:IsControlPressed(CONTROL_FORCE_STACK)) and 30 or 0
	local pos_y = RowHeight/1.5 + height_mod

	local child2 = txt2 ~= nil and img2 ~= nil
	local child3 = child2 and txt3 ~= nil and img3 ~= nil
	
	local num_children = child3 and 3 or child2 and 2 or 1

	local txt1_w = txt1:GetRegionSize()
	local txt2_w = 0
	local txt3_w = 0
	if child2 then
		txt2_w = txt2:GetRegionSize()
		if child3 then
			txt3_w = txt3:GetRegionSize()
		end
	end
	
	local width = ImageWidth * num_children + txt1_w + txt2_w + txt3_w + Spacing * num_children + ChildSpacing * (num_children - 1)
	
	if width > self.width then
		self.width = width
	end
	
	local left = width/2 * -1
	
	img1:SetPosition(left + ImageWidth/2, pos_y)
	txt1:SetPosition(left + ImageWidth + txt1_w/2 + Spacing, pos_y )
	self:AddChild(img1)
	self:AddChild(txt1)
	
	if child2 then
		img2:SetPosition(left + ImageWidth * 1.5 + txt1_w + Spacing + ChildSpacing, pos_y)
		txt2:SetPosition(left + ImageWidth * 2 + txt1_w + txt2_w/2 + Spacing * 2 + ChildSpacing, pos_y )
		self:AddChild(img2)
		self:AddChild(txt2)
		if child3 then
			img3:SetPosition(left + ImageWidth * 2.5 + txt1_w + txt2_w + Spacing * 2 + ChildSpacing * 2, pos_y )
			txt3:SetPosition(left + ImageWidth * 3 + txt1_w + txt2_w + txt3_w/2 + Spacing * 3 + ChildSpacing * 2, pos_y )
			self:AddChild(img3)
			self:AddChild(txt3)
		end
	end
end

ENERGY_LEVELS = 
{
	EMPTY = 0,
	LOW = 10,
	MID = 20,
	HIGH = 50,
}

local function ConfigureBatteryIcon(val, fullhunger)
	if fullhunger then return "battery_high", BATTERYCOLORS.HIGH end

	if val <= ENERGY_LEVELS.EMPTY then return "battery_empty", BATTERYCOLORS.CRITICAL
	elseif val <= ENERGY_LEVELS.LOW then return "battery_critical", BATTERYCOLORS.CRITICAL
	elseif val <= ENERGY_LEVELS.MID then return "battery_low", BATTERYCOLORS.LOW
	elseif val <= ENERGY_LEVELS.HIGH then return "battery_mid", BATTERYCOLORS.MID
	else return "battery_high", BATTERYCOLORS.HIGH
	end
end

function FoodInfo:AddEdibleRow(inst)
	local hungerval = inst.replica.inventoryitem:GetFoodHunger()
	local sanityval = inst.replica.inventoryitem:GetFoodSanity()
	local healthval = inst.replica.inventoryitem:GetFoodHealth()
	local hunger_low = inst.replica.inventoryitem:IsHungerLow()
	local sanity_low = inst.replica.inventoryitem:IsSanityLow()
	local health_low = inst.replica.inventoryitem:IsHealthLow()
	local fullhunger = inst.replica.inventoryitem:IsFullHungerRestore()
	local fullsanity = inst.replica.inventoryitem:IsFullSanityRestore()
	local fullhealth = inst.replica.inventoryitem:IsFullHealthRestore()
	local img_hunger = nil
	local txt_hunger = nil
	local img_sanity = nil
	local txt_sanity = nil
	local img_health = nil
	local txt_health = nil
	
	if hungerval ~= 0 or hunger_low or fullhunger then
		if self.owner.replica.systems then
			local battery, color = ConfigureBatteryIcon(hungerval, fullhunger)
			img_hunger = Image("images/"..tostring(battery)..".xml", tostring(battery)..".tex")
			img_hunger:SetTint(unpack(color))
			img_hunger:SetScale(0.102)
		else
			img_hunger = Image("images/foodvalue_images.xml", "hunger.tex")
		end
		txt_hunger = Text(NUMBERFONT, 42)
		txt_hunger:SetString(fullhunger and "∞" or hunger_low and "<1" or hungerval)
		if hungerval >= 0 then
			txt_hunger:SetColour(50/255, 205/255, 50/255, 1)
		else
			txt_hunger:SetColour(1, 0, 0, 1)
		end
	end
	if sanityval ~= 0 or sanity_low or fullsanity then
		img_sanity = Image("images/foodvalue_images.xml", "sanity.tex")
		txt_sanity = Text(NUMBERFONT, 42)
		txt_sanity:SetString(fullsanity and "∞" or sanity_low and "<1" or sanityval)
		if sanityval >= 0 then
			txt_sanity:SetColour(50/255, 205/255, 50/255, 1)
		else
			txt_sanity:SetColour(1, 0, 0, 1)
		end
	end
	if healthval ~= 0 or health_low or fullhealth then
		img_health = Image("images/foodvalue_images.xml", "health.tex")
		txt_health = Text(NUMBERFONT, 42)
		txt_health:SetString(fullhealth and "∞" or health_low and "<1" or healthval)
		if healthval >= 0 then
			txt_health:SetColour(50/255, 205/255, 50/255, 1)
		else
			txt_health:SetColour(1, 0, 0, 1)
		end
	end
	
	if not (hungerval == 0 and sanityval == 0 and healthval == 0) or (hunger_low or sanity_low or health_low) then
		self:AddChildren(img_hunger, txt_hunger, img_sanity, txt_sanity, img_health, txt_health, inst)
	end
end

function FoodInfo:UpdateInfo()
	self.width = 0
	if self.item and self.item.replica and self.item.replica.inventoryitem and self.item.replica.inventoryitem.classified then
		self:AddEdibleRow(self.item)
	end
end

function FoodInfo:GetSize()
	return self.width, self.height
end

function FoodInfo:GetWorldSize()
	--local scale = self:GetLooseScale() -- We could use this, but when the widget plays the scale up anim the position is gonna get messed up.
	-- Instead, let's use the scale it's eventually going to have
	return self.width * 1, self.height * 1
end

function FoodInfo:RefreshInfo()
	-- Killing all children and rebuilding the widget is cheaper than indexing the controls, checking if they're up to date and then updating them
	-- Maybe try adding EventListeners for % change? Still rebuild, but only when there's actual change.
	-- And still update. Check if the item has changed/there's no item in the slot.
	-- We'd have to index all values though. And the item.
	self:KillAllChildren()
	self:UpdateInfo()
	
	self:Show()
end

function FoodInfo:ShowInfo()
	if self.shown then return end

	self:KillAllChildren()
	self:UpdateInfo()
	
	self:Show()
end

function FoodInfo:HideInfo()
	self:Hide()
	
	self:KillAllChildren()
end

FoodInfo._StartUpdating = FoodInfo.StartUpdating
function FoodInfo:StartUpdating()
	self:_StartUpdating()
	self.active = true
end

FoodInfo._StopUpdating = FoodInfo.StopUpdating
function FoodInfo:StopUpdating()
	self:_StopUpdating()
	self.active = false
end

-- Kills all its children, hides itself and stops updating next time it updates
function FoodInfo:SetInactive()
	self.active = false
end

function FoodInfo:OnUpdate(dt)
	self.time_since_last_update = self.time_since_last_update + dt
	
	if not self.active then
		self.time_since_last_update = 0
		self:HideInfo()
		self:StopUpdating()
		return
	end
	
	if self.time_since_last_update > 0.05 then
		self.time_since_last_update = 0
		
		if self.slot and self.slot.tile and self.slot.tile.item then
			self.item = self.slot.tile.item
			self:RefreshInfo()
			
		else
			self:KillAllChildren()
		end
	end
end

return FoodInfo