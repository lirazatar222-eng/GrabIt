-- ============================================================
-- DailyRewards.server.lua
-- Daily surprise board — 7-day streak with growing rewards
-- ============================================================

local DataStoreService  = game:GetService("DataStoreService")
local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService        = game:GetService("RunService")

-- In Studio, skip all DataStore calls to avoid API-access errors
local IS_STUDIO = RunService:IsStudio()

-- ── Debug flag (match GameManager) ──────────────────────────
local DEBUG_MODE = false   -- set true to freely claim any day

-- ── Rewards (day 1–7) ─────────────────────────────────────────
-- type: "points" | "speed" | "both"
local REWARDS = {
    { day=1, type="points", amount=5,  duration=0,  icon="⭐", label="+5 Bonus Points"           },
    { day=2, type="speed",  amount=0,  duration=20, icon="⚡", label="Speed Boost  20s"          },
    { day=3, type="points", amount=10, duration=0,  icon="🌟", label="+10 Bonus Points"          },
    { day=4, type="speed",  amount=0,  duration=35, icon="🔥", label="Speed Boost  35s"          },
    { day=5, type="points", amount=15, duration=0,  icon="💎", label="+15 Bonus Points"          },
    { day=6, type="both",   amount=5,  duration=30, icon="👑", label="+5 Points + Speed 30s"     },
    { day=7, type="both",   amount=25, duration=60, icon="🎉", label="+25 Points + Speed 60s!!"  },
}

-- ── DataStore (skipped entirely in Studio to avoid API errors) ───
local DailyStore
if not IS_STUDIO then
    pcall(function()
        DailyStore = DataStoreService:GetDataStore("GrabItDaily_v1")
    end)
end

local function loadData(player)
    if IS_STUDIO or not DailyStore then
        return { streak = 0, lastClaim = 0 }
    end
    local ok, data = pcall(function()
        return DailyStore:GetAsync("u_" .. player.UserId)
    end)
    return (ok and data) or { streak = 0, lastClaim = 0 }
end

local function saveData(player, data)
    if IS_STUDIO or not DailyStore then return end
    pcall(function()
        DailyStore:SetAsync("u_" .. player.UserId, data)
    end)
end

-- ── RemoteEvents ──────────────────────────────────────────────
local GameEvents = ReplicatedStorage:WaitForChild("GameEvents")

local RE_DailyData  = Instance.new("RemoteEvent")
RE_DailyData.Name   = "DailyRewardData"
RE_DailyData.Parent = GameEvents

local RE_ClaimDaily  = Instance.new("RemoteEvent")
RE_ClaimDaily.Name   = "ClaimDailyReward"
RE_ClaimDaily.Parent = GameEvents

-- BindableEvent → GameManager adds bonus points during game
local BE_DailyBonus        = Instance.new("BindableEvent")
BE_DailyBonus.Name         = "DailyBonus"
BE_DailyBonus.Parent       = ReplicatedStorage

-- ── Pending rewards (applied when game starts) ────────────────
local pendingPoints = {}   -- [playerName] = number
local pendingSpeed  = {}   -- [playerName] = duration (seconds)

local gameStateValue = ReplicatedStorage:WaitForChild("GameState")

-- ── Helpers ───────────────────────────────────────────────────
local function sendData(player, data, justClaimed, reward)
    local now      = os.time()
    local last     = data.lastClaim or 0
    local canClaim = DEBUG_MODE or ((now - last) >= 86400)
    local nextDay  = math.min((data.streak or 0) + 1, 7)
    RE_DailyData:FireClient(player, {
        canClaim    = canClaim,
        streak      = data.streak or 0,
        nextDay     = nextDay,
        rewards     = REWARDS,
        justClaimed = justClaimed or false,
        reward      = reward,
        debugMode   = DEBUG_MODE,
    })
end

