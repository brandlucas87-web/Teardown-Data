#include "script/common.lua"
#include "ui/ui_extensions.lua"
#include "ui/ui_helpers.lua"
#include "ui/components/buttons.lua"
#include "script/include/player.lua"

#version 2

VOXEL_SIZE = 0.1
MAX_DIST = 24

function squareDistance(a0, a1, b0, b1)
	local u = VecSub(a1, a0)
	local v = VecSub(b1, b0)
	local w = VecSub(a0, b0)
	local a = VecDot(u, u)
	local b = VecDot(u, v)
	local c = VecDot(v, v)
	local d = VecDot(u, w)
	local e = VecDot(v, w)
	local D = a*c - b*b
	local sc, tc;
	if D < 0.000001 then
		sc = 0.0
		if b > c then
			tc = d / b
		else
			tc = e / c
		end
	else
		sc = (b*e - c*d) / D;
		tc = (a*e - b*d) / D;
	end
	return sc, tc
end


--Return point on (p0, d0) that is closest to (p1, d1)
function getClosestPointRayRay(p0, d0, p1, d1)
	local a, _ = squareDistance(p0, VecAdd(p0, d0), p1, VecAdd(p1, d1))
	return VecAdd(p0, VecScale(d0, a))
end

function math.round(v)
	return math.floor(v+0.5)
end

creativeActive = nil
creativeActivateUIRequest = nil
creativeAllowed = nil
creativeCameraActive = nil
creativeActivationStarted = nil
clientsCreativeActive = nil

drawShape = nil
clientsDrawShape = nil
clientsDrawPoint = nil
clientsDrawStartPos = nil
clientsDrawNormal = nil
canDraw = nil
pickShape = nil
selectMove = nil
clientsSelectMove = nil

lowMemory = nil
clientsLowMemory = nil

inputStatesLocal = nil
clientsInputs = nil

clientsAlignToggle = nil
gGamepadRotateToggle = nil
clientsRotateToggle = nil
clientsCloneFlag = nil

uiHover = nil

clientsModeIndexes = nil
modeList = nil
modeIndex = nil
modeChangeTimer = nil
modeId = nil

camera = nil
cameraX = nil
cameraY = nil
cameraMotion = nil

clientsSphereSizes = nil
sphereSize = nil
material = nil
clientsMaterial = nil

clientsOrgShape = nil

brush = nil
brushShape = nil
brushSize = nil
brushType = nil
clientsBrushSize = nil
clientsBrush = nil
clientsBrushShape = nil
clientsBrushType = nil

clientsTrigUndo = nil
clientsUndo = nil

materialBrush = nil
clientsMaterialBrush = nil
clientsForceUpdateBrush = nil

selectedShape = nil
clientsSelectedShape = nil
clientsSelectShapeTf = nil
clientsSelectPivot = nil
selectTouching = nil
clientsSelectTouching = nil
grid = nil
clientsGrid = nil
mousePointer = nil
inputErase = nil
clientsInputErase = nil
registerShortCut = nil
showHintsRequest = nil
showSaveRequest = nil

square = nil
hitData = nil
clientsHits = nil

saveDialog = nil
clientsSaveDialogBlocker = nil
moveSpeed = nil
pick = false
clientsPick = nil

gToolSelectWidth = nil
gToolSelectAlpha = 0
gToolGroupScrollPos = nil
gToolGroupScrollSmooth = nil
	
UP_KEY = nil
DOWN_KEY = nil
UP_TOUCH_ACTION = nil
DOWN_TOUCH_ACTION = nil

gSelectedTool = nil
gSelectedToolFlash = 1
gSelectedToolGroup = nil
toolSelect = nil
hotKey = nil
isGamepad = nil
isTouchScreen = nil
clientsOldBodyPos = nil

clientsFlags = nil
localFlags = nil

clientsPalletteBlocking = nil
PaletteWindow = nil
SaveDialogWindow = nil
HintsWindow = nil
EventMonitor = nil
actionMap = nil

function init_func(isServerSide)
	creativeActive = false
	creativeActivateUIRequest = false
	creativeAllowed = false
	modeList = {
		{id="draw", name="loc@UI_TEXT_TOOL_DRAW", group=1},
		{id="line", name="loc@UI_TEXT_TOOL_LINE", group=1},
		{id="box", name="loc@UI_TEXT_TOOL_BOX", group=1},
		{id="extrude", name="loc@UI_TEXT_TOOL_EXTRUDE", group=2},
		{id="paint", name="loc@UI_TEXT_TOOL_PAINT", group=2},
		{id="shape", name="loc@UI_TEXT_TOOL_SHAPE", group=3},
	}

	if isServerSide == false then
		camera = GetPlayerEyeTransform()
		cameraX = 0
		cameraY = 0
		cameraMotion = Vec(0,0,0)
	end

	drawShape = 0
	canDraw = false
	pickShape = 0
	gGamepadRotateToggle = false
	lowMemory = false
	modeIndex = 1
	modeChangeTimer = 0
	modeId = modeList[modeIndex].id
	selectMove = false
	brush = 0
	brushShape = 0
	brushSize = 0
	brushType = "sphere"
	sphereSize = 5
	creativeCameraActive = false
	creativeActivationStarted = false
	showHintsRequest = false
	showSaveRequest = false
	if isServerSide == true then
		clientsCreativeActive = {}
		clientsCreativeCamera = {}
		clientsCloneFlag = {}
		clientsRotateToggle = {}
		clientsAlignToggle = {}
		clientsDrawPoint = {}
		clientsDrawStartPos = {}
		clientsDrawNormal = {}
		clientsDrawShape = {}
		clientsLowMemory = {}
		clientsModeIndexes = {}
		clientsSelectMove = {}
		clientsBrush = {}
		clientsBrushSize = {}
		clientsBrushShape = {}
		clientsBrushType = {}
		clientsSphereSizes = {}
		clientsOrgShape = {}
		clientsUndo = {}
		clientsTrigUndo = {}
	end
	
	inputErase = false
	saveDialog = false
	pick = false
	hitData = {}
	selectedShape = 0
	selectTouching = nil
	grid = false
	material = 57 -- First wood material
	materialBrush = ""
	if isServerSide == true then
		clientsMaterialBrush = {}
		clientsMaterial = {}
		clientsGrid = {}
		clientsSelectedShape = {}
		clientsSelectTouching = {}
		clientsSelectShapeTf = {}
		clientsSelectPivot = {}
		clientsHits = {}
		clientsPick = {}
		clientsInputErase = {}
		clientsSaveDialogBlocker = {}
		clientsForceUpdateBrush = {}
	end

	uiHover = false
	mousePointer = false
	registerShortCut = false
	moveSpeed = 0.002
	square = LoadSprite("gfx/white.png")

	gToolSelectWidth = 200
	gToolSelectAlpha = 0
	gToolGroupScrollPos = {1, 1, 1, 1, 1, 1}
	gToolGroupScrollSmooth = {1, 1, 1, 1, 1, 1}
	
	if LastInputDevice() == UI_DEVICE_GAMEPAD then
		--Quick automatic remapping for gamepad
		UP_KEY = "flashlight"
		DOWN_KEY = "jump"
	elseif string.upper(GetString("options.input.keymap.forward"))=="Z" 
		and string.upper(GetString("options.input.keymap.left"))=="Q"
	then
		--Quick automatic remapping for AZERTY
		UP_KEY = "A"
		DOWN_KEY = "W"
	else
		UP_KEY = "Q"
		DOWN_KEY = "Z"
	end
	UP_TOUCH_ACTION = "extra0"
	DOWN_TOUCH_ACTION = "extra1"

	gSelectedTool = modeId
	gSelectedToolFlash = 1
	gSelectedToolGroup = 0
	toolSelect = false
	hotKey = ""
	isGamepad = LastInputDevice() == UI_DEVICE_GAMEPAD
	isTouchScreen = LastInputDevice() == UI_DEVICE_TOUCHSCREEN

	localFlags = {}
	localFlags.gTouchProjectedFlag = false
	localFlags.gTouchEraseFlag = false
	localFlags.gTouchAlignFlag = false
	localFlags.gTouchExtrudeByColorFlag = false
	localFlags.gTouchCopyFlag = false
	localFlags.gTouchToolSelectFlag = false

	if isServerSide == true then
		clientsFlags = {}
		clientsOldBodyPos = {}
		clientsPalletteBlocking = {}
    end
end

function server.initPlayer(p)
	clientsCreativeActive[p] = false
	clientsCreativeCamera[p] = false
	clientsBrush[p] = 0
	clientsBrushSize[p] = 0
	clientsBrushShape[p] = 0
	clientsBrushType[p] = "sphere"
	clientsSphereSizes[p] = 5
	clientsOrgShape[p] = 0
	clientsModeIndexes[p] = 1
	clientsSelectMove[p] = false
	clientsCloneFlag[p] = false
	clientsRotateToggle[p] = false
	clientsAlignToggle[p] = false
	clientsDrawPoint[p] = Vec(0,0,0)
	clientsDrawStartPos[p] = Vec(0,0,0)
	clientsDrawNormal[p] = Vec(0,0,0)
	clientsDrawShape[p] = 0
	clientsLowMemory[p] = false
	clientsTrigUndo[p] = false
	clientsUndo[p] = {}
	clientsUndo[p].available = false
	clientsUndo[p].newShape = 0
	clientsUndo[p].oldShape = 0
	clientsHits[p] = {}
	clientsPick[p] = false
	clientsInputErase[p] = false
	clientsSaveDialogBlocker[p] = false
	clientsForceUpdateBrush[p] = false
	clientsGrid[p] = false
	clientsSelectedShape[p] = 0
	clientsSelectTouching[p] = 0
	clientsSelectShapeTf[p] = Transform()
	clientsSelectPivot[p] = Transform()
	clientsMaterialBrush[p] = ""
	clientsMaterial[p] = 57
	clientsFlags[p] = {}
	clientsFlags[p].gTouchProjectedFlag = false
	clientsFlags[p].gTouchEraseFlag = false
	clientsFlags[p].gTouchAlignFlag = false
	clientsFlags[p].gTouchExtrudeByColorFlag = false
	clientsFlags[p].gTouchCopyFlag = false
	clientsFlags[p].gTouchToolSelectFlag = false
	clientsOldBodyPos[p] = Vec(0,0,0)
	clientsPalletteBlocking[p] = false
end

function server.cleanupPlayer(p)
	table.remove(clientsCreativeActive, p)
	table.remove(clientsCreativeCamera, p)
	table.remove(clientsBrush, p)
	table.remove(clientsBrushSize, p)
	table.remove(clientsBrushShape, p)
	table.remove(clientsBrushType, p)
	table.remove(clientsSphereSizes, p)
	table.remove(clientsOrgShape, p)
	table.remove(clientsModeIndexes, p)
	table.remove(clientsSelectMove, p)
	table.remove(clientsCloneFlag, p)
	table.remove(clientsRotateToggle, p)
	table.remove(clientsAlignToggle, p)
	table.remove(clientsDrawPoint, p)
	table.remove(clientsDrawStartPos, p)
	table.remove(clientsDrawNormal, p)
	table.remove(clientsDrawShape, p)
	table.remove(clientsLowMemory, p)
	table.remove(clientsTrigUndo, p)
	table.remove(clientsUndo, p)
	table.remove(clientsHits, p)
	table.remove(clientsPick, p)
	table.remove(clientsInputErase, p)
	table.remove(clientsSaveDialogBlocker, p)
	table.remove(clientsForceUpdateBrush, p)
	table.remove(clientsGrid, p)
	table.remove(clientsSelectedShape, p)
	table.remove(clientsSelectTouching, p)
	table.remove(clientsSelectShapeTf, p)
	table.remove(clientsSelectPivot, p)
	table.remove(clientsMaterialBrush, p)
	table.remove(clientsMaterial, p)
	table.remove(clientsFlags, p)
	table.remove(clientsOldBodyPos, p)
	table.remove(clientsPalletteBlocking, p)
end

function server.init()
	init_func(true)
end

function client.init()
	init_func(false)
end

function handleCameraRot()
	if PaletteWindow:isVisible() or registerShortCut or saveDialog or gGamepadRotateToggle then
		return
	end
	local camx = InputValue("camerax")*180/math.pi
	local camy = InputValue("cameray")*180/math.pi
	cameraX = cameraX - camy
	cameraY = cameraY - camx

	if cameraX < -85 then cameraX = -85 end
	if cameraX > 85 then cameraX = 85 end
	if cameraY < -360 then cameraY = cameraY + 360 end
	if cameraY > 360 then cameraY = cameraY - 360 end
	camera.rot = QuatEuler(cameraX, cameraY, 0)
end

function handleCameraMotion()
	if PaletteWindow:isVisible() or registerShortCut or saveDialog then
		cameraMotion = Vec(0,0,0)
		return
	end

	if LastInputDevice() == UI_DEVICE_GAMEPAD then
		--Quick automatic remapping for gamepad
		UP_KEY = "flashlight"
		DOWN_KEY = "jump"
	elseif string.upper(GetString("options.input.keymap.forward"))=="Z" and string.upper(GetString("options.input.keymap.left"))=="Q" then
		--Quick automatic remapping for AZERTY
		UP_KEY = "A"
		DOWN_KEY = "W"
	else
		UP_KEY = "Q"
		DOWN_KEY = "Z"
	end
	
	local isUpDown = InputDown(UP_KEY) or (isTouchScreen and UiHasInputScreenTouchAction(UP_TOUCH_ACTION))
	local isDownDown = InputDown(DOWN_KEY) or (isTouchScreen and UiHasInputScreenTouchAction(DOWN_TOUCH_ACTION))
	if InputDown("up") or InputDown("down") or InputDown("left") or InputDown("right") or isUpDown or isDownDown then
		moveSpeed = math.min(moveSpeed + GetTimeStep()*0.008, 0.008)
	else
		moveSpeed = 0.002
	end	
	local d = moveSpeed
	local move = Vec(0,0,0)
	if InputDown("up") then move[3] = move[3] - d end
	if InputDown("down") then move[3] = move[3] + d end
	if InputDown("left") then move[1] = move[1] - d end
	if InputDown("right") then move[1] = move[1] + d end
	if isDownDown and not InputDown("ctrl") then move[2] = move[2] - d end
	if isUpDown then move[2] = move[2] + d end
	cameraMotion = VecScale(cameraMotion, 0.9)
	cameraMotion = VecAdd(cameraMotion, TransformToParentVec(camera, Vec(move[1], 0, move[3])))
	cameraMotion[2] = cameraMotion[2] + move[2]
	camera.pos = VecAdd(camera.pos, cameraMotion)
end


function server.updateBrush(size, playerId)
	if clientsBrushShape[playerId] ~= 0 then
		ClearShape(clientsBrushShape[playerId])
		TrimShape(clientsBrushShape[playerId])
		SetShapeLocalTransform(clientsBrushShape[playerId], Transform())
	else
		clientsBrushShape[playerId] = CreateShape(clientsBrush[playerId], Transform(), "creativemode.vox")
		SetTag(clientsBrushShape[playerId], "unbreakable")
		SetShapeCollisionFilter(clientsBrushShape[playerId], 0, 0)
	end
	if size > 0 then
		local typ = clientsBrushType[playerId]
		if clientsMaterialBrush[playerId] ~= "" then
			SetBrush(typ, size, "creativemode.vox", clientsMaterialBrush[playerId])
		else
			SetBrush(typ, size, clientsMaterial[playerId])
		end
		local resized, offset = server.fitShape(clientsBrushShape[playerId], Vec(0,0,0), Vec(0,0,0), clientsBrushSize[playerId]/2)
		if resized then
			DrawShapeLine(clientsBrushShape[playerId], offset[1], offset[2], offset[3], offset[1], offset[2], offset[3])
			if clientsBrushType[playerId] == "noise" then
				for i=1, clientsBrushSize[playerId] do
					local x = math.random(-1, 1)
					local y = math.random(-1, 1)
					local z = math.random(-1, 1)
					DrawShapeLine(clientsBrushShape[playerId], offset[1]+x, offset[2]+y,
						offset[3]+z, offset[1]+x, offset[2]+y, offset[3]+z)
				end
			end
		end
	end
	ClientCall(playerId, "client.updateBrush", clientsBrushShape[playerId], clientsBrush[playerId], clientsBrushSize[playerId])
end

function client.updateBrush(newBrushShape, newBrush, newSize)
	brushShape = newBrushShape
	brush = newBrush
	brushSize = newSize
end

function client.update()
	if creativeActive then
		handleCameraMotion()
	end
end


function getShapeCoord(shape, worldPos)
	local lp = TransformToLocalPoint(GetShapeWorldTransform(shape), worldPos)
	lp[1] = math.floor(lp[1]/VOXEL_SIZE)
	lp[2] = math.floor(lp[2]/VOXEL_SIZE)
	lp[3] = math.floor(lp[3]/VOXEL_SIZE)
	return lp
end


function server.clearUndo(playerId)
	if clientsUndo[playerId].available then
		Delete(clientsUndo[playerId].oldShape)
		clientsUndo[playerId].oldShape = 0
		TrimShape(clientsUndo[playerId].newShape)
		local x,y,z = GetShapeSize(clientsUndo[playerId].newShape)
		if x==0 and y==0 and z==0 then
			Delete(clientsUndo[playerId].newShape)
		end
		clientsUndo[playerId].newShape = 0
		clientsUndo[playerId].available = false
		ClientCall(playerId, "client.updateUndoAvailible", clientsUndo[playerId].available)
	end
