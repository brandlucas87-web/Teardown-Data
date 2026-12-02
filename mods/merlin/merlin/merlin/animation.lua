#version 2
#include "script/common.lua"


------------------------------------------------------------------------
model = {}
model.animator = 0

------------------------------------------------------------------------
function server.init()
    model.animator = FindAnimator()
end


function server.tick(dt)
    MakeRagdoll(model.animator)
end
