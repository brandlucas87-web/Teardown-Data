#include "ui/helpers/table.lua"

------------------------------------------------------------------------------
-- Player characters
------------------------------------------------------------------------------

gPlayerCharacters = {}

gPlayerCharacters["sven_lagom"] = 
{
    name = "loc@CHAR_NAME_PLAYER_SVEN",
    path = "player/player_sven_lagom.xml",

    anim_speed = 0.8,
    tool_offset = Vec(0,0,0),
    height = 1.95,

    description = "loc@CHAR_DESC_PLAYER",
    unlock_hint = "",
    availability = true,
    hidden = false,
    preview = "avatarui/resources/preview_sven.png",
    lockedPreview = "",

    group = "family",
    order = 1
}

gPlayerCharacters["lisa_lagom"] = 
{
    name = "loc@CHAR_NAME_PLAYER_LISA",
    path = "player/player_lisa_lagom.xml",

    anim_speed = 0.8,
    tool_offset = Vec(0,0,0),
    height = 1.95,

    description = "loc@CHAR_DESC_PLAYER",
    unlock_hint = "",
    availability = true,
    hidden = false,
    preview = "avatarui/resources/preview_lisa.png",
    lockedPreview = "",

    group = "family",
    order = 2
}

gPlayerCharacters["keiko_lagom"] = 
{
    name="loc@CHAR_NAME_PLAYER_KEIKO",
    path="player/player_keiko_lagom.xml",

    anim_speed = 0.8,
    tool_offset = Vec(0,0,0),
    height = 1.95,

    description = "loc@CHAR_DESC_PLAYER",
    unlock_hint = "",
    availability = true,
    hidden = false,
    preview = "avatarui/resources/preview_keiko.png",
    lockedPreview = "",

    group = "family",
    order = 3
}

gPlayerCharacters["maria_lagom"] = 
{
    name = "loc@CHAR_NAME_PLAYER_MARIA",
    path = "player/player_maria_lagom.xml",

    anim_speed = 0.8,
    tool_offset = Vec(0,0,0),
    height = 1.95,

    description = "loc@CHAR_DESC_PLAYER",
    unlock_hint = "",
    availability = true,
    hidden = false,
    preview = "avatarui/resources/preview_maria.png",
    lockedPreview = "",

    group = "family",
    order = 4
}

gPlayerCharacters["fumiaki_lagom"] = 
{
    name = "loc@CHAR_NAME_PLAYER_FUMIAKI",
    path = "player/player_fumiaki_lagom.xml",

    anim_speed = 0.8,
    tool_offset = Vec(0,0,0),
    height = 1.95,

    description = "loc@CHAR_DESC_PLAYER",
    unlock_hint = "",
    availability = true,
    hidden = false,
    preview = "avatarui/resources/preview_fumiaki.png",
    lockedPreview = "",

    group = "family",
    order = 5
}

gPlayerCharacters["carlos_lagom"] = 
{
    name = "loc@CHAR_NAME_PLAYER_CARLOS",
    path = "player/player_carlos_lagom.xml",

    anim_speed = 0.8,
    tool_offset = Vec(0,0,0),
    height = 1.95,

    description = "loc@CHAR_DESC_PLAYER",
    unlock_hint = "",
    availability = true,
    hidden = false,
    preview = "avatarui/resources/preview_carlos.png",
    lockedPreview = "",

    group = "family",
    order = 6
}

gPlayerCharacters["nils_andree"] = 
{
    name="loc@CHAR_NAME_NILS_ANDREE",
    path="player/player_nils_andree.xml",

    anim_speed = 0.8,
    tool_offset = Vec(0,0,0),
    height = 2.0,

    description="loc@CHAR_DESC_NILS_ANDREE",
    unlock_hint="loc@CHAR_HINT_NILS_ANDREE",
    availability=false,
    hidden=true,
    preview="avatarui/resources/preview_nils.png",
    lockedPreview="avatarui/resources/preview_locked_nils.png"
}

