-- Session membership survives level changes and includes players still loading.
function rallySessionPlayersArrived(playersSetup)
    local players = GetAllPlayers()
    if #players < GetSessionPlayerCount() then return false end

    for _, player in ipairs(players) do
        if playersSetup and not playersSetup[player] then return false end
    end
    return #players > 0
end
