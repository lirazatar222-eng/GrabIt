-- ============================================================
-- MapBuilder.server.lua
-- Map size: 400 x 400 studs
-- ============================================================

local Workspace = game:GetService("Workspace")

local baseplate = Workspace:FindFirstChild("Baseplate")
if baseplate then baseplate:Destroy() end

local mapFolder  = Instance.new("Folder")
mapFolder.Name   = "Map"
mapFolder.Parent = Workspace

-- ── Helpers ───────────────────────────────────────────────────
local function part(size, pos, color, material)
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

local function wedge(size, cf, color, material)
    local p             = Instance.new("WedgePart")
    p.Anchored          = true
    p.CanCollide        = true
    p.Size              = size
    p.CFrame            = cf
    p.BrickColor        = BrickColor.new(color)
    p.Material          = material or Enum.Material.SmoothPlastic
    p.TopSurface        = Enum.SurfaceType.Smooth
    p.BottomSurface     = Enum.SurfaceType.Smooth
    p.Parent            = mapFolder
    return p
end

local function cylinder(x, y, z, radius, height, color, material)
    local p             = Instance.new("Part")
    p.Shape             = Enum.PartType.Cylinder
    p.Anchored          = true
    p.CanCollide        = true
    p.Size              = Vector3.new(height, radius*2, radius*2)
    p.CFrame            = CFrame.new(x, y, z) * CFrame.Angles(0, 0, math.pi/2)
    p.BrickColor        = BrickColor.new(color)
    p.Material          = material or Enum.Material.SmoothPlastic
    p.TopSurface        = Enum.SurfaceType.Smooth
    p.BottomSurface     = Enum.SurfaceType.Smooth
    p.Parent            = mapFolder
    return p
end

local function addLight(p, r, g, b)
    local l         = Instance.new("PointLight")
    l.Color         = Color3.fromRGB(r, g, b)
    l.Brightness    = 4
    l.Range         = 30
    l.Parent        = p
end

-- ═══════════════════════════════════════════════════════════════
-- GROUND
-- ═══════════════════════════════════════════════════════════════

part(Vector3.new(400, 2, 400), Vector3.new(0, -1, 0),  "Bright green",     Enum.Material.Grass)
part(Vector3.new(36,  1,  36), Vector3.new(0,  0,  0), "Light stone grey", Enum.Material.Cobblestone)

-- Cross paths
part(Vector3.new(10, 1, 400), Vector3.new(0, 0, 0), "Sand yellow", Enum.Material.Ground)
part(Vector3.new(400, 1, 10), Vector3.new(0, 0, 0), "Sand yellow", Enum.Material.Ground)

-- Outer stone ring
for _, a in ipairs({0, 90, 180, 270}) do
    local r  = math.rad(a)
    local p2 = Instance.new("Part")
    p2.Anchored=true; p2.CanCollide=true
    p2.Size=Vector3.new(400, 1, 16)
    p2.CFrame=CFrame.new(0,0,0)*CFrame.Angles(0,r,0)*CFrame.new(0,0,-192)
    p2.BrickColor=BrickColor.new("Medium stone grey")
    p2.Material=Enum.Material.Cobblestone
    p2.TopSurface=Enum.SurfaceType.Smooth; p2.BottomSurface=Enum.SurfaceType.Smooth
    p2.Parent=mapFolder
end

-- Sunken pits
local pits = {
    { 62, -62}, {-62,  62},
    {135, 135}, {-135, -135},
}
for _, d in ipairs(pits) do
    part(Vector3.new(24, 6, 24), Vector3.new(d[1], -4, d[2]), "Dark stone grey", Enum.Material.Concrete)
    wedge(Vector3.new(10, 6, 12), CFrame.new(d[1], -1, d[2]+12)*CFrame.Angles(0,math.rad(180),0), "Sand yellow")
end

-- ═══════════════════════════════════════════════════════════════
-- GAME SPAWN (center of map, players teleported here on game start)
-- ═══════════════════════════════════════════════════════════════

local gameSpawn             = Instance.new("SpawnLocation")
gameSpawn.Name              = "GameSpawn"
gameSpawn.Size              = Vector3.new(10, 1, 10)
gameSpawn.Position          = Vector3.new(0, 0.5, 0)
gameSpawn.BrickColor        = BrickColor.new("White")
gameSpawn.Material          = Enum.Material.Neon
gameSpawn.Anchored          = true
gameSpawn.CanCollide        = true
gameSpawn.TopSurface        = Enum.SurfaceType.Smooth
gameSpawn.BottomSurface     = Enum.SurfaceType.Smooth
gameSpawn.Neutral           = false   -- players do NOT auto-spawn here
gameSpawn.Duration          = 0
gameSpawn.Parent            = Workspace

