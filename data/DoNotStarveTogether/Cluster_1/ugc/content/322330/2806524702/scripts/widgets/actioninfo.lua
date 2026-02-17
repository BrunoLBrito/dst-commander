local UIAnim = require "widgets/uianim"
local Text = require "widgets/text"
local Image = require "widgets/image"
local Widget = require "widgets/widget"

local easing = require("easing")

local ActionInfo = Class(Widget, function(self, owner, lmb)
    Widget._ctor(self, "ActionInfo")
	
	self.owner = owner
	self.lmb = lmb
    self.rmb = not lmb
	self.width = 0
	self.height = 48
	
	self.relative_scale = 0.5
	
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

function ActionInfo:AddChildren(img1, txt1, img2, txt2, img3, txt3, inst)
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

	local height_mod = 0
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

function ActionInfo:AddInfoRow(id)
	local hungerval = self.owner.replica.hunger:GetActionHunger(id)
	local sanityval = self.owner.replica.sanity:GetActionSanity(id)
	local healthval = self.owner.replica.health:GetActionHealth(id)
	local hunger_low = self.owner.replica.hunger:IsActionHungerLow(id)
	local sanity_low = self.owner.replica.sanity:IsActionSanityLow(id)
	local health_low = self.owner.replica.health:IsActionHealthLow(id)
	local hungerovertime = self.owner.replica.hunger:IsActionHungerOvertime(id)
	local sanityovertime = self.owner.replica.sanity:IsActionSanityOvertime(id)
	local healthovertime = self.owner.replica.health:IsActionHealthOvertime(id)
	local img_hunger = nil
	local txt_hunger = nil
	local img_sanity = nil
	local txt_sanity = nil
	local img_health = nil
	local txt_health = nil
	
	if hungerval ~= 0 or hunger_low then
		if self.owner.replica.systems then 
			img_hunger = Image("images/battery_high.xml", "battery_high.tex")
			img_hunger:SetTint(unpack(BATTERYCOLORS.HIGH))
			img_hunger:SetScale(0.102)
		else
			img_hunger = Image("images/actionvalue_images.xml", "hunger.tex")
		end
		txt_hunger = Text(NUMBERFONT, 42)
        local str = hunger_low and "<1" or hungerval
        if hungerovertime then str = str.." / min" end
		txt_hunger:SetString(str)
		if hungerval >= 0 then
			txt_hunger:SetColour(50/255, 205/255, 50/255, 1)
		else
			txt_hunger:SetColour(1, 0, 0, 1)
		end
	end
	if sanityval ~= 0 or sanity_low then
		img_sanity = Image("images/actionvalue_images.xml", "sanity.tex")
		txt_sanity = Text(NUMBERFONT, 42)
        local str = sanity_low and "<1" or sanityval
        if sanityovertime then str = str.." / min" end
		txt_sanity:SetString(str)
		if sanityval >= 0 then
			txt_sanity:SetColour(50/255, 205/255, 50/255, 1)
		else
			txt_sanity:SetColour(1, 0, 0, 1)
		end
	end
	if healthval ~= 0 or health_low then
		img_health = Image("images/actionvalue_images.xml", "health.tex")
		txt_health = Text(NUMBERFONT, 42)
        local str = health_low and "<1" or healthval
        if healthovertime then str = str.." / min" end
		txt_health:SetString(str)
		if healthval >= 0 then
			txt_health:SetColour(50/255, 205/255, 50/255, 1)
		else
			txt_health:SetColour(1, 0, 0, 1)
		end
	end
	
	if not (hungerval == 0 and sanityval == 0 and healthval == 0) or (hunger_low or sanity_low or health_low) then
		self:AddChildren(img_hunger, txt_hunger, img_sanity, txt_sanity, img_health, txt_health)
	end
end

function ActionInfo:UpdateInfo(id)
	self.width = 0
    self.action = id
    self:AddInfoRow(id)
end

function ActionInfo:GetSize()
	return self.width, self.height
end

function ActionInfo:GetWorldSize()
	--local scale = self:GetLooseScale() -- We could use this, but when the widget plays the scale up anim the position is gonna get messed up.
	-- Instead, let's use the scale it's eventually going to have
	return self.width * 1, self.height * 1
end

function ActionInfo:RefreshInfo()
    if not self.action then return end
	-- Killing all children and rebuilding the widget is cheaper than indexing the controls, checking if they're up to date and then updating them
	-- Maybe try adding EventListeners for % change? Still rebuild, but only when there's actual change.
	-- And still update. Check if the item has changed/there's no item in the slot.
	-- We'd have to index all values though. And the item.
	self:KillAllChildren()
	self:UpdateInfo(self.action)
	self:Show()
end

ActionInfo._StartUpdating = ActionInfo.StartUpdating
function ActionInfo:StartUpdating()
	self:_StartUpdating()
end

ActionInfo._StopUpdating = ActionInfo.StopUpdating
function ActionInfo:StopUpdating()
	self:_StopUpdating()
end

-- Kills all its children, hides itself.
function ActionInfo:SetInactive()
	self:Hide()
	self:KillAllChildren()
    self.action = nil
end

function ActionInfo:OnUpdate(dt)
    
    if self.owner.components == nil or self.owner.components.playercontroller == nil or not self.owner.components.playercontroller:UsingMouse() or not self.owner:IsActionsVisible()
        or self.owner.components.playercontroller.deployplacer ~= nil or self.owner.components.playercontroller.placer ~= nil then
        if self.shown then
            self:SetInactive()
        end
        return
    elseif not self.shown then
        self:Show()
    end
	
	if not self.shown then return end
    
    local lmb
    local rmb
    if self.lmb then
        lmb = self.owner.components.playercontroller:GetLeftMouseAction()
        if lmb ~= nil and lmb.action and lmb.action.statcost ~= nil then
            self:UpdateInfo(lmb.action.id)
        else
            self:SetInactive()
            return
        end
    elseif self.rmb then
        rmb = self.owner.components.playercontroller:GetRightMouseAction()
        if rmb ~= nil and rmb.action and rmb.action.statcost ~= nil then
            self:UpdateInfo(rmb.action.id)
        else
            self:SetInactive()
            return
        end
    end
    
    self.time_since_last_update = self.time_since_last_update + dt
	if self.time_since_last_update > 0.01 then
		self.time_since_last_update = 0
		self:RefreshInfo()
	end
end

return ActionInfo