#version 2

-- A separate script keeps this debug control from replacing the Unstuck button.
local previewKey = "level.rally.debugLapListPreviewMode"
-- Mode numbers match rallyDebugLapTimingState in rally_laptimes.lua.
local scenarios = {
    "Off", "Empty", "3 laps", "Below limit", "At limit", "Above limit",
    "60 laps", "60 laps + older best"
}

function client.init()
    SetInt(previewKey, 0)
end

function client.tick()
    if GetBool("game.deploy") then return end

    local mode = GetInt(previewKey) % #scenarios
    if PauseMenuButton("Lap list samples: " .. scenarios[mode + 1], "main_top") then
        SetInt(previewKey, (mode + 1) % #scenarios)
    end
end
