#include "script/player_characters.lua"
#include "ui_extensions.lua"

MP = {}

BuiltInCategoryMap = 
{
    Maps = 
    {
        {id = "builtin-splitfieldestate"  , category = "loc@UI_MULTIPLAYER_BROWSER_MAPS_WITH_GAMEMODES"},
        {id = "dlc-rally"                , category = "loc@UI_MULTIPLAYER_BROWSER_MAPS_WITH_GAMEMODES"},
        {id = "builtin-cratertown"        , category = "loc@UI_MULTIPLAYER_MAPS"},
        {id = "builtin-cullington"        , category = "loc@UI_CAMPAIGN_MAPS"},
        {id = "builtin-frustrum"          , category = "loc@UI_CAMPAIGN_MAPS"},
        {id = "builtin-hollowrockisland"  , category = "loc@UI_CAMPAIGN_MAPS"},
        {id = "builtin-islaestocastica"   , category = "loc@UI_CAMPAIGN_MAPS"},
        {id = "builtin-leechemicals"      , category = "loc@UI_CAMPAIGN_MAPS"},
        {id = "builtin-muratoribeach"     , category = "loc@UI_CAMPAIGN_MAPS"},
        {id = "builtin-quilezsecurity"    , category = "loc@UI_CAMPAIGN_MAPS"},
        {id = "builtin-evertidesmall"     , category = "loc@UI_CAMPAIGN_MAPS"},
        {id = "builtin-villagordon"       , category = "loc@UI_CAMPAIGN_MAPS"},
        {id = "builtin-westpointmarina"   , category = "loc@UI_CAMPAIGN_MAPS"},
        {id = "builtin-castle"            , category = "loc@UI_EXTRA_MAPS"},
        {id = "builtin-tillaggaryd"       , category = "loc@UI_EXTRA_MAPS"},
        {id = "builtin-motorpark"         , category = "loc@UI_EXTRA_MAPS"},
        {id = "builtin-simplehouse"       , category = "loc@UI_DEBUG_MAPS"},
    },

    Mods = 
    {
        {id = "builtin-mpclassics"  , category = "loc@UI_MULTIPLAYER_BROWSER_GAME_MODES"},
        {id = "builtin-bananabomb"  , category = "loc@UI_TEXT_TOOLS"},
        {id = "builtin-lasergun"    , category = "loc@UI_TEXT_TOOLS"},
        {id = "builtin-minigun"     , category = "loc@UI_TEXT_TOOLS"},
    },

    getMap = function(self, id)
        local v, i = tableFirst(self.Maps, function(it) return it.id == id end)
        return i, v ~= nil and v.category or nil
    end,

    getMod = function(self, id)
        local v, i = tableFirst(self.Mods, function(it) return it.id == id end)
        return i, v ~= nil and v.category or nil
    end,
}

function getGameModePreviewImage(modId, gamemodeId)
    local path = GetString("mods.available." .. modId .. ".path")

    local key = "gamemodes."..modId.."."..gamemodeId
    local previewPath = GetString(key .. ".preview")

    local relativePath = getModPreviewImageModPath(path, previewPath)
    local dlcPath = getDlcPreviewImagePath(modId, relativePath)

    return dlcPath ~= "" and dlcPath or relativePath
end

function getModPreviewImageRelativePath(previewPath)
    local relativePath = previewPath

    if string.sub(relativePath, 1, 4) == "RAW:" then
        relativePath = string.sub(relativePath, 5)
    end

    while string.sub(relativePath, 1, 1) == "/" do
        relativePath = string.sub(relativePath, 2)
    end

    return relativePath
end

function getDlcPreviewImagePath(modId, relativePath)
    if string.sub(modId, 1, 4) ~= "dlc-" or relativePath == "" then
        return ""
    end

    local dlcPath = "ui/dlcs/" .. modId .. "/" .. getModPreviewImageRelativePath(relativePath)
    return UiHasImage(dlcPath) and dlcPath or ""
end

function getMapPreviewImage(modId, mapId)
    local path = GetString("mods.available." .. modId .. ".path")

    local key = "maps."..modId.."."..mapId
    local previewPath = GetString(key .. ".preview")

    local relativePath = getModPreviewImageModPath(path, previewPath)
    local dlcPath = getDlcPreviewImagePath(modId, relativePath)

    return dlcPath ~= "" and dlcPath or relativePath
end

function getModPreviewImage(modId)
    local path = GetString("mods.available." .. modId .. ".path")
    local previewPath = GetString("mods.available." .. modId .. ".previewimage")

    local relativePath = getModPreviewImageModPath(path, previewPath)
    local dlcPath = getDlcPreviewImagePath(modId, relativePath)

    return dlcPath ~= "" and dlcPath or relativePath
end

function getModPreviewImageModPath(path, previewPath)
    local relativePath = previewPath

    if path ~= "" and previewPath ~= "" then
        local pathIndex = string.find(previewPath, path, 1, true)
        if pathIndex ~= nil then
            relativePath = string.gsub(previewPath, path, "", 1)
            if string.sub(relativePath, 1, 1) == "/" then
                relativePath = string.sub(relativePath, 2)
            end
        end
    end

    return relativePath
end

-- silences luau analyzer
MultiplayerMenu = _G["MultiplayerMenu"] or {}

function getCharacterIcon(character)
	local charInfo = gPlayerCharacters[character] or {}
	local img = charInfo.preview
	if not img and charInfo.parentCharId then
		img = gPlayerCharacters[charInfo.parentCharId].preview
	end

	if img then
		img = "level/menu/script/" .. img
	end
	return UiHasImage(img) and img or "menu/user_icon.png"
end

function getCharacterIcon_(character)
    local characterId = character--GetPlayerCharacter(character)
    local imagePath = GetString("characters."..characterId..".preview")
    if not UiHasImage(imagePath) then
        imagePath = "level/menu/script/avatarui/resources/preview_default.png"
        --imagePath = "ui/menu/user_icon.png"
    end
    return imagePath
end