local function applySpeed(player, duration)
    local char = player.Character
    local hum  = char and char:FindFirstChild("Humanoid")
    if hum then
        hum.WalkSpeed = hum.WalkSpeed + 12
        task.delay(duration, function()
            if hum and hum.Parent then
                hum.WalkSpeed = math.max(16, hum.WalkSpeed - 12)
            end
        end)
    else
        -- store for later
        pendingSpeed[player.Name] = duration
    end
end

-- ── Player joined ─────────────────────────────────────────────
Players.PlayerAdded:Connect(function(player)
    task.wait(2.5)   -- wait for client to fully load
    local data = loadData(player)
    sendData(player, data)
end)

-- ── Claim reward ──────────────────────────────────────────────
-- dayOverride: in DEBUG_MODE the client sends which day to claim (1–7)
RE_ClaimDaily.OnServerEvent:Connect(function(player, dayOverride)
    local data = loadData(player)
    local now  = os.time()
    local last = data.lastClaim or 0

    if DEBUG_MODE then
        -- Debug: claim whichever day was requested, no restrictions
        local targetDay    = (dayOverride and math.clamp(dayOverride, 1, 7))
                             or math.min((data.streak or 0) + 1, 7)
        data.streak        = targetDay
        data.lastClaim     = now
        -- Don't persist in debug so you can keep re-testing
        local reward = REWARDS[targetDay]
        -- Give reward
        if reward.type == "points" or reward.type == "both" then
            if gameStateValue.Value == "Playing" then
                BE_DailyBonus:Fire(player, reward.amount)
            else
                pendingPoints[player.Name] = (pendingPoints[player.Name] or 0) + reward.amount
            end
        end
        if reward.type == "speed" or reward.type == "both" then
            if gameStateValue.Value == "Playing" then
                applySpeed(player, reward.duration)
            else
                pendingSpeed[player.Name] = reward.duration
            end
        end
        sendData(player, data, true, reward)
        print(string.format("[DailyRewards] DEBUG — %s claimed Day %d: %s", player.Name, targetDay, reward.label))
        return
    end

    -- ── Production flow ───────────────────────────────────────
    -- Already claimed in last 24h?
    if (now - last) < 86400 then return end

    -- Streak reset if more than 48h since last claim
    if last > 0 and (now - last) >= 172800 then
        data.streak = 0
    end

    data.streak    = math.min((data.streak or 0) + 1, 7)
    data.lastClaim = now
    saveData(player, data)

    local reward = REWARDS[data.streak]

    -- Give points
    if reward.type == "points" or reward.type == "both" then
        if gameStateValue.Value == "Playing" then
            BE_DailyBonus:Fire(player, reward.amount)
        else
            pendingPoints[player.Name] = (pendingPoints[player.Name] or 0) + reward.amount
        end
    end

    -- Give speed
    if reward.type == "speed" or reward.type == "both" then
        if gameStateValue.Value == "Playing" then
            applySpeed(player, reward.duration)
        else
            pendingSpeed[player.Name] = reward.duration
        end
    end

    sendData(player, data, true, reward)
    print(string.format("[DailyRewards] %s claimed Day %d: %s", player.Name, data.streak, reward.label))
end)

-- ── Apply pending bonuses when new game starts ────────────────
gameStateValue.Changed:Connect(function(state)
    if state ~= "Playing" then return end
    task.wait(1)   -- let players teleport in first
    for _, player in ipairs(Players:GetPlayers()) do
        if pendingPoints[player.Name] and pendingPoints[player.Name] > 0 then
            BE_DailyBonus:Fire(player, pendingPoints[player.Name])
            pendingPoints[player.Name] = nil
        end
        if pendingSpeed[player.Name] then
            local dur = pendingSpeed[player.Name]
            pendingSpeed[player.Name] = nil
            applySpeed(player, dur)
        end
    end
end)

Players.PlayerRemoving:Connect(function(player)
    pendingPoints[player.Name] = nil
    pendingSpeed[player.Name]  = nil
end)

print("[DailyRewards] Ready.")
