-- ============================================================
-- ItemSpawner.server.lua
-- Placement: Script inside ServerScriptService
-- ============================================================

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService        = game:GetService("RunService")
local Workspace         = game:GetService("Workspace")
local ServerStorage     = game:GetService("ServerStorage")

-- ── Configuration ────────────────────────────────────────────
local GOOD_ITEM_COUNT    = 80
local BAD_ITEM_COUNT     = 8   -- half of original 15
local SPECIAL_ITEM_COUNT = 2    -- worth 10 points each

-- Spawn area — matches the 400x400 map
local AREA = {
    minX = -190, maxX = 190,
    minZ = -190, maxZ = 190,
    baseY = 3
}

local FLOAT_AMPLITUDE = 0.5
local FLOAT_SPEED     = 2.0
local SPIN_SPEED      = 1.2

-- ── Good item templates ───────────────────────────────────────
-- Each entry: { label, brickColor, material, shape, size, sparkleColor, icon }
-- shape: "Ball" | "Block" | "Cylinder"
local ITEM_TYPES = {
    {
        label = "STRAWBERRY ELEPHANT",
        color = "Hot pink",        material = Enum.Material.Neon,
        shape = "Ball", size = 2.4,
        sparkle = Color3.fromRGB(255, 100, 180), icon = "🐘"
    },
    {
        label = "SKIBIDI TOILET",
        color = "Bright yellow",   material = Enum.Material.Neon,
        shape = "Ball", size = 2.2,
        sparkle = Color3.fromRGB(255, 220, 50),  icon = "🚽"
    },
    {
        label = "MIAUL DRAGON",
        color = "Bright violet",   material = Enum.Material.Neon,
        shape = "Ball", size = 2.2,
        sparkle = Color3.fromRGB(180, 50, 255),  icon = "🐉"
    },
    {
        label = "CANELONI",
        color = "Bright orange",   material = Enum.Material.Neon,
        shape = "Ball", size = 2.0,
        sparkle = Color3.fromRGB(255, 140,  0),  icon = "🍝"
    },
    {
        label = "HEADLESS HORSEMAN",
        color = "Bright red",      material = Enum.Material.Neon,
        shape = "Ball", size = 2.2,
        sparkle = Color3.fromRGB(220, 50,  0),   icon = "🐴"
    },
    {
        label = "LABKA",
        color = "Bright green",    material = Enum.Material.Neon,
        shape = "Ball", size = 2.0,
        sparkle = Color3.fromRGB(80, 255, 80),   icon = "🐸"
    },
    {
        label = "TROLLDRON",
        color = "Dark stone grey", material = Enum.Material.Neon,
        shape = "Ball", size = 2.0,
        sparkle = Color3.fromRGB(130, 130, 150), icon = "🐲"
    },
    {
        label = "ORKELDRON",
        color = "Cyan",            material = Enum.Material.Neon,
        shape = "Ball", size = 2.0,
        sparkle = Color3.fromRGB(0, 210, 255),   icon = "👾"
    },
    {
        label = "WABYLDON",
        color = "Lime green",      material = Enum.Material.Neon,
        shape = "Ball", size = 2.2,
        sparkle = Color3.fromRGB(100, 255, 80),  icon = "🦎"
    },
    {
        label = "GIRAFFE CELESTRA",
        color = "Bright yellow",   material = Enum.Material.Neon,
        shape = "Ball", size = 2.4,
        sparkle = Color3.fromRGB(255, 200,  0),  icon = "🦒"
    },
}