function MP.PlayerFrameInPartyPrisonOption4(obj, userInfo, onSelected)
	local frame = Ui.Frame
	{
		w = 300,
		h = 70,
		userInfo = userInfo,
		_prevUserInfo = {},
		userName = "",

		Ui.ImageBox
		{
			id = "background",
			w = 300,
			h = 70,
			path = "common/box-solid-10.png",
			border = { width = 9, height = 9 },
			color = 0xFFFFFF22,

			onPreDraw = function (self)
				if self.parent.userInfo.isLocalUser then
					UiPush()
						UiColor(1, 1, 0.5)
						UiRoundedRectOutline(300, 70, 9, 2)
					UiPop()
				end

				if self.parent.drawState.hovered then
					self.color = 0xFFFFFF44
				else
					self.color = 0xFFFFFF22
				end
			end,

			onPressed = function(self)
				if not self.parent.userInfo.isLocalUser then
					if onSelected then
						onSelected()
					end
				end
			end
		},

		Ui.Rect
		{
			id = "avatar",
			w = 32,
			h = 32,
			fillImagePath = "menu/user_icon.png",
			cornerRadius = 6,
			margin = { left = 4, top = 4 },
			visible = Ui.bind().parent.isEmpty:bnot(),
		},

		Ui.Text
		{
			id = "title",
			font = { "bold.ttf", 20 },
			text = Ui.bind().parent.userName,
			color = 0xFFFFFF,
			margin = { left = 76, top = 10 },
		},

		Ui.Text
		{
			id = "status",
			font = { "medium.ttf", 16 },
			text = "",
			color = 0xFFFF7F,
			margin = { left = 75, top = 40 },
		},

		Ui.Image
		{
			id = "isReady",
			path = "ui/menu/multiplayer/is_ready.png",
			color = 0xFFFF7F,
			margin = { left = 253, top = 18 },
		},

		Ui.Object:new
		{
			id = "progressBar",
			w = 80,
			h = 16,
			t = 0.0,
			margin = { left = 210, top = 46 },

			draw = function (self)
				UiPush()
					UiAlign("left top")
					UiColor(0.3, 0.3, 0.3, 0.6)
					UiRoundedRect(self.w, self.h, 4)
					if self.t > 0 then
						UiTranslate(2, 1)
						local w = (self.w - 4) * self.t
						if w < 12 then w = 12 end
						local h = self.h - 2
						UiColor(0.5, 0.9, 0.4, 1)
						UiRoundedRect(w, h, 4)
					end
				UiPop()
			end
		},

		onPreDraw = function(self)
			local isReady = self:findById("isReady")
			self.progressBar.t = self.userInfo.syncProgress
			isReady.visible = self.userInfo.isModsLoaded
			self.progressBar.visible = not self.userInfo.isModsLoaded

			if self.userInfo.isLeader then
				self.status.text = self.userInfo.isLeader and GetTranslatedStringByKey("loc@UI_MULTIPLAYER_BROWSER_SESSION_LEADER") or ""
				self.status.color = self.userInfo.isLeader and 0x8FFF5B or 0xFFFFFF
			end

			if self._prevUserInfo.name ~= self.userInfo.name then
				local name = self.userInfo.name
				self.userName = (#name > 16) and (string.sub(name, 1, 16) .. "...") or name
			end

			if self._prevUserInfo.character ~= self.userInfo.character then
				self.avatar.fillImagePath = getCharacterIcon(self.userInfo.character)
			end

			self._prevUserInfo = self.userInfo

			local id = UiNavComponent(100, 20)
			local isInFocus = UiIsComponentInFocus(id)

			if isInFocus then
				self.background.color = 0xFFFFFF33
				if InputPressed("menu_accept") and not self.userInfo.isLocalUser then
					if onSelected then
						onSelected()
					end
				end
			else
				self.background.color = 0xFFFFFF22
			end
		end,
	}
	return frame
end

function MP.PlayerFrameInPartyPrisonOption3(obj, userInfo)
	local frame = Ui.Frame
	{
		w = 230,
		h = 70,
		userInfo = userInfo,
		_prevUserInfo = {},
		userName = "",

		Ui.ImageBox
		{
			id = "background",
			resizeToParent = true,
			path = "common/box-solid-10.png",
			border = { width = 9, height = 9 },
			color = {1, 1, 1, 0.13},

			onPreDraw = function (self)
				if self.parent.userInfo.isModsDownloaded then
					UiPush()
						UiColor(0.6, 1, 0.4)
						UiRoundedRectOutline(230, 70, 9, 2)
					UiPop()
				end
			end,
		},

		Ui.Rect
		{
			id = "avatar",
			w = 62,
			h = 62,
			fillImagePath = "menu/user_icon.png",
			cornerRadius = 6,
			margin = { left = 4, top = 4 },
			visible = Ui.bind().parent.isEmpty:bnot(),
		},

		Ui.Text
		{
			id = "title",
			font = { "medium.ttf", 20 },
			text = Ui.bind().parent.userName,
			color = 0xFFFFFF,
			margin = { left = 76, top = 10 },
		},

		Ui.Text
		{
			id = "role",
			font = { "medium.ttf", 16 },
			text = "",
			color = 0xFFFF7F,
			margin = { left = 76, top = 28 },
		},

		Ui.Text
		{
			id = "status",
			font = { "bold.ttf", 15 },
			text = GetTranslatedStringByKey("loc@UI_MULTIPLAYER_BROWSER_READY"),
			color = { 1, 1, 0.5 },
			margin = { left = 76, top = 48 },
		},

		Ui.Image
		{
			id = "isReady",
			path = "ui/menu/multiplayer/is_ready.png",
			color = 0xFFFF7F,
			margin = { left = 192, top = 34 },
		},

		Ui.Object:new
		{
			id = "progressBar",
			w = 145,
			h = 10,
			t = 0.0,
			margin = { left = 76, top = 54 },

			draw = function (self)
				UiPush()
					UiAlign("left top")
					UiColor(0.3, 0.3, 0.3, 0.6)
					UiRoundedRect(self.w, self.h, 2)
					if self.t > 0 then
						UiTranslate(2, 1)
						local w = (self.w - 4) * self.t
						if w < 12 then w = 12 end
						local h = self.h - 2
						UiColor(0.5, 0.9, 0.4, 1)
						UiRoundedRect(w, h, 2)
					end
				UiPop()
			end
		},

		onPreDraw = function(self)
			local role = self:findById("role")

			if self.userInfo.isLeader then
				role.text = self.userInfo.isLeader and GetTranslatedStringByKey("loc@UI_MULTIPLAYER_BROWSER_SESSION_LEADER") or ""
				role.color = self.userInfo.isLeader and 0x8FFF5B or 0xFFFFFF
			end

			if self._prevUserInfo.name ~= self.userInfo.name then
				local name = self.userInfo.name
				self.userName = (#name > 16) and (string.sub(name, 1, 16) .. "...") or name
			end

			if self._prevUserInfo.character ~= self.userInfo.character then
				self.avatar.fillImagePath = getCharacterIcon(self.userInfo.character)
			end

			self._prevUserInfo = self.userInfo

			self.status.visible = self.userInfo.isModsLoaded
			self.isReady.visible = self.userInfo.isModsLoaded
			self.progressBar.visible = not self.userInfo.isModsLoaded
			if self.userInfo.syncProgress then
				self.progressBar.t = self.userInfo.syncProgress
			end
		end,
	}
	return frame
end


ModMgr = {}

ModMgr.ModSource =
{
	BuiltIn    = 1,
	Expansion  = 2,
	Featured   = 3,
	Subscribed = 4,
	Modpacks   = 5,  -- Console only
}

ModMgr.Modpacks =
{
	{ id = "modpack1", name = "Mod Pack #1" },
	{ id = "modpack2", name = "Mod Pack #2" },
	{ id = "modpack3", name = "Mod Pack #3" },
	{ id = "modpack4", name = "Mod Pack #4" },
	{ id = "modpack6", name = "Mod Pack #6" },
}

-- Extract modpack name from a mod's path
-- Path format: "dlcs/modpackN/modname/..."
ModMgr.GetModpackFromPath = function(path)
	if path == nil or path == "" then
		return "builtin"
	end
	-- Check if it's a dlc modpack path
	local modpack = string.match(path, "dlcs/(modpack%d+)/")
	if modpack then
		return modpack
	end
	-- Otherwise it's a builtin mod
	return "builtin"
end

-- Get mods grouped by their modpack
ModMgr.GetModsGroupedByModpack = function(filterFn)
	local modInfos = ModMgr.GetMods()
	local modsByPack = {}
	
	for _, mod in ipairs(modInfos) do
		if filterFn == nil or filterFn(mod) then
			local path = GetString("mods.available." .. mod.id .. ".path")
			local packId = ModMgr.GetModpackFromPath(path)
			
			if modsByPack[packId] == nil then
				modsByPack[packId] = {}
			end
			table.insert(modsByPack[packId], mod)
		end
	end
	
	return modsByPack
end

ModMgr.Sort =
{
	Alphabetical    = 1,
	RecentUpdate    = 2,
	RecentSubscribe = 3,
	Count           = 3,

	toString = function(s)
		if ModMgr.Sort.Alphabetical == s then
			return GetTranslatedStringByKey("loc@UI_BUTTON_ALPHABETICAL")
		elseif ModMgr.Sort.RecentUpdate == s then
			return GetTranslatedStringByKey("loc@UI_BUTTON_RECENTLY_UPDATED")
		elseif ModMgr.Sort.RecentSubscribe == s then
			return GetTranslatedStringByKey("loc@UI_BUTTON_RECENTLY_SUBSCRIBED")
		end

		return GetTranslatedStringByKey("loc@UI_TEXT_UNKNOWN")
	end
}

ModMgr.FilteringType =
{
	Mods =
    {
		All      = 1,
		Enabled  = 2,
		Disabled = 3,

	    toString = function(f)
		    if ModMgr.FilteringType.Mods.All == f then
			    return GetTranslatedStringByKey("loc@UI_BUTTON_ALL")
		    elseif ModMgr.FilteringType.Mods.Enabled == f then
			    return GetTranslatedStringByKey("loc@UI_BUTTON_ENABLED")
		    elseif ModMgr.FilteringType.Mods.Disabled == f then
			    return GetTranslatedStringByKey("loc@UI_BUTTON_DISABLED")
            end
		    return GetTranslatedStringByKey("loc@UI_TEXT_UNKNOWN")
	    end
	},

    Tags =
    {
        None      = 0,
        Map       = 1,
        GameMode  = 2,
        Gameplay  = 3,
        Character = 4,
        Vehicle   = 5,
        Asset     = 6,
        Spawn     = 7,
        Tool      = 8,

	    toString = function(f, loc)
		    if ModMgr.FilteringType.Tags.Map == f then
			    return loc and GetTranslatedStringByKey("loc@MAP") or "Map"
		    elseif ModMgr.FilteringType.Tags.GameMode == f then
			    return loc and GetTranslatedStringByKey("loc@UI_GAMEMODE") or "GameMode"
		    elseif ModMgr.FilteringType.Tags.Gameplay == f then
			    return loc and GetTranslatedStringByKey("loc@UI_GAMEPLAY") or "Gameplay"
		    elseif ModMgr.FilteringType.Tags.Character == f then
			    return loc and GetTranslatedStringByKey("loc@UI_BUTTON_CHARACTER") or "Character"
		    elseif ModMgr.FilteringType.Tags.Vehicle == f then
			    return loc and GetTranslatedStringByKey("loc@UI_VEHICLE") or "Vehicle"
            elseif ModMgr.FilteringType.Tags.Asset == f then
			    return loc and GetTranslatedStringByKey("loc@UI_ASSET") or "Asset"
            elseif ModMgr.FilteringType.Tags.Spawn == f then
			    return loc and GetTranslatedStringByKey("loc@SPAWN") or "Spawn"
            elseif ModMgr.FilteringType.Tags.Tool == f then
			    return loc and GetTranslatedStringByKey("loc@UI_TEXT_TOOL") or "Tool"
		    end
		    return GetTranslatedStringByKey("loc@UI_TEXT_UNKNOWN")
	    end,

	    fromString = function(s)
            if s == "Map" then
                return ModMgr.FilteringType.Tags.Map
            elseif s == "GameMode" then
                return ModMgr.FilteringType.Tags.GameMode
            elseif s == "Gameplay" then
                return ModMgr.FilteringType.Tags.Gameplay
            elseif s == "Character" then
                return ModMgr.FilteringType.Tags.Character
            elseif s == "Vehicle" then
                return ModMgr.FilteringType.Tags.Vehicle
            elseif s == "Asset" then
                return ModMgr.FilteringType.Tags.Asset
            elseif s == "Spawn" then
                return ModMgr.FilteringType.Tags.Spawn
            elseif s == "Tool" then
                return ModMgr.FilteringType.Tags.Tool
            end
            return ModMgr.FilteringType.Tags.None
        end,
    },

    Misc =
    {
        Incompatible = 1,

	    toString = function(f)
		    if ModMgr.FilteringType.Misc.Incompatible == f then
			    return GetTranslatedStringByKey("loc@UI_MULTIPLAYER_BROWSER_SHOW_NON_MP_MODS")
		    end
		    return GetTranslatedStringByKey("loc@UI_TEXT_UNKNOWN")
	    end
    },
}

ModMgr.sectionHeaderItem = function(obj)
	local frame = Ui.Frame
	{
		w = 803,
		h = 32,
        text = "",
        isValid = false,
        isExpanded = true,
        numItems = 0,
        listOffset = 0,
        listIndex = 0,
	    sourceItems = {},
        iconRows = {},

		onCreate = function(self)
			self.header = self:findById("header")
			self.backgroundImage = self:findById("backgroundImage")
	        self.animator = Ui.CreateAnimator()
            self.animator.playTime = 0.1
            self.animator.curveType = Ui.AnimationCurves.Cosine
            self.animator:reset(1.0)
        end,

		onPreDraw = function(self)
            self.animator:__logicUpdate()
            self.isExpanded = self.numItems > 0 and self.isExpanded or false

            if self.listIndex > 0 and self.animator.isFinished then
	            self.parent.state:reset()
	            self.parent.state:addOffset(self.listIndex > 0 and self.listOffset or 0, true)
                self.listIndex = 0
            end
		end,

        toggleExpansion = function(self)
            self.isExpanded = not self.isExpanded
            if self.isExpanded then
                self.animator:playForward()
            else
                self.animator:playBackwards()
            end

            local list = self.parent
            self.listOffset = list.state:getOffset()
            self.listIndex = self._childIdx

            if self.isIconSection then
                for i=1, #self.iconRows do
                    self.iconRows[i].visible = self.isExpanded
                end
            elseif self.isListSection then
                for i=1, #self.sourceItems do
                    self.sourceItems[i].visible = self.isExpanded
                end
            end

            self.parent:initNavigation()
        end,

        setupNavigation = function(self, navMgr, prev, next)
            local node = navMgr:addObject(self, nil, nil, prev, next, nil, self.parent)
		    node.onNavPressed = function(self) self.object:toggleExpansion() end
            return node
        end,

		Ui.VerticalLayout
		{
            Ui.Frame
            {
				id = "header",
		        w = 803,
		        h = 32,

		        Ui.ImageBox
			    {
				    id = "backgroundImage",
				    resizeToParent = true,
				    path = "common/mod-selection-row_builtin.png",
				    color = 0xFFFFFF
			    },

			    Ui.Image
			    {
				    id = "symbol_expanded",
				    path = "common/arrow_down_header_ico.png",
				    color = 0xFFFFFF,
                    margin = { left = 12, top = 6 },
			    },
			    Ui.Image
			    {
				    id = "symbol_collapsed",
				    path = "common/arrow_right_header_ico.png",
				    color = 0xFFFFFF,
                    margin = { left = 12, top = 6 },
			    },

		        Ui.Text
		        {
			        id = "header",
			        font = { "bold.ttf", 22 },
				    text = Ui.bind().parent.parent.parent.text,
			        margin = { left = 46, top = 7 },
		        },

                Ui.HorizontalLayout
                {
		            hAlign = Ui.ContentLayout.Horizontal.Right,
			        margin = { right = 8 },

		            Ui.Text
		            {
			            id = "count",
			            font = { "medium.ttf", 22 },
				        text = "0",
			            margin = { top = 7 },
		            },
                },

                onPressed = function(self)
		            UiSound("common/click.ogg")
                    self.parent.parent:toggleExpansion()
                end,

			    onPreDraw = function(self)
                    self.backgroundImage.color = self.parent.parent.drawState.hovered and {0.8, 0.8, 0.8, 1} or {1, 1, 1, 1}
                    self.symbol_expanded.visible = self.parent.parent.isExpanded
                    self.symbol_collapsed.visible = not self.parent.parent.isExpanded
                    self.count.text = tostring(self.parent.parent.numItems)

                    local color = self.parent.parent.drawState.hovered and {1, 1, 0.5, 1} or {1, 1, 1, 1}
                    self.count.color = color
                    self.header.color = color
                    self.symbol_collapsed.color = color
                    self.symbol_expanded.color = color
                end,
            },
        },
	}
	return frame:new(obj)
end

ModMgr.SectionList = function(obj)
	local list = Ui.VerticalList
    {
        sections = {},
        sectionImagePath = "",
		state = 
		{
		    isShown = false,
			lerpSpeed = 30,
			itemsPadding = 2,
			scrollbarOffset = 4,
            forceShowScrollbar = true,

			background = 
			{ 
				w = 18,
				h = obj.h, 
				color = {1, 1, 1, 0.3},
				cornerRadius = 4,

			    draw = function(self)
			        UiPush()
		        	    UiColor(unpack(self.color))
			            UiRoundedRect(self.w, self.h, self.cornerRadius)
			        UiPop()

			        UiPush()
			            UiTranslate(4, 4)
		        	    UiColor(0, 0, 0, 0.8)
			            UiRoundedRect(self.w - 8, self.h - 8, self.cornerRadius - 1)
			        UiPop()
			    end,
			},

			thumb = 
			{ 
				w = 6, 
				color = {1, 1, 1, 0.6},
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

		onPreDraw = function(self)
		end,

        refresh = function(self)
            self:clear()
	        self.state:reset()

	        local filterCondition = function(item)
                -- misc
                if ModMgr.currentFilter.misc ~= ModMgr.FilteringType.Misc.Incompatible and not item.info.multiplayer then
                    return false
                end

                if not ModMgr.currentFilter.empty then
                    -- mods, only non-playable(no maps) mods
                    if (not item.info.playable and (ModMgr.currentFilter.mods == ModMgr.FilteringType.Mods.Enabled and not item.info:isActive()) or (ModMgr.currentFilter.mods == ModMgr.FilteringType.Mods.Disabled and item.info:isActive())) then
                        return false
                    end

                    -- tags
                    -- On console the tags in the registry are localized, so we need to compare against the localized string instead of the raw tag name
                    local isRunningOnConsole = IsRunningOnPlaystation() or IsRunningOnXbox()
                    if #ModMgr.currentFilter.tags > 0 and not tableContains(ModMgr.currentFilter.tags, function(it0) return tableContains(item.info.tags, function(it) return string.lower(it) == string.lower(ModMgr.FilteringType.Tags.toString(it0, isRunningOnConsole)) end) end) then
                        return false
                    end
                end

                return true
	        end

            local sortCondition = function(m1, m2)
                if ModMgr.currentSort == ModMgr.Sort.Alphabetical then
                    return string.lower(m1.info.name) < string.lower(m2.info.name)
                elseif ModMgr.currentSort == ModMgr.Sort.RecentUpdate then
                    return m1.info.steamtime > m2.info.steamtime
                elseif ModMgr.currentSort == ModMgr.Sort.RecentSubscribe then
                    return m1.info.subscribetime > m2.info.subscribetime
                end
                return false
            end

            local filterPredicate = function(sourceItems)
	            local filtered = tableFilter(sourceItems, filterCondition)
			    if ModMgr.currentSearch ~= "" then
                    local searchName = string.lower(ModMgr.currentSearch)
				    filtered = tableFilter(filtered, function(it) return string.find(string.lower(it.info.name), searchName) ~= nil end)
			    end
	            table.sort(filtered, sortCondition)
                return filtered
            end
            self:setupList(filterPredicate)
        end,

        setupList = function(self, predicate)
            for section in iter(self.sections) do
                local filtered = predicate ~= nil and predicate(section.sourceItems) or section.sourceItems

                section.numItems = #filtered
                section.visible = section.numItems > 0
                section.iconRows = {}

                if section.visible then
                    self:append(section)
                    if section.isIconSection then
                        local row = nil
                        for i=1, #filtered do
                            if (i % 5) == 1 then
                                row = ModMgr.IconRow{w = section.w, h = 8 + section.iconSize}
                                self:append(row)
                                table.insert(section.iconRows, row)
                            end
                            row.layout:append(filtered[i])
                        end
                        row.h = row.h + 8
                        row.margin.bottom = 8
                    elseif section.isListSection then
                        for i=1, #filtered do
                            self:append(filtered[i])
                        end
                    end
                end
            end

            self:initNavigation()
        end,

        initNavigation = function(self)
            local navMgr = self.root.navMgr
            local parentNode = navMgr:getNode(self)
            if parentNode ~= nil then
                local items = {}
                for i=1, #self.children do
                    if self.children[i].visible then
                        table.insert(items, self.children[i])
                    end
                end

                local list = self
                for i=1, #items do
                    local prev = i > 1 and items[i-1] or nil
                    local next = i < #items and items[i+1] or nil
                    if items[i].isIconRow then
                        items[i].listIndex = i
                    end
                    if items[i].setupNavigation then
                        local node = items[i]:setupNavigation(navMgr, prev, next)
                        local orgEnter = node.onNavEnter
		                node.onNavEnter = function(self)
                            list:scrollToItem(i, true)
                            if orgEnter ~= nil then
                                orgEnter()
                            end
                        end
                    end
                end

                parentNode.child = nil
                if #items > 0 then
                    parentNode.child = navMgr:getNode(items[1])
                end
            end
        end,

        createListSection = function(self, items, width, text, bgpath)
            local section = ModMgr.sectionHeaderItem{text = text, numItems = #items, isListSection = true}
            section.sourceItems = items
            section.w = width
            section.backgroundImage.path = bgpath or self.sectionImagePath
            section.visible = #items > 0
            return section
        end,

        createIconSection = function(self, items, numColumns, iconSize, width, text, bgpath)
            local section = ModMgr.sectionHeaderItem{text = text, numItems = #items, isIconSection = true, iconSize = iconSize}
            section.sourceItems = items
            section.backgroundImage.path = bgpath or self.sectionImagePath
            section.visible = #items > 0
            return section
        end,
    }
	return list:new(obj)
end


ModMgr.EmptyMode = { empty = true }
ModMgr.selectedMod = nil
ModMgr.selectedMap = nil
ModMgr.selectedGameMode = ModMgr.EmptyMode
ModMgr.selectedFeaturedMap = nil
ModMgr.selectedFeaturedMod = nil
ModMgr.hoveredMod = nil
ModMgr.hoveredMap = nil
ModMgr.syncSelected = false

ModMgr.EmptyFilter = { empty = true }
ModMgr.currentFilter = ModMgr.EmptyFilter
ModMgr.currentSort = ModMgr.Sort.Alphabetical
ModMgr.currentSearch = ""

ModMgr.setFilter = function(mods, tags, misc)
    ModMgr.currentFilter = {mods = mods, tags = tags, misc = misc}
end
ModMgr.resetFilter = function()
    ModMgr.currentFilter = ModMgr.EmptyFilter
end


ModMgr.selectMod = function(mod)
    ModMgr.selectedGameMode = ModMgr.EmptyMode
	if not mod then
		ModMgr.selectedMod = nil
        return
	end

	if ModMgr.selectedMod ~= mod then
	    ModMgr.selectedMod = mod
	    Command("mods.updateselecttime", mod.id)
	end
end

ModMgr.selectMap = function(map)
    ModMgr.selectedGameMode = ModMgr.EmptyMode
	if map == nil then
	    if ModMgr.selectedMap then
		    ModMgr.selectedMap = nil
            SetString("game.menu.mapid", "")
            SetString("game.menu.mapname", "")
        end
        return
	end
	if ModMgr.selectedMap ~= map then
	    ModMgr.selectedMap = map
        SetString("game.menu.mapid", map.id)
        SetString("game.menu.mapname", map.name)
	    Command("mods.updateselecttime", map.modId or map.id)
	end
end

ModMgr.GetModInfo = function(id)
    local key = "mods.available."..id
    local info =
    {
	    id            = id,
	    name          = GetString(key..".name"),
	    listname      = GetString(key..".listname"),
	    override      = GetBool(key..".override") and not GetBool(key..".playable"),
	    subscribetime = GetInt(key..".subscribetime"),
	    showbold      = GetBool(key..".showbold"),
	    playable      = GetBool(key..".playable"),
	    hasOptions    = GetBool(key..".options"),
	    tags          = splitString(GetString(key..".tags"), ","),
	    multiplayer   = GetBool(key..".multiplayer"),
        previewimage  = getModPreviewImage(id),
        --previewimage  = GetString(key..".previewimage"),
        author        = GetString(key..".author"),
        hasModes      = HasKey("gamemodes."..id),
        description   = GetString(key..".description"),
        character     = GetBool(key..".character"),
        timestamp     = GetString(key..".timestamp"),
	    steamtime     = GetInt(key..".steamtime"),
	    visibility    = GetInt(key..".visibility"),

		isActive = function(self)
            return GetBool("mods.available."..self.id..".active")
		end,

	    toggleActive = function(self)
		    if self.playable then
			    return
		    end

		    if self:isActive() then
			    Command("mods.deactivate", self.id)
		    else
			    Command("mods.activate", self.id)
		    end
	    end,

		isVisible = function(self, sessionIsPublic)
            -- Public session - show: public, unlisted
            -- Private sessions - show: public, unlisted, friends-only
            if sessionIsPublic then
                return self.visibility == NetSessionModVisibility.PUBLIC or self.visibility == NetSessionModVisibility.UNLISTED
            end
            return self.visibility ~= NetSessionModVisibility.PRIVATE
	    end,
    }
    return info
end

ModMgr.GetMods = function()
    local ids = ListKeys("mods.available")
    ids = tableFilter(ids, function(id) return GetBool("mods.available."..id..".showinmultiplayermenu") end)
    return tableTransform(ids, function(id) return ModMgr.GetModInfo(id) end)
end

ModMgr.GetMaps = function(modInfos)
    modInfos = modInfos or ModMgr.GetMods()

    local modInfoById = {}
    for _, modInfo in ipairs(modInfos) do
        modInfoById[modInfo.id] = modInfo
    end

    local maps = {}
    local mapMods = ListKeys("maps")
    for i=1, #mapMods do
        local modId = mapMods[i]
        local modInfo = modInfoById[modId]
        if modInfo ~= nil then
            local mapIds = ListKeys("maps."..modId)
            for j=1, #mapIds do
                local mapId = mapIds[j]
                local key = "maps."..modId.."."..mapId
                local info =
                {
                    id            = modId.."."..mapId,
                    name          = GetString(key..".name"),
                    nameoriginal  = GetString(key..".nameoriginal"),
                    listname      = GetString(key..".name"),
                    description   = GetString(key..".description"),
                    desc_original = GetString(key..".descriptionoriginal"),
                    path          = GetString(key..".path"),
                    layers        = GetString(key..".layers"),
                    mission       = GetString(key..".mission"),
                    previewimage  = getMapPreviewImage(modId, mapId),

                    mapId         = mapId,
                    modId         = modId,
                    modName       = modInfo.name,
                    playable      = true,
                    hasModes      = modInfo.hasModes,
                    override      = modInfo.override,
                    subscribetime = modInfo.subscribetime,
                    showbold      = modInfo.showbold,
                    hasOptions    = modInfo.hasOptions,
                    tags          = modInfo.tags,
                    multiplayer   = modInfo.multiplayer,
                    author        = modInfo.author,
                    character     = modInfo.character,
                    timestamp     = modInfo.timestamp,
                    steamtime     = modInfo.steamtime,
                    visibility    = modInfo.visibility,

                    isActive = function(self)
                        return modInfo:isActive()
                    end,

                    toggleActive = function(self)
                        modInfo:toggleActive()
                    end,

                    isVisible = function(self, sessionIsPublic)
                        return modInfo:isVisible(sessionIsPublic)
                    end,
                }
                table.insert(maps, info)
            end
        end
    end

    return maps
end

ModMgr.GetMapsGroupedByMod = function(modInfos, sessionIsPublic)
    local maps = ModMgr.GetMaps(modInfos)
    local groups = {}

    for _, modInfo in ipairs(modInfos) do
        local group = nil
        for _, mapInfo in ipairs(maps) do
            if mapInfo.modId == modInfo.id and mapInfo:isVisible(sessionIsPublic) then
                if group == nil then
                    group = { mod = modInfo, maps = {} }
                    table.insert(groups, group)
                end
                table.insert(group.maps, mapInfo)
            end
        end
    end

    return groups
end

ModMgr.GetModes = function()
	local createTransform = function()
		return function(mId)
            local key = "gamemodes."..mId.modId.."."..mId.modeId
			local info =
			{
                -- Info from gamemode
				id            = mId.modId.."."..mId.modeId,
				name          = GetString(key..".name"),
				nameoriginal  = GetString(key..".nameoriginal"),
				description   = GetString(key..".description"),
				desc_original = GetString(key..".descriptionoriginal"),
				layers        = GetString(key..".layers"),  -- playable
				path          = GetString(key..".path"),    -- non playable
				restart       = GetString(key..".restart"), -- non playable
				previewimage  = getGameModePreviewImage(mId.modId, mId.modeId),
                --previewimage  = GetString(key..".preview"),

                -- Info from mod
                modeId      = mId.modeId,
                modId       = mId.modId,
                playable    = GetString(key..".layers") ~= "",
				multiplayer = GetBool("mods.available."..mId.modId..".multiplayer"),
                author      = GetString("mods.available."..mId.modId..".author"),

		        isModActive = function(self)
				    return GetBool("mods.available."..self.modId..".active")
		        end
			}
			return info
		end
    end

    local ids = {}
    local modeMods = ListKeys("gamemodes")
    for i=1, #modeMods do
        local modes = ListKeys("gamemodes."..modeMods[i])
        for j=1, #modes do
            table.insert(ids, {modId=modeMods[i], modeId=modes[j]})
        end
    end
    return tableTransform(ids, createTransform())
end

ModMgr.GetGameModesForMap = function(id)
    local availableGameModes = {}
    if id ~= nil then
	    local gameModes = ListKeys("gamemodes."..id)
	    for i = 1, #gameModes do
		    availableGameModes[#availableGameModes+1] = id.."."..gameModes[i]
	    end
    end
    return availableGameModes
end


ModMgr.GetPromosForGroup = function(id)
    local createTransform = function()
        return function(mId)
            local info =
			{
                --id            = mId,
                title         = GetString(mId..".title"),
                shorttitle    = GetString(mId..".shorttitle"),
                tags          = splitString(GetString(mId..".tags"), ","),
                previewimage  = GetString(mId..".image"),
                full_image    = GetString(mId..".full_image"),
                author        = GetString(mId..".author"),
                description   = GetString(mId..".desc"),
                multiplayer   = GetBool(mId..".multiplayer"),
                steamtime     = 0,
                subscribetime = 0,

		        isSubscribed = function(self)
                    return HasKey("mods.available."..self.id)
		        end,

		        canEnable = function(self)
                    --return self:isSubscribed() and GetBool("mods.available."..self.id..".override")
                    return not self:isPlayable()
		        end,

		        setActive = function(self, active)
                    SetBool("mods.available."..self.id..".active", active)
		        end,

		        isActive = function(self)
                    return GetBool("mods.available."..self.id..".active")
		        end,

		        isPlayable = function(self)
                    return GetBool("mods.available."..self.id..".playable")
		        end,

                isDownloading = function(self)
                    if string.sub(self.id,1,6) == "steam-" and HasKey("mods.pending.".. self.id) then
                        return GetBool("mods.pending."..self.id..".downloading")
                    end
                    return false
                end,
			}
            local tmp = splitString(mId, ".")
            info.id = tmp[#tmp]
            info.name = info.title
            info.gamemodes = tableTransform(ListKeys(mId..".gamemode"), function(i) return GetString(mId..".gamemode."..i) end)
            return info
        end
    end

    local ids = tableTransform(ListKeys(id ..".items"), function(i) return id..".items."..i end)
    return tableTransform(ids, createTransform())
end


ModMgr.MapsPage = function(obj)
	local isConsole = IsRunningOnPlaystation() or IsRunningOnXbox()
	local frame = Ui.Frame
	{
    modsSource = isConsole and ModMgr.ModSource.Modpacks or ModMgr.ModSource.BuiltIn,

    Ui.Rect
    {
        w = obj.w - 22,
        h = obj.h,
        color = {1, 1, 1, 0.15},
        cornerRadius = 4,
    },

    ModMgr.SectionList
    {
	    id = "builtinList",
        w = obj.w - 22,
        h = obj.h,
        visible = Ui.bind():call(function (self) return self.parent.modsSource == ModMgr.ModSource.BuiltIn end),
        sectionImagePath = "common/mod-selection-row_builtin.png",
    },

    ModMgr.SectionList
    {
	    id = "expansionList",
        w = obj.w - 22,
        h = obj.h,
        visible = Ui.bind():call(function (self) return self.parent.modsSource == ModMgr.ModSource.Expansion end),
        sectionImagePath = "common/mod-selection-row_session.png",
    },

    ModMgr.SectionList
    {
	    id = "featuredList",
        w = obj.w - 22,
        h = obj.h,
        visible = Ui.bind():call(function (self) return self.parent.modsSource == ModMgr.ModSource.Featured end),
        sectionImagePath = "common/mod-selection-row_featured.png",
    },

    ModMgr.SectionList
    {
	    id = "subscribedList",
        w = obj.w - 22,
        h = obj.h,
        visible = Ui.bind():call(function (self) return self.parent.modsSource == ModMgr.ModSource.Subscribed end),
        sectionImagePath = "common/mod-selection-row_subscribed.png",
    },

    ModMgr.SectionList
    {
	    id = "modpacksList",
        w = obj.w - 22,
        h = obj.h,
        visible = Ui.bind():call(function (self) return self.parent.modsSource == ModMgr.ModSource.Modpacks end),
        sectionImagePath = "common/mod-selection-row_featured.png",
    },

    Ui.Text
    {
        hAlign = Ui.ContentLayout.Horizontal.Center,
        vAlign = Ui.ContentLayout.Vertical.Middle,
        resizeToParent = true,
        allowResize = false,
        color = 0xACACAC,
        text = GetTranslatedStringByKey("loc@UI_TEXT_NO_RESULTS_FOUND"),
        font = { "medium.ttf", 20 },
        visible = Ui.bind():call(function (self) return not tableAny(self.parent:getList().children, function(i) return i.visible end) end),
    },

	onCreate = function(self)
		self.builtinList = self:findById("builtinList")
		self.expansionList = self:findById("expansionList")
		self.featuredList = self:findById("featuredList")
		self.subscribedList = self:findById("subscribedList")
		self.modpacksList = self:findById("modpacksList")
	end,

	getList = function(self)
        local list = nil
        if self.modsSource == ModMgr.ModSource.BuiltIn then
            list = self.builtinList
        elseif self.modsSource == ModMgr.ModSource.Expansion then
            list = self.expansionList
        elseif self.modsSource == ModMgr.ModSource.Featured then
            list = self.featuredList
        elseif self.modsSource == ModMgr.ModSource.Subscribed then
            list = self.subscribedList
        elseif self.modsSource == ModMgr.ModSource.Modpacks then
            list = self.modpacksList
        end
        return list
    end,

    refreshLists = function(self)
        self.builtinList:refresh()
        self.expansionList:refresh()
        self.featuredList:refresh()
        self.subscribedList:refresh()
        self.modpacksList:refresh()
        ModMgr.selectedFeaturedMap = nil
    end,

	refreshAll = function(self)
        local orgSource = self.modsSource

        self.modsSource = ModMgr.ModSource.Featured
        self:refresh()
        self.modsSource = ModMgr.ModSource.Expansion
        self:refresh()
        self.modsSource = ModMgr.ModSource.Subscribed
        self:refresh()
        self.modsSource = ModMgr.ModSource.BuiltIn
        self:refresh()
        self.modsSource = ModMgr.ModSource.Modpacks
        self:refresh()

        self.modsSource = orgSource
    end,

	refresh = function(self)
        if self.modsSource == ModMgr.ModSource.Featured then
            ModMgr.selectedFeaturedMap = nil
        else
            ModMgr.selectMap(nil)
        end

        local list = self:getList()
		list:clear()
        list.sections = {}

        local modInfos = ModMgr.GetMods()
        local mods = {}
        if self.modsSource == ModMgr.ModSource.BuiltIn then
            mods = tableFilter(modInfos, function(m) return (string.sub(m.id, 1, 8) == "builtin-" or m.id == "dlc-rally") end)
        elseif self.modsSource == ModMgr.ModSource.Expansion then
		    mods = tableFilter(modInfos, function(m) return string.sub(m.id, 1, 4) == "dlc-" and m.id ~= "dlc-rally" end)
        elseif self.modsSource == ModMgr.ModSource.Subscribed then
		    mods = tableFilter(modInfos, function(m) return string.sub(m.id, 1, 6) == "steam-" end)
        end

        local sessionIsPublic = NetSessionGetCurrent().isPublic
        if self.modsSource == ModMgr.ModSource.BuiltIn then
            local sectionMap = {}
            local othersList = {}
            tableForEach(mods, function(it)
                if it.playable and it:isVisible(sessionIsPublic) then
                    local index, category = BuiltInCategoryMap:getMap(it.id)
                    if index > 0 then
                        local section = tableFirst(sectionMap, function(s) return s.category == category end)
                        if section == nil then
                            section = {category = category, mods = {}, index = index}
                            table.insert(sectionMap, section)
                        end
                        table.insert(section.mods, it)
                    else
                        table.insert(othersList, it)
                    end
                end
            end)

	        table.sort(sectionMap, function(a, b) return a.index < b.index end)

            tableForEach(sectionMap, function(it)
                local iconitems = tableTransform(it.mods, function(m) return ModMgr.MapsIconItem{info = m, ismaps = true} end)
                local section = list:createIconSection(iconitems, 5, 148, 803, GetTranslatedStringByKey(it.category))
                table.insert(list.sections, section)
            end)

            if #othersList > 0 then
                local listitems = tableTransform(othersList, function(item) return ModMgr.ModListItem{info = item, ismaps = true} end)
                local section = list:createListSection(listitems, 803, GetTranslatedStringByKey("loc@T_OTHER"))
                table.insert(list.sections, section)
            end

            tableForEach(ModMgr.GetMapsGroupedByMod(mods, sessionIsPublic), function(it)
                local iconitems = tableTransform(it.maps, function(m) return ModMgr.MapsIconItem{info = m, ismaps = true} end)
                local section = list:createIconSection(iconitems, 5, 148, 803, it.mod.name)
                table.insert(list.sections, section)
            end)
        elseif self.modsSource == ModMgr.ModSource.Expansion then
            tableForEach(ModMgr.GetMapsGroupedByMod(mods, sessionIsPublic), function(it)
                local iconitems = tableTransform(it.maps, function(m) return ModMgr.MapsIconItem{info = m, ismaps = true} end)
                local section = list:createIconSection(iconitems, 5, 148, 803, it.mod.name)
                table.insert(list.sections, section)
            end)
        elseif self.modsSource == ModMgr.ModSource.Subscribed then
            -- Icons
            local iconitems = tableTransform(tableFilter(mods, function(it) return it.playable and it.hasModes and it:isVisible(sessionIsPublic) end), function(item) return ModMgr.MapsIconItem{info = item, ismaps = true} end)
            local section = list:createIconSection(iconitems, 5, 148, 803, GetTranslatedStringByKey("loc@UI_MULTIPLAYER_BROWSER_MAPS_WITH_GAMEMODES"))
            table.insert(list.sections, section)

            -- List
            local listitems = tableTransform(tableFilter(mods, function(it) return it.playable and not it.hasModes and it:isVisible(sessionIsPublic) end), function(item) return ModMgr.ModListItem{info = item, ismaps = true} end)
            local section = list:createListSection(listitems, 803, GetTranslatedStringByKey("loc@UI_MULTIPLAYER_BROWSER_MAPS"))
            table.insert(list.sections, section)

            tableForEach(ModMgr.GetMapsGroupedByMod(mods, sessionIsPublic), function(it)
                local iconitems = tableTransform(it.maps, function(m) return ModMgr.MapsIconItem{info = m, ismaps = true} end)
                local section = list:createIconSection(iconitems, 5, 148, 803, it.mod.name)
                table.insert(list.sections, section)
            end)
        elseif self.modsSource == ModMgr.ModSource.Featured then
			local groups = ListKeys("promo_mp.groups")
			for i=1, #groups do
				local groupKey = "promo_mp.groups.".. groups[i]
		        local title = GetString(groupKey .. ".title")
		        local type = GetString(groupKey .. ".type")
                if type == "map" then
                    local items = tableTransform(ModMgr.GetPromosForGroup(groupKey), function(item) return ModMgr.FeaturedIconItem{info = item, ismaps = true} end)
                    local section = list:createIconSection(items, 5, 148, 803, title)
                    table.insert(list.sections, section)
                end
	    	end
	    elseif self.modsSource == ModMgr.ModSource.Modpacks then
			-- Console-specific: Group maps by modpack using path
			local modsByPack = ModMgr.GetModsGroupedByModpack(function(m)
				return m.playable and (string.sub(m.id, 1, 8) == "builtin-" or string.sub(m.id, 1, 4) == "dlc-")
			end)
			
			for _, pack in ipairs(ModMgr.Modpacks) do
				local packMods = modsByPack[pack.id]
				if packMods and #packMods > 0 then
					local items = tableTransform(tableFilter(packMods, function(it) return it:isVisible(sessionIsPublic) end), function(item) return ModMgr.MapsIconItem{info = item, ismaps = true} end)
					if #items > 0 then
						local section = list:createIconSection(items, 5, 148, 803, pack.name, "common/mod-selection-row_featured.png")
						table.insert(list.sections, section)
					end
				end
			end
	    end

        list:refresh()
	end,
    }
    return frame:new(obj)
end


ModMgr.ModsPage = function(obj)
	local isConsole = IsRunningOnPlaystation() or IsRunningOnXbox()
	local frame = Ui.Frame
	{
    modsSource = isConsole and ModMgr.ModSource.Modpacks or ModMgr.ModSource.BuiltIn,

    Ui.Rect
    {
        w = obj.w - 22,
        h = obj.h,
        color = {1, 1, 1, 0.15},
        cornerRadius = 4,
    },

    ModMgr.SectionList
    {
	    id = "builtinList",
        w = obj.w - 22,
        h = obj.h,
        visible = Ui.bind():call(function (self) return self.parent.modsSource == ModMgr.ModSource.BuiltIn end),
        sectionImagePath = "common/mod-selection-row_builtin.png",
    },

    ModMgr.SectionList
    {
	    id = "expansionList",
        w = obj.w - 22,
        h = obj.h,
        visible = Ui.bind():call(function (self) return self.parent.modsSource == ModMgr.ModSource.Expansion end),
        sectionImagePath = "common/mod-selection-row_session.png",
    },

    ModMgr.SectionList
    {
	    id = "featuredList",
        w = obj.w - 22,
        h = obj.h,
        visible = Ui.bind():call(function (self) return self.parent.modsSource == ModMgr.ModSource.Featured end),
        sectionImagePath = "common/mod-selection-row_featured.png",
    },

    ModMgr.SectionList
    {
	    id = "subscribedList",
        w = obj.w - 22,
        h = obj.h,
        visible = Ui.bind():call(function (self) return self.parent.modsSource == ModMgr.ModSource.Subscribed end),
        sectionImagePath = "common/mod-selection-row_subscribed.png",
    },

    ModMgr.SectionList
    {
	    id = "modpacksList",
        w = obj.w - 22,
        h = obj.h,
        visible = Ui.bind():call(function (self) return self.parent.modsSource == ModMgr.ModSource.Modpacks end),
        sectionImagePath = "common/mod-selection-row_featured.png",
    },

    Ui.Text
    {
        hAlign = Ui.ContentLayout.Horizontal.Center,
        vAlign = Ui.ContentLayout.Vertical.Middle,
        resizeToParent = true,
        allowResize = false,
        color = 0xACACAC,
        text = GetTranslatedStringByKey("loc@UI_TEXT_NO_RESULTS_FOUND"),
        font = { "medium.ttf", 20 },
        visible = Ui.bind():call(function (self) return not tableAny(self.parent:getList().children, function(i) return i.visible end) end),
    },

	onCreate = function(self)
		self.builtinList = self:findById("builtinList")
		self.expansionList = self:findById("expansionList")
		self.featuredList = self:findById("featuredList")
		self.subscribedList = self:findById("subscribedList")
		self.modpacksList = self:findById("modpacksList")
	end,

	getList = function(self)
        local list = nil
        if self.modsSource == ModMgr.ModSource.BuiltIn then
            list = self.builtinList
        elseif self.modsSource == ModMgr.ModSource.Expansion then
            list = self.expansionList
        elseif self.modsSource == ModMgr.ModSource.Featured then
            list = self.featuredList
        elseif self.modsSource == ModMgr.ModSource.Subscribed then
            list = self.subscribedList
        elseif self.modsSource == ModMgr.ModSource.Modpacks then
            list = self.modpacksList
        end
        return list
    end,

    refreshLists = function(self)
        self.builtinList:refresh()
        self.expansionList:refresh()
        self.featuredList:refresh()
        self.subscribedList:refresh()
        self.modpacksList:refresh()
        ModMgr.selectedFeaturedMod = nil
    end,

	refreshAll = function(self)
        local orgSource = self.modsSource

        self.modsSource = ModMgr.ModSource.Featured
        self:refresh()
        self.modsSource = ModMgr.ModSource.Expansion
        self:refresh()
        self.modsSource = ModMgr.ModSource.Subscribed
        self:refresh()
        self.modsSource = ModMgr.ModSource.BuiltIn
        self:refresh()
        self.modsSource = ModMgr.ModSource.Modpacks
        self:refresh()

        self.modsSource = orgSource
    end,

	refresh = function(self)
        if self.modsSource == ModMgr.ModSource.Featured then
            ModMgr.selectedFeaturedMod = nil
        else
            ModMgr.selectMod(nil)
        end

        local list = self:getList()
		list:clear()
        list.sections = {}

        local modInfos = ModMgr.GetMods()
        local mods = {}
        if self.modsSource == ModMgr.ModSource.BuiltIn then
            mods = tableFilter(modInfos, function(m) return string.sub(m.id, 1, 8) == "builtin-" or m.id == "dlc-rally" end)
        elseif self.modsSource == ModMgr.ModSource.Expansion then
		    mods = tableFilter(modInfos, function(m) return string.sub(m.id, 1, 4) == "dlc-" and m.id ~= "dlc-rally" end)
        elseif self.modsSource == ModMgr.ModSource.Subscribed then
		    mods = tableFilter(modInfos, function(m) return string.sub(m.id, 1, 6) == "steam-" end)
        end

        local sessionIsPublic = NetSessionGetCurrent().isPublic

        -- Auto inactivate invisible mods that are active
        for mod in iter(mods) do
            if not mod:isVisible(sessionIsPublic) and mod:isActive() then
                mod:toggleActive()
            end
        end

        if self.modsSource == ModMgr.ModSource.BuiltIn then
            local sectionMap = {}
            local othersList = {}
            tableForEach(mods, function(it)
                if not it.playable and it:isVisible(sessionIsPublic) then
                    local index, category = BuiltInCategoryMap:getMod(it.id)
                    if index > 0 then
                        local section = tableFirst(sectionMap, function(s) return s.category == category end)
                        if section == nil then
                            section = {category = category, mods = {}, index = index}
                            table.insert(sectionMap, section)
                        end
                        table.insert(section.mods, it)
                    else
                        table.insert(othersList, it)
                    end
                end
            end)

	        table.sort(sectionMap, function(a, b) return a.index < b.index end)

            tableForEach(sectionMap, function(it)
                local iconitems = tableTransform(it.mods, function(m) return ModMgr.ModsIconItem{info = m, ismods = true} end)
                local section = list:createIconSection(iconitems, 5, 148, 803, GetTranslatedStringByKey(it.category))
                table.insert(list.sections, section)
            end)

            if #othersList > 0 then
                local listitems = tableTransform(othersList, function(item) return ModMgr.ModListItem{info = item, ismods = true} end)
                local section = list:createListSection(listitems, 803, GetTranslatedStringByKey("loc@T_OTHER"))
                table.insert(list.sections, section)
            end
        elseif self.modsSource == ModMgr.ModSource.Expansion then
            local sectionMap = {}
            local othersList = {}
            tableForEach(tableFilter(mods, function(it) return not it.playable and not it.hasModes end), function(m)
                local parentId = m.id:match("(.+)%-.+$")
                local parentMod, index = tableFirst(mods, function(s) return s.id == parentId end)
                if parentMod ~= nil then
                    local section = tableFirst(sectionMap, function(s) return s.id == parentMod.id end)
                    if section == nil then
                        section = {category = parentMod.name, mods = {}, index = index, id = parentMod.id}
                        table.insert(sectionMap, section)
                    end
                    table.insert(section.mods, m)
                else
                    table.insert(othersList, m)
                end
            end)

	        table.sort(sectionMap, function(a, b) return a.index < b.index end)

            tableForEach(sectionMap, function(it)
                local items = tableTransform(it.mods, function(m) return ModMgr.ModsIconItem{info = m, ismods = true} end)
                local section = list:createIconSection(items, 5, 148, 803, GetTranslatedStringByKey(it.category))
                table.insert(list.sections, section)
            end)

            if #othersList > 0 then
                local listitems = tableTransform(othersList, function(item) return ModMgr.ModListItem{info = item, ismods = true} end)
                local section = list:createListSection(listitems, 803, GetTranslatedStringByKey("loc@T_OTHER"))
                table.insert(list.sections, section)
            end
        elseif self.modsSource == ModMgr.ModSource.Subscribed then
            -- Icons
            --local iconitems = tableTransform(tableFilter(mods, function(it) return not it.playable and it.hasModes and it:isVisible(sessionIsPublic) end), function(item) return ModMgr.ModsIconItem{info = item, ismods = true} end)
            --local section = list:createIconSection(iconitems, 5, 148, 803, "Game Modes")
            local listitems = tableTransform(tableFilter(mods, function(it) return not it.playable and it.hasModes and it:isVisible(sessionIsPublic) end), function(item) return ModMgr.ModListItem{info = item, ismods = true} end)
            local section = list:createListSection(listitems, 803, GetTranslatedStringByKey("loc@UI_MULTIPLAYER_BROWSER_GAME_MODES"))
            table.insert(list.sections, section)

            -- List
            local listitems = tableTransform(tableFilter(mods, function(it) return not it.playable and not it.hasModes and it:isVisible(sessionIsPublic) end), function(item) return ModMgr.ModListItem{info = item, ismods = true} end)
            local section = list:createListSection(listitems, 803, GetTranslatedStringByKey("loc@UI_MULTIPLAYER_BROWSER_GLOBAL"))
            table.insert(list.sections, section)
        elseif self.modsSource == ModMgr.ModSource.Featured then
			local groups = ListKeys("promo_mp.groups")
			for i=1, #groups do
				local groupKey = "promo_mp.groups.".. groups[i]
		        local title = GetString(groupKey .. ".title")
		        local type = GetString(groupKey .. ".type")
                if type == "mod" then
                    local items = tableTransform(ModMgr.GetPromosForGroup(groupKey), function(item) return ModMgr.FeaturedIconItem{info = item, ismods = true} end)
                    local section = list:createIconSection(items, 5, 148, 803, title)
                    table.insert(list.sections, section)
                end
	    	end
	    elseif self.modsSource == ModMgr.ModSource.Modpacks then
			-- Console-specific: Group mods by modpack using path
			local modsByPack = ModMgr.GetModsGroupedByModpack(function(m)
				return not m.playable and (string.sub(m.id, 1, 8) == "builtin-" or string.sub(m.id, 1, 4) == "dlc-")
			end)
			
			for _, pack in ipairs(ModMgr.Modpacks) do
				local packMods = modsByPack[pack.id]
				if packMods and #packMods > 0 then
					local items = tableTransform(tableFilter(packMods, function(it) return it:isVisible(sessionIsPublic) end), function(item) return ModMgr.ModsIconItem{info = item, ismods = true} end)
					if #items > 0 then
						local section = list:createIconSection(items, 5, 148, 803, pack.name, "common/mod-selection-row_featured.png")
						table.insert(list.sections, section)
					end
				end
			end
	    end

        list:refresh()
	end,
    }
    return frame:new(obj)
end

ModMgr.ModesPage = function(obj)
	local frame = Ui.Frame
	{
    Ui.Rect
    {
        w = obj.w - 22,
        h = obj.h,
        color = {1, 1, 1, 0.15},
        cornerRadius = 4,
    },

    ModMgr.SectionList
    {
	    id = "modesList",
        w = obj.w - 22,
        h = obj.h,
    },

	getList = function(self)
        return self.modesList
    end,

	onCreate = function(self)
		self.modesList = self:findById("modesList")
	end,

	refresh = function(self)
        self.modesList.sectionImagePath = "common/mod-selection-row_builtin.png"

		self.modesList.state:reset()
        self.modesList:clear()
        self.modesList.sections = {}
        local modes = ModMgr.GetModes()

        -- Content modes
        if ModMgr.selectedMap then
            local id = ModMgr.selectedMap.id
            local items = tableTransform(tableFilter(modes, function(it) return it.modId == id and it.playable --[[and it:isModActive()--]] end), function(item) return ModMgr.ModesListItem{info = item} end)
            local section = self.modesList:createListSection(items, 803, GetTranslatedStringByKey("loc@UI_MULTIPLAYER_BROWSER_CONTENT_GAME_MODES"), "common/mod-selection-row_builtin.png")
            table.insert(self.modesList.sections, section)

            if #items > 0 and ModMgr.selectedGameMode.empty then
                ModMgr.selectedGameMode = items[1].info
            end
        end

        -- Global modes
        local items = tableTransform(tableFilter(modes, function(it) return not it.playable and it:isModActive() end), function(item) return ModMgr.ModesListItem{info = item} end)
        table.insert(items, 1, ModMgr.ModesListItem{info = ModMgr.EmptyMode})
        local section = self.modesList:createListSection(items, 803, GetTranslatedStringByKey("loc@UI_MULTIPLAYER_BROWSER_GLOBAL_GAME_MODES"), "common/mod-selection-row_session.png")
        table.insert(self.modesList.sections, section)

        self.modesList:setupList(nil)
	end,
    }
    return frame:new(obj)
end


ModMgr.ModListItem = function(obj)
	local item = Ui.Frame
	{
		w = 803,
		h = 32,

        Ui.Rect
        {
	        id = "highlight",
            resizeToParent = true,
			color = 0xD9D9D91B,
			visible = false,
        },

		Ui.Frame
		{
			w = 26,
			h = 26,
    	    margin = { left = 10 },

			Ui.Image
			{
				hAlign = Ui.ContentLayout.Horizontal.Center,
    		    margin = { top = 10 },

				id = "actIndicator",
				path = "common/circle_hollow_12x12.png",
				color = 0xFFFFFF66,

				visible = false,
			},

			onCreate = function(self)
				self.indicator = self:findById("actIndicator")
			end,

			onPressed = function(self)
                UiSound("terminal/message-select.ogg")
		        self.parent.info:toggleActive()
			end,

			onPreDraw = function(self)
				if self.parent.info:isActive() then
					self.indicator.path = "common/circle_filled_12x12.png"
					self.indicator.color = 0xFFFF7F
				else
					self.indicator.path = "common/circle_hollow_12x12.png"
					self.indicator.color = 0xFFFFFF66
				end
			end,
		},

		Ui.Frame
		{
            id = "mainArea",
			w = 803,
			h = 32,
    		margin = { left = 26 },

			Ui.Text
			{
    		    margin = { left = 20, top = 8 },

				id = "modName",
				font = { "medium.ttf", 20 },
				text = "modItem",
                disableWildcards = true
			},

			onCreate = function(self)
				self.modName = self:findById("modName")
			end,

			onPressed = function(self)
			    UiSound("terminal/message-select.ogg")
                self.parent:selectItem()
			end,
		},

		onCreate = function(self)
			self.modName = self:findById("modName")
			self.indicator = self:findById("actIndicator")
			self.highlight = self:findById("highlight")
		end,

		onPreDraw = function(self)
	 		self.modName.text = self.info.name
	 		self.indicator.visible = not self.info.playable

            local selected = ModMgr.selectedMap == self.info or ModMgr.selectedMod == self.info
			if selected then
				self.highlight.visible = true
				self.modName.color = {1, 1, 0.5, 1}
				self.highlight.color = {1, 1, 1, 0.1}
			elseif self.drawState.hovered then
				self.modName.color = self.info.multiplayer and {1, 1, 0.5, 1} or {1, 0.38, 0.38, 1}
				self.highlight.visible = true
				self.highlight.color = {0, 0, 0, 0.2}
			elseif not self.info.multiplayer then
				self.modName.color = {1, 0.38, 0.38, 1} --0xFF6060
				self.highlight.visible = false
			else
				self.modName.color = {1, 1, 1, 1}
				self.highlight.visible = false
			end

            if selected and ModMgr.syncSelected then
                ModMgr.syncSelected = false
                local navMgr = MultiplayerMenu.navMgr
                local node = navMgr:getNode(self)
                navMgr:setCur(node)
            end
		end,

        setupNavigation = function(self, navMgr, prev, next)
            local node = navMgr:addObject(self, nil, nil, prev, next, nil, self.parent)
            local this = self
		    node.onNavPressed = function(self)
                    if this.indicator.visible then
					    this.info:toggleActive()
                    end
                end
		    node.onNavEnter = function(self)
                    if this.ismaps then
                        ModMgr.hoveredMap = this.info
                    end
                    if LastInputDevice() == UI_DEVICE_GAMEPAD then
                        this:selectItem()
                    end
                end

            return node
        end,

        selectItem = function(self)
	        UiSound("terminal/message-select.ogg")
            if self.ismaps then
				ModMgr.selectMap(self.info)
            elseif self.ismods then
				ModMgr.selectMod(self.info)
			end
        end,
	}
	return item:new(obj)
end


ModMgr.IconRow = function(obj)
    local item = Ui.Frame
    {
        w = 148,
        h = 148,
		padding = {top = 8, left = 5, bottom = 0, right = 10},
        isIconRow = true,
        listIndex = 0,

        Ui.HorizontalLayout
        {
            id = "layout",
            hAlign = Ui.ContentLayout.Horizontal.Left,

		    onPreDraw = function(self)
                for i=1, #self.children do
                    self.children[i].margin.left = 5
                    self.children[i].margin.right = 5
                end
                if #self.children > 1 then
                    self.children[#self.children].margin.left = 5
                    self.children[#self.children].margin.right = 0
                end
            end,
        },

        setupNavigation = function(self, navMgr, prev, next)
            local node = navMgr:addContainer(self, nil, nil, prev, next, #self.layout.children > 0 and self.layout.children[1] or nil, self.parent)
            for i=1, #self.layout.children do
                local up = prev
                if prev and prev.isIconRow then
                    up = prev.layout.children[clamp(i, 1, #prev.layout.children)]
                end
                local down = next
                if next and next.isIconRow then
                    down = next.layout.children[clamp(i, 1, #next.layout.children)]
                end

                local list = self.parent
                local index = self.listIndex
                local n = navMgr:addObject(self.layout.children[i], i > 1 and self.layout.children[i-1] or nil, i < #self.layout.children and self.layout.children[i+1] or nil, up, down, nil, self.parent)
		        n.onNavEnter = function(self) list:scrollToItem(index, true) end --self.object.parent.parent
                if self.layout.children[i].setupNavigation then
                    self.layout.children[i]:setupNavigation(navMgr)
                end
            end
            return node
        end,
    }
    return item:new(obj)
end


ModMgr.MapsIconItem = function(obj)
    local item = Ui.Frame
    {
        w = 148,
        h = 148,
        id = "",

        Ui.Rect
        {
            id = "background",
            resizeToParent = true,
            cornerRadius = 6,
            color = {1, 1, 1, 1},
            fillImagePath = "ui/common/default_preview.jpg",
            fallbackImage = "ui/common/default_mp_preview.png",
            squareFormat = true,
        },

        Ui.Rect
        {
            id = "gradient",
            resizeToParent = true,
            cornerRadius = 6,
            color = {0, 0, 0, 0.7},
            fillImagePath = "common/select_game_type_gradient.png",
        },

        Ui.RectOutline
        {
            id = "outline",
            resizeToParent = true,
            thickness = 2,
            cornerRadius = 6,
            color = 0x878787,
        },

        Ui.Text
        {
            vAlign = Ui.ContentLayout.Vertical.Bottom,
            hAlign = Ui.ContentLayout.Horizontal.Left,
        
            margin = { bottom = 10, left = 10},
            id = "title",
            font = { "medium.ttf", 18 },
            wrapWidth = 130
        },

        setupNavigation = function(self, navMgr)
            local node = navMgr:getNode(self)
            local this = self
		    node.onNavEnter = function(self)
                    ModMgr.hoveredMap = this.info
                    if LastInputDevice() == UI_DEVICE_GAMEPAD then
                        this:selectItem()
                    end
                end

            return node
        end,

        onCreate = function(self)
            self.outline = self:findById("outline")
            self.title = self:findById("title")
        end,

        selectItem = function(self)
	        UiSound("terminal/message-select.ogg")
            ModMgr.selectMap(self.info)
        end,

        onPressed = function(self)
            self:selectItem()
        end,

        onPreDraw = function(self)
            self.title.text = self.info.name
            local isselected = ModMgr.selectedMap == self.info
            self.title.color = (isselected or self.drawState.hovered) and {1, 1, 0.5, 1} or {1, 1, 1, 1}
            self.outline.color = isselected and 0xFFFF7F or 0x878787
            self.outline.visible = isselected
            self.background.color = self.drawState.hovered and {0.8, 0.8, 0.8, 1} or {1, 1, 1, 1}

            if self.info.multiplayer == false then
                self.title.color = 0xFF6060
                self.outline.visible = true
                if not isselected then
                    self.outline.color = 0xFF6060
                end
            end

            self.background.fillImagePath = self.info.previewimage ~= "" and self.info.previewimage or "ui/common/default_preview.jpg"
            self.background.modId = self.info.modId or self.info.id

            if isselected and ModMgr.syncSelected then
                ModMgr.syncSelected = false
                local navMgr = MultiplayerMenu.navMgr
                local node = navMgr:getNode(self)
                navMgr:setCur(node)
            end
        end,
    }
    return item:new(obj)
end

ModMgr.FeaturedIconItem = function(obj)
    local item = Ui.Frame
    {
        w = 148,
        h = 148,
        id = "",

        Ui.Rect
        {
            id = "background",
            resizeToParent = true,
            cornerRadius = 6,
            color = {1, 1, 1, 1},
            fillImagePath = "common/default_preview.jpg",
            squareFormat = true,
        },
        Ui.Rect
        {
            id = "gradient",
            resizeToParent = true,
            cornerRadius = 6,
            color = {0, 0, 0, 0.7},
            fillImagePath = "common/select_game_type_gradient.png",
        },

        Ui.RectOutline
        {
            id = "outline",
            resizeToParent = true,
            thickness = 2,
            cornerRadius = 6,
            color = 0x878787,
        },

        Ui.Image
        {
            id = "stateIcon",
            w = 28,
            h = 28,
            margin = {left = 114, top = 6},
            path = "",

		    onPressed = function(self)
                UiSound("terminal/message-select.ogg")
                self.parent:interactItem()
            end,
        },

        Ui.Text
        {
            vAlign = Ui.ContentLayout.Vertical.Bottom,
            hAlign = Ui.ContentLayout.Horizontal.Left,
        
            margin = { bottom = 10, left = 10},
            id = "title",
            font = { "medium.ttf", 18 },
            wrapWidth = 130
        },

        setupNavigation = function(self, navMgr)
            local node = navMgr:getNode(self)
            local this = self
		    node.onNavEnter = function(self)
                    if LastInputDevice() == UI_DEVICE_GAMEPAD then
                        this:selectItem()
                    end
                    if this.ismaps then
		                ModMgr.hoveredMap = this.info
                    end
                end
            return node
        end,

        onCreate = function(self)
            self.outline = self:findById("outline")
            self.title = self:findById("title")
        end,

		selectItem = function(self)
		    UiSound("terminal/message-select.ogg")
            if self.ismods then
                ModMgr.selectedFeaturedMod = self.info
            elseif self.ismaps then
                ModMgr.selectMap(nil)
                ModMgr.selectedFeaturedMap = self.info
                if self.info:isSubscribed() and self.info:isPlayable() then
                    local mapInfo = ModMgr.GetModInfo(self.info.id)
                    ModMgr.selectMap(mapInfo)
                end
            end
        end,

		interactItem = function(self)
            if (self.ismods and ModMgr.selectedFeaturedMod == self.info) or (self.ismaps and ModMgr.selectedFeaturedMap == self.info) then
                local hasMod = self.info:isSubscribed()
                local canEnable = self.info:canEnable()
                local isLoading = (hasMod==false and self.info:isDownloading())
                local modEnabled = hasMod and canEnable and self.info:isActive()
                local steamActive = GetBool("game.steam.active") and GetBool("game.workshop")

                if hasMod then
                    if canEnable and modEnabled then
                        Command("mods.deactivate", self.info.id)
                    elseif canEnable and not modEnabled then
                        Command("mods.activate", self.info.id)
                    end
                elseif not isLoading and steamActive then
                    Command("mods.subscribe", self.info.id)
                end
            end
        end,

		onPressed = function(self)
            self:selectItem()
            if LastInputDevice() == UI_DEVICE_GAMEPAD then
                self:interactItem()
            end
		end,

        onPreDraw = function(self)
            local isselected = (self.ismods and ModMgr.selectedFeaturedMod == self.info) or (self.ismaps and ModMgr.selectedFeaturedMap == self.info)

            self.title.text = self.info.shorttitle ~= "" and self.info.shorttitle or self.info.name
            self.background.color = self.drawState.hovered and {0.8, 0.8, 0.8, 1} or {1, 1, 1, 1}
            self.title.color = (isselected or self.drawState.hovered) and {1, 1, 0.5, 1} or {1, 1, 1, 1}
            self.outline.color = isselected and 0xFFFF7F or 0x878787
            self.outline.visible = isselected

            self.stateIcon.visible = false
            if self.info:isSubscribed() then
                if self.info:isPlayable() then
                    self.stateIcon.path = "common/btn_542_1303.png"
                    self.stateIcon.visible = true
                elseif self.info:canEnable() then
                    self.stateIcon.path = self.info:isActive() and "menu/promo-active.png" or "menu/promo-inactive.png"
                    self.stateIcon.visible = true
                end
            end

            if self.info.multiplayer == false then
                self.title.color = 0xFF6060
                self.outline.visible = true
                if not isselected then
                    self.outline.color = 0xFF6060
                end
            end

            self.background.fillImagePath = (self.info.previewimage ~= "" and UiHasImage(self.info.previewimage)) and self.info.previewimage or "ui/common/default_preview.jpg"
            self.background.modId = self.info.id

            if isselected and ModMgr.syncSelected then
                ModMgr.syncSelected = false
                local navMgr = MultiplayerMenu.navMgr
                local node = navMgr:getNode(self)
                navMgr:setCur(node)
            end
        end,
    }
    return item:new(obj)
end


ModMgr.ModsIconItem = function(obj)
    local item = Ui.Frame
    {
        w = 148,
        h = 148,
        id = "",

        Ui.Rect
        {
            id = "background",
            resizeToParent = true,
            cornerRadius = 6,
            color = {1, 1, 1, 1},
            fillImagePath = "ui/common/default_preview.jpg",
            fallbackImage = "ui/common/default_mp_preview.png",
            squareFormat = true,
        },

        Ui.Rect
        {
            id = "gradient",
            resizeToParent = true,
            cornerRadius = 6,
            color = {0, 0, 0, 0.7},
            fillImagePath = "common/select_game_type_gradient.png",
        },

        Ui.RectOutline
        {
            id = "outline",
            resizeToParent = true,
            thickness = 2,
            cornerRadius = 6,
            color = 0x878787,
        },

        Ui.Image
        {
            id = "stateIcon",
            w = 28,
            h = 28,
            margin = {left = 114, top = 6},
            path = "menu/promo-active.png",

		    onPressed = function(self)
                UiSound("terminal/message-select.ogg")
                self.parent:interactItem()
            end,
        },

        Ui.Text
        {
            vAlign = Ui.ContentLayout.Vertical.Bottom,
            hAlign = Ui.ContentLayout.Horizontal.Left,
        
            margin = { bottom = 10, left = 10},
            id = "title",
            font = { "medium.ttf", 18 },
            wrapWidth = 130
        },

        setupNavigation = function(self, navMgr)
            local node = navMgr:getNode(self)
            local this = self
	        node.onNavEnter = function(self)
                    if LastInputDevice() == UI_DEVICE_GAMEPAD then
                        this:selectItem()
                    end
                end

            return node
        end,

        onCreate = function(self)
            self.outline = self:findById("outline")
            self.title = self:findById("title")
        end,

        selectItem = function(self)
	        UiSound("terminal/message-select.ogg")
            ModMgr.selectMod(self.info)
        end,

		interactItem = function(self)
			self.info:toggleActive()
        end,

        onPressed = function(self)
            self:selectItem()
            if LastInputDevice() == UI_DEVICE_GAMEPAD then
                self:interactItem()
            end
        end,

        onPreDraw = function(self)
            self.title.text = self.info.name
            local isselected = ModMgr.selectedMod == self.info
            self.outline.color = isselected and 0xFFFF7F or 0x878787
            self.outline.visible = isselected
            self.title.color = (isselected or self.drawState.hovered) and {1, 1, 0.5, 1} or {1, 1, 1, 1}

            if self.info.multiplayer == false then
                self.title.color = 0xFF6060
                self.outline.visible = true
                if not isselected then
                    self.outline.color = 0xFF6060
                end
            end

            self.background.color = self.drawState.hovered and {0.8, 0.8, 0.8, 1} or {1, 1, 1, 1}
            self.stateIcon.path = self.info:isActive() and "menu/promo-active.png" or "menu/promo-inactive.png"

            self.background.fillImagePath = self.info.previewimage ~= "" and self.info.previewimage or "ui/common/default_preview.jpg"
            self.background.modId = self.info.id

            if isselected and ModMgr.syncSelected then
                ModMgr.syncSelected = false
                local navMgr = MultiplayerMenu.navMgr
                local node = navMgr:getNode(self)
                navMgr:setCur(node)
            end
        end,
    }
    return item:new(obj)
end


ModMgr.FeaturedListItem = function(obj)
	local frame = Ui.Frame
	{
		w = 803,
		h = 32,

        onPressed = function(self)
		    UiSound("terminal/message-select.ogg")
        end,

		Ui.Rect
		{
			resizeToParent = true,

			onPreDraw = function(self)
				if self.drawState.hovered then
                    self.color = { 1, 1, 1, 0.1 }
				else
                    self.color = { 1, 1, 1, 0 }
				end
			end
		},

		Ui.Text
		{
			id = "title",
			font = { "medium.ttf", 20 },
            text = "test",
			color = 0xFFFFFF,
			margin = { left = 46, top = 9 },
		},
	}
	return frame:new(obj)
end


ModMgr.ModesListItem = function(obj)
	local frame = Ui.Frame
	{
		w = 803,
		h = 32,

        Ui.Rect
        {
            id = "background",
            resizeToParent = true,
            color = {1, 1, 1, 1},
        },

		Ui.Text
		{
			id = "name",
			font = { "medium.ttf", 20 },
            text = "",
			color = 0xFFFFFF,
			margin = { left = 46, top = 9 },
		},
        Ui.Frame
        {
	        w = 22,
	        h = 22,

            Ui.RectOutline
            {
			    id = "outline",
	            w = 22,
	            h = 22,
                margin = { left = 12, top = 6 },
			    color = 0xD9D9D9,
                cornerRadius = 11,
                thickness = 2,
            },
            Ui.Rect
            {
			    id = "inner",
	            w = 12,
	            h = 12,
                margin = { left = 17, top = 11 },
			    color = 0xD9D9D9,
                cornerRadius = 6,
		        visible = Ui.bind():call( function(self) return ModMgr.selectedGameMode == self.parent.parent.info end),
            },
        },

        onPreDraw = function(self)
            if self.info.empty then
                local color = (self.drawState.hovered or ModMgr.selectedGameMode == self.info) and {1, 1, 0.5, 1} or 0x57BC6B
                self.name.color = color
                self.name.text = GetTranslatedStringByKey("loc@UI_TEXT_NO_GAME_MODE")
                self.outline.color = color
                self.inner.color = color
            else
                local color = (self.drawState.hovered or ModMgr.selectedGameMode == self.info) and {1, 1, 0.5, 1} or {1, 1, 1, 1}
                self.name.color = self.info.multiplayer and color or {1, 0.38, 0.38, 1}
                self.name.text = self.info.name
                self.outline.color = color
                self.inner.color = color
            end

            self.background.visible = true
            if ModMgr.selectedGameMode == self.info then
                self.background.color = {1, 1, 1, 0.1}
            elseif self.drawState.hovered then
                self.background.color = {0, 0, 0, 0.2}
            else
                self.background.visible = false
            end
        end,

        onPressed = function(self)
		    UiSound("terminal/message-select.ogg")
            ModMgr.selectedGameMode = self.info
        end,

        setupNavigation = function(self, navMgr, prev, next)
            local node = navMgr:addObject(self, nil, nil, prev, next, nil, self.parent)
            return node
        end,
	}
	return frame:new(obj)
end

ModMgr.ModesIconItem = function(obj)
    local item = Ui.Frame
    {
        w = 148,
        h = 148,
        id = "",

        Ui.Rect
        {
            id = "background",
            resizeToParent = true,
            cornerRadius = 6,
            color = {1, 1, 1, 1},
            fillImagePath = "",
        },

        Ui.Rect
        {
            id = "gradient",
            resizeToParent = true,
            cornerRadius = 6,
            fillImagePath = "common/item_preview_gradient.png"
        },

        Ui.RectOutline
        {
            id = "outline",
            resizeToParent = true,
            thickness = 2,
            cornerRadius = 6,
            color = 0x878787,
        },

        Ui.Text
        {
            vAlign = Ui.ContentLayout.Vertical.Bottom,
            hAlign = Ui.ContentLayout.Horizontal.Left,
        
            margin = { bottom = 10, left = 10},
            id = "title",
            font = { "medium.ttf", 18 },
            wrapWidth = 130
        },

        onCreate = function(self)
            self.outline = self:findById("outline")
            self.title = self:findById("title")
        end,

		onPressed = function(self)
		    UiSound("terminal/message-select.ogg")
            if (ModMgr.selectedGameMode ~= "" and ModMgr.selectedGameMode == self.id) then
                ModMgr.selectedGameMode = ""
            else
                ModMgr.selectedGameMode = self.id
            end
		end,

        onPreDraw = function(self)
            self.outline.color = (ModMgr.selectedGameMode ~= "" and ModMgr.selectedGameMode == self.id) and 0xFFFF7F or 0x878787
            self.outline.visible = (self.id ~= "")
            self.image.visible = (self.id ~= "")
        end,
    }
    return item:new(obj)
end


function Teardown.RoundedButton(obj)
	local frame = Ui.Frame
    {
		disabled = false,

        Ui.Rect
        {
            id = "rect",
            resizeToParent = true,
        },
        Ui.Rect
        {
            id = "gradient",
            resizeToParent = true,
            visible = false,
            fillImagePath = "common/item_preview_gradient.png",
        },
        Ui.RectOutline
        {
            id = "outline",
            resizeToParent = true,
            color = { 1, 1, 0.5 },
        },

        onCreate = function(self)
            self.rect = self:findById("rect")
            self.outline = self:findById("outline")
        end,

        basePreDraw = function(self)
            self.rect.w = self.w
            self.rect.h = self.h
            self.outline.x = self.rect.x - self.outline.thickness / 2
            self.outline.y = self.rect.y - self.outline.thickness / 2
            self.outline.w = self.w + self.outline.thickness
            self.outline.h = self.h + self.outline.thickness
            self.outline.visible = self.drawState.hovered-- and not self.disabled
        end,

        onPreDraw = function(self)
            self:basePreDraw()
        end,

	    onPressed = function(self)
            if not self.disabled then
                UiSound("terminal/message-select.ogg")
            end
	    end,
    }
    return frame:new(obj)
end

