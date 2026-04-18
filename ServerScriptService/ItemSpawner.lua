-- ============================================================
-- ItemSpawner.lua
-- Placement: Script inside ServerScriptService
-- ============================================================

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService        = game:GetService("RunService")
local Workspace         = game:GetService("Workspace")

-- ── Configuration ────────────────────────────────────────────
local GOOD_ITEM_COUNT = 50   -- items that give +1 point
local BAD_ITEM_COUNT  = 10   -- items that eliminate the player

local AREA = {
    minX = -100, maxX = 100,
    minZ = -100, maxZ = 100,
    baseY = 3
}
local ITEM_RADIUS     = 1.5
local FLOAT_AMPLITUDE = 0.6
local FLOAT_SPEED     = 2.0
local SPIN_SPEED      = 1.2

-- ── Wait for GameManager objects ─────────────────────────────
local gameStateValue      = ReplicatedStorage:WaitForChild("GameState")
local BE_ItemCollected    = ReplicatedStorage:WaitForChild("ItemCollected")
local BE_SetTotalItems    = ReplicatedStorage:WaitForChild("SetTotalItems")
local BE_PlayerEliminated = ReplicatedStorage:WaitForChild("PlayerEliminated")

-- ── Item containers ───────────────────────────────────────────
local itemsFolder = Instance.new("Folder")
itemsFolder.Name   = "CollectibleItems"
itemsFolder.Parent = Workspace

local activeGoodItems = {}
local activeBadItems  = {}
local basePositions   = {}   -- shared: [part] = Vector3

-- ── Debounce set (prevents double-touch) ─────────────────────
local touchDebounce = {}

-- ── Build a good item ─────────────────────────────────────────
local function createGoodItem(x, z)
    local part         = Instance.new("Part")
    part.Shape         = Enum.PartType.Ball
    part.Size          = Vector3.new(ITEM_RADIUS * 2, ITEM_RADIUS * 2, ITEM_RADIUS * 2)
    part.Position      = Vector3.new(x, AREA.baseY, z)
    part.Anchored      = true
    part.CanCollide    = false
    part.CastShadow    = false
    part.BrickColor    = BrickColor.new("Bright yellow")
    part.Material      = Enum.Material.Neon

    local sparkles         = Instance.new("Sparkles")
    sparkles.SparkleColor  = Color3.fromRGB(255, 220, 50)
    sparkles.Parent        = part

    local billboard        = Instance.new("BillboardGui")
    billboard.Size         = UDim2.new(0, 36, 0, 36)
    billboard.StudsOffset  = Vector3.new(0, ITEM_RADIUS + 1.2, 0)
    billboard.AlwaysOnTop  = false
    billboard.Parent       = part

    local icon             = Instance.new("TextLabel")
    icon.Size              = UDim2.new(1, 0, 1, 0)
    icon.BackgroundTransparency = 1
    icon.Text              = "★"
    icon.TextScaled        = true
    icon.TextColor3        = Color3.fromRGB(255, 230, 0)
    icon.Font              = Enum.Font.GothamBold
    icon.Parent            = billboard

    part.Parent = itemsFolder
    return part
end

-- ── Build a bad item ──────────────────────────────────────────
local function createBadItem(x, z)
    local part         = Instance.new("Part")
    part.Shape         = Enum.PartType.Ball
    part.Size          = Vector3.new(ITEM_RADIUS * 2, ITEM_RADIUS * 2, ITEM_RADIUS * 2)
    part.Position      = Vector3.new(x, AREA.baseY, z)
    part.Anchored      = true
    part.CanCollide    = false
    part.CastShadow    = false
    part.BrickColor    = BrickColor.new("Crimson")
    part.Material      = Enum.Material.Neon

    local sparkles         = Instance.new("Sparkles")
    sparkles.SparkleColor  = Color3.fromRGB(200, 0, 0)
    sparkles.Parent        = part

    -- Smoke puff to make it look ominous
    local smoke            = Instance.new("Smoke")
    smoke.Color            = Color3.fromRGB(80, 0, 0)
    smoke.Opacity          = 0.2
    smoke.RiseVelocity     = 2
    smoke.Parent           = part

    local billboard        = Instance.new("BillboardGui")
    billboard.Size         = UDim2.new(0, 36, 0, 36)
    billboard.StudsOffset  = Vector3.new(0, ITEM_RADIUS + 1.2, 0)
    billboard.AlwaysOnTop  = false
    billboard.Parent       = part

    local icon             = Instance.new("TextLabel")
    icon.Size              = UDim2.new(1, 0, 1, 0)
    icon.BackgroundTransparency = 1
    icon.Text              = "💀"
    icon.TextScaled        = true
    icon.TextColor3        = Color3.fromRGB(255, 255, 255)
    icon.Font              = Enum.Font.GothamBold
    icon.Parent            = billboard

    -- Tag so we can identify it as bad
    local tag       = Instance.new("BoolValue")
    tag.Name        = "IsBadItem"
    tag.Value       = true
    tag.Parent      = part

    part.Parent = itemsFolder
    return part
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

    local character = hit.Parent
    local player    = Players:GetPlayerFromCharacter(character)
    if not player then return end

    touchDebounce[item] = true
    removeFromList(activeGoodItems, item)
    basePositions[item] = nil

    local sparkles = item:FindFirstChild("Sparkles")
    if sparkles then sparkles:Destroy() end
    item:Destroy()

    BE_ItemCollected:Fire(player)
end

local function onBadItemTouched(item, hit)
    if not item or not item.Parent then return end
    if gameStateValue.Value ~= "Playing" then return end
    if touchDebounce[item] then return end

    local character = hit.Parent
    local player    = Players:GetPlayerFromCharacter(character)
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
    activeGoodItems = {}
    activeBadItems  = {}
    basePositions   = {}
    touchDebounce   = {}

    math.randomseed(tick())

    -- Good items
    for _ = 1, GOOD_ITEM_COUNT do
        local x    = math.random(AREA.minX, AREA.maxX)
        local z    = math.random(AREA.minZ, AREA.maxZ)
        local item = createGoodItem(x, z)
        local phase = math.random() * math.pi * 2

        basePositions[item] = Vector3.new(x, AREA.baseY, z)
        item:SetAttribute("Phase", phase)
        table.insert(activeGoodItems, item)

        item.Touched:Connect(function(hit) onGoodItemTouched(item, hit) end)
    end

    -- Bad items
    for _ = 1, BAD_ITEM_COUNT do
        local x    = math.random(AREA.minX, AREA.maxX)
        local z    = math.random(AREA.minZ, AREA.maxZ)
        local item = createBadItem(x, z)
        local phase = math.random() * math.pi * 2

        basePositions[item] = Vector3.new(x, AREA.baseY, z)
        item:SetAttribute("Phase", phase)
        table.insert(activeBadItems, item)

        item.Touched:Connect(function(hit) onBadItemTouched(item, hit) end)
    end

    -- Only good items count toward the "all collected" end condition
    BE_SetTotalItems:Fire(GOOD_ITEM_COUNT)
    print(string.format("[ItemSpawner] Spawned %d good + %d bad items.", GOOD_ITEM_COUNT, BAD_ITEM_COUNT))
end

-- ── Animation loop ────────────────────────────────────────────
local function animateList(list, t)
    for _, item in ipairs(list) do
        if item and item.Parent then
            local base  = basePositions[item]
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
end)

-- ── React to game state ───────────────────────────────────────
local function clearAll()
    itemsFolder:ClearAllChildren()
    activeGoodItems = {}
    activeBadItems  = {}
    basePositions   = {}
    touchDebounce   = {}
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
