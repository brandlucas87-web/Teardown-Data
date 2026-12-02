-- Palm Tree Generator — Release 1.0.0

----------------------- Core constants -----------------------
local PI, TAU = math.pi, 2*math.pi

----------------------- RNG phases -----------------------
-- Trunk: pRandom
-- Canopy layout: pRandom + 1001
-- Canopy detail: pRandom + 2002
-- Dead-stem layout: pRandom + 1001 + 77
-- Dead-stem detail: pRandom + 2002 + 77

----------------------- Math/utility -----------------------
local function clamp(x,a,b) if x<a then return a elseif x>b then return b end return x end
local function lerp(a,b,t) return a + (b-a)*clamp(t,0,1) end
local function sstep(a,b,x) if b==a then return (x>=b) and 1 or 0 end local t=clamp((x-a)/(b-a),0,1) return t*t*(3-2*t) end
local function dot(ax,ay,az,bx,by,bz) return ax*bx+ay*by+az*bz end
local function cross(ax,ay,az, bx,by,bz) return ay*bz - az*by,  az*bx - ax*bz,  ax*by - ay*bx end
local function normalize(x,y,z) local l=math.sqrt(x*x+y*y+z*z); if l<1e-9 then return 0,1,0 end; return x/l,y/l,z/l end
local function hash01(a,b,c,d) local s=math.sin(a*12.9898 + b*78.233 + c*37.719 + (d or 0)*11.13)*43758.5453; return s - math.floor(s) end
local function altSide(k) return (k%2==0) and 1 or -1 end

-- Build a local orthonormal basis from an axis (w).
local function makeBasisFromAxis(wx,wy,wz)
  wx,wy,wz = normalize(wx,wy,wz)
  local ax,ay,az = 0,1,0
  local cx,cy,cz = cross(wx,wy,wz, ax,ay,az)
  local clen = math.sqrt(cx*cx + cy*cy + cz*cz)
  if clen < 1e-5 then ax,ay,az = 1,0,0; cx,cy,cz = cross(wx,wy,wz, ax,ay,az); clen = math.sqrt(cx*cx + cy*cy + cz*cz) end
  local ux,uy,uz = cx/clen, cy/clen, cz/clen
  local vx,vy,vz = cross(wx,wy,wz, ux,uy,uz); vx,vy,vz = normalize(vx,vy,vz)
  return ux,uy,uz, vx,vy,vz, wx,wy,wz
end

----------------------- Baked tuning -----------------------
-- Low-frond shaping window
local B_LOWER_MIN_DEG, B_LOWER_MAX_DEG, B_LOWER_OUTLIER_MAX = 120.0, 155.0, 165.0
local B_LOW_SAG_SCALE, B_LOW_START_RIM, B_LOW_OUT_NUDGE = 0.05, 1.00, 0.05
-- Upright crown / hemisphere shaping
local B_UP_EXTREME, B_CROWN_CORE, B_OUTBIAS_TOP, B_BLEND_SOFT = 0.90, 0.18, 0.30, 0.65
-- Gravity/petiole/low-length bias
local B_GRAV_GAIN, B_PETIOLE_RAMP_FRAC, B_LOW_LEN_BIAS_MAX = 1.00, 0.12, 0.20
-- Auto stem thickness (fronds)
local B_STEM_L0_FRAC, B_STEM_L1_FRAC, B_STEM_TOP_GAIN, B_STEM_BASE_COEF = 0.60, 1.20, 0.65, 0.22

-- Dead-stem shaping
local DS_BAND_FRAC_TOP, DS_BAND_FRAC_MIN = 0.15, 0.10
local DS_BASE_DENSITY   = 6.0
local DS_COUNT_MAX_GAIN = 1.00
local DS_LEN_MIN_FRAC, DS_LEN_MAX_FRAC = 0.18, 0.34
local DS_LEN_OUTLIER_FRAC, DS_LEN_OUTLIER_GAIN = 0.92, 1.25
local DS_THICK_COEF, DS_THICK_MIN = 0.16, 0.10
local DS_KINK_AMP, DS_KINK_POS = 0.12, 0.22
local DS_CLUSTER_FREQ, DS_CLUSTER_STRENGTH = 6, 0.30
local DS_AZ_NUDGE_DEG = 10.0
local DS_CROWD_SHORTEN, DS_CROWD_DOWN_BIAS = 0.18, 0.20
local DS_CLEAR_R_FRAC, DS_CLEAR_SOFT = 0.78, 0.25

----------------------- Parameters -----------------------
pRandom        = GetInt("randomseed", 1)

-- Brushes
pTrunkBrush    = GetString("trunkbrush",      "BUILT-IN/brush/procedural/tree/trunk-palm-banded.vox")
pStemBrush     = GetString("stembrush",       "BUILT-IN/brush/procedural/tree/stem-palm.vox")   -- rachis/wood
pLeafBrush     = GetString("leafbrush",       "BUILT-IN/brush/procedural/tree/leaf-palm.vox")   -- leaflets
pDeadStemBrush = GetString("deadstembrush",   "BUILT-IN/brush/procedural/tree/stem-palm-dead.vox")   -- dead fibres

-- Scale and trunk
pSize        = clamp(GetFloat("size", 1.0), 0.1, 3.0)
pTrunkExtend = clamp(GetFloat("trunkextend", 80.0), 0.0, 340.0)
pTrunkSize   = clamp(GetFloat("trunksize",   1.0),  0.3, 4.0)
pTrunkIter   = clamp(GetInt("trunkiter",     40),   12,  80)
pBend        = clamp(GetFloat("bend",        1.00), 0.0, 1.0)

-- Canopy
pLeafCount        = clamp(GetInt("leafcount",        33),   4,   72)
pLeafLengthScale  = clamp(GetFloat("leaflength",     0.35), 0.1, 3.0)
pLeafVar          = clamp(GetFloat("leafvar",        0.50), 0.0, 1.0)
pGravity          = clamp(GetFloat("gravity",        0.30), 0.0, 1.0)
pLeafWidth        = clamp(GetFloat("leafwidth",      0.25), 0.1, 1.0)

