#include "ui_defs.lua"
#include "script/common.lua"

local Events =
{
    onLinkClicked = "onLinkClicked"
}

local Helpers = Ui._ObjectHelpers

function Ui.GetTextSize(str)
	if not str then
		return 0, 0
	end

	local text = str
	if string.sub(str, 1,4) == "loc@" then
		text = GetTranslatedStringByKey(str)
	end
	return UiGetTextSize(text)
end

function Ui.Text(obj)
	local text = Ui.Object:new 
	{
		text = "text",
		color = 0xFFFFFFFF,
		font = { "regular.ttf", 22 },
		wrapWidth = nil,
		underline = false,
		linesAlignment = Ui.TextAlignment.Left,
		uniformHeight = false,
        allowResize = true,
        cropToSize = false,
		truncateWidth = nil,
		outlineColor = { 0, 0, 0, 0},
		outlineThickness = 0,
        disableWildcards = false,

		draw = function(self)
			UiFrameOccupy(self.w, self.h)
			UiFrameSkipItem(true)

			UiPush()
                if self.cropToSize then
                    UiClipRect(self.w, self.h, true)
                end
                if self.cropToWidth then
                    UiClipRect(self.cropToWidth, self.h, true)
                end

		 		Ui.Color(self.color)
		 		self.outlineColor[5] = self.outlineThickness
		 		UiTextOutline(unpack(self.outlineColor))
		 		UiTextUnderline(self.underline)
		 		UiTextAlignment(self.linesAlignment)
				local scale = 1.23
				local name, size = unpack(self.font)
		 		UiFont(name, size * scale)

		 		if self.wrapWidth then
		 			UiWordWrap(self.wrapWidth)
		 		end
		 		
				UiTextUniformHeight(self.uniformHeight)
                UiTextDisableWildcards(self.disableWildcards)
                
				local linkId = nil
				self.w, self.h, _, _, linkId = UiText(self.truncateWidth and self:_getTruncatedText() or self:_getText())
				if linkId then
                    Helpers.call(self, Events.onLinkClicked, linkId)
				end
		 	UiPop()

		 	UiFrameSkipItem(false)
		end,
		-- NOTE: Almost the same as in the drawing function, need to somehow generalize
		getSize = function(self)
            local fNo = UiGetFrameNo()
            if fNo == self._lastSizeUpdate then
                return self.w, self.h
            end
            -- resolve binds in case when text is a bind
            self:resolveBinds()

            -- if one disabled resize then it's considered that it was specifed explicitly
            if self.allowResize ~= true then
                return self.w, self.h
            end

			UiPush()
				UiTextUnderline(self.underline)
				UiTextAlignment(self.linesAlignment)
				local scale = 1.23
				local name, size = unpack(self.font)
				UiFont(name, size * scale)

				if self.wrapWidth then
					UiWordWrap(self.wrapWidth)
				end
				
				if self.uniformHeight then
					UiTextUniformHeight(true)
				end
				self.w, self.h = Ui.GetTextSize(self:_getText())
			UiPop()
			return self.w, self.h
		end,

		onLinkClicked = function(self)
		end,

        -- special getter to support mixin in order to transform text
        _getText = function(self)
			return self.text
        end,

        _getTruncatedText = function(self)
            if self.truncateWidth == nil then
                return self.text
            end
            local str = GetTranslatedStringByKey(self.text)
            local maxWidth = self.truncateWidth
	        local name, size = unpack(self.font)
            size = size * 1.23

            local txtWidth = GetTextSizeWithFont(str, name, size)
            if txtWidth <= maxWidth then
                return str
            end

            local count = UiGetSymbolsCount(str)
            while txtWidth > maxWidth and maxWidth >= 0 do
                str = UiTextSymbolsSub(str, 1, count - 1)
                txtWidth = GetTextSizeWithFont(str.."..", name, size)
                count = count - 1
            end

            return str..".."
        end,

        _lastSizeUpdate = -1,
	}

	return text:new(obj)
end