-- ═══════════════════════════════════════════════════════════════
-- LOBBY AREA  — floating sky island at Y=300, above the clouds
-- ═══════════════════════════════════════════════════════════════

local LOBBY_CX = 0      -- centered above the game map (X)
local LOBBY_CZ = 0      -- centered above the game map (Z)
local LOBBY_Y  = 300    -- high in the sky

local lobbyFolder       = Instance.new("Folder")
lobbyFolder.Name        = "Lobby"
lobbyFolder.Parent      = Workspace

local function lp(size, pos, color, material)
    local p             = Instance.new("Part")
    p.Anchored          = true
    p.CanCollide        = true
    p.Size              = size
    p.Position          = pos
    p.BrickColor        = BrickColor.new(color)
    p.Material          = material or Enum.Material.SmoothPlastic
    p.TopSurface        = Enum.SurfaceType.Smooth
    p.BottomSurface     = Enum.SurfaceType.Smooth
    p.Parent            = lobbyFolder
    return p
end

-- Island base (floating rock)
lp(Vector3.new(130, 14, 130), Vector3.new(LOBBY_CX, LOBBY_Y - 8, LOBBY_CZ), "Sand green",        Enum.Material.Grass)
lp(Vector3.new(110,  6, 110), Vector3.new(LOBBY_CX, LOBBY_Y - 4, LOBBY_CZ), "Medium stone grey", Enum.Material.Rock)
-- Top floor (open, no walls blocking view)
lp(Vector3.new(100, 1, 100), Vector3.new(LOBBY_CX, LOBBY_Y, LOBBY_CZ), "Pastel blue", Enum.Material.Marble)

-- Short railings (only 2 studs tall — see-through feel, not a wall)
lp(Vector3.new(100, 2, 1), Vector3.new(LOBBY_CX,    LOBBY_Y+1, LOBBY_CZ-50), "Bright blue", Enum.Material.SmoothPlastic)
lp(Vector3.new(100, 2, 1), Vector3.new(LOBBY_CX,    LOBBY_Y+1, LOBBY_CZ+50), "Bright blue", Enum.Material.SmoothPlastic)
lp(Vector3.new(1,   2, 100), Vector3.new(LOBBY_CX-50, LOBBY_Y+1, LOBBY_CZ),  "Bright blue", Enum.Material.SmoothPlastic)
lp(Vector3.new(1,   2, 100), Vector3.new(LOBBY_CX+50, LOBBY_Y+1, LOBBY_CZ),  "Bright blue", Enum.Material.SmoothPlastic)

-- "GRAB IT!" floating billboard above center (BillboardGui — no wall!)
local signPole = lp(Vector3.new(2, 20, 2), Vector3.new(LOBBY_CX, LOBBY_Y+10, LOBBY_CZ-20), "Dark stone grey", Enum.Material.Concrete)
local signBoard = lp(Vector3.new(40, 12, 2), Vector3.new(LOBBY_CX, LOBBY_Y+22, LOBBY_CZ-20), "Dark stone grey", Enum.Material.SmoothPlastic)
local signGui  = Instance.new("SurfaceGui")
signGui.Face   = Enum.NormalId.Back   -- faces toward spawn (positive Z)
signGui.Parent = signBoard
local signLabel = Instance.new("TextLabel")
signLabel.Size             = UDim2.new(1, 0, 0.6, 0)
signLabel.Position         = UDim2.new(0, 0, 0, 0)
signLabel.BackgroundTransparency = 1
signLabel.Text             = "GRAB IT!"
signLabel.TextColor3       = Color3.fromRGB(255, 220, 0)
signLabel.TextScaled       = true
signLabel.Font             = Enum.Font.GothamBold
signLabel.Parent           = signGui
local subLabel = Instance.new("TextLabel")
subLabel.Size              = UDim2.new(1, 0, 0.4, 0)
subLabel.Position          = UDim2.new(0, 0, 0.6, 0)
subLabel.BackgroundTransparency = 1
subLabel.Text              = "Collect · Avoid Skulls · Be the Best!"
subLabel.TextColor3        = Color3.fromRGB(200, 230, 255)
subLabel.TextScaled        = true
subLabel.Font              = Enum.Font.Gotham
subLabel.Parent            = signGui

-- Neon light on sign
local signLight = Instance.new("PointLight")
signLight.Color      = Color3.fromRGB(255, 220, 80)
signLight.Brightness = 3
signLight.Range      = 30
signLight.Parent     = signBoard

