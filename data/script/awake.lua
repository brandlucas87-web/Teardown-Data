#version 2

tag = GetStringParam("tag","awake")
everywhere = GetBoolParam("global",false)

function server.init()
	bodies = FindBodies(tag, everywhere)
	shapes = FindShapes(tag, everywhere)
	
	for i=1, #bodies do
		local b = bodies[i]
		if IsBodyDynamic(b) then
			ApplyBodyImpulse(b, GetBodyTransform(b).pos, Vec(0,0,0))
		end
	end
	for i=1, #shapes do
		local b = GetShapeBody(shapes[i])
		if IsBodyDynamic(b) then
			ApplyBodyImpulse(b, GetBodyTransform(b).pos, Vec(0,0,0))
		end
	end
end
