#include "ui_defs.lua"

Ui.ContentLayout = {}
Ui.ContentLayout.Vertical =
{
	Top = 123,
	Bottom = 1233,
	Middle = 123333
}


Ui.ContentLayout.Horizontal = 
{
	Left = 1111,
	Right = 22222,
	Center = 33333
}

-- short alias for convenience
Ui.H = Ui.ContentLayout.Horizontal
Ui.V = Ui.ContentLayout.Vertical

Ui.Adapt =
{
    None = 0,
    Width = 2,
    Height = 4
}

Ui.ContentLayout.EndFrameScaled = function()

	local w, h = UiEndFrame()
	local sx, sy = UiGetScale()

	local sw = (sx ~= 0) and w / sx or 0
	local sh = (sy ~= 0) and h / sy or 0

	return sw, sh
end

function CreateUiWindow()
	local LayoutUiWindow = {}
	setmetatable(LayoutUiWindow,
	{
		__call = function(self, w, h)
			local cx, cy = UiGetCursorPos()
			local obj = {
				x = cx,
				y = cy,
				w = w,
				h = h
			}
			setmetatable(obj, {__index = LayoutUiWindow})
			return obj
		end
	})

	function LayoutUiWindow:TranslateToCenter(offsetX, offsetY)
		offsetX = offsetX or 0
		offsetY = offsetY or 0
	
		local cx = UiGetCursorPos()
		local sx = UiGetScale()
		local wc = self.x + self.w * sx / 2
		local delta = (sx ~= 0) and ((wc - cx) / sx) or 0
	
		UiTranslate(delta + offsetX, offsetY)
	end
	

	function LayoutUiWindow:TranslateToMiddle(offsetX, offsetY)
		offsetX = offsetX or 0
		offsetY = offsetY or 0
	
		local _, cy = UiGetCursorPos()
		local _, sy = UiGetScale()
		local hc = self.y + self.h * sy / 2
		local delta = (sy ~= 0) and ((hc - cy) / sy) or 0
	
		UiTranslate(offsetX, delta + offsetY)
	end


	function LayoutUiWindow:TranslateToRightEdge(offsetX, offsetY)
		offsetX = offsetX or 0
		offsetY = offsetY or 0
	
		local cx = UiGetCursorPos()
		local sx = UiGetScale()
		local wx = self.x + self.w * sx
		local delta = (sx ~= 0) and ((wx - cx) / sx) or 0
	
		UiTranslate(delta + offsetX, offsetY)
	end
	

	function LayoutUiWindow:TranslateToLeftEdge(offsetX, offsetY)
		offsetX = offsetX or 0
		offsetY = offsetY or 0
	
		local cx = UiGetCursorPos()
		local wx = self.x
	
		UiTranslate((wx - cx) + offsetX, offsetY)
	end
	

	function LayoutUiWindow:TranslateToTopEdge(offsetX, offsetY)
		offsetX = offsetX or 0
		offsetY = offsetY or 0
	
		local _, cy = UiGetCursorPos()
		local wy = self.y
	
		UiTranslate(offsetX, (wy - cy) + offsetY)
	end


	function LayoutUiWindow:TranslateToBottomEdge(offsetX, offsetY)
		offsetX = offsetX or 0
		offsetY = offsetY or 0
	
		local _, cy = UiGetCursorPos()
		local _, sy = UiGetScale()
		local wy = self.y + self.h * sy
		local delta = (sy ~= 0) and ((wy - cy) / sy) or 0
	
		UiTranslate(offsetX, delta + offsetY)
	end

	function LayoutUiWindow:IsInRect(x, y)
		return (x > self.x) and (x < (self.x + self.w)) and
			(y > self.y) and (y < (self.y + self.h))
	end

	function LayoutUiWindow:FullyVisible(x, y, w, h)
		return (x > self.x) and (y > self.y) and 
			((self.x + self.w) > (x + w)) and ((self.y + self.h) > (y + h))
	end
	
	return LayoutUiWindow
end