gPlayerCharacters["gina_campbell"] = 
{
    name="loc@CHAR_NAME_GINA_CAMPBELL",
    path="player/player_gina_campbell.xml",

    anim_speed = 0.85,
    tool_offset = Vec(0,0,0),
    height = 1.9,

    description="loc@CHAR_DESC_GINA_CAMPBELL",
    availability=false,
    hidden=true,
    preview="avatarui/resources/preview_gina.png",
    lockedPreview="avatarui/resources/preview_locked_gina.png"
}

gPlayerCharacters["billy_bones_jones"] = 
{
    name="loc@CHAR_NAME_BB_JONES",
    path="player/player_billy_bones_jones.xml",

    anim_speed = 0.8,
    tool_offset = Vec(0,0,0),
    height = 1.95,

    description="loc@CHAR_DESC_BB_JONES",
    availability=false,
    hidden=true,
    preview="avatarui/resources/preview_bbj.png",
    lockedPreview="avatarui/resources/preview_locked_bbj.png"
}

gPlayerCharacters["chris_seabranch"] = 
{
    name="loc@CHAR_NAME_SEABRANCH",
    path="player/player_chris_seabranch.xml",

    anim_speed = 0.75,
    tool_offset = Vec(0,0,0),
    height = 1.95,

    description="loc@CHAR_DESC_SEABRANCH",
    unlock_hint="loc@CHAR_HINT_SEABRANCH",
    availability=false,
    hidden=false,
    preview="avatarui/resources/preview_chris.png",
    lockedPreview="avatarui/resources/preview_locked_chris.png"
}

gPlayerCharacters["freya"] = 
{
    name="loc@CHAR_NAME_FREYA",
    path="player/player_freya.xml",

    anim_speed = 0.85,
    tool_offset = Vec(0,0,0),
    height = 1.95,

    description="loc@CHAR_DESC_FREYA",
    unlock_hint="loc@CHAR_HINT_FREYA",
    availability=false,
    hidden=false,
    preview="avatarui/resources/preview_freya.png",
    lockedPreview="avatarui/resources/preview_locked_freya.png"
}

gPlayerCharacters["ingrid_funke"] = 
{
    name="loc@CHAR_NAME_INGRID_FUNKE",
    path="player/player_ingrid_funke.xml",

    anim_speed = 0.85,
    tool_offset = Vec(0,0,0),
    height = 1.95,

    description="loc@CHAR_DESC_INGRID_FUNKE",
    unlock_hint="loc@CHAR_HINT_INGRID_FUNKE",
    availability=false,
    hidden=false,
    preview="avatarui/resources/preview_ingrid.png",
    lockedPreview="avatarui/resources/preview_locked_ingrid.png"
}

gPlayerCharacters["magnus"] = 
{
    name="loc@CHAR_NAME_MAGNUS_ENSTORING",
    path="player/player_magnus.xml",

    anim_speed = 0.8,
    tool_offset = Vec(0,0,0),
    height = 1.95,

    description="loc@CHAR_DESC_MAGNUS_ENSTORING",
    unlock_hint="loc@CHAR_HINT_MAGNUS_ENSTORING",
    availability=false,
    hidden=false,
    preview="avatarui/resources/preview_magnus.png",
    lockedPreview="avatarui/resources/preview_locked_magnus.png"
}

gPlayerCharacters["monty_quilez"] = 
{
    name="loc@CHAR_NAME_MONTY_QUILEZ",
    path="player/player_monty_quilez.xml",

    anim_speed = 0.8,
    tool_offset = Vec(0,0,0),
    height = 1.95,

    description="loc@CHAR_DESC_MONTY_QUILEZ",
    unlock_hint="loc@CHAR_HINT_MONTY_QUILEZ",
    availability=false,
    hidden=false,
    preview="avatarui/resources/preview_monty.png",
    lockedPreview="avatarui/resources/preview_locked_monty.png"
}

