#include "ui_extensions.lua"
#include "game.lua"
#include "helpers/touch.lua"
#include "script/common.lua"

#include "script/include/player.lua"

MapInfo = {}
MapInfo.nonserializable = true
MapInfo.emptyTarget = { id = 0, tag = "" }
MapInfo.cachedTarget = MapInfo.emptyTarget
MapInfo.list = UiCreateList()
MapInfo.list.state.itemsPadding = 5
MapInfo.list.state.scrollbarOffset = -10
MapInfo.list.state.holdFocusOnListEnd = true

gMapFade = 0
gMapInfoShown = false
gMapInfoScale = 0
gMapPathScale = 0
gMapPathType = 0
gMapPathPlay = false

gMapInfoHeight = 100
gMapSecurityInfoHeight = 0
gMapLocationInfoHeight = 0

gMapLocationInfoShown = false
gMapLocationInfoScale = 0
gMapLocationInfoName = ""
gMapLocationInfoImage = ""
gMapLocationInfoText = ""
gMapLocationInfoOutput = 0

gMapHasLastPath = false
gMapHasBestPath = false

gMapLocationHighlight = 0
gMapFlashTargetList = true

gSelectedTarget = MapInfo.emptyTarget
gSelectedTargetTime = 0.0

lastSelected = nil

gMapShowTargetHint = nil
gMapDesc2Scale = nil
gLastFocusPoint = Vec(0,0,0)
gCustomCategories = {}

function mapSelectLocation(location, focusRelative)
	gMapFlashTargetList = false
	gLastFocusPoint = VecCopy(location.pos)

	PostEvent("mapmarker_selected", location.id, location.tag)

	if gMapShowTargetHint then
		gMapShowTargetHint = false
		if GetString("game.levelid") ~= "mall_intro" then
			SetBool("savegame.hint.targetlocation", true)
		end
	end

	SetString("game.map.focusrelativeid", focusRelative and location.tag..location.id or "")

	if gSelectedTarget.id == location.id and gSelectedTarget.tag == location.tag then
		gSelectedTarget = MapInfo.emptyTarget
		SetString("game.map.focus", "0 0 0")
		SetString("game.map.focusrelativeid", "")
	else
		UiSound("hud/location.ogg")
		gSelectedTarget = location
		gSelectedTargetTime = GetTime()
		if not location.hidden then
			SetString("game.map.focus", location.pos[1].." "..location.pos[2].." "..location.pos[3])
			gLastFocusPoint = VecCopy(location.pos)
		else
			SetString("game.map.focus", "0 0 0")
		end

		if location.info and location.info ~= "" then
			gMapLocationInfoName = GetTranslatedStringByKey(location.desc)
			gMapLocationInfoText = GetTranslatedStringByKey(location.info)
			gMapLocationInfoImage = location.image
			gMapLocationInfoShown = false
			gMapLocationInfoScale = 0
			if not gMapLocationInfoShown then
				SetValue("gMapLocationInfoScale", 1, "cosine", 0.25)
				gMapLocationInfoShown = true
				gMapLocationInfoOutput = 0
			end
		else
			if gMapLocationInfoShown then
				SetValue("gMapLocationInfoScale", 0, "cosine", 0.25)
				gMapLocationInfoShown = false
			end
		end
	end
end

MapInfo.list.onSelectionChanged = function(self)
	if self.lastSelectedItem == nil or LastInputDevice() == UI_DEVICE_MOUSE or LastInputDevice() == UI_DEVICE_TOUCHSCREEN then
		return
	end

	if gSelectedTarget.id == self.lastSelectedItem.location.id and gSelectedTarget.tag == self.lastSelectedItem.location.tag then
		return
	end

	MapInfo.cachedTarget = self.lastSelectedItem.location
	mapSelectLocation(self.lastSelectedItem.location, false)
end

MapInfo.listItemTemplate = 
{
	w = 320,
	h = 30,
	location = nil,
	index = 0,

	draw = function(self)
		UiPush()
			MapInfo.drawItemTemplate(self.location, self.index, self.w, self.h)
		UiPop()
	end,

	new = function(self)
		return deepcopy(self)
	end
}

function MapInfo.drawItemTemplate(location, index, itemWidth, itemHeight)
	local highlight = 0
	if gMapFlashTargetList and location.id > 0 then
		if math.floor(gMapLocationHighlight) == index then
			highlight = 1 - (gMapLocationHighlight - index)
		end
	end

	if gSelectedTarget.id == location.id and gSelectedTarget.tag == location.tag then
		UiColor(1, 1, 0.5)
	else
		UiColor(1, 1, 1)
	end

	UiAlign("top left")
	UiPush()
		UiAlign("middle left")

		local leftEdgeIndent = 3
		-- draw icon if neccessary
		if not location.hidden then
			local iconWidth = 52
			local iconHeight = 52
			UiPush()
				UiAlign("middle center")
				UiTranslate(leftEdgeIndent + 0.5 * iconWidth / 2, itemHeight / 2)
				if gSelectedTarget == location.id and gSelectedTarget.tag == location.tag then
					UiScale(0.55 + math.sin(GetTime() * 5) * 0.05)
				else
					UiScale(0.55 + highlight * 0.15)
				end
				if location.type == "player" then
					UiColor(1, 1, 1)
				elseif location.type == "escape" then
					UiColor(0.5, 1, 0.5)
				elseif location.type == "primary" then
					UiColor(1, 1, 0.5)
				elseif location.type == "secondary" then
					UiColor(1, 1, 1)
				elseif location.type == "custom" then
					UiColor(location.color[1], location.color[2], location.color[3])
				else
					UiColor(0.5, 0.8, 1)
				end

				if location.ok then
					UiImageBox("hud/checkmark.png", iconWidth, iconHeight)
				elseif location.dotIcon then
					UiImageBox(location.dotIcon, iconWidth, iconHeight)
				else
					UiImageBox("hud/dot-small.png", iconWidth, iconHeight)
				end
			UiPop()
		end

		local textIndent = 30
		UiTextAlignment("left")
		UiTranslate(leftEdgeIndent + textIndent, itemHeight / 2 + 2)
		UiTextWithFont(location.name, "regular.ttf", 26)
	UiPop()
	UiPush()
		UiNavComponent(itemWidth, itemHeight)
		if UiIsMouseInRect(itemWidth, itemHeight) then
			UiColor(1,1,1,0.1)
			UiImageBox("common/box-solid-10.png", itemWidth, itemHeight, 12, 12)
			if InputPressed("lmb") then
				mapSelectLocation(location, false)
			end
		end
	UiPop()
end

