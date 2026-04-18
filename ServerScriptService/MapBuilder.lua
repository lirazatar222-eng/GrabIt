-- ============================================================
-- MapBuilder.lua
-- Placement: Script inside ServerScriptService
-- ============================================================

local Workspace = game:GetService("Workspace")

-- Remove default Baseplate if it exists
local baseplate = Workspace:FindFirstChild("Baseplate")
if baseplate then baseplate:Destroy() end

local mapFolder  = Instance.new("Folder")
mapFolder.Name   = "Map"
mapFolder.Parent = Workspace

-- ── Helpers ───────────────────────────────────────────────────
local function makePart(size, pos, color, material)
    local p             = Instance.new("Part")
    p.Anchored          = true
    p.CanCollide        = true
    p.Size              = size
    p.Position          = pos
    p.BrickColor        = BrickColor.new(color)
    p.Material          = material or Enum.Material.SmoothPlastic
    p.TopSurface        = Enum.SurfaceType.Smooth
    p.BottomSurface     = Enum.SurfaceType.Smooth
    p.Parent            = mapFolder
    return p
end

local function makeWedge(size, cframe, color, material)
    local p             = Instance.new("WedgePart")
    p.Anchored          = true
    p.CanCollide        = true
    p.Size              = size
    p.CFrame            = cframe
    p.BrickColor        = BrickColor.new(color)
    p.Material          = material or Enum.Material.SmoothPlastic
    p.TopSurface        = Enum.SurfaceType.Smooth
    p.BottomSurface     = Enum.SurfaceType.Smooth
    p.Parent            = mapFolder
    return p
end

local function addLight(part, r, g, b)
    local l         = Instance.new("PointLight")
    l.Color         = Color3.fromRGB(r, g, b)
    l.Brightness    = 4
    l.Range         = 24
    l.Parent        = part
end

-- ═══════════════════════════════════════════════════════════════
-- GROUND  (Y=0, top surface at Y=1)
-- ═══════════════════════════════════════════════════════════════

makePart(Vector3.new(220, 2, 220), Vector3.new(0, -1, 0), "Bright green",   Enum.Material.Grass)

-- Stone path ring
for _, a in ipairs({0, 90, 180, 270}) do
    local r = math.rad(a)
    local p = Instance.new("Part")
    p.Anchored      = true
    p.CanCollide    = true
    p.Size          = Vector3.new(220, 1, 14)
    p.CFrame        = CFrame.new(0, 0, 0) * CFrame.Angles(0, r, 0) * CFrame.new(0, 0, -103)
    p.BrickColor    = BrickColor.new("Medium stone grey")
    p.Material      = Enum.Material.Cobblestone
    p.TopSurface    = Enum.SurfaceType.Smooth
    p.BottomSurface = Enum.SurfaceType.Smooth
    p.Parent        = mapFolder
end

-- Central plaza
makePart(Vector3.new(26, 1, 26), Vector3.new(0, 0, 0), "Light stone grey", Enum.Material.Cobblestone)

-- ═══════════════════════════════════════════════════════════════
-- SPAWN LOCATION  (centre of plaza)
-- ═══════════════════════════════════════════════════════════════

local spawn             = Instance.new("SpawnLocation")
spawn.Size              = Vector3.new(6, 1, 6)
spawn.Position          = Vector3.new(0, 0.5, 0)
spawn.BrickColor        = BrickColor.new("White")
spawn.Material          = Enum.Material.Neon
spawn.Anchored          = true
spawn.CanCollide        = true
spawn.TopSurface        = Enum.SurfaceType.Smooth
spawn.BottomSurface     = Enum.SurfaceType.Smooth
spawn.Neutral           = true   -- any team can use it
spawn.Duration          = 0
spawn.Parent            = Workspace

-- ═══════════════════════════════════════════════════════════════
-- ELEVATED PLATFORMS
-- ═══════════════════════════════════════════════════════════════

-- { x, z, height, sizeX, sizeZ, color }
local platforms = {
    {  50,  50,  8, 22, 22, "Bright blue"},
    { -50,  50,  8, 22, 22, "Bright red"},
    {  50, -50,  8, 22, 22, "Bright orange"},
    { -50, -50,  8, 22, 22, "Bright violet"},
    {   0,  72, 14, 18, 18, "Cyan"},
    {   0, -72, 14, 18, 18, "Lime green"},
    {  72,   0, 14, 18, 18, "Hot pink"},
    { -72,   0, 14, 18, 18, "Bright yellow"},
    {   0,   0, 22, 20, 20, "White"},  -- top centre
}

for _, d in ipairs(platforms) do
    local x, z, h, sx, sz, col = d[1], d[2], d[3], d[4], d[5], d[6]
    -- Platform slab
    makePart(Vector3.new(sx, 2, sz), Vector3.new(x, h, z), col)
    -- Support pillar
    makePart(Vector3.new(2.5, h, 2.5), Vector3.new(x, h/2, z), "Dark stone grey", Enum.Material.Concrete)
end

-- ═══════════════════════════════════════════════════════════════
-- RAMPS
-- ═══════════════════════════════════════════════════════════════

