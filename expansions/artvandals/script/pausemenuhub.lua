#include "starthub.lua"

function tick()
	SetString("game.pausemenu.subtitle", "loc@UI_TEXT_ART_VANDALS")
	if PauseMenuButton("loc@ART_VANDALS", "main_top") then
		StartLevel("", "MOD/main.xml")
	end
end

