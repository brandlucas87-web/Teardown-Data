#include "script/common.lua"

function Locomotion_params()
    local locomotion_params = {}

    --Default settings for generic_guy
    locomotion_params.animSpeed = 1.0
    locomotion_params.charHeight = 1.95

    return locomotion_params
end

--Animation names that must be present
--[[
"crouch_bwd"
"crouch_bwd_l"
"crouch_bwd_r"
"crouch_fwd"
"crouch_fwd_l"
"crouch_fwd_r"
"crouch_idle"
"crouch_l"
"crouch_r"
"crouch_turn_l"
"crouch_turn_r"
"emote_1"
"idle_1"
"idle_2"
"idle_3"
"idle_4"
"idle_5"
"idle_6"
"idle_menu"
"ik_pose_a"
"ik_pose_drive"
"ik_pose_horse"
"ik_pose_y"
"jump_end"
"jump_land"
"jump_loop"
"jump_start"
"run_bwd"
"run_bwd_l"
"run_bwd_r"
"run_fwd"
"run_fwd_l"
"run_fwd_r"
"run_l"
"run_r"
"swim"
"turn_l"
"turn_r"
--]]


function smootherstep(x)
    return x * x * x * (x * (x * 6 - 15) + 10)
end

function Locomotion(animator, index)
    return {
        index = index,
        animator = animator,
        animState = {},
        params = Locomotion_params(),
    }
end

function locomotion_init(locomotion)

    local animator = locomotion.animator
    local locomotion_params = locomotion.params
    local animState = locomotion.animState

    local ANIM_SPEED = locomotion_params.animSpeed

	SetAnimationClipSpeed(animator, "run_fwd", ANIM_SPEED * 2)
	SetAnimationClipSpeed(animator, "run_bwd", ANIM_SPEED * 3)
	SetAnimationClipSpeed(animator, "run_l", ANIM_SPEED * 2.5)
	SetAnimationClipSpeed(animator, "run_r", ANIM_SPEED * 2.5)
	SetAnimationClipSpeed(animator, "run_fwd_l", ANIM_SPEED * 2)
	SetAnimationClipSpeed(animator, "run_fwd_r", ANIM_SPEED * 2)
	SetAnimationClipSpeed(animator, "run_bwd_l", ANIM_SPEED * 3)
	SetAnimationClipSpeed(animator, "run_bwd_r", ANIM_SPEED * 3)
	SetAnimationClipSpeed(animator, "turn_l", ANIM_SPEED * 3)
	SetAnimationClipSpeed(animator, "turn_r", ANIM_SPEED * 3)

	SetAnimationClipSpeed(animator, "crouch_bwd", ANIM_SPEED * 2)
	SetAnimationClipSpeed(animator, "crouch_fwd", ANIM_SPEED * 2)
	SetAnimationClipSpeed(animator, "crouch_l", ANIM_SPEED * 2)
	SetAnimationClipSpeed(animator, "crouch_fwd_l", ANIM_SPEED * 2)
	SetAnimationClipSpeed(animator, "crouch_bwd_l", ANIM_SPEED * 2)
	SetAnimationClipSpeed(animator, "crouch_r", ANIM_SPEED * 2)
	SetAnimationClipSpeed(animator, "crouch_fwd_r", ANIM_SPEED * 2)
	SetAnimationClipSpeed(animator, "crouch_bwd_r", ANIM_SPEED * 2)
	SetAnimationClipSpeed(animator, "crouch_turn_l", ANIM_SPEED * 5)
	SetAnimationClipSpeed(animator, "crouch_turn_r", ANIM_SPEED * 5)

    SetAnimationClipFade(animator, "jump_start", 0.0, 0.0)
    SetAnimationClipFade(animator, "jump_end", 0.0, 0.0)
    SetAnimationClipFade(animator, "jump_land", 0.05, 0.15)

    --Randomize idle start over a 10s interval
    SetAnimationClipLoopPosition(animator, "idle_1", math.random(0,1000) * 0.01)      --[0, 10] secs
    SetAnimationClipLoopPosition(animator, "idle_2", math.random(0,1000) * 0.01)      --[0, 10] secs
    SetAnimationClipLoopPosition(animator, "idle_3", math.random(0,1000) * 0.01)      --[0, 10] secs
    SetAnimationClipLoopPosition(animator, "idle_4", math.random(0,1000) * 0.01)      --[0, 10] secs
    SetAnimationClipLoopPosition(animator, "idle_5", math.random(0,1000) * 0.01)      --[0, 10] secs
    SetAnimationClipLoopPosition(animator, "crouch_idle", math.random(0,1000) * 0.01) --[0, 10] secs

	animState.crouchWeight = 0.0
	animState.motionWeight = 0.0
	animState.motionAngle = 0.0

	animState.reversing = 0
	animState.gearDir = 1
	animState.gearShift = 0
	animState.alive = true
	animState.insideVel = Vec(0,0,0)
	animState.insideVehicleVel = Vec(0,0,0)
	animState.insideOffset = Vec(0,0,0)
	animState.isStanding = false

	animState.lastFwd = Vec(0,0,0)
	animState.lastVel = Vec(0,0,0)
	animState.lastPos = Vec(0,0,0)
	animState.rotSpeed = 0.0

    animState.hInstJump = 0
    animState.hInstJumpEnd = 0
    animState.hInstJumpLand = 0

    animState.jumpWeightJumping = 0.0
    animState.jumpWeightFalling = 0.0
    animState.jumpWeightEnding  = 0.0
    animState.jumpEndingPos  = 0.0
    animState.jumpWeightLanding = 0.0

    animState.jumpEndingDuration = GetAnimationClipDuration(animator, "jump_end")

    animState.prevGroundContact = true
    animState.groundContactWeight = 1.0
    animState.waterWeight = 0.0
    animState.spineUpWeight = 0.0

    animState.leftHandWeight = 0.0
    animState.lastLeftHandIK = Transform()
    animState.rightHandWeight = 0.0
    animState.lastRightHandIK = Transform()

    animState.horse_reversing = 0
    animState.horse_bend = 0
