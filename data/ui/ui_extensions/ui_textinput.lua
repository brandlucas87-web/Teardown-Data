#include "ui_defs.lua"

function Ui.TextInput(obj)
	local textInput = Ui.Frame
	{
		focus = false,
		hideCursor = false,
        keyBoardShortcut = "mmb",

        text = "",
        font = { "regular.ttf", 22 },

		Ui.RectOutline
		{
            id = "background",
            thickness = 2,
            cornerRadius = 6,
			color = { 1, 1, 1, 0.5 },

            resizeToParent = true
		},

		Ui.Text
		{
            id = "placeholder",

            vAlign = Ui.V.Middle,
            hAlign = Ui.H.Left,
            
			margin = { left = 8 },
			text = "Input text",
			color = { 1, 1, 1, 0.5},
            font = Ui.bind().parent.font,
            visible = Ui.bind().parent.empty
		},

		Ui.Image
		{
            id = "clearButton",
			vAlign = Ui.V.Middle,
			hAlign = Ui.H.Right,
			margin = { right = 10 },
            path = "data/ui/common/cross_ico.png",
            color = { 1, 1, 1, 0.6 },

            visible = Ui.bind():call(
                function() 
                    return LastInputDevice() ~= UI_DEVICE_GAMEPAD 
                end):band(Ui.bind().parent.empty:bnot()),

			onMouseEnter = function(self)
				self.color = 0xFFFF7F
			end,

			onMouseLeave = function(self)
				self.color = { 1, 1, 1, 0.6 }
			end,

			onPressed = function(self)
				self.parent:clear()
			end,
		},

		input = Ui.Object:new
		{           
			maxLength = -1,
			color = { 1, 1, 1 },

            vAlign = Ui.V.Middle,
            hAlign = Ui.H.Left,

            w = obj.w,
            h = obj.h,

			draw = function(self)
                self.w = self.w == 0 and self.parent.w or self.w
                self.h = self.h == 0 and self.parent.h or self.h

                UiPush()
    				Ui.Color(self.color)
    				Ui:Font(unpack(self.parent.font))
                    UiTextInputKeyBoardShortCutKey(self.parent.keyBoardShortcut)
                    local p = self.parent
    				local txt = UiTextInput(p.text, self.w, self.h, p.focus, p.hideCursor)
    				p:setText(txt)
                UiPop()
			end,
		},

        setText = function(self, newText)
            if newText == self.text then
                return
            end

            local maxLength = self.input.maxLength
            if maxLength ~= -1 and UiGetSymbolsCount(newText) > maxLength then
                newText = UiTextSymbolsSub(newText, 1, maxLength)
            end

            newText = self:_cropText(newText)

            if newText ~= self.text then
                self.text = newText
                Ui._ObjectHelpers.call(self, "onTextUpdated", newText)
            end
        end,

        getText = function(self)
            return self.text
        end,

        clear = function(self)
            self:setText("")
        end,

		empty = function(self)
            return UiGetSymbolsCount(self.text) == 0
		end,

        _cropText = function(self, txt)
            local txtWidth = GetTextSizeWithFont(txt, unpack(self.font))
            local clearBtnWidth = (self.clearButton.visible and (self.clearButton.w + self.clearButton.margin.right) or 0)
            local maxTxtWidth = self.input.w - 20 - clearBtnWidth

            if txtWidth <= maxTxtWidth then
                return txt
            end

            local symbolsCount = UiGetSymbolsCount(txt)
            while txtWidth > maxTxtWidth and maxTxtWidth >= 0 do
                txt = UiTextSymbolsSub(txt, 1, symbolsCount - 1)
                txtWidth = GetTextSizeWithFont(txt, unpack(self.font))
                symbolsCount = symbolsCount - 1
            end

            return txt
        end
	}

	return textInput:new(obj)
end
