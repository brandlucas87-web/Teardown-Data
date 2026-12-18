#version 2

-- Mode numbers match client.drawDebugRaceResults in rally_laptimes.lua.
local previewKey = "level.rally.debugResultsPreviewMode"
local scenarios = {
    "Off", "2 teams / 1 player", "2 teams / 3 players", "6 teams / 2 players",
    "6 teams / 4 players", "12 solo players", "Large values", "Tournament", "Solo tournament"
}

function client.init()
    SetInt(previewKey, 0)
end

function client.tick()
    if GetBool("game.deploy") then return end
    local mode = GetInt(previewKey) % #scenarios
    if PauseMenuButton("Results samples: " .. scenarios[mode + 1], "main_top") then
        SetInt(previewKey, (mode + 1) % #scenarios)
    end
end