end

function locomotion_calcAnimatorTransform(locomotion, dt)
    local rigid   = GetPlayerRig(locomotion.index)
	local vehicle = GetPlayerVehicle(locomotion.index)
	local world   = GetPlayerTransform(locomotion.index)
	local state = locomotion.animState

	if vehicle ~= 0 then
        local seat_t = GetVehicleLocationWorldTransform(vehicle, "player_seat")
        local stand_t = GetVehicleLocationWorldTransform(vehicle, "player_stand")
		local vt = GetVehicleTransform(vehicle)
        local isStanding = false

        if rigid ~= 0 then
            seat_t = GetRigLocationWorldTransform(rigid, "seat")
            if seat_t == 0 then
                seat_t = GetRigLocationWorldTransform(rigid, "player_seat")
            end
            stand_t = GetRigLocationWorldTransform(rigid, "stand")
            if stand_t == 0 then
                stand_t = GetRigLocationWorldTransform(rigid, "player_stand")
            end
        end
        if stand_t ~= nil then
            world = stand_t
            isStanding = true
        elseif seat_t ~= nil then
            world = seat_t
            isStanding = false
        else
            local _, dsp = GetVehicleDriverPos(vehicle)
            isStanding = HasTag(vehicle, "player_standing")
            world.pos = TransformToParentPoint(vt, dsp)
	        world.rot = vt.rot
        end

        if not isStanding then
            local pelvis_offset = GetBoneBindPoseTransform(locomotion.animator, "pelvis");
            world.pos = VecSub(world.pos, TransformToParentVec(world, pelvis_offset.pos))
        end
        state.isStanding = isStanding

		local vup = QuatRotateVec(world.rot, Vec(0,1,0))
		local t = vup[2];

		--Follow the rotation of the vehicle, but stay somewhat upright for small rotations
        local rotOffset = Vec(0, 0.8, 0)
		if t > 0.0 and not isStanding then
			world.pos = VecAdd(world.pos, QuatRotateVec(world.rot, rotOffset))
            local dr = QuatDeltaVectors(vup, rotOffset)
			world.rot = QuatSlerp(world.rot, QuatRotateQuat(dr, world.rot), t*t)
			world.pos = VecSub(world.pos, QuatRotateVec(world.rot, rotOffset))
		end

		--Bounce around a little in the seat
		local vv = GetBodyVelocityAtPos(GetVehicleBody(vehicle), TransformToParentPoint(world, rotOffset))
		state.insideVel = VecAdd(state.insideVel, VecScale(VecSub(state.insideVehicleVel, vv), 0.5))
		state.insideVel = VecSub(state.insideVel, VecScale(state.insideOffset, 4.0))
		state.insideVel = VecScale(state.insideVel, 0.93)
		state.insideVehicleVel = vv;
		state.insideOffset = VecAdd(state.insideOffset, VecScale(state.insideVel, dt))
		local maxOffset = 0.1
		local l = VecLength(state.insideOffset)
		if l > maxOffset then
			state.insideOffset = VecScale(state.insideOffset, maxOffset / l)
		end
		world.pos = VecAdd(world.pos, state.insideOffset)
	elseif rigid ~= 0 then
        state.isStanding = true
        local seat_t = GetRigLocationWorldTransform(rigid, "seat")
        if seat_t == nil then
            seat_t = GetRigLocationWorldTransform(rigid, "player_seat")
        end

        if seat_t ~= nil then
            world = seat_t
            local pelvis_offset = GetBoneBindPoseTransform(locomotion.animator, "pelvis").pos;
            pelvis_offset = VecScale(pelvis_offset, 0.9)
            world.pos = VecSub(world.pos, TransformToParentVec(world, pelvis_offset))
            state.isStanding = false
        end

		local vy = QuatRotateVec(world.rot, Vec(0,1,0))
		local t = vy[2];
		if t > 0.0 then
            if GetTagValue(rigid, "type") == "horse" then
                --limit the roll angle
                local v0 = TransformToLocalVec(world, Vec(0,1,0))
                v0[1] = clamp(v0[1], -0.1, 0.1)
                v0 = VecNormalize(v0)
                v0 = QuatRotateVec(world.rot, v0)

                t = 2 --counterrotate(extrapolation)
                local rotOffset = Vec(0, 0.8, 0)
			    world.pos = VecAdd(world.pos, QuatRotateVec(world.rot, rotOffset))
                local dr = QuatDeltaNormals(vy, v0)
			    world.rot = QuatSlerp(world.rot, QuatRotateQuat(dr, world.rot), t)
			    world.pos = VecSub(world.pos, QuatRotateVec(world.rot, rotOffset))
            else
                local rotOffset = Vec(0, 0.8, 0)
			    world.pos = VecAdd(world.pos, QuatRotateVec(world.rot, rotOffset))
                local dr = QuatDeltaVectors(vy, rotOffset)
			    world.rot = QuatSlerp(world.rot, QuatRotateQuat(dr, world.rot), t)
			    world.pos = VecSub(world.pos, QuatRotateVec(world.rot, rotOffset))
            end
		end
	else
		state.insideVel = Vec(0, 0, 0)
		state.insideVehicleVel = Vec(0, 0, 0)
		state.insideOffset = Vec(0, 0.1, 0)
	end
	-- Player model needs 180 rotation offset
	local at = Transform(Vec(0,0,0), QuatEuler(0, 180, 0))
	return TransformToParentTransform(world, at)
