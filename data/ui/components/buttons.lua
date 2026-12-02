#include "ui/ui_extensions.lua"

Teardown = {}
Teardown.Button = {}

Teardown.Button.TextOverflow =
{
	AsIs = 0,
	Slide = 1,		--not implemented
	Truncate = 2,
	Fade = 3,		--not implemented
	Resize = 4,
	Count = 5
}

function Teardown.GenericButton(obj)
	local btn = Ui.Object:new
	{
		id = "genericbutton",
		w = 100,
		h = 20,
		text = "button",
		textColor = {1, 1, 1, 1},
		disabledTextColor = {1, 1, 1, 0.2},
		textHoverColor = {1, 1, 0.5, 1},

		fontSize = 27,
        fontName = "medium.ttf",
        color = { 1, 1, 1, 1 },
        hoverColor = { 1, 1, 0.5, 1 },
		disabledColorFilter = { 1, 1, 1, 0.2 },

		overflowHandling = Teardown.Button.TextOverflow.Resize,

		imageBox = { "ui/common/box-outline-fill-6.png", 6, 6 },

		disabled = false,
		wasDisabled = false,

		-- HACK: need refactor this flag
		onPressedOverride = true,

		onPressed = function(self)
		end,

		setHovered = function(self, hovered)
			if hovered then
				self.keepHovered = true
				self._currentTextColor = self.textHoverColor
			else
				self:setUnhovered()
			end
		end,

		setUnhovered = function(self)
			self.keepHovered = false
			self._currentTextColor = self.textColor
		end,

		onMouseEnter = function(self)
			if not self.disabled then
				if not self.keepHovered then
					self._currentTextColor = self.textHoverColor
				end
			end
		end,

		onMouseLeave = function(self)
			if not self.keepHovered then
				self._currentTextColor = self.textColor
			end
		end,

		disable = function(self)
			self._currentTextColor = {1,1,0,0.5}
			self.disabled = true
		end,

		enable = function(self)
			self._currentTextColor = self.textColor
			self.disabled = false
		end,

		onCreate = function(self)
			if obj.disabled then
				self:disable()
			end
		end,

		draw = function(self)
            self:resolveBinds()
			self._currentTextColor = self._currentTextColor or self.textColor
			if self.disabled then
				if not self.wasDisabled then
					self.wasDisabled = true
					self:onMouseLeave()
				end
			else
				self.wasDisabled = false
			end

			self.onPressedOverride = not self.textOnly
			UiPush()
				self.prevw = self.prevw or self.w
				self.prevh = self.prevh or self.h
				local w, h = self.w, self.h

				UiFont(self.fontName, self.fontSize)
                if self.useHoverColor then
                    UiButtonHoverColor(unpack(Ui.PackedColor(self.hoverColor)))
                else
                    UiButtonHoverColor(1, 1, 1, 1);
                end

				if not self.textOnly then
                    local color = self.drawState.hovered and self.hoverColor or self.color
                    local ibArgs = tableCombinedCopy(self.imageBox, Ui.PackedColor(color))
					UiButtonImageBox(unpack(ibArgs))
				end

				UiButtonTextHandling(self.overflowHandling)
				UiTextUnderline(false)

                Ui.Color(self._currentTextColor)

				if self.disabled then
					UiDisableInput()
					UiColorFilter(unpack(self.disabledColorFilter))
				end
				if self.textOnly then
					h = self.originalH
					w = Ui.GetTextSize(self.text)
					UiTranslate(w/2, h/2)
					UiAlign("center middle")
					UiTextAlignment("center")
					UiFrameOccupy(1, h)
				else	
					w,h = self.originalW,self.originalH
				end

				if self.fillColor and not self.textOnly then
                    local ww = w
		            if self.overflowHandling == Teardown.Button.TextOverflow.Resize then
                        local tw, _ = UiGetTextSize(self.text)
                        local border = self.imageBox[2]
                        if (tw + 2 * border) > w then
                            ww = tw + 20
                        end
                    end

					UiPush()
                        UiTranslate(2, 2)
                        if self.drawState.hovered and InputDown("lmb") then
                            UiTranslate(2, 2)
                        end
						UiColor(unpack(self.fillColor))
                        UiRoundedRect(ww-4, h-4, self.imageBox[2])
					UiPop()
				end

				if UiTextButton(self.text, w, h) then
					self:onPressed()
				end
				if not self.disabled and self.button then
					if InputPressed(self.button) then
						self:onPressed()
					end
				end
			UiPop()
		end,

		getSize = function(self)
			self.originalH = self.originalH or self.h
			self.originalW = self.originalW or self.w

			UiPush()
				UiTranslateToPositionOnScreen(-1000, -1000)
				UiIgnoreNavigation()
				UiDisableInput()
				UiColorFilter(0,0,0,0)
				local sx,sy = UiGetScale()
				UiBeginFrame()
					self:originalDraw()
				local w, h = UiEndFrame()
				w = sx ~= 0 and (w / sx) or self.w
				h = sy ~= 0 and (h / sy) or self.h
			UiPop()

			self.w, self.h = w, h
			
			return self.w, self.h
		end,
	}

	return btn:new(obj)
