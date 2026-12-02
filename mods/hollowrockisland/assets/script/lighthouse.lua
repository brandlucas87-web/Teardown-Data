#version 2

function server.init()
	hinge = FindJoint("hinge")
end


function server.update(dt)
	SetJointMotor(hinge, 1)
end

