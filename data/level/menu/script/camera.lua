#version 2

#include "ui/menu_common.lua"
#include "avatarui/avatarui.lua"
#include "script/include/player.lua"

function client.init()
    camPosition = FindLocation("cam_position")
    camTarget = FindLocation("cam_target")
end

function client.tick(dt)
   local camPos = GetLocationTransform(camPosition).pos
   local targetPos = GetLocationTransform(camTarget).pos
   local dist = VecLength(VecSub(camPos, targetPos))
   local camTransform = Transform(camPos, QuatLookAt(camPos, targetPos))

   SetCameraTransform(camTransform)
   SetCameraFov(70)
   SetCameraDof(dist, 1)              

    if not Avatar.Ui.viewModel.focusedChar then
        return
    end
end

function client.draw()    
    if not MainMenu.canDrawInState(MainMenu.State.Avatar) then
        return
    end

    Ui.Init()

    if LastInputDevice() ~= UI_DEVICE_GAMEPAD then
        if InputDown("lmb") then
            local skinObject = Avatar.Ui.viewModel.focusedChar
            if skinObject then
                local dx = InputValue("mousedx")
                local t = GetAnimatorTransform(skinObject.animator)
            if dx < -20 then dx = -20 end
            if dx > 20 then dx = 20 end
            local q = QuatRotateQuat(t.rot, QuatEuler(0, dx, 0))
            t.rot = q
                SetAnimatorTransform(skinObject.animator, t)
            end
        end
    else
        if InputDown("menu_next") then
            local skinObject = Avatar.Ui.viewModel.focusedChar
            if skinObject then
                local dx = 2
                local t = GetAnimatorTransform(skinObject.animator)
                local q = QuatRotateQuat(t.rot, QuatEuler(0, dx, 0))
                t.rot = q
                SetAnimatorTransform(skinObject.animator, t)
            end
        elseif InputDown("menu_prev") then
            local skinObject = Avatar.Ui.viewModel.focusedChar
            if skinObject then
                local dx = -2
                local t = GetAnimatorTransform(skinObject.animator)
                local q = QuatRotateQuat(t.rot, QuatEuler(0, dx, 0))
                t.rot = q
                SetAnimatorTransform(skinObject.animator, t)
            end
        end
    end

    local fade = MainMenu.getFadeFactor(MainMenu.State.Avatar)

    UiColorFilter(1, 1, 1, fade)

    if fade ~= 1 then
        UiDisableInput()
    end

    UiMakeInteractive()
    if LastInputDevice() == UI_DEVICE_GAMEPAD then
        UiSetCursorState(UI_CURSOR_HIDE_AND_LOCK)   
    end

    UiIgnoreNavigation()

    UiPush()
        local canvas = UiCanvasSize()
        UiTranslate((canvas.w - Avatar.Ui.w) / 2, (canvas.h - Avatar.Ui.h) / 2)
        Avatar.Ui:draw()
    UiPop()

    if InputPressed("esc") or InputPressed("menu_cancel") then
        MainMenu.transitToState(MainMenu.State.Main)
    end
end

function client.postUpdate(dt)
    local viewModel = Avatar.Ui.viewModel
    if viewModel.focusedChar then
        viewModel.focusedChar:postUpdate(dt)
    end
end

function server.tick(dt)
    for p in Players() do
        SetPlayerHidden(p)
    end
end