-- Density / health / look (defaults per spec)
pLeafFill         = clamp(GetFloat("leaffill",       0.40), 0.0, 1.0)
pHealth           = clamp(GetFloat("health",         1.00), 0.0, 1.0)
pLeafWobble       = clamp(GetFloat("leafwobble",     0.00), 0.0, 1.0)
pTipBare          = clamp(GetFloat("tipbare",        0.05), 0.0, 0.40)

-- Low-band control
pMoreLowChance    = clamp(GetFloat("more_low_chance", 0.00), 0.0, 1.0)
-- Leaflet dip (opt-in)
pLeafletDip       = clamp(GetFloat("leafletdip",      1.00), 0.0, 1.0)

-- Dead-stem controls (grouped at end)
pDeadStemFrac     = clamp(GetFloat("deadstemfraction", 0.80), 0.0, 1.0)
pDeadStemTaper    = clamp(GetFloat("deadstemtaper",    0.50), 0.0, 1.0)   -- 0 = none, 1 = zero at band bottom
pDeadStemGravity  = clamp(GetFloat("deadstemgravity",  1.00), 0.0, 1.0)   -- scales dead-stem droop
pDeadStemLength   = clamp(GetFloat("deadstemlength",   1.00), 0.25, 3.00) -- overall dead-stem length

----------------------- Derived trunk state -----------------------
local MIN_H   = 60.0
local H       = MIN_H + pTrunkExtend
local segL    = H / pTrunkIter

local baseR   = 6.0 * pTrunkSize * pSize
local NAT_TAPER = 0.14
local bendVar    = 0.10 * pBend
local leanBase   = 0.008 + 0.022*pBend
local leanPow    = 2.2 + 1.0*pBend

local CX, CY, CZ, CR = {}, {}, {}, {}

local cAnchorX, cAnchorY, cAnchorZ = 0,0,0
local cAnchorDX, cAnchorDY, cAnchorDZ = 0,1,0
local crownRad = 0.5

----------------------- Trunk -----------------------
local function radiusAt01(t01) return baseR * (1.0 - NAT_TAPER * (t01 ^ 1.15)) end

local function buildTrunk()
  Material(matTrunk)
  local x,y,z = 0,0,0
  local dx,dy,dz = 0,1,0
  local leanAz = RandomFloat(0, TAU)
  local lx, lz = math.cos(leanAz), math.sin(leanAz)
  for i=1,pTrunkIter do
    local t = i / pTrunkIter
    local lean = leanBase * (t ^ leanPow)
    dx = dx + RandomFloat(-bendVar, bendVar) + lean*lx
    dz = dz + RandomFloat(-bendVar, bendVar) + lean*lz
    dx,dy,dz = normalize(dx, 1.0, dz)
    local x1 = x + dx*segL
    local y1 = y + dy*segL
    local z1 = z + dz*segL
    local t0 = (i-1)/pTrunkIter
    local t1 = i/pTrunkIter
    local r0 = radiusAt01(t0)
    local r1 = radiusAt01(t1)
    Line(x,y,z, x1,y1,z1, r0, r1)
    CX[i], CY[i], CZ[i], CR[i] = x1, y1, z1, r1
    x,y,z = x1,y1,z1
  end
  CX[pTrunkIter+1], CY[pTrunkIter+1], CZ[pTrunkIter+1] = CX[pTrunkIter], CY[pTrunkIter], CZ[pTrunkIter]
  CR[pTrunkIter+1] = CR[pTrunkIter]
  for i=2,pTrunkIter do Line(CX[i-1],CY[i-1],CZ[i-1], CX[i],CY[i],CZ[i], CR[i-1]*0.12, CR[i]*0.12) end
  Material(0); local r = math.ceil(baseR * 1.15); Box(-r,-r,-r, r,0, r); Material(matTrunk)
  local xt,yt,zt = CX[pTrunkIter], CY[pTrunkIter], CZ[pTrunkIter]
  local xp,yp,zp = CX[pTrunkIter-1], CY[pTrunkIter-1], CZ[pTrunkIter-1]
  local tx,ty,tz = normalize(xt-xp, yt-yp, zt-zp)
  cAnchorX,cAnchorY,cAnchorZ = xt,yt,zt
  cAnchorDX,cAnchorDY,cAnchorDZ = tx,ty,tz
end

local function fillWatertight()
  Material(matTrunk)
  local R = math.ceil(baseR + 4)
  local W = 2*R + 1
  local qx, qz = {}, {}
  for y=0, math.ceil(H) do
    local visited = {}
    local qh, qt = 1, 0
    local function key(ax,az) return (ax+R) + W*(az+R) + 1 end
    local function push(ax,az) qt=qt+1; qx[qt]=ax; qz[qt]=az; visited[key(ax,az)] = true end
    for x=-R, R do
      if Get(x,y,-R) == 0 and not visited[key(x,-R)] then push(x,-R) end
      if Get(x,y, R) == 0 and not visited[key(x, R)] then push(x, R) end
    end
    for z=-R, R do
      if Get(-R,y,z) == 0 and not visited[key(-R,z)] then push(-R,z) end
      if Get( R,y,z) == 0 and not visited[key( R,z)] then push( R,z) end
    end
    while qh <= qt do
      local cx, cz = qx[qh], qz[qh]; qh = qh + 1
      local nx, nz
      nx, nz = cx-1, cz; if nx >= -R and Get(nx,y,nz) == 0 and not visited[key(nx,nz)] then push(nx,nz) end
      nx, nz = cx+1, cz; if nx <=  R and Get(nx,y,nz) == 0 and not visited[key(nx,nz)] then push(nx,nz) end
      nx, nz = cx, cz-1; if nz >= -R and Get(cx,y,nz) == 0 and not visited[key(cx,nz)] then push(cx,nz) end
      nx, nz = cx, cz+1; if nz <=  R and Get(cx,y,nz) == 0 and not visited[key(cx,nz)] then push(cx,nz) end
    end
    for x=-R, R do for z=-R, R do if Get(x,y,z) == 0 and not visited[key(x,z)] then Set(x,y,z) end end end
  end
end