-- 4 corner pillars with lights
local lobbyPillars = {
    {LOBBY_CX-44, LOBBY_CZ-44},
    {LOBBY_CX+44, LOBBY_CZ-44},
    {LOBBY_CX-44, LOBBY_CZ+44},
    {LOBBY_CX+44, LOBBY_CZ+44},
}
for _, d in ipairs(lobbyPillars) do
    lp(Vector3.new(4, 18, 4), Vector3.new(d[1], LOBBY_Y+9,  d[2]), "Dark stone grey", Enum.Material.Concrete)
    local orb = lp(Vector3.new(5, 5, 5), Vector3.new(d[1], LOBBY_Y+19, d[2]), "Bright yellow", Enum.Material.Neon)
    local l   = Instance.new("PointLight")
    l.Color      = Color3.fromRGB(180, 220, 255)
    l.Brightness = 5
    l.Range      = 50
    l.Parent     = orb
end

-- Stalactites under the island
for i = 1, 10 do
    local angle = (i / 10) * math.pi * 2
    local rx = math.cos(angle) * 38
    local rz = math.sin(angle) * 38
    local h  = math.random(8, 22)
    lp(Vector3.new(4, h, 4),
        Vector3.new(LOBBY_CX + rx, LOBBY_Y - 8 - h/2, LOBBY_CZ + rz),
        "Sand green", Enum.Material.Grass)
end

-- Lobby SpawnLocation (default spawn for all players)
local lobbySpawn             = Instance.new("SpawnLocation")
lobbySpawn.Name              = "LobbySpawn"
lobbySpawn.Size              = Vector3.new(10, 1, 10)
lobbySpawn.Position          = Vector3.new(LOBBY_CX, LOBBY_Y + 0.5, LOBBY_CZ)
lobbySpawn.BrickColor        = BrickColor.new("Cyan")
lobbySpawn.Material          = Enum.Material.Neon
lobbySpawn.Anchored          = true
lobbySpawn.CanCollide        = true
lobbySpawn.TopSurface        = Enum.SurfaceType.Smooth
lobbySpawn.BottomSurface     = Enum.SurfaceType.Smooth
lobbySpawn.Neutral           = true
lobbySpawn.Duration          = 0
lobbySpawn.Parent            = Workspace

-- ═══════════════════════════════════════════════════════════════
-- ELEVATED PLATFORMS
-- ═══════════════════════════════════════════════════════════════

local platforms = {
    {  86,  86,  8, 32, 32, "Bright blue"},
    { -86,  86,  8, 32, 32, "Bright red"},
    {  86, -86,  8, 32, 32, "Bright orange"},
    { -86, -86,  8, 32, 32, "Bright violet"},
    {   0, 124, 14, 26, 26, "Cyan"},
    {   0,-124, 14, 26, 26, "Lime green"},
    { 124,   0, 14, 26, 26, "Hot pink"},
    {-124,   0, 14, 26, 26, "Bright yellow"},
    {   0,   0, 20, 26, 26, "White"},
}
for _, d in ipairs(platforms) do
    local x,z,h,sx,sz,col = d[1],d[2],d[3],d[4],d[5],d[6]
    part(Vector3.new(sx, 2, sz), Vector3.new(x, h, z), col)
    part(Vector3.new(3, h, 3),   Vector3.new(x, h/2, z), "Dark stone grey", Enum.Material.Concrete)
    part(Vector3.new(sx-4, 1, sz-4), Vector3.new(x, h-4, z), "Dark stone grey", Enum.Material.Concrete)
end

-- ═══════════════════════════════════════════════════════════════
-- RAMPS
-- ═══════════════════════════════════════════════════════════════

local cornerRamps = {
    {  86,  86, 180, 8}, { -86,  86,   0, 8},
    {  86, -86,   0, 8}, { -86, -86, 180, 8},
}
for _, d in ipairs(cornerRamps) do
    local x,z,a,h = d[1],d[2],math.rad(d[3]),d[4]
    wedge(Vector3.new(12,h,20), CFrame.new(x,h/2,z)*CFrame.Angles(0,a,0)*CFrame.new(0,0,21), "Sand yellow")
end

local sideRamps = {
    {   0, 124,  90, 14}, {   0,-124, 270, 14},
    { 124,   0, 180, 14}, {-124,   0,   0, 14},
}
for _, d in ipairs(sideRamps) do
    local x,z,a,h = d[1],d[2],math.rad(d[3]),d[4]
    wedge(Vector3.new(12,h,24), CFrame.new(x,h/2,z)*CFrame.Angles(0,a,0)*CFrame.new(0,0,25), "Sand yellow")
end

