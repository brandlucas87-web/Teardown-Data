#version 2

#include "script/include/player.lua"

speed = nil
bDebug = nil
offset = nil
motor = nil
floortargets = nil
elevatorCab = nil
motorSound = nil
motorStart = nil
motorEnd = nil
buttonClick = nil
floorTarget = nil
oldMotorPos = nil
isRunning = nil
currentlyPressedFloor = nil

function server.init()
	speed = GetFloatParam("speed", 0.5)
	bDebug = GetBoolParam("debug", false)
	offset = GetFloatParam("offset",0)
	motor = FindJoint("motor")
	floortargets = FindLocations("floortarget")

	updateButtonLocalization()

	elevatorCab = FindBody("elevatorcab")
	motorSound = LoadLoop("elevator-loop.ogg")
	motorStart = LoadSound("elevator-start.ogg")
	motorEnd = LoadSound("elevator-stop.ogg")
	buttonClick = LoadSound("clickup.ogg")
	floorTarget = 0
	oldMotorPos = GetJointMovement(motor)
	isRunning = false
	currentlyPressedFloor = 1
end

function updateButtonLocalization()
	buttons = {}

	local buttonShapes = FindShapes("button")
	for i=1,#buttonShapes do
		local index = #buttons+1
		buttons[index] = {}
		buttons[index].shape = buttonShapes[i]
		buttons[index].flor = tonumber(GetTagValue(buttons[index].shape, "button"))
		buttons[index].alive = true
		if HasTag(buttons[index].shape, "callbutton") then
			SetTag(buttons[index].shape, "interact", "loc@CALL_ELEVATOR")
		else
			SetTag(buttons[index].shape, "interact", GetTranslatedStringByKey("FLOOR") .. " " .. buttons[index].flor)
		end
	end

	buttonShapes = FindShapes("panicbutton")
	for i=1,#buttonShapes do
		local index = #buttons+1
		buttons[index] = {}
		buttons[index].shape = buttonShapes[i]
		buttons[index].flor = 0
		buttons[index].alive = true
		SetTag(buttons[index].shape, "interact", "loc@EMERGENCY_STOP")
	end
	
end
function server.tick(dt)
	if GetEventCount("LanguageChanged") > 0 then
		updateButtonLocalization()
	end

	SetJointMotorTarget(motor, floorTarget, speed)
	if bDebug then
		DebugWatch("pos",tostring(GetJointMovement(motor)))
	end
	
	for i=1,#buttons do
		local button = buttons[i]
		if button.alive then
			local shape = button.shape
			local f = button.flor

			if f == currentlyPressedFloor then
				if isRunning then
					SetShapeEmissiveScale(shape, 1.0)
				else
					SetShapeEmissiveScale(shape, 0.4)
				end
			else
				SetShapeEmissiveScale(shape, 0.0)
			end
			
			for p in Players() do
				if GetPlayerInteractShape(p) == shape then
					local b = GetShapeBody(shape)
					if IsBodyJointedToStatic(b) then
						if InputPressed("interact", p) then
							if f == 0 then
								if isRunning then
									floorTarget = GetJointMovement(motor)
									PlaySound(motorEnd,GetBodyTransform(elevatorCab).pos)
									isRunning = false
								end
								currentlyPressedFloor = 0
							else
								local locationTarget = GetLocationTransform(floortargets[f])
								local localTransform = TransformToLocalTransform(GetLocationTransform(floortargets[1]), locationTarget)
								if isRunning and f ~= currentlyPressedFloor then
									PlaySound(motorStart,GetBodyTransform(elevatorCab).pos)
								end
								if f > 1 then
									floorTarget = localTransform.pos[2] - offset
								else
									floorTarget = localTransform.pos[2]
								end
								currentlyPressedFloor = f
							end
							SetBodyActive(elevatorCab, true)
							PlaySound(buttonClick,GetShapeWorldTransform(shape).pos)
						end
					else
						RemoveTag(shape, "interact")
						SetShapeEmissiveScale(shape, 0.0)
						button.alive = false
					end
				end
			end			
		end
	end
	if bDebug then
		DebugWatch("cpf",currentlyPressedFloor)
	end
end

function server.update(dt)
	if math.abs(GetJointMovement(motor) - oldMotorPos) > 0.01 then
		PlayLoop(motorSound,GetBodyTransform(elevatorCab).pos)
		if not isRunning then
			PlaySound(motorStart,GetBodyTransform(elevatorCab).pos)
		end
		isRunning = true
	else
		if isRunning then
			PlaySound(motorEnd,GetBodyTransform(elevatorCab).pos)
			isRunning = false
		end
	end
	oldMotorPos = GetJointMovement(motor)
end