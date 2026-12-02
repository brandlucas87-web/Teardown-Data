#include "challenges_logic.lua"
#include "ui/ui_extensions.lua"
#include "ui/ui_helpers.lua"

function drawChallenges(scale)
	local open = true
	UiPush()
		UiModalBegin()

		local w = 1400
		local h = 460 + gChallengeLevelScale * 346
		if LastInputDevice() == UI_DEVICE_GAMEPAD then
			h = h + 30
		end

		-- override the behaviour of navigation handling for the list
		-- the list should scroll itself even if it's not in focus
		UiIgnoreNavigation()
		local inputBeh = ChallengesView.listState.inputBehaviour
		inputBeh.disabled = false
		inputBeh:update()
		inputBeh.disabled = true
		local prevIdx = ChallengesView.selectedIdx
        local newIdx = prevIdx
		if inputBeh.prevRequested then
			newIdx = clamp(prevIdx - 1, 1, #ChallengesView.listItems)	
		end

		if inputBeh.nextRequested then
			newIdx = clamp(prevIdx + 1, 1, #ChallengesView.listItems)
		end
		inputBeh:clearRequests()

        -- we can't loose focused element while using gamepad
		if LastInputDevice() == UI_DEVICE_GAMEPAD then
			if ChallengesView.selectedItem == nil then
				ChallengesView:selectItem(1)
			end
		end

		if prevIdx ~= newIdx then
			ChallengesView:selectItem(newIdx)
		end

		UiTranslate(UiCenter(), UiMiddle())
		UiScale(scale)
		UiColorFilter(1, 1, 1, scale)
		UiColor(0, 0, 0, 0.5)
		UiAlign("center middle")
		UiImageBox("common/box-solid-shadow-50.png", w, h, -50, -50)
		UiWindow(w, h)
		UiAlign("left top")
		UiColor(1,1,1)
		if InputPressed("menu_cancel") or (not UiIsMouseInRect(UiWidth(), UiHeight()) and InputPressed("lmb")) then
			open = false
		end

		UiPush()
			UiFont("bold.ttf", 37)
			UiColor(1,1,1)
			UiAlign("center")
			UiTranslate(UiCenter(), 60)
			UiText("loc@UI_TEXT_CHALLENGES")
		UiPop()
		
		UiPush()
			UiFont("regular.ttf", 27)
			UiTranslate(UiCenter(), 115)
			local margin = 20
			UiWordWrap(w - 2 * margin)
			UiColor(0.8, 0.8, 0.8)
			UiTextAlignment("center")
			UiAlign("center")
			UiText("loc@UI_TEXT_CHALLENGES_ARE")
		UiPop()
	
		UiPush()
			UiTranslate(30, 190)
			UiAlign("top left")
			ChallengesView.listState.scrollSpeed = 100
			UiPush()
				local offset = 98
				UiTranslate(offset/2, 0)
				ChallengesView.mouseOver = UiIsMouseInRect(1340-offset, 200)
			UiPop()
			UiListHorizontalWithButtons(1340, 200, ChallengesView.listItems, ChallengesView.listState)
		UiPop()

		if LastInputDevice() == UI_DEVICE_GAMEPAD then
			UiPush()
				UiAlign("middle left")
				UiTranslate(UiCenter(), UiHeight() - 25)
				UiColor(1, 1, 1, 1)

				UiDrawHintsCentered({
					{ico="[[menu:menu_cancel;iconsize=42,42]]", txt="loc@UI_BUTTON_EXIT"}
				})
			UiPop()
		end
		
		UiTranslate(23, 465)
		if gChallengeLevelScale > 0 then
			UiPush()
				UiScale(1, gChallengeLevelScale)
				UiColor(1,1,1)
				UiPush()
					UiPush()
						UiTranslate(0, 15)
						UiAlign("left middle")
						UiFont("regular.ttf", 37)
						UiText("loc@UI_TEXT_CHALLENGE")
					UiPop()
					UiTranslate(0, 40)
					UiWindow(440, 278)
					UiColor(1,1,1,0.05)
					UiImageBox("common/box-solid-6.png", UiWidth(), UiHeight(), 6, 6)
					UiTranslate(10, 28)
					UiFont("regular.ttf", 22)
					UiColor(1,1,1)

					local list = getChallengesForLevel(ChallengesView.selectedItem.level)
					UiAlign("left")
					if #list == 0 then
						UiColor(1, 1, 1, 0.5)
						UiTranslate(430, 80)
						UiText("loc@UI_TEXT_COMING_SOON")
					end

					local listItemH = 50
					local listItemW = 416
					UiTranslate(12, 0)

					for i=1, #list do
						local id = list[i]
						local mouseOver = false
						local unlocked = ChallengesView.canPlayChallenge(id)

						UiPush()
							UiTranslate(-10, -18)
							UiColor(0,0,0,0)
							if ChallengesView.selectedChallengeType == id or UiIsMouseInRect(UiWidth(), listItemH) then
								mouseOver = true
								UiPush()
									UiColor(1, 1, 1, 1)
									UiImageBox("common/rect_c#d9d9d9_o1.00_cr8.png", listItemW, listItemH, 9, 9)
								UiPop()

								if InputPressed("menu_down") then
									local startIdx = i
									while(startIdx < #list)
									do
										local t = list[startIdx + 1]
										if ChallengesView.canPlayChallenge(t) then
											ChallengesView.selectedChallengeType = t
											break
										else
											startIdx = startIdx + 1
										end
									end
									InputClear()
								end

								if InputPressed("menu_up") then
									local startIdx = i
									while(startIdx > 1)
									do
										local t = list[startIdx - 1]
										if ChallengesView.canPlayChallenge(t) then
											ChallengesView.selectedChallengeType = t
											break
										else
											startIdx = startIdx - 1
										end
									end
									InputClear()
								end 
							end

							if unlocked and mouseOver and ChallengesView.selectedChallengeType ~= id then
								if InputPressed("lmb") or InputPressed("menu_accept") then
									InputClear()
									UiSound("terminal/message-select.ogg")
									ChallengesView.selectedChallengeType = id
								end
							end
						UiPop()
						UiPush()
							if not unlocked then
								UiColor(1,1,1,0.5)
								UiPush()
									UiTranslate(377, 7)
									UiAlign("center middle")
									UiColor(0.53, 0.53, 0.53, 0.8)
									UiImageBox("menu/lock-small.png", 30, 30, 0, 0)
								UiPop()
							else
								local stars = getChallengeStars(id)
								if stars > 0 then
									UiPush()
										if mouseOver then
											UiColor(1, 1, 0.6, 1)
										end
										UiTranslate(380, 7)
										UiAlign("center middle")
										for i = 1, stars do
											UiImageBox("menu/new_star.png", 22, 22, 0, 0)
											UiTranslate(-30, 0)
										end
									UiPop()
								end
							end
							UiPush()
								UiTranslate(0, 7)
								if mouseOver and unlocked then
									UiColor(1, 1, 0.6, 1)
								end
								UiAlign("middle")
								UiFont("bold.ttf", 27)
								UiText(gChallenges[id].title, true)
							UiPop()
						UiPop()
						UiTranslate(0, listItemH + 10)
					end
				UiPop()
				UiPush()
					UiTranslate(472, 0)
					if ChallengesView.selectedChallengeType ~= "" then
						UiPush()
							local padding = 20
							local title = GetTranslatedStringByKey(gChallenges[ChallengesView.selectedChallengeType].title)
							local txtW = GetTextSizeWithFont(title, "regular.ttf", 37)
							UiPush()
								UiTranslate(0, 15)
								UiAlign("left middle")
								UiTextWithFont(title, "regular.ttf", 37)
							UiPop()
							UiTranslate(txtW + padding, 3)
							local stars = getChallengeStars(ChallengesView.selectedChallengeType)
							for i=1,stars do
								UiColor(1, 1, 0.5, 1)
								UiImageBox("menu/new_star.png", 22, 22, 0, 0)
								UiTranslate(30, 0)
							end
							for i=stars + 1, 5 do
								UiImageBox("menu/new_empty_star.png", 22, 22, 0, 0)
								UiTranslate(30, 0)
							end
						UiPop()
					end

					UiTranslate(0, 40)
					UiWindow(883, 278)
					UiColor(1,1,1,0.05)
					UiImageBox("common/box-solid-6.png", UiWidth(), UiHeight(), 6, 6)
					UiColor(1,1,1)

					if ChallengesView.selectedChallengeType ~= "" then
						UiPush()
							UiTranslate(10, 10)
							UiWordWrap(UiWidth() - 20)

							local challengeDesc = GetTranslatedStringByKey(gChallenges[ChallengesView.selectedChallengeType].desc)
							local _, descH = GetTextSizeWithFont(challengeDesc, "regular.ttf", 27)
							local padding = 30

							UiTextWithFont(challengeDesc, "regular.ttf", 27)
							UiTranslate(0, descH + padding)

							local challengeType = getChallengeType(ChallengesView.selectedChallengeType)
							local timeleft = getChallengeTimeleft(ChallengesView.selectedChallengeType)
							local scoreDetailsString = getScoreDescription(getChallengeScore(ChallengesView.selectedChallengeType), challengeType, timeleft)
							if scoreDetailsString ~= "" then
								UiTextWithFont(scoreDetailsString, "regular.ttf", 27)
							end
						UiPop()
						
						
						UiPush()
							UiTranslate(UiWidth() / 2, UiHeight()-40)
							UiColor(0.96, 0.96, 0.96)
							UiAlign("center middle")

							if LastInputDevice() == UI_DEVICE_GAMEPAD then
								UiImageBox("common/box-outline-6.png", 248, 48, 6, 6)

								local ico = "[[menu:menu_accept;iconsize=42,42]]"
								local icoWidth = GetTextSizeWithFont(ico, "regular.ttf", 40)

								local txt = GetTranslatedStringByKey("UI_BUTTON_PLAY")
								local txtWidth = GetTextSizeWithFont(txt, "regular.ttf", 37)

								UiAlign("middle left")

								UiTranslate(-(icoWidth + txtWidth) / 2, 0)
								UiPush()
									UiColor(1, 1, 1, 1)
									UiTextWithFont(ico, "regular.ttf", 35)
								UiPop()

								UiTranslate(icoWidth, 0)
								UiTextWithFont(txt, "regular.ttf", 35)

								if InputPressed("menu_accept") and isChallengeUnlocked(ChallengesView.selectedChallengeType) then
									local challenge = gChallenges[ChallengesView.selectedChallengeType]
									saveAndStartLevel(ChallengesView.selectedChallengeType, challenge.title, "", challenge.file, challenge.layers)
								end
							else
								UiFont("regular.ttf", 35)
								UiButtonImageBox("common/box-outline-6.png", 6, 6, 0.96, 0.96, 0.96)
								UiButtonHoverColor(1, 1, 0.5, 1)	
								local btnText = GetTranslatedStringByKey("UI_BUTTON_PLAY")
								if UiTextButton(btnText, 248, 48) then
									if isChallengeUnlocked(ChallengesView.selectedChallengeType) then
										local challenge = gChallenges[ChallengesView.selectedChallengeType]
										saveAndStartLevel(ChallengesView.selectedChallengeType, challenge.title, "",  challenge.file, challenge.layers)
									end	
								end
							end
						UiPop()	
					end
				UiPop()
			UiPop()
		end
		UiModalEnd()
	UiPop()
	return open
end