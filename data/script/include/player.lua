
function Players()
    local players = GetAllPlayers()
    local idx = 0

    return function()
        idx = idx + 1
        if idx <= #players then
            return players[idx]
        end
        return nil
    end
end

function PlayersAdded()
    local players = GetAddedPlayers()
    local idx = 0

    return function()
        idx = idx + 1
        if idx <= #players then
            return players[idx]
        end
        return nil
    end
end

function PlayersRemoved()
    local players = GetRemovedPlayers()
    local idx = 0

    return function()
        idx = idx + 1
        if idx <= #players then
            return players[idx]
        end
        return nil
    end
end
