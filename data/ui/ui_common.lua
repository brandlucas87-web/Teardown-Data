#include "ui/ui_helpers.lua"
#include "ui/ui_extensions.lua"
#include "ui/components/common_components.lua"
#include "game.lua"
#include "game_types.lua"


controllerDisconnectedShow = false
controllerDisconnectedWasPaused = false
controllerDisconnectedAlpha = 0
controllerDisconnectedMessage = 
    IsRunningOnXbox() and "loc@UI_TEXT_GAMEPAD_DISABLED_CONNECT_GAMEPAD_XBOX" 
    or "loc@UI_TEXT_GAMEPAD_DISABLED_CONNECT_GAMEPAD"


ErrorDialog = Teardown.WarningDialog
{
    warningDetails = { text = "" },
    acceptButton = { visible = false },
    cancelButton = { text = "loc@UI_BUTTON_OK" },
    cancelHint = { text = "loc@UI_BUTTON_OK" },
}

Teardown.ModSyncErrorRow = function(obj)
    obj = obj or {}

    local row = Ui.Frame
    {
        w = 460,
        h = 40,

        Ui.Rect
        {
            w = 450,
            h = 40,
            cornerRadius = 6,
            color = { 1, 1, 1, 0.08 }
        },

        Ui.Text
        {
            text = obj.modName or "",
            font = { "medium.ttf", 19 },
            color = 0xFFFFFFFF,
            margin = { left = 12, top = 10 },
            truncateWidth = 438,
            disableWildcards = true
        },
    }

    return row:new(obj)
end

local MOD_SYNC_DIALOG_W = 520
local MOD_SYNC_DEFAULT_LIST_CONTENT_W = 460
local MOD_SYNC_SCROLLBAR_W = 18
local MOD_SYNC_SCROLLBAR_THUMB_W = 6
local MOD_SYNC_SCROLLBAR_THUMB_INSET = 6
local MOD_SYNC_DEFAULT_LIST_W = MOD_SYNC_DEFAULT_LIST_CONTENT_W
local MOD_SYNC_DIALOG_LIST_PADDING_W = MOD_SYNC_DIALOG_W - MOD_SYNC_DEFAULT_LIST_CONTENT_W
local MOD_SYNC_DIALOG_TEXT_PADDING_W = 40
local MOD_SYNC_DEFAULT_TEXT_W = MOD_SYNC_DIALOG_W - MOD_SYNC_DIALOG_TEXT_PADDING_W
local MOD_SYNC_MISSING_DLC_COLUMNS = 2
local MOD_SYNC_MISSING_DLC_TILE_GAP = 8
local MOD_SYNC_MISSING_DLC_ROW_GAP = 6
local MOD_SYNC_MISSING_DLC_VISIBLE_ROWS = 2
local MOD_SYNC_MISSING_DLC_TILE_W = 350
local MOD_SYNC_MISSING_DLC_TILE_H = 200
local MOD_SYNC_MISSING_DLC_GRID_LIST_W = MOD_SYNC_MISSING_DLC_TILE_W * MOD_SYNC_MISSING_DLC_COLUMNS + MOD_SYNC_MISSING_DLC_TILE_GAP

local function drawModSyncScrollbarTrack(self)
    UiPush()
        UiColor(unpack(self.color))
        UiRoundedRect(self.w, self.h, self.cornerRadius)
    UiPop()

    UiPush()
        UiTranslate(4, 4)
        UiColor(0, 0, 0, 0.4)
        UiRoundedRect(self.w - 8, self.h - 8, self.cornerRadius - 1)
    UiPop()
end

local function drawModSyncScrollbarThumb(self)
    UiPush()
        UiColor(1, 1, 1)
        UiTranslate(MOD_SYNC_SCROLLBAR_THUMB_INSET, MOD_SYNC_SCROLLBAR_THUMB_INSET)
        UiRoundedRect(MOD_SYNC_SCROLLBAR_THUMB_W, self.h - 2 * MOD_SYNC_SCROLLBAR_THUMB_INSET, 2)
    UiPop()
end

