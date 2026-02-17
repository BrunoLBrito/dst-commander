---By GuardAngelY---2017-03-12
local _G = GLOBAL
local TheNet = _G.TheNet

local CLIENT_SIDE = TheNet:GetIsClient() or (TheNet:GetIsServer() and not TheNet:IsDedicated())

if CLIENT_SIDE then
    AddClassPostConstruct("screens/playerstatusscreen", function(inst)
        local old_DoInit = inst.DoInit
        function inst:DoInit(ClientObjs)
            old_DoInit(self, ClientObjs)
            if self.player_widgets ~= nil then
                for i, playerListing in ipairs(self.player_widgets) do
                    -- print("输出条目信息:", playerListing.userid, playerListing.displayName)
                    if not (i == 1 and
                        (playerListing.displayName == "[Host]" or playerListing.displayName == "【主机】" or
                            playerListing.displayName == "【主機】")) then
                        playerListing.adminBadge:Hide()
                    end
                end
            end

            local scroll_updateFn = self.scroll_list.updatefn
            if scroll_updateFn ~= nil then
                function self.scroll_list.updatefn(playerListing, client, i)
                    scroll_updateFn(playerListing, client, i)
                    if not (i == 1 and
                        (playerListing.displayName == "[Host]" or playerListing.displayName == "【主机】" or
                            playerListing.displayName == "【主機】")) then
                        playerListing.adminBadge:Hide()
                    end
                end
            end
        end
    end)
end