wedge(Vector3.new(12,20,28), CFrame.new(0,10,26)*CFrame.Angles(0,math.rad(180),0), "Sand yellow")

-- ═══════════════════════════════════════════════════════════════
-- TUNNELS
-- ═══════════════════════════════════════════════════════════════

-- Tunnel east
part(Vector3.new(50, 10, 14), Vector3.new( 50, 5,  50), "Dark stone grey", Enum.Material.Concrete)
part(Vector3.new(50,  4,  2), Vector3.new( 50, 2,  43), "Dark stone grey", Enum.Material.Concrete)
part(Vector3.new(50,  4,  2), Vector3.new( 50, 2,  57), "Dark stone grey", Enum.Material.Concrete)

-- Tunnel west
part(Vector3.new(14, 10, 50), Vector3.new(-50, 5, -50), "Dark stone grey", Enum.Material.Concrete)
part(Vector3.new( 2,  4, 50), Vector3.new(-43, 2, -50), "Dark stone grey", Enum.Material.Concrete)
part(Vector3.new( 2,  4, 50), Vector3.new(-57, 2, -50), "Dark stone grey", Enum.Material.Concrete)

-- ═══════════════════════════════════════════════════════════════
-- MAZE (north-east corner)
-- ═══════════════════════════════════════════════════════════════

local mazeWalls = {
    {2, 40,  108, 137}, {2, 40,  130, 108},
    {2, 30,  150, 124}, {30, 2,  124, 150},
    {30, 2,  108, 116}, {2, 22,  116, 143},
    {22, 2,  143, 112}, {2, 16,  130, 130},
}
for _, d in ipairs(mazeWalls) do
    part(Vector3.new(d[1], 10, d[2]), Vector3.new(d[3], 5, d[4]), "Brick yellow", Enum.Material.Brick)
end

-- ═══════════════════════════════════════════════════════════════
-- CRATES & BARRELS
-- ═══════════════════════════════════════════════════════════════

local crateSpots = {
    { 30, 30},{-30,-30},{ 30,-50},{-30, 50},
    { 65, 18},{-65,-18},{ 18, 65},{-18,-65},
    { 95, 95},{-95, 95},{ 95,-95},{-95,-95},
    {148, 48},{-148,-48},{48,148},{-48,-148},
    { 80,-30},{-80, 30},{ 30,-80},{-30, 80},
}
for i, d in ipairs(crateSpots) do
    if i % 3 == 0 then
        cylinder(d[1], 3, d[2], 2.5, 5, "Reddish brown", Enum.Material.Wood)
        cylinder(d[1], 6, d[2], 2.6, 0.6, "Dark orange", Enum.Material.Metal)
    elseif i % 3 == 1 then
        part(Vector3.new(5,5,5), Vector3.new(d[1],  2.5, d[2]),   "Dark orange",   Enum.Material.Wood)
        part(Vector3.new(5,5,5), Vector3.new(d[1],  7.5, d[2]+2), "Reddish brown", Enum.Material.Wood)
    else
        part(Vector3.new(7,7,7), Vector3.new(d[1], 3.5, d[2]), "Dark orange", Enum.Material.Wood)
    end
end

-- ═══════════════════════════════════════════════════════════════
-- ROCK FORMATIONS
-- ═══════════════════════════════════════════════════════════════

local rocks = {
    { 58,-30},{-58, 30},{ 30, 58},{-30,-58},
    {112,-88},{-112, 88},{88,112},{-88,-112},
}
for _, d in ipairs(rocks) do
    local x, z = d[1], d[2]
    part(Vector3.new(8, 6, 8),  Vector3.new(x,   3,   z),   "Medium stone grey", Enum.Material.Rock)
    part(Vector3.new(5, 9, 5),  Vector3.new(x+4, 4.5, z+2), "Dark stone grey",   Enum.Material.Rock)
    part(Vector3.new(6, 5, 6),  Vector3.new(x-3, 2.5, z-3), "Sand green",        Enum.Material.Rock)
end

-- ═══════════════════════════════════════════════════════════════
-- ARCHWAYS
-- ═══════════════════════════════════════════════════════════════

