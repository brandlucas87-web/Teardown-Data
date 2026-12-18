
#include "script/include/common.lua"
#include "script/include/player.lua"
#include "script/mp/lib/ui.lua"
#include "ui/ui_helpers.lua"

local PAGE_W = 1920
local PAGE_H = 1080
local PAGE_PADDING_X = 76
local PAGE_PADDING_Y = 86
local HEADER_HEIGHT = 80
local BODY_TOP = HEADER_HEIGHT + 24
local BODY_W = PAGE_W - PAGE_PADDING_X * 2
local IMAGE_W = 560
local IMAGE_H = 340
local CONTENT_GAP = 40
local CONTENT_X_PAD = 40
local IMAGE_X = BODY_W - IMAGE_W - CONTENT_X_PAD
local TEXT_W = IMAGE_X - CONTENT_X_PAD - CONTENT_GAP
local BLOCK_GAP = 18
local BUTTON_W = 180
local BUTTON_H = 44
local ANIM_TIME = 0.28
local PANEL_RADIUS = 14
local FOOTER_BAR_H = 160
local TERMINAL_BG_IMAGE = "MOD/gfx/terminal_bg.jpg"

local pages = {
    {
        title = "loc@MRALLY_INFO_TITLE",
        image = "MOD/script/image/rallyinfo.png",
        blocks = {
            {
                heading = "loc@MRALLY_INFO_GENERAL",
                lines = {
                    "loc@MRALLY_INFO_GENERAL_LINE_1",
                    "loc@MRALLY_INFO_GENERAL_LINE_2",
                    "loc@MRALLY_INFO_GENERAL_LINE_3",
                }
            }
        }
    },
    {
        title = "loc@MRALLY_INFO_SCORING_MODES",
        image = "MOD/script/image/scoringmodes.png",
        blocks = {
            {
                heading = "loc@MRALLY_MODE_TEAM",
                lines = {
                    "loc@MRALLY_MODE_TEAM_LINE_1",
                    "loc@MRALLY_MODE_TEAM_LINE_2",
                }
            },
            {
                heading = "loc@MRALLY_MODE_DESIGNATED_DRIVER",
                lines = {
                    "loc@MRALLY_MODE_DRIVER_LINE_1",
                    "loc@MRALLY_MODE_DRIVER_LINE_2",
                    "loc@MRALLY_MODE_DRIVER_LINE_3"
                }
            },
            {
                heading = "loc@MRALLY_MODE_WEAKEST_LINK",
                lines = {
                    "loc@MRALLY_MODE_WEAKEST_LINE_1",
                    "loc@MRALLY_MODE_WEAKEST_LINE_2",
                    "loc@MRALLY_MODE_WEAKEST_LINE_3"
                }
            },
            {
                heading = "loc@MRALLY_MODE_SOLO",
                lines = {
                    "loc@MRALLY_MODE_SOLO_LINE_1",
                    "loc@MRALLY_MODE_SOLO_LINE_2",
                }
            }
        }
    },
    {
        title = "loc@MRALLY_INFO_TOURNAMENTS",
        image = "MOD/script/image/tournament.png",
        blocks = {
            {
                heading = "loc@MRALLY_INFO_FORMAT",
                lines = {
                    "loc@MRALLY_INFO_TOURNAMENT_LINE_1",
                    "loc@MRALLY_INFO_TOURNAMENT_LINE_2"
                }
            },
            {
                heading = "loc@MRALLY_INFO_POINTS",
                lines = {
                    "loc@MRALLY_INFO_POINTS_LINE_1",
                    "loc@MRALLY_INFO_POINTS_LINE_2",
                    "loc@MRALLY_INFO_POINTS_LINE_3",
                }
            }
        }
    },
    {
        title = "loc@MRALLY_INFO_POWERUPS",
        image = "MOD/script/image/powerups.png",
        blocks = {
            {
                heading = "loc@MRALLY_INFO_POWERUPS_HOW",
                lines = {
                    "loc@MRALLY_INFO_POWERUPS_LINE_1",
                    "loc@MRALLY_INFO_POWERUPS_LINE_2",
                    "loc@MRALLY_INFO_POWERUPS_LINE_3",
                    "loc@MRALLY_INFO_POWERUPS_LINE_4"
                }
            },
            {
                heading = "loc@MRALLY_INFO_USE",
                lines = {
                    "loc@MRALLY_INFO_USE_LINE_1",
                }
            }
        }
    },
    {
        title = "loc@MRALLY_INFO_TOOL_SPAWNS",
        image = "MOD/script/image/toolspawns.png",
        blocks = {
            {
                heading = "loc@MRALLY_INFO_TOOL_SPAWN_HOW",
                lines = {
                    "loc@MRALLY_INFO_TOOL_SPAWN_DESC"
                }
            }
        }
    }
}

