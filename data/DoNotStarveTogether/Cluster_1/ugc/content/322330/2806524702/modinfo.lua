name = "DST Minus API"
description = "Includes the shared API and dependencies for the other mods in the DST Minus mod collection."
author = "Ziro2k"
version = "1.1.2"

--[[

]]

icon_atlas = "DST Minus Logo.xml"
icon = "DST Minus Logo.tex"

DST_MINUS = true

api_version = 10

priority = 1000
server_filter_tags = {"DST_MINUS"}

dst_compatible = true

client_only_mod = false
all_clients_require_mod = true

local on_off_options = {
	{description = "On", data = true},
	{description = "Off", data = false},
}

configuration_options = {}

local function AddPatch(name, label, hover, default, options)
    options = options or on_off_options
    if default == nil then default = true end
	configuration_options[#configuration_options + 1] = {
		name = name,
		label = label,
        hover = hover,
		options = options,
		default = default
	}
end

--AddPatch("DebugKeys", "Debug Keys", "F1: Close server without saving. F2: Reset server. F3: Super godmode.\nF4: Save server.", false)