local arches = {
    {  0,  82,  0}, {  0, -82,  0},
    { 82,   0, 90}, {-82,   0, 90},
}
for _, d in ipairs(arches) do
    local x, z, a = d[1], d[2], math.rad(d[3])
    local cf = CFrame.new(x, 0, z) * CFrame.Angles(0, a, 0)

    local lp = Instance.new("Part")
    lp.Anchored=true; lp.CanCollide=true
    lp.Size=Vector3.new(4,14,4); lp.CFrame=cf*CFrame.new(-6,7,0)
    lp.BrickColor=BrickColor.new("Medium stone grey"); lp.Material=Enum.Material.Concrete
    lp.TopSurface=Enum.SurfaceType.Smooth; lp.BottomSurface=Enum.SurfaceType.Smooth
    lp.Parent=mapFolder

    local rp=lp:Clone(); rp.CFrame=cf*CFrame.new(6,7,0); rp.Parent=mapFolder

    local sp=Instance.new("Part")
    sp.Anchored=true; sp.CanCollide=true
    sp.Size=Vector3.new(16,4,4); sp.CFrame=cf*CFrame.new(0,15,0)
    sp.BrickColor=BrickColor.new("Medium stone grey"); sp.Material=Enum.Material.Concrete
    sp.TopSurface=Enum.SurfaceType.Smooth; sp.BottomSurface=Enum.SurfaceType.Smooth
    sp.Parent=mapFolder
end

-- ═══════════════════════════════════════════════════════════════
-- BRIDGE (top centre ↔ north platform)
-- ═══════════════════════════════════════════════════════════════

part(Vector3.new(8, 1, 48), Vector3.new(0, 21, 64), "Light stone grey", Enum.Material.Concrete)
part(Vector3.new(1, 3, 48), Vector3.new(-5, 22.5, 64), "Dark stone grey", Enum.Material.Metal)
part(Vector3.new(1, 3, 48), Vector3.new( 5, 22.5, 64), "Dark stone grey", Enum.Material.Metal)

-- ═══════════════════════════════════════════════════════════════
-- BOUNDARY WALLS
-- ═══════════════════════════════════════════════════════════════

local walls = {
    {Vector3.new(400, 30, 2),  Vector3.new(   0, 14,  202)},
    {Vector3.new(400, 30, 2),  Vector3.new(   0, 14, -202)},
    {Vector3.new(2,  30, 400), Vector3.new( 202, 14,    0)},
    {Vector3.new(2,  30, 400), Vector3.new(-202, 14,    0)},
}
for _, d in ipairs(walls) do
    part(d[1], d[2], "Sand green", Enum.Material.Concrete)
end

-- ═══════════════════════════════════════════════════════════════
-- GLOWING PILLARS
-- ═══════════════════════════════════════════════════════════════

local pillars = {
    { 20, 20, 255,100,100},{-20, 20,100,200,255},
    { 20,-20, 100,255,150},{-20,-20,255,220, 80},
    { 60, 60, 255,100,200},{-60, 60,100,255,200},
    { 60,-60, 200,100,255},{-60,-60,255,180, 60},
}
for _, d in ipairs(pillars) do
    local x,z,r,g,b = d[1],d[2],d[3],d[4],d[5]
    part(Vector3.new(2.5,16,2.5), Vector3.new(x,8,z), "Dark stone grey", Enum.Material.Concrete)
    local orb = part(Vector3.new(4,4,4), Vector3.new(x,18,z), "Bright yellow", Enum.Material.Neon)
    addLight(orb, r, g, b)
end

-- ═══════════════════════════════════════════════════════════════
-- TREES
-- ═══════════════════════════════════════════════════════════════

local trees = {
    {158,158},{-158,158},{158,-158},{-158,-158},
    {158,  0},{-158,  0},{  0, 158},{  0,-158},
    {110, 42},{-110,-42},{ 42, 110},{ -42,-110},
    { 85,140},{-85,-140},{140,  85},{-140, -85},
}
for _, d in ipairs(trees) do
    local x, z = d[1], d[2]
    cylinder(x, 6, z, 1.4, 12, "Reddish brown", Enum.Material.Wood)
    part(Vector3.new(14, 7, 14), Vector3.new(x, 13,   z), "Bright green", Enum.Material.Grass)
    part(Vector3.new(10, 6, 10), Vector3.new(x, 19.5, z), "Bright green", Enum.Material.Grass)
    part(Vector3.new( 6, 5,  6), Vector3.new(x, 25,   z), "Lime green",   Enum.Material.Grass)
end

-- ═══════════════════════════════════════════════════════════════
-- LIGHTING
-- ═══════════════════════════════════════════════════════════════

local lighting              = game:GetService("Lighting")
lighting.Ambient            = Color3.fromRGB(90, 90, 110)
lighting.Brightness         = 2
lighting.OutdoorAmbient     = Color3.fromRGB(110, 120, 150)
lighting.TimeOfDay          = "14:00:00"
lighting.FogEnd             = 800
lighting.FogColor           = Color3.fromRGB(180, 200, 220)

print("[MapBuilder] Map built successfully!")