end

function locomotion_crouch(locomotion, dt, at)
	local state = locomotion.animState
    local locomotion_params = locomotion.params

    local crouchTarget = 0.0
	QueryRequire("physical")
    QueryRejectBody(GetPlayerGrabBody(locomotion.index))
	QueryCollisionMask(GetPlayerParam("CollisionMask", locomotion.index))
    local R = 0.1
    local MIN_H = 0.85
    local up = GetPlayerUp(locomotion.index)
	local hit, hit_dist = QueryRaycast(VecAdd(at.pos, VecScale(up, MIN_H)), up, locomotion_params.charHeight - MIN_H - R, R)
	if hit then
        local d = locomotion_params.charHeight - (hit_dist + MIN_H)
        crouchTarget = clamp(d / (1.7 - MIN_H), 0.0, 1.0)
	end
    state.crouchWeight = math.max(GetPlayerCrouch(locomotion.index), crouchTarget)

    --Prevent head moving into walls when crouching
    local pp0 = VecCopy(at.pos)
    pp0 = VecAdd(pp0, VecScale(GetPlayerUp(locomotion.index), locomotion_params.charHeight - state.crouchWeight * (1.7 - MIN_H)))
    local zdist = 0.5
    local zvec = TransformToParentVec(at, VecNormalize(Vec(-0.5, 0, 1)))

    QueryRequire("physical")
	QueryCollisionMask(GetPlayerParam("CollisionMask", locomotion.index))
    local hit_normal
    hit, hit_dist, hit_normal = QueryRaycast(pp0, zvec, zdist, 0.1)
    local ww = 0.0
    if hit then
        ww = clamp(math.abs(VecDot(zvec, hit_normal)) * (1.0 - hit_dist / zdist) * 2, 0.0, 1.0)
    end
    state.spineUpWeight = state.spineUpWeight + clamp(ww - state.spineUpWeight, -4.0 * dt, 4.0 * dt)
end

