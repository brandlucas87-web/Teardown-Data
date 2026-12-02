#version 2

#include "script/include/player.lua"
#include "script/include/common.lua"
#include "player_locomotion.lua"
#include "player_characters.lua"
#include "ui/debug.lua"


------------------------------------------------------------------------
DEFAULT_CHARACTER_ID = "sven_lagom"

characters = {}

function Character()
	local character = {}
	character.id = ""
	character.animator = 0
	character.shapes = {}
	character.entities = {}
	character.toolOffset = Vec(0, 0, 0)
	character.locomotion = {}
	character.color = nil
	return character
end

local gDeploy = GetBool("game.deploy")

function spawnPlayer(character_id, index, color, characterChanged)
	local character = characters[index]

    local animator = character.animator
    local entities = character.entities
    local locomotion = character.locomotion
    for i=1, #character.entities do
        entities[#entities+1] = character.entities[i]
    end

    character.id = ""
    character.animator = 0
    character.shapes = {}
    character.entities = {}
    character.toolOffset = Vec(0, 0, 0)
    character.color = color

    if gPlayerCharacters[character_id] ~= nil then
        local characterPath = gPlayerCharacters[character_id].path

		-- NOTE(grundlett): For now, lets expose just the path for the character. In reality, we could
		-- expose everything from this gPlayerCharacters table in a similar way as the tools, but this
		-- allows us more freedom to change in the future. All I can really think of is maybe exposing
		-- the Localized name, but I think this is good enough.
		SetString("game.player.character.path", characterPath)

	    local tm = GetPlayerTransform(index)

        if color ~= nil then
	        character.entities = SpawnLayer(characterPath, "$TINT", tm, false, false, color)
        else
	        character.entities = Spawn(characterPath, tm)
        end

	    character.shapes = {}
	    for e=1, #character.entities do
		    if GetEntityType(character.entities[e]) == "animator" then
			    character.animator = character.entities[e]
		    end
		    if GetEntityType(character.entities[e]) == "shape" and not HasTag(character.entities[e], "proxy") then
			    character.shapes[#character.shapes+1] = character.entities[e]
		    end
	    end

        local leftHandWeight = 0.0
        local rightHandWeight = 0.0
        if character.locomotion ~= nil and character.locomotion.animState ~= nil then
            leftHandWeight = character.locomotion.animState.leftHandWeight
            rightHandWeight = character.locomotion.animState.rightHandWeight
        end

        character.locomotion = Locomotion(character.animator, index)

        character.locomotion.params.animSpeed  = gPlayerCharacters[character_id].anim_speed
        character.locomotion.params.charHeight = gPlayerCharacters[character_id].height

        locomotion_init(character.locomotion)
        character.locomotion.animState.leftHandWeight = leftHandWeight
        character.locomotion.animState.rightHandWeight = rightHandWeight

        character.toolOffset = gPlayerCharacters[character_id].tool_offset
        character.id = character_id

        if animator ~= 0 and not characterChanged then
            --Copy transforms, attachments and sync anims
            CopyAnimatorState(animator, character.animator, characterChanged)

            --Reuse old tables
            if locomotion ~= nil then
                character.locomotion.animState = locomotion.animState
                character.locomotion.params = locomotion.params
            end
        end

	    SetPlayerAnimator(character.animator, index)

	    for i=1, #entities do
            Delete(entities[i])
	    end
    end
end


function checkPlayerCharacters()
	for p in Players() do
		local character = characters[p]

		if character == nil then
			character = Character()
			characters[p] = character
		end

		local characterId = GetPlayerCharacter(p)
		if GetBool("game.inputreplay.active") and IsPlayerLocal(p) then
			characterId = GetString("game.player.character")
		end 

		if gPlayerCharacters[characterId] == nil then
			characterId = DEFAULT_CHARACTER_ID
		end

        local usesColor, color_r, color_g, color_b = GetPlayerColor(p)
        local colorChanged = usesColor ~= (character.color ~= nil)
        if usesColor and character.color ~= nil then
            if VecLength(VecSub(Vec(color_r, color_g, color_b), character.color)) > 0.01 then
                colorChanged = true
            end
        end

		if characterId ~= character.id or colorChanged then
            if usesColor then
		        spawnPlayer(characterId, p, Vec(color_r, color_g, color_b), characterId ~= character.id)
            else
		        spawnPlayer(characterId, p, nil, characterId ~= character.id)
            end
		end
	end
end


------------------------------------------------------------------------
function client.init()
    if GetString("game.levelid") == "menu" then
        return
    end

    validateAvailableCharacters()
end

function client.postUpdate(dt)
	for p in Players() do
		local character = characters[p]
		if character ~= nil and character.animator ~= 0 then
			locomotion_tick(character.locomotion, dt)
		end
	end
end

function client.tick(dt)
    if GetString("game.levelid") == "menu" then
        return
    end

    checkPlayerCharacters()

	local alive = {}
	for p in Players() do
		alive[p] = p

		if not gDeploy and changePlayerCharacter then
			changePlayerCharacter()
		end

		local character = characters[p]

		if character ~= nil then
			SetToolOffset(character.toolOffset, p)

			if character.animator ~= 0 then
				locomotion_frame_tick(character.locomotion, dt)
			end
		end
	end

	for p, _ in pairs(characters) do
		if alive[p] == nil then
			client.character_die(p)
		end
	end

	for p in PlayersRemoved() do
		local playerId = p
		local character = characters[playerId]
		if character ~= nil then
			for i=1, #character.entities do
				Delete(character.entities[i])
			end
			character.shapes = {}
			character.entities = {}
			character.animator = 0
		end
	end
end

function character_setVisibility(index)
	local visible = (GetPlayerVehicle() ~= 0 or GetBool("game.thirdperson"))
	if (GetPlayerVehicle() ~= 0 and GetBool("game.camera.mode.drive")) then
        visible = false
    end
    local character = characters[index]
    local dead = not character.locomotion.animState.alive
    for i=1,#character.shapes do
        local character_shape = character.shapes[i]

	    --if visible or dead or (HasTag(b, "neck")==false and HasTag(b, "head")==false) then
	    if visible or dead then
		    RemoveTag(character_shape, "invisible")
	    else
		    SetTag(character_shape, "invisible")
	    end
    end
end

function client.character_die(index)
	local character = characters[index]

    if character ~= nil then
        character.locomotion.animState.alive = false
        MakeRagdoll(character.animator)
    end
end

function client.character_live(index)
	local character = characters[index]

    if character ~= nil then
        character.locomotion.animState.alive = true
        UnRagdoll(character.animator)
    end
end

function client.character_hit(victim, point, imp)

	local character = characters[victim]
	if character ~= nil and not character.locomotion.animState.alive then
        QueryInclude("player")
		for p in Players() do
			if p ~= victim then
				QueryRejectPlayer(p)
			end
		end

		local hit, _, _, closestShape = QueryClosestPoint(point, 1.0)
		local closestBody = GetShapeBody(closestShape)
		if hit and closestBody ~= 0 then

			local playerBodies = GetPlayerBodies(victim)
			for i=1, #playerBodies do
				local b = playerBodies[i]
				if b == closestBody then
					hit = true
					break
				else
					hit = false
				end
			end
			if hit then
				ApplyBodyImpulse(closestBody, point, VecScale(imp, 1))
			end
		end
    end
end


server.alive = {}

function server.tick()
	for p in PlayersAdded() do
		server.alive[p] = true
	end

	for p in PlayersRemoved() do
		server.alive[p] = nil
	end

	for p in Players() do
		if GetPlayerHealth(p) > 0 and not server.alive[p] then
			ClientCall(0, "client.character_live", p)
			server.alive[p] = true
		elseif GetPlayerHealth(p) <= 0 and server.alive[p]  then
			ClientCall(0, "client.character_die", p)
			server.alive[p] = false
		end
	end

	local c = GetEventCount("playerhurt")
	for i=1,c do
		local victim, _before, after, _attacker, point, impulse = GetEvent("playerhurt", i)
		-- Only call character_hit for hits to already-dead bodies, not the killing blow
		if not server.alive[victim] and after <= 0 then
			ClientCall(0, "client.character_hit", victim, point, impulse)
		end
	end
end
