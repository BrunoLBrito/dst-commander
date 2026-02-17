name = "Synchronized Food Values"
description = "Adds visible stat values to food tooltips that are dynamically calculated and synchronized with the server."
author = "Ziro2k"
version = "1.0.7"

--[[

]]

icon_atlas = "Synchronized Food Values.xml"
icon = "Synchronized Food Values.tex"

forumthread = ""

api_version = 10

priority = 0
server_filter_tags = {"DST_MINUS", "Synchronized Food Values"}

dst_compatible = true

mod_dependencies = 
{
    {
         workshop = "workshop-2806524702",
        ["DST Minus API"] = true
    }
}

client_only_mod = false
all_clients_require_mod = true

configuration_options = {}