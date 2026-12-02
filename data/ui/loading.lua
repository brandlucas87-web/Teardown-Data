#include "ui_extensions.lua"
#include "party_prison.lua"

local partyPrisonDelay = 0.5

LoadingState = 
{
	DOWNLOADING_MODS = 0,
	LOADING = 1,
}
local currentState = nil
local downloadingMods = {}
local prevInstalledModsCount = 0
local labelAlpha = 1.0

function drawLoadingText(text, showMods)
	UiPush()
		local a = GetFloat("loading.alpha") * labelAlpha
		local showText = GetBool("loading.text")

		UiMute(1)

		if a < 0 then a = 0 end
		if a > 1 then a = 1 end
		UiColor(0,0,0, a)
		UiRect(UiWidth(), UiHeight())
		
		UiColorFilter(1,1,1, a*a)
		if showText then
			UiFont("regular.ttf", 32)
			UiAlign("center middle")
			UiTranslateToScreenCenter()
			UiTranslateToScreenMiddle()
			UiColor(0.96, 0.96, 0.96)
			local scale = 1+(1-a)
			scale = scale * (1.0 - a * 0.05 * math.cos(GetTime() * math.pi)) -- awesome pulsation
			UiPush()
				local showLargeUI = GetBool("loading.largeui")
				if showLargeUI then
					UiScale(scale*1.3)
				else 
					UiScale(scale)
				end
				UiText(text)
			UiPop()
			if not showMods then
				return
			end
			
			local mods = ListKeys("mods.available")
			local activeMods = {}
			local more = 0
			for i=1, #mods do
				local active = GetBool("mods.available."..mods[i]..".active")
				if active then
					if #activeMods > 6 and showLargeUI then
						more = more +1
					elseif #activeMods > 10 then
						more = more + 1
					else
						local name = GetString("mods.available."..mods[i]..".name")
						if string.len(name) > 128 then
							activeMods[#activeMods+1] = string.sub(name, 1, 128) .. "..."
						elseif string.len(name) > 0 then
							activeMods[#activeMods+1] = name
						end
					end
				end
			end
			if more > 0 then
				activeMods[#activeMods+1] =  "loc@UI_MOD_AND_MORE,"..tostring(more)
			end
			if #activeMods > 0 then
				UiPush()
					UiFont("regular.ttf", 22)
					local activeModsText = GetTranslatedStringByKey("UI_TEXT_ACTIVE_MODS")
					local textW, textH = UiGetTextSize(activeModsText)
					local width = textW + 100
				local modPadding = 8
					local height = 0
					UiTranslate(0, 250)
					for i=1, #activeMods do
						local w,h = UiGetTextSize(activeMods[i])
						w = w + 60
						height = height + h + modPadding
						if w > width then
							width = w
						end
					end
					height = height + 35
					showLargeUI = GetBool("loading.largeui")
					if showLargeUI then
						UiScale(1.3)
					end
					UiImageBox("common/box-outline-6.png", width, height, 6, 6)
					UiWindow(width, height)
					UiAlign("left")
					UiPush()
						UiAlign("center middle")
						UiTranslateToScreenCenter()
						UiPush()
							UiColor(0,0,0)
							UiRect(textW + 14, textH + 8)
						UiPop()
						UiPush()
							UiColor(0.96, 0.96, 0.96)
							UiText(activeModsText)
						UiPop()
					UiPop()
					UiTranslateToScreenCenter(0, 35)
					UiColor(1,1,0.7)
					for i=1, #activeMods do
						UiAlign("center middle")
					local _,h,_,y = UiGetTextSize(activeMods[i])
					UiPush()
						UiTranslate(0, y)
						UiText(activeMods[i], true)
					UiPop()
					UiTranslate(0, h + modPadding)
					end
				UiPop()
			end
		end
	UiPop()
end

function drawPartyPrison()
	UiPush()
		local a = GetFloat("loading.alpha")

		UiMute(1)

		if a < 0 then a = 0 end
		if a > 1 then a = 1 end
		UiColor(0,0,0, a)
		UiRect(UiWidth(), UiHeight())
		UiColorFilter(1,1,1, a*a)
		PartyPrison.color = {1, 1, 1, a - 0.5}
		if GetBool("loading.text") and a >= 1 then
			PartyPrison:draw()
		end
	UiPop()
end

function drawPartyPrison2(dt)
	local sessionCurrent = NetSessionGetCurrent()
	local isInSession = #sessionCurrent.members > 0
	local isLocalModsSynced = true

	if sessionCurrent and isInSession then
		for i=1, #sessionCurrent.members do
			local member = sessionCurrent.members[i]
			if member.isLocalUser and not member.isModsLoaded then
				isLocalModsSynced = false
			end
		end
	end

	local totalModsBytesSize = 0
	if isInSession and sessionCurrent.modsEnabled then
		local mods = sessionCurrent.mods
		local installedModsCount = 0

		for i = 1, #mods do
			totalModsBytesSize = totalModsBytesSize + mods[i].bytesSize
			mods[i].bytesPending = GetInt("mods.pending." .. mods[i].id .. ".bytesTotal")

			if mods[i].state == NetSessionModState.DOWNLOADING then
				downloadingMods[mods[i].id] = mods[i]
			end

			if mods[i].state == NetSessionModState.INSTALLED and downloadingMods[mods[i].id] ~= nil then
				installedModsCount = installedModsCount + 1
			end
		end

		prevInstalledModsCount = lerp(prevInstalledModsCount, installedModsCount, 0.1)
		installedModsCount = math.floor(prevInstalledModsCount + 0.5)

		local downloadingModsCount = 0
		for _, _ in pairs(downloadingMods) do
			downloadingModsCount = downloadingModsCount + 1
		end

		local newState = LoadingState.LOADING
		if not isLocalModsSynced and GetBool("loading.showmods") then
			if downloadingModsCount > 0 and installedModsCount < downloadingModsCount then
				newState = LoadingState.DOWNLOADING_MODS
			end
		end

		if not currentState then
			currentState = newState
		end

		local neededChangeState = currentState ~= newState
		if neededChangeState then
			if newState < currentState then
				currentState = newState
			else
				labelAlpha = math.clamp(labelAlpha - dt, 0, 1)
				if labelAlpha <= 0 then
					currentState = newState
				end
			end
		elseif labelAlpha < 1 then
			labelAlpha = math.clamp(labelAlpha + dt, 0, 1)
		end

		if currentState == LoadingState.DOWNLOADING_MODS then
			local bytesInMb = 1048576
			local bytesDownloaded = GetInt("loading.current_mod_bytes_downloaded")
			local bytesPending = GetInt("loading.current_mod_bytes_total")
			local bytesProgress = string.format("%.1f", bytesDownloaded / bytesInMb) .. " MB / " .. string.format("%.1f", bytesPending / bytesInMb) .. " MB"
			local countProgress = tostring(installedModsCount + 1) .. "/" .. tostring(downloadingModsCount)
			--drawLoadingText("Downloading " ..  countProgress .. " mods (" .. bytesProgress .. ")...", false)
			--drawLoadingText("Downloading mods (" .. bytesProgress .. ")...", false)

            local percentProgress = math.clamp(GetFloat("loading.sync_progress") * 100, 0, 100)
            local str = string.format("Downloading mods %i%%", percentProgress)
            str = str .. " (" .. bytesProgress .. ")"
            drawLoadingText(str, false)
		else
			drawLoadingText("LOADING", GetBool("loading.showmods"))
		end
	else
		drawLoadingText("LOADING", GetBool("loading.showmods"))
	end
end

function draw(dt)
	local partyPrisonVariant = 3

	if partyPrisonVariant == 2 then
		drawPartyPrison2(dt)
		return
	end

	if partyPrisonVariant == 3 then
		drawPartyPrison3(dt)
		return
	end

	local sessionCurrent = NetSessionGetCurrent()
	local isInSession = #sessionCurrent.members > 0

	local isAllSynced = true
	if sessionCurrent and isInSession then
		for i=1, #sessionCurrent.members do
			if not sessionCurrent.members[i].isModsLoaded then
				isAllSynced = false
			end
		end
	end

	if isInSession and sessionCurrent.modsEnabled then
		local partyPrisonWasShown = true
		if partyPrisonVariant == 3 then
			if GetBool("loading.showmods") and not GetBool("loading.is_menu") then
				drawPartyPrison()
			else
				partyPrisonWasShown = false
				if GetBool("loading.is_menu") then
					drawLoadingText("loc@UI_TEXT_LOADING", false)
				end
			end
		elseif not isAllSynced and GetBool("loading.showmods") then
				if partyPrisonVariant == 1 then
					if sessionCurrent.isLoadingMods then
						drawLoadingText("Loading mods...", false)
					else
						drawLoadingText("Waiting for other players...", false)
					end
				else
					if partyPrisonVariant == 4 then
						UiMakeInteractive()
					end
					drawPartyPrison()
				end
		else
			partyPrisonWasShown = false
			drawLoadingText("loc@UI_TEXT_LOADING", GetBool("loading.showmods"))
		end

		if partyPrisonWasShown and partyPrisonDelay > 0 then
			partyPrisonDelay = partyPrisonDelay - dt
			UiColorFilter(1, 1, 1, 1)
			UiColor(0, 0, 0, math.clamp(partyPrisonDelay * 4, 0, 1))
			UiRect(UiWidth(), UiHeight())
		end
	else
		drawLoadingText("loc@UI_TEXT_LOADING", GetBool("loading.showmods"))
		PartyPrison:reset()
	end
end


function drawPartyPrison3(dt)
	local sessionCurrent = NetSessionGetCurrent()
	local isInSession = #sessionCurrent.members > 0
	local isLocalModsSynced = not IsPlayerHost()

	if sessionCurrent and isInSession then
		for i=1, #sessionCurrent.members do
			local member = sessionCurrent.members[i]
			if member.isLocalUser and not member.isModsLoaded then
				isLocalModsSynced = false
			end
		end
	end

	local a = GetFloat("loading.alpha") * labelAlpha
	if a < 0 then a = 0 end
	if a > 1 then a = 1 end
	UiMute(1)

	UiColor(0,0,0,a)
	UiRect(UiWidth(), UiHeight())
	
	local mods = tableFilter(ListKeys("mods.pending"), function(id) return string.sub(id, 1, 6) == "steam-" and not GetBool("mods.pending."..id..".installed") end)
	local showui = #mods > 0 and GetBool("loading.text") and a >= 1 and isInSession and sessionCurrent.modsEnabled and not isLocalModsSynced

	if IsPlayerHost() then
		if showui and GetBool("loading.showmods") then
            DownloadingWindow:show()
        else
            DownloadingWindow:hide()
        	drawLoadingText("loc@UI_TEXT_LOADING", GetBool("loading.modsupdated") and GetBool("loading.showmods"))
        end
    else

        Ui.Init()
        if showui then
            DownloadingWindow:show()
        else
            DownloadingWindow:hide()
        end

        if isLocalModsSynced and not DownloadingWindow.visible then
            drawLoadingText("loc@UI_TEXT_LOADING", false)
        end
    end
end


DownloadingWindow = Ui.Window
{
    x = 30,
    y = 30,
    w = 653,
    h = 50,
    ignoreNavigation = true,
    interactable = false,
    blur = false,
    modal = false,
    allowHide = true,
    animator = { playTime = 0.25, curveType = Ui.AnimationCurves.Cosine },
    stats = { totalSize = 0, totalCount = 0, curCount = 0 },
    mods = {},

    Ui.Frame
    {
        resizeToParent = true,

        Ui.Text
        {
            font = { "medium.ttf", 20 },
            color = 0xFFFFFF,
            hAlign = Ui.H.Center,
		    uniformHeight = true,
            text = Ui.bind():call(
                function(self)
                    local size = self.parent.parent.stats.totalSize
                    local str = ""
                    if size < (1024*1024) then
                        str = string.format(" [%.1f KB] Mods...", size / (1024))
                    elseif size < (1024*1024*1024) then
                        str = string.format(" [%.1f MB] Mods...", size / (1024*1024))
                    else
                        str = string.format(" [%.1f GB] Mods...", size / (1024*1024*1024))
                    end
                    return "Downloading "..(self.parent.parent.stats.totalCount - self.parent.parent.stats.curCount).."/"..self.parent.parent.stats.totalCount..str
                end),
        },

        Ui.Frame
        {
            resizeToParent = true,
            margin = { top = 34 },

            Ui.RectOutline
            {
                resizeToParent = true,
                thickness = 2,
                cornerRadius = 8,
                color = {1, 1, 1, 1},
            },

            Ui.VerticalList
            {
                id = "modlist",
                w = 633,
                h = 11*28,
                margin = { left = 10, top = 10 },
                showScrollbar = false,
                state = {itemsPadding = 2},
            },
        },

        Ui.Text
        {
            id = "andMore",
            font = { "medium.ttf", 20 },
            color = 0xFFFFFF,
            margin = { left = 18, bottom = 10 },
            hAlign = Ui.H.Left,
            vAlign = Ui.V.Bottom,
		    uniformHeight = true,
            text = Ui.bind():call(function(self) return "loc@UI_MOD_AND_MORE,"..tostring(self.parent.parent.stats.curCount-10) end),
        },
    },

    createListItem = function(_obj)
        local frame = Ui.Frame
        {
            mod = {},

            Ui.HorizontalLayout
            {   
                hAlign = Ui.H.Left,

                Ui.Frame
                {
                    w = 320,
                    h = _obj.h,

                    Ui.Text
                    {
                        font = { "medium.ttf", 20 },
                        color = {1, 1, 0.5, 1},
                        margin = { left = 10, top = 2 },
		                uniformHeight = true,
			            text = Ui.bind().parent.parent.parent.mod.name,
                        truncateWidth = 300,
                    },
                },

                Ui.Frame
                {
                    w = 104,
                    h = _obj.h,
                    margin = { left = 2 },

                    Ui.Text
                    {
                        font = { "medium.ttf", 20 },
                        color = 0xFFFFFF,
                        margin = { right = 4, top = 2 },
                        hAlign = Ui.H.Right,
		                uniformHeight = true,
                        text = Ui.bind():call(
                            function(self)
                                local size = self.parent.parent.parent.mod.bytesTotal
                                if size < (1024*1024) then
                                    return string.format("%.1f KB", size / (1024))
                                elseif size < (1024*1024*1024) then
                                    return string.format("%.1f MB", size / (1024*1024))
                                else
                                    return string.format("%.1f GB", size / (1024*1024*1024))
                                end
                            end),
                    },
                },

                Ui.Frame
                {
                    w = 204,
                    h = _obj.h-0,
                    margin = { left = 6, top = 0 },

                    Ui.Rect
                    {
                        w = 144,
                        h = _obj.h-11,
                        cornerRadius = 10,
                        color = {1, 1, 1, 0.2},
                        margin = { left = 2, top = 6 },
                    },

                    Ui.Rect
                    {
                        w = 140,
                        h = _obj.h-15,
                        cornerRadius = 8,
                        color = {1, 1, 0.5, 1},
                        margin = { left = 4, top = 8 },

                        onPreDraw = function(self)
                            self.w = 140 * self.parent.parent.parent.mod.progress
                            self.color = {1, 1, 0.5, 1}
                            if self.parent.parent.parent.mod.installed and self.parent.parent.parent.mod.installedTimer > 0 then
                                self.w = 140
                                self.color = {0, 0.65, 0, 1}
                            end
                        end,
                    },

                    Ui.Text
                    {
                        font = { "medium.ttf", 20 },
                        color = 0xFFFFFF,
                        margin = { right = 8, top = 2 },
                        hAlign = Ui.H.Right,
		                uniformHeight = true,
                        text = Ui.bind():call(function(self) return string.format("%i%%", 100 * self.parent.parent.parent.mod.progress) end),
                    },
                },
            },
        }
        return frame:new(_obj)
    end,

    onPreDraw = function(self)
        local modKeys = tableFilter(ListKeys("mods.pending"), function(id) return string.sub(id, 1, 6) == "steam-" end)
        for _,id in ipairs(modKeys) do
            local mod = tableFirst(self.mods, function(it) return it.id == id end)
            if mod == nil then
                mod =
			    {
                    id              = id,
                    name            = GetString("mods.pending."..id..".name"),
                    installed       = GetBool("mods.pending."..id..".installed"),
                    downloading     = GetBool("mods.pending."..id..".downloading"),
                    bytesDownloaded = GetInt("mods.pending."..id..".bytesDownloaded"),
                    bytesTotal      = math.max(1, GetInt("mods.pending."..id..".bytesTotalHost")),
                    installedTimer  = 0.5,
			    }
                table.insert(self.mods, mod)
            end
        end

		local items = {}
		local downItems = {}
		local installItems = {}
        self.stats.totalSize = 0
        self.stats.totalCount = 0
        for _,m in ipairs(self.mods) do
            m.installed       = GetBool("mods.pending."..m.id..".installed")
            m.downloading     = GetBool("mods.pending."..m.id..".downloading")
            m.bytesDownloaded = GetInt("mods.pending."..m.id..".bytesDownloaded")

			local hostTotal = GetInt("mods.pending."..m.id..".bytesTotalHost")
			local localTotal = GetInt("mods.pending."..m.id..".bytesTotal")	

			m.bytesTotal = math.max(1, hostTotal > 0 and hostTotal or localTotal)
            m.progress        = math.clamp(m.bytesDownloaded / m.bytesTotal, 0, 1)
            self.stats.totalCount = self.stats.totalCount + 1
            if not m.installed then
                self.stats.totalSize = self.stats.totalSize + m.bytesTotal
            end
            if m.installed then
                m.installedTimer = m.installedTimer - GetTimeStep()
                m.progress = 1
            end
            if m.installed and m.installedTimer > 0 then
                table.insert(installItems, self.createListItem{w = 633, h = 28, mod = m})
            elseif m.downloading then
                table.insert(downItems, self.createListItem{w = 633, h = 28, mod = m})
            elseif not m.installed then
                table.insert(items, self.createListItem{w = 633, h = 28, mod = m})
            end
        end

        if #items > 1 then
            table.sort(items, function(a, b) return a.mod.bytesTotal > b.mod.bytesTotal end)
		end
        if #downItems > 1 then
            table.sort(downItems, function(a, b) return a.mod.progress > b.mod.progress end)
		end

        local list = self:findById("modlist")
        list:clear()
        for _,item in ipairs(installItems) do
			list:append(item)
		end
        for _,item in ipairs(downItems) do
			list:append(item)
		end
        for _,item in ipairs(items) do
			list:append(item)
		end

        local count = #installItems + #downItems + #items
        local more = self:findById("andMore")
        more.visible = count > 11
        list.h = math.min(11, count) * 30
        self.h = 50 + list.h + (more.visible and 30 or 0)

        self.stats.curCount = #downItems + #items
    end,

    onShow = function(self)
        self.mods = {}

        local canvas = UiCanvasSize()
        local safeCanvas = UiSafeCanvasSize()
        local dx = (canvas.w - safeCanvas.w) / 2
        local dy = (canvas.h - safeCanvas.h) / 2

        self.x = (safeCanvas.w - self.w) / 2 + dx
        self.y = (safeCanvas.h - self.h) / 2 + dy
    end,
}