end


function Teardown.GamePadHint(obj)
    local ico = obj.icon
    ico.colorFilter = { 1, 1, 1, 0.7 }
    ico.id = "icon"

    obj.icon = nil

    local view = Ui.HorizontalLayout
    {
        text = "gpHint",
        color = { 1, 1, 1, 0.7 },
        action = "none",

        alignment = Ui.V.Middle,

        ico,

        Ui.Text
        {
            font = { "regular.ttf", 22 },
            text = Ui.bind().parent.text,
            color = Ui.bind().parent.color
        },

        onPreDraw = function(self)
            if InputPressed(self.action) then
                Ui._ObjectHelpers.call(self, "onAction")
            end
        end,

        onAction = function(self)
        end
    }

    return view:new(obj)
end

function Teardown.CheckBox(obj)
    local cb = Ui.Frame
    {
        w = 22,
        h = 22,
        highlighted = false,
        checked = false,

        Ui.RectOutline
        {
            cornerRadius = 4,
            resizeToParent = true,
            thickness = 1,
            color = Ui.bind().parent.highlighted:band({1, 1, 0.5}):bor({1, 1, 1, 0.8})
        },

        Ui.Image
        {
            vAlign = Ui.V.Middle,
            hAlign = Ui.H.Center,
            path = "ui/common/tick_mark.png",
            color = Ui.bind().parent.highlighted:band({1, 1, 0.5}):bor({1, 1, 1, 0.8}),
            visible = Ui.bind().parent.checked
        },

        onPressed = function(self)
            self.checked = not self.checked
        end
    }

    return cb:new(obj)
end

Teardown.Stepper = function(obj)
    local cb = Ui.Frame
    {
        w = 20,
        h = 20,
        label = "",

        params =
        {
            index = 1,
            values = {},
            cyclic = false,

            onNext = function(self)
                local idx = self.index
                self.index = self.index + 1
                if self.cyclic and self.index > #self.values then
                    self.index = 1
                end
                self.index = math.min(self.index, #self.values)
                return idx ~= self.index
            end,

            onPrev = function(self)
                local idx = self.index
                self.index = self.index - 1
                if self.cyclic and self.index < 1 then
                    self.index = #self.values
                end
                self.index = math.max(self.index, 1)
                return idx ~= self.index
            end,
        },

        getValue = function(self)
            return self.params.values[self.params.index]
        end,

	    onValueChanged = function(self)
	    end,

        Ui.Rect
        {
            id = "background",
            resizeToParent = true,
            cornerRadius = 6,
            color = {1, 1, 1, 0.1},
        },

        Ui.Text
        {
            vAlign = Ui.V.Middle,
            margin = { left = 10 },
            font = { "medium.ttf", 20 },
            text = Ui.bind().parent.label,
            uniformHeight = true,

            onPreDraw = function(self)
                self.color = self.parent.drawState.hovered and {1, 1, 0.5, 1} or {1, 1, 1, 0.8}
            end,
        },

        Ui.HorizontalLayout
        {
            hAlign = Ui.ContentLayout.Horizontal.Right,

            Ui.Frame
            {
                w = obj.fieldWidth,
                h = obj.h,
                margin = { right = 10 },

                Ui.Image
                {
                    vAlign = Ui.V.Middle,
                    hAlign = Ui.H.Left,
                    path = "common/arrow_left_header_ico.png",
                    color = 0xFFFFFF,

                    onPressed = function(self)
                        if self.parent.parent.parent.params:onPrev() then
                            UiSound("terminal/message-select.ogg")
                            self.parent.parent.parent:onValueChanged()
                        end
                    end,

                    onPreDraw = function(self)
                        self.color = 0xFFFFFF
                        if not self.parent.parent.parent.params.cyclic and self.parent.parent.parent.params.index == 1 then
                            self.color = 0x878787
                        end
                    end,
                },

                Ui.Text
                {
                    vAlign = Ui.V.Middle,
                    hAlign = Ui.H.Center,
                    font = { "medium.ttf", 20 },
                    text = "",
                    uniformHeight = true,

                    onPreDraw = function(self)
                        self.text = self.parent.parent.parent:getValue()
                        self.color = self.parent.parent.parent.drawState.hovered and {1, 1, 0.5, 1} or {1, 1, 1, 0.8}
                    end,
                },

                Ui.Image
                {
                    vAlign = Ui.V.Middle,
                    hAlign = Ui.H.Right,
                    path = "common/arrow_right_header_ico.png",
                    color = 0xFFFFFF,

                    onPressed = function(self)
                        if self.parent.parent.parent.params:onNext() then
                            UiSound("terminal/message-select.ogg")
                            self.parent.parent.parent:onValueChanged()
                        end
                    end,

                    onPreDraw = function(self)
                        self.color = 0xFFFFFF
                        if not self.parent.parent.parent.params.cyclic and self.parent.parent.parent.params.index == #self.parent.parent.parent.params.values then
                            self.color = 0x878787
                        end
                    end,
                },
            },
        },

        onPreDraw = function(self)
            self.background.visible = self.drawState.hovered
        end,
    }
    return cb:new(obj)
end
