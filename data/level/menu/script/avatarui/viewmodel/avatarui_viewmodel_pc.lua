#include "ui/menu_common.lua"

#include "../view/modded_item_view.lua"
#include "modded_item_viewmodel.lua"

#include "../view/modded_section_item_view.lua"

#include "../model/avatarui_model.lua"


Avatar.ViewModelPC =
{
    refillModdedCharactersList = function(self)
        local carouselItem = self.focusedCarouselItem

        if not carouselItem then
            return
        end

        if carouselItem.charGroup ~= "modded" then
            return
        end

        local text = self.view.searchInput:getText()
        local items = {}

        local filterCondition = function(c)
            return string.find(UiTextToLower(c.name), UiTextToLower(text)) and c.id ~= "stub"
        end

        for char in filter(carouselItem.chars, filterCondition) do
            local item = Ui.resolveMVVM("ModdedItem", Avatar, { model = char, avatarVM = self })
            items[#items + 1] = item
        end

        local sorter = function(it1, it2)
            return string.lower(it1.viewModel.model.name) < string.lower(it2.viewModel.model.name)
        end
        table.sort(items, sorter)

        self.view.modCounter.text = "(" .. tostring(#items) .. ")"
        self.view.modded:clear()
        self.view.modded.state:reset()
        self.view.modded:appendMany(items)
    end,

    confirmBtnOnReleased = function(self, btn)
        self.focusedChar:select()
        tableForEach(self.view.carousel.children, function(it) it.viewModel.model:updateSelection() end)
    end,

    backBtnOnReleased = function(self, btn)
        MainMenu.transitToState(MainMenu.State.Main)
    end,

    previousAvatarBtnOnReleased = function (self, btn)
        self.view.carousel:scrollToPrev(true)
    end,

    nextAvatarBtnOnReleased = function (self, btn)
        self.view.carousel:scrollToNext(true)
    end
}