----------------------- Canopy helpers -----------------------
local gTrunkSize = 6.0 * pTrunkSize * pSize
local baseLeafL  = 120.0 * pSize * pLeafLengthScale
local petioleFrac= 0.12

local function leafletLengthFactor(t01, az, phase, L)
  local hz = 0.8 + 0.6 * (L / 120.0)
  local m  = 0.5 + 0.5*math.cos(TAU*(hz*t01 + phase))
  local ease = 0.5 - 0.5*math.cos(PI * m)
  local R = (1.0 - pHealth)
  local r_local = R * ease
  local keep = 1.0 - r_local
  if pHealth < 0.15 and keep < 0.08 then return 0.0 end
  return math.max(0.04, keep)
end

local function curvesForH(h)
  local t = sstep(0.0, 1.0, h ^ (0.5 + 1.5*(1.0 - B_BLEND_SOFT)))
  local phiMinDeg = lerp(1.0, 35.0, t)
  local phiMaxDeg = lerp(12.0, 86.0, t)
  local rStart = lerp(B_CROWN_CORE, 1.0, t)
  local outScale = lerp(B_OUTBIAS_TOP, 1.0, t)
  local sagDelay  = lerp(0.50, 0.20, t)
  local safeDelay = lerp(0.50, 0.25, t)
  local avoidScale = lerp(0.75, 1.00, t)
  return phiMinDeg, phiMaxDeg, rStart, outScale, sagDelay, safeDelay, avoidScale
end

local function samplePhiForH(h, k, az)
  local u = hash01(pRandom*0.73, k*1.11, az*0.37, 9.0)
  local phiMinDeg, phiMaxDeg = curvesForH(h)
  local span = math.max(0.0, phiMaxDeg - phiMinDeg)
  local e = lerp(0.45, 1.60, sstep(0.0,1.0,h))
  local uT = u ^ e
  local deg = phiMinDeg + span * uT
  if uT <= 0.20 then return math.rad(deg) end
  local mEnter = sstep(35.0, 60.0, deg)
  local mExit  = 1.0 - sstep(100.0, 125.0, deg)
  local midMask = mEnter * mExit
  local jitter = (hash01(pRandom*1.97, k*0.71, az*0.29, 2.0) - 0.5) * 0.24
  local azMod  = 1.0 + jitter
  local pullBaseDeg = lerp(28.0, 48.0, hash01(pRandom*2.61, k*0.19, az*0.11, 6.0))
  local shape = midMask ^ 0.85
  local pullDeg = pullBaseDeg * shape * azMod
  local degAdj = clamp(deg + pullDeg, phiMinDeg, B_LOWER_OUTLIER_MAX)
  return math.rad(degAdj)
end

local function lowMaskForPhiDeg(deg) return sstep(B_LOWER_MIN_DEG, B_LOWER_MAX_DEG, deg) end
local function gravityTerms(t, gGain, gPow) local ramp=sstep(0.0,0.60,t); local k2=gGain*(t^gPow)*ramp; return k2, k2*B_GRAV_GAIN end
local function outwardBase(outScale) return 0.04 * outScale end
local function outwardExtra(t, isLow) return (isLow and (0.06 * (1.0 - sstep(0.0, 0.30, t))) or 0.0) end

-- Per-step frond frame re-orthogonalization (milestone behaviour).
local function frameUpdate(tdx,tdy,tdz, rx,ry,rz, wx,wy,wz)
  local dd = tdx*rx + tdy*ry + tdz*rz
  local prx, pry, prz = rx - tdx*dd, ry - tdy*dd, rz - tdz*dd
  local prl = math.sqrt(prx*prx+pry*pry+prz*prz)
  if prl < 1e-6 then prx,pry,prz = cross(tdx,tdy,tdz, wx,wy,wz); prl = math.sqrt(prx*prx+pry*pry+prz*prz) end
  rx,ry,rz = prx/prl, pry/prl, prz/prl
  local bx,by,bz = cross(tdx,tdy,tdz, rx,ry,rz)
  return rx,ry,rz, bx,by,bz
end