function locomotion_movement(locomotion, dt, vel, localVel, pos, groundContact, inwater)
	local state = locomotion.animState
    local animator = locomotion.animator
    local locomotion_params = locomotion.params

	--Move feet when rotating
    local rotabs = math.abs(state.rotSpeed)
    local w = clamp(rotabs * 0.5, 0.0, 1.0)
    if w > 0.0 then
        BeginAnimationGroup(animator, state.groundContactWeight * (1.0 - state.waterWeight))
		if state.rotSpeed > 0 then
	        PlayAnimationLoop(animator, "turn_r", (1.0 - state.crouchWeight) * w)
	        PlayAnimationLoop(animator, "crouch_turn_r", state.crouchWeight * w)

            SetAnimationClipLoopPosition(animator, "turn_l", 0)
            SetAnimationClipLoopPosition(animator, "crouch_turn_l", 0)
		else
	        PlayAnimationLoop(animator, "turn_l", (1.0 - state.crouchWeight) * w)
	        PlayAnimationLoop(animator, "crouch_turn_l", state.crouchWeight * w)

            SetAnimationClipLoopPosition(animator, "turn_r", 0)
            SetAnimationClipLoopPosition(animator, "crouch_turn_r", 0)
		end
        EndAnimationGroup(animator)
	end

	--Update motion angle (0-1)
	if VecLength(localVel) > 0.1 then
		local dir = VecNormalize(localVel)
		state.motionAngle = 0.5 * math.atan2(-dir[3], dir[1]) / math.pi
		if state.motionAngle < -0.001 then
			state.motionAngle = state.motionAngle + 1
		end
        state.motionAngle = clamp(state.motionAngle, 0.0, 0.99999)
	end

	--Mix motion in eight direction
    local max_speed = 7 - 4 * state.crouchWeight
	local fwd = -localVel[3]
	local side = localVel[1]
	local targetWeight = math.sqrt(fwd*fwd + side*side) / max_speed
	state.motionWeight = state.motionWeight + clamp(targetWeight - state.motionWeight, -dt*5, dt*5)

	local index = math.floor(state.motionAngle * 8)
	local interp = state.motionAngle * 8 - index
	local slots = {}
	for i=1, 8 do slots[i] = 0.0 end
	slots[index + 1] = (1.0 - interp)
	slots[((index + 1) % 8) + 1] = interp

    --Max 1.4 when bluetide
    w = clamp(state.motionWeight * (1.0 - state.crouchWeight), 0.0, 1.4)
    if w > 0.0 then
        local sf = (1.0 - state.waterWeight * 0.4)
        SetAnimationClipSpeed(animator, "run_fwd",   locomotion_params.animSpeed * 2 * sf)
        SetAnimationClipSpeed(animator, "run_bwd",   locomotion_params.animSpeed * 3 * sf)
        SetAnimationClipSpeed(animator, "run_l",     locomotion_params.animSpeed * 2.5 * sf)
        SetAnimationClipSpeed(animator, "run_r",     locomotion_params.animSpeed * 2.5 * sf)
        SetAnimationClipSpeed(animator, "run_fwd_l", locomotion_params.animSpeed * 2 * sf)
        SetAnimationClipSpeed(animator, "run_fwd_r", locomotion_params.animSpeed * 2 * sf)
        SetAnimationClipSpeed(animator, "run_bwd_l", locomotion_params.animSpeed * 3 * sf)
        SetAnimationClipSpeed(animator, "run_bwd_r", locomotion_params.animSpeed * 3 * sf)

        if state.waterWeight < 0.0001 then
            w = w * state.groundContactWeight
        end
        if w > 0.0 then
		    BeginAnimationGroup(animator, w)
			    if slots[1] > 0 then PlayAnimationLoop(animator, "run_r", slots[1]) end
			    if slots[2] > 0 then PlayAnimationLoop(animator, "run_fwd_r", slots[2]) end
			    if slots[3] > 0 then PlayAnimationLoop(animator, "run_fwd", slots[3]) end
			    if slots[4] > 0 then PlayAnimationLoop(animator, "run_fwd_l", slots[4]) end
			    if slots[5] > 0 then PlayAnimationLoop(animator, "run_l", slots[5]) end
			    if slots[6] > 0 then PlayAnimationLoop(animator, "run_bwd_l", slots[6]) end
			    if slots[7] > 0 then PlayAnimationLoop(animator, "run_bwd", slots[7]) end
			    if slots[8] > 0 then PlayAnimationLoop(animator, "run_bwd_r", slots[8]) end
		    EndAnimationGroup(animator)
        end
    end

    w = clamp(state.motionWeight * state.crouchWeight * (1.0 - state.waterWeight) * state.groundContactWeight, 0.0, 1.0)
	if w > 0 then
		BeginAnimationGroup(animator, w)
			if slots[1] > 0 then PlayAnimationLoop(animator, "crouch_r", slots[1]) end
			if slots[2] > 0 then PlayAnimationLoop(animator, "crouch_fwd_r", slots[2]) end
			if slots[3] > 0 then PlayAnimationLoop(animator, "crouch_fwd", slots[3]) end
			if slots[4] > 0 then PlayAnimationLoop(animator, "crouch_fwd_l", slots[4]) end
			if slots[5] > 0 then PlayAnimationLoop(animator, "crouch_l", slots[5]) end
			if slots[6] > 0 then PlayAnimationLoop(animator, "crouch_bwd_l", slots[6]) end
			if slots[7] > 0 then PlayAnimationLoop(animator, "crouch_bwd", slots[7]) end
			if slots[8] > 0 then PlayAnimationLoop(animator, "crouch_bwd_r", slots[8]) end
		EndAnimationGroup(animator)
	end

    --Jumping and falling
    local jumpPressed = IsPlayerJumping(locomotion.index)

    local hit_dist = 9999
	QueryRequire("physical")
    QueryCollisionMask(GetPlayerParam("CollisionMask", locomotion.index))
    local up = GetPlayerUp(locomotion.index)
    local hit, d = QueryRaycast(VecAdd(pos, up), VecScale(up, -1.0), 100.0)
    if hit then
        hit_dist = math.max(d - 1, 0.0)
    end
    if inwater then hit_dist = 0 end

    if groundContact then
        state.jumpWeightFalling = math.max(0.0, state.jumpWeightFalling - dt * 8)
        if not state.prevGroundContact and vel[2] < 0.0 then
	        state.hInstJumpLand = PlayAnimation(animator, "jump_land")
            state.jumpWeightLanding = clamp(math.abs(vel[2]) * 0.1, 0.0, 1.0)
        end
    else
        local f = 1.0
        if state.hInstJump ~= 0 then
            f = 3.0
        end
        state.jumpWeightFalling = math.min(1.0, state.jumpWeightFalling + dt * f)
        state.jumpWeightLanding = math.max(0.0, state.jumpWeightLanding - dt * 1.0)
    end

    if inwater then
        state.jumpWeightFalling = math.max(0.0, state.jumpWeightFalling - dt * 2)
        state.jumpWeightEnding  = math.max(0.0, state.jumpWeightEnding - dt * 2)
        state.jumpWeightLanding = math.max(0.0, state.jumpWeightLanding - dt * 2)
    end

    if jumpPressed then
        --jump_start uses 13 frames(30fps) and jump_loop 6 frames.
        --So to sync these, start the loop at frame 47(60-13)
        SetAnimationClipLoopPosition(animator, "jump_loop", 47.0/30.0)
	    state.hInstJump = PlayAnimation(animator, "jump_start")
    end

    PlayAnimationLoop(animator, "jump_loop", state.jumpWeightFalling)

    --s=vt+at^2/2
    local playerUp = GetPlayerUp(locomotion.index)
    local localUpSpeed = VecDot(vel, playerUp)
    local fallToLandDist = -localUpSpeed * state.jumpEndingDuration + 5 * state.jumpEndingDuration * state.jumpEndingDuration
    local wpos = 0.0
    if localUpSpeed < 0.0 then
        wpos = clamp(1.0 - hit_dist / fallToLandDist, 0.0, 1.0)
    elseif hit_dist == 0.0 then
        wpos = 1.0
    end
    state.jumpEndingPos = state.jumpEndingPos + clamp(wpos - state.jumpEndingPos, -8 * dt, 8 * dt)

    local endw = 0.0
    if hit_dist <= fallToLandDist and state.jumpWeightFalling > 0.0 then
        endw = 1.0
    end
    state.jumpWeightEnding = state.jumpWeightEnding + clamp(endw - state.jumpWeightEnding, -8 * dt, 8 * dt)
    if state.jumpWeightEnding > 0.0 then
        PlayAnimationFrame(animator, "jump_end", state.jumpEndingDuration * state.jumpEndingPos, state.jumpWeightEnding)
    end

    state.hInstJumpLand = PlayAnimationInstance(animator, state.hInstJumpLand, state.jumpWeightLanding)
    state.hInstJump = PlayAnimationInstance(animator, state.hInstJump, state.jumpWeightFalling)

    state.prevGroundContact = groundContact
end