function init()
    infoPage = 1
    infoPrevPage = 1
    infoSlideDir = 1
    infoTransition = 1
    infoPageCount = #pages

    infoPanelPulse = 0
    SetValue("infoPanelPulse", 1, "easein", 0.5)
end

local function drawPageBlock(heading, lines)
    UiFont(FONT_BOLD, 36)
    UiColor(COLOR_WHITE)
    -- Cursor advancement is replayed on clients using their own translation.
    -- Keep every block in the same flow so wrapped text also moves later headings.
    UiText(heading, true)
    UiTranslate(0, 10)

    UiFont("regular.ttf", 36)
    UiColor(0.92, 0.94, 1.0, 1)
    for i = 1, #lines do
        UiText(lines[i], true)
    end
    UiTranslate(0, BLOCK_GAP)
end

local function drawPageBody(pageIndex)
    local page = pages[pageIndex]
    if page == nil then
        return
    end

    UiPush()
        UiTranslate(0, HEADER_HEIGHT/2)
        UiFont(FONT_BOLD, 92)
        UiColor(COLOR_WHITE)
        UiText(page.title)

        UiPush()
            UiTranslate(0, HEADER_HEIGHT)
            UiColor(0.78, 0.8, 0.84, 0.55)
            UiImageBox("ui/common/box-solid-10.png", BODY_W, 3, 1, 1)
        UiPop()

        UiPush()
            local imageY = HEADER_HEIGHT + 20
            UiTranslate(IMAGE_X, imageY)

            UiColor(0.1, 0.1, 0.1, 0.1)
            UiImageBox("ui/common/box-solid-10.png", IMAGE_W, IMAGE_H, 10, 10)

            UiTranslate(10, 10)
            UiColor(COLOR_WHITE)
            if page.image and UiHasImage(page.image) then
                UiImageBox("ui/common/box-solid-10.png", IMAGE_W - 20, IMAGE_H - 20, 8, 8)
                UiFillImage(page.image)
                UiRoundedRect(IMAGE_W - 20, IMAGE_H - 20, 8)
            else
                UiColor(0.75, 0.8, 0.9, 0.85)
                UiFont("regular.ttf", 28)
                UiText("loc@MRALLY_IMAGE_MISSING")
            end
        UiPop()

        UiTranslate(CONTENT_X_PAD, BODY_TOP)
        UiWordWrap(TEXT_W)
        -- Advance by a full line instead of each sentence's glyph bounds.
        -- Use the same spacing for automatic wraps and separate text elements.
        UiTextUniformHeight(true)
        UiTextLineSpacing(-2)
        for i = 1, #page.blocks do
            drawPageBlock(page.blocks[i].heading, page.blocks[i].lines)
        end
        UiWordWrap(0)
    UiPop()
end

local function goPage(delta)
    if infoTransition < 0.99 then
        return
    end

    local nextPage = clamp(infoPage + delta, 1, infoPageCount)
    if nextPage == infoPage then
        return
    end

    infoPrevPage = infoPage
    infoPage = nextPage
    infoSlideDir = delta > 0 and 1 or -1

    infoTransition = 0
    SetValue("infoTransition", 1, "easeout", ANIM_TIME)
end

function tick()
    local screenPlayer = GetScreenPlayer(UiGetScreen())
    if not IsPlayerValid(screenPlayer) then
        return
    end

    if InputPressed("menu_cancel") then
        SetPlayerScreen(0, screenPlayer)
        return
    end

    -- Read shortcuts outside draw so the host's modal UI does not block them.
    if LastInputDevice(screenPlayer) == UI_DEVICE_GAMEPAD then
        if InputPressed("menu_right") then
            goPage(1)
        end
        if InputPressed("menu_left") then
            goPage(-1)
        end
    else
        if InputPressed("right") or InputPressed("d") then
            goPage(1)
        end
        if InputPressed("left") or InputPressed("a") then
            goPage(-1)
        end
    end
