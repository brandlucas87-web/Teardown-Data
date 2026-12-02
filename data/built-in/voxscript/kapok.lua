-- Kapok Tree (single script, two shapes):
-- Shape 1 = Trunk + kapok buttresses (watertight)
-- Shape 2 = Canopy (branches + leaves) anchored to trunk tip (pos + tangent + radius)
--
-- Controls
--  Trunk:   trunkextend, trunksize, trunkiter, bend, roottwist,
--           rootprofile, rootspread, rootcount (0..8), rootvariance
--  Canopy:  canopyiter, size, wide, spread, canopytwist, canopythick, leaves, gravity,
--           canopyprofile, canopystart, canopyflat

function clamp(a, mi, ma)
	if a < mi then return mi
	elseif a > ma then return ma
	else return a end
end

-- ======================
-- Common
-- ======================
pRandom      = GetInt("randomseed", 1)
pTrunkBrush  = GetString("trunkbrush", "BUILT-IN/brush/procedural/tree/trunk-kapok.vox")
pLeafBrush   = GetString("leafbrush",  "BUILT-IN/brush/procedural/tree/leaf-kapok.vox")
local matWood, matLeaf

-- ======================
-- TRUNK params
-- ======================
-- trunkextend = extra length above the safety minimum (60 vox)
pTrunkExtend  = clamp(GetFloat("trunkextend", 0.0), 0.0, 340.0)   -- DEFAULT 0
pTrunkSize    = clamp(GetFloat("trunksize", 1.0), 0.3, 4.0)       -- DEFAULT 1
pTrunkIter    = clamp(GetInt("trunkiter", 40), 8, 40)             -- DEFAULT 40
pBend         = clamp(GetFloat("bend", 0.5), 0.0, 1.0)            -- DEFAULT 0.5

pRootTwist    = clamp(GetFloat("roottwist", 0.3), 0.0, 1.0)       -- DEFAULT 0.3
pRootProfile  = clamp(GetFloat("rootprofile", 0.5), 0.0, 1.0)     -- DEFAULT 0.5
pRootSpread   = clamp(GetFloat("rootspread", 0.5), 0.0, 1.0)      -- DEFAULT 0.5
pRootCount    = clamp(GetInt("rootcount", 5), 0, 8)               -- DEFAULT 5 (still allows 0)
pRootVariance = clamp(GetFloat("rootvariance", 1.0), 0.0, 1.0)    -- DEFAULT 1

-- ======================
-- CANOPY params
-- ======================
pCanopyIter   = clamp(GetInt("canopyiter", 12), 5, 15)            -- DEFAULT 12
pSize         = clamp(GetFloat("size", 1.0), 0.1, 3.0)            -- DEFAULT 1
pWide         = clamp(GetFloat("wide", 0.6), 0.0, 1.0)            -- DEFAULT 0.6
pSpread       = clamp(GetFloat("spread", 0.5), 0.0, 1.0)          -- DEFAULT 0.5
pCanopyTwist  = clamp(GetFloat("canopytwist", 0.5), 0.0, 1.0)     -- DEFAULT 0.5
pLeaves       = clamp(GetFloat("leaves", 0.7), 0.0, 3.0)          -- DEFAULT 0.7
pGravity      = clamp(GetFloat("gravity", 0.0), -1.0, 1.0)        -- DEFAULT 0

-- Thickness carry into canopy
pCanopyThick  = clamp(GetFloat("canopythick", 0.25), 0.0, 1.0)    -- DEFAULT 0.25

-- Canopy shaping
pCanopyProfile = clamp(GetFloat("canopyprofile", 0.9), 0.0, 1.0)  -- DEFAULT 0.9
local startMax, startMin = 0.95, 0.30
local defaultStart = startMax - pCanopyProfile * (startMax - startMin)
local defaultFlat  = pCanopyProfile
pCanopyFlat  = clamp(GetFloat("canopyflat",  0.75), 0.0, 1.0)     -- DEFAULT 0.75
pCanopyStart = clamp(GetFloat("canopystart", 0.75), 0.0, 1.0)     -- DEFAULT 0.75