Teardown.ModSyncMissingDlcTile = function(obj)
    local tile = Ui.Object:new
    {
        w = MOD_SYNC_MISSING_DLC_TILE_W,
        h = MOD_SYNC_MISSING_DLC_TILE_H,
        imageW = MOD_SYNC_MISSING_DLC_TILE_W,
        imageH = MOD_SYNC_MISSING_DLC_TILE_H,
        image = "common/mb_item_preview.png",
        name = "",
        badgeText = GetTranslatedStringByKey("UI_TEXT_EXPANSION"),
        badgeH = 20,
        muted = true,

        draw = function(self)
            UiFrameOccupy(self.w, self.h)
            UiFrameSkipItem(true)

            UiPush()
                UiTranslate((self.w - self.imageW) / 2, 0)

                UiPush()
                    UiColor(1, 1, 1, 1)
                    UiColorFilter(.4, .4, .4)
                    UiImage(self.image)
                UiPop()

                UiPush()
                    UiColor(1, 1, 1, 1)
                    UiImageBox("common/item_preview_gradient.png", self.imageW, self.imageH, 8, 0)
                UiPop()

                UiPush()
                    local badgePadding = 7
                    UiFont("bold.ttf", 14*1.23)
                    local badgeW = UiGetTextSize(self.badgeText) + badgePadding * 2

                    UiTranslate(10, 137)
                    UiPush()
                        UiColor(87 / 255, 188 / 255, 107 / 255, 1)
                        UiRoundedRect(badgeW, self.badgeH, 4)
                    UiPop()

                    UiPush()
                        UiAlign("center middle")
                        UiTranslate(badgeW / 2, self.badgeH / 2)
                        UiColor(0, 0, 0, 1)
                        UiText(self.badgeText)
                    UiPop()
                UiPop()

                UiPush()
                    UiFont("bold.ttf", 27)
                    UiTranslate(10, 163 + UiFontHeight())
                    UiColor(1.0, 1.0, 1.0, 1.0)
                    UiWordWrap(self.imageW - 10)
                    UiAlign("bottom")
                    UiText(self.name)
                UiPop()
            UiPop()

            UiFrameSkipItem(false)
        end
    }

    return tile:new(obj)
end

local function getExpansionInfoForModId(modId)
    if gExpansions == nil or modId == nil or modId == "" then
        return nil
    end

    for i, dlcInfo in ipairs(gExpansions) do
        if dlcInfo.level == modId then
            return dlcInfo
        end
    end

    for i, dlcInfo in ipairs(gExpansions) do
        if string.sub(modId, 1, string.len(dlcInfo.level)) == dlcInfo.level then
            return dlcInfo
        end
    end

    return nil
end

local function getMissingDlcTiles(missingDlcs)
    local result = {}
    local addedDlcs = {}

    for i = 1, #missingDlcs do
        local item = missingDlcs[i]
        local dlcInfo = getExpansionInfoForModId(item.id)
        local key = dlcInfo and dlcInfo.level or item.id

        if not addedDlcs[key] then
            table.insert(result,
            {
                id = key,
                name = dlcInfo and dlcInfo.name or item.name,
                image = dlcInfo and dlcInfo.image or "common/mb_item_preview.png"
            })
            addedDlcs[key] = true
        end
    end

    return result
end