gPlayerCharacters["parisa"] = 
{
    name="loc@CHAR_NAME_PARISA",
    path="player/player_parisa.xml",

    anim_speed = 0.8,
    tool_offset = Vec(0,0,0),
    height = 1.95,

    description="loc@CHAR_DESC_PARISA",
    unlock_hint="loc@CHAR_HINT_PARISA",
    availability=false,
    hidden=false,
    preview="avatarui/resources/preview_parisa.png",
    lockedPreview="avatarui/resources/preview_locked_parisa.png"
}

gPlayerCharacters["sam_sandstream"] = 
{
    name="loc@CHAR_NAME_SAM_SANDSTREAM",
    path="player/player_sam_sandstream.xml",

    anim_speed = 0.8,
    tool_offset = Vec(0,0,0),
    height = 1.95,

    description="loc@CHAR_DESC_SAM_SANDSTREAM",
    unlock_hint="loc@CHAR_HINT_SAM_SANDSTREAM",
    availability=false,
    hidden=false,
    preview="avatarui/resources/preview_sam.png",
    lockedPreview="avatarui/resources/preview_locked_sam.png"
}

gPlayerCharacters["bjorn"] = 
{
    name="loc@CHAR_NAME_BJORN",
    path="player/player_bjorn.xml",

    anim_speed = 0.8,
    tool_offset = Vec(0,0,0),
    height = 1.95,

    description="loc@CHAR_DESC_BJORN",
    unlock_hint="loc@CHAR_HINT_BJORN",
    availability=false,
    hidden=true,
    preview="avatarui/resources/preview_bjorn.png",
    lockedPreview="avatarui/resources/preview_locked_bjorn.png"
}

gPlayerCharacters["spacesuit"] = 
{
    name="loc@CHAR_NAME_SPACESUIT",
    path="player/player_spacesuit.xml",

    anim_speed = 0.8,
    tool_offset = Vec(0,0,0),
    height = 1.95,

    description="loc@CHAR_DESC_SPACESUIT",
    unlock_hint="loc@CHAR_HINT_SPACESUIT",
    availability=false,
    hidden=true,
    preview="avatarui/resources/preview_spacesuit.png",
    lockedPreview="avatarui/resources/preview_locked_spacesuit.png"
}

gPlayerCharacters["james_thorvaldsson"] = 
{
    name = "loc@CHAR_NAME_JAMES",
    path = "player/player_james_thorvaldsson.xml",

    anim_speed = 0.8,
    tool_offset = Vec(0,0,0),
    height = 1.95,

    description="loc@CHAR_DESC_JAMES",
    unlock_hint="loc@CHAR_HINT_JAMES",
    availability=false,
    hidden=true,
    preview="avatarui/resources/preview_james.png",
    lockedPreview="avatarui/resources/preview_locked_james.png"
}

gPlayerCharacters["rallyskuggan"] = 
{
    name = "loc@CHAR_NAME_RALLYSKUGGAN",
    path = "player/player_rallyskuggan.xml",

    anim_speed = 0.8,
    tool_offset = Vec(0,0,0),
    height = 1.95,

    description="loc@CHAR_DESC_RALLYSKUGGAN",
    unlock_hint="loc@CHAR_HINT_RALLYSKUGGAN",
    availability=false,
    hidden=false,
    preview="avatarui/resources/preview_rallyskuggan.png",
    lockedPreview="avatarui/resources/preview_locked_rallyskuggan.png"
}

