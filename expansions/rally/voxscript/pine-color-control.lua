function clamp(a, mi, ma)
	if a < mi then return mi
	elseif a > ma then return ma
	else return a
	end
end

function hashPositionToSeed(x, y, z)
	-- Quantize so tiny floating point differences do not matter too much.
	local ix = math.floor(x * 1000 + 0.5)
	local iy = math.floor(y * 1000 + 0.5)
	local iz = math.floor(z * 1000 + 0.5)

	-- Simple deterministic integer hash.
	local seed = ix * 73856093 + iy * 19349663 + iz * 83492791

	if seed < 0 then
		seed = -seed
	end

	seed = seed % 2147483646

	if seed < 1 then
		seed = 1
	end

	return seed
end

function tryGetScriptPosition()
	-- VoxScript does not officially expose world transform functions.
	-- These checks are safe: if the function does not exist, it is skipped.

	if type(GetTransform) == "function" then
		local ok, tr = pcall(GetTransform)
		if ok and tr ~= nil then
			if tr.pos ~= nil then
				return tr.pos[1] or tr.pos.x or 0,
				       tr.pos[2] or tr.pos.y or 0,
				       tr.pos[3] or tr.pos.z or 0
			elseif tr[1] ~= nil then
				return tr[1], tr[2], tr[3]
			end
		end
	end

	if type(GetScriptTransform) == "function" then
		local ok, tr = pcall(GetScriptTransform)
		if ok and tr ~= nil then
			if tr.pos ~= nil then
				return tr.pos[1] or tr.pos.x or 0,
				       tr.pos[2] or tr.pos.y or 0,
				       tr.pos[3] or tr.pos.z or 0
			elseif tr[1] ~= nil then
				return tr[1], tr[2], tr[3]
			end
		end
	end

	return nil
end

function makeAutoSeed()
	local x, y, z = tryGetScriptPosition()

	if x ~= nil then
		return hashPositionToSeed(x, y, z)
	end

	-- Fallback position seed.
	-- If automatic object position is not available in VoxScript,
	-- these exposed values can still be used to create a stable unique seed.
	return hashPositionToSeed(pSeedX, pSeedY, pSeedZ)
end

-- ============================================================
-- EXISTING TREE CONTROLS
-- ============================================================

-- random = 0 and auto_random = 1 tries to generate seed from object position.
-- random above 0 gives a fixed repeatable seed.
pRandom = GetInt("random", 0)
pAutoRandom = GetInt("auto_random", 1)

-- Manual fallback seed position.
-- Only used if VoxScript cannot read the object position automatically.
pSeedX = GetFloat("seed_x", 0)
pSeedY = GetFloat("seed_y", 0)
pSeedZ = GetFloat("seed_z", 0)

pSize = clamp(GetFloat("size", 1), 0.1, 3)
pTrunkBrush = GetString("brush", "BUILT-IN/brush/procedural/tree/trunk-pine.vox")
pTwisted = clamp(GetFloat("twisted", 0.5), 0, 3)
pTrunkHeight = GetFloat("trunkheight", 1) * 10
pDensity = clamp(GetFloat("branchdensity", 1), 0, 3)
pBranchLength = clamp(GetFloat("branchlength", 1), 0, 3)
pBranchDir = clamp(GetFloat("branchdir", -0.5), -5, 5)
pLeaves = clamp(GetFloat("leaves", 1), 0, 2)

-- ============================================================
-- COLOR CONTROLS
-- ============================================================

-- Leaf material type.
-- Usually "foliage" is best for pine needles in Teardown.
pLeafMaterialType = GetString("leafmaterial", "foliage")

-- Actual color picker controls.
-- These replace the old hex color strings.
pLeaf1R, pLeaf1G, pLeaf1B, pLeaf1A = GetColor("leaf1_color", 0.37, 0.44, 0.27, 1.0)
pLeaf2R, pLeaf2G, pLeaf2B, pLeaf2A = GetColor("leaf2_color", 0.27, 0.35, 0.2, 1.0)
pLeaf3R, pLeaf3G, pLeaf3B, pLeaf3A = GetColor("leaf3_color", 0.32, 0.39, 0.24, 1.0)
pLeaf4R, pLeaf4G, pLeaf4B, pLeaf4A = GetColor("leaf4_color", 0.22, 0.27, 0.15, 1.0)

-- Set this to 0 for fully fixed colors.
-- Small values like 0.03 to 0.08 give subtle natural variation.
pLeafRandomVariation = clamp(GetFloat("leaf_random_variation", 0.0), 0, 0.5)

-- Controls how often the different exposed colors are picked.
-- Higher number means that color appears more often.
pLeaf1Weight = clamp(GetFloat("leaf1_weight", 1), 0, 100)
pLeaf2Weight = clamp(GetFloat("leaf2_weight", 6), 0, 100)
pLeaf3Weight = clamp(GetFloat("leaf3_weight", 4), 0, 100)
pLeaf4Weight = clamp(GetFloat("leaf4_weight", 1), 0, 100)

-- ============================================================

pTrunkWidth = pSize * 3.5
pBranchLength = pBranchLength * pSize * 20
pMaxIter = math.floor(100 * pSize / 5)
pSize = 5
pTwisted = pTwisted / pMaxIter
pDensity = pDensity * 30

gLeaves = {}

local matLeaves = {}
local matWood

function normalize(x, y, z)
	local l = math.sqrt(x * x + y * y + z * z)

	if l == 0 then
		return 0, 1, 0
	end

	return x / l, y / l, z / l
end

function applyColorVariation(v, amount)
	if amount <= 0 then
		return clamp(v, 0, 1)
	end

	return clamp(v + RandomFloat(-amount, amount), 0, 1)