-- ======================
-- TRUNK derived (seam smoothing always max)
-- ======================
local MIN_H   = 60.0
local H       = MIN_H + pTrunkExtend
local segL    = H / pTrunkIter

local baseR   = 6.0 * pTrunkSize * pSize
local bendVar = 0.06 * pBend

local NAT_TAPER = 0.18 -- mild natural taper

-- Seam smoothing (hard-wired “max”)
local blendZoneFrac   = 0.40          -- top 40% eases to a plateau
local cJoinBlendSteps = 2             -- direction blend at join
local cJoinHoldSteps  = 5             -- canopy radius hold at join

-- Root height & spread shaping
local rootHeightBase = 0.62 + 0.36 * pRootProfile
local spreadPow  = 2.2
local spreadS    = (pRootSpread ^ spreadPow)
local fanBase    = (0.25 + 2.20 * pRootProfile) * baseR * 0.60
local fanCapBase = fanBase * spreadS

-- Buttress wedge shape
local wedgeHalfA_Base = (0.12 + 0.18 * pRootProfile)
local angStepsBase    = math.max(14, math.floor(22 + 18 * pRootProfile))
local ridgeAmpK_Base  = 0.35 + 0.25 * pRootProfile
local ridgeSharp      = 1.6

-- Root melt timing
local sinkStartBase   = 0.35 + 0.35 * pRootProfile
local holdUnderEps    = 1.0
local seamOverlapVox  = 3.2
local radialPad       = 1.0

-- Path buffers
local CX, CY, CZ = {}, {}, {}
local CR         = {}

-- Canopy anchor
local cAnchorX, cAnchorY, cAnchorZ = 0,0,0
local cAnchorDX, cAnchorDY, cAnchorDZ = 0,1,0
local cBaseScale = 1.0
local cJoinRadius = 1.0

-- Helpers
local function smooth5(x)
	if x <= 0.0 then return 0.0 end
	if x >= 1.0 then return 1.0 end
	return x*x*x*(x*(x*6 - 15) + 10)
end
function normalize(x,y,z)
	local l = math.sqrt(x*x + y*y + z*z)
	if l < 1e-9 then return 0,1,0 end
	return x/l, y/l, z/l
end

-- Trunk radius with top plateau
function radiusAt01(t01)
	local rNat = baseR * (1.0 - NAT_TAPER * (t01 ^ 1.2))
	local t0 = 1.0 - blendZoneFrac
	if t01 > t0 then
		local u = smooth5((t01 - t0) / blendZoneFrac)
		local rTopNat = baseR * (1.0 - NAT_TAPER)
		rNat = rNat * (1.0 - u) + rTopNat * u
	end
	return rNat
end

function sampleAtY(yf)
	local f = (yf / H) * pTrunkIter
	local i = math.max(1, math.min(pTrunkIter-1, math.floor(f)))
	local a = f - i
	local x = CX[i] + (CX[i+1] - CX[i]) * a
	local z = CZ[i] + (CZ[i+1] - CZ[i]) * a
	local r = CR[i] + (CR[i+1] - CR[i]) * a
	return x, z, r
end