end

function draw()
    local screenPlayer = GetScreenPlayer(UiGetScreen())
    local isActiveScreenUser = IsPlayerValid(screenPlayer)
    local usingGamepad = isActiveScreenUser and LastInputDevice(screenPlayer) == UI_DEVICE_GAMEPAD

    UiAlign("left top")
    UiColor(COLOR_WHITE)

    local bgAlpha = 0.92 + 0.06 * math.sin(GetTime() * 1.8) * infoPanelPulse

    UiPush()
        UiIgnoreNavigation(usingGamepad)
        UiTranslate(UiCenter() - PAGE_W * 0.5, UiMiddle() - PAGE_H * 0.5)

        if UiHasImage(TERMINAL_BG_IMAGE) then
            UiColor(COLOR_WHITE[1], COLOR_WHITE[2], COLOR_WHITE[3], bgAlpha)
            UiFillImage(TERMINAL_BG_IMAGE)
            UiRoundedRect(PAGE_W, PAGE_H, PANEL_RADIUS)
        else
            UiColor(0.04, 0.06, 0.1, bgAlpha)
            UiImageBox("ui/common/box-solid-10.png", PAGE_W, PAGE_H, PANEL_RADIUS, PANEL_RADIUS)
        end

        UiPush()
            UiTranslate(0, 0)
            UiColor(0.08, 0.03, 0.03, 0.34)
            UiImageBox("ui/common/box-solid-10.png", PAGE_W, PAGE_H, PANEL_RADIUS, PANEL_RADIUS)
        UiPop()

        UiPush()
            UiTranslate(0, PAGE_H - FOOTER_BAR_H)
            UiColor(COLOR_BLACK_TRNSP)
            UiImageBox("ui/common/box-solid-10.png", PAGE_W, FOOTER_BAR_H, 8, 8)
        UiPop()

        UiPush()
            UiTranslate(PAGE_PADDING_X, PAGE_PADDING_Y)

            local outX = -infoSlideDir * infoTransition * PAGE_W
            local inX = infoSlideDir * (1 - infoTransition) * PAGE_W

            if infoTransition < 0.999 then
                UiPush()
                    UiTranslate(outX, 0)
                    drawPageBody(infoPrevPage)
                UiPop()
            end

            UiPush()
                UiTranslate(inX, 0)
                drawPageBody(infoPage)
            UiPop()
        UiPop()

        UiPush()
            UiTranslate(PAGE_PADDING_X, PAGE_H - 86)
            UiFont("regular.ttf", 24)
            UiColor(COLOR_WHITE)
            UiText(GetTranslatedStringByKey("MRALLY_PAGE,"..tostring(infoPage)..","..tostring(infoPageCount)))
        UiPop()

        UiPush()
            UiTranslate(PAGE_W - PAGE_PADDING_X, PAGE_PADDING_Y + HEADER_HEIGHT/2 + 36)
            UiAlign("right top")
            UiFont(FONT_BOLD, 35)
            UiColor(COLOR_WHITE[1], COLOR_WHITE[2], COLOR_WHITE[3], 0.98)
            local text_key = "loc@MRALLY_ESC_TO_CLOSE"
            if usingGamepad then
                text_key = "loc@MRALLY_CANCEL_TO_CLOSE"
            end
            UiText(text_key)
        UiPop()

        UiPush()
            UiTranslate(PAGE_W - PAGE_PADDING_X - BUTTON_W * 2 - 16, PAGE_H - 102)
            UiAlign("left top")
            local canFlip = infoTransition >= 0.9
            local backDisabled = (not isActiveScreenUser) or (not canFlip) or infoPage <= 1
            local nextDisabled = (not isActiveScreenUser) or (not canFlip) or infoPage >= infoPageCount

            local prevLabel = usingGamepad and "loc@MRALLY_INFO_PREV_BUTTON" or "loc@UI_BUTTON_PREV"
            local nextLabel = usingGamepad and "loc@MRALLY_INFO_NEXT_BUTTON" or "loc@UI_BUTTON_NEXT"
            if uiDrawSecondaryButton(prevLabel, BUTTON_W, backDisabled) then
                goPage(-1)
            end

            UiTranslate(BUTTON_W + 16, 0)
            if uiDrawSecondaryButton(nextLabel, BUTTON_W, nextDisabled) then
                goPage(1)
            end
        UiPop()
    UiPop()
end
