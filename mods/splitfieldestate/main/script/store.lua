#version 2

#include "script/include/player.lua"

function server.init()
    server.screen = FindScreen("scorescreen")
	server.body = FindBody("storebody")
    server.shape = FindShape("storeshape")
end

function server.tick(dt)
    local player = GetScreenPlayer(server.screen)
    
    if not IsPlayerValid(player) then
        
        if not HasTag(server.shape, "interact") then
            SetTag(server.shape, "interact", "loc@OPEN_STORE")
        end
        player = 0
    end    

    if player > 0 then
        if InputPressed("ESC", player) then
            SetPlayerScreen(0, player)
            player = nil
        end
    else
        for p in Players() do
            if GetPlayerInteractBody(p) == server.body and InputPressed("interact", p) then
                SetPlayerScreen(server.screen, p)
                RemoveTag(server.shape, "interact")
                break
            end
        end
    end
end