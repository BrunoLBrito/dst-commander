local PLUGIN_ID = "brazuka_death_announcer"

local function SendToPanel(action, data)
    -- json.encode é nativo no DST
    print("[WEB_PANEL] " .. json.encode({action = action, data = data}))
end

-- ==========================================
-- 1. INTERCEPTAÇÃO DA GERACÃO DE STRING
-- ==========================================

local function MyCustomDeathAnnouncement(theDead, source, pkname, sourceispet)
    if not theDead or not source then return "" end

    -- Coleta o nome da vítima
    local victim = theDead:GetDisplayName() or "Alguém"
    local x, y, z = theDead.Transform:GetWorldPosition()
    local killer = "causas misteriosas"

    -- Lógica para identificar o assassino (baseada na original que você enviou)
    if pkname ~= nil then
        killer = pkname
    else
        local upper_source = string.upper(tostring(source))

        -- Casos especiais do jogo
        if upper_source == "NIL" then
            killer = (theDead.prefab == "waxwell") and "Charlie" or
                         "a Escuridão"
        elseif upper_source == "UNKNOWN" then
            killer = "travessuras"
        elseif upper_source == "MOOSE" then
            killer = "Moose/Goose"
        else
            -- Tenta traduzir o nome do monstro/item
            killer = STRINGS.NAMES[upper_source] or source
        end
    end

    local messages = {
        "LUTO: " .. victim .. " foi de arrasta para baixo por " .. killer .. "!",
        victim .. " foi de Americanas por causa de " .. killer .. "!",
        victim .. " assinou o contrato com o Vasco por causa de " .. killer ..
            "!",
        "Ih rapaz... " .. victim .. " virou lanche de " .. killer .. "!",
        "Atenção: " .. victim .. " virou saudade após encontrar " .. killer ..
            "!", victim .. " tentou amizade com " .. killer .. " e se deu mal!",
        victim .. " desinstalou a vida por causa de " .. killer .. "!"
    }

    local msg = messages[math.random(#messages)]

    -- Envia como anúncio global de chat
    TheNet:Announce(msg, nil, nil, "death")

    -- Envio de dados estruturados para o GO capturar
    local info = {
        name = victim,
        userid = theDead.userid or "unknown",
        reason = killer,
        day = (TheWorld and TheWorld.state and TheWorld.state.cycles or 0) + 1,
        coords = {x = x, y = y, z = z}
    }
    SendToPanel("PLAYER_DEATH", info)

    -- RETORNO CRUCIAL: Retornamos vazio para silenciar a mensagem original do jogo
    return ""
end

-- Sobrescreve a função global de forma segura para o Strict Mode
rawset(_G, "GetNewDeathAnnouncementString", MyCustomDeathAnnouncement)

-- ==========================================
-- 2. JANITOR (LIMPEZA DE SEMENTES)
-- ==========================================

local activePlugins = rawget(_G, "MyActivePlugins")
if not activePlugins then
    activePlugins = {}
    rawset(_G, "MyActivePlugins", activePlugins)
end

if activePlugins[PLUGIN_ID] then activePlugins[PLUGIN_ID]:Cancel() end

local function DoServerCleanup()
    local count = 0
    for k, v in pairs(Ents) do
        if v.prefab == "seeds" and v.components.inventoryitem and
            not v.components.inventoryitem:IsHeld() then
            v:Remove()
            count = count + 1
        end
    end
    if count > 0 then
        print("+++ JANITOR: " .. count .. " sementes removidas.")
    end
end

activePlugins[PLUGIN_ID] = TheWorld:DoPeriodicTask(600, DoServerCleanup)

print("+++ Plugin: Kill Feed (Silent Mode) e Janitor ativados!")
