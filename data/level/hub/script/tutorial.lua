#version 2

#include "script/include/player.lua"

#include "script/common.lua"
#include "script/wheels.lua"

function server.disableAllTools(p)
	local tools = ListKeys("game.tool")
	for i=1,#tools do
		SetToolEnabled(tools[i], false, p)
	end
	SetPlayerTool("none", p)
end

function server.init()
	enabled = true
	if GetBool("savegame.mission.mall_intro") then
		enabled = false
		Delete(FindBody("bus"))
		return
	end

	server.disableAllTools(GetLocalPlayer())

	gateLocation = FindLocation("gate")
	gateTrigger = FindTrigger("gate")
	gateNearTrigger = FindTrigger("gatenear")
	gateDoneTrigger = FindTrigger("gatedone")
	gateNear = false
	gateDone = false

	doorLocation = FindLocation("door")
	doorTrigger = FindTrigger("door")
	doorRubbleTrigger = FindTrigger("rubble")
	doorDoneTrigger = FindTrigger("doordone")
	doorRubbleDone = false
	doorDone = false

	toolsLocation = FindLocation("tools")
	toolsTrigger = FindTrigger("tools")
	toolsDone = false

	fuseLocation = FindLocation("fuse")
	fuseOutsideTrigger = FindTrigger("fuseoutside")
	fuseInsideTrigger = FindTrigger("fuseinside")
	fuseLight = FindShape("fuselight")
	fuseBody = FindBody("fuse")
	fuseDone = false

	terminalLocation = FindLocation("terminal")
	terminalTrigger = FindTrigger("terminal")
	terminalDone = false

	powerOn = LoadSound("LEVEL/script/tutorial/poweron.ogg")

	--Turn off tv and terminal and make them non-interactive until power is on
	tv = FindScreen("tv", true)
	terminal = FindScreen("terminal", true)
	SetScreenEnabled(tv, false)
	SetScreenEnabled(terminal, false)
	RemoveTag(GetShapeBody(GetScreenShape(tv)), "interact")
	RemoveTag(GetShapeBody(GetScreenShape(terminal)), "interact")

	--Turn off all the lights
	lights = FindShapes("light", true)
	for i=1, #lights do
		SetShapeEmissiveScale(lights[i], 0)
	end

	for p in Players() do
		server.disableAllTools(p)
	end

	--gateDone = true
	--doorDone = true
	--toolsDone = true

	bus = FindBody("bus")
	busVel = Vec(0,0,0)
	busTransform = GetBodyTransform(bus)
	busSound = LoadSound("LEVEL/script/tutorial/bus.ogg")
	busActive = false

	wheelInit(bus)
end


function anyoneInTrigger(t)
	for i in Players() do
		if IsPointInTrigger(t, GetPlayerTransform(i).pos) then
			return true
		end
	end
	return false
end


