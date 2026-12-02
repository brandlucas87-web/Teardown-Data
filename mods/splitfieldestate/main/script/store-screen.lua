
#include "script/include/common.lua"
#include "script/include/player.lua"
#include "../../mplib/ui.lua"

toolsStringDefenders = GetStringParam("tools","plank:20:5 wire:20:5 gun:20:10 shotgun:14:15 rifle:12:15") --format: tool:ammo:cost
toolsStringThiefs = GetStringParam("tools","plank:20:5 steroid:5:5 bomb:3:10 explosive:3:10 rocket:5:80")

round = 0
active = true
lmbWasDown = false

function init()
    playerCash = {}
    playerTeamList = {}
    loadoutDefenders = {}
    loadoutThiefs = {}

    local toolSelection = splitString(toolsStringDefenders," ")
	for i = 1, #toolSelection do
		local toolInfo = splitString(toolSelection[i],":") --first section before : is [1] and ammo count is in [2]
        loadoutDefenders[i] = {}
        loadoutDefenders[i].tool = toolInfo[1] --tool name
        loadoutDefenders[i].enabled = tonumber(toolInfo[2]) > 0 --tool is disabled if there's no ammo for it
        loadoutDefenders[i].ammo = toolInfo[2] --tool ammo
        loadoutDefenders[i].price = tonumber(toolInfo[3]) --tool price
	end
	--Thiefs
	--get the toolsString and seperate it into variables.
	local toolSelection = splitString(toolsStringThiefs," ")
	for i = 1, #toolSelection do
		local toolInfo = splitString(toolSelection[i],":") --first section before : is [1] and ammo count is in [2]
        loadoutThiefs[i] = {}
        loadoutThiefs[i].tool = toolInfo[1] --tool name
        loadoutThiefs[i].enabled = tonumber(toolInfo[2]) > 0 --tool is disabled if there's no ammo for it
        loadoutThiefs[i].ammo = toolInfo[2] --tool ammo
        loadoutThiefs[i].price = tonumber(toolInfo[3]) --tool price
	end
end

function tick()	
    local c = GetEventCount("cashupdated")
	for i=1,c do
		playerCash = GetEvent("cashupdated", i)
	end

    c = GetEventCount("teamsupdated")
	for i=1,c do
		playerTeamList = GetEvent("teamsupdated", i)
	end

	c = GetEventCount("roundactive")
	for i=1,c do
		active, round = GetEvent("roundactive", i)
	end

	local player = GetScreenPlayer(UiGetScreen())
	if IsPlayerValid(player) and (not active or InputPressed("interact", player)) then
		SetPlayerScreen(0, GetScreenPlayer(UiGetScreen()))
	end
end

function purchaseTool(isDefenderStore, index, playerID)
	local toolList = isDefenderStore and loadoutDefenders or loadoutThiefs

	local toolName = toolList[index].tool
	local toolAmmo = toolList[index].ammo
	local toolPrice = toolList[index].price

	if playerCash[playerID] >= toolPrice then
		local newAmmo = GetToolAmmo(toolName, playerID) + toolAmmo 
		SetToolAmmo(toolName, newAmmo, playerID)
		SetToolEnabled(toolName, true, playerID)
		SetPlayerTool(toolName, playerID)
		PostEvent("updateplayercash", playerCash[playerID] - toolPrice, playerID)
		return
	end
end

