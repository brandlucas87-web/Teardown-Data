#version 2

#include "script/common.lua"

function client.init()
	shapes = FindShapes("explosive")
	trigger = FindTrigger("hint")
	hintarea = FindTrigger("hintarea")
	location = FindLocation("hint")
	intact = true
	arrow = LoadSprite("gfx/arrowdown.png")
	fireHint = false
end

function drawArrow(arrowLocation)
	if GetBool("game.map.enabled") then
		return
	end
	local t = GetLocationTransform(arrowLocation)
	t.rot = QuatLookAt(t.pos, GetCameraTransform().pos)
	local offset = 1.5 + math.sin(4.0*GetTime())*0.5
	t.pos[2] = t.pos[2] + offset
	DrawSprite(arrow, t, 1.3, 1.3, .3, .3, .3, 3, false, true)
	DrawSprite(arrow, t, 1.3, 1.3, 1, 1, 1, 1, true, true)
end

function client.tick(dt)
	if not GetBool("level.complete") then
		if not GetBool("hud.hasnotification") then
			local fc = GetFireCount()
			if not fireHint and fc > 20 then fireHint = true end
			if fireHint and fc < 10 then fireHint = false end

			if fireHint then
				SetString("hud.hintinfo", GetTranslatedStringByKey("UI_HUD_HINT_USE_YOUR"))
			else
				for i=1, #shapes do
					if not IsShapeInTrigger(trigger, shapes[i]) then
						intact = false
					end
				end
				if IsPointInTrigger(hintarea, GetPlayerPos()) and GetPlayerVehicle() == 0 then
					if intact and GetTime() > 25 then
						if not IsPointInTrigger(trigger, GetPlayerPos()) then
							drawArrow(location)
						end
						SetString("hud.hintinfo", GetTranslatedStringByKey("UI_HUD_HINT_PROPANE_TANKS"))
					end
				end
				
				local g = GetPlayerGrabShape()
				if g ~= 0 and HasTag(g, "explosive") then
					if GetString("game.input.curdevice") == "mouse" then
						SetString("hud.hintimage", "ui/hud/tutorial/throw_no_text.png")
						SetString("hud.hintimage.input", "")
					else
						pushHintIcons {
							image = "ui/hud/tutorial/empty.png",
							padding = 10,
							margin = {top = 20},
							input = {
								GetString("game.input.grab.icon"),
								GetString("game.input.usetool.icon"),
							}
						}
					end
					SetString("hud.hintimage.text", GetTranslatedStringByKey("UI_TEXT_TUTORIAL_THROW"))
					SetInt("hud.hintimage.text.offsety", 70)
				end
			end
		end
	end
end
