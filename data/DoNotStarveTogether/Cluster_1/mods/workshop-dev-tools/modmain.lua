--------------------------------------------------------------------------
-- REFERÊNCIAS GLOBAIS
--------------------------------------------------------------------------
local GLOBAL = GLOBAL
local TheNet = GLOBAL.TheNet
local SpawnPrefab = GLOBAL.SpawnPrefab
local rawget = GLOBAL.rawget

--------------------------------------------------------------------------
-- CONFIGURAÇÕES
--------------------------------------------------------------------------
local ENABLE_WELCOME = GetModConfigData("ENABLE_WELCOME") ~= false
local ENABLE_LOOT_CHEST = GetModConfigData("ENABLE_LOOT_CHEST") ~= false
local EMPTY_CHEST_TIME = GetModConfigData("EMPTY_CHEST_TIME") or 60

-- CONFIG DOS BAÚS
local CHEST_PREFAB = "treasurechest"
local CHEST_SLOTS = 9
local CHEST_SPACING = 1.5

--------------------------------------------------------------------------
-- CONTROLE DE SESSÃO
--------------------------------------------------------------------------
if rawget(GLOBAL, "MOD_WELCOME_SESSION") == nil then
    GLOBAL.MOD_WELCOME_SESSION = {}
end

-- ===========================================================================
-- LISTA DE VIPS (Não perdem itens ao sair)
-- ===========================================================================
local VIP_LIST = {
    ["KU_voGjDywU"] = true,
    ["KU_QFsp3ZwL"] = true,
    ["KU_PGRXlAgA"] = true, -- secondaria
    ["KU_Vmhin6EG"] = true,
    ["KU_OYtV7eNU"] = true,
    ["KU_Nc1I9htq"] = true,
    ["KU_3oOtW4oj"] = true
}

local IGNORED_BOSSES = {
    ["alterguardian_phase1"] = true, -- Celestial Phase 1
    ["alterguardian_phase2"] = true, -- Celestial Phase 2
    ["deer_red"] = true, -- Cervo do Klaus
    ["deer_blue"] = true, -- Cervo do Klaus
    ["antlion_sinkhole"] = true
}

--------------------------------------------------------------------------
-- FUNÇÕES DE EFEITO E UTILIDADE
--------------------------------------------------------------------------
local function PlaySmokePuff(x, y, z)
    local start_fx = SpawnPrefab("die_fx")
    if start_fx then
        start_fx.Transform:SetPosition(x, y, z)
        start_fx.Transform:SetScale(.5, .5, .5)
    end
end

--------------------------------------------------------------------------
-- LÓGICA DE AUTO-REMOÇÃO (BAÚ VAZIO)
--------------------------------------------------------------------------
local function MonitorEmptyChest(inst)
    if EMPTY_CHEST_TIME < 0 then return end -- Se "Nunca", ignora

    -- Criamos uma tarefa que roda repetidamente
    if inst.empty_check_task then inst.empty_check_task:Cancel() end

    inst.empty_check_task = inst:DoPeriodicTask(5, function(chest)
        if chest.components.container and chest.components.container:IsEmpty() then
            -- Se estiver vazio, inicia ou mantém a contagem
            chest.seconds_empty = (chest.seconds_empty or 0) + 5

            if chest.seconds_empty >= EMPTY_CHEST_TIME then
                local x, y, z = chest.Transform:GetWorldPosition()
                PlaySmokePuff(x, y, z)
                chest:Remove()
            end
        else
            -- Se alguém colocar algo dentro, reseta o contador
            chest.seconds_empty = 0
        end
    end)
end

--------------------------------------------------------------------------
-- FUNÇÕES AUXILIARES
--------------------------------------------------------------------------
local function IsAdmin(userid)
    if not userid then return false end

    local clients = TheNet:GetClientTable()
    if clients then
        for _, v in ipairs(clients) do
            if v.userid == userid and v.admin then return true end
        end
    end
    return false
end

-- Verifica se é VIP (Pela lista manual acima)
local function IsVip(userid)
    if not userid then return false end
    return VIP_LIST[userid] == true
