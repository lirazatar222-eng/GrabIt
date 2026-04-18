-- ============================================================
-- ItemSpawner.server.lua
-- Placement: Script inside ServerScriptService
-- ============================================================

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService        = game:GetService("RunService")
local Workspace         = game:GetService("Workspace")

-- ── Configuration ────────────────────────────────────────────
local GOOD_ITEM_COUNT    = 80
local BAD_ITEM_COUNT     = 15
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
        label = "Star",
        color = "Bright yellow", material = Enum.Material.Neon,
        shape = "Ball", size = 2.4,
        sparkle = Color3.fromRGB(255, 220, 50), icon = "★"
    },
    {
        label = "Gem",
        color = "Hot pink", material = Enum.Material.Neon,
        shape = "Ball", size = 2.2,
        sparkle = Color3.fromRGB(255, 80, 200), icon = "💎"
    },
    {
        label = "Coin",
        color = "Bright yellow", material = Enum.Material.Metal,
        shape = "Cylinder", size = 2.0,
        sparkle = Color3.fromRGB(255, 200, 0), icon = "🪙"
    },
    {
        label = "Crystal",
        color = "Cyan", material = Enum.Material.Neon,
        shape = "Ball", size = 2.0,
        sparkle = Color3.fromRGB(0, 220, 255), icon = "🔷"
    },
    {
        label = "Ruby",
        color = "Crimson", material = Enum.Material.Neon,
        shape = "Ball", size = 2.0,
        sparkle = Color3.fromRGB(255, 30, 30), icon = "🔴"
    },
    {
        label = "Emerald",
        color = "Bright green", material = Enum.Material.Neon,
        shape = "Ball", size = 2.0,
        sparkle = Color3.fromRGB(50, 255, 100), icon = "🟢"
    },
    {
        label = "Potion",
        color = "Lime green", material = Enum.Material.Glass,
        shape = "Cylinder", size = 1.8,
        sparkle = Color3.fromRGB(100, 255, 80), icon = "🧪"
    },
    {
        label = "Sapphire",
        color = "Bright blue", material = Enum.Material.Neon,
        shape = "Ball", size = 2.0,
        sparkle = Color3.fromRGB(50, 100, 255), icon = "🔵"
    },
    {
        label = "Cube",
        color = "Bright violet", material = Enum.Material.Neon,
        shape = "Block", size = 2.2,
        sparkle = Color3.fromRGB(150, 50, 255), icon = "🟪"
    },
    {
        label = "Pearl",
        color = "White", material = Enum.Material.Neon,
        shape = "Ball", size = 2.0,
        sparkle = Color3.fromRGB(220, 220, 255), icon = "⚪"
    },
    {
        label = "Amber",
        color = "Bright orange", material = Enum.Material.Neon,
        shape = "Ball", size = 2.2,
        sparkle = Color3.fromRGB(255, 140, 0), icon = "🟠"
    },
    {
        label = "Diamond",
        color = "White", material = Enum.Material.Glass,
        shape = "Ball", size = 2.4,
        sparkle = Color3.fromRGB(200, 230, 255), icon = "💠"
    },
}