function Ui.Frame(obj)

	local FrameUiWindow  = CreateUiWindow()

	local frame = Ui.Object:new {
		x = 0,
		y = 0,
		padding = { top = 0, left = 0, bottom = 0, right = 0 },

        adaptSize = Ui.Adapt.None,

		draw = function(self)
			UiPush()
				UiAlign("top left")
				
				self.window = FrameUiWindow(self.w, self.h)

                local maxH = 0
                local maxW = 0

				for child in iter(self.children) do
                    child:resolveBinds()
                    if child.visible then
    					local cw, ch = child:getSize()

                        if not child.resizeToParent then
                            maxW = math.max(maxW, cw + child.margin.left + child.margin.right)
                            maxH = math.max(maxH, ch + child.margin.top + child.margin.bottom)
                        end

    					UiPush()
    						self:_translateAligned(child)
    						UiPush()
                                child.x, child.y = UiGetCursorPos()
    							child:draw()
    						UiPop()
    						if self.debug then
    							UiPush()
    								UiFrameSkipItem(true)
    								UiColor(1,0,0)
    								UiRect(cw, 2)
    								UiTranslate(cw - 2, 0)
    								UiRect(2, ch)
    								UiTranslate(-cw, ch - 2)
    								UiRect(cw, 2)
    								UiTranslate(0, -ch + 2)
    								UiRect(2, ch)
    							UiPop()
    						end
    					UiPop()
                    end
                end

                if bitand(self.adaptSize, Ui.Adapt.Width) ~= 0 then
                    self.w = self.padding.left + self.padding.right + maxW
                end

                if bitand(self.adaptSize, Ui.Adapt.Height) ~= 0 then
                    self.h = self.padding.top + self.padding.bottom + maxH
                end
	  		UiPop()
		end,

		getSize = function(self)
            local fNo = UiGetFrameNo()
            if fNo == self._lastSizeUpdate then
                return self.w, self.h
            end

            self._lastSizeUpdate = fNo
            self:resolveBinds()

            local maxH = 0
            local maxW = 0

			for child in filter(self.children, function(it) return it.visible and (not it.resizeToParent) end) do
				local cw, ch = child:getSize()
                maxW = math.max(maxW, cw + child.margin.left + child.margin.right)
                maxH = math.max(maxH, ch + child.margin.top + child.margin.bottom)
			end

            if bitand(self.adaptSize, Ui.Adapt.Width) ~= 0 then
                self.w = self.padding.left + self.padding.right + maxW
            end

            if bitand(self.adaptSize, Ui.Adapt.Height) ~= 0 then
                self.h = self.padding.top + self.padding.bottom + maxH
            end

			return self.w, self.h
		end,

        _lastSizeUpdate = -1,

		_translateAligned = function(self, obj)
			local hAlign = obj.hAlign or Ui.ContentLayout.Horizontal.Left
			local vAlign = obj.vAlign or Ui.ContentLayout.Vertical.Top

			if hAlign == Ui.ContentLayout.Horizontal.Left then
				self.window:TranslateToLeftEdge(self.padding.left + obj.margin.left, 0)
			elseif hAlign == Ui.ContentLayout.Horizontal.Right then
				self.window:TranslateToRightEdge(-(obj.w + self.padding.right + obj.margin.right), 0)
			elseif hAlign == Ui.ContentLayout.Horizontal.Center then
				self.window:TranslateToCenter(-obj.w / 2, 0)
			end

			if vAlign == Ui.ContentLayout.Vertical.Top then
				self.window:TranslateToTopEdge(0, self.padding.top + obj.margin.top)
			elseif vAlign == Ui.ContentLayout.Vertical.Bottom then
				self.window:TranslateToBottomEdge(0, -(obj.h + self.padding.bottom + obj.margin.bottom))
			elseif vAlign == Ui.ContentLayout.Vertical.Middle then
				self.window:TranslateToMiddle(0, -obj.h / 2)
			end
		end
	}

	return frame:new(obj)
end


