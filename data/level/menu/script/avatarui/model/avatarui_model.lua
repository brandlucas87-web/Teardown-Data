#include "../avatarui_common.lua"
#include "script/player_characters.lua"

Avatar.Character = 
{
    new = function(self, id)
        local obj = 
        {
            id = "default",
            name = "",
            desc = "",
            unlockInfo = "",
            preview = "",
            lockedPreview = "",
            isFamily = false,
            isLocked = false,
            -- char has been recently unlocked and we should indicate it
            isFresh = false,
            -- is focused from UI and corresponding char info should be shown
            isFocused = false,
            -- is selected by user as it's avatar in game (should be updated explicitly)
            isSelected = false,

            animPeriod = 0.0,
            emoteAnimTimer = 0.0,
            idleAnimName = "",
            animator = 0,
            entities = {},

            _requestToShow = false,
            _isShown = false,
            _updateNo = -1,
        }

        setmetatable(obj, { __index = Avatar.Character })

        if id == nil then
            return obj
        end
       
        local charInfo = gPlayerCharacters[id]

        obj.id = id
        obj.name = charInfo.name
        obj.desc = charInfo.description
        obj.unlockInfo = charInfo.unlock_hint
        obj.preview = charInfo.preview
        obj.lockedPreview = charInfo.lockedPreview
        obj.isFamily = charInfo.group == "family"
        
        local isAvailableByDefault = charInfo.availability

        obj.isLocked = not isAvailableByDefault
        local unlockedKey = Avatar.getUnlockKey(id, charInfo)
        if HasKey(unlockedKey) then
            obj.isLocked = not GetBool(unlockedKey)
        end

        obj.isFresh = GetBool("savegame.freshcharacters." .. obj.id)
        obj.isSelected = GetString("savegame.player.character") == obj.id 

        return obj
    end,

    hide = function(self)
        Avatar.Character._hideQueue[#self._hideQueue + 1] = self
    end,

    destroy = function(self)
        for i=1, #self.entities do
            Delete(self.entities[i])
        end
        self.entities = {}

        self._isShown = false
    end,

    show = function(self)
        if self._isShown or self._requestToShow then
            return
        end

        self._requestToShow = true
    end,

    select = function(self)
        if self.isLocked then
            return
        end

        SetString("savegame.player.character", self.id)
        self:clearFresh()
    end,

    clearFresh = function(self)
        local freshKey = "savegame.freshcharacters." .. self.id
        if HasKey(freshKey) then
            SetBool(freshKey, false)
        end
        self.isFresh = false
    end,

    postUpdate = function(self, dt)
        -- delete requested to hide chars first
        if #Avatar.Character._hideQueue > 0 then
            for char in iter(Avatar.Character._hideQueue) do
                char:destroy()
            end
            Avatar.Character._hideQueue = {}
        end

        if not self._isShown and self._requestToShow then
            self:_spawn()
            self._isShown = true
            self._requestToShow = false
            self:clearFresh()
        end

        if self.animator == 0 then
            return
        end

        PlayAnimationLoop(self.animator, self.idleAnimName)

        if not self.isLocked then
            self.emoteAnimTimer = self.emoteAnimTimer - dt
            if self.emoteAnimTimer <= 0 then
                PlayAnimation(self.animator, "emote_1")
                self.emoteAnimTimer = self.animPeriod + 10 + 20 * math.random()
            end
        end
    end,

    _hideQueue = {},

    _spawn = function(self)
        self.entities = {}

        local character = gPlayerCharacters[self.id]
        if character == nil then
            return
        end

        local characterPath = character.path
        local spawn_tm = GetLocationTransform(FindLocation("select_spawnpos", true))
        if self.isLocked then
            self.entities = SpawnLayer(characterPath, "$LOCKED", spawn_tm, false, false)
        else
            self.entities = Spawn(characterPath, spawn_tm, false, false)
        end
        for _, e in pairs(self.entities) do
            if GetEntityType(e) == "animator" then
                self.animator = e
                break
            end
        end
        self.idleAnimName = "idle_menu"
        SetAnimationClipFade(self.animator, "emote_1", 0.5, 0.5)
        self.animPeriod = GetAnimationClipDuration(self.animator, "emote_1")
        self.emoteAnimTimer = 0
    end
}


Avatar.CarouselItem =
{
    isFocused = false,
    -- indicates whether item references only one char or group of chars (family, modded)
    charGroup = "",
    -- array of refs to relating char models
    chars = {},

    overridePreview = nil,
    getPreview = function(self)
        if self.overridePreview then
            return self.overridePreview
        end

        if #self.chars == 0 then
            return ""
        end

        if self.chars[1].isFamily then
            return "avatarui/resources/preview_default.png"
        end

        return self.chars[1].preview
    end,

    getLockedPreview = function(self)
        return self.chars[1].lockedPreview
    end,

    isLocked = function(self)
        return self.chars[1].isLocked
    end,

    hasSelected = function(self)
        return tableAny(self.chars, function(c) return c.isSelected end)
    end,

    hasFresh = function(self)
        return tableAny(self.chars, function(c) return c.isFresh end)
    end,

    updateSelection = function(self)
        local id = GetString("savegame.player.character")
        tableForEach(self.chars, function(c) c.isSelected = (c.id == id) end)
    end,

    new = function(self, chars, charGroup)
        local it = deepcopy(self)
        it.chars = chars
        it.charGroup = charGroup

        return it
    end,
}

function Avatar.getUnlockKey(charId, charData)
    if not charData then
        return ""
    end

    return (charData.modId == nil) and ("savegame.characters." .. charId) or ("savegame.mod." .. charData.modId.. "." ..charData.availabilityKey)
end

function Avatar.canShowChar(charId, charData)
    -- all family memembers are available by default
    if charData.group == "family" then
        return true
    end

    if charData.group == "modded" and IsMultiplayer() then
        return false
    end

    local isCharacterNotHidden = not charData.hidden
    local isCharacterUnlocked = charData.availability

    if not isCharacterUnlocked then
        local checkUnlockKey = Avatar.getUnlockKey(charId, charData)
        isCharacterUnlocked = GetBool(checkUnlockKey)
    end

    return isCharacterNotHidden or isCharacterUnlocked
end


function Avatar.getModel()
    validateAvailableCharacters()

    -- build a tree of char ids taking into account that they can be grouped
    local charIds = {}

    for charId, charData in pairs(gPlayerCharacters) do
        if Avatar.canShowChar(charId, charData) then
            if charData.group then
                charIds[charData.group] = charIds[charData.group] or {}
                local t = charIds[charData.group]
                local order = gPlayerCharacters[charId].order
                t[order and order or (#t + 1)] = charId
            else
                charIds[charId] = { charId }
            end
        end
    end

    local model = {}
    for key, _ in pairs(charIds) do
        local charModels = {}
        for id in iter(charIds[key]) do
            local charModel = Avatar.Character:new(id)
            charModel.modId = (key == "modded") and gPlayerCharacters[id].modId or nil
            charModels[#charModels + 1] = charModel
        end

        local carouselItem = Avatar.CarouselItem:new(charModels, key)
        model[#model + 1] = carouselItem
    end

    if not IsMultiplayer() then
        -- create stub for empty modded character menu
        if not charIds["modded"] then
            local charModel = Avatar.Character:new()

            charModel.id = "stub"
            charModel.name = "loc@UI_MODDED_CHARACTERS"
            charModel.desc = "loc@UI_DISCOVER_MODS"
            charModel.preview = Avatar.defaultModdedPreviewPath
            charModel.isLocked = false

            local carouselItem = Avatar.CarouselItem:new({ charModel }, "modded")
            model[#model + 1] = carouselItem
        end

        local modded = tableFirst(model, function(it) return it.charGroup == "modded" end)
        local it = tableFirst(modded.chars, function(it) return it.isSelected end)
        modded.overridePreview = Avatar.defaultModdedPreviewPath
    end

    return model
end