end

local function SendToPanel(action, data)
    if GLOBAL.json then
        print("[WEB_PANEL] " ..
                  GLOBAL.json.encode({action = action, data = data}))
    end
end

-- Função para processar a derrota (Unificada)
local function ProcessBossDefeat(inst, data)
    -- Proteção: Se não existe, se já anunciou ou se é para ignorar
    if not inst or inst._announced_defeat then return end

    local prefab = inst.prefab
    if IGNORED_BOSSES[prefab] then return end

    if prefab == "klaus" then
        -- Se a função existir e retornar FALSE, significa que ele ainda está na Fase 1 (acorrentado)
        if data.inst.IsUnchained and not data.inst:IsUnchained() then
            return
        end
    end

    if prefab ~= "klaus" then
        inst._announced_defeat = true -- Marca para nunca repetir o anúncio deste boss
    end

    local boss_name = inst:GetDisplayName() or prefab
    local killer_name = "o destino"

    -- Lógica para identificar quem deu o golpe final
    if data and data.afflicter then
        if data.afflicter:HasTag("player") then
            killer_name = data.afflicter:GetDisplayName()
        elseif data.afflicter.components.follower and
            data.afflicter.components.follower.leader then
            local leader = data.afflicter.components.follower.leader
            if leader and leader:HasTag("player") then
                killer_name = data.afflicter:GetDisplayName() ..
                                  " (seguidor de " .. leader:GetDisplayName() ..
                                  ")"
            end
        else
            killer_name = data.afflicter:GetDisplayName() or prefab
        end
    end

    if prefab == 'sharkboi' then boss_name = "Frostjaw" end

    local msg = boss_name .. " foi derrotado! O golpe final foi dado por " ..
                    killer_name .. ". Parabéns!"

    -- Anúncio no Chat (Estilo morte - Caveira Vermelha)
    TheNet:Announce(msg, nil, nil, "death")

    -- Envia para o Web Panel
    SendToPanel("BOSS_KILLED", {
        name = boss_name,
        killer = killer_name,
        prefab = prefab,
        day = GLOBAL.TheWorld.state.cycles + 1
    })
end

--------------------------------------------------------------------------
-- SEGURANÇA DO BAÚ (REUTILIZÁVEL)
--------------------------------------------------------------------------
local function ApplyChestSecurity(chest)
    if not chest or not chest.owner_userid then return end

    -- ANTI-FOGO
    if chest.components.burnable then chest:RemoveComponent("burnable") end
    if chest.components.propagator then chest:RemoveComponent("propagator") end

    -- SEGURANÇA E LÓGICA DE DESTRUIÇÃO (ANTI-FARM)
    if chest.components.workable then
        local old_onwork = chest.components.workable.onwork

        -- 1. CONTROLE DE QUEM PODE BATER (ANTI-GRIEF)
        chest.components.workable:SetOnWorkCallback(
            function(inst, worker, workleft)
                if worker and
                    (worker.userid == inst.owner_userid or
                        IsAdmin(worker.userid)) then
                    if old_onwork then
                        old_onwork(inst, worker, workleft)
                    end
                else
                    if worker and worker.components.talker then
                        worker.components.talker:Say("Não posso quebrar isso.")
                    end
                    inst.components.workable:SetWorkLeft(10)
                end
            end)

        -- 2. O QUE ACONTECE QUANDO QUEBRA (ANTI-FARM)
        chest.components.workable:SetOnFinishCallback(
            function(inst, worker)
                if inst.components.container then
                    inst.components.container:DropEverything()
                end

                local fx = SpawnPrefab("collapse_small")
                if fx then
                    fx.Transform:SetPosition(inst.Transform:GetWorldPosition())
                    fx:SetMaterial("wood")
                end

                inst:Remove()
            end)
    end

    -- ANTI-ROUBO (ABRIR)
    if chest.components.container then
        local old_Open = chest.components.container.Open
        chest.components.container.Open =
            function(self, doer)
                if doer and
                    (doer.userid == chest.owner_userid or IsAdmin(doer.userid)) then
                    return old_Open(self, doer)
                else
                    if doer and doer.components.talker then
                        doer.components.talker:Say("Isso não me pertence!")
                    end
                    return false
                end
            end

        -- Ativar monitoramento de baú vazio
        MonitorEmptyChest(chest)

    end