-- ======================
-- TRUNK build
-- ======================
function buildTrunk()
	Material(matWood)

	local x,y,z = 0,0,0
	local dx,dy,dz = 0,1,0

	for i=1,pTrunkIter do
		dx = dx + RandomFloat(-bendVar, bendVar)
		dz = dz + RandomFloat(-bendVar, bendVar)
		dx,dy,dz = normalize(dx,1.0,dz)

		local x1 = x + dx*segL
		local y1 = y + dy*segL
		local z1 = z + dz*segL

		local t0 = (i-1)/pTrunkIter
		local t1 = i/pTrunkIter
		local r0 = radiusAt01(t0)
		local r1 = radiusAt01(t1)

		Line(x,y,z, x1,y1,z1, r0, r1)

		CX[i], CY[i], CZ[i] = x1, y1, z1
		CR[i] = r1

		x,y,z = x1,y1,z1
	end
	CX[pTrunkIter+1], CY[pTrunkIter+1], CZ[pTrunkIter+1] = CX[pTrunkIter], CY[pTrunkIter], CZ[pTrunkIter]
	CR[pTrunkIter+1] = CR[pTrunkIter]

	-- core stitch
	for i=2,pTrunkIter do
		Line(CX[i-1],CY[i-1],CZ[i-1], CX[i],CY[i],CZ[i], CR[i-1]*0.14, CR[i]*0.14)
	end

	-- flat base
	Material(0)
	local r = math.ceil(baseR * 1.25)
	Box(-r, -r, -r, r, 0, r)
	Material(matWood)

	-- canopy anchor
	local xt, yt, zt   = CX[pTrunkIter], CY[pTrunkIter], CZ[pTrunkIter]
	local xp, yp, zp   = CX[pTrunkIter-1], CY[pTrunkIter-1], CZ[pTrunkIter-1]
	local dx0, dy0, dz0= normalize(xt - xp, yt - yp, zt - zp)
	cAnchorX, cAnchorY, cAnchorZ = xt, yt, zt
	cAnchorDX, cAnchorDY, cAnchorDZ = dx0, dy0, dz0

	-- canopy radius at join (tuck a voxel under bark)
	local rTop  = CR[pTrunkIter]
	cJoinRadius = math.max(0.0, rTop - 0.8)
	local gTrunkSizeBase = 6.0 * pTrunkSize * pSize
	cBaseScale  = clamp((cJoinRadius) / (gTrunkSizeBase + 1e-6), 0.15, 4.0)
end

-- Per-root variance
function makeRootParams()
	local function j(v) return (RandomFloat(-1.0, 1.0) * v * pRootVariance) end
	local heightF    = clamp(1.0 + j(0.40), 0.65, 1.25)
	local spreadF    = clamp(1.0 + j(0.50), 0.0, 1.50)
	local thicknessF = clamp(1.0 + j(0.45), 0.25, 1.75)
	local wedgeF     = clamp(1.0 + j(0.35), 0.60, 1.50)
	local ridgeF     = clamp(1.0 + j(0.50), 0.40, 2.00)
	local sinkStart  = clamp(sinkStartBase + j(0.18), 0.05, 0.90)
	local phaseJit   = j(0.25)
	return {
		rootHeight = clamp(rootHeightBase * heightF, 0.55, 0.985),
		fanCap     = math.max(0.0, fanCapBase * spreadF),
		peakScale  = thicknessF,
		wedgeHalfA = clamp(wedgeHalfA_Base * wedgeF, 0.07, 0.35),
		angSteps   = math.max(12, math.floor(angStepsBase * (0.9 + 0.4*pRootVariance))),
		ridgeAmpK  = ridgeAmpK_Base * ridgeF,
		sinkStart  = sinkStart,
		phaseJit   = phaseJit
	}
end

