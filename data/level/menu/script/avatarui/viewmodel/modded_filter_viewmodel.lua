#include "../avatarui_common.lua"

Avatar.ModdedFilterViewModel = 
{
    focusedItem = nil,

    onAppear = function(self, view)
        local canvas = UiCanvasSize()

        view.x = canvas.w / 2 - view.w / 2
        view.y = canvas.h / 2 - view.h / 2
    end,

    onShow = function(self)
        self.view.filtersList:reset()
    end,

    gpResetOnAction = function(self)
        self:reset()
    end,

    filtersListOnSelectionChanged = function(self, _, item)
        if self.focusedItem then
            self.focusedItem.focused = false
        end
        item.focused = true
        self.focusedItem = item
    end,

    reset = function(self)
        tableForEach(
            self.view.filtersList.children, 
            function(it) 
                if it.checkBox then
                    it.checkBox.checked = false 
                end
            end)
    end
}