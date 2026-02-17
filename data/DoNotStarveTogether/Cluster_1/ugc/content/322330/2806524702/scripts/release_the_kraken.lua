--This script indexes every global reference to the scope of the mod environment, eliminating the need to append anything with GLOBAL in most cases.

--GLOBAL will still need to be used in the following scenarios:
--1) You are trying to change a global variable that is a value (tables and strings are passed by reference and do not need GLOBAL).
--3) You are assigning a new table of values or function to a global table or function.
--2) You are referencing a global variable that is a value but not meant to be constant (e.g. POPULATING) as it will not be updated when changed.
--3) You are referencing a global variable that has the same name as a mod environment variable (e.g. Prefabs)
--4) You are creating your own global variable of any kind, although you can immediately type env.myvar = GLOBAL.myvar to put it in your mod scope as well.

--TODO: It might be more efficient to just have the DST Minus API index all of the variables and have the other mods just index directly from its environment.

ReleaseTheKraken = {}

local function doIndexGlobals(env, timing)
    local t = GetTime()
	for k,v in pairs(_G) do
		if env[k] == nil then 
			env[k] = v
			--print("Global: "..tostring(k).." Value: "..tostring(v).." Timing: "..timing)
		end
	end
    local t2 = GetTime() - t
    print("Finished indexing "..timing.." globals in "..tostring(t2).." seconds.")
end

--This function indexes every global variable that already exists before the game is loaded (most notably TheNet and every constant in constants.lua).
--Call at the top of modmain.
function ReleaseTheKraken:IndexGlobals(env)
	doIndexGlobals(env, "Pre Init")
end

--Essentially the same as IndexGlobals, but is called after the world is initialized and indexes any remaining variables that were not yet instantiated.
--Call below IndexGlobals in modmain from within AddPrefabPostInit("world")
function ReleaseTheKraken:IndexPostInitGlobals(env)
	doIndexGlobals(env, "Post Init")
	
	--Final check for any stragglers.
	TheWorld:DoTaskInTime(0, function() doIndexGlobals(env, "Super Post Init") end)
end

--The timing for the initialization of ThePlayer (for clients) requires an event listener.
--Call below IndexPostInitGlobals in modmain from within AddPlayerPostInit())
function ReleaseTheKraken:IndexThePlayer(env, player)
	if TheNet:IsDedicated() then return end
	if not player.IndexThePlayerListeners then
		player.IndexThePlayerListeners = {}
	end
	
	player.IndexThePlayerListeners[env] = function()
		if ThePlayer ~= nil then
			env.ThePlayer = ThePlayer
			--print("ThePlayer has been indexed for "..tostring(env.ThePlayer))
			player:RemoveEventCallback("setowner", player.IndexThePlayerListeners[env])
			player.IndexThePlayerListeners[env] = nil
		end
	end 
	player:ListenForEvent("setowner", player.IndexThePlayerListeners[env])
end

--[[

The top of modmain should look something like this:

local Kraken = GLOBAL.require("release_the_kraken")
Kraken:IndexGlobals(env)
AddPrefabPostInit("world", function() Kraken:IndexPostInitGlobals(env) end)
AddPlayerPostInit(function(player) Kraken:IndexThePlayer(env, player) end)

]]

return ReleaseTheKraken