function locomotion_vehicle_ik(locomotion, at, dt, vehicle)
	local state = locomotion.animState
    local animator = locomotion.animator

    --Rig
    local rigid = GetPlayerRig(locomotion.index)
    local isdriver = rigid == 0 or HasTag(rigid, "driver")

    --Vehicle tags
    local usegears = not HasTag(vehicle, "player_nogears")
    local usewheel = not HasTag(vehicle, "player_nosteeringwheel")

    if rigid ~= 0 and HasTag(rigid, "nogears") then
        usegears = false
    end
    if rigid ~= 0 and HasTag(rigid, "nosteeringwheel") then
        usewheel = false
    end

    if not isdriver then
        usewheel = false
    end

    --Steering angle
	local angle = GetVehicleSteering(vehicle)

	if GetVehicleDrive(vehicle) < -0.5 then
		state.reversing = math.min(state.reversing + dt * 2, 1.0)
	elseif GetVehicleDrive(vehicle) > 0.5 then
		state.reversing = math.max(state.reversing - dt * 2, 0.0)
	end
	local rev = state.reversing

    --Head
    local head_tm = GetRigLocationWorldTransform(rigid, "ik_head")
    if head_tm ~= nil then
        local adj = GetAnimatorAdjustTransformIK(animator, "ik_head")
        if adj ~= nil then
	        head_tm = TransformToParentTransform(head_tm, adj)
        end
	    SetAnimatorTransformIK(animator, "stomach", "head", head_tm)
    elseif not state.isStanding then
		--Tilt back when sitting
		RotateBone(animator, "stomach", QuatEuler(0, 0, -10))
		RotateBone(animator, "chest", QuatEuler(0, 0, 10))
    end

	--Look at steering direction
    if isdriver then
	    RotateBone(animator, "head", QuatEuler(40 * angle * (1-rev), 0, 0))

	    if rev > 0 then
		    RotateBone(animator, "stomach", QuatEuler(rev * 20, 0, 0))
		    RotateBone(animator, "chest", QuatEuler(rev * 30, 0, 0))
		    RotateBone(animator, "head", QuatEuler(rev * 60, 0, 0))
	    end
    end

	if GetVehicleDrive(vehicle) < 0 and state.gearDir > 0 then
		state.gearDir = -1
		state.gearShift = 0
	elseif GetVehicleDrive(vehicle) > 0 and state.gearDir < 0 then
		state.gearDir = 1
		state.gearShift = 0
	end

    --Gearshift
    local gear_t = 0
	if state.gearShift < 1 then
		if state.gearShift < 0.33 then
			gear_t = state.gearShift / 0.33
		else
			gear_t = 1.0 - (state.gearShift-0.25)/(1-0.33)
		end
		state.gearShift = math.max(state.gearShift + 2.0*dt, 0)
	end

    --Hands
    local hand_l_tm = GetRigLocationWorldTransform(rigid, "ik_hand_l")
    local hand_r_tm = GetRigLocationWorldTransform(rigid, "ik_hand_r")
    if (hand_l_tm ~= nil or hand_r_tm ~= nil) then
        local tm = Transform()

        --Steeringwheel
        local steering_tm = nil
        if isdriver then
            if rigid ~= 0 then
                steering_tm = GetRigLocationWorldTransform(rigid, "steeringwheel")
            end
            if steering_tm == nil then
                steering_tm = GetVehicleLocationWorldTransform(vehicle, "player_steeringwheel")
            end
        end
        if steering_tm ~= nil then
            if hand_l_tm ~= nil then
                hand_l_tm = TransformToLocalTransform(steering_tm, hand_l_tm)
            end
            if hand_r_tm ~= nil then
                hand_r_tm = TransformToLocalTransform(steering_tm, hand_r_tm)
            end
            steering_tm = TransformToParentTransform(steering_tm, Transform(Vec(0,0,0), QuatEuler(0, 0, -angle * 180)))
            tm = steering_tm
        end

        if hand_l_tm ~= nil then
            local adj = GetAnimatorAdjustTransformIK(animator, "ik_hand_l")
            if adj ~= nil then
                hand_l_tm = TransformToParentTransform(hand_l_tm, adj)
            end
		    hand_l_tm = TransformToParentTransform(tm, hand_l_tm)
		    SetAnimatorTransformIK(animator, "shoulder_l", "hand_l", hand_l_tm, 1.0, 0.9)
        end

        if hand_r_tm ~= nil then
            local adj = GetAnimatorAdjustTransformIK(animator, "ik_hand_r")
            if adj ~= nil then
                hand_r_tm = TransformToParentTransform(hand_r_tm, adj)
            end
		    hand_r_tm = TransformToParentTransform(tm, hand_r_tm)
	        SetAnimatorTransformIK(animator, "shoulder_r", "hand_r", hand_r_tm, 1.0, 0.9)
		end
    elseif usewheel then
		local ang = -angle * math.pi
        local dp = Vec(0.0, 1.5, 0.6)
 		local r = VecAdd(dp, Vec(math.cos(ang+math.pi)*0.2, -0.3+math.sin(ang+math.pi)*0.2, -0.25))
		local l = VecAdd(dp, Vec(math.cos(ang)*0.2, -0.3+math.sin(ang)*0.2, -0.3))
		l = TransformToParentPoint(at, l)
		r = TransformToParentPoint(at, r)

        local rot = QuatRotateQuat(at.rot, QuatEuler(90, -90, 0))
        rot = QuatRotateQuat(rot, QuatEuler(-angle * 180, 0, 0))
		SetAnimatorTransformIK(animator, "shoulder_l", "hand_l", Transform(l, rot))

	    rot = QuatRotateQuat(at.rot, QuatEuler(-90, -90, 0))
		rot = QuatRotateQuat(rot, QuatEuler(-angle * 180, 0, 0))
	    SetAnimatorTransformIK(animator, "shoulder_r", "hand_r", Transform(r, rot))
    end

    --Gearshifting
	if isdriver and usegears and gear_t > 0.0 then
        local hand_pos = Vec(-0.4, 1.0, 0.3)
	    hand_pos = TransformToParentPoint(at, hand_pos)
        if not state.isStanding then
            hand_pos[2] = hand_pos[2] - 0.3
        end
	    SetAnimatorPositionIK(animator, "shoulder_r", "hand_r", hand_pos, gear_t)
	end

    --Feet and legs
    local upperLegAngle = 90
    local lowerLegAngle = -40

    local foot_l_tm = GetRigLocationWorldTransform(rigid, "ik_foot_l")
    if foot_l_tm ~= nil then
        local adj = GetAnimatorAdjustTransformIK(animator, "ik_foot_l")
        if adj ~= nil then
	        foot_l_tm = TransformToParentTransform(foot_l_tm, adj)
        end
	    SetAnimatorTransformIK(animator, "leg_upper_l", "foot_l", foot_l_tm, 1.0, 0.9)
    elseif not state.isStanding then
		RotateBone(animator, "leg_upper_l", QuatEuler(0, 0, upperLegAngle))
		RotateBone(animator, "leg_lower_l", QuatEuler(0, 0, lowerLegAngle))
    end

    local foot_r_tm = GetRigLocationWorldTransform(rigid, "ik_foot_r")
    if foot_r_tm ~= nil then
        local adj = GetAnimatorAdjustTransformIK(animator, "ik_foot_r")
        if adj ~= nil then
	        foot_r_tm = TransformToParentTransform(foot_r_tm, adj)
        end
	    SetAnimatorTransformIK(animator, "leg_upper_r", "foot_r", foot_r_tm, 1.0, 0.9)
    elseif not state.isStanding then
		RotateBone(animator, "leg_upper_r", QuatEuler(0, 0, upperLegAngle))
		RotateBone(animator, "leg_lower_r", QuatEuler(0, 0, lowerLegAngle))
    end