-- Root wedge
function drawRootWedge(theta0, P)
	Material(matWood)
	local yMaxFrac = clamp(P.rootHeight, 0.0, 0.985)
	local yMax = math.min(math.floor(H * yMaxFrac + 0.5), math.floor(H) - 1)
	local twistAmount = pRootTwist * 1.3 * math.pi
	local halfA = P.wedgeHalfA
	local steps = P.angSteps
	local ridgeK= P.ridgeAmpK

	local thinS = 0.12 + 0.88 * (pRootSpread ^ 1.2)
	local heightExp = 0.40

	for y=0,yMax do
		local tH = y / yMax
		local mRaw = (tH - P.sinkStart) / (1.0 - P.sinkStart)
		local u    = smooth5(mRaw)
		local holdW = (u < 0.80) and 1.0 or (1.0 - smooth5((u - 0.80) / 0.20))
		local thetaC = theta0 + tH * twistAmount
		local cx, cz, rTrunk = sampleAtY(y + 0.35)

		local off = (P.fanCap * (1.0 - (tH ^ 2.0))) * (1.0 - u)
		local peakH = (1.0 - (tH ^ heightExp)) * rTrunk
		local peak  = (0.45 + 0.45 * pRootProfile) * peakH * (1.0 - u) * thinS * P.peakScale
		local seam  = seamOverlapVox * (1.0 - 0.35 * tH)
		local sink  = u * rTrunk
		local rIn   = math.max(0.0, rTrunk - seam - sink)

		local rSurf = rTrunk + off
		local rHold = rTrunk - 1.0
		local rSkin = rHold * holdW + (rSurf * (1.0 - u)) * (1.0 - holdW)

		for s=0,steps do
			local w   = (s / steps) * 2.0 - 1.0
			local ang = thetaC + w * halfA
			local tri   = math.max(0.0, 1.0 - math.abs(w))
			local ridge = (ridgeK * thinS) * (tri ^ ridgeSharp) * (1.0 - tH) * (1.0 - u) * rTrunk
			local thick = peak * tri + ridge
			local rOut = (rSkin + thick) * (1.0 - u); if rOut < rIn then rOut = rIn end
			local ux = math.cos(ang); local uz = math.sin(ang)
			for rr = math.floor(math.max(0.0, rIn - radialPad*(1.0 - u))), math.floor(rOut) do
				local xx = math.floor(cx + ux*rr + 0.5)
				local zz = math.floor(cz + uz*rr + 0.5)
				if Get(xx, y, zz) == 0 then Set(xx, y, zz) end
			end
		end
	end

	for yy = math.max(0, yMax-3), math.min(yMax+1, math.floor(H)) do
		local cx, cz = sampleAtY(yy + 0.5)
		Set(math.floor(cx + 0.5), yy, math.floor(cz + 0.5))
	end
end

-- Watertight interior for trunk shape
function fillWatertight()
	Material(matWood)
	local R = math.ceil(baseR + fanBase + 6)
	local W = 2*R + 1
	local qx, qz = {}, {}
	for y=0, math.ceil(H) do
		local visited = {}
		local qh, qt = 1, 0
		local function key(ax,az) return (ax+R) + W*(az+R) + 1 end
		local function seen(ax,az) return visited[key(ax,az)] == true end
		local function push(ax,az) qt=qt+1; qx[qt]=ax; qz[qt]=az; visited[key(ax,az)] = true end
		for x=-R, R do
			if Get(x,y,-R) == 0 and not seen(x,-R) then push(x,-R) end
			if Get(x,y, R) == 0 and not seen(x, R) then push(x, R) end
		end
		for z=-R, R do
			if Get(-R,y,z) == 0 and not seen(-R,z) then push(-R,z) end
			if Get( R,y,z) == 0 and not seen( R,z) then push( R,z) end
		end
		while qh <= qt do
			local cx, cz = qx[qh], qz[qh]; qh = qh + 1
			local nx, nz
			nx, nz = cx-1, cz; if nx >= -R and Get(nx,y,nz) == 0 and not visited[key(nx,nz)] then push(nx,nz) end
			nx, nz = cx+1, cz; if nx <=  R and Get(nx,y,nz) == 0 and not visited[key(nx,nz)] then push(nx,nz) end
			nx, nz = cx, cz-1; if nz >= -R and Get(nx,y,nz) == 0 and not visited[key(nx,nz)] then push(nx,nz) end
			nx, nz = cx, cz+1; if nz <=  R and Get(nx,y,nz) == 0 and not visited[key(nx,nz)] then push(nx,nz) end
		end
		for x=-R, R do
			for z=-R, R do
				if Get(x,y,z) == 0 and not visited[key(x,z)] then Set(x,y,z) end
			end
		end
	end
end

-- ======================
-- CANOPY derived/state
-- ======================
local cSize           = 150 * pSize / pCanopyIter
local gTrunkSize      = 6.0 * pTrunkSize * pSize
local cBranchLength0  = cSize * (1 - pWide)
local cBranchLength1  = cSize * pWide
local gLeaves         = {}