end

--------------------------------------------------------------------------
-- PERSISTÊNCIA DO BAÚ (SAVE / LOAD)
--------------------------------------------------------------------------
AddPrefabPostInit("treasurechest", function(inst)
    local _OnSave = inst.OnSave
    inst.OnSave = function(inst, data)
        if _OnSave then _OnSave(inst, data) end
        if inst.owner_userid then
            data.owner_userid = inst.owner_userid
            data.owner_name = inst.owner_name
        end
    end

    local _OnLoad = inst.OnLoad
    inst.OnLoad = function(inst, data)
        if _OnLoad then _OnLoad(inst, data) end
        if data and data.owner_userid then
            inst.owner_userid = data.owner_userid
            inst.owner_name = data.owner_name

            if not inst.components.named then
                inst:AddComponent("named")
            end
            inst.components.named:SetName(
                "Loot Protegido de " .. (inst.owner_name or "Jogador"))

            ApplyChestSecurity(inst)
        end
    end
end)

--------------------------------------------------------------------------
-- MONITORAMENTO DE BOSSES ESPECIAIS (Daywalker, Sharkboi, etc.)
--------------------------------------------------------------------------
local SPECIAL_BOSSES = {"daywalker", "daywalker2", "sharkboi"}

for _, prefab_name in ipairs(SPECIAL_BOSSES) do
    AddPrefabPostInit(prefab_name, function(inst)

        -- 1. LÓGICA DE PERSISTÊNCIA: Salva e Carrega se o anúncio já foi feito
        local _OnSave = inst.OnSave
        inst.OnSave = function(inst, data)
            if _OnSave then _OnSave(inst, data) end
            data._announced_defeat = inst._announced_defeat
        end

        local _OnLoad = inst.OnLoad
        inst.OnLoad = function(inst, data)
            if _OnLoad then _OnLoad(inst, data) end
            if data and data._announced_defeat then
                inst._announced_defeat = data._announced_defeat
            end
        end

        -- 2. ESCUTAR EVENTOS
        -- Usamos um pequeno delay (DoTaskInTime 0) para ignorar o disparo imediato no "on load"
        inst:DoTaskInTime(1, function()
            -- Escuta quando a vida chega ao limite (derrota/desmaio)
            inst:ListenForEvent("minhealth", function(inst, data)
                ProcessBossDefeat(inst, data)
            end)
            -- Caso algum morra de fato
            inst:ListenForEvent("death", function(inst, data)
                ProcessBossDefeat(inst, data)
            end)
        end)
    end)
end

-- EVENTOS DO PLAYER
--------------------------------------------------------------------------
--------------------------------------------------------------------------
local DEATH_CAUSES = {
    ["darkness"] = "Escuridão (Charlie)",
    ["hunger"] = "Fome",
    ["starvation"] = "Fome",
    ["cold"] = "Congelamento",
    ["freezing"] = "Congelamento",
    ["hot"] = "Superaquecimento",
    ["overheating"] = "Superaquecimento",
    ["fire"] = "Fogo",
    ["sanitized"] = "Loucura",
    ["acidrain"] = "Chuva Ácida",
    ["flint"] = "Flint"
}

