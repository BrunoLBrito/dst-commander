local trans=ChooseTranslationTable({
    {
        name="Hide Admin Flag(enhanced)",
        description=[[
Hide all admin flags.
        ]]
    },
    zh={
        name="隐藏管理员标志(增强版)",
        description=[[
隐藏所有的管理标志
        ]]
    }
})

name = trans.name
forumthread = ""
description = trans.description
author = "digyth"
version = "1.0.3"
api_version = 10
priority = -9527
dont_starve_compatible = false
reign_of_giants_compatible = false
dst_compatible = true
all_clients_require_mod = true
client_only_mod = false
--server_only_mod = true
server_filter_tags = {"NoAdminImage","GuardAngelY","digyth"}

icon_atlas = "modicon.xml"
icon = "modicon.tex"

configuration_options =
{
    -- {
    --     name = "admin_img",
    --     label = "管理员标志",
    --     options =
    --     {
    --         {description = "开启", data = true, hover = "正常开启管理员标志"},
    --         {description = "关闭", data = false, hover = "禁用管理员标志"},
    --     },
    --     default = false,
    -- },
}