function draw()
    local player = GetScreenPlayer(UiGetScreen())	
	local playerTeam = playerTeamList[player]

    if not playerTeam or not IsPlayerValid(player) then

		-- background
		UiRect(UiWidth(), UiHeight())
		UiPush()
			UiAlign("center middle")
			UiTranslate(UiWidth()*0.5, UiHeight()*0.5)
			UiColor(1,1,1,1)
			UiImageBox("MOD/main/gfx/store-bg-neutral.png", UiWidth(), UiHeight())
		UiPop()

        UiPush()
            UiTranslate(UiCenter(), UiMiddle())
            UiAlign("center middle")
            UiFont("bold.ttf", FONT_SIZE_80)
            UiColor(1,1,1,1)
            UiTranslate(0, -100)
            UiText("ToolStore Login")
            UiTranslate(0, 90)

            UiFont("bold.ttf", FONT_SIZE_50)
            UiAlign("left middle")

            local inputFieldWidth = 300
            UiTranslate(-inputFieldWidth * 0.5, 0)

            UiText("usr:")
            UiTranslate(0, 50)
            UiRect(inputFieldWidth, 30)

            UiTranslate(0, 60)
            
            UiText("pwd:")
            UiTranslate(0, 50)
            UiRect(inputFieldWidth, 30)
            UiColor(0.53,0.53,0.53,1)
        UiPop()

        return
    end

	local playerOnOpponentSide = GetBool("mod.player"..player.."OnWrongSide")
	local toolList = loadoutThiefs
	local teamRole = "loc@TT_STORE_TITLE_THIEVES"
	local backGround = ((playerTeam + (playerOnOpponentSide and 1 or 0)) % 2) == 0 and "MOD/main/gfx/store-bg-yellow.png" or "MOD/main/gfx/store-bg-blue.png"

	local storeTeam = 1 + ((playerTeam + (playerOnOpponentSide and 1 or 0)) % 2)
	local defenderTeam = ((round + 1) % 2) + 1

	-- team 1 starts as thieves, team 2 as defenders. Rounds are indexed from 1.
	if storeTeam == defenderTeam then
		toolList = loadoutDefenders
		teamRole = "loc@TT_STORE_TITLE_DEFENDERS"
	end

	--UiMakeInteractive()

	-- layout
	local headerHeight = 34
	local entryHeight = 91
	local itemsHeight = (#toolList * entryHeight) + (#toolList-1) * 10
	local cashHeight = 22
	local closeHeight = 40

	local height = 20 + (headerHeight + 10 + itemsHeight) + 20 + cashHeight + 20 + closeHeight + 20
	local width = 344

	local margin = 20

	-- background
	UiRect(UiWidth(), UiHeight())
	UiPush()
		UiAlign("center middle")
		UiTranslate(UiWidth()*0.5, UiHeight()*0.5)
		UiColor(1,1,1,1)
		UiImageBox(backGround, UiWidth(), UiHeight())
	UiPop()

	UiPush()
		local paddingX = 100
		local paddingY = 200
		
		UiTranslate(0, paddingY)

		UiAlign("left bottom")
		UiFont(FONT_BOLD, FONT_SIZE_80)
		UiColor(COLOR_WHITE)
		UiTranslate(paddingX, 0)
		UiText(teamRole)
		
		UiPush()
			UiAlign("right bottom")
			UiTranslate(UiWidth() - paddingX * 2, 0)
			UiFont(FONT_BOLD, FONT_SIZE_40)
			UiText("loc@TT_STORE_FUNDS,"..playerCash[player])
		UiPop()
		
		UiTranslate(0, 20)

		UiAlign("left top")
		UiColor(0.5,0.5,0.5,1)
		UiRect(UiWidth() - paddingX * 2, 2)
	UiPop()

	UiTranslate(0, 400)

	local boxWidth = 300
	local boxHeight = 400
	local boxSpacing = 20

	local down = InputDown("lmb") or InputDown("menu_accept")
	local selected = not down and lmbWasDown
    lmbWasDown = down

	UiPush()
		local centerX = UiCenter() - (boxWidth * #toolList + boxSpacing * (#toolList - 1)) / 2
		UiTranslate(centerX, 0)

		UiPush()
			for i=1, #toolList do
				local tool = toolList[i]
				
				local canAfford = tool.price <= playerCash[player]
				local inFocus = UiIsMouseInRect(300, 400)

				if canAfford then
					if inFocus then
						UiColor(COLOR_YELLOW)
						UiRoundedRectOutline(boxWidth, boxHeight, 8, 4.0)
						UiColor(1,1,1,down and 0.3 or 0.15)
					else
						UiColor(1,1,1,0.1)
					end
				else
					UiColor(0,0,0,0.2)
				end

				UiRoundedRect(boxWidth, boxHeight, 8)

				UiPush()
					UiTranslate(0.5 * boxWidth, 20)

					if not canAfford then
						UiColor(COLOR_RED)
					elseif inFocus then
						UiColor(COLOR_YELLOW)
					else
						UiColor(COLOR_WHITE)
					end

					UiFont(FONT_BOLD, FONT_SIZE_30)
					UiAlign("center top")
					UiText("loc@"..GetString("game.tool."..tool.tool..".name"))
					
					UiTranslate(0, 40)
					
					UiFont(FONT_MEDIUM, FONT_SIZE_22)
					UiColor(0.67, 0.67, 0.67)
					UiText("loc@TT_STORE_AMOUNT,"..tool.ammo)
				UiPop()

				local imgwidth = 300
				local imgheight = 234
				local imagePath = "ui/terminal/tool/"..tool.tool..".png"
				if HasFile(imagePath) then
					UiPush()
						UiAlign("center middle")
						UiTranslate(0.5 * boxWidth, boxHeight * 0.5)
						UiColor(1,1,1, canAfford and 1 or 0.5)
						UiFillImage(imagePath)
						UiRoundedRect(imgwidth, imgheight, 2)
					UiPop()
				end

				UiPush()
					UiTranslate(0.5 * boxWidth, boxHeight - 20)
					UiAlign("center bottom")
					UiFont(FONT_BOLD, FONT_SIZE_30)
					
					UiColor(canAfford and COLOR_WHITE or COLOR_RED)
					UiText("loc@TT_STORE_PRICE,"..tool.price)
				UiPop()

				if selected and inFocus then
					if(canAfford) then
						UiSound("ui/terminal/upgrade.ogg")
						purchaseTool(toolList == loadoutDefenders, i, player)
					end
				end

				UiTranslate(boxWidth + boxSpacing, 0)
			end
		UiPop()
	UiPop()
	-- Close
	UiPush()
		UiButtonImageBox("ui/common/box-outline-fill-6.png", 6, 6, 1, 1, 1, 1)
		UiButtonHoverColor(1,1,0.5,1)

		UiColor(1,1,1,1)
		UiAlign("center top")
		UiTranslate(UiWidth() / 2, 500)

		local inFocus = UiIsMouseInRect(300, 60)

		UiFont("bold.ttf", FONT_SIZE_30)

		UiColor(0,0,0,0.2)
		UiRoundedRect(300, 60, 8)

		if inFocus then
			UiColor(COLOR_YELLOW)
		else
			UiColor(1,1,1,1)
		end

		UiRoundedRectOutline(300, 60, 8, 2.0)
		UiTranslate(0, 17)
		UiText("loc@UI_BUTTON_CLOSE")
		
		if selected and inFocus then
			UiSound("ui/common/click.ogg")
			SetPlayerScreen(0, GetScreenPlayer(UiGetScreen()))
		end
	UiPop()
end

