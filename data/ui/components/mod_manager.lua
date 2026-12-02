#include "script/common.lua"
#include "ui/ui_extensions.lua"
#include "ui/ui_helpers.lua"
#include "buttons.lua"
#include "game.lua"


ModManager = {}


ModManager.Sort =
{
	Alphabetical = 1,
	RecentUpdate = 2,
	RecentSubscribe = 3,
	Count = 3,
	
	toString = function(s)
		if ModManager.Sort.Alphabetical == s then
			return "loc@UI_BUTTON_ALPHABETICAL"
		elseif ModManager.Sort.RecentUpdate == s then
			return "loc@UI_BUTTON_RECENTLY_UPDATED"
		elseif ModManager.Sort.RecentSubscribe == s then
			return "loc@UI_BUTTON_RECENTLY_SUBSCRIBED"
		end
		
		return "Unknown"
	end
}


ModManager.Filter =
{
	All = 1,
	Global = 2,
	Content = 3,
	Count = 3,
	
	toString = function(f)
		if ModManager.Filter.All == f then
			return "loc@UI_BUTTON_ALL"
		elseif ModManager.Filter.Global == f then
			return "loc@UI_BUTTON_GLOBAL"
		elseif ModManager.Filter.Content == f then
			return "loc@UI_BUTTON_CONTENT"
		end
		
		return "Unknown"
	end
}

ModManager.PlayMode =
{
	OnePlayerLocal = 1,
	TwoPlayerLocal = 2,
	FourPlayerLocal = 3,
	Count = 3,
	
	toString = function(f)
		if ModManager.PlayMode.OnePlayerLocal == f then
			return "loc@UI_PLAY_OPTIONS_1PLAYER"
		elseif ModManager.PlayMode.TwoPlayerLocal == f then
			return "loc@UI_PLAY_OPTIONS_2PLAYERS"
		elseif ModManager.PlayMode.FourPlayerLocal == f then
			return "loc@UI_PLAY_OPTIONS_4PLAYERS"
		end
		
		return "Unknown"
	end
}