-- ── Forbidden spawn zones (obstacles from MapBuilder) ────────
-- Each entry: { centerX, centerZ, radius }
-- Items will not spawn within radius studs of these centers
local FORBIDDEN_ZONES = {
    -- Rock formations
    { 58, -30, 13}, {-58,  30, 13}, { 30,  58, 13}, {-30, -58, 13},
    {112, -88, 13}, {-112, 88, 13}, { 88, 112, 13}, {-88,-112, 13},

    -- Crates & barrels
    { 30,  30,  8}, {-30, -30,  8}, { 30, -50,  8}, {-30,  50,  8},
    { 65,  18,  8}, {-65, -18,  8}, { 18,  65,  8}, {-18, -65,  8},
    { 95,  95,  8}, {-95,  95,  8}, { 95, -95,  8}, {-95, -95,  8},
    {148,  48,  8}, {-148,-48,  8}, { 48, 148,  8}, {-48,-148,  8},
    { 80, -30,  8}, {-80,  30,  8}, { 30, -80,  8}, {-30,  80,  8},

    -- East tunnel  (50×14 along X, centered ~(50,50))
    { 28,  50,  9}, { 40,  50,  9}, { 52,  50,  9}, { 64,  50,  9}, { 74,  50,  9},

    -- West tunnel  (14×50 along Z, centered ~(-50,-50))
    {-50, -28,  9}, {-50, -40,  9}, {-50, -52,  9}, {-50, -64,  9}, {-50, -74,  9},

    -- Sunken pits
    { 62, -62, 16}, {-62,  62, 16}, {135, 135, 16}, {-135,-135, 16},

    -- Center plaza + spawn (cobblestone square)
    {  0,   0, 24},

    -- Archway pillars
    {  0,  82,  6}, {  0, -82,  6}, { 82,   0,  6}, {-82,   0,  6},

    -- Glowing pillar bases
    { 20,  20,  5}, {-20,  20,  5}, { 20, -20,  5}, {-20, -20,  5},
    { 60,  60,  5}, {-60,  60,  5}, { 60, -60,  5}, {-60, -60,  5},
}

-- Maze NE corner bounding box (x > 100 AND z > 100)
local function isInMaze(x, z)
    return x > 98 and z > 98
end

local function isForbidden(x, z)
    if isInMaze(x, z) then return true end
    local x2, z2 = x, z
    for _, zone in ipairs(FORBIDDEN_ZONES) do
        local dx = x2 - zone[1]
        local dz = z2 - zone[2]
        if dx*dx + dz*dz < zone[3]*zone[3] then
            return true
        end
    end
    return false
end

-- Returns a safe (x, z) that avoids obstacles. Tries up to maxTries times.
local function safePosInArea(minX, maxX, minZ, maxZ)
    for _ = 1, 40 do
        local x = math.random(minX, maxX)
        local z = math.random(minZ, maxZ)
        if not isForbidden(x, z) then
            return x, z
        end
    end
    -- Fallback: keep trying in the open west half of the map
    for _ = 1, 40 do
        local x = math.random(-185, -10)
        local z = math.random(-185,  60)
        if not isForbidden(x, z) then return x, z end
    end
    return -100, -100  -- last resort
end

-- ── Wait for GameManager objects ─────────────────────────────
local gameStateValue      = ReplicatedStorage:WaitForChild("GameState")
local BE_ItemCollected    = ReplicatedStorage:WaitForChild("ItemCollected")
local BE_SetTotalItems    = ReplicatedStorage:WaitForChild("SetTotalItems")
local BE_PlayerEliminated = ReplicatedStorage:WaitForChild("PlayerEliminated")

-- ── Brainrot model templates (loaded from Workspace "Brainrot pack1") ──
local brainrotModels         = {}
local itemCleanup            = {}   -- [primaryPart] = function() destroy whole model end
local brainrotModelsByPrimary = {}  -- [primaryPart] = model  (for PivotTo animation)