function server.tick(dt)
	for i in PlayersAdded() do
		local loc = FindLocation("defaultplayer", true)
		if not enabled then
			SetPlayerSpawnTransform(GetLocationTransform(loc), i)
		end

		if not toolsDone then
			server.disableAllTools(i)
		end
	end

	shared.arrowLocation = nil
	shared.hint = nil

	if not enabled then
		return
	end

	if GetTime() > 2.5 then
		if not busActive then
			PlaySound(busSound)
			busActive = true
		end
		local fwd = TransformToParentVec(busTransform, Vec(0, 0, 1))
		busVel = VecAdd(busVel, VecScale(fwd, dt*2.0))
		busTransform.pos = VecAdd(busTransform.pos, VecScale(busVel, dt))
		wheelUpdate(-VecLength(busVel))
		SetBodyTransform(bus, busTransform)
	end

	if not gateDone then
		if anyoneInTrigger(gateTrigger) then
			shared.hint = "opendoor"
		else
			if not gateNear and anyoneInTrigger(gateNearTrigger) then
				gateNear = true
				Command("pros.eventTutorial", "1")
			end
			if gateNear then
				shared.hint = "openthegate"
				shared.arrowLocation = gateLocation
			else
				shared.hint = "walkhome"
			end
		end
		if anyoneInTrigger(gateDoneTrigger) then
			gateDone = true
			Command("pros.eventTutorial", "2")
		end
	elseif not doorDone then
		if anyoneInTrigger(doorTrigger) then
			if not doorRubbleDone and IsTriggerEmpty(doorRubbleTrigger) then
				doorRubbleDone = true
			end
			if doorRubbleDone then
				shared.hint = "opendoor"
			else
				shared.hint = "hold"
			end
		else
			shared.hint = "goinside"
			shared.arrowLocation = doorLocation
		end
		if anyoneInTrigger(doorDoneTrigger) then
			doorDone = true
			Command("pros.eventTutorial", "3")
		end
	elseif not toolsDone then
		shared.hint = "tools"
		if not anyoneInTrigger(toolsTrigger) then
			shared.arrowLocation = toolsLocation
		end
		if GetBool("game.tool.sledge.enabled") and GetBool("game.tool.spraycan.enabled") and GetBool("game.tool.extinguisher.enabled") then
			toolsDone = true
			Command("pros.eventTutorial", "4")
		end
	elseif not fuseDone then
		SetTag(fuseBody, "interact", "loc@REPLACE_FUSE")
		if anyoneInTrigger(fuseOutsideTrigger) then
			shared.hint = "usetool"
		elseif anyoneInTrigger(fuseInsideTrigger) then
			shared.hint = "flashlight"
		else
			shared.hint = "replacefuse"
			shared.arrowLocation = fuseLocation
		end
		for p in Players() do
			if GetPlayerInteractBody(p) == fuseBody and InputPressed("interact", p) then
				PlaySound(powerOn, GetPlayerPos(p))
				RemoveTag(fuseBody, "interact")
				fuseDone = true
				Command("pros.eventTutorial", "5")
				SetShapeEmissiveScale(fuseLight, 0)
				for i=1, #lights do
					SetShapeEmissiveScale(lights[i], 1)
				end
				SetScreenEnabled(tv, true)
				SetScreenEnabled(terminal, true)
				SetTag(GetShapeBody(GetScreenShape(tv)), "interact")
				SetTag(GetShapeBody(GetScreenShape(terminal)), "interact")
			end
		end
	elseif not terminalDone then
		if not anyoneInTrigger(fuseInsideTrigger) then
			if not anyoneInTrigger(terminalTrigger) then
				shared.hint = "goinside2"
				shared.arrowLocation = terminalLocation
			end
			for i in Players() do
				if GetPlayerScreen(i) ~= 0 then
					terminalDone = true
					shared.hint = ""
					Command("pros.eventTutorial", "6")
					break
				end
			end
		end
	end
end


------------------------------------------------------------------------------------------


function client.init()
	arrow = LoadSprite("gfx/arrowdown.png")
end


