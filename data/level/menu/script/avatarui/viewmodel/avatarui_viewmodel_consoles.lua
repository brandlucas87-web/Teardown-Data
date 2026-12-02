#include "game.lua"
#include "ui/menu_common.lua"

#include "../view/modded_item_view.lua"
#include "modded_item_viewmodel.lua"

#include "../view/modded_section_item_view.lua"

#include "../view/modded_filter_view.lua"
#include "modded_filter_viewmodel.lua"

#include "../model/avatarui_model.lua"

Avatar.ModdedFilter = Ui.resolveMVVM("ModdedFilter", Avatar)

Avatar.ViewModelConsole =
{
    filteredIds = toCollection(),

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
            local ok = self.filteredIds:count() == 0 or self.filteredIds:contains(function(id) return id == c.modId end)

            if text ~= "" then
                ok = ok and string.find(UiTextToLower(c.name), UiTextToLower(text)) and c.id ~= "stub"
            end

            return ok
        end

        local modSections = {}
        local groupedChars = {}
        for char in filter(carouselItem.chars, filterCondition) do
            local modId = char.modId
            groupedChars[modId] = groupedChars[modId] or {}

            local item = Ui.resolveMVVM("ModdedItem", Avatar, { model = char, avatarVM = self })
            table.insert(groupedChars[modId], item)
            modSections[modId] = true
        end

        local charsSorter = function(it1, it2)
            return string.lower(it1.viewModel.model.name) < string.lower(it2.viewModel.model.name)
        end
        for key, _ in pairs(groupedChars) do
            table.sort(groupedChars[key], charsSorter)
        end

        modSections = tableFieldsToArray(modSections)
        modSections = tableTransform(modSections, function(it) return it.key end)

        local sorter = function(it1, it2)
            local name1 = GetString("mods.available." .. it1 .. ".name")
            local name2 = GetString("mods.available." .. it2 .. ".name")
            return name1 < name2
        end

        table.sort(modSections, sorter)

        local modCount = 0
        for modId in iter(modSections) do
            local modName = GetString("mods.available." .. modId .. ".name")
            local viewArgs = 
            { 
                modName = { text = modName },
                canSelect = function(self)
                    return false
                end
            }
            items[#items + 1] = Ui.resolveMVVM("ModdedSectionItem", Avatar, viewArgs)

            for char in iter(groupedChars[modId]) do
                items[#items + 1] = char
                modCount = modCount + 1
            end
        end

        self.view.modCounter.text = "(" .. tostring(modCount) .. ")"
        self.view.modded:clear()
        self.view.modded:appendMany(items)
        self.view.modded:reset()
    end,

    onPreDraw = function(self, view)
        if InputPressed("menu_accept") and self.focusedChar and (not self.focusedChar.isLocked) then
            self.focusedChar:select()
            MainMenu.transitToState(MainMenu.State.Main)
        end

        if InputPressed("map") and self.focusedCarouselItem.charGroup == "modded" then
            Avatar.ModdedFilter:show()
        end

        if (GetString("savegame.player.character") ~= "") and GetBool("game.menu.start_level_intercepted") then
            view.backHint.text = "loc@UI_BUTTON_CONTINUE"
        else
            view.backHint.text = "loc@UI_BUTTON_BACK"
        end
    end,

    onAppear = function(self, view)
        self._base.onAppear(self, view)

        self:refillFiltersList(Avatar.ModdedFilter.filtersList)
        self.filteredIds = toCollection()
    end,

    onCreate = function(self)
        Avatar.ModdedFilter.onClose = function(slf)
            local filteredIds = 
                toCollection(slf.filtersList.children)
                :filter(function(it) return it.checkBox and it.checkBox.checked end)
                :transform(function(it) return it.modId end)

            local filtersChanged = not filteredIds:equals(self.filteredIds)

            if filtersChanged then
                self.filteredIds = filteredIds
                self:refillModdedCharactersList()
            end
        end
    end,

    clearSearchOnAction = function(self, it)
        self.view.searchInput:clear()
    end,

    refillFiltersList = function(self, list)
        local moddedCharsItem = tableFirst(
            self.view.carousel.children, 
            function(it) return it.viewModel.model.charGroup == "modded" end)

        if not moddedCharsItem then
            return
        end

        local charModIds = 
            toCollection(moddedCharsItem.viewModel.model.chars)
            :transform(function(it) return it.modId end)
            :distinct()
            :toArray()

        local modPacks = {}
        for modId in iter(charModIds) do
            local modPackKey = "mods.info." .. modId .. "." .. "dlcname"
            local modPackId = GetString(modPackKey)

            if modPackId == "" then
                modPackId = "builtin"
            end

            modPacks[modPackId] = modPacks[modPackId] or {}
            table.insert(modPacks[modPackId], modId)
        end

        local listItems = {}
        for k,v in pairs(modPacks) do
            local sectionItem = Avatar.ModdedFilterSection{}
            local mpKey = gDlcs[k]
            sectionItem.modPackLabel.text = 
                HasTranslationByKey(mpKey) 
                and GetTranslatedStringByKey(mpKey)
                or mpKey

            listItems[#listItems + 1] = sectionItem

            for modId in iter(v) do
                local filterItem = Avatar.ModdedFilterItem{}
                filterItem.modNameLabel.text = GetString("mods.available." .. modId .. ".name")
                filterItem.modId = modId

                listItems[#listItems + 1] = filterItem
            end
        end

        list:clear()
        list:appendMany(listItems)
        list:reset()
    end
}
