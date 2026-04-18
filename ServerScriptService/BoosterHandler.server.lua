-- ============================================================
-- BoosterHandler.server.lua
-- Placement: Script inside ServerScriptService
-- Handles the Spinner booster purchase and speed boost logic.
--
-- ⚠️  SETUP REQUIRED:
--   1. Go to Creator Dashboard → your game → Monetization → Developer Products
--   2. Create a product called "Speed Up" priced at 29 Robux
--   3. Copy the Product ID and paste it into SPINNER_PRODUCT_ID below
-- ============================================================

local Players             = game:GetService("Players")
local MarketplaceService  = game:GetService("MarketplaceService")
local ReplicatedStorage   = game:GetService("ReplicatedStorage")

-- ── ⚠️  SET THIS to your actual Developer Product ID ─────────
local SPINNER_PRODUCT_ID  = 0         -- replace with your real product ID
-- ─────────────────────────────────────────────────────────────

local BOOST_SPEED         = 48        -- boosted WalkSpeed (default is 16, ~3× faster)
local NORMAL_SPEED        = 16

-- ── RemoteEvent: tell the client they got the boost ──────────
local GameEvents          = ReplicatedStorage:WaitForChild("GameEvents")
local RE_SpinnerActivated = Instance.new("RemoteEvent")
RE_SpinnerActivated.Name  = "SpinnerActivated"
RE_SpinnerActivated.Parent = GameEvents

-- ── Debug RemoteEvent: free boost when Product ID not set ────
local RE_DebugBoost       = Instance.new("RemoteEvent")
RE_DebugBoost.Name        = "DebugBoost"
RE_DebugBoost.Parent      = GameEvents

-- Track which players have the boost this round
local boostedPlayers = {}   -- [userId] = true

-- ── Apply speed to character ──────────────────────────────────
local function applyBoost(player)
    boostedPlayers[player.UserId] = true
    local character = player.Character
    if character then
        local humanoid = character:FindFirstChildOfClass("Humanoid")
        if humanoid then
            humanoid.WalkSpeed = BOOST_SPEED
        end
    end
    RE_SpinnerActivated:FireClient(player)
    print("[Booster] Speed Up activated for " .. player.Name)
end

-- Re-apply boost when character respawns mid-game
Players.PlayerAdded:Connect(function(player)
    player.CharacterAdded:Connect(function(character)
        if boostedPlayers[player.UserId] then
            task.wait(0.1)  -- wait for Humanoid to load
            local humanoid = character:WaitForChild("Humanoid", 5)
            if humanoid then
                humanoid.WalkSpeed = BOOST_SPEED
            end
        end
    end)
end)

-- Also handle players already in the game
for _, player in ipairs(Players:GetPlayers()) do
    player.CharacterAdded:Connect(function(character)
        if boostedPlayers[player.UserId] then
            task.wait(0.1)
            local humanoid = character:WaitForChild("Humanoid", 5)
            if humanoid then
                humanoid.WalkSpeed = BOOST_SPEED
            end
        end
    end)
end

-- Reset all boosts when lobby opens (new round)
local gameStateValue = ReplicatedStorage:WaitForChild("GameState")
gameStateValue.Changed:Connect(function(newState)
    if newState == "Lobby" then
        boostedPlayers = {}
        -- Reset WalkSpeed for all players
        for _, player in ipairs(Players:GetPlayers()) do
            local character = player.Character
            if character then
                local humanoid = character:FindFirstChildOfClass("Humanoid")
                if humanoid then
                    humanoid.WalkSpeed = NORMAL_SPEED
                end
            end
        end
    end
end)

-- ── Debug: free boost (only works when Product ID is 0) ──────
RE_DebugBoost.OnServerEvent:Connect(function(player)
    if SPINNER_PRODUCT_ID ~= 0 then return end  -- disabled in production
    applyBoost(player)
    print("[Booster] DEBUG free boost granted to " .. player.Name)
end)

-- ── Handle purchase receipt ───────────────────────────────────
MarketplaceService.ProcessReceipt = function(receiptInfo)
    if receiptInfo.ProductId ~= SPINNER_PRODUCT_ID then
        return Enum.ProductPurchaseDecision.NotProcessedYet
    end

    local player = Players:GetPlayerByUserId(receiptInfo.PlayerId)
    if not player then
        -- Player left — still grant next time they join (for safety return PurchaseGranted)
        return Enum.ProductPurchaseDecision.PurchaseGranted
    end

    applyBoost(player)
    return Enum.ProductPurchaseDecision.PurchaseGranted
end

print("[BoosterHandler] Ready. Spinner product ID: " .. SPINNER_PRODUCT_ID)
