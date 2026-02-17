
-------------------------------------------------------------------------------
-- ModifierListExtension manages modifiers applied by external sources similar to SourceModifierList but with alternative functions.
--   Optionally, it will also handle multiple modifiers from the same source, 
--   provided a key is passed in for each modifiers
-------------------------------------------------------------------------------

ModifierListExtension = Class(function(self, inst, base_value, fn)
    self.inst = inst

    -- Private members
    self._modifiers = {}
    if base_value ~= nil then
        self._modifier = base_value
        self._base = base_value
    else
        self._modifier = 1
        self._base = 1
    end
    
    self._fn = fn or ModifierListExtension.minimum
end)

--The modifier will always be the minimum value on the modifier list.
ModifierListExtension.minimum = function(a, b)
    return math.min(a, b)
end

--The modifier will always be the maximum value on the modifier list.
ModifierListExtension.maximum = function(a, b)
    return math.max(a, b)
end

-------------------------------------------------------------------------------
function ModifierListExtension:Get()
	return self._modifier
end

-------------------------------------------------------------------------------
--Have to make sure that the base is only returned if the modifier list is empty when using maxmimum and minimum.
local function RecalculateModifier(inst)
	local m = inst._base
	if inst._fn == ModifierListExtension.minimum and next(inst._modifiers) ~= nil then
		m = math.huge
	elseif inst._fn == ModifierListExtension.maximum and next(inst._modifiers) ~= nil then
		m = -math.huge
	end
		for source, src_params in pairs(inst._modifiers) do
			for k, v in pairs(src_params.modifiers) do
				print(tostring(inst).." Modifer val: "..tostring(m))
				m = inst._fn(m, v)
			end
		end
	print(tostring(inst).." Final val: "..tostring(m))
	inst._modifier = m
end

-------------------------------------------------------------------------------
-- Source can be an object or a name. If it is an object, then it will handle 
--   removing the multiplier if the object is forcefully removed from the game.
-- Key is optional if you are only going to have one multiplier from a source.
function ModifierListExtension:SetModifier(source, m, key)
	if source == nil then
		return
	end

    if key == nil then
        key = "key"
    end
    
    if m == nil or m == self._base then
        self:RemoveModifier(source, key)
        return
    end

    local src_params = self._modifiers[source]
    if src_params == nil then
        self._modifiers[source] = {
            modifiers = { [key] = m },
        }
        
        -- If the source is an object, then add a onremove event listener to cleanup if source is removed from the game
        if type(source) == "table" then
            self._modifiers[source].onremove = function(source)
                self._modifiers[source] = nil
                RecalculateModifier(self)
            end

            self.inst:ListenForEvent("onremove", self._modifiers[source].onremove, source)
        end
        
        RecalculateModifier(self)
    elseif src_params.modifiers[key] ~= m then
        src_params.modifiers[key] = m
        RecalculateModifier(self)
    end
end

-------------------------------------------------------------------------------
-- Key is optional if you want to remove the entire source
function ModifierListExtension:RemoveModifier(source, key)
    local src_params = self._modifiers[source]
    if src_params == nil then
        return
    elseif key ~= nil then
        src_params.modifiers[key] = nil
        if next(src_params.modifiers) ~= nil then
            --this source still has other keys
			RecalculateModifier(self)
            return
        end
    end
    
    --remove the entire source
    if src_params.onremove ~= nil then
        self.inst:RemoveEventCallback("onremove", src_params.onremove, source)
    end
    self._modifiers[source] = nil
    RecalculateModifier(self)
end

-------------------------------------------------------------------------------
-- Key is optional if you want to calculate the entire source
function ModifierListExtension:CalculateModifierFromSource(source, key)
    local src_params = self._modifiers[source]
    if src_params == nil then
        return self._base
    elseif key == nil then
        local m = self._base
        for k, v in pairs(src_params.modifiers) do
            m = self._fn(m, v)
        end
        return m
    end
    return src_params.modifiers[key] or self._base
end

-------------------------------------------------------------------------------
-- 
function ModifierListExtension:CalculateModifierFromKey(key)
    local m = self._base
    for source, src_params in pairs(self._modifiers) do
        for k, v in pairs(src_params.modifiers) do
			if k == key then
	            m = self._fn(m, v)
	        end
        end
    end
    return m
end



-------------------------------------------------------------------------------
return ModifierListExtension