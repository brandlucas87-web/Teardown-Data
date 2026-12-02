#version 2

#include "game.lua"
#include "script/include/player.lua"

isOutsideTrigger = {}

function server.init()
	ammotrigger = FindTrigger("Ammotrigger")
end

function server.tick(dt)

	for i in PlayersAdded() do
		isOutsideTrigger[i] = true
	end

	for i in PlayersRemoved() do
		isOutsideTrigger[i] = nil
	end

	for i in Players() do
		if IsPointInTrigger(ammotrigger, GetPlayerPos(i)) then
			if isOutsideTrigger[i] then
				for id,tool in pairs(gTools) do
					local enabled = IsToolEnabled(id, i)
					if enabled then
						for j=1, #tool.upgrades do
							local prop = tool.upgrades[j].id
							local value = tool.upgrades[j].default
							local saved = GetInt("savegame.tool."..id.."."..prop)
							if saved > value then
								value = saved
							end

							if prop == "ammo" then
								SetInt("game.tool."..id..".ammo.max", value, true)
								SetToolAmmo(id, value, i)
							else
								SetInt("game.tool."..id.."."..prop, value, true)
							end
						end
					end
				end
				ClientCall(i, "client.notify")
			end
			isOutsideTrigger[i] = false
		else
			isOutsideTrigger[i] = true
		end
	end

end

function client.init()
	refillSound = LoadSound("tool_pickup.ogg")
end

function client.notify()
	PlaySound(refillSound)
	SetString("hud.notification", "loc@UI_HUD_NOTE_AMMO_REFILL")
end