----------------------- Frond (rachis + leaflets) -----------------------
local function generateFrond(ux,uy,uz, vx,vy,vz, wx,wy,wz,
  azimuth, phi, L, leafIndex,
  rStart, outScale, sagDelay, safeDelay, avoidScale,
  lowSagScale)

  local isLow = (lowSagScale or 1.0) < 0.999
  local PETIOLE_BOOST = 0.08

  local function clampTurn(prevx,prevy,prevz, tx,ty,tz, maxang)
    local pvx,pvy,pvz = normalize(prevx,prevy,prevz)
    local tvx,tvy,tvz = normalize(tx,ty,tz)
    local c = clamp(dot(pvx,pvy,pvz, tvx,tvy,tvz), -1.0, 1.0)
    local ang = math.acos(c)
    if ang <= maxang then return tvx,tvy,tvz end
    local t = (maxang / (ang + 1e-9))
    local bx,by,bz = pvx*(1.0 - t) + tvx*t, pvy*(1.0 - t) + tvy*t, pvz*(1.0 - t) + tvz*t
    return normalize(bx,by,bz)
  end

  local cosA, sinA = math.cos(azimuth), math.sin(azimuth)
  local Rx,Ry,Rz   = ux*cosA + vx*sinA, uy*cosA + vy*sinA, uz*cosA + vz*sinA
  local sx,sy,sz   = cAnchorX + Rx*(crownRad * rStart), cAnchorY + Ry*(crownRad * rStart), cAnchorZ + Rz*(crownRad * rStart)

  local cosP, sinP = math.cos(phi), math.sin(phi)
  local dx,dy,dz   = normalize(wx*cosP + Rx*sinP, wy*cosP + Ry*sinP, wz*cosP + Rz*sinP)

  -- Initial right/binormal exactly as milestone.
  local rx,ry,rz = cross(dx,dy,dz, wx,wy,wz)
  local rl = math.sqrt(rx*rx+ry*ry+rz*rz); if rl < 1e-6 then rx,ry,rz = 1,0,0; rl = 1 end
  rx,ry,rz = rx/rl, ry/rl, rz/rl
  local bx,by,bz = cross(dx,dy,dz, rx,ry,rz)

  -- Wobble
  local wobbleFreq = 1.2 + 1.6 * pLeafWobble + RandomFloat(-0.15, 0.15)
  local wobbleAmpBase  = (pLeafFill>=0.95) and (0.35 * pLeafWobble) or (0.55 * pLeafWobble)
  local wobblePhase= RandomFloat(0, TAU)

  local sign = ((leafIndex or 1) % 2 == 1) and 1 or -1
  local uProp = hash01(pRandom*1.11, (leafIndex or 0)*0.73, azimuth*0.17, 5.0)
  local kprop = 2.4 - 1.6 * pLeafVar; if kprop < 0.2 then kprop = 0.2 end
  local propensity = clamp(uProp ^ kprop, 0.0, 1.0)

  local steps = 48
  local seg   = L / steps

  -- Stem thickness from L
  local Lbar      = baseLeafL
  local L0        = B_STEM_L0_FRAC * Lbar
  local L1        = B_STEM_L1_FRAC * Lbar
  local stemFactor= sstep(L0, L1, L)
  local stemScale = (0.35 + B_STEM_TOP_GAIN * stemFactor)
  local stemBase  = math.max(0.35, B_STEM_BASE_COEF * gTrunkSize * stemScale)

  -- Curvature drivers
  local horiz   = math.max(0.0, math.sin(phi))
  local upness  = math.max(0.0, math.cos(phi))
  local gPow    = 3.0*upness + 0.6*horiz
  local gGainBase = (0.55 + 0.65*horiz) * pGravity
  local gGain = gGainBase * (lowSagScale or 1.0)

  local petioleSteps = math.max(1, math.floor((petioleFrac + (isLow and PETIOLE_BOOST or 0.0)) * steps))
  local baseOut = outwardBase(outScale)

  -- Wood-only path
  if pLeafFill <= 0.001 then
    local woodSegs = {}
    local px,py,pz = sx,sy,sz
    for i=1,steps do
      local t = i / steps
      local k2_base, k2_curve = gravityTerms(t, gGain, gPow)
      local gx,gy,gz = 0, -k2_curve, 0
      local extraOut = outwardExtra(t, isLow)
      local ox,oy,oz = Rx*(baseOut + extraOut), Ry*(baseOut + extraOut), Rz*(baseOut + extraOut)
      local tdx,tdy,tdz = normalize(dx+gx+ox, dy+gy+oy, dz+gz+oz)
      if isLow then
        local maxTurn = lerp(math.rad(22.0), math.rad(10.0), (t ^ 0.6))
        tdx,tdy,tdz = clampTurn(dx,dy,dz, tdx,tdy,tdz, maxTurn)
      end
      local nx,ny,nz
      if t < safeDelay then
        nx,ny,nz = px + tdx*seg, py + tdy*seg, pz + tdz*seg
      else
        local vx0,vy0,vz0 = (px+tdx*seg) - cAnchorX, (py+tdy*seg) - cAnchorY, (pz+tdz*seg) - cAnchorZ
        local proj = dot(vx0,vy0,vz0, wx,wy,wz)
        local rx0,ry0,rz0 = vx0 - wx*proj, vy0 - wy*proj, vz0 - wz*proj
        local rlen = math.sqrt(rx0*rx0 + ry0*ry0 + rz0*rz0)
        local avoidR = math.max((CR[pTrunkIter] or baseR)*0.6*avoidScale, 1.5*avoidScale)
        if rlen < avoidR then
          local push = (avoidR - rlen) + 0.2
          local pxdir,pydir,pzdir = rx0,ry0,rz0
          if rlen < 1e-6 then pxdir,pydir,pzdir = Rx,Ry,Rz; rlen=1 end
          pxdir,pydir,pzdir = pxdir/rlen, pydir/rlen, pzdir/rlen
          nx,ny,nz = px + tdx*seg + pxdir*push, py + tdy*seg + pydir*push, pz + tdz*seg + pzdir*push
          if isLow then
            local ndx,ndy,ndz = normalize(tdx + pxdir*0.12, tdy + pydir*0.12, tdz + pzdir*0.12)
            local maxTurn = lerp(math.rad(22.0), math.rad(10.0), (t ^ 0.6))
            tdx,tdy,tdz = clampTurn(dx,dy,dz, ndx,ndy,ndz, maxTurn)
          else
            tdx,tdy,tdz = normalize(tdx + pxdir*0.12, tdy + pydir*0.12, tdz + pzdir*0.12)
          end
        else
          nx,ny,nz = px + tdx*seg, py + tdy*seg, pz + tdz*seg
        end
      end
      local stemT = math.max(0.05,  stemBase * (1.0 - (t ^ 0.7)))
      local stemN = math.max(0.2,   stemBase * 0.12)
      woodSegs[#woodSegs+1] = {px,py,pz, nx,ny,nz, stemT, math.max(stemN, stemT*0.82)}
      rx,ry,rz, bx,by,bz = frameUpdate(tdx,tdy,tdz, rx,ry,rz, wx,wy,wz)
      dx,dy,dz = tdx,tdy,tdz
      px,py,pz = nx,ny,nz
    end
    local tipStop = math.max(petioleSteps+1, steps - math.floor(pTipBare * 0.5 * steps))
    Material(matStem)
    for i=1,math.min(#woodSegs, tipStop) do local s=woodSegs[i]; Line(s[1],s[2],s[3], s[4],s[5],s[6], s[7], s[8]) end
    return
  end

  -- Leafy path
  local minStride = 0.36
  local density   = math.max(0.001, pLeafFill)
  local spacing   = minStride / density

  local wMax      = (0.35 * L) * pLeafWidth
  local leafletR0 = math.max(0.30, 0.10 * stemBase)

  local sink = math.min(1.0, (CR[pTrunkIter] or baseR) * 0.20)
  local px,py,pz = sx - wx*sink, sy - wy*sink, sz - wz*sink
  local prevx,prevy,prevz = px,py,pz

  local woodSegs = {}
  local tipStopStep = math.max(petioleSteps+1, steps - math.floor(pTipBare * 0.5 * steps))

  local accLen, nextDrop = 0.0, spacing
  local dropIdx = 0

  local bandPhase = RandomFloat(0, TAU)
  local sideJit   = { [1]=RandomFloat(-0.15,0.15), [-1]=RandomFloat(-0.15,0.15) }
  local T = clamp( ((1.0 - pHealth) - 0.35) / 0.65, 0.0, 1.0 )
  local clusterRun = { [1]=0, [-1]=0 }
  local hPhase = RandomFloat(0, TAU)

  local rampVar = 0.90 + 0.20 * hash01(pRandom*2.37, (leafIndex or 0)*0.53, azimuth*0.19, 8.0)
  local rampSteps = math.max(2, math.floor(B_PETIOLE_RAMP_FRAC * rampVar * steps))

  for i=1,steps do
    local t  = i / steps
    local k2_base, k2_curve = gravityTerms(t, gGain, gPow)
    local gx,gy,gz = 0, -k2_curve, 0
    local extraOut = outwardExtra(t, isLow)
    local ox,oy,oz = Rx*(baseOut + extraOut), Ry*(baseOut + extraOut), Rz*(baseOut + extraOut)
    local tdx,tdy,tdz = normalize(dx+gx+ox, dy+gy+oy, dz+gz+oz)
    if isLow then
      local maxTurn = lerp(math.rad(22.0), math.rad(10.0), (t ^ 0.6))
      tdx,tdy,tdz = clampTurn(dx,dy,dz, tdx,tdy,tdz, maxTurn)
    end
    local nx,ny,nz
    if t < safeDelay then
      nx,ny,nz = px + tdx*seg, py + tdy*seg, pz + tdz*seg
    else
      local vx0,vy0,vz0 = (px+tdx*seg) - cAnchorX, (py+tdy*seg) - cAnchorY, (pz+tdz*seg) - cAnchorZ
      local proj = dot(vx0,vy0,vz0, wx,wy,wz)
      local rx0,ry0,rz0 = vx0 - wx*proj, vy0 - wy*proj, vz0 - wz*proj
      local rlen = math.sqrt(rx0*rx0 + ry0*ry0 + rz0*rz0)
      local avoidR = math.max((CR[pTrunkIter] or baseR)*0.6*avoidScale, 1.5*avoidScale)
      if rlen < avoidR then
        local push = (avoidR - rlen) + 0.2
        local pxdir,pydir,pzdir = rx0,ry0,rz0
        if rlen < 1e-6 then pxdir,pydir,pzdir = Rx,Ry,Rz; rlen=1 end
        pxdir,pydir,pzdir = pxdir/rlen, pydir/rlen, pzdir/rlen
        nx,ny,nz = px + tdx*seg + pxdir*push, py + tdy*seg + pydir*push, pz + tdz*seg + pzdir*push
        if isLow then
          local ndx,ndy,ndz = normalize(tdx + pxdir*0.12, tdy + pydir*0.12, tdz + pzdir*0.12)
          local maxTurn = lerp(math.rad(22.0), math.rad(10.0), (t ^ 0.6))
          tdx,tdy,tdz = clampTurn(dx,dy,dz, ndx,ndy,ndz, maxTurn)
        else
          tdx,tdy,tdz = normalize(tdx + pxdir*0.12, tdy + pydir*0.12, tdz + pzdir*0.12)
        end
      else
        nx,ny,nz = px + tdx*seg, py + tdy*seg, pz + tdz*seg
      end
    end

    local stemT = math.max(0.05,  stemBase * (1.0 - (t ^ 0.7)))
    local stemN = math.max(0.2,   stemBase * 0.12)
    woodSegs[#woodSegs+1] = {prevx,prevy,prevz, nx,ny,nz, stemT, math.max(stemN, stemT*0.82)}

    rx,ry,rz, bx,by,bz = frameUpdate(tdx,tdy,tdz, rx,ry,rz, wx,wy,wz)

    local sagN = clamp(k2_base / (0.55 + 0.65*math.max(0.0, math.sin(phi)) + 1e-6), 0.0, 1.5)
    local lenN = clamp(L / 140.0, 0.0, 1.0)
    local drv  = 0.62*sagN + 0.28*pGravity + 0.22*lenN
    local driver = clamp(drv^0.85, 0.0, 1.0)
    local strength = driver * propensity
    local twistMaxDeg = 6.0 + (120.0 - 6.0) * strength
    local twistMax = math.rad(twistMaxDeg) * (0.85 + 0.30*pLeafWobble)
    local rampTw = sstep(0.65 - 0.30*pGravity, 0.90, t)
    local theta = twistMax * rampTw * sign
    local cr, sr = math.cos(theta), math.sin(theta)
    local rx1,ry1,rz1 = rx*cr + bx*sr, ry*cr + by*sr, rz*cr + bz*sr

    local ds = math.sqrt((nx-px)^2 + (ny-py)^2 + (nz-pz)^2)
    accLen = accLen + ds

    if i > petioleSteps and i < steps-1 and i <= tipStopStep then
      while accLen >= nextDrop do
        local tLocal = (nextDrop - (accLen - ds))/ds
        local t01 = (i - 1 + tLocal) / steps

        local wEnv  = wMax * math.sin(PI * clamp(t01,0.0,1.0))
        wEnv = wEnv * (1.0 + 0.06 * (pLeafFill-0.5))

        local grow = 1.0
        local stepIdxFloat = (i - 1 + tLocal)
        local afterPetiole = stepIdxFloat - petioleSteps
        local rampStepsLoc = rampSteps
        if afterPetiole > 0 and afterPetiole < rampStepsLoc then
          grow = clamp(afterPetiole / rampStepsLoc, 0.0, 1.0)
        end

        local keepBase = leafletLengthFactor(t01, azimuth, hPhase, L)
        local j = 1.0 - 0.08*(1.0 - pHealth)*(hash01(pRandom, azimuth, dropIdx, 7.0)*2.0 - 1.0)
        local keep = clamp(keepBase * j, 0.0, 1.0)
        local w    = wEnv * keep * grow

        Material(matLeaf)
        local bothSides = (pLeafFill >= 0.95)
        local function drawSide(signSide)
          local function shouldDrop()
            if T <= 0.0 then return false end
            if clusterRun[signSide] > 0 then return true end
            local band = 0.5 + 0.5*math.cos(TAU*(0.6*t01 + bandPhase + 0.07*signSide + 0.05*sideJit[signSide]))
            local nh = hash01(pRandom*0.37 + azimuth*0.19, dropIdx*0.618 + signSide*0.11, L*0.013, 3.0)
            local score = 0.72*band + 0.28*nh
            return (score < T)
          end
          if shouldDrop() then
            if clusterRun[signSide] == 0 then
              local base = 1 + math.floor( (0.8*clamp(L/120.0, 0.6, 2.5) + 1.2*T) + 0.5 )
              local rnd  = 0 + math.floor( hash01(pRandom, azimuth*0.7, dropIdx*0.41, signSide*0.33) * 1.5 )
              clusterRun[signSide] = math.max(1, base + rnd)
            end
            clusterRun[signSide] = clusterRun[signSide] - 1
            return
          end

          local lr = leafletR0 * (1.0 - 0.85 * (t01 ^ 1.1))
          local leafDroop = (0.15 + 0.55 * pGravity) * (t01 ^ 0.9)

          local backPad = math.min(0.95*spacing, 0.8*seg)
          local cbx,cby,cbz = nx - tdx*backPad, ny - tdy*backPad, nz - tdz*backPad

          local railOff = (math.max(0.05, stemBase * (1.0 - (t ^ 0.7))) * 0.55) + 0.35
          local sbx,sby,sbz = cbx + rx1*railOff*signSide, cby + ry1*railOff*signSide, cbz + rz1*railOff*signSide

          local nibLen = math.max(0.28, 0.38*spacing)
          local nbx,nby,nbz = sbx - tdx*nibLen, sby - tdy*nibLen, sbz - tdz*nibLen
          local nibR = math.max(0.40, lr*0.9)
          Line(sbx,sby,sbz, nbx,nby,nbz, nibR, nibR)

          local und = (pLeafWobble<=0 and 0 or ((wobbleAmpBase * sstep((0.65-0.30*pGravity)*0.6, (0.65-0.30*pGravity), t01)) * math.sin(TAU*wobbleFreq*t01 + wobblePhase)))
          und = und * (signSide==1 and 1.0 or -0.85) * w
          local ex,ey,ez = sbx + rx1*w*signSide + bx*und, sby + ry1*w*signSide + by*und, sbz + rz1*w*signSide + bz*und

          ey = ey - w * leafDroop

          if pLeafletDip > 0.001 then
            local enter = sstep(0.10, 0.25, t01)
            local tail  = 1.0 - 0.70 * sstep(0.75, 1.00, t01)
            local along = enter * tail
            local gravK = 0.65 + 0.45 * pGravity
            local lowK  = isLow and 1.20 or 1.00
            local jit   = 0.90 + 0.20 * (hash01(pRandom*3.7, azimuth*0.23, dropIdx*0.11, signSide*0.17) - 0.5)
            local dipStrength = pLeafletDip * along * gravK * lowK * jit
            ey = ey - (dipStrength * w)
          end

          Line(sbx,sby,sbz, ex,ey,ez, lr, math.max(0.2, lr*0.8))
        end

        if w > 0.0 then
          if bothSides then drawSide( 1); drawSide(-1)
          else drawSide( altSide(dropIdx) ) end
        end

        dropIdx = dropIdx + 1
        nextDrop = nextDrop + spacing
      end
    end

    prevx,prevy,prevz = nx,ny,nz
    px,py,pz = nx,ny,nz
    dx,dy,dz = tdx,tdy,tdz
  end

  local woodSteps = #woodSegs
  local tipStop = math.max(petioleSteps+1, steps - math.floor(pTipBare * 0.5 * steps))
  Material(matStem)
  for i=1,math.min(woodSteps, tipStop) do local s=woodSegs[i]; Line(s[1],s[2],s[3], s[4],s[5],s[6], s[7], s[8]) end
end

----------------------- Low-frond azimuth weights (for DS) -----------------------
local AZ_BINS = 64
local LOWW = {}
local function azToBin(az) local u=(az%TAU)/TAU; local b=math.floor(u*AZ_BINS); if b<0 then b=0 end; if b>=AZ_BINS then b=AZ_BINS-1 end; return b end
local function blurWeights()
  if #LOWW ~= AZ_BINS then return end
  local tmp = {}
  for i=0,AZ_BINS-1 do
    local w = LOWW[i] or 0
    local wL = LOWW[(i-1+AZ_BINS)%AZ_BINS] or 0
    local wR = LOWW[(i+1)%AZ_BINS] or 0
    tmp[i] = (wL + 2*w + wR) * 0.25
  end
  for i=0,AZ_BINS-1 do LOWW[i] = tmp[i] end
end
local function lowWeightAtAz(az)
  if #LOWW ~= AZ_BINS then return 0.0 end
  return clamp(LOWW[azToBin(az)] or 0.0, 0.0, 1.0)
end

----------------------- Dead stems -----------------------
local function generateDeadFibres(ux,uy,uz, vx,vy,vz, wx,wy,wz, Lnom)
  if pDeadStemFrac <= 0.0 then return end
  if pRandom ~= 0 then Randomize(pRandom + 1001 + 77) end

  local bandFrac = math.max(DS_BAND_FRAC_MIN, DS_BAND_FRAC_TOP)
  local yTop   = CY[pTrunkIter] or 0
  local yBot   = CY[math.max(1, math.floor(pTrunkIter * (1.0 - bandFrac)))] or (yTop - 8.0)
  if yBot > yTop then yBot, yTop = yTop, yBot end
  local bandH  = math.max(1e-3, yTop - yBot)

  local midRing = clamp(math.floor(pTrunkIter * (1.0 - bandFrac*0.5)), 2, pTrunkIter)
  local rAvg    = math.max(1.0, CR[midRing] or baseR*0.6)
  local circ    = 2.0 * PI * rAvg

  local geomUnits = circ * bandH
  local baseCount = math.floor(DS_BASE_DENSITY * (geomUnits / 50.0))
  local n         = math.floor(baseCount * DS_COUNT_MAX_GAIN * pDeadStemFrac + 0.5)
  if n <= 0 then return end

  local clusterPhase = hash01(pRandom*4.11, Lnom*0.01, rAvg*0.1, 2.0) * TAU

  local function pickAzimuth(idx)
    local tries = 8
    local bestAz, bestW = nil, 1e9
    for t=1,tries do
      local u = (idx+t*1.37)*0.618
      local az0 = (u % 1.0) * TAU
      local cw = 0.5 + 0.5*math.cos(DS_CLUSTER_FREQ*az0 + clusterPhase)
      local bias = 1.0 - DS_CLUSTER_STRENGTH * cw
      az0 = az0 + (bias - 1.0) * 0.10
      local w = lowWeightAtAz(az0)
      if w < bestW then bestW, bestAz = w, az0 end
    end
    local step = TAU / AZ_BINS
    for s=1,4 do
      local aL = bestAz - s*step
      local aR = bestAz + s*step
      local wL = lowWeightAtAz(aL)
      local wR = lowWeightAtAz(aR)
      if wL < bestW then bestW, bestAz = wL, aL end
      if wR < bestW then bestW, bestAz = wR, aR end
    end
    local nudge = math.rad(DS_AZ_NUDGE_DEG) * (hash01(pRandom*5.31, idx*0.41, bestAz, 1.0) - 0.5)
    return bestAz + nudge, clamp(bestW, 0.0, 1.0)
  end

  Material(matDeadStem)
  if pRandom ~= 0 then Randomize(pRandom + 2002 + 77) end

  for i=1,n do
    local az, crowd = pickAzimuth(i)

    local uh = hash01(pRandom*6.13, i*0.71, az*0.33, 9.0)
    local y0 = lerp(yBot, yTop, 0.12 + 0.76*uh)
    y0 = y0 - 0.20 * crowd * bandH

    -- Nearest ring to y0
    local j = 2
    while j <= pTrunkIter and (CY[j] or 0) < y0 do j = j + 1 end
    local ring = clamp(j, 2, pTrunkIter)
    local cx,cy,cz = CX[ring], CY[ring], CZ[ring]

    -- Local axes at azimuth
    local ca,sa = math.cos(az), math.sin(az)
    local Rx,Ry,Rz = ux*ca + vx*sa, uy*ca + vy*sa, uz*ca + vz*sa

    -- Start from trunk center line
    local sx, sy, sz = cx, y0, cz

    -- Outward + downward (more down if crowded)
    local downBlend = 0.30 + DS_CROWD_DOWN_BIAS * crowd
    local dirx,diry,dirz = normalize(Rx*(1.0 - downBlend), Ry*(1.0 - downBlend) - downBlend, Rz*(1.0 - downBlend))

    -- Base length with variability and global DS length scale
    local ulen   = hash01(pRandom*7.01, i*0.91, az*0.17, 2.0)
    local Lbase  = lerp(DS_LEN_MIN_FRAC, DS_LEN_MAX_FRAC, ulen) * Lnom
    local outlier= hash01(pRandom*7.99, i*0.37, az*0.27, 3.0)
    if outlier > DS_LEN_OUTLIER_FRAC then Lbase = Lbase * DS_LEN_OUTLIER_GAIN end
    Lbase = Lbase * pDeadStemLength
    Lbase = Lbase * (1.0 - DS_CROWD_SHORTEN * crowd)

    -- Vertical taper: 0 = none, 1 = zero at band bottom
    local uTop = clamp(( (CY[pTrunkIter] or 0) - y0)/bandH, 0.0, 1.0)
    local taperF = 1.0 - pDeadStemTaper * uTop
    local Lf = math.max(10.0, Lbase * clamp(taperF, 0.0, 1.0))

    -- Thickness
    local baseT = math.max(DS_THICK_MIN, DS_THICK_COEF * gTrunkSize)
    local t0 = baseT
    local t1 = math.max(0.08, baseT * 0.65)

    -- March outwards
    local steps = 6
    local seg = Lf / steps
    local px,py,pz = sx,sy,sz
    local dx,dy,dz = dirx,diry,dirz
    for s=1,steps do
      local t = s/steps

      -- Gravity (scaled by deadstemgravity)
      local upness = clamp(-dy, 0.0, 1.0)
      local kgrav = (pDeadStemGravity<=0.0) and 0.0 or ( (0.35 + 0.65*pGravity) * (t ^ (1.8 + 0.7*upness)) * pDeadStemGravity )
      local gx,gy,gz = 0, -kgrav, 0

      -- Soft crown clearance
      local vx0,vy0,vz0 = px - cAnchorX, py - cAnchorY, pz - cAnchorZ
      local proj = dot(vx0,vy0,vz0, wx,wy,wz)
      local rx0,ry0,rz0 = vx0 - wx*proj, vy0 - wy*proj, vz0 - wz*proj
      local rlen = math.sqrt(rx0*rx0 + ry0*ry0 + rz0*rz0)
      local skirtR = crownRad * DS_CLEAR_R_FRAC
      local skirtPush = 0.0
      if rlen > skirtR then
        local over = rlen - skirtR
        skirtPush = DS_CLEAR_SOFT * over
      end
      local slideX,slideY,slideZ = -wx*0.05, -wy*0.05, -wz*0.05

      -- Early kink
      local kink = DS_KINK_AMP * math.sin(PI * clamp((t/DS_KINK_POS),0,1))
      local kx,ky,kz = ux*kink, 0, vz*kink

      local ndx,ndy,ndz = normalize(
        dx + gx + kx + slideX*skirtPush,
        dy + gy + ky + slideY*skirtPush,
        dz + gz + kz + slideZ*skirtPush
      )
      local nx,ny,nz = px + ndx*seg, py + ndy*seg, pz + ndz*seg

      local rA = (s==1) and (t0*1.15) or lerp(t0, t1, t)
      local rB = math.max(0.06, rA * 0.8)
      Line(px,py,pz, nx,ny,nz, rA, rB)

      dx,dy,dz = ndx,ndy,ndz
      px,py,pz = nx,ny,nz
    end

    -- Occasional tiny fork
    local forkChance = 0.12
    if hash01(pRandom*8.77, i*0.21, az*0.49, 5.0) < forkChance and Lf > 14.0 then
      local fx,fy,fz = dx,dy,dz
      local fLen = Lf * 0.25
      local stepsF = 3
      local segF = fLen / stepsF
      local side = (hash01(pRandom*8.99, i*0.33, az*0.61, 6.0) < 0.5) and -1 or 1
      local offx,offy,offz = cross(fx,fy,fz, wx,wy,wz); offx,offy,offz = normalize(offx,offy,offz)
      local fdx,fdy,fdz = normalize(fx + offx*0.25*side, fy + offy*0.15, fz + offz*0.25*side)
      local px2,py2,pz2 = px,py,pz
      for s=1,stepsF do
        local t = s/stepsF
        local fg = (pDeadStemGravity<=0.0) and 0.0 or (0.8 * pDeadStemGravity * (t ^ 1.6))
        local ndx,ndy,ndz = normalize(fdx, fdy - fg, fdz)
        local nx,ny,nz = px2 + ndx*segF, py2 + ndy*segF, pz2 + ndz*segF
        local rA = math.max(0.05, t1 * (1.0 - 0.6*t))
        local rB = math.max(0.05, rA*0.7)
        Line(px2,py2,pz2, nx,ny,nz, rA, rB)
        fdx,fdy,fdz = ndx,ndy,ndz; px2,py2,pz2 = nx,ny,nz
      end
    end
  end
end

----------------------- Canopy build -----------------------
local function buildCanopy()
  crownRad = math.max(0.2, ((CR[pTrunkIter] or baseR) * 0.15))
  local ux,uy,uz, vx,vy,vz, wx,wy,wz = makeBasisFromAxis(cAnchorDX, cAnchorDY, cAnchorDZ)

  local AZ, PHI, LEN = {}, {}, {}
  local RST, OBS, SDLY, FDLY, AVO, LSG = {}, {}, {}, {}, {}, {}

  for i=0,AZ_BINS-1 do LOWW[i] = 0.0 end

  if pRandom ~= 0 then Randomize(pRandom + 1001) end
  for k=1,pLeafCount do
    local az  = ((k-1)/pLeafCount) * TAU + RandomFloat(-0.06, 0.06)
    local uH = hash01(pRandom*0.91, k*0.37, az*0.13, 3.0)
    local skew = lerp(1.20, 0.45, B_UP_EXTREME)
    local h = (uH ^ skew)

    local phi = samplePhiForH(h, k, az)
    local deg = math.deg(phi)

    -- Optional extra low bias
    local lmask0 = lowMaskForPhiDeg(deg)
    if lmask0 < 1.0 and pMoreLowChance > 0.0 then
      local uBias = hash01(pRandom*1.77, k*0.59, az*0.41, 4.0)
      local strength = pMoreLowChance * (1.0 - lmask0) * (uBias ^ 1.5)
      local tgt = lerp(B_LOWER_MAX_DEG, B_LOWER_OUTLIER_MAX, hash01(pRandom*2.11, k*0.73, az*0.19, 6.0)*0.25)
      deg = lerp(deg, tgt, 0.65 * strength)
      phi = math.rad(deg)
    end

    -- Accumulate low-frond weight for DS placement
    local lowW = sstep(120.0, 150.0, deg)
    local b = math.floor(((az % TAU)/TAU) * AZ_BINS); if b<0 then b=0 end; if b>(AZ_BINS-1) then b=(AZ_BINS-1) end
    LOWW[b] = clamp((LOWW[b] or 0.0) + lowW, 0.0, 8.0)

    -- Low-band length bias
    local lowLenMask = sstep(115.0, 155.0, deg)
    local jitter = 0.90 + 0.20 * hash01(pRandom*3.13, k*0.27, az*0.41, 1.0)
    local lenBias = 1.0 - (B_LOW_LEN_BIAS_MAX * lowLenMask * jitter)

    local _, _, rStart, outScale, sagDelay, safeDelay, avoidScale = curvesForH(h)
    local lmask = lowMaskForPhiDeg(deg)
    rStart   = lerp(rStart, B_LOW_START_RIM, lmask)
    outScale = lerp(outScale, B_LOW_OUT_NUDGE, lmask)
    local lowSagScale = lerp(1.0, B_LOW_SAG_SCALE, lmask)

    local L   = baseLeafL*(1.0 + 0.35*math.sin(phi))*(1.0 + ((hash01(pRandom*1.77, k*0.29, az*0.41, 2.0)*2.0 - 1.0) * 0.5 * pLeafVar))
    L = math.max(24.0, L) * lenBias

    AZ[k], PHI[k], LEN[k] = az, phi, L
    RST[k], OBS[k], SDLY[k], FDLY[k], AVO[k], LSG[k] = rStart, outScale, sagDelay, safeDelay, avoidScale, lowSagScale
  end

  -- Normalize azimuth weights
  blurWeights()
  local maxW = 0.0
  for i=0,AZ_BINS-1 do if LOWW[i] > maxW then maxW = LOWW[i] end end
  if maxW < 1e-6 then maxW = 1.0 end
  for i=0,AZ_BINS-1 do LOWW[i] = clamp(LOWW[i] / maxW, 0.0, 1.0) end

  -- Dead stems first
  generateDeadFibres(ux,uy,uz, vx,vy,vz, wx,wy,wz, baseLeafL)

  -- Fronds last
  if pRandom ~= 0 then Randomize(pRandom + 2002) end
  for k=1,pLeafCount do
    generateFrond(ux,uy,uz, vx,vy,vz, wx,wy,wz,
      AZ[k], PHI[k], LEN[k], k,
      RST[k], OBS[k], SDLY[k], FDLY[k], AVO[k],
      LSG[k])
  end
end

----------------------- MAIN -----------------------
function init()
  if pRandom ~= 0 then Randomize(pRandom) end
  matTrunk    = CreateBrush(pTrunkBrush)
  matStem     = CreateBrush(pStemBrush)
  matLeaf     = CreateBrush(pLeafBrush)
  matDeadStem = CreateBrush(pDeadStemBrush)

  Vox(); Material(matTrunk); buildTrunk(); fillWatertight()
  Vox(); buildCanopy()
end