end

function locomotion_rig_ik(locomotion, dt, rig, locvel)
	local state = locomotion.animState
    local animator = locomotion.animator
    local rigid = GetPlayerRig(locomotion.index)

    --Pose
    local ik_hint = GetTagValue(rigid, "ik_hint")
    if ik_hint ~= "" then
        if ik_hint == "horse" then
            ik_hint = "ik_pose_horse"
        elseif ik_hint == "drive" then
            ik_hint = "ik_pose_drive"
        else
            ik_hint = ""
        end
    end
    if ik_hint ~= "" then
        PlayAnimationFrame(animator, ik_hint, 0.0, 1.0)
    end

    --Horse
    local is_horse = GetTagValue(rigid, "type") == "horse"
	if is_horse then
	    if locvel[3] < -0.5 then
		    state.horse_reversing = math.min(state.horse_reversing + dt * 2, 1.0)
	    else
		    state.horse_reversing = math.max(state.horse_reversing - dt * 2, 0.0)
	    end
	    local rev = state.horse_reversing
		RotateBone(animator, "stomach", QuatEuler(rev * 20, 0, 0))
		RotateBone(animator, "chest", QuatEuler(rev * 30, 0, 0))
		RotateBone(animator, "head", QuatEuler(rev * 60, 0, 0))

	    if locvel[3] > 0.5 then
		    state.horse_bend = math.min(state.horse_bend + dt * 4, locvel[3] / 8.0)
	    else
		    state.horse_bend = math.max(state.horse_bend - dt * 4, 0.0)
	    end
	    if state.horse_bend > 0.0 then
		    RotateBone(animator, "stomach", QuatEuler(0, 0, state.horse_bend*15))
        end
	end

    local tm = GetRigLocationWorldTransform(rigid, "ik_hand_l")
    if tm ~= nil then
        local adj = GetAnimatorAdjustTransformIK(animator, "ik_hand_l")
        if adj ~= nil then
            tm = TransformToParentTransform(tm, adj)
        end
		SetAnimatorTransformIK(animator, "shoulder_l", "hand_l", tm, 1.0, 0.9)
    end

    tm = GetRigLocationWorldTransform(rigid, "ik_hand_r")
    if tm ~= nil then
        local adj = GetAnimatorAdjustTransformIK(animator, "ik_hand_r")
        if adj ~= nil then
            tm = TransformToParentTransform(tm, adj)
        end
		SetAnimatorTransformIK(animator, "shoulder_r", "hand_r", tm, 1.0, 0.9)
    end

    tm = GetRigLocationWorldTransform(rigid, "ik_foot_l")
    if tm ~= nil then
        local adj = GetAnimatorAdjustTransformIK(animator, "ik_foot_l")
        if adj ~= nil then
            tm = TransformToParentTransform(tm, adj)
        end
		SetAnimatorTransformIK(animator, "leg_upper_l", "foot_l", tm, 1.0, 0.9)
    end

    tm = GetRigLocationWorldTransform(rigid, "ik_foot_r")
    if tm ~= nil then
        local adj = GetAnimatorAdjustTransformIK(animator, "ik_foot_r")
        if adj ~= nil then
            tm = TransformToParentTransform(tm, adj)
        end
		SetAnimatorTransformIK(animator, "leg_upper_r", "foot_r", tm, 1.0, 0.9)
    end

    tm = GetRigLocationWorldTransform(rigid, "ik_head")
    if tm ~= nil then
        local adj = GetAnimatorAdjustTransformIK(animator, "ik_head")
        if adj ~= nil then
            tm = TransformToParentTransform(tm, adj)
        end
		SetAnimatorTransformIK(animator, "stomach", "head", tm, 1.0, 0.9)
    end
end

