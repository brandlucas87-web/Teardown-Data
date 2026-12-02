#version 2
#include "script/include/common.lua"
#include "script/include/player.lua"

amount = GetFloatParam("amount", 4)
tool = GetStringParam("tool", "none")
outline = GetBoolParam("outline", false)

pickupAlpha = nil

function server.init()
	ammo = FindBody("ammo")
	SetTag(ammo, "interact", "Pick up")
	refillSound = LoadSound("tool_pickup.ogg")
end

function server.tick(dt)
	for i in Players() do
		if GetPlayerInteractBody(i) == ammo and InputPressed("interact", i) and GetPlayerHealth(i) > 0 then
			PlaySound(refillSound, GetBodyTransform(ammo).pos)

			if HasTag(ammo, "amount") then -- amount tag on body will override
				amount =  GetTagValue(ammo, "amount")
			end

			local newAmount = amount
			local isNewTool = true
			if IsToolEnabled(tool, i) then
				newAmount = GetToolAmmo(tool, i) + amount
				isNewTool = false
			else
				SetToolEnabled(tool, true, i)
			end

			SetToolAmmo(tool, newAmount, i)

			if isNewTool then
				SetPlayerTool(tool, i)
			end
			
			Delete(ammo)
		end
	end
end


---------------------------------------------------------------------------------

function client.init()
	ammo = FindBody("ammo")
end

function client.tick(dt)
	if outline then
		--Outline and picking info
		if IsBodyVisible(ammo, 6, true) then
			if pickupAlpha == nil then
				pickupAlpha = 1
			end
		else
			pickupAlpha = nil
		end
		if pickupAlpha then
			pickupAlpha = pickupAlpha - GetTimeStep()*2
			if pickupAlpha > 0 and GetPlayerHealth() > 0.0 then
				DrawBodyHighlight(ammo, pickupAlpha)
			end
		end
	end
end