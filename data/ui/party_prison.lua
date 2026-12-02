#include "../game.lua"
#include "../game_types.lua"
#include "ui_extensions.lua"
#include "multiplayer_items.lua"
#include "components/buttons.lua"

PartyPrison = {}
PartyPrison = Ui.Frame
{
	id = "lobbyWindow",
	x = 0,
	y = 0,
	w = 1920,
	h = 1080,
	currentSession = nil,
	downloadingMods = {},
	downloadingModId = "",
	showDebugInfo = true,
	allowHide = false,
	partyPrisonVariant = 1,
	selectedUser = nil,
	showMods = false,
	prevInstalledModsCount = 0,

	onClose = function ()
		if PartyPrison.WarningDialog.visible then
			PartyPrison.WarningDialog:hide()
		end
	end,

	reset = function (self)
		self.w = UiWidth()
		self.h = UiHeight()
		self.downloadingMods = {}
		self.downloadingModId = ""
		self:findById("downloadingProgress").t = 0.0
	end,

	Ui.Frame
	{
		resizeToParent = true,

		Ui.VerticalLayout
		{
			vAlign = Ui.ContentLayout.Vertical.Middle,
			hAlign = Ui.ContentLayout.Horizontal.Center,
			alignment = Ui.ContentLayout.Horizontal.Center,
			padding = 10,


			Ui.Frame
			{
				visible = Ui.bind():call(function ()
					return PartyPrison.partyPrisonVariant == 4
				end),
				w = 1220,
				h = 648,
				margin = {top = 15},
				
				Ui.ImageBox
				{
					resizeToParent = true,
					path = "common/box-solid-10.png",
					border = { width = 9, height = 9 },
					color = { 0.1, 0.1, 0.1 },
				},

				Ui.HorizontalLayout
				{
					padding = 20,
					alignment = Ui.ContentLayout.Vertical.Top,
					margin =  {top = 10, left = 10},

					Ui.VerticalLayout
					{
						id = "partyElements",
						hAlign = Ui.ContentLayout.Horizontal.Center,
						alignment = Ui.ContentLayout.Horizontal.Center,
						padding = 10,

						Ui.VerticalList
						{
							id = "membersList",
							w = 315,
							h = 572,
							partyMembers = {},
							state = 
							{ 
								itemsPadding = 10,
								scrollbarOffset = -9,
								holdFocusOnListEnd = true,
								background = { w = 12, h = 580, color = {1, 1, 1, 0.3} }, 
								thumb = { w = 8, color = {1, 1, 1, 0.9} }
							},

							onPreDraw = function(self)
								for i = 1, #self.partyMembers, 1 do
									self.children[i].userInfo = PartyPrison.currentSession.members[i]
								end

								if not PartyPrison.currentSession then
									return
								end

								local partyMembers = PartyPrison.currentSession.members

								if #partyMembers == #self.partyMembers then
									return
								end

								self:clear()
								self.partyMembers = {}
								for i = 1, #partyMembers do
									self.partyMembers[i] = {}
									for key, value in pairs(partyMembers[i]) do
										self.partyMembers[i][key] = value
									end
								end

								for i=1, #self.partyMembers do
	                                local name = self.partyMembers[i].name
									local memberFrame = MP.PlayerFrameInPartyPrisonOption4({
											userName = (#name > 16) and (string.sub(name, 1, 16) .. "...") or name,
											userInfo = self.partyMembers[i],
											idx = i,
											isEmpty = false
										}, 
										self.partyMembers[i],
										function ()
											PartyPrison.selectedUser = self.partyMembers[i]
										end)
									self:append(memberFrame)
								end
							end,
						},

						Teardown.GenericButton
						{
							id = "endPartyBtn",
							w = 318,
							h = 38,
							text = "End party",
							fontSize = 24,
							margin = { top = 5 },
							hAlign = Ui.ContentLayout.Horizontal.Left,

							onPressed = function(self)
                                local dialog = PartyPrison.WarningDialog

                                if PartyPrison.currentSession.isOwner then
                                    dialog.warningNote.text = "Do you really want to end the session for all players?"
                                    dialog.warningDetails.text = ""
                                    dialog.warningIcon.visible = false
                                    dialog.cancelButton.text = "No, continue playing"
                                    dialog.acceptButton.text = "Yes, leave"
                                else
                                    dialog.warningNote.text = "Do you really want to leave the session?"
                                    dialog.warningDetails.text = ""
                                    dialog.warningIcon.visible = false
                                    dialog.cancelButton.text = "No, stay"
                                    dialog.acceptButton.text = "Yes, end session"
                                end

                                dialog.onAccept = function(self)
                                    dialog:hide()
                                    NetSessionLeave()
                                end

                                dialog:show()
							end,

							onPreDraw = function (self)
								if PartyPrison.currentSession and PartyPrison.currentSession.isOwner then
									self.text = "End session"
								else
									self.text = "Leave session"
								end
							end
						},
					},

					Ui.Frame
					{
						margin = {left = -15},
						
						Ui.VerticalLayout
						{
							Ui.Object:new
							{
								id = "mapImage",
								image = "menu/slideshow/mansion1.jpg",

								w = 875,
								h = 628,

								draw = function(self)
									local w, h = UiGetImageSize(self.image)
									local wA, hA = UiGetImageSize("menu/879x628-level-preview-alpha.png")
									local scale = 1 -- self.h / h * 0.845
									self.w = wA * scale

									UiPush()
										UiScale(scale)
										UiColor(1, 1, 1, 1)
										local _x0 = (w * 0.5 - wA) 
										local _x1 = (w * 0.5 + wA) 
										local _y0 = (h * 0.5 - hA) 
										local _y1 = (h * 0.5 + hA) 
										UiTranslate(2, 0)
										UiImageAlpha(self.image, "menu/879x628-level-preview-alpha.png", 300, 300, 875 + 300, 628 + 300, 0, 0, wA, hA)
									UiPop()
								end,
							}
						},

						Ui.VerticalLayout
						{
							margin = {top = 10, left = 10},
							padding = 8,

							Ui.HorizontalLayout
							{
								Ui.Text
								{
									font = { "bold.ttf", 22 },
									text = "Session name: ",
									color = {1, 1, 1, 0.8},
									uniformHeight = true,
								},

								Ui.Text
								{
									id = "sessionName",
									font = { "medium.ttf", 22 },
									text = "",
									color = {1, 1, 0.5},
									uniformHeight = true,
								},
							},

							Ui.HorizontalLayout
							{
								Ui.Text
								{
									font = { "bold.ttf", 22 },
									text = "Map name: ",
									color = {1, 1, 1, 0.8},
									uniformHeight = true,
								},

								Ui.Text
								{
									id = "mapName",
									font = { "medium.ttf", 22 },
									text = "-",
									color = {1, 1, 0.5},
									uniformHeight = true,
								}
							}
						}
					},

					Teardown.GenericButton
					{
						visible = Ui.bind():call(function () return not PartyPrison.showMods end),
						id = "showModsButton",
						w = 202,
						h = 38,
						margin = { top = 14, left = 645 },
						text = "Show mods",
						fontSize = 27,
	
						onPressed = function(self)
							PartyPrison.showMods = true
						end,
					},

					Ui.Frame
					{
						visible = Ui.bind():call(function () return PartyPrison.showMods end),
						margin = { top = -1, left = 538 },

						Ui.ImageBox
						{
							w = 320,
							h = 631,
							path = "common/box-solid-10.png",
							border = { width = 9, height = 9 },
							color = 0x100000099,
						},

						Ui.HorizontalLayout
						{
							margin = { top = 10 },

							Ui.Text
							{
								id = "modsListLabel",
								font = { "bold.ttf", 22 },
								text = "Mod list",
								uniformHeight = true,
								margin = {left = 10},
								color = 0xFFFFFFCC,
							},

							Ui.Text
							{
								id = "modsListBytesSize",
								font = { "regular.ttf", 22 },
								text = "",
								uniformHeight = true,
								margin = {left = 5},
								color = 0xFFFFFFCC,
							},
						},

						Ui.VerticalList
						{
							id = "modsList",
							margin = { top = 45, left = 20 },
							w = 280,
							h = 580,
						},

						Ui.Image
						{
							path = "ui/common/close.png",
							margin = { top = 10, left = 288 },

							onPressed = function (self)
								PartyPrison.showMods = false
							end,

							onPreDraw = function (self)
								if self.drawState.hovered then
									self.color = {0.8, 0.8, 0.8}
								else
									self.color = {1, 1, 1}
								end
							end
						},
					}
				},

				onPreDraw = function (self)
					local playerOptions = self:findById("playerOptions")
					if PartyPrison.selectedUser then
						playerOptions:show()
		
						local members = PartyPrison.currentSession.members
						local found = false
						for i = 1, #members do
							if members[i].id == PartyPrison.selectedUser.id then
								playerOptions.margin.top = 70 * (i - 1)
								found = true
								break
							end
						end
		
						if not found then
							PartyPrison.selectedUser = nil
						end
					else
						playerOptions:hide()
					end
				end,

				Ui.Frame
				{
					id = "playerOptions",
					margin = { left = 360 },
					animationTime = 0,
		
					onPreDraw = function (self)
						local playerOptionsButtons = self:findById("playerOptionsButtons")
						self.w = playerOptionsButtons.w + 40
						self.h = playerOptionsButtons.h + 40
		
						if self.animationTime < 1 then
							self.animationTime = self.animationTime + 0.1
							UiScale(self.animationTime)
						end
		
						if InputPressed("lmb") then
							if not UiIsMouseInRect(self.w, self.h) then
								PartyPrison.selectedUser = nil
							end
						end
		
						if InputPressed("menu_cancel") then
							PartyPrison.selectedUser = nil
						end
					end,
		
					show = function (self)
						self.visible = true
					end,
		
					hide = function (self)
						self.visible = false
						self.animationTime = 0
					end,
		
					Ui.ImageBox
					{
						resizeToParent = true,
		
						path = "common/box-solid-10.png",
						border = { width = 9, height = 9 },
						color = 0x100000099,
					},
		
					Ui.VerticalLayout
					{
						id = "playerOptionsButtons",
						hAlign = Ui.ContentLayout.Horizontal.Center,
						alignment = Ui.ContentLayout.Horizontal.Center,
						padding = 8,
						margin = {top = 20},
		
						onPreDraw = function (self)
							self:findById("kickButton").visible = PartyPrison.currentSession.isOwner
						end,
		
						Teardown.GenericButton
						{
							id = "kickButton",
							w = 202,
							h = 38,
							text = "Kick",
							fontSize = 27,
		
							onPressed = function(self)
								local dialog = PartyPrison.WarningDialog
								dialog.warningNote.text = "Do you really want to kick the " .. PartyPrison.selectedUser.name .. "?"
								dialog.warningDetails.text = ""
								dialog.warningIcon.visible = false
								dialog.cancelButton.text = "No"
								dialog.acceptButton.text = "Yes"
								dialog.onAccept = function(self)
									dialog:hide()
									NetSessionKickMember(PartyPrison.selectedUser.id)
								end

								dialog:show()
							end,
						},
		
						Teardown.GenericButton
						{
							id = "addToFriendsButton",
							w = 202,
							h = 38,
							text = "Add to friends",
							fontSize = 27,
		
							onPressed = function(self)
								DebugPrint("My friend " .. PartyPrison.selectedUser.name .. " :D")
							end,
						},
					},
				},
			},

			Ui.Frame
			{
				visible = Ui.bind():call(function ()
					return PartyPrison.partyPrisonVariant == 3
				end),
				vAlign = Ui.ContentLayout.Vertical.Middle,
				hAlign = Ui.ContentLayout.Horizontal.Center,
				alignment = Ui.ContentLayout.Horizontal.Center, 
				w = 950,
				h = 340,
				margin = {top = 300},

				Ui.VerticalLayout
				{
					vAlign = Ui.ContentLayout.Vertical.Middle,
					hAlign = Ui.ContentLayout.Horizontal.Center,
					alignment = Ui.ContentLayout.Horizontal.Center, 
					padding = 20,
					partyMembers = {},
					rows = {},
	
					onPreDraw = function (self)
						local membersPerRow = 4
						for i = 1, #PartyPrison.currentSession.members do
							local row = math.ceil(i / membersPerRow)
							local horizontalLayout = self:findById("row" .. tostring(row))
							local idx = i - (row - 1) * membersPerRow
							if horizontalLayout and horizontalLayout.children[idx] then
								horizontalLayout.children[idx].userInfo = PartyPrison.currentSession.members[i]
							end
						end

						if not PartyPrison.currentSession then
							return
						end
	
						local partyMembers = PartyPrison.currentSession.members
	
						if #partyMembers == #self.partyMembers then
							return
						end
	
						self:clear()
						
						for i = 1, math.ceil(#partyMembers / membersPerRow) do
							self:append(Ui.HorizontalLayout {
								id = "row" .. tostring(i),
								padding = 10,
							})
						end
						
						self.partyMembers = {}
						for i = 1, #partyMembers do
							self.partyMembers[i] = {}
							for key, value in pairs(partyMembers[i]) do
								self.partyMembers[i][key] = value
							end
						end
	
						for i = 1, #self.partyMembers do
							local username = self.partyMembers[i].name
							if #username > 16 then
								username = string.sub(username, 1, 16) .. "..."
							end
							local memberFrame = MP.PlayerFrameInPartyPrisonOption3(
								{},
								self.partyMembers[i])
							memberFrame.idx = i
	
							local row = math.ceil(i / membersPerRow)
							local horizontalLayout = self:findById("row" .. tostring(row))
							horizontalLayout:append(memberFrame)
						end
					end,
				},
			},

			Ui.Text
			{
				visible = Ui.bind():call(function ()
					return PartyPrison.partyPrisonVariant ~= 1
				end),
				id = "downloadingLabel",
				font = { "regular.ttf", 20 },
				text = "Downloading",
				margin = {top = 15},
				onPreDraw = function (self)
					if PartyPrison.partyPrisonVariant == 3 then
						self.margin.top = 240
					else
						self.margin.top = 15
					end
				end
			},

			Ui.Object:new
			{
				visible = Ui.bind():call(function ()
					return PartyPrison.partyPrisonVariant ~= 1
				end),
				id = "downloadingProgress",
				w = 1220,
				h = 24,
				t = 0.0,

				draw = function (self)
					UiPush()
						UiAlign("left top")
						UiColor(0.1, 0.1, 0.1)
						UiImageBox("ui/common/box-solid-10.png", self.w, self.h, 6, 6)
						if self.t > 0 then
							UiTranslate(2, 2)
							local w = (self.w - 4) * self.t
							if w < 12 then w = 12 end
							local h = self.h - 4
							UiColor(0.5, 0.9, 0.4, 1)
							UiImageBox("ui/common/box-solid-6.png", w, h, 6, 6)
						end
					UiPop()
				end
			}
		},

	},

	onPreDraw = function (self)
		if PartyPrison.leaveWarningWindow ~= nil then
			PartyPrison.leaveWarningWindow:update()
		end
		local partyPrisonVariant = 2
		self.partyPrisonVariant = partyPrisonVariant and math.clamp(partyPrisonVariant, 1, 4) or 1

		local modsList = self:findById("modsList")
		self.currentSession = NetSessionGetCurrent()

		local isAllSynced = true
		for i = 1, #self.currentSession.members do
			if self.currentSession.members[i].isModsLoaded then
				self.currentSession.members[i].syncProgress = 1.0
			else
				isAllSynced = false
			end
		end

		local totalModsBytesSize = 0
		if self.currentSession then
			modsList:clear()
			local mods = self.currentSession.mods
			local installedModsCount = 0

			for i = 1, #mods do
				local frame = Ui.Frame
					{
						w = 320,
						h = 30,
						Ui.Text
						{
							font = { "regular.ttf", 18 },
							text = mods[i].name == "" and mods[i].id or mods[i].name,
							color = 0xFFFFFFCC,
							uniformHeight = true,
						},
					}
				modsList:append(frame)

				totalModsBytesSize = totalModsBytesSize + mods[i].bytesSize
				mods[i].bytesPending = GetInt("mods.pending." .. mods[i].id .. ".bytesTotal")

				if mods[i].id == self.downloadingModId and (mods[i].state ~= NetSessionModState.DOWNLOADING or mods[i].bytesPending == 0) then
					self.downloadingModId = ""
				end

				if mods[i].state == NetSessionModState.DOWNLOADING then
					self.downloadingMods[mods[i].id] = mods[i]

					if self.downloadingModId == "" and mods[i].bytesPending > 0 then
						self.downloadingModId = mods[i].id
					end
				end

				if mods[i].state == NetSessionModState.INSTALLED and self.downloadingMods[mods[i].id] ~= nil then
					installedModsCount = installedModsCount + 1
				end
			end

			PartyPrison.prevInstalledModsCount = lerp(PartyPrison.prevInstalledModsCount, installedModsCount, 0.1)
			installedModsCount = math.floor(PartyPrison.prevInstalledModsCount + 0.5)

			local downloadingModsCount = 0
			for key, value in pairs(self.downloadingMods) do
				downloadingModsCount = downloadingModsCount + 1
			end

			local downloadingProgressBar = self:findById("downloadingProgress")
			local downloadingLabel = self:findById("downloadingLabel")
			local bytesInMb = 1048576

			if downloadingModsCount > 0 and installedModsCount < downloadingModsCount and not isAllSynced then
				local bytesDownloaded = GetInt("loading.current_mod_bytes_downloaded")
				local bytesPending = GetInt("loading.current_mod_bytes_total")
				if (bytesDownloaded / bytesPending) / downloadingModsCount > 0 then
					downloadingProgressBar.t = GetFloat("loading.sync_progress")
				end
				local bytesProgress =  string.format("%.1f", bytesDownloaded / bytesInMb) .. " Mb / " ..
					string.format("%.1f", bytesPending / bytesInMb) .. " Mb"
				local countProgress = tostring(installedModsCount + 1) .. "/" .. tostring(downloadingModsCount)
				downloadingLabel.text = "Downloading " ..  countProgress .. " mods (" .. bytesProgress .. ")"
			else
				local readyUsersCount = 0
				for i = 1, #PartyPrison.currentSession.members do
					if PartyPrison.currentSession.members[i].isModsLoaded then
						readyUsersCount = readyUsersCount + 1
					end
				end

				downloadingProgressBar.t = readyUsersCount / #PartyPrison.currentSession.members
				if #PartyPrison.currentSession.members > 1 then
					if partyPrisonVariant == 3 and isAllSynced then
						downloadingLabel.text = "Loading level"
					else
						downloadingLabel.text = "Waiting for other players"
					end
				else
					downloadingLabel.text = "Downloading"
				end
			end

			local sessionNameItem = self:findById("sessionName")
			sessionNameItem.text = PartyPrison.currentSession.name

			local modsListBytesSize = self:findById("modsListBytesSize")
			modsListBytesSize.text = "(" .. string.format("%.1f", totalModsBytesSize / bytesInMb) .. " Mb)"

			local mapName = self:findById("mapName")
			local mapId = self.currentSession.levelId
			local mapTitle = ""
			if mapId ~= "" then
				if gLevels[mapId] ~= nil then
					mapTitle = gLevels[mapId].map_title
				else
					local map, _ = tableFirst(gSandbox, function (map)
						return map.id == mapId
					end)
					if map then
						mapTitle = map.name
					else
						mapTitle = mapId
					end
				end
			end
			if mapTitle ~= "" then
				mapName.text = mapTitle
			end

			local mapImagePath = GetString("game.lobby.level.image")
			if mapImagePath ~= "" then
				local mapImage = self:findById("mapImage")
				mapImage.image = GetString("game.lobby.level.image")
			end
		end
	end,

	onPostDraw = function(self)
        PartyPrison.WarningDialog:draw()
		if #self.currentSession.members == 0 and PartyPrison.WarningDialog.visible then
			PartyPrison.WarningDialog:hide()
		end
    end,

	onDraw = function (self)
		if self.showDebugInfo then
			UiPush()
				UiMute(1)
				UiFont("regular.ttf", 32)
				UiAlign("center middle")
				UiPush()
					UiTranslate(UiCenter(), UiMiddle())
					UiColor(0.96, 0.96, 0.96)
					UiText("Lobby screen")
				UiPop()
				
				local sessionMembers = self.currentSession.members
				local sessionMods = self.currentSession.mods
				UiPush()
					if #sessionMembers > 0 then
						UiTranslate(100, 40)
						UiColor(0.96, 0.96, 0.96)
						UiText("Players:")
						UiTranslate(0, 40)
						UiAlign("left middle")
					
						for i=1, #sessionMembers do
							local finished = sessionMembers[i].isModsLoaded
							local name = sessionMembers[i].name
							local text = "* " .. name
							if finished then
								UiColor(0.0, 0.96, 0.0)
								text = text .. " - READY"
							else
								UiColor(0.96, 0.0, 0.0)
								text = text .. " - NOT READY"
							end
							UiText(text)
							UiTranslate(0, 40)
						end
					end
				UiPop()
				UiPush()
					UiTranslate(UiWidth() - 100, 40)
					UiColor(0.96, 0.96, 0.96)
					UiText("Mods:")
					UiTranslate(0, 40)
					UiAlign("right middle")
	
					local localMods = {}
					local workshopMods = {}
					local builtinMods = {}
					
					for i=1, #sessionMods do
						local valId = sessionMods[i].id
						local valState = sessionMods[i].state
						if valState == 0 then
							valState = "UNKNOWN"
						elseif valState == 1 then
							valState = "NOT PRESENT"
						elseif valState == 2 then
							valState = "INVALID VERSION"
						elseif valState == 3 then
							valState = "DOWNLOADING"
						elseif valState == 4 then
							valState = "INSTALLED"
						end
						if string.sub(valId, 1, 6) == "steam-" then
							workshopMods[#workshopMods + 1] = {id = valId, state = valState}
						elseif string.sub(valId, 1, 6) == "local-" then
							localMods[#localMods + 1] = {id = valId, state = valState}
						else
							builtinMods[#builtinMods + 1] = {id = valId, state = valState}
						end
					end
					UiFont("regular.ttf", 32)
					UiText("Local:")
					UiFont("regular.ttf", 22)
					UiTranslate(0, 30)
					for i=1, #localMods do
						local text = localMods[i].id .. " - " .. localMods[i].state
						UiText(text)
						UiTranslate(0, 22)
					end
					UiTranslate(0, 10)
						
					UiFont("regular.ttf", 32)
					UiText("Workshop:")
					UiFont("regular.ttf", 22)
					UiTranslate(0, 22)
					for i=1, #workshopMods do
						local text = workshopMods[i].id .. " - " .. workshopMods[i].state
						UiText(text)
						UiTranslate(0, 40)
					end
					UiTranslate(0, 10)
						
					UiFont("regular.ttf", 32)
					UiText("Builtin:")
					UiFont("regular.ttf", 22)
					UiTranslate(0, 22)
					for i=1, #builtinMods do
						local text = builtinMods[i].id .. " - " .. builtinMods[i].state
						UiText(text)
						UiTranslate(0, 40)
					end
				UiPop()
			UiPop()
		end
	end,
}

PartyPrison.WarningDialog = Teardown.WarningDialog{ autoDraw = false }