function client.tick()
	if shared.arrowLocation and not GetBool("game.map.enabled") then
		local t = GetLocationTransform(shared.arrowLocation)
		t.rot = QuatLookAt(t.pos, GetCameraTransform().pos)
		local offset = 1.5 + math.sin(4.0*GetTime())*0.5
		t.pos[2] = t.pos[2] + offset
		DrawSprite(arrow, t, 2, 2, .3, .3, .3, 3, false, true)
		DrawSprite(arrow, t, 2, 2, 1, 1, 1, 1, true, true)
	end

	local curinput = GetString("game.input.curdevice")
	local hintimageInputOffsetX = 164
	if shared.hint == "opendoor" then
		if curinput == "mouse" then
			SetString("hud.hintimage", "ui/hud/tutorial/opendoor_empty_no_text.png")
			SetString("hud.hintimage.input", "ui/hud/tutorial/mouse_rmb.png")
			SetInt("hud.hintimage.offsetx", 212)
			SetInt("hud.hintimage.offsety", 115)
		else
			pushHintIcons {
				image = "ui/hud/tutorial/empty.png",
				padding = 10,
				margin = {top = 20},
				input = {
					GetString("game.input.grab.icon"),
					GetString("game.input.camerax.icon"),
				}
			}
		end
			SetString("hud.hintimage.text", GetTranslatedStringByKey("UI_TEXT_TUTORIAL_OPEN"))
		SetInt("hud.hintimage.text.offsety", 65)
	elseif shared.hint == "openthegate" then
		SetString("hud.hintinfo", GetTranslatedStringByKey("UI_HUD_HINT_OPEN_THE"))
	elseif shared.hint == "walkhome" then
		SetString("hud.hintinfo", GetTranslatedStringByKey("UI_HUD_HINT_WALK_HOME"))
	elseif shared.hint == "hold" then
		SetString("hud.hintimage", "ui/hud/tutorial/empty.png")
		if curinput == "mouse" then
			SetString("hud.hintimage.input", "ui/hud/tutorial/mouse_rmb.png")
			SetInt("hud.hintimage.offsetx", hintimageInputOffsetX)
			SetInt("hud.hintimage.offsety", 120)
		else
			local str = GetString("game.input.grab.icon")
			if str ~= "" then
				SetString("hud.hintimage.input", str)
				SetInt("hud.hintimage.offsetx", hintimageInputOffsetX)
				SetInt("hud.hintimage.offsety", 120)
			end
		end
		SetString("hud.hintimage.text", GetTranslatedStringByKey("UI_TEXT_TUTORIAL_HOLD"))
		SetInt("hud.hintimage.text.offsety", 70)
	elseif shared.hint == "goinside" then
		SetString("hud.hintinfo", GetTranslatedStringByKey("UI_HUD_HINT_GO_INSIDE"))
	elseif shared.hint == "tools" then
		SetString("hud.hintinfo", GetTranslatedStringByKey("UI_HUD_HINT_PICK_UP"))
	elseif shared.hint == "usetool" then
		SetString("hud.hintimage", "ui/hud/tutorial/empty.png")
		if curinput == "mouse" then
			SetString("hud.hintimage.input", "ui/hud/tutorial/mouse_lmb.png")
			SetInt("hud.hintimage.offsetx", hintimageInputOffsetX)
			SetInt("hud.hintimage.offsety", 120)
		else
			local str = GetString("game.input.usetool.icon")
			if str ~= "" then
				SetString("hud.hintimage.input", str)
				SetInt("hud.hintimage.offsetx", hintimageInputOffsetX)
				SetInt("hud.hintimage.offsety", 120)
			end
		end
		SetString("hud.hintimage.text", GetTranslatedStringByKey("UI_TEXT_TUTORIAL_USE"))
		SetInt("hud.hintimage.text.offsety", 70)
	elseif shared.hint == "flashlight" then
		SetString("hud.hintimage", "ui/hud/tutorial/empty.png")
		if curinput == "mouse" then
			SetString("hud.hintimage.input", "ui/hud/tutorial/flashlight_icon.png")
			SetInt("hud.hintimage.offsetx", hintimageInputOffsetX)
			SetInt("hud.hintimage.offsety", 120)
		else
			local str = GetString("game.input.flashlight.icon")
			if str ~= "" then
				SetString("hud.hintimage.input", str)
				SetInt("hud.hintimage.offsetx", hintimageInputOffsetX)
				SetInt("hud.hintimage.offsety", 120)
			end
		end
		SetString("hud.hintimage.text", GetTranslatedStringByKey("UI_TEXT_TUTORIAL_FLASHLIGHT"))
		SetInt("hud.hintimage.text.offsety", 70)
	elseif shared.hint == "replacefuse" then
		SetString("hud.hintinfo", GetTranslatedStringByKey("UI_HUD_HINT_REPLACE_THE"))
	elseif shared.hint == "goinside2" then
		SetString("hud.hintinfo", GetTranslatedStringByKey("UI_HUD_HINT_GO_INSIDE_2"))
	end
end

