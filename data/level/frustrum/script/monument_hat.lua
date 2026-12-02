#version 2


function server.init()
	
	local hat = FindShape("ff_hat",true)
	local notice = FindShape("ff_notice",true)
	local statue = FindShape("ff_statue",true)

	if HasKey("savegame.valuable.frustrum_hat") then
		Delete(notice)
		SetDescription(statue, GetTranslatedStringByKey("APPARENTLY_HE"))
	else
		Delete(hat)
	end
end