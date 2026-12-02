#include "../avatarui_common.lua"

Avatar.FamilyItemViewModel = function()
    local vm =
    {
        model = nil,
        avatarVM = nil,

        onReleased = function(self, view)
            if self.model == self.avatarVM.focusedChar or self.model.isLocked then
                return
            end
            
            self.avatarVM:showFocusedChar(self.model)
        end
    }

    return vm
end