AddPlayerPostInit(function(inst)
    inst:ListenForEvent("death", function(player, data)

        local x, y, z = player.Transform:GetWorldPosition()
        local raw_cause = "Morte Desconhecida"

        -- 1. DETERMINAR A CAUSA (REASON) - Lógica que já fizemos
        if data then
            if data.cause then
                raw_cause = DEATH_CAUSES[tostring(data.cause)] or
                                tostring(data.cause)
            elseif data.afflicter then
                raw_cause = data.afflicter:GetDisplayName() or
                                data.afflicter.prefab
            end
        end

        -- Check extra para Charlie
        if (raw_cause == "nil" or raw_cause == "NIL") and
            (player.LightWatcher and not player.LightWatcher:IsInLight()) then
            raw_cause = "Escuridão (Charlie)"
        end

        -- 2. DETERMINAR O PREFAB COM SEGURANÇA (O segredo está aqui)
        -- Tentamos pegar o prefab do afflicter, se não existir, tentamos o data.cause, senão "Desconhecido"
        local killer_prefab = "environment" -- Valor padrão para fome, frio, etc.

        if data then
            if data.afflicter and data.afflicter.prefab then
                killer_prefab = data.afflicter.prefab
            elseif data.cause then
                killer_prefab = tostring(data.cause)
            end
        end

        -- Ajuste manual para o prefab da escuridão
        if raw_cause == "Escuridão (Charlie)" then
            killer_prefab = "darkness"
        end

        -- 3. MONTAR O OBJETO INFO
        local info = {
            name = player:GetDisplayName(),
            userid = player.userid,
            reason = raw_cause,
            prefab = killer_prefab, -- Agora é garantido que nunca será nil
            day = GLOBAL.TheWorld.state.cycles + 1,
            coords = {x = x, y = y, z = z}
        }

        SendToPanel("PLAYER_DEATH", info)
    end)
end)

