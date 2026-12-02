#include "../avatarui_common.lua"

Avatar.CarouselItemViewModel = function()
    local vm =
    {
        avatarVM = nil,
        model = nil,

        getScale = function(self)
            local focusCaptureScale = self.model.isFocused and (1 + 62 * self.view.parent:_getLerpProgress() / 128) or 1
            local prevItem = self.avatarVM.prevCarouselItem
            local focusLostScale = self.model == prevItem and (1 + 62 * (1 - self.view.parent:_getLerpProgress()) / 128) or 1

            return focusCaptureScale * focusLostScale
        end
    }

    return vm
end