#include "ui_defs.lua"

function Ui.randString(len)
    local sets = {{97, 122}, {65, 90}, {48, 57}} -- a-z, A-Z, 0-9
    local str = ""
    for i=1, len do
        local charset = sets[ math.random(1, #sets) ]
        str = str .. string.char(math.random(charset[1], charset[2]))
    end
    return str
end

function Ui.makeLazy(genFunc)
    return function(obj)
        local lazyObj = { nonserializable = true }
        local name = Ui.randString(32)
        setmetatable(lazyObj,
        {
            __index = function(self, key)
                if not _G[name] then
                    _G[name] = genFunc(obj)
                end

                return _G[name][key]
            end,

            __newindex = function(self, key, value)
                if not _G[name] then
                    _G[name] = genFunc(obj)
                end

                _G[name][key] = value
            end
        })

        return lazyObj
    end
end


function Ui.makeLazyCall(genFunc)
    local lazyObj = { nonserializable = true }
    local name = Ui.randString(32)
    setmetatable(lazyObj,
    {
        __index = function(self, key)
            if not _G[name] then
                _G[name] = genFunc()
            end

            return _G[name][key]
        end,

        __newindex = function(self, key, value)
            if not _G[name] then
                _G[name] = genFunc()
            end

            _G[name][key] = value
        end
    })

    return lazyObj
end