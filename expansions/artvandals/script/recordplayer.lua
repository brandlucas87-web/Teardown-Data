on = false
song = GetStringParam("song","radio/jazz.ogg")

waswet = nil

function init()	
	--Find handle to radio
	radio = FindShape("radio")
	--Find record joint
	record = FindJoint("record")
	
	--Make the radio interactable
	SetShapeEmissiveScale(radio, 0)
	SetTag(radio, "interact", "loc@TURN_ON")
	
	--Load click sound and music from game assets
	clickSound = LoadSound("clickdown.ogg")
	musicLoop = LoadLoop(song)

	if on then
		SetTag(radio, "interact", "loc@TURN_OFF")			
	else
		SetTag(radio, "interact", "loc@TURN_ON")			
	end
end


function tick(dt)
	--If radio is broken it should not be interactable and not function
	if IsShapeBroken(radio) then
		RemoveTag(radio, "interact")
		return
	end

	--Turn on/off radio
	if GetPlayerInteractShape() == radio and InputPressed("interact") then
		PlaySound(clickSound)
		if on then
			on = false
			SetShapeEmissiveScale(radio, 0)
			SetTag(radio, "interact", "loc@TURN_ON")
		else
			on = true
			SetShapeEmissiveScale(radio, 1)
			SetTag(radio, "interact", "loc@TURN_OFF")
		end
	end

	--If radio is on, play music at the world position
	if on then 
		local pos = GetShapeWorldTransform(radio).pos
		local wet, _ = IsPointInWater(pos)
		if wet then
			if waswet then
				SetTag(radio, "interact", "loc@TURN_ON")
				on = false
			end
		else
			PlayLoop(musicLoop, pos)			
			SetJointMotor(record, 0.5)	
		end
		waswet = wet
	end
end