function validateAvailableCharacters()
    --- Do not refresh charachters on consoles
    if IsRunningOnPC() then
        Command("mods.refreshcharacters")
    end

    gPlayerCharacters = tableKeyValueFilter(gPlayerCharacters, function(_, it) return (it.modId == nil) or (it.modId == "") end)

    -- Set hidden state
    local isTimeCampersInstalled = GetInt("dlc.available.TimeCampers") == 3
    gPlayerCharacters["nils_andree"].hidden = not isTimeCampersInstalled

    local isFolkraceInstalled = GetInt("dlc.available.Folkrace") == 3
    gPlayerCharacters["bjorn"].hidden = not isFolkraceInstalled
    
    local isGreenwashGambitInstalled = GetInt("dlc.available.Space") == 3
    gPlayerCharacters["spacesuit"].hidden = not isGreenwashGambitInstalled

    updateGameCharactersRegistryInfo()

    local charactersTag = "characters"
    local avatarsMods = ListKeys(charactersTag)
    for _, modName in ipairs(avatarsMods) do
        if string.find(modName, "-") then -- internal characters are also added to registry but they do not have a mod id 

            local avatarsLocalIds = ListKeys(charactersTag .. "." .. modName)
            for _, avatarLocalId in ipairs(avatarsLocalIds) do
                local key = charactersTag .. "." .. modName .. "." .. avatarLocalId
                local avatarId = modName.."."..avatarLocalId
                
                local toolOffsetStr = GetString(key .. ".tool_offset")
                local pattern = "%((%d+%.%d+), (%d+\.%d+), (%d+\.%d+)%)"
                local toolOffsetX, toolOffsetY, toolOffsetZ = toolOffsetStr:match(pattern)
                
                gPlayerCharacters[avatarId] = {
                    modId = modName,
                    name = GetString(key..".name"),
                    path = GetString(key),
                    group = "modded",
                    anim_speed = GetFloat(key .. ".anim_speed"),
                    tool_offset = Vec(toolOffsetX, toolOffsetY, toolOffsetZ),
                    height = GetFloat(key .. ".height"),
                    description = GetString(key..".description"),
                    availability = GetBool(key..".availability"),
                    availabilityKey = GetString(key..".availabilityKey"),
                    hidden = GetBool(key..".hidden"),
                    preview = GetString(key .. ".preview"),
                    lockedPreview = GetString(key .. ".preview"),
                }
                if gPlayerCharacters[avatarId].preview == "" then
                    gPlayerCharacters[avatarId].preview = "avatarui/resources/preview_mod.png"
                end
            end

        end
    end

    local isTimeCampersInstalled = GetInt("dlc.available.TimeCampers") == 3
    gPlayerCharacters["nils_andree"].hidden = not isTimeCampersInstalled

    local isFolkraceInstalled = GetInt("dlc.available.Folkrace") == 3
    gPlayerCharacters["bjorn"].hidden = not isFolkraceInstalled
    
    local isGreenwashGambitInstalled = GetInt("dlc.available.Space") == 3
    gPlayerCharacters["spacesuit"].hidden = not isGreenwashGambitInstalled

    local isRelicHuntersInstalled = GetInt("dlc.available.relichunters") == 3
    gPlayerCharacters["james_thorvaldsson"].hidden = not isRelicHuntersInstalled

    -- check if selected character is missing
    local selectedId = GetString("savegame.player.character")
    local exists = tableKeyValueFirst(gPlayerCharacters, function(k, v) return k == selectedId end) ~= nil
    if not exists then
        SetString("savegame.player.character", "")
    end


end

function updateGameCharactersRegistryInfo()
    for key, value in pairs(gPlayerCharacters) do
        local charId = key
        local available = GetBool("savegame.characters."..charId)
        local regKey = "characters."..key
        SetString(regKey, value.path)
        SetString(regKey..".name", value.name)
        SetString(regKey..".description", value.description)
        SetString(regKey..".preview", "level/menu/script/"..value.preview)
        SetFloat(regKey..".anim_speed", value.anim_speed)
	    SetFloat(regKey..".height", value.height)
	    SetString(regKey..".tool_offset", "("..value.tool_offset[1]..", "..value.tool_offset[2]..", "..value.tool_offset[3]..")")
	    SetBool(regKey..".availability", available)
	    SetBool(regKey..".hidden", value.hidden)
        SetBool(regKey..".builtin", true)
    end
end