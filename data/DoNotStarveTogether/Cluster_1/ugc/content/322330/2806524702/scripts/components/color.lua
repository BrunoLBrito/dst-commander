local Color = Class(function(self, inst)
    self.inst = inst

	self.has_default = false

	self._red = 1
	self._green = 1
	self._blue = 1
	self._alpha = 1
	
	self.red = 1
	self.green = 1
	self.blue = 1
	self.alpha = 1
	
	self.fading = false

	self.time = 0
	self.timepassed = 0

	self.colorsets = {}
	self.enabledcolorsets = {}
	self.activecolorset = "default"
	
	self.currentpriority = 0
	
	self.StartFadingFn = nil
	self.FinishedFadingFn = nil
	
	--Looping variables
	self.looping = false
	self.loopred = 1
	self.loopgreen = 1
	self.loopblue = 1
	self.loopalpha = 1
	self.loop_defaultcycle = false
	self.loopdelay = 0
	self.delaytimepassed = 0
end,
nil,
{
})

--The default color set is saved automatically the first time the color set is changed. 
--To set the default color set, use SetMultColour( e.g. in the prefab file) before enabling any color sets.
--Can also be overridden manually via SaveColorSet
local function SaveDefaultColorSet(self, r, g, b, a, override)
    if self:ColorSetExists("default") and not override then
        print("There is already a default color set on "..tostring(self.inst).."!")
		self.has_default = true
        return
    end
	print("Default color: r: "..tostring(r).." g: "..tostring(g).." b: "..tostring(b))
    self.colorsets["default"] =
    {
        red = r or 1,
        green = g or 1,
        blue = b or 1,
        alpha = a or 1,
		priority = 0,
		loop = false,
		looptime = 1,
		delay = 0,
    }
	
	self.enabledcolorsets["default"] = self.colorsets["default"]
	self.has_default = true
end

local function EndFade(self)
	--Set all values to final values and push an event
	self.inst:StopUpdatingComponent(self)
	self.inst.AnimState:SetMultColour(self.red, self.green, self.blue, self.alpha)
	self.delaying = false
	self.fading = false
	self.inst:PushEvent("donefading", {colorset = self.activecolorset})
	if self.FinishedFadingFn ~= nil then
		self.FinishedFadingFn(self.inst)
	end
end

--Fade to the chosen color values in the selected amount of time. A time of 0 or nil is instantaneous.
local function FadeToColor(self, r, g, b, a, time, loop, delay)
	if self.fading then
		self.looping = false
		EndFade(self)
	end
	self._red, self._green, self._blue, self._alpha = self.inst.AnimState:GetMultColour()
	--The first time color is changed, save the current colors as the default color set.
	if not self.has_default then
		SaveDefaultColorSet(self, self._red, self._green, self._blue, self._alpha)
	end
	self.red = r or 1
	self.green = g or 1
	self.blue = b or 1
	self.alpha = a or 1
	self.time = time or 0
	self.timepassed = 0
	self.inst:PushEvent("startfading", {colorset = self.activecolorset})
	if self.StartFadingFn ~= nil then
		self.StartFadingFn(self.inst)
	end
	self.fading = true
	if loop then 
		self.looping = true
		self.loop_defaultcycle = false
		self.loopdelay = delay
		self.loopred = self.red
		self.loopgreen = self.green
		self.loopblue = self.blue
		self.loopalpha = self.alpha
	end
	if self.time > 0 then
		self.inst:StartUpdatingComponent(self)
	else
		EndFade(self)
	end
end

--Save a color preset. Lower priority presets will be masked by higher priority ones.
function Color:SaveColorSet(r, g, b, a, name, priority)
	if name == "default" or name == "Default" then
        SaveDefaultColorSet(self, r, g, b, a, true)
        print("Overwriting default color set on "..tostring(self.inst))
		--print("The default color set cannot be manually saved on "..tostring(self.inst)..".")
		return
    elseif self:ColorSetExists(name) then
        print("Overwriting color set with the name "..tostring(name).." on "..tostring(self.inst).."!")
    end
	
	--The lowest priority is 1.
	if priority and priority < 1 then priority = 1 end
	
    self.colorsets[name] =
    {
        red = r or 1,
        green = g or 1,
        blue = b or 1,
        alpha = a or 1,
		priority = priority or 1,
		loop = false,
		looptime = 1,
		delay = 0,
    }
