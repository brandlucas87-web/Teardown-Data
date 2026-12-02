#include "ui_defs.lua"
#include "ui_layout.lua"

local Events =
{
    onSelectionChanged = "onSelectionChanged"
}

local Helpers = Ui._ObjectHelpers

function Ui.VerticalList(obj)
	local list = Ui._.ListBase
	{
		draw = function(self)
			self:_update()

			self.state.background.h = self.h
			self.navId = UiNavGroupBegin()

			UiFrameOccupy(self.w, self.h)

			UiPush()
				UiFrameSkipItem(true)
                local items = tableFilter(self.children, function(it) return it.visible end)
				UiList(self._listW, self.h, items, self.state)
			UiPop()

			UiNavGroupEnd()

			if (not self.disableLegacyNav) and self.state.selectedIdx ~= self.selectedIdx then
				self.selectedIdx = self.state.selectedIdx
				self.selectedItem = self.children[self.state.selectedIdx]

                if self.selectedItem then
                    Helpers.call(self, Events.onSelectionChanged, self.selectedItem)
                end
			end
		end,

		state = UiCreateListState(false),

        _onReadAttempt = function(self, k)
            if k ~= "w" then
                return self:_rGet(k)
            end

            return self._listW + (self.state.isShown and (self.state.scrollbarOffset + self.state.background.w) or 0)
        end,

        _onModifyAttempt = function(self, k, v)
            if k ~= "w" then
                self:_rSet(k, v)
                return
            end

            self._listW = v
        end
	}

	return list:new(obj)
end


function Ui.HorizontalList(obj)
	local list = Ui._.ListBase
	{
		draw = function(self)
			self:_update()

			self.state.background.w = self.w
			self.navId = UiNavGroupBegin()

			UiFrameOccupy(self.w, self.h)

			UiPush()
				UiFrameSkipItem(true)
                local items = tableFilter(self.children, function(it) return it.visible end)
				UiList(self.w, self._listH, items, self.state)
			UiPop()

			UiNavGroupEnd()

			if (not self.disableLegacyNav) and self.state.selectedIdx ~= self.selectedIdx then
				self.selectedIdx = self.state.selectedIdx
				self.selectedItem = self.children[self.state.selectedIdx]

                if self.selectedItem then
				    Helpers.call(self, Events.onSelectionChanged, self.selectedItem)
                end
			end
		end,

		state = UiCreateListState(true),

        _onReadAttempt = function(self, k)
            if k ~= "h" then
                return self:_rGet(k)
            end

            return self._listH + (self.state.isShown and (self.state.scrollbarOffset + self.state.background.h) or 0)
        end,

        _onModifyAttempt = function(self, k, v)
            if k ~= "h" then
                self:_rSet(k, v)
                return
            end

           self._listH = v
        end
	}

	return list:new(obj)
end


Ui._ = {}
function Ui._.ListBase(obj)
	local ListUiWindow = CreateUiWindow()
	local list = Ui.Object:new{
		selectedItem = nil,
		selectedIdx = 0,
		children = {},
		state = {},
		navId = "",
        disableLegacyNav = false,

		showScrollbar = true,

		onSelectionChanged = function(self, it)
		end,

		scroll = function(self, s)
			local offset = -self.state.contentSpan * s
			self.state:addOffset(offset)
			self.state.navIdx = 0
			self.state.forceIdx = 0
		end,

        scrollToItem = function(self, itemIdx, doLerp)
            self.state:scrollToItem(itemIdx, doLerp)
        end, 

		appendMany = function(self, items)
			for i=1,#items do
				self:append(items[i])
			end
		end,

		clear = function(self)
			self.children = {}
			self.selectedItem = nil
			self.selectedIdx = -1
		end,

        reset = function(self)
            self.state:reset()

            if #self.children == 0 then
                return
            end

            local selectedIdx = 0
            local newIdx = 0
            repeat
                newIdx = clamp(newIdx + 1, 1, #self.children)
                local canSelect = true
                if self.children[newIdx].canSelect then
                    canSelect = self.children[newIdx]:canSelect()
                end
                if newIdx == #self.children and (not canSelect) then
                    newIdx = selectedIdx
                    break
                end
            until canSelect

            if newIdx ~= selectedIdx then
                self:scrollToItem(newIdx, true)
                Helpers.call(self, Events.onSelectionChanged, self.children[newIdx])
            end
        end,

		_update = function(self)
            self.state.preserveState = self.disableLegacyNav
			self.state.forceHideScrollbar = not self.showScrollbar
			self.window = ListUiWindow(self.w, self.h)

            if not self.disableLegacyNav then
                return
            end

            if #self.children == 0 then
                return
            end

            local inputBeh = self.state.inputBehaviour
            inputBeh.disabled = false
            inputBeh:update()
            inputBeh.disabled = true

            local selectedIdx = self.state.navIdx
            local newIdx = selectedIdx

            if inputBeh.prevRequested then
                repeat
                    newIdx = clamp(newIdx - 1, 1, #self.children)
                    local canSelect = true
                    if self.children[newIdx].canSelect then
                        canSelect = self.children[newIdx]:canSelect()
                    end
                    if newIdx == 1 and (not canSelect) then
                        newIdx = selectedIdx
                        break
                    end
                until canSelect
            elseif inputBeh.nextRequested then
                repeat
                    newIdx = clamp(newIdx + 1, 1, #self.children)
                    local canSelect = true
                    if self.children[newIdx].canSelect then
                        canSelect = self.children[newIdx]:canSelect()
                    end
                    if newIdx == #self.children and (not canSelect) then
                        newIdx = selectedIdx
                        break
                    end
                until canSelect
            end

            if newIdx ~= selectedIdx then
                self:scrollToItem(newIdx, true)
                Helpers.call(self, Events.onSelectionChanged, self.children[newIdx])
            end
		end
	}

	return list:new(obj)
end