function locomotion_ik(locomotion, dt, at)
	local state = locomotion.animState
    local animator = locomotion.animator

	--Look up/down
	local tWithPitch = GetPlayerTransformWithPitch(locomotion.index)
    local dotWithUp = VecDot(TransformToParentVec(tWithPitch, Vec(0, 0, -1)), GetPlayerUp(locomotion.index))
	local angle = math.asin(dotWithUp)
    angle = angle * 180 / math.pi
	local rot0 = QuatEuler(0, 0, -0.6 * angle)
	local rot1 = QuatEuler(0, 0, -0.6 * angle)
	local rot2 = QuatEuler(0, 0, -0.3 * angle)

    local w_pitch = 0.5 * clamp(math.abs(angle) / 90, 0.0, 1.0)
	BeginAnimationGroup(animator, (0.5 + 0.5 * (1.0 - state.crouchWeight)) * w_pitch)
		SetBoneRotation(animator, "stomach", rot0)
		SetBoneRotation(animator, "chest", rot1)
		SetBoneRotation(animator, "head", rot2)
	EndAnimationGroup(animator)

	local grabBody = GetPlayerGrabBody(locomotion.index)
	if grabBody ~= 0 then
		--Reach for the grabber body
		local point = GetPlayerGrabPoint(locomotion.index)

        local pos_l = GetBoneWorldTransform(animator, "shoulder_l").pos
        local len_l = GetBoneChainLength(animator, "shoulder_l", "hand_l")
        local vec_l = VecSub(point, pos_l)
		SetAnimatorPositionIK(animator, "shoulder_l", "hand_l", VecAdd(pos_l, VecScale(VecNormalize(vec_l), math.min(0.8 * len_l, VecLength(vec_l)))), 0.9)

        local pos_r = GetBoneWorldTransform(animator, "shoulder_r").pos
        local len_r = GetBoneChainLength(animator, "shoulder_r", "hand_r")
        local vec_r = VecSub(point, pos_r)
		SetAnimatorPositionIK(animator, "shoulder_r", "hand_r", VecAdd(pos_r, VecScale(VecNormalize(vec_r), math.min(0.8 * len_r, VecLength(vec_r)))), 0.9)
	else
        local toolbody = GetToolBody(locomotion.index)
		if toolbody ~= 0 then
			local rt, lt = GetToolHandPoseWorldTransform(locomotion.index)

	        --Recoil (Only for internal tools)
            local recoil = GetPlayerToolRecoil(locomotion.index)
            if recoil > 0.0 then
                recoil = math.pow(recoil, 6)
                if rt then
                    RotateBone(animator, "chest", QuatEuler(-25, 0, 0), recoil)
                    RotateBone(animator, "neck", QuatEuler(10, 0, 0), recoil)
                elseif lt then
                    RotateBone(animator, "chest", QuatEuler(25, 0, 0), recoil)
                    RotateBone(animator, "neck", QuatEuler(-10, 0, 0), recoil)
                end
            end

            --Right hand
            local rightw = 0.0
            if rt then
                rightw = 1.0
                state.lastRightHandIK = TransformToLocalTransform(at, rt)
            end
            state.rightHandWeight = state.rightHandWeight + clamp(rightw - state.rightHandWeight, -4 * dt, 4 * dt)
            if not rt and state.rightHandWeight > 0.0 then
                rt = TransformToParentTransform(at, state.lastRightHandIK)
            end
			if rt then
				local gt = GetAnimatorAdjustTransformIK(animator, "ik_hand_r")
				if gt then
					rt = TransformToParentTransform(rt, gt)
				end
		        SetAnimatorTransformIK(animator, "shoulder_r", "hand_r", rt, smootherstep(state.rightHandWeight), 0.9)
			end

            --Left hand
            local leftw = 0.0
            if lt then
                leftw = 1.0
                state.lastLeftHandIK = TransformToLocalTransform(at, lt)
            end
            state.leftHandWeight = state.leftHandWeight + clamp(leftw - state.leftHandWeight, -4 * dt, 4 * dt)
            if not lt and state.leftHandWeight > 0.0 then
                lt = TransformToParentTransform(at, state.lastLeftHandIK)
            end
			if lt then
				local gt = GetAnimatorAdjustTransformIK(animator, "ik_hand_l")
				if gt then
					lt = TransformToParentTransform(lt, gt)
				end
		        BeginAnimationGroup(animator, smootherstep(state.leftHandWeight))
                    PlayAnimationFrame(animator, "ik_pose_a", 0.0, (1.0 - state.crouchWeight), "shoulder_l")
				    SetAnimatorTransformIK(animator, "shoulder_l", "hand_l", lt, 1.0, 0.9)
		        EndAnimationGroup(animator)
			end
		end
	end
end