local function getFlatness(iter)
	local t = (iter - 1) / pCanopyIter
	t = math.sqrt(t)
	if t <= pCanopyStart or pCanopyFlat <= 0.0 then return 0.0 end
	local denom = (1.0 - pCanopyStart); if denom <= 0.0001 then return 0.0 end
	local u = clamp((t - pCanopyStart) / denom, 0.0, 1.0)
	return clamp(u * pCanopyFlat, 0.0, 1.0)
end
-- thickness curve with hold (alpha > 1 slows falloff)
local function getBranchSize(iter)
	local t = (iter - 1) / pCanopyIter
	t = math.sqrt(t)
	local alpha = 1.0 + 2.5 * pCanopyThick
	local hold  = 1.0 - (t ^ alpha)
	return hold * gTrunkSize
end
local function getBranchLength(iter)
	local t = (iter - 1) / pCanopyIter
	t = math.sqrt(t)
	return cBranchLength0 + t * (cBranchLength1 - cBranchLength0)
end
local function getBranchAngle(iter)
	local t = (iter - 1) / pCanopyIter
	t = math.sqrt(t)
	return 2.0 * pSpread * t
end
local function getBranchProbability(iter)
	local t = (iter - 1) / pCanopyIter
	t = math.sqrt(t)
	local base = t
	local tierStrength = 0.15 + 0.55 * pCanopyProfile
	local mu1, mu2, mu3 = 0.60, 0.78, 0.92
	local s1 = 0.10 - 0.04 * pCanopyProfile
	local s2 = 0.08 - 0.03 * pCanopyProfile
	local s3 = 0.06 - 0.02 * pCanopyProfile
	local a1, a2, a3 = 1.00, 0.75, 0.55
	local function gauss(x, m, s) return math.exp(-((x - m)*(x - m)) / (2.0 * s * s)) end
	local p = base * (1.0 - 0.5 * tierStrength)
	p = p + tierStrength * (a1*gauss(t,mu1,s1) + a2*gauss(t,mu2,s2) + a3*gauss(t,mu3,s3))
	return clamp(p, 0.0, 1.0)
end

