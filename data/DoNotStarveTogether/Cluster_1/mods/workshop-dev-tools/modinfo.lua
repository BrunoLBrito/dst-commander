name = "BrazukaBR Mod"
description =
    "Mod de configurações administrativas para o servidor BrazukaBR"
author = "Bruno Brito"
version = "1.3"

api_version = 10
dst_compatible = true
all_clients_require_mod = false
server_only_mod = true

configuration_options = {
    {
        name = "ENABLE_WELCOME",
        label = "Boas Vindas",
        options = {
            {description = "Ligado", data = true},
            {description = "Desligado", data = false}
        },
        default = true
    }, {
        name = "ENABLE_LOOT_CHEST",
        label = "Bau ao Sair",
        options = {
            {description = "Ligado", data = true},
            {description = "Desligado", data = false}
        },
        default = true
    }, {
        name = "EMPTY_CHEST_TIME",
        label = "Remover Baú Vazio",
        hover = "Tempo (em segundos) para o baú sumir após ficar vazio.",
        options = {
            {description = "Imediato", data = 0},
            {description = "30 seg", data = 30},
            {description = "1 min", data = 60},
            {description = "5 min", data = 300},
            {description = "Nunca", data = -1}
        },
        default = 60
    }
}