function Ui.RichText(obj)
    --add mixin to support formatting tags in text
    local t = Ui.Text{}

    local baseGetText = t._getText
    t._getText = function(self)
        local txt = baseGetText(self)
        if string.sub(txt, 1,4) == "loc@" then
            txt = GetTranslatedStringByKey(txt)
        end

        return RichTextHelpers.transformString(txt)
    end

    return t:new(obj)
end


function UiRichText(str)
    if string.sub(str, 1,4) == "loc@" then
        str = GetTranslatedStringByKey(str)
    end

    UiText(RichTextHelpers.transformString(str))
end

RichTextHelpers = {}
RichTextHelpers.nonserializable = true

RichTextHelpers.parseTag = function(inputString, tag)
    local startTag = "<" .. tag
    local endTag = "</" .. tag .. ">"

    local start = string.find(inputString, startTag)

    if not start then
        return nil
    end

    -- Extract parameters if they exist
    local params = {}
    local startPos, endPos = string.find(inputString, startTag .. "%s+([^>]+)")
    if startPos then
        local paramsString = string.sub(inputString, startPos, endPos)
        local matches = string.gmatch(paramsString, '(%w+)=([^\"\'%s]+)')
        for key, value in matches do
            params[key] = value
        end
    end

    startPos = endPos + 2

    local content = string.sub(inputString, startPos)

    endPos = string.find(content, endTag)

    if not endPos then
        return nil
    end

    content = string.sub(content, 1, endPos - 1)

    return content, params, start, startPos + endPos + string.len(endTag) - 2
end


RichTextHelpers.createFormattedString = function(txt, formatParams)
    local chunks = { "[[format;label=", txt }

    if next(formatParams) == nil then
        chunks[#chunks + 1] = "]]"
        return table.concat(chunks)
    end

    for k,v in pairs(formatParams) do
        chunks[#chunks + 1] = ";" .. k .. "=" .. v
    end

    chunks[#chunks + 1] = "]]"

    return table.concat(chunks)
end


RichTextHelpers.transformString = function(str)
    local chunks = {}
    local c, p, s, e = RichTextHelpers.parseTag(str, "fmt")
    while c ~= nil do
        local chunk = string.sub(str, 1, s - 1)
        if chunk ~= "" then
            chunks[#chunks + 1] = chunk
        end

        local words = UiRichTextSplitByWords(c)
        for _, w in ipairs(words) do
            chunks[#chunks + 1] = RichTextHelpers.createFormattedString(w, p)
        end

        str = string.sub(str, e + 1)
        c, p, s, e = RichTextHelpers.parseTag(str, "fmt")
    end

    chunks[#chunks + 1] = str

    return table.concat(chunks)
end

function Ui.ScrollText(obj)
    local frame = Ui.Frame
    {
	    Ui.Text
	    {
		    id = "txt",
		    text = "",
		    disableWildcards = true,
            allowResize = false,
	    },

	    update = function(self)
            UiClipRect(self.w, self.h, true)
		    if self.slide then
			    if self.slideOffset < self.slideSpan then
				    self.slideOffset = self.slideOffset + self.slideSpeed * GetTimeStep()
			    elseif self.slideOffset >= self.slideSpan and not self.isWaiting then
				    self.isWaiting = true
				    self.waitStart = GetTime()
			    elseif self.isWaiting then
				    local wdt = GetTime() - self.waitStart
				    if wdt > self.waitTime then
					    self.isWaiting = false
					    self.slideOffset = 0
				    end
			    end
					
			    self.txt.margin.left = -self.slideOffset
		    end
	    end,

	    onMouseEnter = function(self)
		    if self.w < self.txt.w then
			    self.slide = true
			    self.slideSpeed = 150
			    self.waitTime = 1
			    self.isWaiting = false
			    self.slideSpan = self.txt.w - self.w
			    self.slideOffset = 0
		    end
	    end,

	    onMouseLeave = function(self)
		    if self.slide then
			    self.slide = false
			    self.isWaiting = false
			    self.slideOffset = 0
			    self.txt.margin.left = 0
		    end
	    end
    }

	return frame:new(obj)
end
