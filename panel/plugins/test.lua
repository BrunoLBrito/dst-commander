-- Nome único para este plugin
local PLUGIN_ID = "brazuka_welcome_system"

-- 1. LIMPEZA SEGURA (rawget não dispara o erro de 'not declared')
local activePlugins = rawget(_G, "MyActivePlugins")
if activePlugins and activePlugins[PLUGIN_ID] then
    local old_callback = activePlugins[PLUGIN_ID]
    TheWorld:RemoveEventCallback("ms_playerjoined", old_callback)
    print(">>> Plugin Antigo Removido: " .. PLUGIN_ID)
end

-- 2. LÓGICA
local function OnPlayerJoined(src, player)
    if player == nil then return end

    player:DoTaskInTime(4, function()
        if player:IsValid() then
            local name = player:GetDisplayName() or "Sobrevivente"
            local char_code = player.prefab or "unknown"
            local char_name =
                (STRINGS.CHARACTER_NAMES[string.upper(char_code)]) or char_code

            local msg = "INJETADO: Seja bem-vindo(a) " .. name .. " (" ..
                            char_name .. ") ao BrazukaBR!"
            TheNet:Announce(msg, nil, nil, "join_game")

            if player.components.talker then
                player.components.talker:Say("Vamos à luta!")
            end
        end
    end)
end

-- 3. REGISTRO SEGURO
if not activePlugins then
    activePlugins = {}
    rawset(_G, "MyActivePlugins", activePlugins)
end
activePlugins[PLUGIN_ID] = OnPlayerJoined

-- 4. ATIVAÇÃO
TheWorld:ListenForEvent("ms_playerjoined", OnPlayerJoined)

print("+++ Plugin Novo Injetado: " .. PLUGIN_ID)