end

--Potentially resize shape to fit min/max coordinates with radius padding
--Return coordinate offset
function server.fitShape(shape, a, b, radius)
	local xs,ys,zs = GetShapeSize(shape)
	local xmi = math.min(math.min(a[1], b[1])-radius, 0)
	local ymi = math.min(math.min(a[2], b[2])-radius, 0)
	local zmi = math.min(math.min(a[3], b[3])-radius, 0)
	local xma = math.max(math.max(a[1], b[1])+radius, xs-1)
	local yma = math.max(math.max(a[2], b[2])+radius, ys-1)
	local zma = math.max(math.max(a[3], b[3])+radius, zs-1)
	local resized = true
	if xmi < 0 or ymi < 0 or zmi < 0 or xma > xs-1 or yma > ys-1 or zma > zs-1 then
		resized = ResizeShape(shape, xmi, ymi, zmi, xma, yma, zma)
		if not resized then
			SetString("hud.notification", "loc@UI_HUD_NOTE_LOW_MEMORY")
		end
	end
	return resized, Vec(-xmi, -ymi, -zmi)
end


function isCreativeModeEnabled()
	if not GetBool("game.paused") then
		creativeAllowed = GetBool("game.player.interactive") and GetBool("level.spawn")
	end
	return not IsMultiplayer() and creativeAllowed
end

function client.updateUndoAvailible(available)
	if PaletteWindow ~= nil then
		PaletteWindow:setUndoAvailable(available)
	end
end

function server.changePlayerTf(tf, playerId)
	SetPlayerTransform(tf, playerId)
end

function server.quitMode(playerId)
	clientsFlags[playerId].gTouchProjectedFlag = false
	clientsFlags[playerId].gTouchEraseFlag = false
	clientsFlags[playerId].gTouchAlignFlag = false
	clientsFlags[playerId].gTouchExtrudeByColorFlag = false
	clientsFlags[playerId].gTouchCopyFlag = false
	clientsFlags[playerId].gTouchToolSelectFlag = false

	clientsCreativeActive[playerId] = false
	SetPlayerParam("flashlightallowed", true, playerId)
	clientsCreativeCamera[playerId] = false
	Delete(clientsBrush[playerId])
	clientsBrush[playerId] = 0
	clientsBrushShape[playerId] = 0
	clientsSelectedShape[playerId] = 0
	clientsSelectMove[playerId] = false
	clientsCloneFlag[playerId] = false
	clientsRotateToggle[playerId] = false
	clientsAlignToggle[playerId] = false
	server.clearUndo(playerId)
	server.initPlayer(playerId)
end

function client.quit()
	creativeActive = false
	PaletteWindow:Hide()
	HintsWindow:hide()
	gGamepadRotateToggle = false
	selectMove = false
	creativeCameraActive = false
	creativeActivationStarted = false
	
	RequestFirstPerson(true)
	localFlags.gTouchProjectedFlag = false
	localFlags.gTouchEraseFlag = false
	localFlags.gTouchAlignFlag = false
	localFlags.gTouchExtrudeByColorFlag = false
	localFlags.gTouchCopyFlag = false
	localFlags.gTouchToolSelectFlag = false

	RequestFirstPerson(true)
	camera.pos[2] = camera.pos[2] - 1.7
	ServerCall("server.changePlayerTf", camera, GetLocalPlayer())
	InputResetOnTransition()

    SetBool("game.ui.hidemods", false)
	init_func(false)
end

function server.saveDialogBlocker(isBlocked, playerId)
	clientsSaveDialogBlocker[playerId] = isBlocked
end

function server.setModeIndex(newIndex, playerId)
	clientsModeIndexes[playerId] = newIndex
end

function server.flagChanged(newFlags, playerId)
	clientsFlags[playerId] = newFlags
end

function server.sphereSizeChanged(newSize, playerId)
	clientsSphereSizes[playerId] = newSize
end

function server.pickChanged(isPicking, playerId)
	clientsPick[playerId] = isPicking
end

function server.palletteBlock(isBlocking, playerId)
	clientsPalletteBlocking[playerId] = isBlocking
end

function server.changeHitData(newHitData, playerId)
	clientsHits[playerId] = newHitData
end

function server.changeGrid(newGrid, playerId)
	clientsGrid[playerId] = newGrid
end

function server.tirggerUndo(newUndo, playerId)
	clientsTrigUndo[playerId] = newUndo
end

function server.resetSelectedShape(playerId)
	clientsSelectedShape[playerId] = 0
end

function server.changeLowMemory(newLowMem, playerId)
	clientsLowMemory[playerId] = newLowMem
end

function collectInputs()
	inputStatesLocal = {}
	inputStatesLocal["grab"] = {down = InputDown("grab"), pressed = InputPressed("grab"), released = InputReleased("grab")}
	inputStatesLocal["usetool"] = {down = InputDown("usetool"), pressed = InputPressed("usetool"), released = InputReleased("usetool")}
	inputStatesLocal["crouch"] = {down = InputDown("crouch"), pressed = InputPressed("crouch"), released = InputReleased("crouch")}
	inputStatesLocal["shift"] = {down = InputDown("shift"), pressed = InputPressed("shift"), released = InputReleased("shift")}
	inputStatesLocal["alt"] = {down = InputDown("alt"), pressed = InputPressed("alt"), released = InputReleased("alt")}
	inputStatesLocal["tool_group_next"] = {down = InputDown("tool_group_next"), 
		pressed = InputPressed("tool_group_next"), released = InputReleased("tool_group_next")}
	inputStatesLocal["tool_group_prev"] = {down = InputDown("tool_group_prev"), 
		pressed = InputPressed("tool_group_prev"), released = InputReleased("tool_group_prev")}
	inputStatesLocal["ctrl"] = {down = InputDown("ctrl"), pressed = InputPressed("ctrl"), released = InputReleased("ctrl")}
	inputStatesLocal["z"] = {down = InputDown("z"), pressed = InputPressed("z"), released = InputReleased("z")}
	inputStatesLocal["m"] = {down = InputDown("m"), pressed = InputPressed("m"), released = InputReleased("m")}
	inputStatesLocal["delete"] = {down = InputDown("delete"), pressed = InputPressed("delete"), released = InputReleased("delete")}
	inputStatesLocal["zoom"] = {down = InputDown("zoom"), pressed = InputPressed("zoom"), released = InputReleased("zoom")}
	inputStatesLocal["last_device"] = LastInputDevice()
	inputStatesLocal["mousewheel"] = InputValue("mousewheel")
	inputStatesLocal["uiHover"] = uiHover
	if selectedShape ~= 0 and gGamepadRotateToggle then
		inputStatesLocal["camerax"] = InputValue("camerax")
		inputStatesLocal["cameray"] = InputValue("cameray")
	else
		inputStatesLocal["camerax"] = -1
		inputStatesLocal["cameray"] = -1
	end
end

function server.resetShortTermInput(playerId)
	if clientsInputs == nil then
		return
	end
	for k, v in pairs(clientsInputs[playerId]) do
		if k ~= "last_device" and k ~= "mousewheel" and k ~= "uiHover" 
			and k ~= "camerax"and k ~= "cameray"
		then
			if clientsInputs[playerId][k].pressed == true then
				clientsInputs[playerId][k].pressed = false
			end
			if clientsInputs[playerId][k].released == true then
				clientsInputs[playerId][k].released = false
			end
		end
	end
end

function client.onCreativeStarted()
	ServerCall("server.setModeIndex", modeIndex, GetLocalPlayer())
	collectInputs()
end

function server.updateCreativeCamera(playerId, camVal)
	clientsCreativeCamera[playerId] = camVal
end

function server.ActivateCreative(playerId)
	collectInputs()
	if clientsInputs == nil then
		clientsInputs = {}
	end
	local entities = Spawn("<body/>", Transform())
	clientsBrush[playerId] = entities[1]
	clientsSelectedShape[playerId] = 0
	clientsInputs[playerId] = inputStatesLocal
	clientsForceUpdateBrush[playerId] = true
	clientsCreativeActive[playerId] = true
	SetPlayerParam("flashlightallowed", false, playerId)
end

function client.ActivateCreative()
	selectedShape = 0
	camera = GetPlayerEyeTransform()
	local isCrouching = GetPlayerCrouch() > 0
	if isCrouching then
		local player = GetPlayerTransform()
		camera.pos[2] = player.pos[2] + 1.7
	end
	local eulerX, eulerY, _ = GetQuatEuler(camera.rot)
	cameraX, cameraY = eulerX, eulerY
	cameraMotion = Vec(0,0,0)

	modeChangeTimer = 0
	gToolSelectAlpha = 0
	toolSelect = false

	SetBool("game.ui.hidemods", true)
end

function client.ActivateCreativeUI()
	PaletteWindow:activate()
	HintsWindow:show(true)
	PaletteWindow:Hide()
end

function server.updateInputData(newInputStates, playerId)
	if clientsInputs ~= nil then
		clientsInputs[playerId] = newInputStates
	end
end

function client.updateInputErase(newErase)
	inputErase = newErase
end

function client.updateDrawShape(newShape)
	drawShape = newShape
end

function client.updateSelectedShape(newSelectedShape)
	selectedShape = newSelectedShape
end

function client.updateSelectMove(newSelectMove)
	selectMove = newSelectMove
end

function client.updateSelectedTouching(newSelectTouching)
	selectTouching = newSelectTouching
end

function client.updateRotateToggle(newRotateToggle)
	gGamepadRotateToggle = newRotateToggle
end

function server.updateBrushData(matBr, mat, brType, playerId)
	clientsMaterial[playerId] = mat
	clientsMaterialBrush[playerId] = matBr
	clientsBrushType[playerId] = brType
	clientsForceUpdateBrush[playerId] = true
end