function MapInfo.drawLabel(text) 
	UiPush()
		UiTranslate(0, 10)
		UiColor(1, 1, 1, 0.8)
		UiFont("bold.ttf", 27)
		UiText(text)
	UiPop()
end

function MapInfo.locationsToListItems(label, locations, iW, iH, startIndex)
	iW = iW or 320
	iH = iH or 30
	startIndex = startIndex or 0
	local items = {}

	-- special case because we need to place a label into list and save navigation functionality (:
	local item = MapInfo.listItemTemplate:new()
	item.w = iW
	item.h = 2 * iH + MapInfo.list.state.itemsPadding
	item.iH = iH
	item.location = locations[1]
	item.index = startIndex + 1
	item.label = label
	item.draw = function(self)
		UiPush()
			UiPush()
			MapInfo.drawLabel(self.label)
			UiPop()
			UiTranslate(0, self.iH + MapInfo.list.state.itemsPadding)
			UiPush()
			MapInfo.drawItemTemplate(self.location, self.index, self.w, self.iH)
			UiPop()
		UiPop()
	end

	items[1] = item

	for i=2,#locations do
		local subitem = MapInfo.listItemTemplate:new()
		subitem.w = iW
		subitem.h = iH
		subitem.location = locations[i]
		subitem.index = startIndex + i

		items[i] = subitem
	end

	return items
end

function MapInfo.getFirstTargetHintY()
	local itemH = MapInfo.listItemTemplate.h
	local padding = MapInfo.list.state.itemsPadding
	local y = MapInfo.list.state:getOffset()

	for i=1,#gMapLocations do
		if i == 1 then
			y = y + 2 * itemH + 2 * padding
		else
			y = y + itemH + padding
		end
	end

	return y + itemH + padding + itemH / 2
end

function MapInfo.getContentHeight()
	local currentHeight = (#gMapLocations + #gMapPrimary + #gMapSecondary) * (MapInfo.listItemTemplate.h + MapInfo.list.state.itemsPadding)
	currentHeight = currentHeight + MapInfo.listItemTemplate.h + MapInfo.list.state.itemsPadding

	if #gMapPrimary ~= 0 then
		currentHeight = currentHeight + MapInfo.listItemTemplate.h + MapInfo.list.state.itemsPadding
	end

	if #gMapSecondary ~= 0 then
		currentHeight = currentHeight + MapInfo.listItemTemplate.h + MapInfo.list.state.itemsPadding
	end
	
	for i=1,#gCustomCategories do
		currentHeight = currentHeight + MapInfo.listItemTemplate.h + MapInfo.list.state.itemsPadding
		currentHeight = currentHeight + (MapInfo.listItemTemplate.h + MapInfo.list.state.itemsPadding) * #gCustomCategories[i].locations
	end

	return currentHeight
end

function MapInfo.getContentWidth()
	local locations = getMaxStringLength(gMapLocations)
    local primaryWidth = getMaxStringLength(gMapPrimary)
    local secondaryWidth = getMaxStringLength(gMapSecondary)

    local scrollbarWidth = 0
	local aditionalWidth = 20 -- to account marker width
    if MapInfo.getContentHeight() > MapInfo.list.h then
    	scrollbarWidth = MapInfo.list.state.background.w
    end

    return math.max(locations, primaryWidth, secondaryWidth) + scrollbarWidth + aditionalWidth
end

function MapInfo.onBeginShow()
    SetBool("game.ui.hidemods", true)
end

function MapInfo.onShow()
	if LastInputDevice() == UI_DEVICE_GAMEPAD then
		if MapInfo.cachedTarget.id == MapInfo.emptyTarget.id then
			MapInfo.list.state:scrollToItem(1)
			MapInfo.list:onSelectionChanged()
		else
			local _, idx = tableFirst(MapInfo.list.items, function(it) return it.location.id == MapInfo.cachedTarget.id and it.location.tag == MapInfo.cachedTarget.tag end)
			MapInfo.list.state:scrollToItem(idx)
			MapInfo.list:onSelectionChanged()
		end
	end

    SetBool("game.ui.hidemods", true)
end

function MapInfo.onHide()
	gSelectedTarget = MapInfo.emptyTarget
	SetString("game.map.focus", "0 0 0")
	SetString("game.map.focusrelativeid", "")
    SetBool("game.ui.hidemods", false)
end

function MapInfo.onFinishHide()
    SetBool("game.ui.hidemods", false)
end

function MapInfo.init()
	local oldThumbDraw = MapInfo.list.state.thumb.draw
	MapInfo.list.state.thumb.draw = function(self)
		UiPush()
			UiColorFilter(1.3, 1.3, 1.3)
			oldThumbDraw(self)
		UiPop()
	end

	local oldBgDraw = MapInfo.list.state.background.draw
	MapInfo.list.state.background.draw = function(self)
		UiPush()
			UiColorFilter(1, 1, 1, 0.5)
			oldBgDraw(self)
		UiPop()
	end
end

function MapInfo.markerColor(location)
	local t = location.type
	if t == "primary" then
		return 1, 1, 0.5
	elseif t == "secondary" then
		return 1, 1, 1
	elseif t == "escape" then
		return 0.5, 1, 0.5
	elseif t == "player" then
		return 1, 1, 1
	elseif t == "custom" then
		return location.color[1], location.color[2], location.color[3]
	else
		return 0.5, 0.8, 1
	end
end

function MapInfo.markerScale(dist)
	local nearMarkerDist = 20
	local farMarkerDist = 110
	local minScale = 0.4
	local maxScale = 1.2

	-- Tighten the marker falloff while zoomed in, and only allow oversized
	-- close markers when the map camera has enough range for it to help.
	if HasKey("game.map.dist") and HasKey("game.map.mindist") and HasKey("game.map.maxdist") then
		local cameraDist = GetFloat("game.map.dist")
		local cameraMinDist = GetFloat("game.map.mindist")
		local cameraMaxDist = GetFloat("game.map.maxdist")
		local cameraRange = math.max(cameraMaxDist - cameraMinDist, 1)

		local zoomOutT = clamp((cameraDist - cameraMinDist) / cameraRange, 0, 1)
		local markerFalloffRange = 30 + zoomOutT * 60
		local largeMapT = clamp((cameraRange - 75) / 25, 0, 1)

		farMarkerDist = nearMarkerDist + markerFalloffRange
		maxScale = 1 + largeMapT * 0.2
	end

	local t = clamp((dist - nearMarkerDist) / (farMarkerDist - nearMarkerDist), 0, 1)
	return maxScale + (minScale - maxScale) * t
end

MapInfo.init()

MapInfo.isShown = false
MapInfo.gamepadHintHeight = 58
MapInfo.gamepadHintWidth = 1862
MapInfo.gamepadHintOffsetFromBottom = 30

function mapInit(missionId)
	local showPath = GetBool("game.path.show")
	gMapHasLastPath = (Command("game.path.has", missionId.."-last") and (gMissions[missionId].alarmPath or showPath))
	gMapHasBestPath = (Command("game.path.has", missionId.."-best") and (gMissions[missionId].alarmPath or showPath))
	gMapShowTargetHint = GetBool("savegame.hint.targetlocation")==false and string.sub(missionId,1,3)~="hub" and isInMission()
	gMapTargetHintAlpha = 0
	gMapTimer = 0
end


function mapGetWorldInfo()
	gMapLocations = {}
	gMapPrimary = {}
	gMapSecondary = {}

	local player = {}
	player.name = GetTranslatedStringByKey("NAME_YOUR_POSITION")
	player.pos = VecAdd(GetPlayerTransform().pos, GetPlayerUp())
	player.id = -1
	player.type = "player"
	player.tag = ""
	player.dotIcon = "hud/player_map-marker.png"
	gMapLocations[1] = player
	
	gCustomCategories = {}
	local c = GetEventCount("mapmarker")
	for i=1,c do
		local id, tag, name, category, showNameOnMap, info, pos, color, image, dotIcon = GetEvent("mapmarker", i)

		local index = 0
		for i=1, #gCustomCategories do
			if gCustomCategories[i].category == category then
				index = i
				break
			end
		end
		if index == 0 then
			index = #gCustomCategories + 1
			gCustomCategories[index] = {}
			gCustomCategories[index].category = category
			gCustomCategories[index].locations = {}
		end

		customLocation = {}
		customLocation.name = name
		customLocation.pos = pos
		customLocation.id = id
		customLocation.type = "custom"
		customLocation.desc = name
		customLocation.info = info
		customLocation.color = color
		customLocation.tag = tag
		customLocation.image = image ~= "" and image or nil
		customLocation.dotIcon = dotIcon ~= "" and dotIcon or nil
		customLocation.showNameOnMap = showNameOnMap

		gCustomCategories[index].locations[#gCustomCategories[index].locations + 1] = customLocation

		if gSelectedTarget.id == customLocation.id and gSelectedTarget.tag == customLocation.tag then
			gSelectedTarget = customLocation
			gSelectedTarget.pos = VecCopy(customLocation.pos)
			gSelectedTarget.color = VecCopy(customLocation.color)

			if GetString("game.map.focus") ~= "0 0 0" and GetString("game.map.focus") ~= "" then
				SetString("game.map.focus", customLocation.pos[1].." "..customLocation.pos[2].." "..customLocation.pos[3])
			end
		end
	end
	
	local ev = FindBodies("escapevehicle", true)
	if #ev > 0 then
		local escape = {}
		escape.name = "Escape vehicle"
		local name = GetTagValue(ev[1], "escapevehicle")
		if name ~= "" then
			escape.name = name
		else
			escape.name = GetTranslatedStringByKey("NAME_ESCAPE_VEHICLE")
		end
		escape.pos = GetBodyTransform(ev[1]).pos
		escape.id = -2
		escape.type = "escape"
		escape.tag = ""
		gMapLocations[#gMapLocations+1] = escape
	end

	local targets = FindBodies("target", true)
	for i=1,#targets do
		local target = {}
		if GetTagValue(targets[i], "target") ~= "cleared" and GetTagValue(targets[i], "target") ~= "disabled" then
			if GetTagValue(targets[i], "hidden") ~= "nolist" then
				target.hidden = HasTag(targets[i], "hidden")
				local words = splitString(GetDescription(targets[i]), ";")
				if words[2] then target.name = words[2] else target.name = "" end
				if target.name == "" then
					target.name = GetTranslatedStringByKey("NAME_TARGET")
				end
				target.pos = GetBodyTransform(targets[i]).pos
				target.id = targets[i]
				target.ok = HasTag(targets[i], "ok")
				target.tag = ""
				if words[1] then target.desc = words[1] else target.desc = "" end
				if words[3] then target.info = words[3] else target.info = "" end
				if words[4] then target.image = "ui/hud/target/"..words[4] else target.image = "" end
				local optional = HasTag(targets[i], "optional")
				if optional then
					target.type = "secondary"
					gMapSecondary[#gMapSecondary+1] = target
				else
					target.type = "primary"
					gMapPrimary[#gMapPrimary+1] = target
				end
			end
		end
	end
	table.sort(gMapPrimary, function(a, b) return a.pos[3] < b.pos[3] end)
	table.sort(gMapSecondary, function(a, b) return a.pos[3] < b.pos[3] end)
	
	local bodies = FindBodies("map", true)
	for i=1,#bodies do
		local target = {}
		local words = splitString(GetDescription(bodies[i]), ";")
		if words[2] then target.name = words[2] else target.name = "" end
		if target.name == "" then
			target.name = GetTranslatedStringByKey("NAME_ITEM")
		end
		target.pos = GetBodyTransform(bodies[i]).pos
		target.id = bodies[i]
		target.tag = ""
		if words[1] then target.desc = words[1] else target.desc = "" end
		if words[3] then target.info = words[3] else target.info = "" end
		if words[4] then target.image = "ui/hud/target/"..words[4] else target.image = "" end
		gMapLocations[#gMapLocations+1] = target
	end
end

function mapSelectedMarker()
	if gSelectedTarget.id == MapInfo.emptyTarget.id then
		return false
	end

	local location = gSelectedTarget.type == "player" and gMapLocations[1] or gSelectedTarget

	if location.hidden then 
		return false
	end

	local x, y, dist = UiWorldToPixel(location.pos)
	if dist < 0 then return	end

	local scale = MapInfo.markerScale(dist)

	-- draw marker
	UiPush()
		UiTranslate(x, y)
		UiAlign("center middle")
		if location.type == "player" and GetPlayerHealth() > 0.0 and not IsPlayerDisabled() then
			UiPush()
				local pt = GetPlayerTransform()
				local xp, yp = UiWorldToPixel(location.pos)
				local fwdPoint = TransformToParentPoint(pt, Vec(0,0,-10))
				local xf, yf = UiWorldToPixel(fwdPoint)
				UiRotate(math.deg(math.atan2(yp-yf, xf-xp)))
				UiScale(scale * 5)
				UiImage("hud/location-fov.png")
			UiPop()
		end

		if location.showNameOnMap and location.name then
			UiPush()
				UiTranslate(0, -20 - scale * 20)
				UiFont("regular.ttf", 27)
				UiColor(1, 1, 1, 1)
				UiTextOutline(0, 0, 0, 1, 0.4)
				UiText(location.name)
			UiPop()
		end

		local t = math.max(GetTime() - gSelectedTargetTime - 0.2, 0)
		local a = math.cos(t * 5 + math.pi)*0.5 + 0.5

		UiAlign("center middle")
		UiScale(scale * (1 + a * 0.2))

		UiPush()
			UiTranslate(4, 4)
			UiColor(0, 0, 0, 0.7)
			if location.dotIcon then
				UiImage(location.dotIcon)
			else
				UiImage("hud/location-dot.png")
			end
		UiPop()

		UiColor(MapInfo.markerColor(location))
		UiButtonHoverColor(.7, .7, .7)

		local updateSelected = false
		if location.dotIcon then
			updateSelected = UiImageButton(location.dotIcon)
		else
			updateSelected = UiImageButton("hud/location-dot.png")
		end

		local w, h = UiGetImageSize(location.dotIcon or "hud/location-dot.png")
		if UiIsMouseInRect(w, h) and InputDown("lmb") then
			UiTranslate(2,2)
		end
		mapLocationHeightIndicator(location.pos)

	UiPop()

	if location.type == "player" then
		return updateSelected
	end
	
	-- draw text label
	UiPush()
		UiTranslate(x, y)
		UiFont("regular.ttf", 27)
		UiColor(1, 1, 1, 1)
		UiTextOutline(0, 0, 0, 1, 0.4)

		local h = math.floor(VecDot(GetPlayerUp(), VecSub(location.pos, GetPlayerEyeTransform().pos)) + 0.5)

		local txt = ""		
		if h > 1 then
			txt = "loc@TXT_ABOVE_PLAYER," .. h
		elseif h < -1 then
			txt = "loc@TXT_BELOW_PLAYER," .. (-h)
		else
			txt = "loc@UI_TEXT_SAME_LEVEL"
		end

		local txtW = GetTextSizeWithFont(GetTranslatedStringByKey(txt), "regular.ttf", 20)

		if x + txtW > UiCanvasSize().w then
			UiTranslate(-40 * scale, 0)
			UiAlign("right middle")
		else
			UiTranslate(40 * scale, 0)
			UiAlign("left middle")
		end

		UiText(txt)
	UiPop()

	return updateSelected
end

function mapLocationHeightIndicator(location, scale)
	local up = GetPlayerUp()
	local delta = VecSub(location, GetPlayerTransform().pos)
	local diff = VecDot(delta, up)

	UiColor(1,1,1,1)

	local stage3 = 25
	local stage2 = 10
	local stage1 = 5 

	if diff < -stage3 then
		UiImage("hud/down-3.png")
	elseif diff < -stage2 then
		UiImage("hud/down-2.png")
	elseif diff < -stage1 then			
		UiImage("hud/down-1.png")
	elseif diff > stage3 then
		UiImage("hud/up-3.png")
	elseif diff > stage2 then
		UiImage("hud/up-2.png")
	elseif diff > stage1 then			
		UiImage("hud/up-1.png")
	end
end

function mapLocationMarker(location)
	-- do not draw selected marker
	if gSelectedTarget.id == location.id and gSelectedTarget.tag == location.tag then
		return false
	end

	if location.hidden then
		return false
	end

	local x, y, dist = UiWorldToPixel(location.pos)
	if dist < 0 then return	end

	local scale = MapInfo.markerScale(dist)

	-- draw marker
	UiPush()
		UiTranslate(x, y)
		UiAlign("center middle")
		if location.type == "player" and GetPlayerHealth() > 0.0 and not IsPlayerDisabled() then
			UiPush()
				local pt = GetPlayerTransform()
				local xp, yp = UiWorldToPixel(location.pos)
				local fwdPoint = TransformToParentPoint(pt, Vec(0,0,-10))
				local xf, yf = UiWorldToPixel(fwdPoint)
				UiRotate(math.deg(math.atan2(yp-yf, xf-xp)))
				UiScale(scale * 5)
				UiImage("hud/location-fov.png")
			UiPop()
		end

		if location.showNameOnMap and location.name then
			UiPush()
				UiTranslate(0, -20 - scale * 20)
				UiFont("regular.ttf", 27)
				UiColor(1, 1, 1, 1)
				UiTextOutline(0, 0, 0, 1, 0.4)
				UiText(location.name)
			UiPop()
		end

		UiIgnoreNavigation()
		UiScale(scale)
		UiColor(MapInfo.markerColor(location))
		UiButtonHoverColor(.7, .7, .7)

		local selected = false
		
		if location.dotIcon then
			selected = UiImageButton(location.dotIcon)
		else
			selected = UiImageButton("hud/location-dot.png")
		end

		local w, h = UiGetImageSize(location.dotIcon or "hud/location-dot.png")
		if UiIsMouseInRect(w, h) and InputDown("lmb") then
			UiTranslate(2,2)
		end
		mapLocationHeightIndicator(location.pos)

	UiPop()

	return selected
end


function mapDrawTargetHint(x, y)
	UiPush()
		local showHint = gMapShowTargetHint and GetBool("hud.hasnotification") == false and gMapTimer > 1.5
		if #gMapPrimary == 0 and #gMapSecondary == 0 then
			showHint = false
		end
		if showHint then
			if gMapTargetHintAlpha == 0 then
				SetValue("gMapTargetHintAlpha", 1.0, "easeout", 0.3)
			end
		else
			if gMapTargetHintAlpha == 1 then
				SetValue("gMapTargetHintAlpha", 0.0, "easein", 0.1)
			end
		end
		UiColorFilter(1,1,1,gMapTargetHintAlpha)
		UiTranslate(x, y)
		UiScale(gMapTargetHintAlpha, 1)
		drawHintArrow(GetTranslatedStringByKey("CLICK_TARGET"))
	UiPop()
end


function getMaxStringLength(list)
    local maxLength = 0
    for i=1, #list do
        local w = UiGetTextSize(GetTranslatedStringByKey(list[i].name))
        if w > maxLength then
            maxLength = w
        end
    end
    return maxLength + 100
end

function drawMissionInfo(missionId)
	local isGamepad = LastInputDevice() == UI_DEVICE_GAMEPAD
	UiPush()
		local missionTitle = nil
		local missionType = nil
		local missionDesc = nil
		local missionDesc2 = nil
		local missionSecurityTitle = nil
		local missionSecurityDesc = nil

		local gameModeKey = GetString("game.gamemode")
		local gameModeName = ""
		local gameModeDesc = ""
		if gameModeKey ~= "" then
			gameModeName = GetString("gamemodes."..gameModeKey..".name")
			gameModeDesc = GetString("gamemodes."..gameModeKey..".description")
		end
		local hasGameModeInfo = gameModeName ~= "" and gameModeDesc ~= ""
		if gameModeKey ~= "" and hasGameModeInfo then
			missionTitle = gameModeName
			missionType = nil
			missionDesc = gameModeDesc
			missionDesc2 = nil
			missionSecurityTitle = ""
			missionSecurityDesc = ""
		else
			local mapKey = GetString("game.mapId")
			local mapName = ""
			local mapDesc = ""
			if mapKey ~= "" then
				mapName = GetString("maps."..mapKey..".name")
				mapDesc = GetString("maps."..mapKey..".description")
			end
			local hasMapInfo = mapName ~= "" and mapDesc ~= ""
			if mapKey ~= "" and hasMapInfo then
				missionTitle = mapName
				missionType = nil
				missionDesc = mapDesc
				missionDesc2 = nil
				missionSecurityTitle = ""
				missionSecurityDesc = ""
			else
				missionTitle = gMissions[missionId].title
				missionType = gMissions[missionId].type
				missionDesc = gMissions[missionId].desc
				missionDesc2 = gMissions[missionId].desc2
				missionSecurityTitle = gMissions[missionId].securityTitle
				missionSecurityDesc = gMissions[missionId].securityDesc

				if HasKey("map.title") then
					missionTitle = GetString("map.title")
				end
				if HasKey("map.description") then
					missionDesc = GetString("map.description")
				end
				if HasKey("map.description2") then
					missionDesc2 = GetString("map.description2")
				end
				if HasKey("map.security.title") then
					missionSecurityTitle = GetString("map.security.title")
				end
				if HasKey("map.security.description") then
					missionSecurityDesc = GetString("map.security.description")
				end
			end
		end

		local imgWidth = 626
		local padding = 10
		local gap = 8 -- NOTE: this should be 4 but it doesn't include descenders... How to fix?
		local rightGap = 30
		local securityReportGap = 20
		
		UiColor(0, 0, 0, 0.75)
		UiTranslateToScreenRightEdge(-imgWidth - rightGap, 10)
		UiImageBox("common/box-solid-10.png", imgWidth, gMapInfoHeight, 10, 10)

		UiTranslate(padding, padding)

		UiColor(1, 1, 1, 0.8)
		UiFont("bold.ttf", 32)
		UiAlign("left top")
		UiText(missionTitle, true)

		if missionType then
			UiTranslate(0, gap)
			UiFont("regular.ttf", 26)
			UiText(missionType, true)
		end
		
		UiTranslate(0, gap)
		UiFont("regular.ttf", 26)
		UiWordWrap(imgWidth - padding * 2)
		UiColor(1, 1, 1, 0.8)
		UiText(missionDesc, true)

		if missionDesc2 then
			UiTranslate(0, gap)
			if gMapTimer < 0.3 then
				if not gMapDesc2Scale then
					gMapDesc2Scale = 0
				end
				if gMapDesc2Scale == 1 then
					SetValue("gMapDesc2Scale", 0.0, "easein", 0.3)
				end
			else
				if gMapDesc2Scale == 0 then
					SetValue("gMapDesc2Scale", 1.0, "bounce", 0.5)
				end
			end
			UiColor(1.0, 1.0, 0.6)
			UiScale(1, gMapDesc2Scale)
			UiText(missionDesc2, true)
		end
		UiTranslate(-10, 0)
		
		_,gMapInfoHeight = UiGetRelativePos()
		
		UiTranslate(0, securityReportGap)
			UiPush()
			UiColor(0, 0, 0, 0.75)
			
			if missionSecurityTitle ~= "" or (not GetBool("game.path.recording") and (gMapHasLastPath or gMapHasBestPath)) then
				UiImageBox("common/box-solid-10.png", imgWidth, gMapSecurityInfoHeight, 10, 10)
			end
			UiTranslate(padding, padding)
			
			local threatLevel = math.min(4, GetPlayerCount())
			local timerSeconds = GetFloat("level.alarmtimer")
			
			if missionSecurityTitle ~= "" then
				if threatLevel > 1 then
					UiColor(0.9, 0.28, 0.28)
				else
					UiColor(1, 1, 1, 0.8)
				end
				UiFont("bold.ttf", 32)
				UiText("loc@UI_TEXT_SECURITY_REPORT", true)

				if threatLevel > 1 then
					UiTranslate(0, gap)

					UiFont("regular.ttf", 26)
					UiColor(1, 1, 1, 0.8)
					UiText(GetTranslatedStringByKey("UI_SECURITY_TIMER_ADJUSTED,"..computeHeistAlarmTimer(GetPlayerCount())), true)
				end

				UiTranslate(0, gap)

				UiFont("regular.ttf", 26)
				UiColor(0.9, 0.28, 0.28)
				UiText(missionSecurityTitle, true)

				if missionSecurityDesc ~= "" then
					UiTranslate(0, gap)

					UiColor(1, 1, 1, 0.8)
					UiText(missionSecurityDesc, true)
				end
			end

			if not GetBool("game.path.recording") then
				if gMapHasLastPath or gMapHasBestPath then
					local buttonHeight = 40
					UiTranslate(0, buttonHeight + gap)
					UiAlign("left")
					UiPush()
						UiFont("regular.ttf", 24)
						UiColor(1,1,1)

						local recPrefix = ""
						if gMapPathType == 1 and gMapPathScale > 0 then
							recPrefix = "[[common/red_dot.png]] "
						end

						local lastPathText = recPrefix .. GetTranslatedStringByKey("UI_BUTTON_LAST_PATH")
						local biggestSize = GetTextSize(lastPathText)

						recPrefix = ""
						if gMapPathType == 2 and gMapPathScale > 0 then
							recPrefix = "[[common/red_dot.png]] "
						end

						local bestPathText = recPrefix .. GetTranslatedStringByKey("UI_BUTTON_BEST_PATH")
						local bestPathSize = GetTextSize(bestPathText)
						if bestPathSize > biggestSize then
							biggestSize = bestPathSize
						end
						local buttonWidth = 90 + biggestSize

						if not isGamepad then
							UiPush()
								UiIgnoreNavigation()

								if not gMapHasLastPath then 
									UiColorFilter(1,1,1,0.5) 
									UiDisableInput() 
								end

								UiButtonHoverColor(1,1,0.5)
								if gMapPathType == 1 and gMapPathScale > 0 then
									UiColor(1, 1, 0.5)
									UiButtonImageBox("common/box-outline-6.png", 6, 6, 1, 1, 0.5)
								else
									UiColor(1,1,1)
									UiButtonImageBox("common/box-outline-6.png", 6, 6, 1, 1, 1)
								end
								if UiTextButton(lastPathText, buttonWidth, buttonHeight) then
									if (gMapPathType == 1 and gMapPathScale == 1) then
										SetValue("gMapPathScale", 0, "easein", 0.25)
									else
										SetValue("gMapPathScale", 1, "easeout", 0.25)
									end
									gMapPathType = 1
									Command("game.path.load", missionId.."-last")
								end
							UiPop()
							UiTranslate(buttonWidth + 16, 0)

							UiPush()
								UiIgnoreNavigation() 

								if not gMapHasBestPath then 
									UiColorFilter(1,1,1,0.5) 
									UiDisableInput() 	
								end
								
								UiButtonHoverColor(1,1,0.5)
								if gMapPathType == 2 and gMapPathScale > 0 then
									UiColor(1, 1, 0.5)
									UiButtonImageBox("common/box-outline-6.png", 6, 6, 1, 1, 0.5)
								else
									UiColor(1,1,1)
									UiButtonImageBox("common/box-outline-6.png", 6, 6, 1, 1, 1)
								end
								if UiTextButton(bestPathText, buttonWidth, buttonHeight) then
									if (gMapPathType == 2 and gMapPathScale == 1) then
										SetValue("gMapPathScale", 0, "easein", 0.25)
									else
										SetValue("gMapPathScale", 1, "easeout", 0.25)
									end
									gMapPathType = 2
									Command("game.path.load", missionId.."-best")
								end
							UiPop()
						else
							UiPush()
								UiFont("regular.ttf", 26)
								UiColor(1, 1, 1, 1)
								UiAlign("left middle")
								UiTranslate(5, -5)

								local lpColor = 0xFFFFFFCC
								if not gMapHasLastPath then
									lpColor = 0xFFFFFF5F
								elseif gMapPathType == 1 and gMapPathScale > 0 then
									lpColor = Ui.Style.Color.Yellow
								end

								local bColor = Ui.Style.Color.White
								if not gMapHasBestPath then
									bColor = 0xFFFFFF5F
								elseif gMapPathType == 2 and gMapPathScale > 0 then
									bColor = Ui.Style.Color.Yellow
								end

								UiDrawGamepadHintsLeftAlign({
									{ ico = "[[menu:interact;iconsize=42,42]]", txt = "loc@UI_BUTTON_LAST_PATH", txtColor = lpColor },
									{ ico = "[[menu:mmb;iconsize=42,42]]", txt = "loc@UI_BUTTON_BEST_PATH", txtColor = bColor }
								})

								if InputPressed("interact") and gMapHasLastPath then
									if (gMapPathType == 1 and gMapPathScale == 1) then
										SetValue("gMapPathScale", 0, "easein", 0.25)
									else
										SetValue("gMapPathScale", 1, "easeout", 0.25)
									end
									gMapPathType = 1
									Command("game.path.load", missionId.."-last")
								end

								if InputPressed("mmb") and gMapHasBestPath then
									if (gMapPathType == 2 and gMapPathScale == 1) then
										SetValue("gMapPathScale", 0, "easein", 0.25)
									else
										SetValue("gMapPathScale", 1, "easeout", 0.25)
									end
									gMapPathType = 2
									Command("game.path.load", missionId.."-best")
								end
							UiPop()
						end
					UiPop()

					if gMapPathScale > 0 then
						UiPush()
							UiIgnoreNavigation()

							UiTranslate(0, 38)
							UiScale(1, gMapPathScale)
							UiAlign("left middle")
							UiColor(1,1,1)

							if gMapPathPlay then
								UiScale(1.2)
								if UiImageButton("common/pause.png") or wasAnyActionPressed({"menu_accept", "menu_left", "menu_right"}) then
									gMapPathPlay = false
								end
							else
								UiScale(1.2)
								if UiImageButton("common/play.png") or InputPressed("menu_accept") then
									gMapPathPlay = true
								end
							end
							UiScale(1, gMapPathScale)
							UiTranslate(34, 0)
							local w = 415

							UiPush()
								UiColor(1, 1, 1, 0.1)
								UiRect(w, 6)
							UiPop()

							UiColor(1, 1, 1)
							local l = GetFloat("game.path.length")
							if l > 0 then
								--l = 60 -- GET FROM MISSION FILE
								local p = GetFloat("game.path.pos")

								if InputDown("menu_right") then
									p = math.min(p + GetTimeStep() * 2.0, l)
									SetFloat("game.path.pos", p)
								elseif InputDown("menu_left") then
									p = math.max(p - GetTimeStep() * 2.0, 0)
									SetFloat("game.path.pos", p)
								end

								if gMapPathPlay then
									p = math.min(p + GetTimeStep(), l)
									SetFloat("game.path.pos", p)
								end
								local val = GetFloat("game.path.pos") / l
								UiPush()
									UiAlign("center middle")
									UiSliderHoverColorFilter(1, 1, 1, 1)
									val = UiSlider("common/dot.png", "x", val * w, 0, w) / w
									local n = val * l
									if gMapPathPlay and math.abs(n-p) > 0.1 then
										gMapPathPlay = false
									end
									SetFloat("game.path.pos", n)

									UiPush()
										UiAlign("middle left")
										UiColor(1, 1, 1, 1)
										UiRect(val * w, 6)
									UiPop()
								UiPop()
								UiTranslate(w+10, 0)
								UiFont("regular.ttf", 26)
								UiText(tostring(math.floor(val*l*10)/10))
							end
						UiPop()

						UiTranslate(0, 42)

						if isGamepad then
							UiTranslate(imgWidth / 2 - 10, 48)
							local rewind_ico = "[[menu:gamepad_dpad_leftright;iconsize=42,42]]"
							if IsRunningOnSteam() then
								rewind_ico = "[[menu:gamepad_dpad_left;iconsize=42,42]], [[menu:gamepad_dpad_right;iconsize=42,42]]"
							end			
							UiDrawHintsCentered({
								{ 
									ico = "[[menu:menu_accept;iconsize=42,42]]", 
									rawTxt = GetTranslatedStringByKey("UI_BUTTON_PLAY").."/"..GetTranslatedStringByKey("PAUSE"),
									txtColor = 0xFFFFFFCC
								},
								{ 
									ico = rewind_ico, 
									txt="loc@UI_TEXT_MAP_REWIND_BACK",
									txtColor = 0xFFFFFFCC
								}
							})
						end
					end
					UiTranslate(0, 12)
					SetFloat("game.path.alpha", gMapPathScale)
				else
					SetFloat("game.path.alpha", 0)
				end
			else
				SetFloat("game.path.alpha", 0)
			end
			UiTranslate(0, padding)
			_,gMapSecurityInfoHeight = UiGetRelativePos()
		UiPop()
	UiPop()
end

function getInfoAvailableHeight()
	local maxAvilableHeight = 1020
	if LastInputDevice() == UI_DEVICE_GAMEPAD then
		maxAvilableHeight = 950
	end

	local heightDelta = GetInt("game.map.mapInfoDeltaH")
	maxAvilableHeight = maxAvilableHeight - heightDelta

	local _,y0,_,y1 = UiSafeMargins()
	local screenH = y0 + y1
	local scale = screenH / 1080

	maxAvilableHeight = maxAvilableHeight * scale

	return maxAvilableHeight
end

function drawMapInfo()
	UiPush()
		UiAlign("top left")

		UiPush()
			UiFont("bold.ttf", 20)

            local hPadding = 10
            local vPadding = 10

            local contentWidth = math.max(330 - 2 * hPadding, MapInfo.getContentWidth())
            local contentHeight = math.min(getInfoAvailableHeight() - 2 * vPadding, MapInfo.getContentHeight())
            MapInfo.list.state.background.h = contentHeight

            -- draw targets list background
			UiColor(0, 0, 0, 0.75)
			UiImageBox("common/box-solid-10.png", contentWidth + 2 * hPadding, contentHeight + 2 * vPadding, 10, 10)
			UiWindow(contentWidth, contentHeight)
			 
			UiTranslate(hPadding, vPadding - 3)

			MapInfo.list.w = contentWidth
			MapInfo.list.h = contentHeight
			MapInfo.list.items = {}
			tableCombine(MapInfo.list.items, MapInfo.locationsToListItems("loc@UI_TEXT_LOCATIONS", gMapLocations, contentWidth))
			
			if #gMapPrimary > 0 then
				tableCombine(MapInfo.list.items, MapInfo.locationsToListItems("loc@UI_TEXT_PRIMARY_TARGETS", gMapPrimary, contentWidth))
			end

			if #gMapSecondary > 0 then
				if #gMapPrimary == 0 then
					tableCombine(
						MapInfo.list.items,
						MapInfo.locationsToListItems(
							"loc@UI_TEXT_AVAILABLE_TARGETS",
							gMapSecondary,
							contentWidth,
							MapInfo.listItemTemplate.h,
							#gMapPrimary)
					)
				else
					tableCombine(
						MapInfo.list.items,
						MapInfo.locationsToListItems(
							"loc@UI_TEXT_SECONDARY_TARGETS",
							gMapSecondary,
							contentWidth,
							MapInfo.listItemTemplate.h,
							#gMapPrimary)
					)
				end
			end

			for i=1,#gCustomCategories do
				tableCombine(
					MapInfo.list.items,
					MapInfo.locationsToListItems(
						gCustomCategories[i].category,
						gCustomCategories[i].locations,
						contentWidth,
						MapInfo.listItemTemplate.h)
				)
			end

			mapDrawTargetHint(contentWidth - 10, MapInfo.getFirstTargetHintY())
			MapInfo.list:draw()

			gMapLocationHighlight = gMapLocationHighlight + GetTimeStep()*3
			if gMapLocationHighlight > #MapInfo.list.items * 2 then
				gMapLocationHighlight = 0
			end
		UiPop()
	
		if gMapLocationInfoScale > 0 then
			UiPush()
				local w,h = UiGetImageSize(gMapLocationInfoImage)
				local mapLocationInfoMaxWidth = 228
				
				local imageScale = 1
				if w > 128 or h > 128 then
					imageScale = imageScale * (128 / math.max(w, h))
				end

				local mapLocationInfoWidth = 128 + 2 * hPadding
				
				UiFont("bold.ttf", 27)
				if gMapLocationInfoName ~= "" then
					local mapLocationInfoNameW = UiGetTextSize(gMapLocationInfoName)
					mapLocationInfoWidth = math.min(mapLocationInfoMaxWidth, math.max(mapLocationInfoWidth, mapLocationInfoNameW + 2 * hPadding))
				end
				UiFont("regular.ttf", 26)
				local mapLocationInfoTextW = UiGetTextSize(gMapLocationInfoText)
				mapLocationInfoWidth = math.min(mapLocationInfoMaxWidth, math.max(mapLocationInfoWidth, mapLocationInfoTextW + 2 * hPadding))

				UiTranslate(contentWidth + 2 * hPadding + 10, 0)
				local mliPadding = 10
				UiScale(1, gMapLocationInfoScale)
				UiColor(0, 0, 0, 0.75)
				UiImageBox("common/box-solid-10.png", mapLocationInfoWidth, gMapLocationInfoHeight + 15, 10, 10)
				UiWindow(mapLocationInfoWidth, gMapLocationInfoHeight)

				UiBeginFrame()

				UiTranslate(mliPadding, 15)
				UiColor(1, 1, 1, 0.8)
	
				UiFont("bold.ttf", 27)
				UiWordWrap(mapLocationInfoWidth - mliPadding * 2)

				if gMapLocationInfoName ~= "" then
					UiText(gMapLocationInfoName, true)
				end

				if gMapLocationInfoScale > 0.9 and gMapLocationInfoOutput < 1.0 then
					if gMapLocationInfoOutput == 0 then
						UiSound("hud/location-info.ogg")
					end
					gMapLocationInfoOutput = gMapLocationInfoOutput + GetTimeStep()
				end

				UiTranslate(0, 15)
				UiFont("regular.ttf", 26)
				UiColor(1, 1, 1, 0.8)
				UiText(gMapLocationInfoText, true, gMapLocationInfoOutput * string.len(gMapLocationInfoText))

				if gMapLocationInfoImage and gMapLocationInfoImage ~= "" then
					UiTranslate(0, 15)
					UiPush()
						UiAlign("center")
						UiTranslate(mapLocationInfoWidth*0.5 - mliPadding, 0)
						UiScale(imageScale)
						UiImage(gMapLocationInfoImage)
					UiPop()
					UiTranslate(0, h*imageScale + 10)
				end

				_, gMapLocationInfoHeight = UiEndFrame()
			UiPop()
		end
	UiPop()
end

function drawGamepadHint()
	UiPush()
		UiColor(0,0,0, 0.8)
		local contentPadding = 20
		UiImageBox("ui/common/box-solid-10.png", MapInfo.gamepadHintWidth, MapInfo.gamepadHintHeight, 10, 10)

		UiPush()
			UiTranslate(contentPadding, MapInfo.gamepadHintHeight / 2)
			UiAlign("top left")
			UiColor(1, 1, 1, 1)
			local change_ico = "[[menu:gamepad_dpad_updown;iconsize=42,42]]"
			if IsRunningOnSteam() then
				change_ico = "[[menu:gamepad_dpad_up;iconsize=42,42]], [[menu:gamepad_dpad_down;iconsize=42,42]]"
			end			

			UiDrawGamepadHintsLeftAlign({
				{ico = change_ico, txt="loc@UI_TEXT_MAP_CHOOSE_LOCATION"},
				{ico = "[[menu:gamepad_right_stick;iconsize=42,42]]", txt="loc@UI_TEXT_MAP_MOVE_CAMERA"},
				{ico = "[[menu:gamepad_button_l2;iconsize=42,42]]/[[menu:gamepad_button_r2;iconsize=42,42]]", txt="loc@UI_TEXT_MAP_ZOOM_INOUT"}
			})
		UiPop()

		UiPush()
			UiTranslate(MapInfo.gamepadHintWidth - contentPadding, MapInfo.gamepadHintHeight / 2)
			UiAlign("top right")
			UiColor(1, 1, 1, 1)
			UiDrawGamepadHintsRightAlign({
				{ico = "[[menu:menu_cancel;iconsize=42,42]]", txt="loc@UI_BUTTON_BACK"}
			})
		UiPop()
	UiPop()
end

gMapEventMonitor = coroutine.create(
    function ()
        local prevMapFade = gMapFade
        while true do
            -- if map has begun to show
            if prevMapFade == 0 and gMapFade > prevMapFade and MapInfo.isShown == false then
                MapInfo.onBeginShow()
            elseif gMapFade == 0 and prevMapFade > 0.0 then
                MapInfo.onFinishHide()
            elseif gMapFade < 1 and MapInfo.isShown == true then
                MapInfo.onHide()
                MapInfo.isShown = false   
            elseif gMapFade >= 1 and MapInfo.isShown == false then
                MapInfo.onShow()
                MapInfo.isShown = true
            end

            prevMapFade = gMapFade
            coroutine.yield()
        end
    end
    )

function drawMap(missionId)
	local enabled = GetBool("game.map.enabled")
	gMapFade = GetFloat("game.map.fade")
	
	if math.min(1.0, gMapFade) == 1 then
		gMapTimer = gMapTimer + GetTimeStep()
	else
		gMapTimer = 0
	end

	if enabled then
		if not gMapInfoShown and gMapFade > 0.5 then
			gMapInfoShown = true
			SetValue("gMapInfoScale", 1, "easeout", 0.4)
			gSelectedTarget = MapInfo.emptyTarget
			gMapLocationInfoShown = false
			gMapLocationInfoScale = 0
		end
	else
		if gMapInfoShown and gMapFade < 0.9 then 
			gMapInfoShown = false
			SetValue("gMapInfoScale", 0, "easein", 0.4)
		end
	end

	if gMapFade > 0 then
		mapGetWorldInfo()

		UiPush()
			UiPush()
				UiIgnoreNavigation()
				UiColorFilter(1,1,1,gMapFade * gMapFade)

				--we shouldn't change selected target until full marker draw in finished
				local newTarget = nil

				for i=1, #gMapLocations do
					if mapLocationMarker(gMapLocations[i]) then
						newTarget = gMapLocations[i]
					end
				end
				for i=1, #gMapPrimary do
					if mapLocationMarker(gMapPrimary[i]) then
						newTarget = gMapPrimary[i]
					end
				end
				for i=1, #gMapSecondary do
					if mapLocationMarker(gMapSecondary[i]) then
						newTarget = gMapSecondary[i]
					end
				end

				for i=1,#gCustomCategories do
					for j=1, #gCustomCategories[i].locations do
						local location = gCustomCategories[i].locations[j]
						if mapLocationMarker(location) then
							newTarget = location
						end
					end
				end

				if mapSelectedMarker() then
					newTarget = gSelectedTarget
				end

				if newTarget ~= nil then
					mapSelectLocation(newTarget, true)
				end
			UiPop()

			UiTranslate(0, 20 - (1 - gMapInfoScale) * 600)
			drawMissionInfo(missionId)

			if LastInputDevice() == UI_DEVICE_GAMEPAD then
				UiSetCursorState(UI_CURSOR_HIDE_AND_LOCK)
				UiPush()
					if UiGetScale() < 1 then
						UiScale(1 / UiGetScale())
					end

					local targetInfoH = GetInt("game.map.tgH")
					local yOffset = targetInfoH - (MapInfo.gamepadHintOffsetFromBottom + MapInfo.gamepadHintHeight + targetInfoH) * gMapFade
					SetInt("game.map.gpOffsetY", yOffset)

					if yOffset < 0 then
						UiTranslateToScreenBottomEdge(0, yOffset)
						UiTranslateToScreenCenter(-MapInfo.gamepadHintWidth / 2, 0)
						drawGamepadHint()
					end
				UiPop()
			else
				if LastInputDevice() == UI_DEVICE_TOUCHSCREEN then
					local scale = math.max(UiCanvasSize().w / 2360, UiCanvasSize().h / 1640)
					local variant = UiGetTouchLayoutVariant()
					UiPush()
						UiTranslateToScreenTopEdge(0, 0)
						UiTranslateToScreenRightEdge(0, 0)
						UiScale(scale)
						if variant == 1 or variant == 2 then
							UiTranslate(-50, 408)
						else
							UiTranslate(-50, 508)
						end

						local mapSize = 140.0
						UiTranslate(-mapSize, 0)
						UiAlign("left top")
						local mapTouchId = UiGetScreenTouchIdStartedAndContinuedInCircle(mapSize / 2.0)
						if mapTouchId ~= 0 then
							UiTouchPressDefaultColorFilter()
							UiSetScreenTouchIdHandled(mapTouchId)
						elseif UiWasScreenTouchCompletedWithoutLeavingCircle(mapSize / 2.0) then
							UiSendInputScreenTouchAction("menu_cancel", mapTouchId, 1)
						end
						UiColor(1.0, 1.0, 1.0, 1.0)
						UiImageBox("hud/touch/map_on.png", mapSize, mapSize, 0, 0)
					UiPop()
				end
				SetInt("game.map.gpOffsetY", 0)
			end

			UiTranslate(20-(1-gMapInfoScale)*700, (1-gMapInfoScale)*600)
			UiTranslate(8, 8)
			drawMapInfo()
			UiTranslate(20-(1-gMapInfoScale)*700, -(1-gMapInfoScale)*600)
		UiPop()
	end

    coroutine.resume(gMapEventMonitor)
end
