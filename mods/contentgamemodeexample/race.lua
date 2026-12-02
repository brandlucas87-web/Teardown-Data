#version 2
#include "script/include/player.lua"

-- This example shows a simple content game mode
--
-- race.lua contains game mode specific logic that only runs when the "race" layer is active
-- main.xml is the level file. If no layer is active it runs main.lua and sandbox.lua
-- gamemodes.txt lists the custom game mode and points out the race layer
--
-- The level can be played with global game modes as well, or in sandbox mode (no game mode).
-- When starting the Race game mode, the level will load with the "race" layer which activates
-- this script. In all other cases (global game mode or no game mode, the level will load without
-- the race layer.
--
-- Note that sandbox.lua is loaded even when running global game modes. It will automatically 
-- detect that a game mode is running and disable itself to not interfere with the game 
-- mode logic.


-------------------------------------------------------------------------------
-- Server
-------------------------------------------------------------------------------

function server.init()
	server.goal = FindTrigger("goal")
	server.reset()
end


function server.reset()
	shared.timer = 0
	shared.winner = -1
	for id in Players() do
		RespawnPlayer(id)
	end
end


function server.tick(dt)
	if shared.winner == -1 then
		for id in Players() do
			local t = GetPlayerTransform(id)
			if IsPointInTrigger(server.goal, t.pos) then
				shared.winner = id
			end
		end
		shared.timer = shared.timer + dt
	end	
end


-------------------------------------------------------------------------------
-- Client
-------------------------------------------------------------------------------


function client.draw()
	UiFont("bold.ttf", 48)
	UiTranslate(UiCenter()-50, 100)
	UiText(math.floor(shared.timer*100)/100)
	if shared.winner ~= -1 then
		UiMakeInteractive()
		UiTranslate(0, 300)
		UiAlign("center")
		UiText("Winner: " .. GetPlayerName(shared.winner))
		UiTranslate(0, 60)
		UiColor(1,1,0.5)
		if UiTextButton("Play again") then
			ServerCall("server.reset")
		end
	end
end