-- ── Wait for GameManager objects ─────────────────────────────
local gameStateValue      = ReplicatedStorage:WaitForChild("GameState")
local BE_ItemCollected    = ReplicatedStorage:WaitForChild("ItemCollected")
local BE_SetTotalItems    = ReplicatedStorage:WaitForChild("SetTotalItems")
local BE_PlayerEliminated = ReplicatedStorage:WaitForChild("PlayerEliminated")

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
local function createGoodItem(x, z)
    local template = ITEM_TYPES[math.random(1, #ITEM_TYPES)]
    local s        = template.size

    local p
    if template.shape == "Cylinder" then
        p           = Instance.new("Part")
        p.Shape     = Enum.PartType.Cylinder
        p.Size      = Vector3.new(s * 0.6, s, s)
    elseif template.shape == "Block" then
        p           = Instance.new("Part")
        p.Size      = Vector3.new(s, s, s)
    else
        p           = Instance.new("Part")
        p.Shape     = Enum.PartType.Ball
        p.Size      = Vector3.new(s, s, s)
    end

    p.Anchored      = true
    p.CanCollide    = false
    p.CastShadow    = false
    p.Position      = Vector3.new(x, AREA.baseY, z)
    p.BrickColor    = BrickColor.new(template.color)
    p.Material      = template.material
    p.TopSurface    = Enum.SurfaceType.Smooth
    p.BottomSurface = Enum.SurfaceType.Smooth

    -- Sparkles
    local sparkles          = Instance.new("Sparkles")
    sparkles.SparkleColor   = template.sparkle
    sparkles.Parent         = p

    -- Label
    local bb                = Instance.new("BillboardGui")
    bb.Size                 = UDim2.new(0, 44, 0, 44)
    bb.StudsOffset          = Vector3.new(0, s/2 + 1.2, 0)
    bb.AlwaysOnTop          = false
    bb.Parent               = p

    local icon              = Instance.new("TextLabel")
    icon.Size               = UDim2.new(0.7, 0, 0.7, 0)
    icon.Position           = UDim2.new(0.15, 0, 0, 0)
    icon.BackgroundTransparency = 1
    icon.Text               = template.icon
    icon.TextScaled         = true
    icon.Font               = Enum.Font.GothamBold
    icon.Parent             = bb

    local nameLabel         = Instance.new("TextLabel")
    nameLabel.Size          = UDim2.new(1, 0, 0.35, 0)
    nameLabel.Position      = UDim2.new(0, 0, 0.65, 0)
    nameLabel.BackgroundTransparency = 1
    nameLabel.Text          = template.label
    nameLabel.TextScaled    = true
    nameLabel.TextColor3    = Color3.fromRGB(255, 255, 255)
    nameLabel.Font          = Enum.Font.GothamBold
    nameLabel.Parent        = bb

    -- Store label so we can show it on collection (optional)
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
    icon.Text               = "💀"
    icon.TextScaled         = true
    icon.Font               = Enum.Font.GothamBold
    icon.Parent             = bb

    local nameLabel         = Instance.new("TextLabel")
    nameLabel.Size          = UDim2.new(1, 0, 0.35, 0)
    nameLabel.Position      = UDim2.new(0, 0, 0.65, 0)
    nameLabel.BackgroundTransparency = 1
    nameLabel.Text          = "DANGER"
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
        label   = "GOLDEN TROPHY",
        color   = "Bright yellow",
        topColor= "Bright orange",
        sparkle = Color3.fromRGB(255, 200, 0),
        light   = Color3.fromRGB(255, 180, 0),
        icon    = "🏆",
    },
    {
        label   = "MEGA CRYSTAL",
        color   = "Cyan",
        topColor= "White",
        sparkle = Color3.fromRGB(0, 220, 255),
        light   = Color3.fromRGB(80, 220, 255),
        icon    = "💎",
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
    ring.Parent         = mapFolder or Workspace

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

    local sparkles = item:FindFirstChild("Sparkles")
    if sparkles then sparkles:Destroy() end
    item:Destroy()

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

    -- Fire 10 points
    for _ = 1, 10 do
        BE_ItemCollected:Fire(player)
    end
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
    activeGoodItems    = {}
    activeBadItems     = {}
    activeSpecialItems = {}
    basePositions      = {}
    touchDebounce      = {}

    math.randomseed(tick())

    for _ = 1, GOOD_ITEM_COUNT do
        local x     = math.random(AREA.minX, AREA.maxX)
        local z     = math.random(AREA.minZ, AREA.maxZ)
        local item  = createGoodItem(x, z)
        local phase = math.random() * math.pi * 2
        basePositions[item] = Vector3.new(x, AREA.baseY, z)
        item:SetAttribute("Phase", phase)
        table.insert(activeGoodItems, item)
        item.Touched:Connect(function(hit) onGoodItemTouched(item, hit) end)
    end

    for _ = 1, BAD_ITEM_COUNT do
        local x     = math.random(AREA.minX, AREA.maxX)
        local z     = math.random(AREA.minZ, AREA.maxZ)
        local item  = createBadItem(x, z)
        local phase = math.random() * math.pi * 2
        basePositions[item] = Vector3.new(x, AREA.baseY, z)
        item:SetAttribute("Phase", phase)
        table.insert(activeBadItems, item)
        item.Touched:Connect(function(hit) onBadItemTouched(item, hit) end)
    end

    -- Special items (10 pts each) — placed in open areas, not near edges
    for i = 1, SPECIAL_ITEM_COUNT do
        local x     = math.random(-120, 120)
        local z     = math.random(-120, 120)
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
                item.CFrame = CFrame.new(base.X, newY, base.Z) * CFrame.Angles(0, angle, 0)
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
end)

-- ── State changes ─────────────────────────────────────────────
local function clearAll()
    itemsFolder:ClearAllChildren()
    activeGoodItems    = {}
    activeBadItems     = {}
    activeSpecialItems = {}
    basePositions      = {}
    touchDebounce      = {}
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
