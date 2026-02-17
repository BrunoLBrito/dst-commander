name = "Chester and Spiders Fix"
description = "Makes Chester neutral to spiders, if the last person who picked up the eyebone is also neutral to spiders. \nSo basically if Webber (or any other character considered a monster) picks up the eyebone Chester will also be treated as a monster, meaning spiders ignore him and pigs attack him. \nIf a non-monster player picks up the eyebone Chester's behaviour will revert to default. \n\nShould also work for hutch." 
author = "VirtualTim"
version = "2.0"

api_version = 6
api_version_dst = 10

dont_starve_compatible = true
reign_of_giants_compatible = true
dst_compatible = true

all_clients_require_mod = false
client_only_mod = false

icon_atlas = "modicon.xml"
icon = "modicon.tex"

forumthread = ""

server_filter_tags = {
"chester",
"webber",
"spider",
"hutch",
"eyebone"
}