-- Canopy branches (canopy-only wood)
function generateBranches(x, y, z, dx, dy, dz, iter)
	Material(matWood)

	local l  = getBranchLength(iter)
	local s0 = getBranchSize(iter)     * cBaseScale
	local s1 = getBranchSize(iter + 1) * cBaseScale

	-- hold join radius for first few steps
	if iter <= cJoinHoldSteps then
		local tHold = (iter - 1) / math.max(1, cJoinHoldSteps)
		s0 = cJoinRadius * (1.0 - tHold) + s0 * tHold
		s1 = cJoinRadius * (1.0 - tHold) + s1 * tHold
	end

	-- subtle boost for downward-tilting segments
	if pCanopyThick > 0.0 then
		local tiltGain = 0.25 * pCanopyThick
		local down = math.max(0.0, -dy)
		local boost = 1.0 + tiltGain * down
		s0 = s0 * boost
		s1 = s1 * boost
	end

	local x1 = x + dx * l
	local y1 = y + dy * l
	local z1 = z + dz * l

	Line(x, y, z, x1, y1, z1, s0, s1)

	if iter < pCanopyIter then
		local b = 1
		local var = iter * 0.2 * pCanopyTwist
		if RandomFloat(0.0, 1.0) < getBranchProbability(iter) then
			b = 2
			var = getBranchAngle(iter)
		end

		local x2, y2, z2 = x1, y1, z1
		for i=1,b do
			local dx2 = dx + RandomFloat(-var, var)
			local dy2 = dy + RandomFloat(-var, var)
			local dz2 = dz + RandomFloat(-var, var)

			-- outward from trunk axis at this height
			local cx, cz = sampleAtY(y2)
			local rx, rz = x2 - cx, z2 - cz
			local orad = math.sqrt(rx*rx + rz*rz)
			if orad > 0.0001 then
				local t = (iter) / pCanopyIter
				local ow = 0.0
				if t > pCanopyStart then
					ow = ((t - pCanopyStart) / (1.0 - pCanopyStart)) * (0.35 * pCanopyProfile)
				end
				if ow > 0.0 then
					local ux = rx / orad
					local uz = rz / orad
					dx2 = dx2 + ux * ow
					dz2 = dz2 + uz * ow
				end
			end

			-- flatten toward horizontal
			local w = getFlatness(iter + 1)
			dy2 = dy2 * (1.0 - w)

			-- blend first steps toward trunk tangent (hide kink)
			local blend = clamp((cJoinBlendSteps - (iter - 1)) / cJoinBlendSteps, 0.0, 1.0)
			dx2 = dx2 * (1.0 - blend) + cAnchorDX * blend
			dy2 = dy2 * (1.0 - blend) + cAnchorDY * blend
			dz2 = dz2 * (1.0 - blend) + cAnchorDZ * blend

			dx2, dy2, dz2 = normalize(dx2, dy2, dz2)
			generateBranches(x2, y2, z2, dx2, dy2, dz2, iter + 1)
		end
	else
		gLeaves[#gLeaves + 1] = {x1, y1, z1}
		gLeaves[#gLeaves + 1] = {(x + x1) / 2, (y + y1) / 2, (z + z1) / 2}
	end
end

function generateLeaves()
	Material(matLeaf)
	local chunks = math.ceil(5 * pLeaves)
	local leavesPerChunk = math.ceil(50 * pLeaves)
	local baseVertProb = 2.0 / 6.0
	local vertProb = baseVertProb * (1.0 - 0.85 * pCanopyProfile)
	local horizProb = 1.0 - vertProb
	local stepProb  = horizProb / 4.0
	local gravityAdj = clamp(pGravity - 0.35 * pCanopyProfile, -1.0, 1.0)
	for j=1, #gLeaves do
		local x1 = gLeaves[j][1]
		local y1 = gLeaves[j][2]
		local z1 = gLeaves[j][3]
		for i=1, chunks do
			local x2, y2, z2 = x1, y1, z1
			for j2=1, leavesPerChunk do
				if Get(x2, y2, z2) == 0 then Set(x2, y2, z2) end
				local r = RandomFloat(0.0, 1.0)
				if r < stepProb then
					x2 = x2 - 1
				elseif r < stepProb * 2.0 then
					x2 = x2 + 1
				elseif r < stepProb * 3.0 then
					z2 = z2 - 1
				elseif r < stepProb * 4.0 then
					z2 = z2 + 1
				else
					if RandomFloat(-1.0, 1.0) > gravityAdj then
						y2 = y2 - 1
					else
						y2 = y2 + 1
					end
				end
			end
		end
	end
end

-- ======================
-- MAIN
-- ======================
function init()
	-- Trunk + roots use the base seed
	if pRandom ~= 0 then Randomize(pRandom) end
	matWood = CreateBrush(pTrunkBrush)
	matLeaf = CreateBrush(pLeafBrush)

	-- Shape 1: Trunk + optional roots
	Vox()
	buildTrunk()
	if pRootCount > 0 then
		local basePhase = RandomFloat(0, 2*math.pi)
		for k=1,pRootCount do
			local P = makeRootParams()
			local theta0 = basePhase + (k-1) * (2*math.pi / math.max(1,pRootCount)) + P.phaseJit * (2*math.pi / math.max(3, math.max(1,pRootCount)))
			drawRootWedge(theta0, P)
		end
	end
	fillWatertight()

	-- Canopy uses a separate deterministic seed so rootcount changes don't touch it
	if pRandom ~= 0 then Randomize(pRandom + 1337) end

	-- Shape 2: Canopy
	Vox()
	gLeaves = {}
	generateBranches(cAnchorX, cAnchorY, cAnchorZ, cAnchorDX, cAnchorDY, cAnchorDZ, 1)
	generateLeaves()
end
