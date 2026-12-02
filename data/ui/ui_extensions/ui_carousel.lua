#include "ui_defs.lua"
#include "ui_layout.lua"
#include "ui/helpers/math.lua"

local Events =
{
    onSelectionChanged = "onSelectionChanged"
}

local Helpers = Ui._ObjectHelpers

function Ui.HorizontalCarousel(obj)
    local hLayout = Ui.HorizontalLayout{}

    local inputUpdate = function(self)
        self:getSize()

        local ib = self._inputBeh
        ib.disabled = false
        ib:update()
        ib.disabled = true

        local mouseScroll = 0
        if self.mouseScrollEnabled and self.drawState.hovered then
            mouseScroll = InputValue("mousewheel")
        end

        if ib.prevRequested or mouseScroll < 0 then
            local newIdx = self.currentItemIdx - 1
            if newIdx < 1 then
                newIdx = #self.children
            end

            if newIdx ~= self.currentItemIdx then
                self._addOffset = -(self.children[self.currentItemIdx].w / 2 + self.padding + self.children[newIdx].w / 2)
                self._lerpOffset = self._addOffset
                self:_startLerp()

                self.currentItemIdx = newIdx
                Helpers.call(self, Events.onSelectionChanged, newIdx)
            end
        elseif ib.nextRequested or mouseScroll > 0 then
            local newIdx = self.currentItemIdx + 1
            if newIdx > #self.children then
                newIdx = 1
            end

            if newIdx ~= self.currentItemIdx then
                self._addOffset = self.children[self.currentItemIdx].w / 2 + self.padding + self.children[newIdx].w / 2
                self._lerpOffset = self._addOffset
                self:_startLerp()

                self.currentItemIdx = newIdx
                Helpers.call(self, Events.onSelectionChanged, newIdx)
            end
        end

        if self._lerping then
            self._lerpOffset = self._addOffset * (1 - self:_getLerpProgress())

            if self:_getLerpProgress() == 1 then
                self._lerping = false
                self._addOffset = 0
            end
        end
    end

    local carousel = Ui.Object:new
    {
        padding = 0,
        alignment = Ui.ContentLayout.Vertical.Top,
        currentItemIdx = 0,
        lerpSpeed = 2,
        fitToWidth = true,
        mouseScrollEnabled = true,
        centerShift = 0,

        onSelectionChanged = function(self, idx)
        end,

        draw = function(self)
            if #self.children == 0 then
                return
            end

            if self.currentItemIdx == 0 then
                self:scrollToItem(1)
            end

            inputUpdate(self)

            hLayout.padding = self.padding
            hLayout.alignment = self.alignment

            local hlChildren = { self.children[self.currentItemIdx] }
            local centerOffset = self.w / 2 + self.centerShift

            -- prepend children from left if necessary
            local prependOffset = 0
            local idx = self.currentItemIdx - 1
            while prependOffset < centerOffset + self._lerpOffset do
                local c = nil
                -- if there is no child from left take it from the end of the array
                if idx < 1 then
                    local acIdx = idx
                    while acIdx < 1 do
                        acIdx = acIdx + #self.children
                    end

                    c = self.children[acIdx]
                    
                else
                    c = self.children[idx]
                end

                table.insert(hlChildren, 1, c)
                prependOffset = prependOffset + c.w + self.padding
                idx = idx - 1
            end

            -- append children to right if necessary
            local appendOffset = 0
            idx = self.currentItemIdx + 1
            while appendOffset < centerOffset - self._lerpOffset do
                local c = nil
                -- if there is no child from left take it from the end of the array
                if idx > #self.children then
                    local acIdx = idx
                    while acIdx > #self.children do
                        acIdx = acIdx - #self.children
                    end

                    c = self.children[acIdx]
                else
                    c = self.children[idx]
                end

                table.insert(hlChildren, c)
                appendOffset = appendOffset + c.w + self.padding
                idx = idx + 1
            end

            -- calculate and apply offset for hlayout
            local offset = centerOffset - prependOffset - self.children[self.currentItemIdx].w / 2
                
            -- draw hlayout with its children
            UiPush()
                hLayout.children = hlChildren
                UiClipRect(self.w, self.h, true)
                UiTranslate(offset + self._lerpOffset, 0)
                hLayout:draw()
            UiPop()

            UiPush()
                if hLayout.drawState.hovered and InputPressed("lmb") and not self._lerping then
                    local mx = UiGetCanvasMousePos()
                    local center = UiGetCursorPos() + centerOffset
                    local relativeMx = mx - center
                    local dir = mx < center and -1 or 1
                    local off = dir * (self.children[self.currentItemIdx].w + self.padding) / 2
                    local indexOffset = dir
                    local foundIndex = 0

                    while math.abs(off) < centerOffset do
                        local childIdx = self.currentItemIdx + indexOffset
                        if not isBetween(childIdx, 1, #self.children) then
                            childIdx = childIdx - dir * #self.children
                        end
                        local child = self.children[childIdx]
                        local b1 = off
                        local b2 = off + dir * (child.w + self.padding)
                        if isBetween(relativeMx, b1, b2) then
                            foundIndex = childIdx
                            break
                        end
                        indexOffset = indexOffset + dir
                        off = b2
                    end

                    if foundIndex ~= 0 then                 
                        self:scrollToItem(foundIndex, dir, true)
                    end
                end
            UiPop()
        end,

        getSize = function(self)
            local fNo = UiGetFrameNo()
            if fNo == self._lastSizeUpdate then
                return self.w, self.h
            end

            if #self.children == 0 then
                self.h = 0
            else
                self.h = 
                    tableMax(
                        self.children, 
                        function(a, b)
                            local _, ah = a:getSize()
                            local _, bh = b:getSize()
                            return ah > bh 
                        end
                        ).h
            end

            local totalWidth = 
                tableAccumulate(
                    self.children, 
                    function(acc, it) 
                        local itw = it:getSize()
                        return acc + itw + self.padding 
                    end,
                    -self.padding)

            if totalWidth < self.w and not self.fitToWidth then
                self.w = totalWidth
            end

            return self.w, self.h
        end,

        scrollToItem = function(self, idx, direction, doLerp)
            doLerp = doLerp or false

            if doLerp then
                local dir = idx < self.currentItemIdx and -1 or 1
                dir = direction or dir

                local offset = 0
                local dist = 0
                local i = self.currentItemIdx
                while i ~= idx do
                    local ni = i + dir

                    if ni > #self.children then
                        ni = 1
                    elseif ni < 1 then
                        ni = #self.children
                    end

                    offset = offset + self.children[i].w / 2 + self.padding + self.children[ni].w / 2
                    i = i + dir

                    if i > #self.children then
                        i = 1
                    elseif i < 1 then
                        i = #self.children
                    end

                    dist = dist + math.abs(dir)
                end

                self._addOffset = offset * dir
                self._lerpOffset = self._addOffset

                self:_startLerp()
            end

            self.currentItemIdx = idx
            Helpers.call(self, Events.onSelectionChanged, idx)
        end,

        scrollToNext = function(self, doLerp)
            local idx = self.currentItemIdx
            local newIdx = idx + 1

            if newIdx > #self.children then
                newIdx = 1
            end

            self:scrollToItem(newIdx, 1, doLerp)
        end,

        scrollToPrev = function(self, doLerp)
            local idx = self.currentItemIdx
            local newIdx = idx - 1

            if newIdx < 1 then
                newIdx = #self.children
            end

            self:scrollToItem(newIdx, -1, doLerp)
        end,

        clear = function(self)
            self.children = {}
            self.currentItemIdx = 0

            self._lerpOffset = 0
            self._addOffset = 0
            self._lerping = false
            self._lerpStartTime = 0
            self._lerpTotalTime = 1
        end,

        _inputBeh = UiCreateListInputBehaviour(true),
        _lastSizeUpdate = -1,

        -- fields for lerp and switch logic
        _lerpOffset = 0,
        _addOffset = 0,
        _lerping = false,
        _lerpStartTime = 0,
        _lerpTotalTime = 1,

        _startLerp = function(self, dist)
            dist = dist or 1
            self._lerping = true
            self._lerpStartTime = GetTime()
            self._lerpTotalTime = dist / self.lerpSpeed
        end,

        _getLerpProgress = function(self)
            local x = clamp((GetTime() - self._lerpStartTime) / self._lerpTotalTime, 0, 1)
            return x == 1 and 1 or (1 - math.pow(2, -10 * x))
        end
    }

    carousel._inputBeh.repeatPeriod = 0.1
    local newCarousel = carousel:new(obj)
    return newCarousel
end