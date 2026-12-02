#version 2

fadeOut = 0
fadeIn = 0

function client.tick(dt)
	local state = GetString("level.state")

	if GetBool("level.dispatch") then

		if state ~= "" then
			return
		end

		if fadeOut < 3 then
			fadeOut = fadeOut + dt
			PlayMusic("caveisland.ogg")
			SetFloat("game.music.volume", 1-fadeOut/3)
		elseif fadeIn < 3 then
			fadeIn = fadeIn + dt
			PlayMusic("caveisland-hunted.ogg")
			SetFloat("game.music.volume", fadeIn/3)
		else
			PlayMusic("caveisland-hunted.ogg")
		end
	else
		
		if state == "" then
			PlayMusic("caveisland.ogg")
		end
	end
end

