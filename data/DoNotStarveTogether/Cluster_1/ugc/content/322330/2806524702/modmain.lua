PrefabFiles = {}
Assets = {}

local Kraken = GLOBAL.require("release_the_kraken")
Kraken:IndexGlobals(env)
AddPrefabPostInit("world", function() Kraken:IndexPostInitGlobals(env) end)
AddPlayerPostInit(function(player) Kraken:IndexThePlayer(env, player) end)

GLOBAL.DST_MINUS_MODS = {}
env.DST_MINUS_MODS = GLOBAL.DST_MINUS_MODS
--Useful for getting mod config data outside of modmain and modworldgenmain - GetModConfigData("config_key", DST_MINUS_MODS[modname])
DST_MINUS_MODS["DST Minus API"] = KnownModIndex:GetModActualName("DST Minus API", true) --Replace with this mod's name.

table.insert(PrefabFiles, "smoketrail")
table.insert(PrefabFiles, "rangeindicator")
table.insert(PrefabFiles, "leftovers")
table.insert(Assets, Asset( "ATLAS", "images/actionvalue_images.xml" ))
table.insert(Assets, Asset( "IMAGE", "images/actionvalue_images.tex" ))

table.insert(Assets, Asset("ANIM", "anim/leftovers.zip"))
table.insert(Assets, Asset("IMAGE", "images/inventoryimages/leftovers.tex"))
table.insert(Assets, Asset("ATLAS", "images/inventoryimages/leftovers.xml"))

modimport("tuning_and_strings.lua")
modimport("scripts/utilities.lua")
modimport("scripts/shared_dependencies.lua")
modimport("scripts/actioninfo_script.lua")

--Debug Commands

local function Crash()
	local crash = false
	assert(crash, "Basically just quits without saving.")
end

AddModRPCHandler(modname, "Crash", Crash)

local function SendCrashRPC()
	SendModRPCToServer(MOD_RPC[modname]["Crash"])
end

local function Reset()
	c_reset()
end

AddModRPCHandler(modname, "Reset", Reset)

local function SendResetRPC()
	SendModRPCToServer(MOD_RPC[modname]["Reset"])
end

local function GodMode(player)
	c_supergodmode(player)
	if player.components.bleeder then player.components.bleeder:StopBleeding() end
end

AddModRPCHandler(modname, "GodMode", GodMode)

local function SendGodModeRPC()
	SendModRPCToServer(MOD_RPC[modname]["GodMode"])
end

local function Save()
	c_save()
end

AddModRPCHandler(modname, "Save", Save)

local function SendSaveRPC()
	SendModRPCToServer(MOD_RPC[modname]["Save"])
end

local DEBUG = false
if DEBUG == true then
    TheInput:AddKeyDownHandler(KEY_F1, function() SendCrashRPC() end)
    TheInput:AddKeyDownHandler(KEY_F2, function() SendResetRPC() end)
    TheInput:AddKeyDownHandler(KEY_F3, function() SendGodModeRPC() end)
    TheInput:AddKeyDownHandler(KEY_F4, function() SendSaveRPC() end)
end