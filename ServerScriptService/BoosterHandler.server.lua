-- ============================================================
-- BoosterHandler.server.lua
-- SpeedUpPack1 — one-time purchase, permanent speed boost.
-- Purchase is saved to DataStore so it survives server restarts.
-- ============================================================

local Players            = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage  = game:GetService("ReplicatedStorage")
local DataStoreService   = game:GetService("DataStoreService")
local RunService         = game:GetService("RunService")

local IS_STUDIO   = RunService:IsStudio()
local BOOST_SPEED = 48     -- 3× the default WalkSpeed of 16

-- ── DataStore (skipped in Studio) ────────────────────────────
local PurchaseStore
if not IS_STUDIO then
    pcall(function()
        PurchaseStore = DataStoreService:GetDataStore("GrabItPurchases_v1")
    end)
end

local function hasPurchased(userId)
    if IS_STUDIO or not PurchaseStore then return false end
    local ok, val = pcall(function()
        return PurchaseStore:GetAsync("speedUp_" .. userId)
    end)
    return ok and val == true
end

local function savePurchase(userId)
    if IS_STUDIO or not PurchaseStore then return end
    pcall(function()
        PurchaseStore:SetAsync("speedUp_" .. userId, true)
    end)
end

-- ── Product ID (resolved at runtime by name lookup) ──────────
local SPINNER_PRODUCT_ID = 0

local speedUpIdValue       = Instance.new("IntValue")
speedUpIdValue.Name        = "SpeedUpProductId"
speedUpIdValue.Value       = 0
speedUpIdValue.Parent      = ReplicatedStorage

task.spawn(function()
    local ok, pages = pcall(function()
        return MarketplaceService:GetDeveloperProductsAsync()
    end)
    if not ok then
        warn("[BoosterHandler] Failed to fetch developer products: " .. tostring(pages))
        return
    end
    while true do
        for _, product in ipairs(pages:GetCurrentPage()) do
            if product.Name == "SpeedUpPack1" then
                SPINNER_PRODUCT_ID   = product.ProductId
                speedUpIdValue.Value = product.ProductId
                print("[BoosterHandler] Found SpeedUpPack1 — Product ID: " .. SPINNER_PRODUCT_ID)
                return
            end
        end
        if pages.IsFinished then
            warn("[BoosterHandler] 'SpeedUpPack1' not found on Creator Dashboard.")
            return
        end
        pages:AdvanceToNextPageAsync()
    end
end)

-- ── RemoteEvents ──────────────────────────────────────────────
local GameEvents          = ReplicatedStorage:WaitForChild("GameEvents")

local RE_SpinnerActivated = Instance.new("RemoteEvent")
RE_SpinnerActivated.Name  = "SpinnerActivated"
RE_SpinnerActivated.Parent = GameEvents

local RE_DebugBoost       = Instance.new("RemoteEvent")
RE_DebugBoost.Name        = "DebugBoost"
RE_DebugBoost.Parent      = GameEvents

-- ── In-memory set of players who own the boost ───────────────
local ownersThisSession = {}   -- [userId] = true

-- ── Apply permanent speed boost ───────────────────────────────
local function applyBoost(player)
    ownersThisSession[player.UserId] = true
    local character = player.Character
    if character then
        local hum = character:FindFirstChildOfClass("Humanoid")
        if hum then hum.WalkSpeed = BOOST_SPEED end
    end
    -- Tell client to hide the buy button permanently
    RE_SpinnerActivated:FireClient(player)
    print("[BoosterHandler] Permanent speed active for " .. player.Name)
end

-- ── Re-apply on every respawn ─────────────────────────────────
local function hookCharacter(player, character)
    if not ownersThisSession[player.UserId] then return end
    task.wait(0.1)
    local hum = character:WaitForChild("Humanoid", 5)
    if hum then hum.WalkSpeed = BOOST_SPEED end
end

Players.PlayerAdded:Connect(function(player)
    -- Check DataStore on join
    task.spawn(function()
        if hasPurchased(player.UserId) then
            applyBoost(player)
        end
    end)
    player.CharacterAdded:Connect(function(character)
        hookCharacter(player, character)
    end)
end)

-- Handle players already in server when script loads
for _, player in ipairs(Players:GetPlayers()) do
    task.spawn(function()
        if hasPurchased(player.UserId) then
            applyBoost(player)
        end
    end)
    player.CharacterAdded:Connect(function(character)
        hookCharacter(player, character)
    end)
end

-- ── Lobby reset — keep speed for permanent owners ─────────────
local gameStateValue = ReplicatedStorage:WaitForChild("GameState")
gameStateValue.Changed:Connect(function(newState)
    if newState ~= "Lobby" then return end
    for _, player in ipairs(Players:GetPlayers()) do
        local character = player.Character
        if not character then continue end
        local hum = character:FindFirstChildOfClass("Humanoid")
        if not hum then continue end
        if ownersThisSession[player.UserId] then
            hum.WalkSpeed = BOOST_SPEED   -- keep boost for owners
        else
            hum.WalkSpeed = 16            -- reset for non-owners
        end
    end
end)

-- ── Debug: free boost in Studio ───────────────────────────────
RE_DebugBoost.OnServerEvent:Connect(function(player)
    if SPINNER_PRODUCT_ID ~= 0 then return end
    applyBoost(player)
    print("[BoosterHandler] DEBUG free boost for " .. player.Name)
end)

-- ── Handle purchase receipt ───────────────────────────────────
MarketplaceService.ProcessReceipt = function(receiptInfo)
    if SPINNER_PRODUCT_ID == 0 or receiptInfo.ProductId ~= SPINNER_PRODUCT_ID then
        return Enum.ProductPurchaseDecision.NotProcessedYet
    end

    -- Save permanently so it survives restarts
    savePurchase(receiptInfo.PlayerId)

    local player = Players:GetPlayerByUserId(receiptInfo.PlayerId)
    if player then
        applyBoost(player)
    end

    return Enum.ProductPurchaseDecision.PurchaseGranted
end

print("[BoosterHandler] Ready.")
