#version 2
parameterSpeed = GetFloatParam("speed", 1)
jointTag = GetStringParam("jointTag")

function server.init()
	SetJointMotor(FindJoint(jointTag), parameterSpeed)
end