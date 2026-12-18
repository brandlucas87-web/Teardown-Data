-- Scene-time geometry makes the debug route visible on every client.
-- All colours share one flat surface; markings cannot create driving bumps.
local radius = 35
local halfWidth = 5
local extent = 42
local arrows = {}
for i = 0, 3 do
    local angle = math.rad(45 + i * 90)
    local x, z = radius * math.sin(angle), -radius * math.cos(angle)
    local dx, dz = math.cos(angle), math.sin(angle)
    local tipX, tipZ = x + dx * 1.8, z + dz * 1.8
    for _, side in ipairs({-1, 1}) do
        arrows[#arrows + 1] = {
            x - dx * 0.8 - dz * side, z - dz * 0.8 + dx * side, tipX, tipZ
        }
    end
end

local function nearLine(x, z, line)
    local dx, dz = line[3] - line[1], line[4] - line[2]
    local t = math.max(0, math.min(1, ((x - line[1]) * dx + (z - line[2]) * dz) / (dx * dx + dz * dz)))
    local ex, ez = x - line[1] - t * dx, z - line[2] - t * dz
    return ex * ex + ez * ez < 0.04
end

function init()
    local concrete = CreateMaterial("masonry", 0.48, 0.48, 0.48, 1)
    local road = CreateMaterial("masonry", 0.12, 0.12, 0.12, 1)
    local white = CreateMaterial("masonry", 1, 1, 1, 1)
    local yellow = CreateMaterial("masonry", 1, 0.8, 0.1, 1)

    local function surface(x, z)
        local distance = math.sqrt(x * x + z * z)
        if distance < radius - halfWidth or distance > radius + halfWidth then return concrete end
        if distance < radius - halfWidth + 0.3 or distance > radius + halfWidth - 0.3 then return white end
        -- Timing line across checkpoint 1; drive clockwise from north to east.
        if math.abs(x) < 0.25 and z < 0 then return white end
        for _, arrow in ipairs(arrows) do
            if nearLine(x, z, arrow) then return white end
        end
        if math.abs(distance - radius) < 0.15 then return yellow end
        return road
    end

    -- Use one shape at the scene origin. Box coordinates are voxel positions;
    -- keeping them global avoids any dependence on per-tile Vox offsets.
    local cells = extent * 10
    Vox(0, 0, 0)
    Material(concrete)
    Box(-cells, 0, -cells, cells, 1, cells)

    -- Fill runs of matching colour on the same flat ground surface.
    for z = -cells, cells - 1 do
        local runStart = -cells
        local previous = surface((-cells + 0.5) * 0.1, (z + 0.5) * 0.1)
        for x = -cells + 1, cells do
            local current = x < cells and surface((x + 0.5) * 0.1, (z + 0.5) * 0.1) or nil
            if current ~= previous then
                if previous ~= concrete then
                    Material(previous)
                    Box(runStart, 0, z, x, 1, z + 1)
                end
                runStart, previous = x, current
            end
        end
    end
end
