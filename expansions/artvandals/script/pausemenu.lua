#include "starthub.lua"

function tick()
	SetString("game.pausemenu.subtitle", "loc@UI_TEXT_ART_VANDALS")
	if PauseMenuButton("loc@RETURN_HOME", "main_top") then
		startHub()
	end
end
