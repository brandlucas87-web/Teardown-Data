-- ========================
-- Configurable Parameters
-- ========================

file = GetString("file", "testground.png", "script png")
grassMap = GetString("grass", "", "script png")
heightScale = GetInt("scale", 64)
tileSize = GetInt("tilesize", 128)
hollow = GetInt("hollow", 0)

-- ========================
-- Material Variables (Color Picker + Sliders)
-- ========================

-- Rock
matRock_r, matRock_g, matRock_b = GetColor("matRock_color", 0.41569, 0.40784, 0.37647)
matRock_metal = GetFloat("matRock_metal", 0)
matRock_rough = GetFloat("matRock_rough", 0)
matRock_reflect = GetFloat("matRock_reflect", 0)

-- Dirt
matDirt_r, matDirt_g, matDirt_b = GetColor("matDirt_color", 0.34118, 0.30588, 0.25098)
matDirt_metal = GetFloat("matDirt_metal", 1)
matDirt_rough = GetFloat("matDirt_rough", 0)
matDirt_reflect = GetFloat("matDirt_reflect", 0.1)

-- Grass 1
matGrass1_r, matGrass1_g, matGrass1_b = GetColor("matGrass1_color", 0.27451, 0.44510, 0.23137)
matGrass1_metal = GetFloat("matGrass1_metal", 1)
matGrass1_rough = GetFloat("matGrass1_rough", 0)
matGrass1_reflect = GetFloat("matGrass1_reflect", 0.2)

-- Grass 2
matGrass2_r, matGrass2_g, matGrass2_b = GetColor("matGrass2_color", 0.28235, 0.58824, 0.22745)
matGrass2_metal = GetFloat("matGrass2_metal", 1)
matGrass2_rough = GetFloat("matGrass2_rough", 0)
matGrass2_reflect = GetFloat("matGrass2_reflect", 0.2)

-- Tarmac
matTarmac_r, matTarmac_g, matTarmac_b = GetColor("matTarmac_color", 0.39608, 0.39216, 0.38824)
matTarmac_metal = GetFloat("matTarmac_metal", 1)
matTarmac_rough = GetFloat("matTarmac_rough", 0)
matTarmac_reflect = GetFloat("matTarmac_reflect", 0.4)

-- Tarmac Track
matTarmacTrack_r, matTarmacTrack_g, matTarmacTrack_b = GetColor("matTarmacTrack_color", 0.3, 0.3, 0.3)
matTarmacTrack_metal = GetFloat("matTarmacTrack_metal", 1)
matTarmacTrack_rough = GetFloat("matTarmacTrack_rough", 0)
matTarmacTrack_reflect = GetFloat("matTarmacTrack_reflect", 0.3)

-- Tarmac Line
matTarmacLine_r, matTarmacLine_g, matTarmacLine_b = GetColor("matTarmacLine_color", 0.7, 0.7, 0.7)
matTarmacLine_metal = GetFloat("matTarmacLine_metal", 1)
matTarmacLine_rough = GetFloat("matTarmacLine_rough", 0)
matTarmacLine_reflect = GetFloat("matTarmacLine_reflect", 0.6)

-- ========================
-- Init Function
-- ========================

function init()
	-- Create materials using color picker values
	CreateMaterial("rock", matRock_r, matRock_g, matRock_b)
	CreateMaterial("dirt", matDirt_r, matDirt_g, matDirt_b, matDirt_metal, matDirt_rough, matDirt_reflect)
	CreateMaterial("unphysical", matGrass1_r, matGrass1_g, matGrass1_b, matGrass1_metal, matGrass1_rough, matGrass1_reflect)
	CreateMaterial("unphysical", matGrass2_r, matGrass2_g, matGrass2_b, matGrass2_metal, matGrass2_rough, matGrass2_reflect)
	CreateMaterial("masonry", matTarmac_r, matTarmac_g, matTarmac_b, matTarmac_metal, matTarmac_rough, matTarmac_reflect)
	CreateMaterial("masonry", matTarmacTrack_r, matTarmacTrack_g, matTarmacTrack_b, matTarmacTrack_metal, matTarmacTrack_rough, matTarmacTrack_reflect)
	CreateMaterial("masonry", matTarmacLine_r, matTarmacLine_g, matTarmacLine_b, matTarmacLine_metal, matTarmacLine_rough, matTarmacLine_reflect)

	-- Load heightmaps
	if grassMap == "" then
		LoadImage(file)
	else
		local black = {0.27, 0.34, 0.23}
		local white = {0.45, 0.41, 0.26}
		for i=1, 8 do
			local t = (i-1)/7.0
			local r = black[1]*(1-t)+white[1]*t
			local g = black[2]*(1-t)+white[2]*t
			local b = black[3]*(1-t)+white[3]*t
			CreateMaterial("unphysical", r, g, b, 1, 0, 0.2)
		end
		LoadImage(file, grassMap)
	end

	local w,h = GetImageSize()

	local maxSize = tileSize
	
	local y0 = 0
	while y0 < h-1 do
		local y1 = y0 + maxSize
		if y1 > h-1 then y1 = h-1 end

		local x0 = 0
		while x0 < w-1 do
			local x1 = x0 + maxSize
			if x1 > w-1 then x1 = w-1 end
			Vox(x0, 0, y0)
			Heightmap(x0, y0, x1, y1, heightScale)
			x0 = x1
		end
		y0 = y1
	end
end

