#include "ui/helpers/table.lua"

function platformResolve(objName, nameSpace)
    nameSpace = nameSpace or _G
    local postFixes = { "" }

    if IsRunningOnPC() then
        postFixes = { "PC", "_PC", "" }
    elseif IsRunningOnXbox() or IsRunningOnPlaystation() then
        postFixes = { "Console", "CNSL", "_Console", "_CNSL", "" }
    end

    for pf in iter(postFixes) do
        local obj = nameSpace[objName .. pf]
        if obj then
            return obj, (pf ~= "") and nameSpace[objName] or nil
        end
    end

    return nil
end