ModManager.List = function(obj)
	local list = Ui.VerticalList
	{
		state = 
		{ 
			lerpSpeed = 30,
			itemsPadding = 4, 
			scrollbarOffset = 5, 
			background = 
			{ 
				w = 10, 
				h = 334, 
				color = {1, 1, 1, 0.3}, 
				cornerRadius = 3
			}, 
			
			thumb = 
			{ 
				w = 6, 
				color = {1, 1, 1, 0.6},
				cornerRadius = 2
			},
			
			holdFocusOnListEnd = true 
		},
		
		sourceList = {},
		sortType = ModManager.Sort.Alphabetical,
		filterType = ModManager.Filter.All,
		
		refresh = function(self, modsList)
			self.sourceList = modsList or self.sourceList
			self.children = {}
			
			local filterCondition = function(mod)
				return (mod.isplayable and self.filterType == ModManager.Filter.Content) or
				(not mod.isplayable and self.filterType == ModManager.Filter.Global) or
				(self.filterType == ModManager.Filter.All)
			end
			
			local sortCondition = function(m1, m2)
				if self.sortType == ModManager.Sort.Alphabetical then
					return tostring(string.lower(m1.name)) < tostring(string.lower(m2.name))
				elseif self.sortType == ModManager.Sort.RecentUpdate then
					return m1.steamtime > m2.steamtime
				elseif self.sortType == ModManager.Sort.RecentSubscribe then
					return m1.subscribetime > m2.subscribetime
				end
				
				return false
			end
			
			local filtered = tableFilter(self.sourceList, filterCondition)
			table.sort(filtered, sortCondition) 
			
			self:appendMany(filtered)
			
			local restoredId = GetString("mods.modmanager.selectedmod")
			if restoredId ~= "" then
				local contains, mod = tableContains(self.children, function(it) return it.id == restoredId end)
				if contains then
					ModManager.selectMod(mod)
				end
			end
			
			local offset = self.state:getOffset()
			self.state:reset()
			self.state:addOffset(offset, true)
		end,
		
		remove = function(self, id)
			local sourceIdx = 0
			for i, m in ipairs(self.sourceList) do
				if m.id == id then
					sourceIdx = i
					break
				end
			end
			
			local childIdx = 0
			for i, m in ipairs(self.children) do
				if m.id == id then
					childIdx = i
					break
				end
			end
			
			if sourceIdx ~= 0 then
				table.remove(self.sourceList, sourceIdx)
			end
			
			if childIdx ~= 0 then
				table.remove(self.children, childIdx)
				
				if ModManager.selectedMod.id == id then
					local newIdx = clamp(childIdx - 1, 1, #self.children)
					ModManager.selectMod(self.children[newIdx])
				end
			end
		end,
		
		onPreDraw = function(self)
			if InputPressed("rmb") and self.drawState.hovered then
				ModManager.ContextMenu.contextList = self
				ModManager.ContextMenu.contextMod = ModManager.hoveredMod
				ModManager.ContextMenu:show()
			end
		end
	}
	
	return list:new(obj)
end

ModManager.EmptyMod = { empty = true }
ModManager.selectedMod = ModManager.EmptyMod
ModManager.selectMod = function(mod)
	if not mod then
		if not ModManager.selectedMod.empty then
			ModManager.WindowAnimation:reset()
			ModManager.selectedMod = ModManager.EmptyMod
			SetString("mods.modmanager.selectedmod", "")
		end
		return
	end
	
	if ModManager.selectedMod.id == mod.id then
		return
	end
	
	if ModManager.selectedMod.empty then
		ModManager.WindowAnimation:play()
	end
	
	ModManager.selectedMod.detailedInfo = nil
	ModManager.selectedMod = mod
	Command("mods.updateselecttime", mod.id)
	SetString("mods.modmanager.selectedmod", mod.id)
	
	if ModManager.selectedMod.showbold then
		ModManager.selectedMod.showbold = false
		SetBool("mods.available.".. ModManager.selectedMod.id .. ".showbold", false)
	end
	
	local key = "mods.available." .. mod.id
	
	ModManager.selectedMod.detailedInfo =
	{
		fullName = GetString(key .. ".name"),
		author = GetString(key .. ".author"),
		tags = GetString(key .. ".tags"),
		desc = GetString(key .. ".description"),
		timestamp = GetString(key .. ".timestamp")
	}
	
	ModManager.Window.modDetailsScrollArea.scrollBar:reset()
end

ModManager.hoveredMod = nil


ModManager.ModItem = function(obj)
	local item = Ui.Frame
	{
		w = 350,
		h = 26,
		
		Ui.ImageBox
		{
			resizeToParent = true,
			
			id = "highlight",
			path = "common/box-4.png",
			border = { width = 4, height = 4 },
			color = 0xD9D9D91B,
			
			visible = false,
		},
		
		Ui.Frame
		{
			w = 26,
			h = 26,
			
			Ui.Image
			{
				vAlign = Ui.ContentLayout.Vertical.Middle,
				hAlign = Ui.ContentLayout.Horizontal.Center,
				
				id = "actIndicator",
				path = "common/circle_hollow_12x12.png",
				color = 0xFFFFFF66,
				
				visible = false
			},
			
			onCreate = function(self)
				self.indicator = self:findById("actIndicator")
			end,
			
			onPressed = function(self)
				if LastInputDevice() ~= UI_DEVICE_TOUCHSCREEN then
					self.parent:toggleActive()
				end
			end,
			
			onPreDraw = function(self)
				if self.parent.active then
					self.indicator.path = "common/circle_filled_12x12.png"
					self.indicator.color = 0xFFFF7F
				else
					self.indicator.path = "common/circle_hollow_12x12.png"
					self.indicator.color = 0xFFFFFF66
				end
			end
		},
		
		Ui.Frame
		{
			w = 324,
			h = 26,
			
			margin = { left = 26 },
			
			Ui.Text
			{
				vAlign = Ui.ContentLayout.Vertical.Middle,
				
				id = "modName",
				font = { "regular.ttf", 18 },
				text = "modItem",
				disableWildcards = true
			},
			
			onCreate = function(self)
				self.modName = self:findById("modName")
			end,
			
			onPressed = function(self)
				if LastInputDevice() ~= UI_DEVICE_TOUCHSCREEN then
					ModManager.selectMod(self.parent)
				end
			end,
			
			onReleased = function(self)
				if LastInputDevice() == UI_DEVICE_TOUCHSCREEN then
					ModManager.selectMod(self.parent)
				end
			end,
			
			onPreDraw = function(self)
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
					
					self.modName.margin.left = -self.slideOffset
				end
			end,
			
			onMouseEnter = function(self)
				if self.w < self.modName.w then
					self.slide = true
					self.slideSpeed = 150
					self.waitTime = 1
					self.isWaiting = false
					self.slideSpan = self.modName.w - self.w
					self.slideOffset = 0
				end
			end,
			
			onMouseLeave = function(self)
				if self.slide then
					self.slide = false
					self.isWaiting = false
					self.slideOffset = 0
					self.modName.margin.left = 0
				end
			end
		},
		
		onCreate = function(self)
			self.modName = self:findById("modName")
			self.indicator = self:findById("actIndicator")
			self.highlight = self:findById("highlight")
		end,
		
		onPreDraw = function(self)
			self.x, self.y = UiGetCursorPos()
			
			local navId = UiNavComponent(self.w, self.h)
			local isFocused = UiIsComponentInFocus(navId)
			
			if isFocused and ModManager.selectedMod.id ~= self.id then
				ModManager.selectMod(self)
			end
			
			self.modName.text = self.name
			self.indicator.visible = self.override
			
			if ModManager.selectedMod.id == self.id then
				self.highlight.visible = true
				self.modName.color = 0xFFFF7F
				self.highlight.color = 0xD9D9D91B
			elseif self.drawState.hovered then
				self.modName.color = 0xFFFF7FCF
				self.highlight.visible = true
				self.highlight.color = 0x10000001F
			else
				self.modName.color = 0xFFFFFF
				self.highlight.visible = false
				self.highlight.color = 0xD9D9D91B
			end
			
			if self.showbold then
				self.modName.font = { "bold.ttf", 20 }
				self.outlineColor = { 1, 1, 1, 1 }
				self.outlineThickness = 0.4
			else
				self.modName.font = { "regular.ttf", 18 }
				self.outlineColor = { 0, 0, 0, 0 }
				self.outlineThickness = 0
			end
		end,
		
		onMouseEnter = function(self)
			ModManager.hoveredMod = self
		end,
		
		onMouseLeave = function(self)
			ModManager.hoveredMod = nil
		end,
		
		toggleActive = function(self)
			if self.isplayable then
				return
			end
			
			self.active = not self.active
			
			local modKey = "mods.available." .. self.id
			SetBool(modKey .. ".active", self.active)
			
			if self.active then
				Command("mods.activate", self.id)
			else
				Command("mods.deactivate", self.id)
			end
		end
	}
	
	return item:new(obj)
end


ModManager.Window = Ui.Window
{
	w = 1232,
	
	animator = { playTime = 0.25 },
	ignoreNavigation = true,
	
	Ui.Frame
	{
		resizeToParent = true,
		
		Ui.ImageBox
		{
			resizeToParent = true,
			
			path = "common/box-9.png",
			border = { width = 9, height = 9 },
			color = 0x100000099
		},
		
		Ui.VerticalLayout
		{
			id = "windowContent",
			
			hAlign = Ui.ContentLayout.Horizontal.Center,
			alignment = Ui.ContentLayout.Horizontal.Center,
			padding = 10,
			
			Ui.Text
			{
				margin = { top = 20 },
				font = { "bold.ttf", 30 },
				text = "loc@MOD_MANAGER_UPPER",
			},
			
			Ui.Text
			{
				font = { "medium.ttf", 20 },
				text = "loc@UI_TEXT_CREATE_YOUR",
				color = 0xFFFFFF90,
				wrapWidth = 850,
				linesAlignment = Ui.TextAlignment.Center,
			},
			
			Ui.HorizontalLayout
			{
				margin = { top = -10 },
				
				padding = 10,
				alignment = Ui.ContentLayout.Vertical.Center,
				
				Ui.Text
				{
					font = { "medium.ttf", 22 },
					text = "[[menu:pause;iconsize=42,42;color=255,255,255]]",
					visible = false
				}
			},
			
			Ui.HorizontalLayout
			{
				padding = 15,
				margin = { top = 10 },
				
				Ui.VerticalLayout
				{
					padding = 10,
					
					Ui.Text
					{
						font = { "medium.ttf", 22 },
						text = "loc@TITLE_BUILT-IN",
					},
					
					Ui.Frame
					{
						w = 380,
						h = 498,
						
						Ui.ImageBox
						{
							resizeToParent = true,
							
							path = "common/box-6.png",
							border = { width = 6, height = 6 },
							color = 0xFFFFFF19
						},
						
						ModManager.List
						{
							id = "builtInModsList",
							margin = { top = 10, left = 10 },
							w = 350,
							h = 478
						}
					}
				},
				
				Ui.VerticalLayout
				{
					padding = 10,
					alignment = Ui.ContentLayout.Horizontal.Center,
					
					Ui.Text
					{
						hAlign = Ui.ContentLayout.Horizontal.Left,
						
						font = { "medium.ttf", 22 },
						text = "loc@TITLE_SUBSCRIBED",
					},
					
					Ui.HorizontalLayout
					{
						padding = 10,
						
						Teardown.GenericButton
						{
							id = "filterButton",
							ignoreNavigation = true,
							
							w = 185,
							h = 38,
							
							hoveredImageBox = {"ui/common/box-6.png", 6, 6, 1, 1, 1, 0.3 },
							imageBox = {"ui/common/box-6.png", 6, 6, 1, 1, 1, 0.1 },
							textHoverColor = {0.96, 0.96, 0.96, 0.8},
							
							overflowHandling = Teardown.Button.TextOverflow.Truncate,
							
							text = ModManager.Filter.toString(ModManager.Filter.All),
							filterType = ModManager.Filter.All,
							
							onPressed = function(self)
								if not self.list then
									self.list = self.parent.parent:findById("subscribedModsList")
								end
								
								self.filterType = self.filterType + 1
								if self.filterType > ModManager.Filter.Count then
									self.filterType = 1
								end
								
								self.text = ModManager.Filter.toString(self.filterType)
								
								self.list.filterType = self.filterType
								self.list:refresh()
							end,
						},
						
						Teardown.GenericButton
						{
							id = "sortButton",
							ignoreNavigation = true,
							
							w = 185,
							h = 38,
							
							hoveredImageBox = {"ui/common/box-6.png", 6, 6, 1, 1, 1, 0.3 },
							imageBox = {"ui/common/box-6.png", 6, 6, 1, 1, 1, 0.1 },
							textHoverColor = {0.96, 0.96, 0.96, 0.8},
							
							overflowHandling = Teardown.Button.TextOverflow.Truncate,
							
							text = ModManager.Sort.toString(ModManager.Sort.Alphabetical),
							sortType = ModManager.Sort.Alphabetical,
							
							onPressed = function(self)
								if not self.list then
									self.list = self.parent.parent:findById("subscribedModsList")
								end
								
								self.sortType = self.sortType + 1
								if self.sortType > ModManager.Sort.Count then
									self.sortType = 1
								end
								
								self.text = ModManager.Sort.toString(self.sortType)
								
								self.list.sortType = self.sortType
								self.list:refresh()
							end
						}
					},
					
					Ui.Frame
					{
						w = 380,
						h = 402,
						
						Ui.ImageBox
						{
							resizeToParent = true,
							
							path = "common/box-6.png",
							border = { width = 6, height = 6 },
							color = 0xFFFFFF19
						},
						
						ModManager.List
						{
							id = "subscribedModsList",
							margin = { top = 10, left = 10 },
							w = 350,
							h = 382
						}
					},
					
					Teardown.GenericButton
					{
						w = 380,
						h = 38,
						
						hoveredImageBox = {"ui/common/box-6.png", 6, 6, 1, 1, 1, 0.3 },
						imageBox = {"ui/common/box-6.png", 6, 6, 1, 1, 1, 0.1 },
						textHoverColor = {0.96, 0.96, 0.96, 0.8},
						
						ignoreNavigation = true,
						
						text = "loc@UI_BUTTON_MANAGE_SUBSCRIBED",
						overflowHandling = Teardown.Button.TextOverflow.Truncate,
						
						onPressed = function(self)
							Command("mods.browse")
						end
					}
				},
				
				Ui.VerticalLayout
				{
					padding = 10,
					
					Ui.Text
					{
						font = { "medium.ttf", 22 },
						text = "loc@TITLE_LOCAL_FILES",
					},
					
					Ui.Frame
					{
						w = 380,
						h = 498,
						
						Ui.ImageBox
						{
							resizeToParent = true,
							
							path = "common/box-6.png",
							border = { width = 6, height = 6 },
							color = 0xFFFFFF19
						},
						
						ModManager.List
						{
							id = "localModsList",
							margin = { top = 10, left = 10 },
							w = 350,
							h = 478
						}
					}
				}
			},
			
			Ui.Frame
			{
				id = "modDetailsView",
				ignoreNavigation = true,
				
				w = 1172,
				h = 254,
				
				margin = { top = 10 },
				
				Ui.ImageBox
				{
					resizeToParent = true,
					
					path = "common/box-6.png",
					border = { width = 6, height = 6 },
					color = 0xFFFFFF19
				},
				
				Ui.Frame
				{
					w = 1010,
					h = 214,
					
					margin = { left = 20, top = 20 },
					
					Ui.ScrollableArea
					{
						w = 850,
						h = 220,
						
						id = "modDetailsScrollArea",
						
						Ui.VerticalLayout
						{
							padding = 8,
							
							Ui.Text
							{
								id = "modName",
								font = { "medium.ttf", 25 },
								text = "MOD TITLE",
								wrapWidth = 840,
								disableWildcards = true
							},
							
							Ui.Text
							{
								id = "modAuthor",
								font = { "medium.ttf", 20 },
								text = "By someone",
								color = 0xFFFFFFCC,
								wrapWidth = 840,
								disableWildcards = true
							},
							
							Ui.Text
							{
								id = "modTags",
								font = { "medium.ttf", 20 },
								text = "Some tags",
								color = 0xFFFFFFCC,
								wrapWidth = 840
							},
							
							Ui.Text
							{
								id = "modDesc",
								font = { "medium.ttf", 20 },
								text = "Description",
								wrapWidth = 840,
								color = 0xFFFFFF99,
								disableWildcards = true
							},
							
							Ui.Text
							{
								id = "modUpdateTime",
								font = { "medium.ttf", 20 },
								text = "Update time",
								color = 0xFFFFFF66,
							}
						}
					}
				},
				
				Teardown.GenericButton
				{
					id = "makeCopyBtn",
					
					vAlign = Ui.ContentLayout.Vertical.Top,
					hAlign = Ui.ContentLayout.Horizontal.Right,
					margin = { top = 16, right = 16 },
					
					overflowHandling = Teardown.Button.TextOverflow.Truncate,
					
					w = 248,
					h = 42,
					
					text = "loc@UI_BUTTON_MAKE_LOCAL",
					
					onPressed = function(self)
						Command("mods.makelocalcopy", ModManager.selectedMod.id)
						ModManager.Window:refresh()
					end
				},
				
				Ui.Frame
				{
					vAlign = Ui.ContentLayout.Vertical.Top,
					hAlign = Ui.ContentLayout.Horizontal.Right,
					
					margin = { top = 16, right = 16 },
					
					w = 248,
					h = 100,
					
					Ui.VerticalLayout
					{
						vAlign = Ui.ContentLayout.Vertical.Bottom,
						hAlign = Ui.ContentLayout.Horizontal.Left,
						padding = 16,
						
						Teardown.GenericButton
						{
							id = "editBtn",
							
							overflowHandling = Teardown.Button.TextOverflow.Truncate,
							
							w = 248,
							h = 42,
							
							text = "loc@UI_BUTTON_EDIT",
							
							onPressed = function(self)
								Command("mods.edit", ModManager.selectedMod.id)
							end
						},
						
						Teardown.GenericButton
						{
							id = "publishBtn",
							
							overflowHandling = Teardown.Button.TextOverflow.Truncate,
							
							w = 248,
							h = 42,
							
							text = "loc@UI_BUTTON_PUBLISH",
							
							onPressed = function(self)
								ModManager.PublishWindow:show()
							end
						}
					}
				},
				
				Ui.VerticalLayout
				{
					vAlign = Ui.ContentLayout.Vertical.Bottom,
					hAlign = Ui.ContentLayout.Horizontal.Right,
					padding = 16,
					margin = { bottom = 16, right = 16 },
					
					Teardown.GenericButton
					{
						id = "optionsBtn",
						
						overflowHandling = Teardown.Button.TextOverflow.Truncate,
						
						w = 248,
						h = 42,
						
						text = "loc@UI_BUTTON_OPTIONS",
						visible = false,
						
						onPressed = function(self)
							Command("mods.options", ModManager.selectedMod.id)
						end
					},
					
					Teardown.GenericButton
					{
						id = "playBtn",
						
						overflowHandling = Teardown.Button.TextOverflow.Truncate,
						
						w = 248,
						h = 42,
						
						text = "loc@UI_BUTTON_PLAY",
						
						onPressed = function(self)
							
							
							local gameModeMods = {}
							
							local id = ModManager.selectedMod.id
							if HasKey("gamemodes."..id) then
								gameModeMods[#gameModeMods+1] = id
							end
							
							local mods = ListKeys("mods.available")
							for i = 1, #mods do
								local modId = mods[i]
								if GetBool("mods.available."..modId..".active") and GetBool("mods.available."..modId..".gamemode") then
									gameModeMods[#gameModeMods+1] = modId
								end
							end

							local hasActiveGameModes = #gameModeMods > 0

							if ModManager.selectedMod.isSubscribed then
								saveAndStartModLevel(ModManager.selectedMod.id, "")
							elseif ModManager.selectedMod.isMultiplayer then
								if hasActiveGameModes then
									ModManager.PlayOptionsDialogGameModePlayMode:show()
								else
									ModManager.PlayOptionsDialogPlayMode:show()
								end
							else
								if hasActiveGameModes then
									ModManager.PlayOptionsDialogGameMode:show()
								else
									saveAndStartModLevel(ModManager.selectedMod.id, "")
								end
							end
						end
					},
					
					Teardown.GenericButton
					{
						id = "enableBtn",
						
						overflowHandling = Teardown.Button.TextOverflow.Truncate,
						
						w = 248,
						h = 42,
						
						text = "enableBtn",
						
						onPressed = function(self)
							ModManager.selectedMod:toggleActive()
						end
					},
				},
				
				Ui.Text
				{
					hAlign = Ui.ContentLayout.Horizontal.Center,
					vAlign = Ui.ContentLayout.Vertical.Bottom,
					
					margin = { bottom = -30 },
					
					id = "pathToLocalMod",
					visible = false,
					
					font = { "regular.ttf", 20 },
					text = "Description",
					color = 0xFFFFFF80,
					
					onMouseEnter = function(self)
						self.color = 0xFFFF7F
					end,
					
					onMouseLeave = function(self)
						self.color = 0xFFFFFF80
					end,
					
					onPressed = function(self)
						Command("game.openfolder", GetString("mods.available." .. ModManager.selectedMod.id ..".path"))
					end,
				},
				
				onCreate = function(self)
					self.modName = self:findById("modName")
					self.modAuthor = self:findById("modAuthor")
					self.modTags = self:findById("modTags")
					self.modDesc = self:findById("modDesc")
					self.modUpdateTime = self:findById("modUpdateTime")
					self.makeCopyBtn = self:findById("makeCopyBtn")
					self.optionsBtn = self:findById("optionsBtn")
					self.playBtn = self:findById("playBtn")
					self.enableBtn = self:findById("enableBtn")
					self.editBtn = self:findById("editBtn")
					self.publishBtn = self:findById("publishBtn")
				end,
				
				onPreDraw = function(self)
					if not self.pathToLocalMod then
						self.pathToLocalMod = self.root:findById("pathToLocalMod")
					end
					
					if not ModManager.selectedMod.detailedInfo then
						self.pathToLocalMod.visible = false
						return
					end
					
					local mod = ModManager.selectedMod
					local info = mod.detailedInfo
					
					self.modName.text = info.fullName
					self.modAuthor.text = GetTranslatedStringByKey("UI_TEXT_BY") .. " " .. info.author
					self.modTags.text = GetTranslatedStringByKey("UI_TEXT_TAGS") .. " " .. info.tags
					self.modDesc.text = info.desc
					
					if mod.isSubscribed then
						self.modUpdateTime.visible = true
						self.modUpdateTime.text = GetTranslatedStringByKey("UI_TEXT_UPDATED") .. " " .. info.timestamp
					else
						self.modUpdateTime.visible = false
					end
					
					local isCopyable = not startsWith(mod.id, "dlc-") or mod.id == "dlc-artvandals"
					
					self.makeCopyBtn.visible = not mod.isLocal and isCopyable
					self.optionsBtn.visible = mod.hasOptions
					self.enableBtn.visible = mod.override
					self.playBtn.visible = mod.isplayable
					
					local isBuiltIn = string.sub(mod.id, 1, 8) == "builtin-"
					if self.enableBtn.visible then
						local enabledTxt = "[[menu/promo-active-btn.png;iconsize=42,42;color=255,255,127]]" .. GetTranslatedStringByKey("UI_BUTTON_ENABLED")
						local disabledTxt = "[[common/circle_hollow_icon.png;iconsize=42,42;color=217,217,217]]" .. GetTranslatedStringByKey("UI_BUTTON_DISABLED")
						self.enableBtn.text = mod.active and enabledTxt or disabledTxt
					end
					
					self.editBtn.visible = mod.isplayable and mod.isLocal
					self.publishBtn.visible = mod.isLocal and GetBool("game.workshop") and GetBool("game.workshop.publish")
					
					self.pathToLocalMod.visible = mod.isLocal == true
					self.pathToLocalMod.text = GetString("mods.available." .. mod.id ..".path")
				end
			},
		}
	},
	
	onCreate = function(self)
		self.subscribedMods = self:findById("subscribedModsList")
		self.builtinMods = self:findById("builtInModsList")
		self.localMods = self:findById("localModsList")
		self.windowContent = self:findById("windowContent")
		self.modDetailsScrollArea = self:findById("modDetailsScrollArea")
	end,
	
	onPreDraw = function(self)
		if self.animator.isFinished then
			UiSetCursorState(UI_CURSOR_SHOW)
		end
		
		SetFloat("game.music.volume", (1.0 - 0.8 * self.animator.factor))
	end,
	
	onPostDraw = function (self)
		drawLocalUserTag { withBackground = true }
	end,
	
	onShow = function(self)
		self:refresh()
		self.modDetailsScrollArea.scrollBar:reset()
		ModManager.WindowAnimation.duration = 0.25
		ModManager.WindowAnimation:init(self)
	end,
	
	canRestore = function(self)
		return GetString("mods.modmanager.selectedmod") ~= ""
	end,
	
	onRestore = function(self)
		ModManager.WindowAnimation.duration = 0.0
		ModManager.WindowAnimation:init(self)
		self:refresh()
	end,
	
	onClose = function(self)
		ModManager.WindowAnimation:reset(self)
		ModManager.selectedMod = ModManager.EmptyMod
		SetString("mods.modmanager.selectedmod", "")
	end,
	
	refresh = function(self)
		Command("mods.refresh")
		local ids = ListKeys("mods.available")
		
		local createTransform = function(info)
			return function(mId)
				local modItem = ModManager.ModItem
				{
					-- logical part
					id = mId,
					name = GetString("mods.available.".. mId ..".listname"),
					override = GetBool("mods.available.".. mId ..".override") and not GetBool("mods.available.".. mId ..".playable"),
					active = GetBool("mods.available.".. mId ..".active"),
					steamtime = GetInt("mods.available.".. mId ..".steamtime"),
					subscribetime = GetInt("mods.available.".. mId ..".subscribetime"),
					showbold = GetBool("mods.available.".. mId .. ".showbold"),
					isplayable = GetBool("mods.available.".. mId ..".playable"),
					hasOptions = GetBool("mods.available." .. mId .. ".options"),
					
					-- temporary for version 2
					isMultiplayer = GetBool("mods.available." .. mId .. ".multiplayer"),
					isGameMode = GetBool("mods.available." .. mId .. ".gamemode")
				}
				
				for k,v in pairs(info) do
					modItem[k] = v
				end
				
				return modItem
			end
		end
		
		local canShow = function(m)
			local isExpansion = tableContains(gExpansions, function(v) return v.level == m end)
			return GetBool("mods.available."..m..".showinmodmanager") and (not isExpansion or m == "dlc-artvandals")
		end
		
		self.builtinMods:refresh(
		tableTransform(
		tableFilter(
		ids, 
		function(m) return canShow(m) and (string.sub(m, 1, 8) == "builtin-" or string.sub(m, 1, 4) == "dlc-") end
	),
	createTransform({ isBuiltin = true })
)
)


self.subscribedMods:refresh(
tableTransform(
tableFilter(
ids,
function(m) 
	return canShow(m) and string.sub(m, 1, 6) == "steam-"
end
),
createTransform({ isSubscribed = true })
)
)

self.localMods:refresh(
tableTransform(
tableFilter(
ids,
function(m) return canShow(m) and string.sub(m, 1, 6) == "local-" end
),
createTransform({ isLocal = true })
)
)
end
}


ModManager.WindowAnimation = 
{
	duration = 0.25,
	curve = "cosine",
	progress = 0.0,
	
	
	init = function(self, window)
		local modDetails = window:findById("modDetailsView")
		window.modDetails = modDetails
		
		local detailsPreDraw = modDetails.onPreDraw
		modDetails.onPreDraw = function(self)
			if ModManager.WindowAnimation.progress == 0.0 then
				UiDisableInput()
			end
			
			UiScale(1, ModManager.WindowAnimation.progress)
			detailsPreDraw(self)
		end
		
		local windowPreDraw = window.onPreDraw
		window.onPreDraw = function(self)
			local factor = ModManager.WindowAnimation.progress
			
			if factor > 0 and factor < 1 then
				UiIgnoreNavigation()
			end
			
			local _, detailsH = self.modDetails:getSize()
			local _, windowH = self.windowContent:getSize()
			-- initial window height when details are hidden
			windowH = windowH - detailsH + 10
			
			-- lerp to window height when details are shown
			self.h = windowH + factor * (detailsH + 25)
			
			local canvas = UiCanvasSize()
			
			self.x = canvas.w / 2 - self.w / 2
			self.y = canvas.h / 2 - self.h / 2
			
			windowPreDraw(self)
		end
	end,
	
	play = function(self)
		self:reset()
		SetValueInTable(self, "progress", 1, self.curve, self.duration)
	end,
	
	reset = function(self)
		self.progress = 0.0
	end
}


ModManager.ContextMenuItem = function(obj) 
	local item = Ui.Frame
	{
		w = 232,
		h = 42,
		
		Ui.ImageBox
		{
			resizeToParent = true,
			
			id = "highlight",
			
			path = "common/box-9.png",
			border = { width = 9, height = 9 },
			color = 0xFFFFFF26
		},
		
		Ui.Text
		{
			id = "label",
			
			vAlign = Ui.ContentLayout.Vertical.Middle,
			margin = { left = 10, right = 10 },
			
			font = { "medium.ttf", 22 },
			text = "item",
		},
		
		onPreDraw = function(self)
			self.w = self.label.margin.left + self.label.w + self.label.margin.right
			self.highlight.visible = self.drawState.hovered and not self.disabled
			self.label.text = self.text
			self.label.color = (self.drawState.hovered and not self.disabled) and 0xFFFF7F or 0xFFFFFF
		end
	}
	
	item.highlight = item:findById("highlight")
	item.label = item:findById("label")
	item.text = ""
	item.disabled = false
	
	local it = item:new(obj)
	
	if it.onPressed then
		local originOnPressed = it.onPressed
		it.onPressed = function(self)
			if self.disabled then
				return
			end
			
			originOnPressed(self)
		end
	end
	
	return it
end


ModManager.ContextMenu = Ui.Window
{
	fitToContent = true,
	blur = false,
	
	Ui.ImageBox
	{
		resizeToParent = true,
		
		path = "common/box-8.png",
		border = { width = 8, height = 8 },
		color = 0x585858
	},
	
	Ui.VerticalLayout
	{
		Ui.VerticalLayout
		{
			margin = { left = 10, right = 10, bottom = 10, top = 10 },
			
			id = "menuItems",
			
			ModManager.ContextMenuItem
			{	
				id = "unsubscribe",
				
				font = { "regular.ttf", 20 },
				text = "loc@UI_TEXT_UNSUBSCRIBE",
				
				onPressed = function(self)
					local modId = ModManager.ContextMenu.contextMod.id
					Command("mods.unsubscribe", modId)
					ModManager.Window.subscribedMods:remove(modId)
					self.root:hide()
				end
			},
			
			ModManager.ContextMenuItem
			{	
				id = "browse",
				
				font = { "regular.ttf", 20 },
				text = "loc@UI_TEXT_DETAILS",
				
				onPressed = function(self)
					Command("mods.browsesubscribed", ModManager.ContextMenu.contextMod.id)
					ModManager.Window:refresh()
					self.root:hide()
				end
			},
			
			ModManager.ContextMenuItem
			{	
				id = "newGlobalMod",
				
				font = { "regular.ttf", 20 },
				text = "loc@UI_TEXT_NEW_GLOBAL",
				
				onPressed = function(self)
					Command("mods.new", "global")
					ModManager.Window:refresh()
					self.root:hide()
				end
			},
			
			ModManager.ContextMenuItem
			{
				id = "newContentMod",
				
				font = { "regular.ttf", 20 },
				text = "loc@UI_TEXT_NEW_CONTENT",
				
				onPressed = function(self)
					Command("mods.new", "content")
					ModManager.Window:refresh()
					self.root:hide()
				end
			},
			
			ModManager.ContextMenuItem
			{
				id = "duplicateMod",
				
				font = { "regular.ttf", 20 },
				text = "loc@UI_TEXT_DUPLICATE_MOD",
				
				onPressed = function(self)
					Command("mods.makelocalcopy", ModManager.ContextMenu.contextMod.id)
					ModManager.Window:refresh()
					self.root:hide()
				end
			},
			
			ModManager.ContextMenuItem
			{
				id = "deleteMod",
				
				font = { "regular.ttf", 20 },
				text = "loc@UI_TEXT_DELETE_MOD",
				
				onPressed = function(self)
					local modId = ModManager.ContextMenu.contextMod.id
					ModManager.AcceptDialog.yes.onPressed = function(self)
						Command("mods.delete", modId)
						ModManager.Window.localMods:remove(modId)
						ModManager.AcceptDialog:hide()
					end
					
					ModManager.AcceptDialog.no.onPressed = function(self)
						ModManager.AcceptDialog:hide()
					end
					
					ModManager.AcceptDialog:show()
					self.root:hide()
				end
			},
			
			ModManager.ContextMenuItem
			{
				id = "disableAll",
				
				font = { "regular.ttf", 20 },
				text = "loc@UI_TEXT_DISABLE_ALL",
				
				onPressed = function(self)
					local list = ModManager.ContextMenu.contextList
					
					for mod in filter(list.children, function(it) return it.override end) do
						if mod.active then
							mod:toggleActive()
						end
					end
					
					self.root:hide()
				end
			}
		}
	},
	
	animator = {
		curveType = Ui.AnimationCurves.Bounce,
		playTime = 0.35,
		
		onAnimationUpdate = function(self, factor)
			UiAlign("top left")
			UiScale(1, factor)
			UiWindow(self.parent.w, self.parent.h, self.parent.clip)
		end
	},
	
	onCreate = function(self)
		self.menuLayout = self:findById("menuItems")
		self.unsubscribe = self:findById("unsubscribe")
		self.browse = self:findById("browse")
		self.newGlobalMod = self:findById("newGlobalMod")
		self.newContentMod = self:findById("newContentMod")
		self.duplicateMod = self:findById("duplicateMod")
		self.deleteMod = self:findById("deleteMod")
		self.disableAll = self:findById("disableAll")
	end,
	
	onShow = function(self)
		self.animator.playTime = 0.0
		local x, y = UiGetCanvasMousePos()
		self.x = x
		self.y = y
		
		for _, it in ipairs(self.menuLayout.children) do
			it.visible = false
		end
		
		local itemInContext = self.contextMod ~= nil
		if self.contextList.id == "builtInModsList" then
			self.disableAll.visible = true
		elseif self.contextList.id == "subscribedModsList" then
			self.disableAll.visible = true
			self.unsubscribe.visible = itemInContext
			self.browse.visible = itemInContext
		elseif self.contextList.id == "localModsList" then
			self.newGlobalMod.visible = true
			self.newContentMod.visible = true
			self.duplicateMod.visible = itemInContext
			self.deleteMod.visible = itemInContext
			self.disableAll.visible = true
		end
		
		local activeCount = tableCount(self.contextList.children, function(it) return it.active end)
		if activeCount > 0 then
			self.disableAll.colorFilter = {1,1,1,1}
			self.disableAll.disabled = false
		else
			self.disableAll.colorFilter = {1,1,1,0.5}
			self.disableAll.disabled = true
		end
		
	end,
	
	onClose = function(self)
		self.animator.playTime = 0.35
		self.contextList = nil
		self.contextMod = nil
	end,
	
	onLogicUpdate = function(self)
		if InputPressed("rmb") then
			self:hide()
		end
	end
}


ModManager.AcceptDialog = Ui.Window
{
	w = 440,
	h = 210,
	
	animator = 
	{ 
		playTime = 0.1,
		
		onAnimationUpdate = function(self, factor)
			UiTranslate(self.parent.w / 2, self.parent.h / 2)
			UiAlign("middle center")
			if self.parent.blur then
				UiBlur(factor)
			end
			UiColorFilter(1, 1, 1, factor)
			UiWindow(self.parent.w, self.parent.h, self.parent.clip)
			UiAlign("top left")
			UiTranslateToWindowTopLeft()
		end
	},
	
	Ui.Frame
	{
		resizeToParent = true,
		
		Ui.ImageBox
		{
			resizeToParent = true,
			
			path = "common/box-8.png",
			border = { width = 8, height = 8 },
			color = 0x10000008C
		},
		
		Ui.Frame
		{
			w = 400,
			h = 110,
			
			margin = { top = 30 },
			
			vAlign = Ui.ContentLayout.Vertical.Top,
			hAlign = Ui.ContentLayout.Horizontal.Center,
			
			Ui.Text
			{
				vAlign = Ui.ContentLayout.Vertical.Middle,
				hAlign = Ui.ContentLayout.Horizontal.Center,
				
				font = { "medium.ttf", 22 },
				text = "loc@ARE_YOU",
				wrapWidth = 400,
				linesAlignment = Ui.TextAlignment.Center
			}
		},
		
		Ui.HorizontalLayout
		{
			margin = { bottom = 30 },
			padding = 20,
			
			vAlign = Ui.ContentLayout.Vertical.Bottom,
			hAlign = Ui.ContentLayout.Horizontal.Center,
			
			Teardown.GenericButton
			{
				id = "yesButton",
				
				w = 130,
				h = 40,
				
				colorFilter = { 0.9, 0.23, 0.23 },
				
				text = "loc@UI_BUTTON_YES",
				
				onMouseEnter = function(self)
					self.colorFilter = { 1, 1, 1 }
				end,
				
				onMouseLeave = function(self)
					self.colorFilter = { 0.9, 0.23, 0.23 }
				end
			},
			
			Teardown.GenericButton
			{
				id = "noButton",
				
				w = 130,
				h = 40,
				
				text = "loc@UI_BUTTON_NO"
			}
		}
	},
	
	onCreate = function(self)
		self.yes = self:findById("yesButton")
		self.no = self:findById("noButton")
	end,
	
	onShow = function(self)
		local canvas = UiCanvasSize()
		
		self.x = canvas.w / 2 - self.w / 2
		self.y = canvas.h / 2 - self.h / 2
	end
}


ModManager.ValidatedText = function(obj)
	local txt = Ui.Text
	{
		defaultText = "",
		errorText = "error",
		errorNotificationText = "loc@FAILMESSAGE_INCOMPLETE_INFORMATION"
	}
	
	local originalDraw = txt.draw
	txt.draw = function(self)
		if self.defaultText == "" then
			self.text = self.errorText
			self.color = 0xE54C4C
			ModManager.publishErrorText = self.errorNotificationText
		else
			self.text = self.defaultText
			self.color = self.defaultColor
		end
		
		originalDraw(self)
	end
	
	local item = txt:new(obj)
	item.defaultColor = item.color
	
	return item
end


ModManager.ProgressBar = function(obj)
	local bar = Ui.Frame
	{
		w = 350,
		h = 40,
		
		Ui.Rect
		{
			resizeToParent = true,
			color = { 0, 0, 0 }
		},
		
		Ui.Frame
		{
			resizeToParent = true,
			padding = { top = 2, left = 2, right = 2, bottom = 2 },
			
			Ui.Rect
			{
				vAlign = Ui.ContentLayout.Vertical.Middle,
				id = "progressRect",
				color = { 1, 1, 1 }
			},
			
			Ui.Text
			{
				vAlign = Ui.ContentLayout.Vertical.Middle,
				hAlign = Ui.ContentLayout.Horizontal.Center,
				
				text = "loc@UI_TEXT_UPLOADING",
				font = { "regular.ttf", 20 },
				color = 0x7F7F7F
			}
		}
	}
	
	bar.progressRect = bar:findById("progressRect")
	
	bar.updateProgress = function(self, value)
		local p = self.progressRect.parent
		self.progressRect.w = (p.w - p.padding.left - p.padding.right) * value
		self.progressRect.h = p.h - p.padding.top - p.padding.bottom
	end
	
	return bar:new(obj)
end


ModManager.PublishWorkshop =
{
	Steam = 0,
	Pros = 1,
	Count = 2,
	
	toString = function(s)
		if ModManager.PublishWorkshop.Pros == s then
			return "loc@UI_WORKSHOP_PROS"
		end
		
		return "loc@UI_WORKSHOP_STEAM"
	end
}


ModManager.PublishVisibility =
{
	Public = 0,
	Friends = 1,
	Private = 2,
	Unlisted = 3,
	Count = 4,
	
	toString = function(s)
		if ModManager.PublishVisibility.Public == s then
			return "loc@UI_BUTTON_PUBLIC"
		elseif ModManager.PublishVisibility.Friends == s then
			return "loc@UI_BUTTON_FRIENDS"
		elseif ModManager.PublishVisibility.Private == s then
			return "loc@UI_BUTTON_PRIVATE"
		elseif ModManager.PublishVisibility.Unlisted == s then
			return "loc@UI_BUTTON_UNLISTED"
		end
		
		return "loc@UI_BUTTON_UNLISTED"
	end
}


ModManager.PublishWindow = Ui.Window
{
	w = 650,
	h = 786,
    hAlign = Ui.H.Center,
    vAlign = Ui.V.Middle,
	
	animator = { playTime = 0.25 },
	
	Ui.Frame
	{
		resizeToParent = true,

		Ui.Rect
		{
			resizeToParent = true,
			color = { 0, 0, 0, 0.75 },
            cornerRadius = 16,
		},

        Ui.Text
        {
            margin = { top = 26 },
            hAlign = Ui.H.Center,
            color = 0xFFFFFF,
			font = { "bold.ttf", 30 },
			text = "loc@UI_TEXT_PUBLISH_MOD",
        },

        Ui.Text
        {
            margin = { top = 65 },
            hAlign = Ui.H.Center,
            color = 0xFFFFFF,
			font = { "medium.ttf", 18 },
			text = "loc@UI_TEXT_PUBLISH_TO_STEAM",
        },

	    Ui.Frame
	    {
			resizeToParent = true,
            margin = { left = 20, top = 94, right = 20, bottom = 124 },

		    Ui.Rect
		    {
			    resizeToParent = true,
			    color = { 0.85, 0.85, 0.85, 0.15 },
                cornerRadius = 8,
		    },

            Ui.Frame
            {
			    resizeToParent = true,
                margin = { left = 20, top = 20, right = 20, bottom = 20 },

                Ui.VerticalLayout
                {
                    Ui.Frame
                    {
                        w = 570,
                        h = 252,

                        Ui.HorizontalLayout
                        {
                            Ui.Frame
                            {
                                w = 350,
                                h = 232,

                                Ui.Text
                                {
                                    margin = { top = 0 },
                                    hAlign = Ui.H.Center,
                                    color = 0xFFFFFF,
			                        font = { "medium.ttf", 18 },
			                        text = "loc@UI_TEXT_PUBLISH_TEARDOWN_PREVIEW",
                                },

		                        Ui.Rect
		                        {
                                    id = "previewId",
			                        w = 350,
                                    h = 200,
                                    margin = { top = 32 },
                                    color = {1, 1, 1, 1},
                                    cornerRadius = 8,
		                        },

				                Ui.Text
				                {
					                id = "noPreviewNote",
                                    margin = { top = 122 },
					                hAlign = Ui.H.Center,
					                font = { "medium.ttf", 18 },
					                color = {1, 1, 0.5},
					                text = "loc@UI_TEXT_NO_PREVIEW",

					                onPreDraw = function(self)
						                ModManager.publishWarningText = "loc@UI_TEXT_NO_PREVIEW"
					                end
				                }
                            },

                            Ui.Frame
                            {
                                w = 200,
                                h = 232,
                                margin = { left = 20 },

                                Ui.Text
                                {
                                    margin = { top = 0 },
                                    hAlign = Ui.H.Center,
                                    color = 0xFFFFFF,
			                        font = { "medium.ttf", 18 },
			                        text = "loc@UI_TEXT_PUBLISH_STEAM_PREVIEW",
                                },

		                        Ui.Rect
		                        {
                                    id = "previewSteamId",
			                        w = 200,
                                    h = 200,
                                    margin = { top = 32 },
                                    color = {1, 1, 1, 1},
                                    cornerRadius = 1,
                                    squareFormat = true,
		                        },

				                Ui.Text
				                {
					                id = "noPreviewNote2",
                                    margin = { top = 122 },
					                hAlign = Ui.H.Center,
					                font = { "medium.ttf", 18 },
					                color = 0xE54C4C,
					                text = "loc@UI_TEXT_NO_PREVIEW",
                                    wrapWidth = 180,

					                onPreDraw = function(self)
						                ModManager.publishErrorText = "loc@UI_TEXT_NO_PREVIEW"
					                end
				                }
                            },
                        },
                    },

					ModManager.ValidatedText
					{
						id = "modName",
                        margin = { top = 4 },
						font = { "bold.ttf", 25 },
                        color = {1, 1, 0.5},
						text = "MOD TITLE",
						errorText = "loc@UI_TEXT_NAME_NOT",
						disableWildcards = true,
                        uniformHeight = true,
                        truncateWidth = 305,
					},

                    Ui.Frame
                    {
                        w = 570,
                        h = 24,

                        Ui.HorizontalLayout
                        {
                            margin = { top = 14 },
                            Ui.Text
                            {
                                id = "modBy",
                                color = 0xACACAC,
                                font = { "medium.ttf", 20 },
                                uniformHeight = true,
								text = GetTranslatedStringByKey("UI_TEXT_AUTHOR") .. ": ",
                            },

							ModManager.ValidatedText
                            {
								id = "modAuthor",
					            font = { "medium.ttf", 20 },
								text = "",
                                uniformHeight = true,
								errorText = "loc@UI_TEXT_AUTHOR_NOT",
								color = 0xFFFFFF,
                            },
                        },
                    },

                    Ui.Frame
                    {
                        w = 570,
                        h = 24,
                        adaptSize = Ui.Adapt.Height,

                        Ui.HorizontalLayout
                        {
                            margin = { top = 25 },
                            Ui.Text
                            {
                                id = "workshopId",
                                color = 0xACACAC,
                                font = { "medium.ttf", 20 },
                                uniformHeight = true,
								text = GetTranslatedStringByKey("loc@UI_TEXT_PUBLISH_STEAM_ID")..": ",
                            },

                            Ui.Text
                            {
								id = "steamId",
					            font = { "medium.ttf", 20 },
                                uniformHeight = true,
								color = 0xFFFFFF,
                                uniformHeight = true,
                                wrapWidth = 480,
								text = "",
                            },
                        },
                    },

                    Ui.ScrollableArea
                    {
                        margin = { top = 10 },
                        id = "descriptionArea",
                        w = 570 - 17,
                        h = 448,

                        Ui.VerticalLayout
                        {
                            Ui.Frame
                            {
                                w = 570 - 17,
                                h = 0,
                                margin = { top = 5 },

                                Ui.Text
                                {
                                    text = "loc@UI_TEXT_TAGS",
                                    color = 0xACACAC,
                                    font = { "medium.ttf", 20 },
                                },

                                Ui.Frame
                                {
                                    id = "tagsId",
                                    info = {},

                                    onPreDraw = function(self)
                                        self:clear()

                                        local y = -5
                                        local x = 54
                                        for i=1, #self.info.tags do
                                            local item = Ui.TagFrame{text = self.info.tags[i]}

                                            local ww = item:getWidth()
                                            if x + ww > 570 - 20 then
                                                x = 0
                                                y = y + 6 + item.h
                                            end

                                            item.margin.left = x
                                            item.margin.top = y
                                            x = x + 6 + ww
                                            self:append(item)
                                        end
                                        self.h = y + 30 + 5
                                        self.parent.h = self.h
                                    end,
                                },
                            },

							ModManager.ValidatedText
							{
								id = "modDesc",
                                margin = { top = 10 },
								color = 0xACACAC,
                                font = { "medium.ttf", 20 },
								errorText = "loc@UI_TEXT_DESCRIPTION_NOT",
                                wrapWidth = 570 - 15,
								text = "Description",
							}
                        },
                    },

                    onPreDraw = function(self)
                        local area = self:findById("descriptionArea")
                        self._lastSizeUpdate = -1
                        local _, hh = self:getSize()
                        self._lastSizeUpdate = -1
                        area.h = 5 + area.h + (self.parent.h - hh)
                    end,
                },
            },
        },

        Ui.Rect
        {
            margin = { left = 20, top = 672 },
            color = 0x878787,
            w = 610,
            h = 2,
        },

        Teardown.Stepper
        {
            id = "visStepper",
            w = 610,
            h = 24,
            label = "loc@UI_TEXT_VISIBILITY",
            fieldWidth = 275,
			margin = {left = 20, top = 686},
            params =
            {
                values =
                {
                    ModManager.PublishVisibility.toString(ModManager.PublishVisibility.Public),
                    ModManager.PublishVisibility.toString(ModManager.PublishVisibility.Friends),
                    ModManager.PublishVisibility.toString(ModManager.PublishVisibility.Private),
                    ModManager.PublishVisibility.toString(ModManager.PublishVisibility.Unlisted),
                },
                cyclic = false,
            },

	        onValueChanged = function(self)
                SetInt("mods.publish.visibility", ModManager.PublishVisibility.Public + self.params.index - 1)
	        end,
        },

        Teardown.GenericButton
        {
            w = 295,
            h = 40,
            margin = { left = 20, bottom = 20 },
            fontSize = 27,
            textColor = {1,1,1,1},
            hAlign = Ui.H.Left,
            vAlign = Ui.V.Bottom,
            overflowHandling = Teardown.Button.TextOverflow.Truncate,
            text = "loc@UI_BUTTON_BACK",

            onPressed = function(self)
                self.parent.parent:hide()
            end,
        },

        Teardown.GenericButton
        {
            id = "publishBtn",
            w = 295,
            h = 40,
            margin = { right = 20, bottom = 20 },
            fontSize = 27,
            textColor = {1,1,1,1},
            hAlign = Ui.H.Right,
            vAlign = Ui.V.Bottom,
            overflowHandling = Teardown.Button.TextOverflow.Truncate,
            text = "loc@UI_BUTTON_PUBLISH",

            onPressed = function(self)
                SetInt("mods.publish.workshop", ModManager.PublishWorkshop.Steam)
                Command("mods.publishupload")
                ModManager.PublishWindow.ProgressWindow:show()
            end,
        },
    },

	onShow = function(self)
		Command("mods.publishbegin", ModManager.selectedMod.id)
		
		local modKey = "mods.available."..ModManager.selectedMod.id

		local previewPath = "RAW:"..GetString(modKey .. ".previewimage")
		local hasPreview = UiHasImage(previewPath)
		self.previewId.fillImagePath = hasPreview and previewPath or nil
		self.noPreviewNote.visible = not hasPreview
        self.previewId.color = hasPreview and {1, 1, 1, 1} or {0, 0, 0, 0.4}

		previewPath = "RAW:"..GetString(modKey .. ".path").."/preview.jpg"
		hasPreview = UiHasImage(previewPath)
		self.previewSteamId.fillImagePath = hasPreview and previewPath or nil
        self.previewSteamId.color = hasPreview and {1, 1, 1, 1} or {0, 0, 0, 0.4}
		self.noPreviewNote2.visible = not hasPreview

		if not ModManager.selectedMod.detailedInfo then
			return
		end

		local mod = ModManager.selectedMod
		local info = mod.detailedInfo

		self.modName.defaultText = GetString("mods.publish.name")
		self.modAuthor.defaultText = info.author
        self.modDesc.defaultText = GetString("mods.publish.description")

        self.tagsId.info.tags = splitString(info.tags, ",")

        local canvas = UiCanvasSize()
        local safeCanvas = UiSafeCanvasSize()
        local dx = (canvas.w - safeCanvas.w) / 2
        local dy = (canvas.h - safeCanvas.h) / 2

        self.x = (safeCanvas.w - self.w) / 2 + dx
        self.y = (safeCanvas.h - self.h) / 2 + dy
    end,

	canHide = function(self)
		return GetString("mods.publish.state") ~= "uploading"
	end,

	onClose = function(self)
		Command("mods.publishend")
        self.visStepper.params.index = 1
	end,

    onPreDraw = function(self)
		ModManager.publishErrorText = GetString("mods.publish.message")
		if not ModManager.publishError then
			ModManager.publishWarningText = GetString("mods.publish.warning")
		else
			ModManager.publishWarningText = ""
		end

        local state = GetString("mods.publish.state")
		local steamId = GetString("mods.publish.id")
        local canPublish = (state == "ready" or state == "failed") and not ModManager.publishError
        local update = steamId ~= "" and steamId ~= "0"

        if ModManager.publishError and state ~= "ready" then
            self.steamId.text = ModManager.publishErrorText
            self.steamId.color = 0xE54C4C
        else
            self.steamId.text = update and steamId or ""
            self.steamId.color = {1, 1, 1}
        end

        self.publishBtn.disabled = not canPublish
        self.publishBtn.text = update and "loc@CAPTION_PUBLISH_UPDATE" or "loc@CAPTION_PUBLISH"

        if state == "uploading" then
        else
            if state == "done" and not update then
            	self.publishBtn.text = "loc@UI_BUTTON_DONE"
            	self.publishBtn.onPressed = function(self)
            		self.root:hide()
            	end
            end
        end
    end,

	onPostDraw = function(self)
		ModManager.publishError = ModManager.publishErrorText ~= ""
	end
}


ModManager.PublishWindow.ProgressWindow = Ui.Window
{
    x = 0,
    y = 0,
    w = 520,
    h = 181,
    ignoreNavigation = false,
    interactable = true,
    blur = true,
    modal = true,
    allowHide = false,
    animator = { playTime = 0.25, curveType = Ui.AnimationCurves.Cosine },
    isError = false,

    Ui.Frame
    {
        resizeToParent = true,

        Ui.Rect
        {
            resizeToParent = true,
            cornerRadius = 16,
            color = {0, 0, 0, 0.75},
        },

        Ui.VerticalLayout
        {
            resizeToParent = true,

            Ui.Text
            {
                id = "titleId",
                margin = {top = 10},
                font = { "medium.ttf", 30 },
                color = {1, 1, 1},
                hAlign = Ui.H.Center,
		        uniformHeight = true,
                text = "",
            },

            Ui.Rect
            {
                w = 480,
                h = 2,
                margin = { top = 4 },
				hAlign = Ui.ContentLayout.Horizontal.Center,
                color = 0x878787,
            },

            Ui.Text
            {
                id = "percentage",
                margin = {top = 0},
                font = { "medium.ttf", 22 },
                color = {1, 1, 1},
                hAlign = Ui.H.Center,
		        uniformHeight = true,
                text = "",

                onPreDraw = function(self)
                    local state = GetString("mods.publish.state")
                    local progress = 0
                    if state == "uploading" then
                        progress = math.clamp(GetFloat("mods.publish.progress"), 0.1, 0.9)
                    elseif state == "done" then
                        progress = 1
                    end
				    self.text = string.format("%i%%", 100 * progress)
                end,
            },

            Ui.Frame
            {
                id = "progressbarId",
                w = 480,
                h = 17,
                margin = { left = 20, top = 5 },

                Ui.Rect
                {
                    resizeToParent = true,
                    cornerRadius = 8,
                    color = {1, 1, 1, 0.2},
                },

                Ui.Rect
                {
                    w = 100,
                    h = 13,
                    cornerRadius = 6,
                    color = {1, 1, 0.5, 1},
                    margin = { left = 2, top = 2 },

                    onPreDraw = function(self)
                        local state = GetString("mods.publish.state")
                        if state == "uploading" then
                            local progress = math.clamp(GetFloat("mods.publish.progress"), 0.1, 0.9)
                            self.w = 480 * progress
                        elseif state == "done" then
                            self.w = 480
                        else
                            self.w = 0
                        end
                    end,
                },
            },

            Ui.Text
            {
                id = "errorTextId",
                margin = { left = 20, right = 20, top = 10 },
                font = { "medium.ttf", 20 },
                color = 0xE54C4C,
                hAlign = Ui.H.Center,
                wrapWidth = 480,
                visible = false,
                text = "",
            },
        },

        Teardown.GenericButton
        {
            w = 230,
            h = 38,
            hAlign = Ui.H.Center,
            vAlign = Ui.V.Bottom,
            margin = {bottom = 20},
            fontSize = 27,
            textColor = {1,1,1,1},
            text = Ui.bind():call(
                function (self)
		            local state = GetString("mods.publish.state")

                    if self.root.isError then
                        self.text = GetTranslatedStringByKey("loc@UI_BUTTON_OK")
                    elseif state == "uploading" then
                        self.text = GetTranslatedStringByKey("loc@UI_BUTTON_CANCEL")
                    elseif state == "done" then
                        self.text = GetTranslatedStringByKey("loc@UI_BUTTON_DONE")
                    end
                end),

            onPressed = function(self)
		        local state = GetString("mods.publish.state")
		        if state == "uploading" then
			        Command("mods.publishcancel")
                end
                self.root:hide()
            end,
        },
    },

    onPreDraw = function(self)
        local state = GetString("mods.publish.state")
        if not self.isError and state == "ready" and ModManager.publishError then
            self.isError = true

            self.progressbarId.visible = false
            self.errorTextId.visible = true
            self.errorTextId.text = ModManager.publishErrorText
        end

        self.titleId.text = ""
        if self.isError then
            self.titleId.text = GetTranslatedStringByKey("loc@UI_TEXT_PUBLISH_UPLOAD_FAILED")
        elseif state == "uploading" then
            self.titleId.text = GetTranslatedStringByKey("loc@UI_TEXT_UPLOADING").."..."
        elseif state == "done" then
            self.titleId.text = GetTranslatedStringByKey("loc@UI_TEXT_PUBLISH_UPLOAD_COMPLETE")
        end

        self.percentage.visible = not self.isError
    end,

    onShow = function(self)
        self.isError = false
        self.errorTextId.visible = false
        self.progressbarId.visible = true
        self.errorTextId.text = ""
    
        local canvas = UiCanvasSize()
        local safeCanvas = UiSafeCanvasSize()
        local dx = (canvas.w - safeCanvas.w) / 2
        local dy = (canvas.h - safeCanvas.h) / 2

        self.x = (safeCanvas.w - self.w) / 2 + dx
        self.y = (safeCanvas.h - self.h) / 2 + dy
    end,
}


function createGameModeListItem(obj)
	local frame = Ui.Frame
	{
		text = "",
		isValid = false,

		onCreate = function (self)
			self.label = self:findById("mode")
		end,

		onPressed = function(self)
			if self.isValid then
				if self.root.selectedGameMode ~= self.modeId then
					self.root.selectedGameMode = self.modeId
				end
			end
		end,
		
		Ui.Rect
		{
			resizeToParent = true,
			cornerRadius = 4,
			
			onPreDraw = function(self)
				if self.drawState.hovered and self.parent.isValid then
					self.color = { 1, 1, 1, 0.15}
					self.parent.label.color = {1,1,0.5,1}
				else
					self.color = {0, 0, 0, 0}
					self.parent.label.color = {1,1,1,1}
				end
			end
		},
		
		Ui.Text
		{
			id = "mode",
			hAlign = Ui.ContentLayout.Horizontal.Left,
			vAlign = Ui.ContentLayout.Vertical.Middle,
			font = { "medium.ttf", 20 },
			text = Ui.bind().parent.text,
			color = 0xFFFFFF,
			margin = { left = 6},
		},

		Ui.Frame
		{
			w = 30,
			h = 30,
			hAlign = Ui.ContentLayout.Horizontal.Right,
			vAlign = Ui.ContentLayout.Vertical.Middle,
			margin = { right = 6},

			Ui.RectOutline
			{
				w = 22,
				h = 22,
				hAlign = Ui.ContentLayout.Horizontal.Center,
				vAlign = Ui.ContentLayout.Vertical.Middle,
				color = 0x878787,
				cornerRadius = 11,
				thickness = 2,
				visible = Ui.bind().parent.parent.isValid,
			},

			Ui.Rect
			{
				w = 12,
				h = 12,
				hAlign = Ui.ContentLayout.Horizontal.Center,
				vAlign = Ui.ContentLayout.Vertical.Middle,
				color = 0x878787,
				cornerRadius = 6,
				visible = Ui.bind():call( function(self) return self.parent.parent.isValid and self.root.selectedGameMode == self.parent.parent.modeId end),
			},
		}
	}
	
	return frame:new(obj)
end

function fillGameModeList(list)
	list:clear()
	
	local gameModeMods = {}
	
	local id = ModManager.selectedMod.id
	if HasKey("gamemodes."..id) then
		gameModeMods[#gameModeMods+1] = id
	end
	
	local mods = ListKeys("mods.available")
	for i = 1, #mods do
		local modId = mods[i]
		if GetBool("mods.available."..modId..".active") and GetBool("mods.available."..modId..".gamemode") then
			gameModeMods[#gameModeMods+1] = modId
		end
	end
	
	local availableGameModes = {}
	for i = 1, #gameModeMods do
		local gameModes = ListKeys("gamemodes."..gameModeMods[i])
		for j = 1, #gameModes do
			availableGameModes[#availableGameModes+1] = gameModeMods[i].."."..gameModes[j]
		end
	end
	
	local num = 1
	list:append(createGameModeListItem{w=378, h=32, text = "loc@UI_TEXT_NO_GAME_MODE", isValid = true, modeId = ""})

	for i=1, #availableGameModes do
		local txt = GetString("gamemodes."..availableGameModes[i]..".name")
		list:append(createGameModeListItem{w=378, h=32, text = txt, isValid = true, modeId = availableGameModes[i]})
		num = num + 1
	end
	for i=1, 10-num do
		list:append(createGameModeListItem{w=378, h=32})
	end
end

function createPlayModeListItem(obj)
	local frame = Ui.Frame
	{
		text = "",
		isValid = false,

		onCreate = function (self)
			self.label = self:findById("mode")
		end,
		
		onPressed = function(self)
			if self.isValid then
				self.root.selectedPlayMode = self.modeId
				SetInt("options.mods.playmode", self.modeId)
			end
		end,
		
		Ui.Rect
		{
			resizeToParent = true,
			cornerRadius = 4,
			
			onPreDraw = function(self)
				if self.drawState.hovered and self.parent.isValid then
					self.color = { 1, 1, 1, 0.15 }
					self.parent.label.color = {1, 1, 0.5, 1}
				else
					self.color = { 0, 0, 0, 0}
					self.parent.label.color = {1, 1, 1, 1}
				end
			end
		},
		
		Ui.Text
		{
			id = "mode",
			hAlign = Ui.ContentLayout.Horizontal.Left,
			vAlign = Ui.ContentLayout.Vertical.Middle,
			font = { "medium.ttf", 20 },
			text = Ui.bind().parent.text,
			color = 0xFFFFFF,
			margin = { left = 6},
		},

		Ui.Frame
		{
			w = 30,
			h = 30,
			hAlign = Ui.ContentLayout.Horizontal.Right,
			vAlign = Ui.ContentLayout.Vertical.Middle,
			margin = {right = 6},

			Ui.RectOutline
			{
				w = 22,
				h = 22,
				hAlign = Ui.ContentLayout.Horizontal.Center,
				vAlign = Ui.ContentLayout.Vertical.Middle,
				color = 0x878787,
				cornerRadius = 11,
				thickness = 2,
				visible = Ui.bind().parent.parent.isValid,
			},

			Ui.Rect
			{
				w = 12,
				h = 12,
				hAlign = Ui.ContentLayout.Horizontal.Center,
				vAlign = Ui.ContentLayout.Vertical.Middle,
				color = 0x878787,
				cornerRadius = 6,
				visible = Ui.bind():call( function(self) return self.parent.parent.isValid and self.root.selectedPlayMode == self.parent.parent.modeId end),
			},
		}
	}
	return frame:new(obj)
end

function fillPlayModeList(list)
	list:clear()
	local num = 0
	
	local playMode = ModManager.PlayMode.OnePlayerLocal
	while playMode <= ModManager.PlayMode.Count do
		local txt = ModManager.PlayMode.toString(playMode)
		list:append(createPlayModeListItem{w=400, h=32, text = txt, isValid = true, modeId = playMode})
		playMode = playMode + 1
	end
end

function startSelectedLevel(mod, gameModeId, playMode)

	local layers = GetString("gamemodes."..gameModeId..".layers")
	local mission = layers ~= "" and GetString("gamemodes."..gameModeId..".mission") or ""
	mission = mission ~= "" and mission or nil

	if mod.isMultiplayer then
		if playMode == ModManager.PlayMode.OnePlayerLocal then
			saveAndStartModLevelWithGameMode(mod.id, layers, gameModeId, "", mission)
		elseif playMode == ModManager.PlayMode.TwoPlayerLocal then
			Command("mods.testplay", 2, mod.id, layers, gameModeId)
		elseif playMode == ModManager.PlayMode.FourPlayerLocal then
			Command("mods.testplay", 4, mod.id, layers, gameModeId)
		end
	else
		saveAndStartModLevelWithGameMode(mod.id, layers, gameModeId, "", mission)
	end
end

ModManager.PlayOptionsDialogGameModePlayMode = Ui.Window
{
	w = 440,
	h = 532,

	onTop = true,
	
	animator = 
	{ 
		playTime = 0.1,
	},
	
	Ui.Frame
	{	
		resizeToParent = true,

		Ui.Rect
		{
			resizeToParent = true,
			cornerRadius = 16,
			color = {0,0,0,0.75},
		},
		
		Ui.VerticalLayout
		{
			margin = { left = 20, top = 20, right = 20, bottom = 20 },
			padding = 10,
			vAlign = Ui.ContentLayout.Vertical.Top,
			hAlign = Ui.ContentLayout.Horizontal.Center,
			
			Ui.Text
			{
				vAlign = Ui.ContentLayout.Vertical.Middle,
				hAlign = Ui.ContentLayout.Horizontal.Center,
				font = { "bold.ttf", 30 },
				text = "loc@UI_PLAY_OPTIONS_TITLE",
				
			},
			
			Ui.Rect
			{
				w = 400,
				h = 2,
				vAlign = Ui.ContentLayout.Vertical.Top,
				hAlign = Ui.ContentLayout.Horizontal.Center,
				color = 0x878787,
			},

			Ui.VerticalLayout
			{
				margin = {top = 5},
				padding = 20,

				Ui.VerticalLayout
				{
					padding = 10,

					Ui.Text
					{
						vAlign = Ui.ContentLayout.Vertical.Middle,
						hAlign = Ui.ContentLayout.Horizontal.Center,
						font = { "bold.ttf", 22 },
						text = "loc@UI_PLAY_OPTIONS_PLAY_MODE_TITLE",
						color = 0xACACAC,
					},

					Ui.Frame
					{
						w = 400,
						h = 108,
						
						Ui.Rect
						{
							resizeToParent = true,
							color = {1,1,1,0.1},
							cornerRadius = 4,
						},

						Ui.VerticalList
						{
							id = "playModeList",
							w = 400,
							h = 108,
							showScrollbar = false,
							selectedPlayMode = ModManager.PlayMode.OnePlayerLocal,
							state = 
							{
								itemsPadding = 6,
								scrollbarOffset = 0,
								holdFocusOnListEnd = true,
							}
						},
					},
				},

				Ui.VerticalLayout
				{
					padding = 10,

					Ui.Text
					{
						vAlign = Ui.ContentLayout.Vertical.Middle,
						hAlign = Ui.ContentLayout.Horizontal.Center,
							
						font = { "bold.ttf", 22 },
						text = "loc@UI_PLAY_OPTIONS_GAME_MODE_TITLE",
						color = 0xACACAC,
					},

					Ui.Frame
					{
						w = 400,
						h = 184,

						Ui.Rect
						{
							w = 378,
							h = 184,
							color = {1,1,1,0.1},
							cornerRadius = 4,
						},

						Ui.VerticalList
						{
							id = "gameModeList",
							w = 400,
							h = 184,

							selectedGameMode = "",
								
							state = 
							{
								itemsPadding = 6,
								scrollbarOffset = -18,
								holdFocusOnListEnd = true,

								background = 
								{
									w = 18,
									h = 184,
									color = {1, 1, 1, 0.15},
									cornerRadius = 4,

									draw = function(self)
										UiPush()
											UiColor(unpack(self.color))
											UiRoundedRect(self.w, self.h, self.cornerRadius)
										UiPop()

										UiPush()
											UiTranslate(4, 4)
											UiColor(0, 0, 0, 0.4)
											UiRoundedRect(self.w - 8, self.h - 8, self.cornerRadius - 1)
										UiPop()
									end,
								},

								thumb = 
								{ 
									w = 6, 
									color = {1, 1, 1, 1},
									cornerRadius = 3,
									offset = { 6, 6 },

									draw = function(self)
										UiPush()
											UiColor(1, 1, 1)
											UiRoundedRect(self.w, self.h - 2 * self.offset[2], 2)
										UiPop()
									end,
								},
								
							},
						},
					}
				},
			},

			Teardown.GenericButton
			{
				id = "play",
				w = 175,
				h = 40,
				margin = {top = 10},
				hAlign = Ui.ContentLayout.Horizontal.Center,
				text = "loc@UI_PLAY_OPTIONS_START",
					
				textColor = {1,1,1,1},
				fillColor = rgbPack(143,223,168,102),
					
				onPressed = function(self)
					startSelectedLevel(ModManager.selectedMod, self.root.gameModeList.selectedGameMode, self.root.playModeList.selectedPlayMode)
					self.root:hide()
				end
			},
		},
	},
	
	onCreate = function(self)
		self.back = self:findById("back")
		self.play = self:findById("play")
		self.playModeList = self:findById("playModeList")
		self.gameModeList = self:findById("gameModeList")
		
		self.playModeList.selectedPlayMode = GetInt("options.mods.playmode")
	end,
	
	onShow = function(self)
		local canvas = UiCanvasSize()
		self.x = canvas.w / 2 - self.w / 2
		self.y = canvas.h / 2 - self.h / 2
		
		if self.playModeList ~= nil then
			fillPlayModeList(self.playModeList)
		end
		
		if self.gameModeList ~= nil then
			fillGameModeList(self.gameModeList)
		end
	end
}

ModManager.PlayOptionsDialogGameMode = Ui.Window
{
	w = 440,
	h = 320,

	onTop = true,
	
	animator = 
	{ 
		playTime = 0.1,
	},
	
	Ui.Frame
	{	
		resizeToParent = true,

		Ui.Rect
		{
			resizeToParent = true,
			cornerRadius = 16,
			color = {0,0,0,0.75},
		},
		
		Ui.VerticalLayout
		{
			margin = { left = 20, top = 20, right = 20, bottom = 20 },
			padding = 10,
			vAlign = Ui.ContentLayout.Vertical.Top,
			hAlign = Ui.ContentLayout.Horizontal.Center,

			Ui.VerticalLayout
			{
				margin = {top = 5},
				padding = 20,

				Ui.VerticalLayout
				{
					padding = 10,

					Ui.Text
					{
						vAlign = Ui.ContentLayout.Vertical.Middle,
						hAlign = Ui.ContentLayout.Horizontal.Center,
							
						font = { "bold.ttf", 22 },
						text = "loc@UI_PLAY_OPTIONS_GAME_MODE_TITLE",
						color = 0xACACAC,
					},

					Ui.Frame
					{
						w = 400,
						h = 184,

						Ui.Rect
						{
							w = 378,
							h = 184,
							color = {1,1,1,0.1},
							cornerRadius = 4,
						},

						Ui.VerticalList
						{
							id = "gameModeList",
							w = 400,
							h = 184,

							selectedGameMode = "",
								
							state = 
							{
								itemsPadding = 6,
								scrollbarOffset = -18,
								holdFocusOnListEnd = true,

								background = 
								{
									w = 18,
									h = 184,
									color = {1, 1, 1, 0.15},
									cornerRadius = 4,

									draw = function(self)
										UiPush()
											UiColor(unpack(self.color))
											UiRoundedRect(self.w, self.h, self.cornerRadius)
										UiPop()

										UiPush()
											UiTranslate(4, 4)
											UiColor(0, 0, 0, 0.4)
											UiRoundedRect(self.w - 8, self.h - 8, self.cornerRadius - 1)
										UiPop()
									end,
								},

								thumb = 
								{ 
									w = 6, 
									color = {1, 1, 1, 1},
									cornerRadius = 3,
									offset = { 6, 6 },

									draw = function(self)
										UiPush()
											UiColor(1, 1, 1)
											UiRoundedRect(self.w, self.h - 2 * self.offset[2], 2)
										UiPop()
									end,
								},
								
							},
						},
					}
				},
			},

			Teardown.GenericButton
			{
				id = "play",
				w = 175,
				h = 40,
				margin = {top = 10},
				hAlign = Ui.ContentLayout.Horizontal.Center,
				text = "loc@UI_PLAY_OPTIONS_START",
				onPressed = function(self)
					startSelectedLevel(ModManager.selectedMod, self.root.gameModeList.selectedGameMode, ModManager.PlayMode.OnePlayerLocal)
					self.root:hide()
				end
			},
		},
	},
	
	onCreate = function(self)
		self.play = self:findById("play")
		self.gameModeList = self:findById("gameModeList")
	end,
	
	onShow = function(self)
		local canvas = UiCanvasSize()
		self.x = canvas.w / 2 - self.w / 2
		self.y = canvas.h / 2 - self.h / 2
		
		if self.gameModeList ~= nil then
			fillGameModeList(self.gameModeList)
		end
	end
}

ModManager.PlayOptionsDialogPlayMode = Ui.Window
{
	w = 440,
	h = 244,

	onTop = true,
	
	animator = 
	{ 
		playTime = 0.1,
	},
	
	Ui.Frame
	{	
		resizeToParent = true,

		Ui.Rect
		{
			resizeToParent = true,
			cornerRadius = 16,
			color = {0,0,0,0.75},
		},
		
		Ui.VerticalLayout
		{
			margin = { left = 20, top = 20, right = 20, bottom = 20 },
			padding = 10,
			vAlign = Ui.ContentLayout.Vertical.Top,
			hAlign = Ui.ContentLayout.Horizontal.Center,

			Ui.VerticalLayout
			{
				margin = {top = 5},
				padding = 20,

				Ui.VerticalLayout
				{
					padding = 10,

					Ui.Text
					{
						vAlign = Ui.ContentLayout.Vertical.Middle,
						hAlign = Ui.ContentLayout.Horizontal.Center,
						font = { "bold.ttf", 22 },
						text = "loc@UI_PLAY_OPTIONS_PLAY_MODE_TITLE",
						color = 0xACACAC,
					},

					Ui.Frame
					{
						w = 400,
						h = 108,
						
						Ui.Rect
						{
							resizeToParent = true,
							color = {1,1,1,0.1},
							cornerRadius = 4,
						},

						Ui.VerticalList
						{
							id = "playModeList",
							w = 400,
							h = 108,
							showScrollbar = false,
							selectedPlayMode = ModManager.PlayMode.OnePlayerLocal,
							state = 
							{
								itemsPadding = 6,
								scrollbarOffset = 0,
								holdFocusOnListEnd = true,
							}
						},
					},
				},
			},

			Teardown.GenericButton
			{
				id = "play",
				w = 175,
				h = 40,
				margin = {top = 10},
				hAlign = Ui.ContentLayout.Horizontal.Center,
				text = "loc@UI_PLAY_OPTIONS_START",
					
				textColor = {1,1,1,1},
				fillColor = rgbPack(143,223,168,102),
					
				onPressed = function(self)
					startSelectedLevel(ModManager.selectedMod, "", self.root.playModeList.selectedPlayMode)
					self.root:hide()
				end
			},
		},
	},
	
	onCreate = function(self)
		self.play = self:findById("play")
		self.playModeList = self:findById("playModeList")
		self.playModeList.selectedPlayMode = GetInt("options.mods.playmode")
	end,
	
	onShow = function(self)
		local canvas = UiCanvasSize()
		self.x = canvas.w / 2 - self.w / 2
		self.y = canvas.h / 2 - self.h / 2
		
		if self.playModeList ~= nil then
			fillPlayModeList(self.playModeList)
		end
	end
}