end 

--Save a color set as a loop. Loops continuously alternate between the chosen color and the default color set.
--The delay represents a period of inactivity between complete cycles, and is 0 by default.
-- function Color:SaveColorLoop(r, g, b, a, name, priority, delay)
	-- if name == "default" or name == "Default" then
		-- print("The default color set cannot be manually saved on "..tostring(self.inst)..".")
		-- return
    -- elseif self:ColorSetExists(name) then
        -- print("Overwriting color loop with the name "..tostring(name).." on "..tostring(self.inst).."!")
    -- end
	
	--The lowest priority is 1.
	-- if priority and priority < 1 then priority = 1 end
	
    -- self.colorsets[name] =
    -- {
        -- red = r or 1,
        -- green = g or 1,
        -- blue = b or 1,
        -- alpha = a or 1,
		-- priority = priority or 1,
		-- loop = true,
		-- looptime = 1,
		-- delay = delay or 0
    -- }
-- end 

--Applies the color values of the highest priority color set.
local function ApplyColorSet(self, name, time)
	if self:IsColorSetEnabled(name) then
		local r = self.enabledcolorsets[name].red 
		local g = self.enabledcolorsets[name].green 
		local b = self.enabledcolorsets[name].blue 
		local a = self.enabledcolorsets[name].alpha
		local loop = self.enabledcolorsets[name].loop
		time = loop and self.enabledcolorsets[name].looptime or time
		local delay = loop and self.enabledcolorsets[name].delay or nil
		FadeToColor(self, r, g, b, a, time, loop, delay)
	else
		 print("Cannot apply color set with the name "..tostring(name).." because it does not exist on "..tostring(self.inst).."!")
	end
end 

--Look through the currently enabled color sets and find the one with the highest priority.
function Color:UpdateActiveColorSet(time)
	local colorset = nil
	local priority = -1
	for k, v in pairs(self.enabledcolorsets) do
		if v.priority > priority then
			priority = v.priority
			colorset = k
		end
	end	
	if colorset then
		--If the highest priority color set is the one that is currently active, don't reapply it.
		if colorset ~= self.activecolorset then
			self.activecolorset = colorset
			ApplyColorSet(self, colorset, time)
		end
	else
		print("Could not find any colorsets to activate on "..tostring(self.inst).."!")
	end
end

--Check if a particular color set has been saved.
function Color:ColorSetExists(name)
    return self.colorsets[name] ~= nil
end

--Check if a particular color set is enabled.
function Color:IsColorSetEnabled(name)
    return self.enabledcolorsets[name] ~= nil
end

function Color:GetActiveColorSet()	
	return self.activecolorset
end

--Copies all of the color sets from one entity to another. Set the enable flag to copy enabled colorsets them as well.
function Color:CopyColorSets(copytarget, enable)
	if copytarget.components.color == nil then
		copytarget:AddComponent("color")
	end
	copytarget.components.color.colorsets = deepcopy(self.colorsets)
	if enable then
		copytarget.components.color.enabledcolorsets = deepcopy(self.enabledcolorsets)
		copytarget.components.color:UpdateActiveColorSet(0)
	end
end

--Enable the chosen color set, and then update the active color set. Time is the fade duration (or loop period for loops).
function Color:EnableColorSet(name, time)
	if name == "default" or name == "Default" then
		print("The default color set is always enabled on "..tostring(self.inst)..".")
		return
	elseif self:ColorSetExists(name) and not self:IsColorSetEnabled(name) then
		self.enabledcolorsets[name] = self.colorsets[name]
		if self.enabledcolorsets[name].loop then
			self.enabledcolorsets[name].looptime = time
		end
		self:UpdateActiveColorSet(time)
		self.inst:PushEvent("colorsetschanged", {colorset = name, time = time,  enable = true})
	else
		print("Cannot enable color set with the name "..tostring(name).." because it does not exist or is already enabled on "..tostring(self.inst).."!")
	end
