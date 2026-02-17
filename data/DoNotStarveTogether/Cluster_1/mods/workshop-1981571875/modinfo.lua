name = "Discord Button"
description = "Advertise your Discord server nice and easily!"
author = "Hornet, CunningFox"
version = "1.1"

forumthread = ""

api_version = 10

dst_compatible = true
forge_compatible = true
gorge_compatible = true
dont_starve_compatible = false
reign_of_giants_compatible = false
shipwrecked_compatible = false
all_clients_require_mod = true
server_only_mod = true
client_only_mod = false

icon_atlas = "modicon.xml"
icon = "modicon.tex"

server_filter_tags = {
	"discord",
	"server",
}

configuration_options = {
	{
		name = "URL",
		label = "Discord URL",
		options = {
			
		},
		default = nil,
	}
}