task.spawn(function()
    local pack = Workspace:WaitForChild("Brainrot pack1", 15)
    if not pack then
        warn("[ItemSpawner] ⚠️  'Brainrot pack1' not found in Workspace — using fallback ball items.")
        return
    end
    for _, child in ipairs(pack:GetChildren()) do
        -- Accept Models, Parts, Unions, MeshParts
        if child:IsA("Model") or child:IsA("BasePart") then
            table.insert(brainrotModels, child)
        end
    end
    -- Move the pack to ServerStorage so the originals aren't visible on the map
    pack.Parent = ServerStorage
    print(string.format("[ItemSpawner] ✅  Loaded %d brainrot model templates.", #brainrotModels))
end)

-- ── Item containers ───────────────────────────────────────────
local itemsFolder       = Instance.new("Folder")
itemsFolder.Name        = "CollectibleItems"
itemsFolder.Parent      = Workspace

local activeGoodItems    = {}
local activeBadItems     = {}
local activeSpecialItems = {}
local basePositions      = {}
local touchDebounce      = {}

-- ── Build a good item ─────────────────────────────────────────
-- Tries to use a random model from "Brainrot pack1".
-- Falls back to the original coloured ball if no pack is loaded.
local function createGoodItem(x, z)

    -- ── BRAINROT MODEL PATH ───────────────────────────────────
    if #brainrotModels > 0 then
        local template = brainrotModels[math.random(1, #brainrotModels)]
        local model    = template:Clone()
        model.Name     = "BrainrotItem"

        -- Find the primary BasePart to use as animation anchor
        local primary = nil
        if model:IsA("BasePart") then
            primary = model
        elseif model:IsA("Model") then
            primary = model.PrimaryPart
            if not primary then
                for _, d in ipairs(model:GetDescendants()) do
                    if d:IsA("BasePart") then primary = d; break end
                end
            end
        end

        if not primary then
            model:Destroy()
            -- fall through to the ball fallback below
        else
            -- Anchor ALL parts (no welds) — animation uses model:PivotTo()
            if model:IsA("Model") then
                model.PrimaryPart = primary
                for _, d in ipairs(model:GetDescendants()) do
                    if d:IsA("BasePart") then
                        d.Anchored   = true
                        d.CanCollide = false
                        d.CastShadow = false
                    end
                end
            else
                primary.Anchored   = true
                primary.CanCollide = false
                primary.CastShadow = false
            end

            -- Place at game-ground level (AREA.baseY = 3 matches player spawn height)
            model:PivotTo(CFrame.new(x, AREA.baseY, z))

            -- Sparkles on primary
            local sparkles        = Instance.new("Sparkles")
            sparkles.SparkleColor = Color3.fromRGB(255, 200, 80)
            sparkles.Parent       = primary

            -- Billboard name tag
            local bb              = Instance.new("BillboardGui")
            bb.Size               = UDim2.new(0, 90, 0, 55)
            bb.StudsOffset        = Vector3.new(0, 4, 0)
            bb.AlwaysOnTop        = false
            bb.Parent             = primary

            local nameLabel       = Instance.new("TextLabel")
            nameLabel.Size        = UDim2.new(1, 0, 1, 0)
            nameLabel.BackgroundTransparency = 1
            nameLabel.Text        = template.Name:upper()
            nameLabel.TextScaled  = true
            nameLabel.TextColor3  = Color3.fromRGB(255, 255, 255)
            nameLabel.Font        = Enum.Font.GothamBold
            nameLabel.TextWrapped = true
            nameLabel.Parent      = bb
            local stroke          = Instance.new("UIStroke")
            stroke.Color          = Color3.fromRGB(0, 0, 0)
            stroke.Thickness      = 2.5
            stroke.Parent         = nameLabel

            primary:SetAttribute("ItemLabel", template.Name)

            -- Store model reference for PivotTo animation and cleanup
            brainrotModelsByPrimary[primary] = model
            local capturedModel = model
            itemCleanup[primary] = function()
                if capturedModel and capturedModel.Parent then
                    capturedModel:Destroy()
                elseif primary and primary.Parent then
                    primary:Destroy()
                end
            end

            model.Parent = itemsFolder
            -- NOTE: Touched is connected in spawnItems (after onGoodItemTouched is defined)
            return primary
        end
    end

    -- ── FALLBACK: original coloured ball ──────────────────────
    local template = ITEM_TYPES[math.random(1, #ITEM_TYPES)]
    local s        = template.size
    local p        = Instance.new("Part")
    p.Shape         = Enum.PartType.Ball
    p.Size          = Vector3.new(s, s, s)
    p.Anchored      = true
    p.CanCollide    = false
    p.CastShadow    = false
    p.Position      = Vector3.new(x, AREA.baseY, z)
    p.BrickColor    = BrickColor.new(template.color)
    p.Material      = template.material
    p.TopSurface    = Enum.SurfaceType.Smooth
    p.BottomSurface = Enum.SurfaceType.Smooth

    local sparkles        = Instance.new("Sparkles")
    sparkles.SparkleColor = template.sparkle
    sparkles.Parent       = p

    local bb              = Instance.new("BillboardGui")
    bb.Size               = UDim2.new(0, 44, 0, 44)
    bb.StudsOffset        = Vector3.new(0, s/2 + 1.2, 0)
    bb.AlwaysOnTop        = false
    bb.Parent             = p

    local icon            = Instance.new("TextLabel")
    icon.Size             = UDim2.new(0.7, 0, 0.7, 0)
    icon.Position         = UDim2.new(0.15, 0, 0, 0)
    icon.BackgroundTransparency = 1
    icon.Text             = template.icon
    icon.TextScaled       = true
    icon.Font             = Enum.Font.GothamBold
    icon.Parent           = bb

    local nameLabel       = Instance.new("TextLabel")
    nameLabel.Size        = UDim2.new(1, 0, 0.35, 0)
    nameLabel.Position    = UDim2.new(0, 0, 0.65, 0)
    nameLabel.BackgroundTransparency = 1
    nameLabel.Text        = template.label
    nameLabel.TextScaled  = true
    nameLabel.TextColor3  = Color3.fromRGB(255, 255, 255)
    nameLabel.Font        = Enum.Font.GothamBold
    nameLabel.Parent      = bb

    p:SetAttribute("ItemLabel", template.label)
    p.Parent = itemsFolder
    return p
end

-- ── Build a bad item ──────────────────────────────────────────
local function createBadItem(x, z)
    local p         = Instance.new("Part")
    p.Shape         = Enum.PartType.Ball
    p.Size          = Vector3.new(3, 3, 3)
    p.Position      = Vector3.new(x, AREA.baseY, z)
    p.Anchored      = true
    p.CanCollide    = false
    p.CastShadow    = false
    p.BrickColor    = BrickColor.new("Crimson")
    p.Material      = Enum.Material.Neon
    p.TopSurface    = Enum.SurfaceType.Smooth
    p.BottomSurface = Enum.SurfaceType.Smooth

    local sparkles          = Instance.new("Sparkles")
    sparkles.SparkleColor   = Color3.fromRGB(200, 0, 0)
    sparkles.Parent         = p

    local smoke             = Instance.new("Smoke")
    smoke.Color             = Color3.fromRGB(80, 0, 0)
    smoke.Opacity           = 0.2
    smoke.RiseVelocity      = 2
    smoke.Parent            = p

    local bb                = Instance.new("BillboardGui")
    bb.Size                 = UDim2.new(0, 44, 0, 44)
    bb.StudsOffset          = Vector3.new(0, 2.7, 0)
    bb.AlwaysOnTop          = false
    bb.Parent               = p

    local icon              = Instance.new("TextLabel")
    icon.Size               = UDim2.new(1, 0, 0.7, 0)
    icon.BackgroundTransparency = 1
    icon.Text               = "☠️"
    icon.TextScaled         = true
    icon.Font               = Enum.Font.GothamBold
    icon.Parent             = bb

    local nameLabel         = Instance.new("TextLabel")
    nameLabel.Size          = UDim2.new(1, 0, 0.35, 0)
    nameLabel.Position      = UDim2.new(0, 0, 0.65, 0)
    nameLabel.BackgroundTransparency = 1
    nameLabel.Text          = "L + RATIO"
    nameLabel.TextScaled    = true
    nameLabel.TextColor3    = Color3.fromRGB(255, 60, 60)
    nameLabel.Font          = Enum.Font.GothamBold
    nameLabel.Parent        = bb

    p.Parent = itemsFolder
    return p
end

-- ── Build a special item (10 pts) ────────────────────────────
local SPECIAL_TEMPLATES = {
    {
        label    = "SIGMA GRINDSET",
        color    = "Bright yellow",
        topColor = "Bright orange",
        sparkle  = Color3.fromRGB(255, 200, 0),
        light    = Color3.fromRGB(255, 180, 0),
        icon     = "🗿",
    },
    {
        label    = "OHIO RIZZ GOD",
        color    = "Cyan",
        topColor = "White",
        sparkle  = Color3.fromRGB(0, 220, 255),
        light    = Color3.fromRGB(80, 220, 255),
        icon     = "👑",
    },
}

local function createSpecialItem(x, z, templateIndex)
    local t  = SPECIAL_TEMPLATES[templateIndex] or SPECIAL_TEMPLATES[1]
    local s  = 5   -- much bigger than normal items (normal = ~2.2)

    -- Main body (large glowing ball)
    local p             = Instance.new("Part")
    p.Shape             = Enum.PartType.Ball
    p.Size              = Vector3.new(s, s, s)
    p.Position          = Vector3.new(x, AREA.baseY + 1, z)
    p.Anchored          = true
    p.CanCollide        = false
    p.CastShadow        = false
    p.BrickColor        = BrickColor.new(t.color)
    p.Material          = Enum.Material.Neon
    p.TopSurface        = Enum.SurfaceType.Smooth
    p.BottomSurface     = Enum.SurfaceType.Smooth

    -- Ring around it
    local ring          = Instance.new("Part")
    ring.Shape          = Enum.PartType.Cylinder
    ring.Size           = Vector3.new(0.6, s + 2.5, s + 2.5)
    ring.CFrame         = CFrame.new(x, AREA.baseY + 1, z) * CFrame.Angles(0, 0, math.pi/2)
    ring.Anchored       = true
    ring.CanCollide     = false
    ring.CastShadow     = false
    ring.BrickColor     = BrickColor.new(t.topColor)
    ring.Material       = Enum.Material.Neon
    ring.TopSurface     = Enum.SurfaceType.Smooth
    ring.BottomSurface  = Enum.SurfaceType.Smooth
    ring.Parent         = itemsFolder

    -- Store ring reference so we can delete it on collect
    p:SetAttribute("HasRing", true)
    ring.Name = "SpecialRing_" .. tostring(p)

    -- Heavy sparkles
    local sparkles          = Instance.new("Sparkles")
    sparkles.SparkleColor   = t.sparkle
    sparkles.Parent         = p

    -- Point light
    local light             = Instance.new("PointLight")
    light.Color             = t.light
    light.Brightness        = 6
    light.Range             = 35
    light.Parent            = p

    -- Billboard
    local bb                = Instance.new("BillboardGui")
    bb.Size                 = UDim2.new(0, 80, 0, 80)
    bb.StudsOffset          = Vector3.new(0, s/2 + 2, 0)
    bb.AlwaysOnTop          = false
    bb.Parent               = p

    local icon              = Instance.new("TextLabel")
    icon.Size               = UDim2.new(0.7, 0, 0.6, 0)
    icon.Position           = UDim2.new(0.15, 0, 0, 0)
    icon.BackgroundTransparency = 1
    icon.Text               = t.icon
    icon.TextScaled         = true
    icon.Font               = Enum.Font.GothamBold
    icon.Parent             = bb

    local pointsLbl         = Instance.new("TextLabel")
    pointsLbl.Size          = UDim2.new(1, 0, 0.28, 0)
    pointsLbl.Position      = UDim2.new(0, 0, 0.6, 0)
    pointsLbl.BackgroundTransparency = 1
    pointsLbl.Text          = "+10 pts!"
    pointsLbl.TextScaled    = true
    pointsLbl.TextColor3    = Color3.fromRGB(255, 230, 0)
    pointsLbl.Font          = Enum.Font.GothamBold
    pointsLbl.Parent        = bb

    local nameLbl           = Instance.new("TextLabel")
    nameLbl.Size            = UDim2.new(1, 0, 0.22, 0)
    nameLbl.Position        = UDim2.new(0, 0, 0.78, 0)
    nameLbl.BackgroundTransparency = 1
    nameLbl.Text            = t.label
    nameLbl.TextScaled      = true
    nameLbl.TextColor3      = Color3.fromRGB(255, 255, 255)
    nameLbl.Font            = Enum.Font.GothamBold
    nameLbl.Parent          = bb

    p:SetAttribute("ItemLabel", t.label)
    p:SetAttribute("RingRef",   ring)

    p.Parent = itemsFolder
    ring.Parent = itemsFolder
    return p, ring
end

-- ── Touch handlers ────────────────────────────────────────────
local function removeFromList(list, item)
    local idx = table.find(list, item)
    if idx then table.remove(list, idx) end
end

local function onGoodItemTouched(item, hit)
    if not item or not item.Parent then return end
    if gameStateValue.Value ~= "Playing" then return end
    if touchDebounce[item] then return end

    local player = Players:GetPlayerFromCharacter(hit.Parent)
    if not player then return end

    touchDebounce[item] = true
    removeFromList(activeGoodItems, item)
    basePositions[item] = nil

    -- Use cleanup function (destroys whole model) or plain destroy for ball items
    local cleanup = itemCleanup[item]
    itemCleanup[item] = nil
    if cleanup then
        cleanup()
    else
        local sparkles = item:FindFirstChild("Sparkles")
        if sparkles then sparkles:Destroy() end
        item:Destroy()
    end

    BE_ItemCollected:Fire(player)
end

local function onSpecialItemTouched(item, ring, hit)
    if not item or not item.Parent then return end
    if gameStateValue.Value ~= "Playing" then return end
    if touchDebounce[item] then return end

    local player = Players:GetPlayerFromCharacter(hit.Parent)
    if not player then return end

    touchDebounce[item] = true
    removeFromList(activeSpecialItems, item)
    basePositions[item] = nil

    if ring and ring.Parent then ring:Destroy() end
    item:Destroy()

    -- Fire once with value=10 so GameManager gives 10 points (not 1)
    BE_ItemCollected:Fire(player, 10)
end

local function onBadItemTouched(item, hit)
    if not item or not item.Parent then return end
    if gameStateValue.Value ~= "Playing" then return end
    if touchDebounce[item] then return end

    local player = Players:GetPlayerFromCharacter(hit.Parent)
    if not player then return end

    touchDebounce[item] = true
    removeFromList(activeBadItems, item)
    basePositions[item] = nil
    item:Destroy()

    BE_PlayerEliminated:Fire(player)
end

-- ── Spawn all items ───────────────────────────────────────────
local function spawnItems()
    itemsFolder:ClearAllChildren()
    activeGoodItems          = {}
    activeBadItems           = {}
    activeSpecialItems       = {}
    basePositions            = {}
    touchDebounce            = {}
    itemCleanup              = {}
    brainrotModelsByPrimary  = {}

    math.randomseed(tick())

    for _ = 1, GOOD_ITEM_COUNT do
        local x, z  = safePosInArea(AREA.minX, AREA.maxX, AREA.minZ, AREA.maxZ)
        local item  = createGoodItem(x, z)
        local phase = math.random() * math.pi * 2
        -- Use actual Part position as base (important for 3-D models whose
        -- primary part may be offset from the model's pivot centre)
        item:SetAttribute("Phase", phase)
        table.insert(activeGoodItems, item)

        -- basePosition: use AREA.baseY (the PivotTo target) for models,
        -- or AREA.baseY for ball fallback — same value, consistent.
        basePositions[item] = Vector3.new(x, AREA.baseY, z)
        -- NOTE: collection is handled by proximity detection in the Heartbeat loop,
        -- not by Touched, so that CFrame-animated items are reliably collectable.
    end

    for _ = 1, BAD_ITEM_COUNT do
        local x, z  = safePosInArea(AREA.minX, AREA.maxX, AREA.minZ, AREA.maxZ)
        local item  = createBadItem(x, z)
        local phase = math.random() * math.pi * 2
        basePositions[item] = Vector3.new(x, AREA.baseY, z)
        item:SetAttribute("Phase", phase)
        table.insert(activeBadItems, item)
        -- Bad items use Touched (they are simple Parts, not CFrame-animated models)
        item.Touched:Connect(function(hit) onBadItemTouched(item, hit) end)
    end

    -- Special items (10 pts each) — placed in open areas, not near edges
    for i = 1, SPECIAL_ITEM_COUNT do
        local x, z  = safePosInArea(-120, 120, -120, 120)
        local item, ring = createSpecialItem(x, z, i)
        local phase = math.random() * math.pi * 2
        basePositions[item] = Vector3.new(x, AREA.baseY + 1, z)
        item:SetAttribute("Phase", phase)
        table.insert(activeSpecialItems, {item = item, ring = ring})
        item.Touched:Connect(function(hit) onSpecialItemTouched(item, ring, hit) end)
    end

    BE_SetTotalItems:Fire(GOOD_ITEM_COUNT)
    print(string.format("[ItemSpawner] Spawned %d good + %d bad + %d special items.",
        GOOD_ITEM_COUNT, BAD_ITEM_COUNT, SPECIAL_ITEM_COUNT))
end

-- ── Animation ─────────────────────────────────────────────────
local function animateList(list, t)
    for _, item in ipairs(list) do
        if item and item.Parent then
            local base = basePositions[item]
            if base then
                local phase = item:GetAttribute("Phase") or 0
                local newY  = base.Y + math.sin(t * FLOAT_SPEED + phase) * FLOAT_AMPLITUDE
                local angle = (t * SPIN_SPEED + phase) % (math.pi * 2)
                local newCF = CFrame.new(base.X, newY, base.Z) * CFrame.Angles(0, angle, 0)

                local mdl = brainrotModelsByPrimary[item]
                if mdl and mdl.Parent then
                    mdl:PivotTo(newCF)   -- moves all anchored parts together
                else
                    item.CFrame = newCF  -- fallback ball
                end
            end
        end
    end
end

RunService.Heartbeat:Connect(function()
    if gameStateValue.Value ~= "Playing" then return end
    local t = tick()
    animateList(activeGoodItems, t)
    animateList(activeBadItems,  t)
    -- Animate special items (faster spin + bigger float)
    for _, entry in ipairs(activeSpecialItems) do
        local item = entry.item
        local ring = entry.ring
        if item and item.Parent then
            local base  = basePositions[item]
            if base then
                local phase = item:GetAttribute("Phase") or 0
                local newY  = base.Y + math.sin(t * 1.5 + phase) * 1.2
                local angle = (t * 2.0 + phase) % (math.pi * 2)
                item.CFrame = CFrame.new(base.X, newY, base.Z) * CFrame.Angles(0, angle, 0)
                if ring and ring.Parent then
                    ring.CFrame = CFrame.new(base.X, newY, base.Z)
                        * CFrame.Angles(t * 1.2, angle * 0.5, 0)
                end
            end
        end
    end

    -- ── Proximity collection (replaces Touched for CFrame-animated items) ──
    -- Touched events are unreliable on parts moved via CFrame/PivotTo every frame.
    -- We check player distance each Heartbeat instead.
    for _, p in ipairs(Players:GetPlayers()) do
        local char = p.Character
        if not char then continue end
        local root = char:FindFirstChild("HumanoidRootPart")
        if not root then continue end
        local rx, rz = root.Position.X, root.Position.Z

        -- Good items — collect radius 4 studs
        for i = #activeGoodItems, 1, -1 do
            local item = activeGoodItems[i]
            if item and item.Parent and not touchDebounce[item] then
                local base = basePositions[item]
                if base then
                    local dx, dz = rx - base.X, rz - base.Z
                    if dx*dx + dz*dz < 16 then
                        onGoodItemTouched(item, root)
                    end
                end
            end
        end

        -- Special items — collect radius 5 studs
        for i = #activeSpecialItems, 1, -1 do
            local entry = activeSpecialItems[i]
            local item, ring = entry.item, entry.ring
            if item and item.Parent and not touchDebounce[item] then
                local base = basePositions[item]
                if base then
                    local dx, dz = rx - base.X, rz - base.Z
                    if dx*dx + dz*dz < 25 then
                        onSpecialItemTouched(item, ring, root)
                    end
                end
            end
        end
    end
end)

-- ── State changes ─────────────────────────────────────────────
local function clearAll()
    itemsFolder:ClearAllChildren()
    activeGoodItems          = {}
    activeBadItems           = {}
    activeSpecialItems       = {}
    basePositions            = {}
    touchDebounce            = {}
    itemCleanup              = {}
    brainrotModelsByPrimary  = {}
end

gameStateValue.Changed:Connect(function(newState)
    if newState == "Playing" then
        spawnItems()
    elseif newState == "Ended" then
        task.delay(4, clearAll)
    elseif newState == "Waiting" then
        clearAll()
    end
end)

if gameStateValue.Value == "Playing" then
    spawnItems()
end