function tick_func(isServerSide)
	-- handle the display of the palette window
	-- the window is already automatically closed by the menu_cancel or esc buttons
	isGamepad = LastInputDevice() == UI_DEVICE_GAMEPAD 
	isTouchScreen = LastInputDevice() == UI_DEVICE_TOUCHSCREEN
	
	local shortcut = GetString("savegame.creativemode.shortcut")
	if isServerSide == false and creativeActive and drawShape==0 and saveDialog==false then
		if InputPressed(shortcut) or InputPressed("pause") or PaletteWindow.isQuiting 
			or (PaletteWindow:isVisible() and InputPressed("map"))
		then
			if not registerShortCut then
				if (InputPressed("pause") or (PaletteWindow:isVisible() and InputPressed("map"))) and pick then
					pick = false
					ServerCall("server.pickChanged", pick, GetLocalPlayer())
					showHintsRequest = true
				elseif PaletteWindow.isQuiting or not PaletteWindow:isVisible() then
					ServerCall("server.quitMode", GetLocalPlayer())
					client.quit()
				end
			end
		end
	else
		if isServerSide == false and isCreativeModeEnabled() and
			(InputPressed(shortcut) or PauseMenuButton("loc@UI_TEXT_CREATIVE_MODE")) 
		then
			creativeActivationStarted = true
		end
	end

	-- change camera and activate creative by request
	if isServerSide == false then
		if creativeActivationStarted then
			RequestFirstPerson(true)
			creativeCameraActive = not GetBool("game.thirdperson")
			SetBool("game.disableinput", true)
		end
		if creativeActivationStarted and creativeCameraActive then
			creativeActive = true
			creativeActivateUIRequest = true
			ServerCall("server.updateCreativeCamera", GetLocalPlayer(), creativeCameraActive)
			ServerCall("server.ActivateCreative", GetLocalPlayer())
			client.ActivateCreative()
			creativeActivationStarted = false
			creativeCameraActive = false
		end
		SetBool("game.creative.enabled", creativeActive)
	end

	if creativeActive then
		if isServerSide == false then
			RequestFirstPerson(true)
			ServerCall("server.changePlayerTf", Transform(VecAdd(camera.pos, Vec(0, -1.7, 0)), camera.rot), GetLocalPlayer())
			handleCameraRot()
			SetBool("game.gridshader", grid)
			SetBool("game.disablepause", true)
			SetBool("game.disablemap", true)
			SetCameraTransform(camera)
			SetCameraDof(10,0)
		end
		
		-- collect inputs and send to server if changed
		if isServerSide == false then
			if inputStatesLocal == nil then
				client.onCreativeStarted()
			end
			local needUpdate = false
			for k, v in pairs(inputStatesLocal) do
				if k == "last_device" then
					if inputStatesLocal["last_device"] ~= LastInputDevice() then
						needUpdate = true
						break
					end
				elseif k == "mousewheel" then
					if inputStatesLocal["mousewheel"] ~= InputValue("mousewheel") then
						needUpdate = true
						break
					end
				elseif k == "uiHover" then
					if inputStatesLocal["uiHover"] ~= uiHover then
						needUpdate = true
						break
					end
				elseif k == "camerax" then
					if inputStatesLocal["camerax"] ~= InputValue("camerax") then
						needUpdate = true
						break
					end
				elseif k == "cameray" then
					if inputStatesLocal["cameray"] ~= InputValue("cameray") then
						needUpdate = true
						break
					end
				elseif inputStatesLocal[k].down ~= InputDown(k) or inputStatesLocal[k].pressed ~= InputPressed(k) 
					or inputStatesLocal[k].released ~= InputReleased(k)
				then
					needUpdate = true
					break
				end
			end
			if needUpdate then
				collectInputs()
				ServerCall("server.updateInputData", inputStatesLocal, GetLocalPlayer())
			end
		end
	end

	if isServerSide == true then
		for p in PlayersAdded() do
			server.initPlayer(p)
		end

		for p in PlayersRemoved() do
			server.cleanupPlayer(p)
		end

		for p in Players() do
			if clientsCreativeActive[p] and clientsInputs ~= nil and clientsInputs[p] ~= nil
				and clientsHits ~= nil and clientsHits[p] ~= nil
			then
				SetPlayerParam("disableinteract", true, p)
				SetPlayerHidden(p)
				SetPlayerHealth(1.0, p)
				modeId = modeList[clientsModeIndexes[p]].id

				local touchScreen = clientsInputs[p]["last_device"] == UI_DEVICE_TOUCHSCREEN
				local allowGrab = (modeId ~= "paint" and modeId ~= "shape")

				local inputFollow = clientsInputs[p]["grab"].down or modeId =="paint"
				local inputPressed = clientsInputs[p]["usetool"].pressed or (allowGrab and clientsInputs[p]["grab"].pressed)
				local inputDown = clientsInputs[p]["usetool"].down or (allowGrab and clientsInputs[p]["grab"].down)
				
				if clientsDrawShape[p] == 0 then
					local modifier = false
					if clientsInputs[p]["last_device"] == UI_DEVICE_GAMEPAD then
						modifier = clientsInputs[p]["crouch"].down
					else
						modifier = clientsInputs[p]["shift"].down or (touchScreen and clientsFlags[p].gTouchEraseFlag)
					end
					local prevErase = clientsInputErase[p]
					clientsInputErase[p] = modifier and modeId ~= "paint"
					
					if clientsInputErase[p] ~= prevErase then
						ClientCall(p, "client.updateInputErase", clientsInputErase[p])
					end
				end

				if clientsDrawShape[p] ~= 0 or clientsInputs[p]["alt"].down or clientsInputs[p]["last_device"] == UI_DEVICE_GAMEPAD then
					local mw = clientsInputs[p]["mousewheel"]
					if clientsInputs[p]["last_device"] == UI_DEVICE_GAMEPAD then
						mw = (clientsInputs[p]["tool_group_next"].pressed and 1 or 0) 
							- (clientsInputs[p]["tool_group_prev"].pressed and 1 or 0)
					end
		
					if mw ~= 0 then
						clientsSphereSizes[p] = clientsSphereSizes[p] + mw
						if clientsSphereSizes[p] > 16 then clientsSphereSizes[p] = 16 end
						if clientsSphereSizes[p] < 1 then clientsSphereSizes[p] = 1 end
					end
				end

				local desiredBrushSize = clientsSphereSizes[p]
				if modeId == "box" then
					desiredBrushSize = 1
				end

				if desiredBrushSize ~= clientsBrushSize[p] or clientsForceUpdateBrush[p] then
					clientsBrushSize[p] = desiredBrushSize
					clientsForceUpdateBrush[p] = false
					server.updateBrush(clientsBrushSize[p], p)
				end

				if clientsPick[p] then
					inputPressed = false
					inputDown = false
				end
				
				if clientsPalletteBlocking[p] then
					inputPressed = false
					inputDown = false
				end
				
				if clientsInputs[p]["ctrl"].down and clientsInputs[p]["z"].down and clientsUndo[p].available then
					clientsTrigUndo[p] = true
				end
				
				local showBrush = (clientsHits[p].hit and (clientsDrawShape[p]==0 or clientsInputErase[p]))
				if modeId == "extrude" or modeId == "shape" or clientsPick[p] then showBrush = false end
				if (modeId == "box" or modeId == "line") and clientsDrawShape[p] ~= 0 and clientsInputErase[p] then showBrush = false end
				if clientsGrid[p] and (modeId == "box" or clientsBrushSize[p]==1) then showBrush = false end
				if modeId == "paint" then showBrush = clientsHits[p].shape ~= 0 and HasTag(clientsHits[p].shape, "creative") end
				if clientsInputs[p]["m"].down then showBrush = false end

				if showBrush then
					local shapeTransform = GetShapeWorldTransform(clientsHits[p].shape)
					local newPos = TransformToLocalPoint(shapeTransform, clientsHits[p].hitPos)
					newPos[1] = math.floor(newPos[1]/VOXEL_SIZE)*VOXEL_SIZE
					newPos[2] = math.floor(newPos[2]/VOXEL_SIZE)*VOXEL_SIZE
					newPos[3] = math.floor(newPos[3]/VOXEL_SIZE)*VOXEL_SIZE
					local bp = TransformToParentPoint(shapeTransform, newPos)
					local current = GetBodyTransform(clientsBrush[p])
					local t = Transform(bp, shapeTransform.rot)
					if current.pos[2] > -50 then
						t.pos = VecLerp(current.pos, t.pos, 0.5)
					end
					SetBodyTransform(clientsBrush[p], t)
					if clientsInputErase[p] then
						SetTag(clientsBrushShape[p], "invisible")
					else
						RemoveTag(clientsBrushShape[p], "invisible")
					end
				else
					SetBodyTransform(clientsBrush[p], Transform(Vec(0, -100, 0)))
				end
				
				if clientsTrigUndo[p] then
					if clientsDrawShape[p] == 0 and clientsUndo[p].available then
						CopyShapeContent(clientsUndo[p].oldShape, clientsUndo[p].newShape)
						SetShapeLocalTransform(clientsUndo[p].newShape, GetShapeLocalTransform(clientsUndo[p].oldShape))
						server.clearUndo(p)
					end
					clientsTrigUndo[p] = false
				end

				local canDrawShape = false
				if clientsHits[p].shape ~= 0 then
					if modeId=="extrude" or modeId=="shape" or modeId=="paint" or pick then
						if clientsHits[p].shape~=0 and HasTag(clientsHits[p].shape, "creative") then
							canDrawShape = true
						end
					else
						canDrawShape = true
					end
				end
				
				local stopProcessingClient = false
				if modeId == "shape" and not clientsInputs[p]["uiHover"] and not clientsSaveDialogBlocker[p] then
					if clientsSelectedShape[p] ~= 0 then
						-- delete action
						local deleteFlag = false
						if clientsInputs[p]["last_device"] == UI_DEVICE_GAMEPAD then
							-- crouch is toggle, so we need to check both pressed and released
							deleteFlag = clientsInputs[p]["crouch"].pressed or clientsInputs[p]["crouch"].released
						else
							deleteFlag = clientsInputs[p]["delete"].pressed or (touchScreen and clientsInputs[p]["crouch"].pressed)
						end

						if clientsInputs[p]["usetool"].pressed and clientsHits[p].shape == clientsSelectedShape[p] then
							if clientsInputs[p]["ctrl"].down or (touchScreen and clientsFlags[p].gTouchCopyFlag) then
								local t = GetShapeLocalTransform(clientsSelectedShape[p])
								local newShape = CreateShape(GetShapeBody(clientsSelectedShape[p]), t, clientsSelectedShape[p])
								if newShape == 0 then
									clientsSelectedShape[p] = 0
									ClientCall(p, "client.updateSelectedShape", 0)
									return
								end
								CopyShapeContent(clientsSelectedShape[p], newShape)
								SetTag(newShape, "creative")
								SetTag(newShape, "inherittags")
								clientsSelectedShape[p] = newShape
								ClientCall(p, "client.updateSelectedShape", clientsSelectedShape[p])
							end
						
							local st = GetShapeWorldTransform(clientsSelectedShape[p])
							clientsSelectShapeTf[p] = TransformToLocalTransform(clientsHits[p].ct, st)
							clientsSelectPivot[p] = TransformToLocalPoint(clientsHits[p].ct, clientsHits[p].hitPos)
		
							clientsSelectMove[p] = true
							ClientCall(p, "client.updateSelectMove", clientsSelectMove[p])
						end
						
						-- clone with gamepad, but not holding "delete button"
						if clientsInputs[p]["last_device"]  == UI_DEVICE_GAMEPAD and clientsInputs[p]["grab"].pressed
							and clientsHits[p].shape == clientsSelectedShape[p] and not deleteFlag
						then
							local t = GetShapeLocalTransform(clientsSelectedShape[p])
							local newShape = CreateShape(GetShapeBody(clientsSelectedShape[p]), t, clientsSelectedShape[p])
							if newShape == 0 then
								clientsSelectedShape[p] = 0
								ClientCall(p, "client.updateSelectedShape", 0)
								return
							end
							CopyShapeContent(clientsSelectedShape[p], newShape)
							SetTag(newShape, "creative")
							SetTag(newShape, "inherittags")
							clientsSelectedShape[p] = newShape
							ClientCall(p, "client.updateSelectedShape", clientsSelectedShape[p])
						
							local st = GetShapeWorldTransform(clientsSelectedShape[p])
							clientsSelectShapeTf[p] = TransformToLocalTransform(clientsHits[p].ct, st)
							clientsSelectPivot[p] = TransformToLocalPoint(clientsHits[p].ct, clientsHits[p].hitPos)
		
							clientsCloneFlag[p] = true
							clientsSelectMove[p] = true
							ClientCall(p, "client.updateSelectMove", clientsSelectMove[p])
						end

						if clientsSelectMove[p] and (clientsInputs[p]["usetool"].down
							or (clientsInputs[p]["grab"].down and clientsCloneFlag[p]))
						then
							if clientsInputs[p]["last_device"] == UI_DEVICE_GAMEPAD then
								if clientsInputs[p]["zoom"].pressed then
									clientsRotateToggle[p] = not clientsRotateToggle[p]
									ClientCall(p, "client.updateRotateToggle", clientsRotateToggle[p])
								end
								if clientsRotateToggle[p] then
									local vx = clientsInputs[p]["camerax"]
									local vy = clientsInputs[p]["cameray"]
									if math.abs(vx) + math.abs(vy) > 0 then
										local rot = Transform(clientsSelectPivot[p], Quat())
										local tmp = TransformToLocalTransform(rot, clientsSelectShapeTf[p])
										rot.rot = QuatEuler(vy*10, vx*10, 0)
										clientsSelectShapeTf[p] = TransformToParentTransform(rot, tmp)
									end
								end
							else
								clientsRotateToggle[p] = false
								ClientCall(p, "client.updateRotateToggle", clientsRotateToggle[p])
								local v = clientsInputs[p]["mousewheel"]
								if math.abs(v) > 0 then
									local rot = Transform(clientsSelectPivot[p], Quat())
									local tmp = TransformToLocalTransform(rot, clientsSelectShapeTf[p])
									if clientsInputs[p]["shift"].down then
										rot.rot = QuatEuler(0, 0, -v*10)
									else
										rot.rot = QuatEuler(-v*10, 0, 0)
									end
									clientsSelectShapeTf[p] = TransformToParentTransform(rot, tmp)
								end
							end

							local t = TransformToParentTransform(clientsHits[p].ct, clientsSelectShapeTf[p])
							local b = GetShapeBody(clientsSelectedShape[p])
							local bt = GetBodyTransform(b)
							local st = TransformToLocalTransform(bt, t)
							SetShapeLocalTransform(clientsSelectedShape[p], st)
							SetBodyActive(b, false)
							
							local mi, ma = GetShapeBounds(clientsSelectedShape[p])
							QueryRejectShape(clientsSelectedShape[p])
							QueryRequire("visible")
							local s = QueryAabbShapes(mi, ma)
							clientsSelectTouching[p] = 0
							for i=1,#s do
								if IsShapeTouching(clientsSelectedShape[p], s[i]) then
									clientsSelectTouching[p] = s[i]
								end
							end
							ClientCall(p, "client.updateSelectedTouching", clientsSelectTouching[p])
						end
						
						-- we check deleteFlag to release grabbing if we are want to delete a shape
						if clientsInputs[p]["usetool"].released or (clientsInputs[p]["grab"].released and clientsCloneFlag[p])
							or deleteFlag
						then
							clientsRotateToggle[p] = false
							ClientCall(p, "client.updateRotateToggle", clientsRotateToggle[p])
							if (clientsInputs[p]["grab"].released and clientsCloneFlag[p]) then
								clientsCloneFlag[p] = false
							end
							if clientsSelectMove[p] then
								clientsSelectMove[p] = false
								ClientCall(p, "client.updateSelectMove", clientsSelectMove[p])
								SetBodyActive(GetShapeBody(clientsSelectedShape[p]), true)
								if clientsSelectTouching[p] == 0 then
									--Create new dynamic body and move shape to it
									local body = GetShapeBody(clientsSelectedShape[p])
									if #GetBodyShapes(body)>1 then
										local entities = Spawn("<body/>", GetBodyTransform(GetShapeBody(clientsSelectedShape[p])))
										body = entities[1]
										SetShapeBody(clientsSelectedShape[p], body)
									end
									SetBodyDynamic(body, true)
									server.clearUndo(p)
								else
									--Move shape to the touching body
									local touchingBody = GetShapeBody(clientsSelectTouching[p])
									local st = GetShapeWorldTransform(clientsSelectedShape[p])
									st = TransformToLocalTransform(GetBodyTransform(touchingBody), st)
									SetShapeBody(clientsSelectedShape[p], touchingBody, st)
									SetBodyActive(touchingBody, true)
									server.clearUndo(p)
								end
								clientsSelectTouching[p] = 0
								ClientCall(p, "client.updateSelectedTouching", clientsSelectTouching[p])
							end
						end
		
						if deleteFlag then
							Delete(clientsSelectedShape[p])
							clientsSelectedShape[p] = 0
							ClientCall(p, "client.updateSelectedShape", clientsSelectedShape[p])			
						end
					end
					if clientsInputs[p]["usetool"].pressed then
						if clientsHits[p].shape~=0 and HasTag(clientsHits[p].shape, "creative") then
							if clientsUndo[p].available then
								local tmp = MergeShape(clientsUndo[p].newShape)
								if tmp ~= clientsUndo[p].newShape then
									if clientsHits[p].shape == clientsUndo[p].newShape then
										clientsHits[p].shape = tmp
									end
									clientsUndo[p].newShape = tmp
								end
							end
							server.clearUndo(p)
							clientsSelectedShape[p] = clientsHits[p].shape
							ClientCall(p, "client.updateSelectedShape", clientsSelectedShape[p])
						else
							clientsSelectedShape[p] = 0
							ClientCall(p, "client.updateSelectedShape", clientsSelectedShape[p])
						end
					end
					server.resetShortTermInput(p)
					stopProcessingClient = true
				end
				
				--Initial press down
				if not stopProcessingClient and canDrawShape and inputPressed and not clientsInputs[p]["uiHover"] then
					if clientsHits[p].hit then
						if clientsUndo[p].available and HasTag(clientsUndo[p].newShape, "creative") then
							local tmp = MergeShape(clientsUndo[p].newShape)
							if tmp ~= clientsUndo[p].newShape then
								if clientsHits[p].shape == clientsUndo[p].newShape then
									clientsHits[p].shape = tmp
								end
								clientsUndo[p].newShape = tmp
							end
						end
						server.clearUndo(p)

						clientsDrawPoint[p] = TransformToLocalPoint(clientsHits[p].ct, clientsHits[p].hitPos)
						clientsDrawStartPos[p] = clientsHits[p].hitPos
						clientsDrawNormal[p] = clientsHits[p].normal
						if HasTag(clientsHits[p].shape, "creative") or clientsInputErase[p] then
							clientsDrawShape[p] = clientsHits[p].shape
							if not clientsInputErase[p] then
								--Make sure shape uses creative mode palette
								CopyShapePalette(clientsBrushShape[p], clientsDrawShape[p])
							end
							ClientCall(p, "client.updateDrawShape", clientsDrawShape[p])
						else
							local body = GetShapeBody(clientsHits[p].shape)
							local bodyTransform = GetBodyTransform(body)
							local shapeTransform = GetShapeLocalTransform(clientsHits[p].shape)
							local newPos = TransformToLocalPoint(bodyTransform, clientsHits[p].hitPos)
							newPos = TransformToLocalPoint(shapeTransform, newPos)
							newPos[1] = math.floor(newPos[1]/VOXEL_SIZE)*VOXEL_SIZE
							newPos[2] = math.floor(newPos[2]/VOXEL_SIZE)*VOXEL_SIZE
							newPos[3] = math.floor(newPos[3]/VOXEL_SIZE)*VOXEL_SIZE
							newPos = TransformToParentPoint(shapeTransform, newPos)
							clientsDrawShape[p] = CreateShape(body, Transform(newPos, shapeTransform.rot), "creativemode.vox")
							if clientsDrawShape[p] == 0 then
								ClientCall(p, "client.updateDrawShape", 0)
								return
							end
							SetTag(clientsDrawShape[p], "creative")
							SetTag(clientsDrawShape[p], "inherittags")
							ClientCall(p, "client.updateDrawShape", clientsDrawShape[p])
						end
						
						clientsOldBodyPos[p] = TransformToLocalPoint(GetBodyTransform(GetShapeBody(
							clientsDrawShape[p])), clientsDrawStartPos[p])
		
						clientsOrgShape[p] = CreateShape(GetShapeBody(clientsDrawShape[p]), 
							GetShapeLocalTransform(clientsDrawShape[p]), clientsDrawShape[p])
						if clientsOrgShape[p] == 0 then
							return
						end
						CopyShapeContent(clientsDrawShape[p], clientsOrgShape[p])
						SetTag(clientsOrgShape[p], "invisible")
						SetTag(clientsDrawShape[p], "unbreakable")
						
						clientsUndo[p].available = true
						clientsUndo[p].newShape = clientsDrawShape[p]
						clientsUndo[p].oldShape = clientsOrgShape[p]
						ClientCall(p, "client.updateUndoAvailible", clientsUndo[p].available)
					end
				end

				if not stopProcessingClient and clientsDrawShape[p] ~= 0 then
					if modeId ~= "shape" and inputDown and clientsLowMemory[p] then
						SetString("hud.notification", "loc@UI_HUD_NOTE_LOW_MEMORY")
					elseif modeId ~= "shape" and inputDown then
						if modeId == "line" or modeId == "extrude" or modeId == "box" then
							if clientsOrgShape[p] ~= 0 then
								CopyShapeContent(clientsOrgShape[p], clientsDrawShape[p])
								SetShapeLocalTransform(clientsDrawShape[p], GetShapeLocalTransform(clientsOrgShape[p]))
							end
						end	
		
						local drawPos = TransformToParentPoint(clientsHits[p].ct, clientsDrawPoint[p])
						if mousePointer then  -- never used, mousePointer are false(nil) ?
							drawPos = VecAdd(clientsHits[p].ct.pos, VecScale(clientsHits[p].dir, VecLength(clientsDrawPoint[p])))
						end
						if inputFollow and clientsHits[p].hit then
							drawPos = VecCopy(clientsHits[p].hitPos)
						end
						if modeId == "extrude" then
							drawPos = getClosestPointRayRay(clientsDrawStartPos[p], clientsDrawNormal[p],
								clientsHits[p].ct.pos, clientsHits[p].dir)
						end
		
						local alignFlag = false
		
						if clientsInputs[p]["last_device"] == UI_DEVICE_GAMEPAD then
							if clientsInputs[p]["zoom"].pressed then
								clientsAlignToggle[p] = not clientsAlignToggle[p]
							end
							alignFlag = clientsAlignToggle[p] and modeId == "line"
						else
							alignFlag = (clientsInputs[p]["ctrl"].down or (touchScreen and clientsFlags[p].gTouchAlignFlag)) 
								and modeId == "line"
						end
		
						local axisAligned = false
						local axis = Vec(0, 1, 0)
						if alignFlag then
							local st = GetShapeWorldTransform(clientsDrawShape[p])
							axis = TransformToLocalVec(st, VecSub(drawPos, clientsDrawStartPos[p]))
							if math.abs(axis[1]) < math.abs(axis[2]) or math.abs(axis[1]) < math.abs(axis[3]) then axis[1] = 0 end
							if math.abs(axis[2]) < math.abs(axis[1]) or math.abs(axis[2]) < math.abs(axis[3]) then axis[2] = 0 end
							if math.abs(axis[3]) < math.abs(axis[1]) or math.abs(axis[3]) < math.abs(axis[2]) then axis[3] = 0 end
							axis = TransformToParentVec(st, VecNormalize(axis));
							clientsAlignToggle[p] = true
							axisAligned = true
						else
							clientsAlignToggle[p] = false
							axisAligned = false
						end
		
						if axisAligned then
							drawPos = getClosestPointRayRay(clientsDrawStartPos[p], axis, clientsHits[p].ct.pos, clientsHits[p].dir)
						end
						
						local coord = getShapeCoord(clientsDrawShape[p], drawPos)
						local startCoord = getShapeCoord(clientsDrawShape[p], clientsDrawStartPos[p])
								
						if clientsInputErase[p] then
							SetBrush(clientsBrushType[p], clientsBrushSize[p], 0)
						else
							if clientsMaterialBrush[p] ~= "" then
								SetBrush(clientsBrushType[p], clientsBrushSize[p], "creativemode.vox", clientsMaterialBrush[p])
							else
								SetBrush(clientsBrushType[p], clientsBrushSize[p], clientsMaterial[p])
							end
						end
						
						if modeId == "line" then
							local canDrawLine = true
							if not clientsInputErase[p] then
								local resized, offset = server.fitShape(clientsDrawShape[p], startCoord, coord, clientsBrushSize[p]/2)
								canDrawLine = resized
								startCoord = VecAdd(startCoord, offset)
								coord = VecAdd(coord, offset)
							end
							if canDrawLine then
								DrawShapeLine(clientsDrawShape[p], startCoord[1], startCoord[2], 
									startCoord[3], coord[1], coord[2], coord[3], false, true)
							end
						elseif modeId == "box" then
							local canDrawBox = true
							if not clientsInputErase[p] then
								local resized, offset = server.fitShape(clientsDrawShape[p], startCoord, coord, 0)
								canDrawBox = resized
								startCoord = VecAdd(startCoord, offset)
								coord = VecAdd(coord, offset)
							end
							if canDrawBox then
								DrawShapeBox(clientsDrawShape[p], startCoord[1], startCoord[2], 
									startCoord[3], coord[1], coord[2], coord[3])
							end
						elseif modeId == "extrude" then
							local st = GetShapeWorldTransform(clientsDrawShape[p])
							local n = TransformToLocalVec(st, clientsDrawNormal[p])
							n[1] = math.floor(n[1]+0.5)
							n[2] = math.floor(n[2]+0.5)
							n[3] = math.floor(n[3]+0.5)
							local steps = math.floor(VecDot(n, VecSub(coord, startCoord)))
							if clientsInputErase[p] then
								if steps > -1 then steps = -1 end
							else
								if steps < 1 then steps = 1 end
							end
							if steps > 0 or (clientsInputErase[p] and steps < 0) then
								local extrudeMode = "color"
								if inputFollow then
									extrudeMode = "geometry"
								end
								local canDrawExtrude = true
								if not clientsInputErase[p] then
									local resized, offset = server.fitShape(clientsDrawShape[p], startCoord, 
										VecAdd(startCoord, VecScale(n, steps)), 0)
									canDrawExtrude = resized
									startCoord = VecAdd(startCoord, offset)
								end
								if canDrawExtrude then
									ExtrudeShape(clientsDrawShape[p], startCoord[1], startCoord[2], 
										startCoord[3], n[1], n[2], n[3], steps, extrudeMode)
								end
							end
						else
							if inputFollow==false or clientsHits[p].hit then
								local oldCoord = getShapeCoord(clientsDrawShape[p], TransformToParentPoint(
									GetBodyTransform(GetShapeBody(clientsDrawShape[p])), clientsOldBodyPos[p]))
								if inputFollow == false or VecLength(VecSub(oldCoord, coord)) < clientsSphereSizes[p] + 5 then
									local canDrawExtrude = true
									if clientsInputErase[p] == false and modeId ~= "paint" then
										local resized, offset = server.fitShape(clientsDrawShape[p], oldCoord, coord, clientsBrushSize[p]/2)
										canDrawExtrude = resized
										oldCoord = VecAdd(oldCoord, offset)
										coord = VecAdd(coord, offset)
									end
									if canDrawExtrude then
										DrawShapeLine(clientsDrawShape[p], oldCoord[1], oldCoord[2], oldCoord[3], coord[1],
											coord[2], coord[3], modeId == "paint", true)
										clientsOldBodyPos[p] = TransformToLocalPoint(
											GetBodyTransform(GetShapeBody(clientsDrawShape[p])), drawPos)
									end
								end
							end
						end
						
						if clientsInputErase[p] and (modeId=="box" or modeId=="line") then
							local t = GetShapeWorldTransform(clientsOrgShape[p])
							t.pos = TransformToParentPoint(t, VecScale(startCoord, VOXEL_SIZE))
							SetBodyTransform(clientsBrush[p], t)
							ClearShape(clientsBrushShape[p])
							TrimShape(clientsBrushShape[p])
							SetShapeLocalTransform(clientsBrushShape[p], Transform())
							local typ = clientsBrushType[p]
							SetBrush(typ, clientsBrushSize[p], clientsMaterial[p])
							local size = VecSub(coord, startCoord)
							if modeId=="box" then
								local resized, offset = server.fitShape(clientsBrushShape[p], Vec(0,0,0), 
									Vec(size[1], size[2], size[3]), 0)
								if resized then
									DrawShapeBox(clientsBrushShape[p], offset[1], offset[2], offset[3], offset[1]+size[1], 
										offset[2]+size[2], offset[3]+size[3])
								end
							else
								local resized, offset = server.fitShape(clientsBrushShape[p], Vec(0,0,0), 
									Vec(size[1], size[2], size[3]), clientsBrushSize[p]/2)
								if resized then
									DrawShapeLine(clientsBrushShape[p], offset[1], offset[2], offset[3], offset[1]+size[1], 
										offset[2]+size[2], offset[3]+size[3], false, true)
								end
							end
							SetTag(clientsBrushShape[p], "invisible")
						end
						
						
						local b = GetShapeBody(clientsDrawShape[p])
						if IsBodyDynamic(b) then
							SetBodyActive(b, true)
						end
					else
						clientsOrgShape[p] = 0
						RemoveTag(clientsDrawShape[p], "unbreakable")
						TrimShape(clientsDrawShape[p])
						clientsDrawShape[p] = 0
						if clientsInputErase[p] and (modeId == "box" or modeId == "line") then
							clientsForceUpdateBrush[p] = true
						end
						ClientCall(p, "client.updateDrawShape", clientsDrawShape[p])
					end
				end

				server.resetShortTermInput(p)
			end
		end
	end
		
	if creativeActive then
		if isServerSide == false then
			local allowGrab = (modeId ~= "paint" and modeId ~= "shape")
			local inputDown = InputDown("usetool") or (allowGrab and InputDown("grab"))
			if pick then
				inputDown = false
				if InputPressed("usetool") then
					local pos = GetCameraTransform().pos
					local mousePosX, mousePosY = UiGetMousePos()
					local dir = UiPixelToWorld(mousePosX, mousePosY)
					QueryRequire("visible")
					local hit, dist, n, shape = QueryRaycast(pos, dir, 1000)
					if hit then
						local p = VecAdd(VecAdd(pos, VecScale(dir, dist)), VecScale(n, -0.05))
						local pickType, pickRed, pickGreen, pickBlue = GetShapeMaterialAtPosition(shape, p)					
						local palette = GetShapePalette(brushShape)
						for i=1, #palette do
							local t,r,g,b = GetShapeMaterial(brushShape, palette[i])
							if r == pickRed and g == pickGreen and b == pickBlue and t == pickType then
								pick = false
								ServerCall("server.pickChanged", pick, GetLocalPlayer())
								materialBrush = ""
								brushType = "sphere"
								material = palette[i]
								ServerCall("server.updateBrushData", "", palette[i], "sphere", GetLocalPlayer())
								return
							end
						end
					end
				end
			end
			
			if PaletteWindow:isVisible() then
				inputDown = false
			end
			
			local ct = GetCameraTransform()
			local dir
			if mousePointer then -- never used, mousePointer are false(nil)
				local mousePosX, mousePosY = UiGetMousePos()
				dir = UiPixelToWorld(mousePosX, mousePosY)
			else
				dir = TransformToParentVec(ct, Vec(0, 0, -1))
			end
	
			QueryRejectBody(brush)
			if drawShape ~= 0 then
				QueryRejectShape(drawShape)
			else
				QueryRequire("physical visible")
			end
	
			local hit, dist, normal, shape = QueryRaycast(ct.pos, dir, MAX_DIST)
			pickShape = shape
			local hitPos = VecAdd(ct.pos, VecScale(dir, dist))
	
			if hit and grid and modeId~="shape" then -- always local?
				local shapeTransform = GetShapeWorldTransform(shape)
				local localPos = TransformToLocalPoint(shapeTransform, VecAdd(hitPos, VecScale(normal, -0.5*VOXEL_SIZE)))
				local localNormal = TransformToLocalVec(shapeTransform, normal)
				for i=1, 3 do
					localPos[i] = (math.floor(localPos[i]/VOXEL_SIZE)+0.5)*VOXEL_SIZE
				end
				localPos = VecAdd(localPos, VecScale(localNormal, VOXEL_SIZE*0.5))
				local t = Transform(localPos)
				if math.abs(localNormal[1]) > 0.5 then
					t.rot = QuatEuler(0, 90, 0)
				elseif math.abs(localNormal[2]) > 0.5 then
					t.rot = QuatEuler(90, 0, 0)
				end
				t = TransformToParentTransform(shapeTransform, t)
				DrawSprite(square, t, 0.1, 0.1, 1, 0, 0, 0.25)
			end
	
			if InputDown("shift") or modeId == "extrude" or modeId == "paint" then
				hitPos = VecAdd(hitPos, VecScale(normal, -0.5*VOXEL_SIZE))
			else
				hitPos = VecAdd(hitPos, VecScale(normal, 0.5*VOXEL_SIZE))
			end

			local showBrush = (hit and (drawShape==0 or inputErase))
			if modeId == "extrude" or modeId == "shape" or pick then showBrush = false end
			if (modeId == "box" or modeId == "line") and drawShape ~= 0 and inputErase then showBrush = false end
			if grid and (modeId == "box" or brushSize==1) then showBrush = false end
			if modeId == "paint" then showBrush = shape ~= 0 and HasTag(shape, "creative") end
			if InputDown("m") then showBrush = false end

			if showBrush and inputErase then
				DrawBodyOutline(brush,1,1,1,1)
			end
			
			if drawShape ~= 0 and modeId ~= "shape" and inputDown and lowMemory ~= true then
				if inputErase and (modeId=="box" or modeId=="line") then
					DrawBodyOutline(brush,1,1,1,1)
				end
			end

			hitData = {hit = hit, dist = dist, normal = normal, shape = shape, hitPos = hitPos, ct = ct, dir = dir}
			ServerCall("server.changeHitData", hitData, GetLocalPlayer())

			if modeId == "shape" and selectedShape ~= 0 then
				if selectMove then
					if selectTouching ~= 0 then
						DrawShapeOutline(selectedShape, 0,0,1,1)
					end
				else
					DrawShapeOutline(selectedShape, 1,1,1,0.5)
				end
			end

			canDraw = false
			if shape ~= 0 then
				if modeId=="extrude" or modeId=="shape" or modeId=="paint" or pick then
					if shape~=0 and HasTag(shape, "creative") then
						canDraw = true
					end
				else
					canDraw = true
				end
			end

			if modeId == "shape" and not uiHover and not saveDialog then
				if selectedShape ~= 0 then
					-- save action
					local saveFlag = false
					if LastInputDevice() == UI_DEVICE_GAMEPAD then
						saveFlag = InputPressed("tool_group_next") 
					else
						saveFlag = (InputDown("ctrl") and InputPressed("S")) or (isTouchScreen and InputPressed("tool_group_next"))
					end
					
					if saveFlag and shape == selectedShape and not IsMultiplayer() then
						SaveDialogWindow:setText(GetTagValue(selectedShape, "creative"))
						showSaveRequest = true
					end
				end
			end

			if drawShape ~= 0 then
				local prevMem = lowMemory
				lowMemory = GetBool("game.lowmemory")
				if lowMemory ~= prevMem then
					ServerCall("server.changeLowMemory", lowMemory, GetLocalPlayer())
				end
				if modeId ~= "shape" and inputDown and lowMemory then
					SetString("hud.notification", "loc@UI_HUD_NOTE_LOW_MEMORY")
				end
			end
		end
	end