end 

--Disable the chosen color set, and then update the active color set. Time is the fade duration, but is irrelevant for loops.
function Color:DisableColorSet(name, time)
	if name == "default" or name == "Default" then
		print("The default color set can not be disabled on "..tostring(self.inst)..".")
		return
	elseif self:IsColorSetEnabled(name) then
		self.enabledcolorsets[name] = nil
		self:UpdateActiveColorSet(time)
		self.inst:PushEvent("colorsetschanged", {colorset = name, time = time, enable = false})
	else
		print("Cannot disable color set with the name "..tostring(name).." because it is not enabled on "..tostring(self.inst).."!")
	end
end

function Color:OnUpdate(dt)	
	if self.delaying then
		self.delaytimepassed = self.delaytimepassed + dt
		if self.delaytimepassed >= self.loopdelay then
			self.delaying = false
		end
		return
	end
		
	self.timepassed = self.timepassed + dt
	local t = self.timepassed/self.time
	if t > 1 then
		t = 1
	end 	
	
	self.inst.AnimState:SetMultColour(
	Lerp(self._red, self.red, t), 
	Lerp(self._green, self.green, t), 
	Lerp(self._blue, self.blue, t),
	Lerp(self._alpha, self.alpha, t))

	if self.timepassed >= self.time then
		if self.looping then
			self.inst.AnimState:SetMultColour(self.red, self.green, self.blue, self.alpha)
			self.timepassed = 0
			if not self.loop_defaultcycle then
				self.loop_defaultcycle = true
				self.red = self.enabledcolorsets["default"].red
				self.green = self.enabledcolorsets["default"].green
				self.blue = self.enabledcolorsets["default"].blue
				self.alpha = self.enabledcolorsets["default"].alpha
				self._red = self.loopred
				self._green = self.loopgreen
				self._blue = self.loopblue
				self._alpha = self.loopalpha
			else
				if self.loopdelay > 0 then
					self.delaying = true
					self.delaytimepassed = 0
				end
				self.loop_defaultcycle = false
				self._red = self.enabledcolorsets["default"].red
				self._green = self.enabledcolorsets["default"].green
				self._blue = self.enabledcolorsets["default"].blue
				self._alpha = self.enabledcolorsets["default"].alpha
				self.red = self.loopred
				self.green = self.loopgreen
				self.blue = self.loopblue
				self.alpha = self.loopalpha
			end
		else
			EndFade(self)
		end
	end
end

-- function Color:OnSave()
	-- local data = 
	-- { 
		-- servos_active = self.servos_active,
		-- spark_active = self.spark_active,
		-- brainwave_active = self.brainwave_active,
		-- telelocation_active = self.telelocation_active,
		
		-- servos_built = self.servos_built,
		-- spark_built = self.spark_built,
		-- brainwave_built = self.brainwave_built,
		-- telelocation_built = self.telelocation_built,
	-- }
    -- return data
-- end

-- function Color:OnLoad(data)
	-- if data.servos_active == true then
		-- self.servos_active = true
	-- end
	-- if data.spark_active == true then
		-- self.spark_active = true
	-- end
	-- if data.brainwave_active == true then
		-- self.brainwave_active = true
	-- end
	-- if data.telelocation_active == true then
		-- self.telelocation_active = true
	-- end
	-- if data.servos_built == true then
		-- self.servos_built = true
	-- end
	-- if data.spark_built == true then
		-- self.spark_built = true
	-- end

	-- if data.brainwave_built == true then
		-- self.brainwave_built = true
	-- end
	-- if data.telelocation_built == true then
		-- self.telelocation_built = true
	-- end
	-- self:UpdateColors()
	-- self:UpdateRecipes()
-- end

return Color