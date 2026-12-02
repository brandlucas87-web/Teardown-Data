#include "ui/menu_common.lua"

#include "../view/carousel_item_view.lua"
#include "carousel_item_viewmodel.lua"

#include "../view/family_item_view_pc.lua"
#include "../view/family_item_view_consoles.lua"
#include "family_item_viewmodel.lua"

#include "../view/modded_item_view.lua"
#include "modded_item_viewmodel.lua"

#include "../view/modded_section_item_view.lua"

#include "../model/avatarui_model.lua"


Avatar.ViewModel =
{
    familyOnAppear = function(self, family)
        if #family.children == 0 then
            for _, char in ipairs(self.focusedCarouselItem.chars) do
                local item = Ui.resolveMVVM("FamilyItem", Avatar, { model = char, avatarVM = self })
                family:append(item)
            end
        end

        self:commonListOnAppear(family)
    end,

    familyOnSelectionChanged = function(self, _, charView)
        self:showFocusedChar(charView.viewModel.model)
    end,  

    moddedOnAppear = function(self, modded)
        self:refillModdedCharactersList()
        self:commonListOnAppear(modded)
    end,

    moddedOnSelectionChanged = function(self, _, charView)
        self:showFocusedChar(charView.viewModel.model)
    end,

    commonListOnAppear = function(self, list)
        if #list.children == 0 then
            return
        end

        local selectedItem, idx = tableFirst(
            list.children, 
            function(it) 
                if it.canSelect and (not it:canSelect()) then
                    return false
                end

                return it.viewModel.model.isSelected
            end)

        -- if there is now selected char in the current list
        -- then try to scroll and show the first selectable item
        if not selectedItem then
            _, idx = tableFirst(
                list.children,
                function(it)
                    if it.canSelect and (not it:canSelect()) then
                        return false
                    end

                    return true
                end)
        end

        list:scrollToItem(idx)

        local char = list.children[idx].viewModel.model
        self:showFocusedChar(char)
    end,

    searchInputOnTextUpdated = function(self)
        self:refillModdedCharactersList()
    end,

    carouselOnSelectionChanged = function(self, carousel, newIdx)
        self:updateFocusedCarouselItem(carousel.children[newIdx].viewModel.model)
    end,

    onAppear = function(self, view)
        self:reset()

        local carouselModel = Avatar.getModel()
        for _, itemModel in ipairs(carouselModel) do
            local item = Ui.resolveMVVM("CarouselItem", Avatar, { model = itemModel, avatarVM = self })
            view.carousel:append(item)
        end

        local _, idx = tableFirst(
            view.carousel.children, 
            function(it) 
                return it.viewModel.model:hasSelected()
            end)

        if idx == 0 then
            -- search for default character
            local defaultId = "sven_lagom"
            _, idx = tableFirst(
                view.carousel.children, 
                function(it) 
                    return tableAny(it.viewModel.model.chars, function(c) return c.id == defaultId end)
                end)
        end

        view.carousel:scrollToItem(idx)
    end,

    selectCharOnAction = function(self)
        if self.focusedChar and (not self.focusedChar.isLocked) then
            self.focusedChar:select()
			tableForEach(self.view.carousel.children, function(it) it.viewModel.model:updateSelection() end)
        end
    end,

    onPreDraw = function(self, view)
        if (GetString("savegame.player.character") ~= "") and GetBool("game.menu.start_level_intercepted") then
            view.backHint.text = "loc@UI_BUTTON_CONTINUE"
        else
            view.backHint.text = "loc@UI_BUTTON_BACK"
        end
    end,

    focusedCarouselItem = nil,
    prevCarouselItem = nil,

    updateFocusedCarouselItem = function(self, newItem)
        if self.focusedCarouselItem and self.focusedCarouselItem == newItem then
            return
        end

        if not self.focusedCarouselItem then
            self.focusedCarouselItem = newItem
            self.focusedCarouselItem.isFocused = true
        else
            self.focusedCarouselItem.isFocused = false
            self.prevCarouselItem = self.focusedCarouselItem
            newItem.isFocused = true
            self.focusedCarouselItem = newItem
        end

        -- set character as focused immediately 
        -- if carousel item references only one character
        if #newItem.chars == 1 then
            self:showFocusedChar(newItem.chars[1])
        end
    end,

    focusedChar = nil,

    showFocusedChar = function(self, newChar)
         if self.focusedChar and self.focusedChar == newChar then
            return
        end

        if self.focusedChar then
            self.focusedChar.isFocused = false
            self.focusedChar:hide()
        end

        newChar.isFocused = true
        self.focusedChar = newChar
        newChar:clearFresh()
        newChar:show()
    end,

    reset = function(self)
        if self.focusedChar then
            self.focusedChar.isFocused = false
            self.focusedChar:hide()
        end
        
        self.focusedChar = nil
        self.focusedCarouselItem = nil
        self.prevCarouselItem = nil
        self.view.carousel:clear()
        self.view.family:clear()
        self.view.modded:clear()
        self.view.searchInput:clear()
    end
}
