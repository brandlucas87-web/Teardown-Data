#include "ui_defs.lua"


Ui.EventMonitor = 
{
    subscribe = function(self, eventKey, handler)
        local handlers = self._handlers[eventKey] or {}
        table.insert(handlers, handler)
        self._handlers[eventKey] = handlers
    end,

    unsubscribe = function(self, eventKey, handler)
        local handlers = self._handlers[eventKey] or {}
        local _, idx = tableFirst(handlers, function(h) return h == handler end)
        if idx ~= 0 then
            table.remove(handlers, idx)
        end

        self._handlers[eventKey] = handlers
    end,

    trigger = function(self, eventKey)
        local handlers = self._handlers[eventKey] or {}
        tableForEach(handlers, function(func) func() end)
    end,

    draw = function(self)
        for k,v in pairs(self._handlers) do
            if GetEventCount(k) > 0 then
                tableForEach(v, function(func) func() end)
            end
        end

        self:trigger("OnDraw")
    end,

    enable = function(self)
        UiAddDrawObject(self)
    end,

    disable = function(self)
        UiRemoveDrawObject(self)
    end,

    _handlers = {}
}

Ui.runOnceOnDraw = function(func)
    local handler = nil
    handler = function()
        func()
        Ui.EventMonitor:unsubscribe("OnDraw", handler)
    end

    Ui.EventMonitor:subscribe("OnDraw", handler)
end

Ui.runOnceOnInit = function(func) 
    local handler = nil
    handler = function()
        func()
        Ui.EventMonitor:unsubscribe("OnInit", handler)
    end

    Ui.EventMonitor:subscribe("OnInit", handler)
end