end

function createLeafMaterial(r, g, b)
	r = applyColorVariation(r, pLeafRandomVariation)
	g = applyColorVariation(g, pLeafRandomVariation)
	b = applyColorVariation(b, pLeafRandomVariation)

	return CreateMaterial(pLeafMaterialType, r, g, b)
end

function pickLeafMaterial()
	local totalWeight = pLeaf1Weight + pLeaf2Weight + pLeaf3Weight + pLeaf4Weight

	if totalWeight <= 0 then
		return matLeaves[1]
	end

	local r = RandomFloat(0, totalWeight)

	if r < pLeaf1Weight then
		return matLeaves[1]
	elseif r < pLeaf1Weight + pLeaf2Weight then
		return matLeaves[2]
	elseif r < pLeaf1Weight + pLeaf2Weight + pLeaf3Weight then
		return matLeaves[3]
	else
		return matLeaves[4]
	end
end

function init()
	if pAutoRandom ~= 0 and pRandom == 0 then
		Randomize(makeAutoSeed())
	elseif pRandom ~= 0 then
		Randomize(pRandom)
	end

	matWood = CreateBrush(pTrunkBrush)

	-- Exposed leaf materials from color picker values.
	matLeaves[1] = createLeafMaterial(pLeaf1R, pLeaf1G, pLeaf1B)
	matLeaves[2] = createLeafMaterial(pLeaf2R, pLeaf2G, pLeaf2B)
	matLeaves[3] = createLeafMaterial(pLeaf3R, pLeaf3G, pLeaf3B)
	matLeaves[4] = createLeafMaterial(pLeaf4R, pLeaf4G, pLeaf4B)

	Vox()

	generateBranches(0, 0, 0, 0, 1, 0, 1)
	generateLeaves()

	Material(0)
	Box(-pTrunkWidth, -pTrunkWidth, -pTrunkWidth, pTrunkWidth, 0, pTrunkWidth)
end

function getBranchSize(iter)
	local t = (iter - 1) / pMaxIter
	t = t * t

	return (1 - t) * pTrunkWidth
end

function branch(x, y, z, dx, dy, dz, l)
	local steps = math.ceil(l / 3)
	l = l / steps

	local var = 1 / steps

	for i = 1, steps do
		local x1 = x + dx * l
		local y1 = y + dy * l
		local z1 = z + dz * l

		dx = dx + RandomFloat(-var, var)
		dy = dy + RandomFloat(-var, var) + 0.4 / steps
		dz = dz + RandomFloat(-var, var)

		dx, dy, dz = normalize(dx, dy, dz)

		Line(x, y, z, x1, y1, z1, 0, 0)
		gLeaves[#gLeaves + 1] = {x1, y1, z1}

		x = x1
		y = y1
		z = z1
	end
end

function generateBranches(x, y, z, dx, dy, dz, iter)
	Material(matWood)

	local l = pSize
	local s0 = getBranchSize(iter)
	local s1 = getBranchSize(iter + 1)

	local x1 = x + dx * l
	local y1 = y + dy * l
	local z1 = z + dz * l

	Line(x, y, z, x1, y1, z1, s0, s1)

	if y1 > pTrunkHeight then
		local b = (1.0 - iter / pMaxIter) * pDensity + 1

		for i = 1, b do
			local a = RandomFloat(0.0, 6.28)

			local idx = math.cos(a)
			local idy = RandomFloat(0.5, 1.0) * pBranchDir
			local idz = math.sin(a)

			idx, idy, idz = normalize(idx, idy, idz)

			local il = (1.0 - iter / pMaxIter) * pBranchLength
			il = il * RandomFloat(0.5, 1.5)

			local t = RandomFloat(0.0, 1.0)

			local x2 = x + (x1 - x) * t
			local y2 = y + (y1 - y) * t
			local z2 = z + (z1 - z) * t

			branch(x2, y2, z2, idx, idy, idz, il + 3)
		end
	end

	if iter < pMaxIter then
		local var = iter * 0.1 * pTwisted

		local x2 = x1
		local y2 = y1
		local z2 = z1

		local dx2 = dx + RandomFloat(-var, var)
		local dy2 = dy + RandomFloat(-var, var)
		local dz2 = dz + RandomFloat(-var, var)

		dx2, dy2, dz2 = normalize(dx2, dy2, dz2)

		generateBranches(x2, y2, z2, dx2, dy2, dz2, iter + 1)
	else
		gLeaves[#gLeaves + 1] = {x1, y1, z1}
		gLeaves[#gLeaves + 1] = {(x + x1) / 2, (y + y1) / 2, (z + z1) / 2}
	end
end

function generateLeaves()
	local chunks = math.ceil(3 * pLeaves)
	local leavesPerChunk = math.ceil(3 * pLeaves)

	for j = 1, #gLeaves do
		local x1 = gLeaves[j][1]
		local y1 = gLeaves[j][2]
		local z1 = gLeaves[j][3]

		for i = 1, chunks do
			local x2 = x1
			local y2 = y1
			local z2 = z1

			for k = 1, leavesPerChunk do
				Material(pickLeafMaterial())
				Set(x2, y2, z2)

				local d = RandomInt(1, 6)

				if d == 1 then
					x2 = x2 - 1
				elseif d == 2 then
					x2 = x2 + 1
				elseif d == 3 then
					y2 = y2 - 1
				elseif d == 4 then
					y2 = y2 + 1
				elseif d == 5 then
					z2 = z2 - 1
				else
					z2 = z2 + 1
				end
			end
		end
	end
end