-- Corner platforms (height 8)
local cornerRamps = {
    {  50,  50, 180,  8},
    { -50,  50,   0,  8},
    {  50, -50,   0,  8},
    { -50, -50, 180,  8},
}
for _, d in ipairs(cornerRamps) do
    local x, z, a, h = d[1], d[2], math.rad(d[3]), d[4]
    makeWedge(
        Vector3.new(10, h, 16),
        CFrame.new(x, h/2, z) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, 15),
        "Sand yellow"
    )
end

-- Side platforms (height 14)
local sideRamps = {
    {   0,  72,  90, 14},
    {   0, -72, 270, 14},
    {  72,   0, 180, 14},
    { -72,   0,   0, 14},
}
for _, d in ipairs(sideRamps) do
    local x, z, a, h = d[1], d[2], math.rad(d[3]), d[4]
    makeWedge(
        Vector3.new(10, h, 20),
        CFrame.new(x, h/2, z) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, 17),
        "Sand yellow"
    )
end

-- Ramp to top-centre platform (height 22)
makeWedge(
    Vector3.new(10, 22, 24),
    CFrame.new(0, 11, 22) * CFrame.Angles(0, math.rad(180), 0),
    "Sand yellow"
)

-- ═══════════════════════════════════════════════════════════════
-- BOUNDARY WALLS
-- ═══════════════════════════════════════════════════════════════

local walls = {
    {Vector3.new(220, 24, 2),  Vector3.new(  0, 12,  111)},
    {Vector3.new(220, 24, 2),  Vector3.new(  0, 12, -111)},
    {Vector3.new(2,  24, 220), Vector3.new( 111, 12,   0)},
    {Vector3.new(2,  24, 220), Vector3.new(-111, 12,   0)},
}
for _, d in ipairs(walls) do
    makePart(d[1], d[2], "Sand green", Enum.Material.Concrete)
end

-- ═══════════════════════════════════════════════════════════════
-- INNER OBSTACLE WALLS
-- ═══════════════════════════════════════════════════════════════

local obstacles = {
    {Vector3.new(2, 10, 28), Vector3.new( 28, 5,  15)},
    {Vector3.new(2, 10, 28), Vector3.new(-28, 5, -15)},
    {Vector3.new(28, 10, 2), Vector3.new( 15, 5,  28)},
    {Vector3.new(28, 10, 2), Vector3.new(-15, 5, -28)},
    {Vector3.new(2, 10, 20), Vector3.new( 85, 5,  35)},
    {Vector3.new(2, 10, 20), Vector3.new(-85, 5, -35)},
    {Vector3.new(20, 10, 2), Vector3.new( 35, 5,  85)},
    {Vector3.new(20, 10, 2), Vector3.new(-35, 5, -85)},
}
for _, d in ipairs(obstacles) do
    makePart(d[1], d[2], "Brick yellow", Enum.Material.Brick)
end

-- ═══════════════════════════════════════════════════════════════
-- GLOWING PILLARS WITH LIGHTS
-- ═══════════════════════════════════════════════════════════════

local pillars = {
    { 14,  14, 255, 100, 100},
    {-14,  14, 100, 200, 255},
    { 14, -14, 100, 255, 150},
    {-14, -14, 255, 220,  80},
    { 42,  42, 255, 100, 200},
    {-42,  42, 100, 255, 200},
    { 42, -42, 200, 100, 255},
    {-42, -42, 255, 180,  60},
}
for _, d in ipairs(pillars) do
    local x, z, r, g, b = d[1], d[2], d[3], d[4], d[5]
    -- Shaft
    makePart(Vector3.new(2, 14, 2), Vector3.new(x, 7, z), "Dark stone grey", Enum.Material.Concrete)
    -- Glowing orb on top
    local orb = makePart(Vector3.new(3.5, 3.5, 3.5), Vector3.new(x, 16, z), "Bright yellow", Enum.Material.Neon)
    addLight(orb, r, g, b)
end

-- ═══════════════════════════════════════════════════════════════
-- TREES
-- ═══════════════════════════════════════════════════════════════

local trees = {
    { 88,  88}, {-88,  88}, { 88, -88}, {-88, -88},
    { 88,   0}, {-88,   0}, {  0,  88}, {  0, -88},
    { 62,  22}, {-62, -22}, { 22,  62}, {-22, -62},
}
for _, d in ipairs(trees) do
    local x, z = d[1], d[2]
    makePart(Vector3.new(2.5, 9,  2.5), Vector3.new(x, 4.5,  z), "Reddish brown", Enum.Material.Wood)
    makePart(Vector3.new(11,  6,  11),  Vector3.new(x, 11,   z), "Bright green",  Enum.Material.Grass)
    makePart(Vector3.new(7.5, 5,  7.5), Vector3.new(x, 16.5, z), "Bright green",  Enum.Material.Grass)
    makePart(Vector3.new(4,   4,  4),   Vector3.new(x, 21,   z), "Lime green",    Enum.Material.Grass)
end

-- ═══════════════════════════════════════════════════════════════
-- LIGHTING SETUP
-- ═══════════════════════════════════════════════════════════════

local lighting = game:GetService("Lighting")
lighting.Ambient          = Color3.fromRGB(100, 100, 120)
lighting.Brightness       = 2
lighting.OutdoorAmbient   = Color3.fromRGB(120, 130, 160)
lighting.TimeOfDay        = "14:00:00"
lighting.FogEnd           = 500
lighting.FogColor         = Color3.fromRGB(180, 200, 220)

print("[MapBuilder] Map built successfully!")
