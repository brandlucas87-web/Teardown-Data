#version 2

function server.init()
	local bodies = FindBodies("delete")
	for i=1,#bodies do
		Delete(bodies[i])
	end
end