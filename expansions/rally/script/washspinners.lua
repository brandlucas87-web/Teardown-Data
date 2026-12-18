#version 2
jointcw = nil
jointccw = nil
trigger = nil
function server.init()
    jointcw = FindJoint("cw")
    jointccw = FindJoint("ccw")
    trigger = FindTrigger()
end
function server.tick(dt)
    players = GetAllPlayers()
    local inTrigger = false
    for i = 1, #players do
        if IsPointInTrigger(trigger,GetPlayerTransform(players[i]).pos) then
            inTrigger = true          
        end
    end

    if inTrigger then
        SetJointMotor(jointcw,7)
        SetJointMotor(jointccw,-7)        
    else
        SetJointMotor(jointcw,0)
        SetJointMotor(jointccw,0)  
    end
end