function locomotion_tick(locomotion, dt)
	local state = locomotion.animState
    local animator = locomotion.animator

	local pt = GetPlayerTransform(locomotion.index)
	local at = locomotion_calcAnimatorTransform(locomotion, dt)

    --Vehicle or rig
	local vehicle = GetPlayerVehicle(locomotion.index)
    local rig = GetPlayerRigWorldTransform(locomotion.index)

	--Velocity in character local space
	local vel = GetPlayerVelocity(locomotion.index)

	local groundContact = false
    if rig == nil then
	    QueryRequire("physical")
		QueryCollisionMask(GetPlayerParam("CollisionMask", locomotion.index))
	    local hit, hitpos, _, s = QueryClosestPoint(at.pos, 0.3)
	    if hit then
            --Make velocity relative to what player is standing on
		    local sv = GetBodyVelocityAtPos(GetShapeBody(s), hitpos)
		    vel = VecSub(vel, sv)
            groundContact = true
	    end
    end
    local localVel = TransformToLocalVec(pt, vel)

    --Prevent character sinking into ground
    local up = GetPlayerUp(locomotion.index)

	if vehicle == 0 and rig == nil and VecDot(vel, up) < 0.0 then
        local dLen = VecSub(at.pos, state.lastPos)
        local alongLocalY = VecDot(up, dLen)
		if alongLocalY < 0.0 and alongLocalY > -1.0 then
			QueryRequire("physical")
			QueryCollisionMask(GetPlayerParam("CollisionMask", locomotion.index))
			local hit, d = QueryRaycast(state.lastPos, VecScale(up, -1.0), -alongLocalY)
			if hit then
                at.pos = VecAdd(at.pos, VecScale(up, -(alongLocalY + d)))
			end
		end
	end

    local rigvel = VecScale(VecSub(at.pos, state.lastPos), 1.0 / dt)
    if rig ~= nil then
        rigvel = TransformToLocalVec(rig, rigvel)
    end
	state.lastPos = VecCopy(at.pos)

    --Water
    local inwater = false
    if vehicle == 0 and rig == nil then
        inwater = IsPointInWater(VecAdd(at.pos, Vec(0, 0.8, 0)))
        at.pos[2] = at.pos[2] - 0.1 * state.waterWeight * (1.0 + state.crouchWeight)
    end
	SetAnimatorTransform(animator, at)

    --Blend 30% of new velocity, this will smooth out transitions
    localVel = VecLerp(state.lastVel, localVel, clamp(dt * 18, 0.0, 1.0))
    state.lastVel = localVel

    if GetPlayerParam("flymode", locomotion.index) then
        PlayAnimationLoop(animator, "jump_loop", 1.0)
        locomotion_ik(locomotion, dt, at)
        return
    end

	--Crouch
    if vehicle == 0 and rig == nil then
        locomotion_crouch(locomotion, dt, at)
	else
		state.crouchWeight = 0
		state.groundContactWeight = 1.0
		state.spineUpWeight = 0.0
    end

    --ContactWeight
	if groundContact then
		state.groundContactWeight = math.min(1.0, state.groundContactWeight + 3*dt)
	else
		state.groundContactWeight = math.max(0.0, state.groundContactWeight - 2*dt)
	end

    --WaterWeight
	if inwater then
		state.waterWeight = math.min(1.0, state.waterWeight + 2 * dt)
	else
		state.waterWeight = math.max(0.0, state.waterWeight - 2 * dt)
	end

	--Idle animation
    if state.crouchWeight < 1.0 then
		PlayAnimationLoop(animator, "idle_1", (1.0 - state.crouchWeight))
    end
    if state.crouchWeight > 0.0 then
        PlayAnimationLoop(animator, "crouch_idle", state.crouchWeight)
    end
    if state.waterWeight > 0.0 then
	    PlayAnimationLoop(animator, "swim", state.waterWeight)
    end

    --Movement
	if vehicle == 0 and rig == nil then
        locomotion_movement(locomotion, dt, vel, localVel, at.pos, groundContact, inwater)
	end

    local overrideAnim = GetString("game.override.animation."..locomotion.index)
    if overrideAnim ~= "" then
        PlayAnimationLoop(animator, overrideAnim, GetFloat("game.override.animation."..locomotion.index..".weight"))
    end
    
	--Play single animations, those updated using PlayAnimationInstance will not be played
	PlayAnimationInstances(animator)

    --IK
	if vehicle ~= 0 then
        locomotion_vehicle_ik(locomotion, at, dt, vehicle)
		state.horse_reversing = 0
    elseif rig ~= nil then
        locomotion_rig_ik(locomotion, dt, rig, rigvel)
    else
		state.reversing = 0

        --Prevent crouching into walls
        local ww = state.spineUpWeight * state.crouchWeight
        if ww > 0.0 then
            RotateBone(animator, "stomach", QuatEuler(0, 0, -20), ww)
            RotateBone(animator, "chest", QuatEuler(0, 0, -30), ww)
            RotateBone(animator, "head", QuatEuler(0, 5, 5), ww)
        end

        --inwater adjustments
        if state.waterWeight > 0.0 then
            RotateBone(animator, "pelvis", QuatEuler(0, 0, 10), state.waterWeight)

            if state.crouchWeight > 0.0 then
                RotateBone(animator, "stomach", QuatEuler(0, 0, 15 * state.crouchWeight))
                RotateBone(animator, "chest", QuatEuler(0, 0, 15 * state.crouchWeight))
                RotateBone(animator, "head", QuatEuler(0, 0, 20 * state.crouchWeight))
            end
        end

        --Player IK
        locomotion_ik(locomotion, dt, at)
	end
end


function locomotion_frame_tick(locomotion, dt)
	local state = locomotion.animState
    local animator = locomotion.animator
	local pt = GetPlayerTransform(locomotion.index)
    local fwdVec = VecNormalize(TransformToParentVec(pt, Vec(0, 0, -1)))
    local fwdDot = VecDot(fwdVec, state.lastFwd)
    if math.abs(1.0 - fwdDot) < 0.000001 then
        fwdDot = 1.0
    end
    local rotspeed = math.acos(clamp(fwdDot, -1.0, 1.0)) / dt
    if VecCross(fwdVec, state.lastFwd)[2] < 0.0 then
        rotspeed = -rotspeed
    end
    state.rotSpeed = state.rotSpeed + clamp(rotspeed - state.rotSpeed, -dt * 20, dt * 20)
	state.lastFwd = fwdVec

    local rotabs = math.abs(state.rotSpeed)
    if rotabs < 0.01 then
        SetAnimationClipLoopPosition(animator, "turn_l", 0)
        SetAnimationClipLoopPosition(animator, "turn_r", 0)
        SetAnimationClipLoopPosition(animator, "crouch_turn_l", 0)
        SetAnimationClipLoopPosition(animator, "crouch_turn_r", 0)
    end
end
