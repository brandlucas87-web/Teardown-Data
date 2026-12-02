#version 2

pRadius = GetFloatParam("radius", 5)

function server.init()
	targets = FindBodies("target", true)
end

function server.tick(dt)
	local hasHeavy = false
	for i=1, #targets do
		if GetTagValue(targets[i], "target") == "heavy" then
			hasHeavy = true
			break
		end
	end

	SetBool("level.hasheavy", hasHeavy, true)
end

function client.init()
	sprite = LoadSprite("gfx/ring.png")
	pos = GetLocationTransform(FindLocation("pos")).pos
end

function client.tick(dt)
	if GetBool("level.hasheavy") and GetString("level.state")=="" then
		local t = Transform(pos, QuatEuler(90, 0, 0))
		DrawSprite(sprite, t, pRadius*2, pRadius*2, 1, 1, 1, 1, true, false)
	end
end