--------------------------------------------------------------------------
-- LÓGICA DO MUNDO
--------------------------------------------------------------------------
AddPrefabPostInit("world", function(inst)

    -- Bosses que morrem normalmente
    inst:ListenForEvent("entity_death", function(world, data)
        if data and data.inst and data.inst:HasTag("epic") then
            ProcessBossDefeat(data.inst, data)
        end
    end)

    -- PLAYER ENTROU
    inst:ListenForEvent("ms_playerjoined", function(_, player)
        if not ENABLE_WELCOME or not player then return end

        -- CHECAGEM DE MIGRAÇÃO: Se o player estiver migrando entre shards, não dá as boas-vindas
        local isMigrating = player.migration or player:HasTag("migrating")
        if isMigrating then
            -- Marcamos na sessão para garantir, mas não executamos o anúncio
            GLOBAL.MOD_WELCOME_SESSION[player.userid] = true
            return
        end

        if player:HasTag("playerghost") then return end
        if GLOBAL.MOD_WELCOME_SESSION[player.userid] then return end

        GLOBAL.MOD_WELCOME_SESSION[player.userid] = true

        player:DoTaskInTime(4, function()
            if player:IsValid() then
                local name = player:GetDisplayName()
                -- Pega o código do personagem (ex: "wilson")
                local char_code = player.prefab
                -- Tenta pegar o nome traduzido (ex: "Wilson")
                local char_name = GLOBAL.STRINGS.CHARACTER_NAMES[string.upper(
                                      char_code)] or char_code

                TheNet:Announce("Seja bem-vindo(a) " .. name .. " (" ..
                                    char_name .. ") ao BrazukaBR!", nil, nil,
                                'join_game')

                SendToPanel("PLAYER_JOIN", {
                    name = name,
                    userid = player.userid,
                    character = char_code,
                    char_pretty = char_name
                })

                if player.components.talker then
                    player.components.talker:Say("Vamos à luta!")
                end
            end
        end)
    end)

    -- PLAYER SAIU
    inst:ListenForEvent("ms_playerdespawn", function(_, player)
        if not player or not player.components.inventory then return end

        local isMigrating = player.migration or player:HasTag("migrating")
        if not isMigrating and player.userid then
            GLOBAL.MOD_WELCOME_SESSION[player.userid] = nil
        end

        if not ENABLE_LOOT_CHEST or isMigrating or IsAdmin(player.userid) then
            return
        end

        if IsVip(player.userid) then return end
        if player:HasTag("playerghost") then return end

        -- TABELA PARA ARMAZENAR OS ITENS
        local items_to_store = {}

        -- LISTA DE ITENS QUE SÃO CONTAINERS MAS NÃO DEVEM SER ESVAZIADOS
        local PRESERVE_CONTAINERS = {
            ["wortox_souljar"] = true,
            ["spicepack"] = true,
            ["bundlingwrap"] = true,
            ["gift"] = true
        }

        local function collect_item(item)
            if not item or not item:IsValid() then return end

            -- Esvazia container recursivo se não for preservado
            if item.components.container and
                not PRESERVE_CONTAINERS[item.prefab] then
                local container = item.components.container
                for i = 1, container:GetNumSlots() do
                    local inner_item = container:RemoveItemBySlot(i)
                    if inner_item then
                        table.insert(items_to_store, inner_item)
                    end
                end
            end

            -- Remove do jogador
            if item.components.inventoryitem then
                item.components.inventoryitem:RemoveFromOwner(true)
            end
            table.insert(items_to_store, item)
        end

        local inv = player.components.inventory

        -- 1. Item no cursor
        if inv.activeitem then
            collect_item(inv.activeitem)
            inv:SetActiveItem(nil)
        end

        -- 2. Equipamentos
        for slot, item in pairs(inv.equipslots) do collect_item(item) end

        -- 3. Inventário
        for slot, item in pairs(inv.itemslots) do collect_item(item) end

        if #items_to_store == 0 then return end

        -- POSIÇÃO E CRIAÇÃO
        local x, y, z = player.Transform:GetWorldPosition()
        local chestCount = math.ceil(#items_to_store / CHEST_SLOTS)
        local itemIndex = 1

        for i = 1, chestCount do
            local chest = SpawnPrefab(CHEST_PREFAB)
            if chest then
                chest.Transform:SetPosition(x + ((i - 1) * CHEST_SPACING), y, z)

                chest.owner_userid = player.userid
                chest.owner_name = player:GetDisplayName()

                if not chest.components.named then
                    chest:AddComponent("named")
                end
                chest.components.named:SetName(
                    "Loot Protegido de " .. chest.owner_name ..
                        (chestCount > 1 and
                            (" [" .. i .. "/" .. chestCount .. "]") or ""))

                if chest.MiniMapEntity then
                    chest.MiniMapEntity:SetIcon("skeleton.png")
                end

                ApplyChestSecurity(chest)

                if chest.components.container then
                    for slot = 1, CHEST_SLOTS do
                        local item = items_to_store[itemIndex]
                        if item then
                            -- Tenta guardar ou dropa no chão se falhar
                            if not chest.components.container:GiveItem(item) then
                                item.Transform:SetPosition(
                                    chest.Transform:GetWorldPosition())
                                if item.components.inventoryitem then
                                    item.components.inventoryitem:OnDropped(true)
                                end
                            end
                            itemIndex = itemIndex + 1
                        end
                    end
                end
            end
        end

        -- Dropa sobras no chão
        while itemIndex <= #items_to_store do
            local item = items_to_store[itemIndex]
            if item and item:IsValid() then
                item.Transform:SetPosition(x, y, z)
                if item.components.inventoryitem then
                    item.components.inventoryitem:OnDropped(true)
                end
            end
            itemIndex = itemIndex + 1
        end

        local coordMsg = string.format("(X: %d, Y: %d, Z: %d)", math.floor(x),
                                       math.floor(y), math.floor(z))
        TheNet:Announce(player:GetDisplayName() .. " saiu. Loot no mapa " ..
                            coordMsg, nil, nil, 'leave_game')

        local char_code = player.prefab
        local char_name =
            GLOBAL.STRINGS.CHARACTER_NAMES[string.upper(char_code)] or char_code

        SendToPanel("PLAYER_LEAVE", {
            name = player:GetDisplayName(),
            userid = player.userid,
            character = char_code,
            char_pretty = char_name,
            coords = {x = x, y = y, z = z}
        })
    end)

    -- CICLO
    inst:ListenForEvent("phasechanged", function(world)
        SendToPanel("WORLD_UPDATE", {
            day = world.state.cycles + 1,
            season = world.state.season,
            phase = world.state.phase
        })
    end)
end)