function Ui.VerticalLayout(obj)
	local VerticalLayoutUiWindow = CreateUiWindow()
	local vLayout = Ui.Object:new {
		padding = 0,
		alignment = Ui.ContentLayout.Horizontal.Left,

		draw = function(self)
            UiPush()
                UiAlign("top left")
                self:getSize()
                self.window = VerticalLayoutUiWindow(self.w, self.h)
                local nextOffset = 0
                for child in iter(self.children) do
                    child:resolveBinds()
                    if child.visible then
    					UiTranslate(0, nextOffset)

                        self:_translateAligned(child)

    					UiPush()
                            child.x, child.y = UiGetCursorPos()
    						child:draw()
    					UiPop()

    					if self.debug then
                            local cw = child.w
                            local ch = child.h
    						UiPush()
    							UiFrameSkipItem(true)
    							UiColor(1,1,0)
    							UiRect(cw, 2)
    							UiTranslate(cw - 2, 0)
    							UiRect(2, ch)
    							UiTranslate(-cw, ch - 2)
    							UiRect(cw, 2)
    							UiTranslate(0, -ch + 2)
    							UiRect(2, ch)
    						UiPop()
    					end

    					UiTranslate(0, child.h)
    					nextOffset = child.margin.bottom + self.padding
                    end
                end
            UiPop()
        end,

        getSize = function(self)
            local fNo = UiGetFrameNo()
            if fNo == self._lastSizeUpdate then
                return self.w, self.h
            end

            self._lastSizeUpdate = fNo
            self:resolveBinds()

			local maxW = 0
			local totalH = 0
			for child in filter(self.children, function(it) return it.visible end) do
				local cw, ch = child:getSize()
				maxW = math.max(maxW, cw + child.margin.left + child.margin.right)
				totalH = totalH + ch + child.margin.top + child.margin.bottom + self.padding
			end
			totalH = totalH - self.padding
			self.w, self.h = maxW, totalH
            return self.w, self.h
        end,

        _lastSizeUpdate = -1,

		_translateAligned = function(self, obj)
			--override hlayout alignment if a child has specified alignment explicitly
			local align = (self.alignment == obj.hAlign or (not obj.hAlign)) and self.alignment or obj.hAlign

			if align == Ui.ContentLayout.Horizontal.Left then
				self.window:TranslateToLeftEdge(obj.margin.left, obj.margin.top)
			elseif align == Ui.ContentLayout.Horizontal.Right then
				self.window:TranslateToRightEdge(-(obj.w + obj.margin.right), obj.margin.top)
			elseif align == Ui.ContentLayout.Horizontal.Center then
				self.window:TranslateToCenter(-obj.w / 2 + obj.margin.left - obj.margin.right, obj.margin.top)
			end
		end
	}

	return vLayout:new(obj)
end


function Ui.HorizontalLayout(obj)
	local HorizontalLayoutUiWindow = CreateUiWindow()
	local hLayout = Ui.Object:new {
		padding = 0,
		alignment = Ui.ContentLayout.Vertical.Top,

        draw = function(self)
            UiPush()
                UiAlign("top left")
                self:getSize()
                self.window = HorizontalLayoutUiWindow(self.w, self.h)
                local nextOffset = 0
                for child in iter(self.children) do
                    child:resolveBinds()
                    if child.visible then
                        UiTranslate(nextOffset, 0)
                        self:_translateAligned(child)
                       
    					UiPush()
                            child.x, child.y = UiGetCursorPos()
    						child:draw()
    					UiPop()

    					if self.debug then
                            local cw = child.w
                            local ch = child.h
    						UiPush()
    							UiFrameSkipItem(true)
    							UiColor(1,1,0)
    							UiRect(cw, 2)
    							UiTranslate(cw - 2, 0)
    							UiRect(2, ch)
    							UiTranslate(-cw, ch - 2)
    							UiRect(cw, 2)
    							UiTranslate(0, -ch + 2)
    							UiRect(2, ch)
    						UiPop()
    					end

                        UiTranslate(child.w, 0)
                        nextOffset = child.margin.right + self.padding
                    end
                end
            UiPop()
        end,

        getSize = function(self)
            local fNo = UiGetFrameNo()
            if fNo == self._lastSizeUpdate then
                return self.w, self.h
            end

            self._lastSizeUpdate = fNo
            self:resolveBinds()

			local maxH = 0
			local totalW = 0
			for child in iter(self.children) do
				local cw, ch = child:getSize()
				if child.visible then
					maxH = math.max(maxH, ch + child.margin.top + child.margin.bottom)
					totalW = totalW + cw + child.margin.left + child.margin.right + self.padding
				end
			end
			totalW = totalW - self.padding
			self.w, self.h = totalW, maxH
            return self.w, self.h
        end,

        _lastSizeUpdate = -1,

		_translateAligned = function(self, obj)
			--override vlayout alignment if a child has specified alignment explicitly
			local align = (self.alignment == obj.vAlign or (not obj.vAlign)) and self.alignment or obj.vAlign

			if align == Ui.ContentLayout.Vertical.Top then
				self.window:TranslateToTopEdge(obj.margin.left, obj.margin.top)
			elseif align == Ui.ContentLayout.Vertical.Bottom then
				self.window:TranslateToBottomEdge(obj.margin.left, -(obj.h + obj.margin.bottom))
			elseif align == Ui.ContentLayout.Vertical.Middle then
				self.window:TranslateToMiddle(obj.margin.left, -obj.h / 2 + obj.margin.top - obj.margin.bottom)
			end
		end
	}

	return hLayout:new(obj)
end