local function appendMissingDlcTiles(list, items, listWidth)
    for rowStart = 1, #items, MOD_SYNC_MISSING_DLC_COLUMNS do
        local rowLayout = Ui.HorizontalLayout
        {
            hAlign = #items == 1 and Ui.H.Center or Ui.H.Left,
            padding = MOD_SYNC_MISSING_DLC_TILE_GAP
        }

        local rowEnd = math.min(rowStart + MOD_SYNC_MISSING_DLC_COLUMNS - 1, #items)
        for i = rowStart, rowEnd do
            rowLayout:append(Teardown.ModSyncMissingDlcTile
            {
                name = items[i].name,
                image = items[i].image
            })
        end

        list:append(Ui.Frame
        {
            w = listWidth,
            h = MOD_SYNC_MISSING_DLC_TILE_H,
            rowLayout
        })
    end
end

local function appendModSyncSection(list, title, items)
    if #items == 0 then
        return
    end

    list:append(Ui.Text
    {
        text = title,
        font = { "bold.ttf", 20 },
        color = 0xFFFF7FFF,
        margin = { top = 8 },
        disableWildcards = true
    })

    for i = 1, #items do
        list:append(Teardown.ModSyncErrorRow
        {
            modName = items[i].name,
            modId = items[i].id,
            margin = { top = 4 }
        })
    end
end

Teardown.ModSyncErrorDialog = function(obj)
    local dialog = Ui.Window
    {
        fitToContent = true,
        onTop = true,

        Ui.Frame
        {
            id = "contentFrame",
            w = MOD_SYNC_DIALOG_W,
            adaptSize = Ui.Adapt.Height,

            Ui.Rect
            {
                resizeToParent = true,
                cornerRadius = 16,
                color = { 0, 0, 0, 0.78 }
            },

            Ui.VerticalLayout
            {
                hAlign = Ui.H.Center,
                margin = { top = 20, bottom = 20 },
                padding = 16,
                alignment = Ui.H.Center,

                Ui.Image
                {
                    hAlign = Ui.H.Center,
                    w = 64,
                    h = 64,
                    path = "common/img_540_1106.png"
                },

                Ui.Text
                {
                    id = "warningNote",
                    hAlign = Ui.H.Center,
                    font = { "bold.ttf", 30 },
                    wrapWidth = MOD_SYNC_DEFAULT_TEXT_W,
                    linesAlignment = Ui.TextAlignment.Center,
                    text = "loc@UI_TEXT_ERROR_MOD_SYNC"
                },

                Ui.Text
                {
                    id = "warningDetails",
                    hAlign = Ui.H.Center,
                    font = { "medium.ttf", 22 },
                    color = { 1, 1, 1, 0.55 },
                    wrapWidth = MOD_SYNC_DEFAULT_TEXT_W,
                    linesAlignment = Ui.TextAlignment.Center,
                    text = "",
                    visible = Ui.bind():call(function(it, _) return it.text ~= nil and it.text ~= "" end)
                },

                Ui.ScrollableArea
                {
                    id = "modListArea",
                    w = MOD_SYNC_DEFAULT_LIST_W,
                    h = 240,
                    scrollbarOffset = -MOD_SYNC_SCROLLBAR_W,
                    scrollBar =
                    {
                        bgView =
                        {
                            w = MOD_SYNC_SCROLLBAR_W,
                            h = 240,
                            color = { 1, 1, 1, 0.15 },
                            cornerRadius = 4,
                            draw = drawModSyncScrollbarTrack
                        },

                        thumbView =
                        {
                            w = MOD_SYNC_SCROLLBAR_W,
                            h = 100,
                            color = { 1, 1, 1, 1 },
                            draw = drawModSyncScrollbarThumb
                        }
                    },

                    Ui.VerticalLayout
                    {
                        id = "modList",
                        padding = 6
                    },

                    onPreDraw = function(self)
                        if not self.scrollBar.isShown then
                            return
                        end

                        local offset = (InputValue("up") - InputValue("down")) * 8
                        self.scrollBar:addOffset(offset, true)
                    end
                },

                Ui.HorizontalLayout
                {
                    padding = 15,

                    visible = Ui.bind():call(function() return LastInputDevice() ~= UI_DEVICE_GAMEPAD end),

                    Teardown.GenericButton
                    {
                        id = "cancelButton",

                        w = 230,
                        h = 38,
                        fontSize = 25,
                        text = "loc@UI_BUTTON_OK",
                        overflowHandling = Teardown.Button.TextOverflow.Truncate,

                        onPressed = function(self)
                            self.root:onCancel()
                            self.root:hide()
                        end
                    },
                },

                Ui.HorizontalLayout
                {
                    padding = 30,

                    visible = Ui.bind():call(function() return LastInputDevice() == UI_DEVICE_GAMEPAD end),

                    Teardown.GamePadHint
                    {
                        action = "menu_cancel",
                        icon = Ui.ActionIcons["menu:menu_cancel"],
                        text = "loc@UI_BUTTON_OK",

                        onAction = function(self)
                            self.root:onCancel()
                            self.root:hide()
                        end
                    }
                }
            }
        },

        animator =
        {
            playTime = 0.3,
            onAnimationUpdate = function(self, factor)
                local canvas = UiCanvasSize()
                self.parent.x = canvas.w / 2 - self.parent.w / 2
                self.parent.y = canvas.h / 2 - self.parent.h / 2

                if self.parent.blur then
                    UiBlur(factor)
                end

                UiColorFilter(1, 1, 1, factor)
                UiWindow(self.parent.w, self.parent.h, self.parent.clip)
                UiAlign("top left")
                UiTranslateToWindowTopLeft()
            end
        },

        setDetails = function(self, parsedDetails)
            self.modList:clear()

            local sectionCount = 0
            local itemCount = 0
            local listHeight = 0
            local listWidth = MOD_SYNC_DEFAULT_LIST_CONTENT_W

            if #parsedDetails.missingDlcs > 0 then
                local missingDlcs = getMissingDlcTiles(parsedDetails.missingDlcs)

                self.warningNote.text = (#missingDlcs == 1) and GetTranslatedStringByKey("UI_MOD_SYNC_MISSING_EXPANSION") or GetTranslatedStringByKey("UI_MOD_SYNC_MISSING_EXPANSIONS")
                self.warningDetails.text = (#missingDlcs == 1)
                    and GetTranslatedStringByKey("UI_MOD_SYNC_MISSING_EXPANSION_DESC")
                    or GetTranslatedStringByKey("UI_MOD_SYNC_MISSING_EXPANSIONS_DESC,"..#missingDlcs)

                itemCount = #missingDlcs
                local listContentWidth = itemCount > 1 and MOD_SYNC_MISSING_DLC_GRID_LIST_W or MOD_SYNC_DEFAULT_LIST_CONTENT_W
                local rowCount = math.ceil(itemCount / MOD_SYNC_MISSING_DLC_COLUMNS)
                local contentHeight = rowCount * (MOD_SYNC_MISSING_DLC_TILE_H + MOD_SYNC_MISSING_DLC_ROW_GAP) - MOD_SYNC_MISSING_DLC_ROW_GAP
                local visibleHeight = MOD_SYNC_MISSING_DLC_VISIBLE_ROWS * (MOD_SYNC_MISSING_DLC_TILE_H + MOD_SYNC_MISSING_DLC_ROW_GAP) - MOD_SYNC_MISSING_DLC_ROW_GAP
                listHeight = math.min(visibleHeight, contentHeight)
                listWidth = listContentWidth + ((contentHeight > listHeight) and MOD_SYNC_SCROLLBAR_W or 0)
                appendMissingDlcTiles(self.modList, missingDlcs, listContentWidth)
            else
                self.warningNote.text = "loc@UI_TEXT_ERROR_MOD_SYNC"
                self.warningDetails.text = ""

                itemCount = #parsedDetails.missingMods + #parsedDetails.badHashes

                if #parsedDetails.missingMods > 0 then
                    sectionCount = sectionCount + 1
                end
                if #parsedDetails.badHashes > 0 then
                    sectionCount = sectionCount + 1
                end

                appendModSyncSection(self.modList, GetTranslatedStringByKey("UI_MOD_SYNC_MISSING_MODS"), parsedDetails.missingMods)
                appendModSyncSection(self.modList, GetTranslatedStringByKey("UI_MOD_SYNC_BAD_MOD_HASHES"), parsedDetails.badHashes)

                local contentHeight = itemCount * 48 + sectionCount * 34
                listHeight = math.min(300, math.max(64, contentHeight))
                listWidth = MOD_SYNC_DEFAULT_LIST_CONTENT_W + ((contentHeight > listHeight) and MOD_SYNC_SCROLLBAR_W or 0)
            end

            self.contentFrame.w = listWidth + MOD_SYNC_DIALOG_LIST_PADDING_W
            self.warningDetails.wrapWidth = self.contentFrame.w - MOD_SYNC_DIALOG_TEXT_PADDING_W
            self.modListArea.w = listWidth
            self.modListArea.visible = itemCount > 0
            self.modListArea.h = listHeight > 0 and listHeight or math.min(300, math.max(64, itemCount * 48 + sectionCount * 34))
            self.modListArea.scrollBar:reset()
        end,

        onCancel = function(self) end
    }

    return dialog:new(obj)
end

ModSyncErrorDialog = Teardown.ModSyncErrorDialog
{
    allowHide = false,
}

local function trimModSyncField(str)
    return (str or ""):gsub("^%s*(.-)%s*$", "%1")
end

local function getLocalModSyncName(modId, fallbackName)
    if modId and modId ~= "" then
        local localName = GetString("mods.available." .. modId .. ".name")
        if localName and localName ~= "" then
            return localName
        end
    end

    if fallbackName and fallbackName ~= "" then
        return fallbackName
    end

    return modId
end

local function parseModSyncDetails(details)
    local result =
    {
        missingDlcs = {},
        missingMods = {},
        badHashes = {},
        idNames = {},
    }

    if not details or details == "" then
        return result
    end

    for line in string.gmatch(details, "[^\r\n]+") do
        local kind, name, modId = string.match(line, "^([mh]):([^:]*):(.*)$")
        if kind and name and modId then
            name = trimModSyncField(name)
            modId = trimModSyncField(modId)

            if modId == "" then
                modId = name
            end
            if name == "" then
                name = modId
            end

            name = getLocalModSyncName(modId, name)

            local item = { name = name, id = modId }
            table.insert(result.idNames, { id = modId, name = name })

            if kind == "m" then
                if string.sub(modId, 1, 4) == "dlc-" then
                    table.insert(result.missingDlcs, item)
                else
                    table.insert(result.missingMods, item)
                end
            elseif kind == "h" then
                table.insert(result.badHashes, item)
            end
        end
    end

    return result
end


function showError(note, details, onCancel)
    ErrorDialog.warningNote.text = note
    ErrorDialog.warningDetails.text = details
    ErrorDialog.allowHide = false
    ErrorDialog:show()
    ErrorDialog.onCancel = function ()
        if onCancel then
            onCancel()
        end
    end
    SetString("game.ui.error.text", "")
end

function showModSyncError(details, onCancel)
    ModSyncErrorDialog:setDetails(parseModSyncDetails(details))
    ModSyncErrorDialog.allowHide = false
    ModSyncErrorDialog:show()
    ModSyncErrorDialog.onCancel = function ()
        if onCancel then
            onCancel()
        end
    end
    SetString("game.ui.error.text", "")
end

function OnCloseMatchmakingError()
    SetInt("game.ui.error.matchmaking", NetSessionMatchmakingError.NONE)
end

function showMatchMakingError(error)
    SetInt("game.ui.error.matchmaking", error)
end

function OnCloseNetError()
	UiSound("ui/common/click.ogg")
    local gameState = GetString("game.state")
    if gameState ~= "MENU" then
        Menu()
    end
end

local function checkEvents()
    local eventCount = GetEventCount(NetSessionEventType.MEMBER_REMOVED)
    if eventCount > 0 then
        local memberName, reason, details = GetEvent(NetSessionEventType.MEMBER_REMOVED, 1)
        local localPlayerWasRemoved = #NetSessionGetCurrent().members == 0
        if memberName and localPlayerWasRemoved then
            if reason == NetSessionPlayerRemoveReason.KICKED then
                showError("loc@UI_TEXT_ERROR_CONNECTION_LOST", "loc@UI_TEXT_REMOVE_REASON_KICKED", OnCloseNetError)
            elseif reason == NetSessionPlayerRemoveReason.BAD_CONNECTION then
                showError("loc@UI_TEXT_ERROR_CONNECTION_LOST", "loc@UI_TEXT_REMOVE_REASON_BAD_CONNECTION", OnCloseNetError)
            elseif reason == NetSessionPlayerRemoveReason.VERSION_MISMATCH then
                showError("loc@UI_TEXT_ERROR_CONNECTION_REJECTED", "loc@UI_TEXT_REMOVE_REASON_VERSION_MISMATCH", OnCloseNetError)
            elseif reason == NetSessionPlayerRemoveReason.MOD_MISMATCH then
                showModSyncError(details, OnCloseNetError)
            end
        end
    end

    local sessionEnded = GetEvent(NetSessionEventType.NET_SESSION_ENDED, 1)
    if sessionEnded then
        showError("loc@UI_TEXT_ERROR_CONNECTION_LOST", "loc@UI_TEXT_REMOVE_REASON_HOST_ENDED", OnCloseNetError)
    end
end


function init()
end


function tick()
    if (IsRunningOnXbox() or IsRunningOnPlaystation()) and not controllerDisconnectedShow and LastInputDevice() == UI_DEVICE_GAMEPAD and not HasInputController() then
        controllerDisconnectedShow = true
        controllerDisconnectedWasPaused = GetBool("game.paused")
        SetValue("controllerDisconnectedAlpha", 1, "easeout", 0.25)
        SetPaused(true)
    end
    if controllerDisconnectedShow then
        if not controllerDisconnectedWasPaused then
            SetBool("hud.disablepausemenu", true)
        end
        SetBool("game.disablepause", true)
        SetBool("game.disablemap", true)
    end
end


function draw()
    drawControllerDisconnected()
    checkEvents()

    local matchmakingError = GetInt("game.ui.error.matchmaking")
    local errorDialogVisible = ErrorDialog.visible or ModSyncErrorDialog.visible
    if matchmakingError ~= NetSessionMatchmakingError.NONE and not errorDialogVisible then
        if matchmakingError == NetSessionMatchmakingError.NO_SUCH_SESSION then
            showError("loc@UI_TEXT_ERROR_CONNECTION_REJECTED", "loc@UI_TEXT_MATCHMAKING_ERROR_NO_SUCH_SESSION", OnCloseMatchmakingError)
        elseif matchmakingError == NetSessionMatchmakingError.SESSION_FULL then
            showError("loc@UI_TEXT_ERROR_CONNECTION_REJECTED", "loc@UI_TEXT_MATCHMAKING_ERROR_SESSION_FULL", OnCloseMatchmakingError)
        elseif matchmakingError == NetSessionMatchmakingError.JIP_DISABLED then
            showError("loc@UI_TEXT_ERROR_CONNECTION_REJECTED", "loc@UI_TEXT_MATCHMAKING_ERROR_JIP_DISABLED", OnCloseMatchmakingError)
        elseif matchmakingError == NetSessionMatchmakingError.UNKNOWN then
            showError("loc@UI_TEXT_ERROR_CONNECTION_REJECTED", "loc@UI_TEXT_MATCHMAKING_ERROR_UNKNOWN", OnCloseMatchmakingError)
        else
            SetInt("game.ui.error.matchmaking", NetSessionMatchmakingError.NONE)
        end
    end

    local errorText = GetString("game.ui.error.text")
    if errorText ~= "" and not errorDialogVisible then
        showError(errorText)
    end
end


function drawControllerDisconnected()
    if controllerDisconnectedAlpha == 0 then
        return
    end
    UiMute(controllerDisconnectedAlpha)
    UiSetCursorState(UI_CURSOR_HIDE_AND_LOCK)
    UiWindow(UiWidth(), UiHeight())
    UiModalBegin(true)
        UiBlur(controllerDisconnectedAlpha)
        UiTranslate(UiCenter(), UiMiddle())
        local rectY = 296
        UiPush()
            UiColorFilter(1, 1, 1, controllerDisconnectedAlpha)
            UiTranslate(0, -0.5 * rectY)
            UiAlign("center")
            local refSize = 54
            local indicationIcon = "ui/common/indication_162x162.png"
            local w,_ = UiGetImageSize(indicationIcon)
            local scale = refSize / w
            UiTranslate(0,38)
            UiPush()
                UiScale(scale,scale)
                UiImage(indicationIcon)
            UiPop()

            local lineSpacing = 30*0.655
            UiTranslate(0, refSize + 50 + 0.5*lineSpacing)
            UiFont("regular.ttf", 30)
            UiTextLineSpacing(lineSpacing)
            UiWordWrap(1000)
            UiTextAlignment("center")
            local _,sy = UiText(controllerDisconnectedMessage)

            UiTranslate(0, sy + 50 + 0.5*lineSpacing)
            UiButtonImageBox("common/box-outline-6.png", 6, 6, 1, 1, 0.5)
            UiTextAlignment("left")
            UiColor(1, 1, 0.5)

            UiNavGroupBegin()
            if UiTextButton("loc@UI_BUTTON_OK", 200, 38) or InputPressed("menu_accept") then
                controllerDisconnectedShow = false
                SetValue("controllerDisconnectedAlpha", 0, "easein", 0.25)
                if not controllerDisconnectedWasPaused then
                    SetPaused(false)
                end
            end
            UiNavGroupEnd()
        UiPop()
    UiModalEnd()
end