end

function server.tick()
	tick_func(true)
end

function client.tick()
	tick_func(false)
end

gToolSelectAlpha = 0
function drawTool()
	UiPush()
		UiTranslate(0, UiHeight())
	
		UiAlign("top left")
		
		local currentTool = modeId
		if not gSelectedTool then
			gSelectedTool = currentTool
			gSelectedToolFlash = 1
			gSelectedToolGroup = 0
		else
			if gSelectedTool ~= currentTool then
				gSelectedTool = currentTool
				gSelectedToolFlash = 1
				SetValue("gSelectedToolFlash", 0, "easeout", 0.3)
			end
		end
		
		if InputValue("mousewheel") ~= 0 then
			gSelectedToolGroup = 0
		end
		for i=1,6 do
			if InputDown(""..i) then
				gSelectedToolGroup = i
			end
		end

		local groupName = {"Basic", "Modify", "Misc"}

		if gToolSelectAlpha == 0 and toolSelect then SetValue("gToolSelectAlpha", 1, "easeout", 0.25) end
		if gToolSelectAlpha == 1 and not toolSelect then SetValue("gToolSelectAlpha", 0, "easein", 0.25) end
		if gToolSelectAlpha > 0 then
			UiPush()
				UiColorFilter(1,1,1, gToolSelectAlpha)

				UiScale(1, gToolSelectAlpha)
				local w = 200
				local windowToolWidth = 238
				local toolSelectWidth = gToolSelectWidth
				local groupIdFrameWidth = 32
				gToolSelectWidth = 0
				UiTranslate(16,0)
				for g=1, #groupName do
					local empty = true
					UiPush()
						local offset = not IsRunningOnPC() and not IsRunningOnMac() and groupIdFrameWidth + 15 or 0
						UiTranslate(0, -106 - 15 + offset)
						UiTranslate(UiCenter() - toolSelectWidth / 2 + windowToolWidth + 20, 0)

						local toolList = {}
						for i=1, #modeList do
							if modeList[i].group==g then				
								toolList[#toolList+1] = modeList[i]
							end
						end

						--table.sort(toolList, function(a, b) return a.index < b.index end)
						
						if #toolList > 5 then
							local current = 1
							for i=1, #toolList do
								if currentTool == toolList[i].id then
									current = i
								end
							end
							if current < gToolGroupScrollPos[g]+2 then
								gToolGroupScrollPos[g] = math.max(1, gToolGroupScrollPos[g] - 1)
							end
							if current > gToolGroupScrollPos[g]+2 then
								gToolGroupScrollPos[g] = math.min(#toolList-4, gToolGroupScrollPos[g] + 1)
							end
						else
							gToolGroupScrollPos[g] = 1
						end
						
						Ui:BoldFont(22)
						UiAlign("center")
						UiTextAlignment("center")
						UiWordWrap(windowToolWidth)

						local toolItemWidth = 270
						local toolItemHeight = 38
						
						UiPush()
							local groupNumberPos = -106 - groupIdFrameWidth
							UiTranslate(-0.5 * toolItemWidth, -6.5 * toolItemHeight + (#toolList > 5 and 10 or 0))
							UiWindow(toolItemWidth, 5.5 * toolItemHeight, #toolList > 5)
							UiTranslateToScreenBottomEdge(0, groupNumberPos + 20)
							if #toolList > 5 then UiTranslate(0, (#toolList - 5)*toolItemHeight + 4) end
							local diff = gToolGroupScrollPos[g] - gToolGroupScrollSmooth[g]
							gToolGroupScrollSmooth[g] = gToolGroupScrollSmooth[g] + diff * 0.2
							UiTranslate(0.5 * toolItemWidth, -toolItemHeight*(gToolGroupScrollSmooth[g]-1))
							for i=#toolList, 1,-1 do

								local id = toolList[i].id

								local key = toolList[i].name
								local name = key
								if HasTranslationByKey(key) then
									name = GetTranslatedStringByKey(key)
								end

								local nameWidth, nameHeight, nameOffsetX, nameOffsetY = UiGetTextSize(name)
								toolItemHeight = nameHeight + 15
								UiTranslate(0, -toolItemHeight)
								if nameWidth > windowToolWidth then
									windowToolWidth = nameWidth
								end
								UiPush()
									if id == currentTool then
										UiTranslate(-0.75 * windowToolWidth, -0.75 * toolItemHeight)
										UiClipRect(1.5 * windowToolWidth, 1.5 * toolItemHeight)
										UiTranslate(0.75 * windowToolWidth, 0.75 * toolItemHeight)
										UiTranslate(0, -5)
										UiScale(1+gSelectedToolFlash*0.4)
										UiTranslate(0, 5)
										UiPush()
											UiTranslate(0, -nameHeight - 15/2)
											UiColor(0,0,0,0.4)
											UiImageBox("ui/common/box-solid-10.png", windowToolWidth, toolItemHeight, 10, 10)
										UiPop()
										UiColor(1,1,0.5,1)
									else
										if g ~= gSelectedToolGroup then
											UiColorFilter(1, 1, 1, 0.6)
										end
										UiColor(1,1,1)
									end
									UiAlign("center bottom")
									UiText(name)
								UiPop()
							end
							w = windowToolWidth + 20
						UiPop()
					UiPop()
					if #toolList > 0 then
						empty = false
						UiPush()
							if IsRunningOnPC() or IsRunningOnMac() then
								if g ~= gSelectedToolGroup then
									UiColorFilter(1, 1, 1, 0.6)
								end
								UiTranslate(0, groupNumberPos)
								UiTranslate(UiCenter()-toolSelectWidth/2 + windowToolWidth + 20, 0)
								UiAlign("center")
								UiTextAlignment("center")
								UiTranslate(-toolItemWidth/2, 0)
								UiImageBox("ui/common/box-solid-6.png", groupIdFrameWidth, groupIdFrameWidth, 6, 6)
								UiColorFilter(1,1,1,1)
								UiColor(0,0,0)
								UiTranslate(0, 24)
								UiWordWrap(groupIdFrameWidth)
								Ui:BoldFont(22)
								UiText(tostring(g))
							end
						UiPop()
					end
					if not empty then
						UiTranslate(w + 20, 0)
						gToolSelectWidth = gToolSelectWidth + w + 20
					end
				end
			UiPop()
		end

		UiTranslate(UiCenter(), LastInputDevice() ~= UI_DEVICE_TOUCHSCREEN and -20 or -50)

		UiFont("bold.ttf", 26)
		UiAlign("center")
		local modeLocName = modeList[modeIndex].name
		if pick then
			UiText("loc@UI_CREATIVE_PICK_MATERIAL_UPPERCASE")
		else
			if modeLocName then
				UiText(GetTranslatedStringByKey(modeLocName.."_UPPERCASE"))
			end
			UiTranslate(0, -42)
			if modeId ~= "shape" then
				local t,r,g,b = GetShapeMaterial(brushShape, material)
				if material == 255 then
					if materialBrush == "foliage" then t,r,g,b = "foliage",0.3,0.6,0.3 end
					if materialBrush == "brick" then t,r,g,b = "brick",0.6,0.3,0.2 end
				end
				UiAlign("center middle")
				UiColor(1,1,1)
				UiImageBox("ui/common/box-solid-6.png", 64, 26, 6, 6)
				UiColor(r,g,b)
				UiImageBox("ui/common/box-solid-6.png", 60, 22, 6, 6)

				if LastInputDevice() == UI_DEVICE_TOUCHSCREEN and t ~= "" then
					UiPush()
						UiTranslate(0, -26)
						UiAlign("center")
						UiColor(1, 1, 1)
						UiText(GetTranslatedStringByKey("UI_CREATIVE_"..string.upper(t)))
					UiPop()
				end
			end
		end

		if LastInputDevice() == UI_DEVICE_TOUCHSCREEN then
			UiAlign("center middle")
			local touchToolSelectSwitchedNow = false
			local switchModeTouchableHeight = 150
			local switchModeTouchableWidth = 250
			if UiWasScreenTouchCompletedWithoutLeavingRect(switchModeTouchableWidth, switchModeTouchableHeight) then
				localFlags.gTouchToolSelectFlag = not localFlags.gTouchToolSelectFlag
				ServerCall("server.flagChanged", localFlags, GetLocalPlayer())
				touchToolSelectSwitchedNow = true
			end

			if localFlags.gTouchToolSelectFlag then
				UiTranslateToScreenBottomEdge(0, 0)
				local scale = math.max(UiCanvasSize().w / 2360, UiCanvasSize().h / 1640)
				UiScale(scale)
				UiTranslate(0, -240)
				UiFont("bold.ttf", 50)

				local buttonWidth = 280
				local buttonHeight = 72
				local buttonPadding = 32
				local buttonSpacing = 16
				for i=1,#modeList do
					local w, _ = UiMeasureText(0, modeList[i].name)
					buttonWidth = math.max(buttonWidth, w + 2 * buttonPadding)
				end
				local ncols = 2
				local nrows = math.ceil(#modeList / ncols)
				local windowWidth = buttonWidth * ncols + buttonSpacing * (ncols - 1)
				local windowHeight = buttonHeight * nrows + buttonSpacing * (nrows - 1)
				UiPush()
					UiTranslate(-windowWidth / 2, -windowHeight)
					UiAlign("top left")
					UiWindow(windowWidth, windowHeight)
					for i=1,#modeList do
						UiPush()
							local icol = math.ceil(i / nrows) - 1
							local irow = (i - 1) % nrows
							UiTranslate((buttonWidth + buttonSpacing) * icol, (buttonHeight + buttonSpacing) * irow)
							UiTranslate(buttonWidth / 2, buttonHeight / 2)
							UiAlign("center middle")
							local touchId = UiGetScreenTouchIdStartedAndContinuedInRect(buttonWidth, buttonHeight)
							if touchId ~= 0 then
								UiSetScreenTouchIdHandled(touchId)
								UiTouchPressDefaultColorFilter()
								if modeList[i].id ~= currentTool then
									UiColor(0.0, 0.0, 0.0, 0.4)
									UiImageBox("ui/common/box-solid-10.png", buttonWidth, buttonHeight, 10, 10)
								end
							elseif UiWasScreenTouchCompletedWithoutLeavingRect(buttonWidth, buttonHeight) then
								modeIndex = i
								modeId = modeList[modeIndex].id
								ServerCall("server.setModeIndex", modeIndex, GetLocalPlayer())
								selectedShape = 0
								ServerCall("server.resetSelectedShape", GetLocalPlayer())
								localFlags.gTouchToolSelectFlag = false
								ServerCall("server.flagChanged", localFlags, GetLocalPlayer())
							end
							if modeList[i].id == currentTool then
								UiColor(0.0, 0.0, 0.0, 0.4)
								UiImageBox("ui/common/box-solid-10.png", buttonWidth, buttonHeight, 10, 10)
								Ui.Color(Ui.Style.Color.Yellow)
							else
								UiColor(1.0, 1.0, 1.0, 1.0)
							end
							UiText(modeList[i].name)
						UiPop()
					end
					local hasWindowTouchId = UiWasScreenTouchCompletedWithoutLeavingRect(UiWidth(), UiHeight())
					UiTranslateToScreenTopEdge(0, 0)
					UiTranslateToScreenLeftEdge(0, 0)
					local contextScaleX, contextScaleY = UiGetScale()
					local hasAnyTouchId = UiWasScreenTouchCompletedWithoutLeavingRect(UiCanvasSize().w / contextScaleX, UiCanvasSize().h / contextScaleY)
					if hasAnyTouchId and not hasWindowTouchId and not touchToolSelectSwitchedNow then
						localFlags.gTouchToolSelectFlag = false
						ServerCall("server.flagChanged", localFlags, GetLocalPlayer())
					end
				UiPop()
			end
		end
	UiPop()
end

EventMonitor = Ui.makeLazy(Ui.Window)
{
	id = "eventMonitor",
	x = 0,
	y = 0,
	w = 1920,
	h = 1080,
	animator = {playTime = 0},
	interactable = false,
	modal = false,
	blur = false,
	-------------------------------------
	signal = {
		onLogicUpdate = 0,
		onDeviceChanged = 1,
		onKeyPressed = 2,
		onButtonPressed = 3
	},
	-------------------------------------
	onCreate = function(self)
		self:show(true)
	end,
	onDraw = function(self)
	end,
	onLogicUpdate = function(self)
		self:emit(self.signal.onLogicUpdate)

		local currentDevice = LastInputDevice()
		if currentDevice ~= self.lastDevice then
			self:emit(self.signal.onDeviceChanged, currentDevice)
			self.lastDevice = currentDevice
			if currentDevice == UI_DEVICE_GAMEPAD then
				self.isGamepad = true
			elseif currentDevice == UI_DEVICE_MOUSE or currentDevice == UI_DEVICE_TOUCHSCREEN then
				self.isGamepad = false
			end
			if currentDevice == UI_DEVICE_TOUCHSCREEN then
				self.isTouchScreen = true
			elseif currentDevice == UI_DEVICE_MOUSE or currentDevice == UI_DEVICE_GAMEPAD then
				self.isTouchScreen = false
			end
		end
		-- only if creativemode is active
		if creativeActive then
			if self.lastDevice == UI_DEVICE_GAMEPAD then
				self.isGamepad = true
				UiSetCursorState(UI_CURSOR_HIDE_AND_LOCK)	
			elseif self.lastDevice == UI_DEVICE_MOUSE or self.lastDevice == UI_DEVICE_TOUCHSCREEN then
				self.isGamepad = false
			end
			if self.lastDevice == UI_DEVICE_TOUCHSCREEN then
				self.isTouchScreen = true
			elseif self.lastDevice == UI_DEVICE_MOUSE or self.lastDevice == UI_DEVICE_GAMEPAD then
				self.isTouchScreen = false
			end
		end
	end,
	Ui.Frame{Ui.Text{id = "fakeobject",visible = false}}
}

local ico = {}
ico.__index = function(_, key)
	local ico = Ui.ActionIcons[key]
	ico.style = "white"
	return ico
end
setmetatable(ico, ico)

local iconsData = {
	pc = {
		wheel = ico.wheel,
		alt = ico.alt,
		space = ico.space,
		lmb = ico.lmb,
		rmb = ico.rmb,
		ctrl = ico.ctrl,
		shift = ico.shift,
		del = ico.del,
	},
	gamepad = {
		player = {}
	},
}

setmetatable(iconsData.pc, {
	__index = function(_,key)
		return ico["key:"..key]
	end
})

setmetatable(iconsData.gamepad, {
        __index = function(_, key)
            return ico["player"..":"..key]
        end
    })

local function getIcon(device, key)
    if iconsData[device] then
        return iconsData[device][key]
    end
	return nil
end
local deviceIndex = {
    __index = function(table, key)
        return getIcon(table.device, key)
    end
}

local icons = {
    __index = function(_, device)
        if device == 'pc' or device == 'gamepad' then
            return setmetatable({device = device}, deviceIndex)
        end
        return nil
    end
}

setmetatable(icons, icons)
function binding(t)
	local ico = {}
	setmetatable(ico,
		{
			__index = function(_, key)
				return LastInputDevice() == UI_DEVICE_GAMEPAD and t.gamepad[key] or t.pc[key]
			end
		}
	)
	ico.id = "ico"
	local icons = Ui.Frame
	{
		id = "icons",
		ico,
		onCreate = function(self)
			self.getSize = function(self)
				self.w, self.h = ico:getSize()
				return self.w, self.h
			end
		end,
	}
	local layout = Ui.VerticalLayout
	{
		onCreate = function(self)
			self.icons = self:findById("icons")
			self.spacer = self:findById("spacer")

			local originalGetSize = self.getSize
			self.getSize = function(self)
				self.w, self.h = originalGetSize(self)
				local child = self.children[1]
				return child.w, child.h
			end
		end,
		Ui.HorizontalLayout
		{
			alignment = Ui.ContentLayout.Vertical.Middle,
			padding = 10,
			Ui.Frame
			{
				w = 0,
				h = 0,
				id = "spacer",
			},
			icons,
			Ui.Text
			{
				colorFilter = {1,1,1,0.5},
				text = t.text,
			}
		}
	}
	t.draw = function(self)
		layout:draw()
	end
	t.getSize = function(self)
		layout.icons.ico = LastInputDevice() == UI_DEVICE_GAMEPAD and t.gamepad or t.pc
		self.w, self.h = layout:getSize()
		return self.w, self.h
	end
	t.setIconsWidth = function(self, w)
		layout.spacer.w = w - icons:getSize()
	end
	t.getIconsWidth = function(self)
		return icons:getSize()
	end
    return t
end


actionMap = Ui.makeLazyCall(
    function()
        return
        {
        	up_down = binding{
        		pc = icons.pc.Q / icons.pc.Z,
        		gamepad = icons.gamepad.flashlight / icons.gamepad.jump,
        		text = "loc@UI_CREATIVE_UP_DOWN"
        	},
        	brush_size_1 = binding{
        		pc = icons.pc.wheel,
        		gamepad = icons.gamepad.tool_group_prev / icons.gamepad.tool_group_next,
        		text = "loc@UI_CREATIVE_BRUSH_SIZE"
        	},
        	brush_size_2 = binding{
        		pc = icons.pc.alt + icons.pc.wheel,
        		gamepad = icons.gamepad.tool_group_prev / icons.gamepad.tool_group_next,
        		text = "loc@UI_CREATIVE_BRUSH_SIZE"
        	},
        	palette = binding{
        		pc = icons.pc.space,
        		gamepad = icons.gamepad.interact,
        		text = "loc@UI_CREATIVE_PALETTE"
        	},
        	paint_tool = binding{
        		pc = icons.pc.lmb,
        		gamepad = icons.gamepad.usetool,
        		text = "loc@UI_TEXT_TOOL_PAINT"
        	},
        	creative_free = binding{
        		pc = icons.pc.lmb,
        		gamepad = icons.gamepad.usetool,
        		text = "loc@UI_CREATIVE_FREE"
        	},
        	creative_projected = binding{
        		pc = icons.pc.rmb,
        		gamepad = icons.gamepad.grab,
        		text = "loc@UI_CREATIVE_PROJECTED"
        	},
        	creative_align = binding{
        		pc = icons.pc.ctrl,
        		gamepad = icons.gamepad.zoom,
        		text = "loc@UI_CREATIVE_ALIGN"
        	},
        	creative_by_color = binding{
        		pc = icons.pc.lmb,
        		gamepad = icons.gamepad.usetool,
        		text = "loc@UI_CREATIVE_BY_COLOR"
        	},
        	creative_by_geometry = binding{
        		pc = icons.pc.rmb,
        		gamepad = icons.gamepad.grab,
        		text = "loc@UI_CREATIVE_BY_GEOMETRY"
        	},
        	creative_select = binding{
        		pc = icons.pc.lmb,
        		gamepad = icons.gamepad.usetool,
        		text = "loc@UI_CREATIVE_SELECT"
        	},
        	creative_pitch = binding {
        		pc = icons.pc.wheel,
        		gamepad = icons.gamepad.cameray,
        		text = "loc@UI_CREATIVE_PITCH"
        	},
        	creative_roll = binding{
        		pc = icons.pc.shift + icons.pc.wheel,
        		gamepad = Ui.Object:new{},
        		text = "loc@UI_CREATIVE_ROLL"
        	},
        	creative_yaw = binding{
        		pc = Ui.Object:new{},
        		gamepad = icons.gamepad.camerax,
        		text = "loc@UI_CREATIVE_YAW"
        	},
        	creative_move = binding{
        		pc = icons.pc.lmb,
        		gamepad = icons.gamepad.usetool,
        		text = "loc@UI_CREATIVE_MOVE"
        	},
        	creative_clone = binding{
        		pc = icons.pc.ctrl,
        		gamepad = icons.gamepad.grab,
        		text = "loc@UI_CREATIVE_CLONE"
        	},
        	creative_save = binding{
        		pc = icons.pc.ctrl + icons.pc.S,
        		gamepad = icons.gamepad.tool_group_next,
        		text = "loc@UI_CREATIVE_SAVE"
        	},
        	creative_delete = binding{
        		pc = icons.pc.del,
        		gamepad = icons.gamepad.crouch,
        		text = "loc@UI_CREATIVE_DELETE"
        	},
        	creative_erase = binding{
        		pc = icons.pc.shift,
        		gamepad = icons.gamepad.crouch,
        		text = "loc@UI_CREATIVE_ERASE",
        	},
        	creative_draw = binding{
        		pc = icons.pc.shift,
        		gamepad = icons.gamepad.crouch,
        		text = "loc@UI_TEXT_TOOL_DRAW",
        	},
        	creative_rotate_shape_toggle = binding{
        		pc = icons.pc.shift,
        		gamepad = icons.gamepad.zoom,
        		text = "loc@UI_CREATIVE_ROTATE_SHAPE"
        	},
        	creative_rotate_camera_toggle = binding{
        		pc = icons.pc.shift,
        		gamepad = icons.gamepad.zoom,
        		text = "loc@UI_CREATIVE_CAMERA_TOGGLE"
        	},
        	back = binding{
        		pc = icons.pc.Esc,
        		gamepad = icons.gamepad.crouch,
        		text = "loc@UI_BACK"
        	}
        }
    end)


HintsWindow = Ui.makeLazy(Ui.Window)
{
	id = "hintsWindow",
	w = 1920,
	h = 1080,
	interactable = false,
	animator = {playTime = 0.0},
	blur = false,
	onCreate = function(self)
		self:inject{
			"mainFrame",
		}
	end,
	onDraw = function(self)
		self.mainFrame:prepare()
	end,
	Ui.Frame
	{
		w = 1920,
		h = 1080,
		id = "mainFrame",
		onCreate = function(self)
			self:inject{
				"drawer",
			}
		end,
		onPreDraw = function(self)
			self.isGamepad = LastInputDevice() == UI_DEVICE_GAMEPAD
		end,
		prepare = function(self)
			self.drawer:buildList()
			self.drawer.dryrun = true
			self.drawer:draw()
			self.drawer.dryrun = false
			local w = self.drawer.w + 10
			local h = self.drawer.h

			self.x = UiCanvasSize().w - w - 30
			self.y = UiHeight() - h  - 30
		end,
		Ui.ImageBox {
			id = "background",
			path = "ui/common/box-solid-6.png",
			w = 40,
			h = 40,
			border = {width = 6, height = 6},
			color = {0,0,0,0.5},

			onPreDraw = function (self)
				self.w = self.parent.drawer.w + 10
				self.h = self.parent.drawer.h
			end
		},
		Ui.Object:new
		{
			id = "drawer",
			hints = {},
			dryrun = false,
			buildList = function(self)
				local hints = {}
				
				local am = actionMap
				if PaletteWindow:isVisible() then
					hints[#hints+1] = am.back
				else	
					if hotKey and hotKey ~= "" then
						--hints[#hints+1] = keybind("loc@UI_CREATIVE_SHORTCUT")
					else
						hints[#hints+1] = am.up_down
						hints[#hints+1] = am.palette
				
						if modeId == "draw" or modeId == "line" or modeId == "paint" then
							if drawShape ~= 0 then
								hints[#hints+1] = am.brush_size_1
							else
								hints[#hints+1] = am.brush_size_2
							end
						end
						if modeId == "paint" then
							hints[#hints+1] = am.paint_tool
						end
						if modeId == "draw" or modeId == "line" or modeId == "box" then
							hints[#hints+1] = am.creative_free
							hints[#hints+1] = am.creative_projected
						end
						if modeId == "line" then
							hints[#hints+1] = am.creative_align
						end
						if modeId == "extrude" then
							hints[#hints+1] = am.creative_by_color
							hints[#hints+1] = am.creative_by_geometry
						end
						if modeId == "shape" then
							if selectedShape == 0 then
								hints[#hints+1] = am.creative_select
							else
								
								if selectMove  then
									if self.parent.isGamepad then
										if gGamepadRotateToggle then
											hints[#hints+1] = am.creative_rotate_camera_toggle
											hints[#hints+1] = am.creative_pitch
											hints[#hints+1] = am.creative_yaw
										else
											hints[#hints+1] = am.creative_rotate_shape_toggle
										end
									else
										hints[#hints+1] = am.creative_pitch
										hints[#hints+1] = am.creative_roll
									end
								end
								hints[#hints+1] = am.creative_move
								hints[#hints+1] = am.creative_clone
								if not IsMultiplayer() then
									hints[#hints+1] = am.creative_save
								end
								hints[#hints+1] = am.creative_delete
							end
						end
						if modeId ~= "paint" and modeId ~= "shape" then
							hints[#hints+1] = ((not isGamepad) or (not inputErase)) and am.creative_erase or am.creative_draw
						end
					end
				end
				self.hints = hints
			end,
			draw = function(self)
				local hints = self.hints
				UiPush()
					local icoSize = 42;
					local iconsWidth = 0
					local paddingY = 10
					local nY = 10
					local function drawFrame()
						UiBeginFrame()
						UiTranslate(0, paddingY)
						local rowWidth =  0
						for i = 1, 2 do
							UiPush()
							UiColorFilter(1,1,1, i == 2 and not self.dryrun and 1 or 0)
							for i=1, #hints do
								local hint = hints[i]
								rowWidth = math.max(rowWidth, hint:getSize())
								local iconWidth = hint:getIconsWidth()
								iconsWidth = math.max(iconsWidth, iconWidth)
								hint:draw()
								UiTranslate(0, icoSize + nY)
							end
							for i=1, #hints do
								hints[i]:setIconsWidth(iconsWidth)
							end
							UiPop()
						end
						UiEndFrame()
						return rowWidth, #hints*(icoSize + nY) + 2 * paddingY - nY
					end

					
					UiPush()
						UiColorFilter(0,0,0,0)
						self.w, self.h = drawFrame()
					UiPop()
					if not self.dryrun then
						drawFrame()
					end
				UiPop()
			end
		},
	},
}

Ui.Screen = Ui.makeLazyCall(
    function()
        local screen = Ui.Object:new{
            onCreate = function(self)
                local canvas = UiSafeCanvasSize()
                self.w, self.h = canvas.w, canvas.h
                self.center = self.w / 2
                self.middle = self.h / 2
            end
        }

        return screen
    end)


local CMButton = Teardown.GenericButton
local CMColumn = Ui.VerticalLayout
local CMRow = Ui.HorizontalLayout

local saveDialogButton = function(obj)
	return CMButton{
		w = 180,
		h = 42,
		_update = function(self)
			self.textOnly = isGamepad
			self.ignoreNavigation = isGamepad
		end,
	}:new(obj)
end

SaveDialogWindow = Ui.makeLazy(Ui.Window)
{
	id = "saveDialog",
	x = 0,
	y = 0,
	w = 580,
	h = 266,
	interactable = true,
	modal = true,
	animator = {playTime =  0.25},
	blur = true,
	allowHide = true,
	clip = false,

	Show = function(self, flag)
		self.tasks:push(function()
			self:show(flag)
		end)
	end,
	Hide = function(self, flag)
		self.tasks:push(function()
			self:hide()
		end)
	end,

	onClose = function(self)
		saveDialog = false
		ServerCall("server.saveDialogBlocker", saveDialog, GetLocalPlayer())
	end,

	onShow = function(self)
		saveDialog = true
		ServerCall("server.saveDialogBlocker", saveDialog, GetLocalPlayer())
	end,

	onDraw = function(self)
        local canvas = UiCanvasSize()
        local safeCanvas = UiSafeCanvasSize()
        self.x = (safeCanvas.w - self.w) / 2 + (canvas.w - safeCanvas.w) / 2
        self.y = (safeCanvas.h - self.h) / 2 + (canvas.h - safeCanvas.h) / 2
		isGamepad = LastInputDevice() == UI_DEVICE_GAMEPAD
		self.writeBtn.visible = isGamepad
		self.saveBtn.visible = not isGamepad or not self.textInput:empty()
		self.cancelBtn:update()
		self.writeBtn:update()
		self.saveBtn:update()
	end,


	onCreate = function(self)
		self:inject{
			"cancelBtn",
			"saveBtn",
			"writeBtn",
			"textInput"
		}
		self.saveBtn.textInput = self.textInput
		self.writeBtn.textInput = self.textInput
	end,

	setText = function(self, text)
		self.textInput:setText(text)
	end,
	getText = function(self)
		return self.textInput:getText()
	end,

    Ui.Rect
    {
        resizeToParent = true,
        cornerRadius = 10,
        color = { 0, 0, 0, 0.75 }
    },

	Ui.Frame
	{
		id = "mainFrame",

		onCreate = function(self)
			self.w = SaveDialogWindow.w
			self.h = SaveDialogWindow.h
		end,

		padding = {top = 30, bottom = 30},

		Ui.VerticalLayout
		{
			id = "verticalLayout",
			hAlign = Ui.ContentLayout.Horizontal.Center,
			alignment = Ui.ContentLayout.Horizontal.Center,
			padding = 30,

			Ui.Text {
				font = {"bold.ttf", 30},
				text = "loc@UI_CREATIVE_SAVE_SHAPE_DIALOG_CAPTION"
			},
			Ui.TextInput
			{
				id = "textInput",
				w = 430,
				h = 42,
				placeholder = {text = "loc@UI_TEXT_NAME"},
				focus = true,
				margin = {bottom = 30},

				input = 
				{ 
					w = 370,
					h = 42,
				},
			},
			CMRow
			{
				id = "buttons",
				hAlign = Ui.ContentLayout.Horizontal.Center,
				alignment = Ui.ContentLayout.Horizontal.Center,
				padding = 20,
				saveDialogButton
				{
					id = "cancelBtn",
					loc = Ui.loc"UI_BUTTON_CANCEL",
					ico = "[[menu:menu_cancel;iconsize=42,42]]",
					colorFilter = {1,1,1,0.8},
					update = function(self)
						self:_update()
						self.text = self.loc:translate()
						if isGamepad then
							self.text = self.ico..self.text	
						end
					end,
					onPressed = function(self)
						SaveDialogWindow:Hide()
					end
				},
				saveDialogButton
				{
					id = "writeBtn",
					text = "Write name",
					colorFilter = {1,1,1,0.8},
					button = "menu_accept",
					ico = "[[mmb;iconsize=42,42]]",
					loc = nil,
					onCreate = function(self)
						self.change_name = Ui.loc"UI_CREATIVE_SAVE_SHAPE_DIALOG_CHANGE_NAME"
						self.write_name = Ui.loc"UI_CREATIVE_SAVE_SHAPE_DIALOG_WRITE_NAME"
					end,
					update = function(self)
						self:_update()
						if isGamepad then
							local text = self.write_name
							if UiGetSymbolsCount(self.textInput:getText()) ~= 0 then
								text = self.change_name
							end
							self.text = self.ico..text:translate()
						end
					end,
				},
				saveDialogButton
				{
					id = "saveBtn",
					text = "loc@UI_CREATIVE_SAVE",
					loc = Ui.loc"UI_CREATIVE_SAVE",
					ico = "[[menu:interact;iconsize=42,42]]",
					colorFilter = {1,1,1,0.8},
					button = "interact",
					update = function(self)
						self:_update()
						self.text = self.loc:translate()
						if isGamepad then
							self.text = self.ico..self.text
							self.button = "interact"	
						else
							self.button = ""
						end

						self.disabled = UiGetSymbolsCount(self.textInput:getText()) == 0
					end,
					onPressed = function(self)
						local saveName = self.textInput:getText()
                        ServerCall("server.setTag", selectedShape, "creative", saveName)
						local success, err = SaveShape(selectedShape, saveName)
						if not success then
							if err == "no_space" then
								SetString("hud.notification", "loc@TEXT_NOT_ENOUGH_MEMORY")
							elseif err == "invalid_name" then
								SetString("hud.notification", "loc@TEXT_INVALID_NAME")
							end
						end
						SaveDialogWindow:Hide()
					end

				},

			},
		}
	}
}

function server.setTag(shape, tag, name)
    SetTag(shape, tag, name)
end

function drawCreativeTouchControls()
	if not PaletteWindow.isClosed or not SaveDialogWindow.isClosed then
		return
	end
	if not PaletteWindow.animator.isFinished or not SaveDialogWindow.animator.isFinished then
		return
	end

	local scale = math.max(UiCanvasSize().w / 2360, UiCanvasSize().h / 1640)
	UiPush()
		UiDrawJoystickTouchControl(true, true)

		UiPush()
			UiTranslateToScreenRightEdge(0, 0)
			UiTranslateToScreenTopEdge(0, 0)
			UiScale(scale)
			UiTranslate(0, 135)

			-- Close button
			local closeSize = 150.0
			UiTranslate(-60 - closeSize, 0)
			UiAlign("left middle")
			local closeTouchId = UiGetScreenTouchIdStartedAndContinuedInCircle(closeSize / 2.0)
			if closeTouchId ~= 0 then
				UiTouchPressDefaultColorFilter()
				UiSetScreenTouchIdHandled(closeTouchId)
			elseif UiWasScreenTouchCompletedWithoutLeavingCircle(closeSize / 2.0) then
				ServerCall("server.quitMode", GetLocalPlayer())
				client.quit()
			end
			UiColor(1.0, 1.0, 1.0, 1.0)
			UiImageBox("ui/hud/touch/close.png", closeSize, closeSize, 0, 0)

			-- Palette button
			local paletteSize = 150.0
			UiTranslate(-60 - paletteSize, 0)
			UiAlign("left middle")
			local paletteTouchId = UiGetScreenTouchIdStartedAndContinuedInCircle(paletteSize / 2.0)
			if paletteTouchId ~= 0 then
				UiTouchPressDefaultColorFilter()
				UiSetScreenTouchIdHandled(paletteTouchId)
			elseif UiWasScreenTouchCompletedWithoutLeavingCircle(paletteSize / 2.0) then
				PaletteWindow:Show()
			end
			UiColor(1.0, 1.0, 1.0, 1.0)
			UiImageBox("ui/hud/touch/settings.png", paletteSize, paletteSize, 0, 0)
		UiPop()

		UiPush()
			UiTranslateToScreenRightEdge(0, 0)
			UiTranslateToScreenBottomEdge(0, 0)
			UiScale(scale)

			-- Down button
			UiPush()
				local downSize = 180.0
				UiTranslate(-50 - downSize, -50 - downSize)
				UiAlign("left top")
				local downTouchId = UiGetScreenTouchIdStartedInCircle(downSize / 2.0)
				if downTouchId ~= 0 then
					UiTouchPressDefaultColorFilter()
					UiSendInputScreenTouchAction(DOWN_TOUCH_ACTION, downTouchId, 1)
				end
				UiColor(1.0, 1.0, 1.0, 1.0)
				UiImageBox("ui/hud/touch/crouch_off.png", downSize, downSize, 0, 0)
			UiPop()

			-- Up button
			UiPush()
				local upSize = 180.0
				UiTranslate(-255 - upSize, -50 - upSize)
				UiAlign("left top")
				local upTouchId = UiGetScreenTouchIdStartedInCircle(upSize / 2.0)
				if upTouchId ~= 0 then
					UiTouchPressDefaultColorFilter()
					UiSendInputScreenTouchAction(UP_TOUCH_ACTION, upTouchId, 1)
				end
				UiColor(1.0, 1.0, 1.0, 1.0)
				UiImageBox("ui/hud/touch/jump.png", upSize, upSize, 0, 0)
			UiPop()

			-- Draw button
			UiPush()
				local drawSize = 271.0
				UiTranslate(-106 - drawSize, -236 - drawSize)
				UiAlign("left top")
				local drawTouchId = UiGetScreenTouchIdStartedInCircle(drawSize / 2.0)
				if drawTouchId ~= 0 then
					UiTouchPressDefaultColorFilter()
					local projectedActive = localFlags.gTouchProjectedFlag and (modeId == "draw" or modeId == "line" or modeId == "box")
					local extrudeColorActive = localFlags.gTouchExtrudeByColorFlag and (modeId == "extrude")
					if not pick and (projectedActive or extrudeColorActive) then
						UiSendInputScreenTouchAction("grab", drawTouchId, 1)
					else
						UiSendInputScreenTouchAction("usetool", drawTouchId, 1)
					end
				end
				UiColor(1.0, 1.0, 1.0, 1.0)
				if pick or modeId == "shape" then
					UiImageBox("ui/hud/touch/shape.png", drawSize, drawSize, 0, 0)
				elseif modeId == "extrude" then
					if localFlags.gTouchExtrudeByColorFlag then
						UiImageBox("ui/hud/touch/extrude_color.png", drawSize, drawSize, 0, 0)
					else
						UiImageBox("ui/hud/touch/extrude_geometry.png", drawSize, drawSize, 0, 0)
					end
				else
					UiImageBox("ui/hud/touch/draw.png", drawSize, drawSize, 0, 0)
				end
			UiPop()

			if not pick then
				if modeId == "draw" or modeId == "line" or modeId == "box" then
					-- Projected button
					UiPush()
						local projectedSize = 140.0
						UiTranslate(-387 - projectedSize, -214 - projectedSize)
						UiAlign("left top")
						local projectedTouchId = UiGetScreenTouchIdStartedInCircle(projectedSize / 2.0)
						if projectedTouchId ~= 0 then
							UiTouchPressDefaultColorFilter()
							UiSetScreenTouchIdHandled(projectedTouchId)
						elseif UiWasScreenTouchCompletedWithoutLeavingCircle(projectedSize / 2.0) then
							localFlags.gTouchProjectedFlag = not localFlags.gTouchProjectedFlag
							ServerCall("server.flagChanged", localFlags, GetLocalPlayer())
						end
						UiColor(1.0, 1.0, 1.0, 1.0)
						if localFlags.gTouchProjectedFlag then
							UiImageBox("ui/hud/touch/projected_on.png", projectedSize, projectedSize, 0, 0)
						else
							UiImageBox("ui/hud/touch/projected_off.png", projectedSize, projectedSize, 0, 0)
						end
					UiPop()
				elseif modeId == "extrude" then
					-- By color button
					UiPush()
						local byColorSize = 140.0
						UiTranslate(-387 - byColorSize, -214 - byColorSize)
						UiAlign("left top")
						local byColorTouchId = UiGetScreenTouchIdStartedInCircle(byColorSize / 2.0)
						if byColorTouchId ~= 0 then
							UiTouchPressDefaultColorFilter()
							UiSetScreenTouchIdHandled(byColorTouchId)
						elseif UiWasScreenTouchCompletedWithoutLeavingCircle(byColorSize / 2.0) then
							localFlags.gTouchExtrudeByColorFlag = not localFlags.gTouchExtrudeByColorFlag
							ServerCall("server.flagChanged", localFlags, GetLocalPlayer())
						end
						UiColor(1.0, 1.0, 1.0, 1.0)
						if localFlags.gTouchExtrudeByColorFlag then
							UiImageBox("ui/hud/touch/extrude_geometry.png", byColorSize, byColorSize, 0, 0)
						else
							UiImageBox("ui/hud/touch/extrude_color.png", byColorSize, byColorSize, 0, 0)
						end
					UiPop()
				end

				if modeId == "draw" or modeId == "line" or modeId == "box" or modeId == "extrude" then
					-- Erase button
					UiPush()
						local eraseSize = 140.0
						UiTranslate(-387 - eraseSize, -370 - eraseSize)
						UiAlign("left top")
						local eraseTouchId = UiGetScreenTouchIdStartedInCircle(eraseSize / 2.0)
						if eraseTouchId ~= 0 then
							UiTouchPressDefaultColorFilter()
							UiSetScreenTouchIdHandled(eraseTouchId)
						elseif UiWasScreenTouchCompletedWithoutLeavingCircle(eraseSize / 2.0) then
							localFlags.gTouchEraseFlag = not localFlags.gTouchEraseFlag
							ServerCall("server.flagChanged", localFlags, GetLocalPlayer())
						end
						UiColor(1.0, 1.0, 1.0, 1.0)
						if localFlags.gTouchEraseFlag then
							UiImageBox("ui/hud/touch/erase_on.png", eraseSize, eraseSize, 0, 0)
						else
							UiImageBox("ui/hud/touch/erase_off.png", eraseSize, eraseSize, 0, 0)
						end
					UiPop()
				end

				if modeId == "line" then
					-- Align button
					UiPush()
						local alignSize = 140.0
						UiTranslate(-290 - alignSize, -493 - alignSize)
						UiAlign("left top")
						local alignTouchId = UiGetScreenTouchIdStartedInCircle(alignSize / 2.0)
						if alignTouchId ~= 0 then
							UiTouchPressDefaultColorFilter()
							UiSetScreenTouchIdHandled(alignTouchId)
						elseif UiWasScreenTouchCompletedWithoutLeavingCircle(alignSize / 2.0) then
							localFlags.gTouchAlignFlag = not localFlags.gTouchAlignFlag
							ServerCall("server.flagChanged", localFlags, GetLocalPlayer())
						end
						UiColor(1.0, 1.0, 1.0, 1.0)
						if localFlags.gTouchAlignFlag then
							UiImageBox("ui/hud/touch/align_on.png", alignSize, alignSize, 0, 0)
						else
							UiImageBox("ui/hud/touch/align_off.png", alignSize, alignSize, 0, 0)
						end
					UiPop()
				end

				if modeId == "shape" and selectedShape ~= 0 then
					-- Copy button
					UiPush()
						local copySize = 140.0
						UiTranslate(-387 - copySize, -214 - copySize)
						UiAlign("left top")
						local copyTouchId = UiGetScreenTouchIdStartedInCircle(copySize / 2.0)
						if copyTouchId ~= 0 then
							UiTouchPressDefaultColorFilter()
							UiSetScreenTouchIdHandled(copyTouchId)
						elseif UiWasScreenTouchCompletedWithoutLeavingCircle(copySize / 2.0) then
							localFlags.gTouchCopyFlag = not localFlags.gTouchCopyFlag
							ServerCall("server.flagChanged", localFlags, GetLocalPlayer())
						end
						UiColor(1.0, 1.0, 1.0, 1.0)
						if localFlags.gTouchCopyFlag then
							UiImageBox("ui/hud/touch/shape_copy_on.png", copySize, copySize, 0, 0)
						else
							UiImageBox("ui/hud/touch/shape_copy_off.png", copySize, copySize, 0, 0)
						end
					UiPop()

					-- Erase button
					UiPush()
						local eraseSize = 140.0
						UiTranslate(-387 - eraseSize, -370 - eraseSize)
						UiAlign("left top")
						local eraseTouchId = UiGetScreenTouchIdStartedInCircle(eraseSize / 2.0)
						if eraseTouchId ~= 0 then
							UiTouchPressDefaultColorFilter()
							UiSetScreenTouchIdHandled(eraseTouchId)
						elseif UiWasScreenTouchCompletedWithoutLeavingCircle(eraseSize / 2.0) then
							UiSendInputScreenTouchAction("crouch", eraseTouchId, 1)
						end
						UiColor(1.0, 1.0, 1.0, 1.0)
						UiImageBox("ui/hud/touch/erase_off.png", eraseSize, eraseSize, 0, 0)
					UiPop()

					-- Save button
					UiPush()
						local saveSize = 140.0
						UiTranslate(-290 - saveSize, -493 - saveSize)
						UiAlign("left top")
						local saveTouchId = UiGetScreenTouchIdStartedInCircle(saveSize / 2.0)
						if saveTouchId ~= 0 then
							UiTouchPressDefaultColorFilter()
							UiSetScreenTouchIdHandled(saveTouchId)
						elseif UiWasScreenTouchCompletedWithoutLeavingCircle(saveSize / 2.0) then
							UiSendInputScreenTouchAction("tool_group_next", saveTouchId, 1)
						end
						UiColor(1.0, 1.0, 1.0, 1.0)
						UiImageBox("ui/hud/touch/shape_save.png", saveSize, saveSize, 0, 0)
					UiPop()
				end
			end
		UiPop()

		-- Brush size slider
		if not pick and (modeId == "draw" or modeId == "line" or modeId == "paint") then
			UiPush()
				UiTranslateToScreenRightEdge(0, 0)
				UiTranslateToScreenMiddle(0, 0)
				UiScale(scale)

				local brushSizeMin = 1
				local brushSizeMax = 16
				local brushSizeStep = 1
				local brushSizeSliderWidth = 26.0
				local brushSizeSliderHeight = 290.0
				local brushSizeSliderHandleWidth = 40.0
				local brushSizeSliderHandleHeight = 8.0
				local brushSizeSliderButtonsMargin = 16.0
				local brushSizeSliderButtonsSize = 48.0
				local brushSizeSliderButtonsBiggerSize = 44.0
				local brushSizeSliderButtonsSmallerSize = 20.0
				UiTranslate(-120 -brushSizeSliderWidth / 2, brushSizeSliderHeight / 2)

				UiAlign("center bottom")
				UiColor(0.0, 0.0, 0.0, 0.4)
				UiImageBox("ui/common/box-9.png", brushSizeSliderWidth, brushSizeSliderHeight, 9, 9)

				UiPush()
					local brushSizeSliderHitboxWidth = math.max(brushSizeSliderWidth, UiGetTouchHitboxMinSize() / scale)
					local sliderTouchId = UiGetScreenTouchIdStartedInRect(brushSizeSliderHitboxWidth, brushSizeSliderHeight)
					if sliderTouchId ~= 0 then
						UiTouchPressDefaultColorFilter()
						UiSetScreenTouchIdHandled(sliderTouchId)
						local _, y = UiGetScreenTouchPos(sliderTouchId)
						sphereSize = (-y / brushSizeSliderHeight) * (brushSizeMax - brushSizeMin) + brushSizeMin
						sphereSize = clamp(sphereSize, brushSizeMin, brushSizeMax)
						ServerCall("server.sphereSizeChanged", sphereSize, GetLocalPlayer())
					end

					local handleOffsetY = (sphereSize - brushSizeMin) / (brushSizeMax - brushSizeMin) * brushSizeSliderHeight
					UiTranslate(0, -handleOffsetY)
					UiColor(0.85, 0.85, 0.85, 1.0)
					UiAlign("center middle")
					UiImageBox("ui/common/box-3.png", brushSizeSliderHandleWidth, brushSizeSliderHandleHeight, 3, 3)
				UiPop()

				-- Bigger button
				UiTranslate(0, -brushSizeSliderHeight - brushSizeSliderButtonsMargin)
				UiPush()
					UiTranslate(0, -brushSizeSliderButtonsBiggerSize / 2)
					UiAlign("center middle")
					local brushSizeInTouchId = UiGetScreenTouchIdStartedAndContinuedInRect(brushSizeSliderButtonsSize, brushSizeSliderButtonsSize)
					if brushSizeInTouchId ~= 0 then
						UiTouchPressDefaultColorFilter()
						UiSetScreenTouchIdHandled(brushSizeInTouchId)
					elseif UiWasScreenTouchCompletedWithoutLeavingRect(brushSizeSliderButtonsSize, brushSizeSliderButtonsSize) then
						sphereSize = clamp(sphereSize + brushSizeStep, brushSizeMin, brushSizeMax)
						ServerCall("server.sphereSizeChanged", sphereSize, GetLocalPlayer())
					end
					UiColor(0.85, 0.85, 0.85, 1.0)
					UiImageBox("ui/hud/touch/brush_size.png", brushSizeSliderButtonsBiggerSize, brushSizeSliderButtonsBiggerSize, 0, 0)
				UiPop()

				-- Smaller button
				UiTranslate(0, brushSizeSliderHeight + brushSizeSliderButtonsMargin * 2)
				UiPush()
					UiTranslate(0, brushSizeSliderButtonsSmallerSize / 2)
					UiAlign("center middle")
					local brushSizeOutTouchId = UiGetScreenTouchIdStartedAndContinuedInRect(brushSizeSliderButtonsSize, brushSizeSliderButtonsSize)
					if brushSizeOutTouchId ~= 0 then
						UiTouchPressDefaultColorFilter()
						UiSetScreenTouchIdHandled(brushSizeOutTouchId)
					elseif UiWasScreenTouchCompletedWithoutLeavingRect(brushSizeSliderButtonsSize, brushSizeSliderButtonsSize) then
						sphereSize = clamp(sphereSize - brushSizeStep, brushSizeMin, brushSizeMax)
						ServerCall("server.sphereSizeChanged", sphereSize, GetLocalPlayer())
					end
					UiColor(0.85, 0.85, 0.85, 1.0)
					UiImageBox("ui/hud/touch/brush_size.png", brushSizeSliderButtonsSmallerSize, brushSizeSliderButtonsSmallerSize, 0, 0)
				UiPop()
			UiPop()
		end
	UiPop()
end

function draw_func(dt)
	if creativeActivateUIRequest then
		client.ActivateCreativeUI()
		creativeActivateUIRequest = false
	end

	if SaveDialogWindow.isClosed and (not isGamepad and InputPressed("jump") or isGamepad and InputPressed("interact")) then
		HintsWindow:hide()
		PaletteWindow:Show(creativeActive)
	end

	HintsWindow:show(creativeActive and not pick and (not isGamepad or not PaletteWindow:isVisible()) and not isTouchScreen)
	
	if showHintsRequest then
		HintsWindow:show()
		showHintsRequest = false
	end
	if showSaveRequest then
		SaveDialogWindow:Show(true)
		showSaveRequest = false
	end

	PaletteWindow.tasks:execute()
	SaveDialogWindow.tasks:execute()

	if not SaveDialogWindow.isClosed then
		return
	end

	uiHover = false
	if creativeActive then
		if drawShape == 0 and not InputDown("alt") and not selectMove then
			local v = InputValue("mousewheel")
			if math.abs(v) > 0 then
				modeIndex = clamp(modeIndex - v, 1, #modeList)
				modeId = modeList[modeIndex].id
				ServerCall("server.setModeIndex", modeIndex, GetLocalPlayer())
				selectedShape = 0
				ServerCall("server.resetSelectedShape", GetLocalPlayer())
				modeChangeTimer = 1
			end
		end
		for i=1,3 do
			if InputPressed(tostring(i)) then
				local m = {}
				local c = 0
				local mIdx = -1
				for j=1,#modeList do
					if modeList[j].group == i then
						mIdx = mIdx == -1 and j or mIdx
						m[#m+1] = modeList[j]
						if modeList[j].id == modeId and modeChangeTimer > 0 then
							c = #m
						end
					end
				end
				local n = 1
				if c > 0 then 
					n = (c % #m) + 1
				end
				modeIndex = mIdx + n - 1
				modeId = m[n].id
				ServerCall("server.setModeIndex", modeIndex, GetLocalPlayer())
				modeChangeTimer = 1
			end
		end
		drawTool()
		
		--Crosshair
		if not mousePointer then
			UiPush()
				UiTranslate(UiCenter(), UiMiddle())
				UiAlign("center middle")
				UiImage("ui/hud/crosshair-dot.png")
				if canDraw and (modeId=="extrude" or modeId=="shape" or pick) then
					UiImage("ui/hud/crosshair-ring.png")
					if modeId == "shape" and (InputDown("ctrl") or (isTouchScreen and localFlags.gTouchCopyFlag)) 
						and selectMove == false and selectedShape ~= 0 
						and InputDown("usetool") == false and pickShape == selectedShape
					then
						UiFont("regular.ttf", 26)
						UiTranslate(16, 16)
						UiText("+")
					end
				end
			UiPop()
		end

		if LastInputDevice() == UI_DEVICE_TOUCHSCREEN then
			drawCreativeTouchControls()
		end
	end

	modeChangeTimer = math.max(modeChangeTimer - dt, 0)
	toolSelect = modeChangeTimer > 0
end

function client.draw(dt)
    Ui.Init()
	draw_func(dt)
end

local buttonFontSize = 22
local paletteButton = function(obj)
	local btn = CMButton {
		id = "button",
		w = 300,
		h = 38,
		fontSize = buttonFontSize * 1.23
	}
	return btn:new(obj)
end

local selectableButton = function(obj)
	local btn = CMButton {
		id = "selectableButton",
		w = 300,
		h = 38,
		fontSize = buttonFontSize * 1.23,
		selected = false,
		on = obj.on == nil and "UI_TEXT_ON" or obj.on,
		switchable = true,
		onCreate = function(self,text)
			self.original = text
		end,
		onPressed = function(self)
			self.original = self.original or self.text
			local textOn = self.original
			if self.on and self.on ~= false then
				textOn = self.original.."_ON,".."loc@UI_TEXT_ON"
			end

			local textOff = self.original
			self.selected = not self.selected or self.switchable
			if self.selected then
				--self:setText(textOn)
                self.text = textOn
			else
				self.text = (textOff)
            end
			self:Selected(self.selected)
			self:setHovered(self.selected)
        end
	}
	return btn:new(obj)
end

function Palette(obj)
	local selectedMatColor = nil;
	local selectedText = nil;
	local locMaterial = {
		none="loc@UI_CREATIVE_NONE",
		glass="loc@UI_CREATIVE_GLASS",
		wood="loc@UI_CREATIVE_WOOD",
		masonry="loc@UI_CREATIVE_MASONRY",
		plaster="loc@UI_CREATIVE_PLASTER",
		metal="loc@UI_CREATIVE_METAL",
		heavymetal="loc@UI_CREATIVE_HEAVYMETAL",
		rock="loc@UI_CREATIVE_ROCK",
		dirt="loc@UI_CREATIVE_DIRT",
		foliage="loc@UI_CREATIVE_FOLIAGE",
		plastic="loc@UI_CREATIVE_PLASTIC",
		hardmetal="loc@UI_CREATIVE_HARDMETAL",
		hardmasonry="loc@UI_CREATIVE_HARDMASONRY",
		ice="loc@UI_CREATIVE_ICE",
		unphysical="loc@UI_CREATIVE_UNPHYSICAL"
	}
	local function PaletteRow(m,parent)
		local paletteRow = 
			Ui.Frame { 
				id = "paletteRow",
				w = 440,
				h = 42,
				onPressed = function(self)
				end,
				onMouseEnter = function(self)
					self.layout:onFrameEnter()
				end,
				onMouseLeave = function(self)
					self.layout:onFrameLeave()
				end,
				onHovered = function(self)
				end,
				layout = Ui.HorizontalLayout {
					id = "paletteHL",
					padding = 10,
					w = 400,
					h = 40,
					focused = false,
					
					frame = Ui.Frame
					{
						id = "rename me",
						hAlign = Ui.ContentLayout.Horizontal.Left,
						vAlign = Ui.ContentLayout.Vertical.Top,
						w = 200,
						h = 40,
						color = Ui.Colorf(1,1,1,0.2),
						counter = 0,
						hoverBox = Ui.ImageBox {
							path = "ui/common/box-solid-10.png",
							w = 200,
							h = 40,
							border = {width = 10, height = 10},
							color = {hexrgb(0xD9D9D91E)},
							visible = false
						},
						
						materialName = Ui.Text{
							id = "materialName",
							hAlign = Ui.ContentLayout.Horizontal.Center,
							vAlign = Ui.ContentLayout.Vertical.Middle,
							font = {"medium.ttf", 22},
							text = m.name,
							regularColor = 0xFFFFFF,
							selectedColor = 0xFFFF7F,
							ignoreNavigation = true,
							onCreate = function(self)
							end,
							onEnter = function(self)
								if self ~= selectedText then
									if self == nil then
										return
									end
									self.prevColor = self.color
									self.color = Ui.Style.General.Color.Yellow
								end
							end,
							onLeave = function(self, force)
								if self ~= selectedText or force then
									self.color = self.prevColor
								end
							end,
							Selected = function(self)
								if selectedText and selectedText ~= self then
									selectedText.color = selectedText.regularColor
								end

								self.color = self.selectedColor
								selectedText = self
							end
						},
						Hovered = function(self)
							self.counter = self.counter + 1
							self.hoverBox.visible = true
						end,
						Unhovered = function(self)
							self.counter = self.counter - 1
							self.hoverBox.visible = self.counter > 0
						end
					},
					onCreate = function(self)
						self:inject{"materialName"}
						self:connect(self.onFrameEnter, self.materialName, self.materialName.onEnter)
						self:connect(self.onFrameLeave, self.materialName, self.materialName.onLeave)
						self:connect(self.onFrameEnter, self.frame, self.frame.Hovered)
						self:connect(self.onFrameLeave, self.frame, self.frame.Unhovered)
					end,
					onColorFocused = function(self, matColor)
						matColor.hoveredBox:onMouseEnter()
					end,
					onColorUnfocused = function(self, matColor)
						matColor.hoveredBox:onMouseLeave()
					end,
					onColorPressed = function(self, matColor)
						matColor.hoveredBox:onPressed()
						self.frame.materialName:Selected()
						PaletteWindow:emit(PaletteWindow.signal.onPaletteButtonPressed)
					end,
					onFrameEnter = function(self)
						self:emit(self.onFrameEnter)
					end,
					onFrameLeave = function(self)
						self:emit(self.onFrameLeave)
					end,
					onGroupPressed = function(self)
					end,
					onPreDraw = function(self)
						if InputPressed("menu_left") then
							if self.firstChild == Ui.activeElement then
								UiNavSkipUpdate()
							end
						end
					end,
				},
			}
		local layout = paletteRow:findById("paletteHL")

		for j=1, #m.entries do
			local id = m.entries[j].id
			local col = m.entries[j].color
			layout:append(Ui.NavComponent{Ui.Frame {
				w = 42,
				h = 42,
				
				Ui.ImageBox {
					hAlign = Ui.ContentLayout.Horizontal.Center,
					vAlign = Ui.ContentLayout.Vertical.Middle,
					id = "matColor",
					path = "ui/common/box-solid-4.png",
					w = 42,
					h = 42,
					border = {width = 4, height = 4},
					color = col,
				},
				Ui.ImageBox {
					hAlign = Ui.ContentLayout.Horizontal.Center,
					vAlign = Ui.ContentLayout.Vertical.Middle,
					id = "hoveredBox",
					path = "ui/common/box-outline-6.png",
					w = 42,
					h = 42,
					border = {width = 6, height = 6},
					color = {0,0,0,0},
					regularColor = {0,0,0,0},
					hoveredColor = {hexrgb(0xFFFF7F)},
					selectedColor = {1, 1, 1, 1},
					visible = false,
					onPressed = function(self)
						if selectedMatColor and selectedMatColor ~= self then
							selectedMatColor.color = selectedMatColor.regularColor
						end
						
						selectedMatColor = self
						self.color = self.selectedColor
					end,
					onMouseEnter = function(self)
						self.visible = true
						if self ~= selectedMatColor then
							self.color = self.hoveredColor
						end
					end,
					onMouseLeave = function(self)
						self.visible = self == selectedMatColor
						if self ~= selectedMatColor and not self.visible then
							self.color = self.regularColor
						end
					end,
				},
				color = col,
				isColorFrame = "colorFrame",
				id = tostring(id),
				onCreate = function(self)
					self:connect(
						"onEnter",
						parent,
						parent.onRowChanged
					)
					self:inject{
						"hoveredBox",
						"matColor",
					}
				end,
				onMouseEnter = function(self)
					self:dbgmsg("Enter: "..tostring(self))
					layout:onColorFocused(self)
					if isGamepad then
						self:emit("onEnter", layout)
					end
				end,
				onMouseLeave = function(self)
					self:dbgmsg("Leave: "..tostring(self))
					layout:onColorUnfocused(self)
				end,
				onPressed = function(self)
					self:dbgmsg("Pressed")
					pick = false
					ServerCall("server.pickChanged", pick, GetLocalPlayer())
					material = id
					brushType = "sphere"
					materialBrush = ""
					ServerCall("server.updateBrushData", "", id, "sphere", GetLocalPlayer())
					layout:onColorPressed(self)
				end
			}})
		end
		layout.firstChild = layout:findById(tostring(m.entries[1].id))

		return paletteRow:new(m)
	end


	local vl = Ui.VerticalLayout{
		hAlign = Ui.ContentLayout.Horizontal.Center,
		padding = 18,
		selectedRow = nil,
		onCreate = function(self)
			PaletteWindow:connect(
				PaletteWindow.signal.onLogicUpdate,
				self,
				function(self)
					if Ui.activeElement == nil then
						self:clearSelection()
					end
				end
			)
		end,
		clearMaterial = function(self)
			if selectedMatColor ~= nil then
				selectedMatColor.color = selectedMatColor.regularColor
				selectedMatColor = nil
			end
		end,
		clearText = function(self)
			if selectedText ~= nil then
				selectedText:onLeave(true)
				selectedText = nil
			end
		end,
		clearSelection = function(self)
			if self.selectedRow ~= nil then
				self.selectedRow:onFrameLeave()
				self.selectedRow = nil
			end
		end,
		onRowChanged = function(self, row)
			if self.selectedRow ~= nil and self.selectedRow ~= row then
				self.selectedRow:onFrameLeave()
			end
			if self.selectedRow ~= row and row ~= nil then
				row:onFrameEnter()
			end
			self.selectedRow = row
		end,
	}

	local first = true
	vl.onShapeChanged = function(self)
		if not first then do return end end
		first = false
		local mat = {}
		local p = GetShapePalette(brushShape)
		for i=1, #p do
			local t,r,g,b = GetShapeMaterial(brushShape, p[i])
			if t ~= "none" then
				if not mat[t] then mat[t] = {}; mat[t].name = locMaterial[t]; mat[t].entries = {} end
				mat[t].entries[#mat[t].entries+1] = { id = p[i], color = {r,g,b} }
			end
		end
		self:clear()
		for t, m in pairs(mat) do
			self:append(PaletteRow(m, vl))
		end
		UiForceFocus(self.children[1].navId)
	end

	return vl:new(obj)
end


PaletteWindow = Ui.makeLazy(Ui.Window)
{
	id = "paletteWindow",
	x = 30,
	y = 30,
	w = 460,
	h = 1020,
	interactable = true,
	modal = true,
	animator = {playTime = 0.25},
	blur = false,
	first = true,
	mainFrameWidth = 0,
	lastDevice = UI_DEVICE_NONE,

	signal = {
		onLogicUpdate = 0,
		onDeviceChanged = 2,
		onColorUnselected = 3,
		onPaletteButtonPressed = 4,
		onSpecialButtonPressed = 5,
		onClose = 6,
	},

    undoAvailable = false,
    setUndoAvailable = function(self, available)
        self.undoAvailable = available
    end,

	Show = function(self, flag)
		self.tasks:push(function()
			self:show(flag)
		end)
	end,

	Hide = function(self, flag)
		self.isQuiting = false
		self.tasks:push(function()
			self:hide()
		end)
	end,

	Exit = function(self)
		self.isQuiting = true
	end,

	onInit = function(self)
		self.mainFrameWidth = UiWidth()
		self:inject{
			"btnExit",
			"btnShortCut",
			"btnUndo", 
			"buttonBarButtons", 
			"paletteFrame",
			"background",
			"hintsBar"
		}
		self.currentBrushShape = -1
		self:connect(
			self.signal.onPaletteButtonPressed,
			self,
			self.onPaletteButtonPressed)
		self:connect(
			self.signal.onSpecialButtonPressed,
			self,
			self.onSpecialButtonPressed)
		EventMonitor:connect(
			EventMonitor.signal.onDeviceChanged,
			self,
			self.adjustSize)
		self:adjustSize()
	end,

	isVisible = function(self)
		return self.visible
	end,

	activate = function(self)
	end,

	adjustSize = function(self)
		if LastInputDevice() ~= UI_DEVICE_TOUCHSCREEN then
			self.h = 1020
		else
			self.h = 1020 - (42 + 20) * 2
		end
	end,

	onShow = function(self)
		self.paletteFrame:onShapeChanged()
		uiHover = false
		ServerCall("server.palletteBlock", true, GetLocalPlayer())
	end,

	onClose = function(self)
		HintsWindow:show(creativeActive and not pick)
		uiHover = true
		self:emit(self.signal.onClose)
		ServerCall("server.palletteBlock", false, GetLocalPlayer())
	end,

	onMouseEnter = function(self)
		uiHover = true
	end,

	onMouseLeave = function(self)
		uiHover = false
	end,

	onLogicUpdate = function(self)
		hotKey = ""
		local currentDevice = LastInputDevice()
		if currentDevice ~= self.lastDevice then
			self:emit(self.signal.onDeviceChanged, currentDevice)
			self.lastDevice = currentDevice
			if currentDevice == UI_DEVICE_GAMEPAD then
				self.isGamepad = true
			elseif currentDevice == UI_DEVICE_MOUSE or currentDevice == UI_DEVICE_TOUCHSCREEN then
				self.isGamepad = false
			end
			if currentDevice == UI_DEVICE_TOUCHSCREEN then
				self.isTouchScreen = true
			elseif currentDevice == UI_DEVICE_MOUSE or currentDevice == UI_DEVICE_GAMEPAD then
				self.isTouchScreen = false
			end
		end

		self:emit(self.signal.onLogicUpdate)
		self.btnUndo.disabled = not self.undoAvailable

	end,

	onPaletteButtonPressed = function(self)
		for _, button in pairs({self.buttonBarButtons.foliage, self.buttonBarButtons.brick, self.buttonBarButtons.pick}) do
			if button.selected then
				button.selected = false
				button:setHovered(false)	
				button.text = button.original
			end
		end
	end,

	onSpecialButtonPressed = function(self)
		self.paletteFrame:clearMaterial()
		self.paletteFrame:clearText()
	end,

	onDraw = function(self)
		if self.isTouchScreen and self:isVisible() then
			local windowScale = UiCanvasSize().h / (self.h + self.y * 2)
			local scale = math.max(UiCanvasSize().w / 2360, UiCanvasSize().h / 1640)
			UiPush()
				UiTranslate(self.w * windowScale, 0)
				UiScale(scale)
				UiTranslate(30, 0)

				-- Close button
				local closeSize = 150.0
				UiAlign("left top")
				local closeTouchId = UiGetScreenTouchIdStartedAndContinuedInCircle(closeSize / 2.0)
				if closeTouchId ~= 0 then
					UiTouchPressDefaultColorFilter()
					UiSetScreenTouchIdHandled(closeTouchId)
				elseif UiWasScreenTouchCompletedWithoutLeavingCircle(closeSize / 2.0) then
					self:Hide()
				end
				UiColor(1.0, 1.0, 1.0, 1.0)
				UiImageBox("ui/hud/touch/close.png", closeSize, closeSize, 0, 0)
			UiPop()

			-- Scale palette window
			UiScale(windowScale)

			-- Scaling in touch mode break Ui.Window autohide logic
			self.allowHide = false
			UiPush()
				local hasWindowTouchId = UiWasScreenTouchCompletedWithoutLeavingRect(UiWidth(), UiHeight())
				UiTranslateToScreenTopEdge(0, 0)
				UiTranslateToScreenLeftEdge(0, 0)
				local contextScaleX, contextScaleY = UiGetScale()
				local hasAnyTouchId = UiWasScreenTouchCompletedWithoutLeavingRect(UiCanvasSize().w / contextScaleX, UiCanvasSize().h / contextScaleY)
				if hasAnyTouchId and not hasWindowTouchId then
					self:hide()
				end
			UiPop()
		else
			self.allowHide = true
		end
	end,
	
	Ui.ImageBox {
		id = "background",
		path = "ui/common/box-solid-10.png",
		w = 460,
		h = 1020,
		border = {width = 10, height = 10},
		color = {0,0,0,0.75},
		visible = true,
	},

	CMColumn {
		id = "PaletteVerticalLayout",
		Ui.VerticalLayout {
			id = "dummy",
			margin = {top = 20, left = 20},
			Palette{
				id = "paletteFrame",
			},
		},
		Ui.Frame {
			id = "buttonBar",
			w = 300,
			h = 386,
			margin = {top = 40},
			hAlign = Ui.ContentLayout.Horizontal.Center,
			visible = true,
			CMColumn {
				id = "buttonBarButtons",
				padding = 20,
				specialMaterialBtn = nil,
				onCreate = function(self)
					self:inject{"foliage", "brick", "pick"}
				end,
				switchMaterial = function(self, button)
					if self.specialMaterialBtn ~= nil and self.specialMaterialBtn ~= button then
						self.specialMaterialBtn.selected = false
						self.specialMaterialBtn:setHovered(false)
						self.specialMaterialBtn.text = self.specialMaterialBtn.original
					end
					self.specialMaterialBtn = button
					PaletteWindow:emit(PaletteWindow.signal.onSpecialButtonPressed)
				end,
				onPreDraw = function(self)
					if UiIsComponentInFocus(self.navId)  then
						if wasAnyActionPressed({"menu_right", "menu_left"}) then
							UiNavSkipUpdate()
						end
					end
					self.navId = UiNavGroupBegin()
					if self.w > 0 and self.h > 0 then
						UiNavGroupSize(self.w, self.h)
					end
				end,
				onPostDraw = function(self)
					UiNavGroupEnd()
				end,
				selectableButton {
					id = "foliage",
					text = "loc@UI_CREATIVE_FOLIAGE",
					on = false,
					Selected = function(self)
						materialBrush = "foliage"
						brushType = "noise"
						material = 255
						ServerCall("server.updateBrushData", "foliage", 255, "noise", GetLocalPlayer())
						self.parent:switchMaterial(self)
					end
				},
				selectableButton {
					id = "brick",
					text = "loc@UI_CREATIVE_BRICK",
					actionId = "FOLIAGE_SELECT",
					on = false,
					Selected = function(self)
						materialBrush = "brick"
						brushType = "sphere"
						material = 255
						ServerCall("server.updateBrushData", "brick", 255, "sphere", GetLocalPlayer())
						self.parent:switchMaterial(self)
					end
				},
				selectableButton {
					id = "pick",
					text = "loc@UI_CREATIVE_PICK_MATERIAL",
					switchable = false,
					selected = false,
					onCreate = function(self)
						self.parent:onCreate(self.text)
					end,
					onPreDraw = function(self)
						if pick == false and self.selected then
							self:onPressed()
						end
					end,
					Selected = function(self,selected)
						pick = selected
						ServerCall("server.pickChanged", pick, GetLocalPlayer())
						if pick then
							PaletteWindow:hide()
						end
						self.parent:switchMaterial(self)
					end

				},
				selectableButton {
					text = "loc@UI_CREATIVE_GRID",
					switchable = false,
					Selected = function(self,selected)
						grid = selected
						ServerCall("server.changeGrid", grid, GetLocalPlayer())
					end
				},
				paletteButton {
					id = "btnUndo",
					text = "loc@UI_CREATIVE_UNDO",
					disabled = true,
					onPressed = function(self)
						if PaletteWindow.undoAvailable then
							ServerCall("server.tirggerUndo", true, GetLocalPlayer())
						end
					end
				},
				paletteButton {
					id = "btnShortCut",
					text = "loc@UI_CREATIVE_SHORTCUT",
					onCreate = function(self)
						self.shortcut = GetString("savegame.creativemode.shortcut")
						self.text = GetTranslatedStringByKey("UI_CREATIVE_SHORTCUT") .. ": " .. self.shortcut
						EventMonitor:connect(
							EventMonitor.signal.onLogicUpdate,
							self,
							function(self)
								self.visible = not EventMonitor.isGamepad and not EventMonitor.isTouchScreen
							end
						)
						PaletteWindow:connect(
							PaletteWindow.signal.onLogicUpdate,
							self,
							self.onLogicUpdate
						)
						PaletteWindow:connect(
							PaletteWindow.signal.onClose,
							self,
							function(self)
								registerShortCut = false
							end
						)
					end,
					onLogicUpdate = function(self)
						local shortcut = GetString("savegame.creativemode.shortcut")
						if shortcut == "" then shortcut = GetTranslatedStringByKey("NONE") end
						local caption =  GetTranslatedStringByKey("UI_CREATIVE_SHORTCUT") .. ": " .. shortcut
						self.text = caption
						if registerShortCut then 
							caption = GetTranslatedStringByKey("CAPTION_PRESS_KEY")
							local last = InputLastPressedKey()
							self.text = caption
							if last ~= "" then
								self.text = GetTranslatedStringByKey("UI_CREATIVE_SHORTCUT")
								if last == "esc" then last = "" end
								SetString("savegame.creativemode.shortcut", last)
								registerShortCut = false
							end
						end
					end,
					onPressed = function(self)
						registerShortCut = true
					end
				},
				paletteButton {
					id = "btnExit",
					text = "loc@UI_BUTTON_EXIT",
					onCreate = function(self)
						EventMonitor:connect(
							EventMonitor.signal.onLogicUpdate,
							self,
							function(self)
								self.visible = LastInputDevice() ~= UI_DEVICE_TOUCHSCREEN
							end
						)
					end,
					onPressed = function(self)
						PaletteWindow:Exit()
					end
				},
			},

		},
		Ui.Frame{
		debug = false,
		w = 460,
		h = 42,
		margin = {top = -20},
		hAlign = Ui.ContentLayout.Horizontal.Center,
		onCreate = function(self)
			EventMonitor:connect(
				EventMonitor.signal.onDeviceChanged,
				self,
				function(self, device)
					self.visible = device == UI_DEVICE_GAMEPAD
				end
			)
		end,
		Ui.HorizontalLayout {
			debug = false,
			w = 460,
			h = 42,
			hAlign = Ui.ContentLayout.Horizontal.Center,
			onCreate = function(self)
				PaletteWindow:connect(
					PaletteWindow.signal.onDeviceChanged,
					self,
					function(self, device)
						self.visible = device == UI_DEVICE_GAMEPAD
					end
				)
			end,
			Ui.HorizontalLayout {
				debug = false,
				id = "hintsVL",
				hAlign = Ui.ContentLayout.Horizontal.Center,
				vAlign = Ui.ContentLayout.Vertical.Top,
				padding = 20,
				onPreDraw = function(self)
					self.Select.children[1]:update()
					self.Back.children[1]:update()
				end,
				Ui.HorizontalLayout {
					id = "Select",
					debug = false,
					alignment = Ui.ContentLayout.Vertical.Middle,
					Ui.Text{
						ico = "[[menu:menu_accept;iconsize=42,42]]",
						loc = Ui.loc"UI_BUTTON_SELECT",
						update = function(self)
							self.text = self.ico..self.loc:translate()
						end,
						text = "",
					},
				},
	
				Ui.HorizontalLayout{
					id = "Back",
					debug = false,
					alignment = Ui.ContentLayout.Vertical.Middle,
					Ui.Text{
						ico = "[[menu:menu_cancel;iconsize=42,42]]",
						loc = Ui.loc"UI_BUTTON_CANCEL",
						update = function(self)
							self.text = self.ico..self.loc:translate()
						end,
						text = "",
					},
				},
			}}
		}
	}
}
