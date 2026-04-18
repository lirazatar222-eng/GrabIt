-- ============================================================
-- GameManager.lua
-- Placement: Script inside ServerScriptService
-- ============================================================

local Players        = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- ── Configuration ────────────────────────────────────────────
local GAME_DURATION = 8 * 60
local MIN_PLAYERS   = 1

-- ── Shared folder (RemoteEvents) ─────────────────────────────
local GameEvents = Instance.new("Folder")
GameEvents.Name   = "GameEvents"
GameEvents.Parent = ReplicatedStorage

local function makeRemote(name)
    local e = Instance.new("RemoteEvent")
    e.Name   = name
    e.Parent = GameEvents
    return e
end

local RE_TimerUpdate      = makeRemote("TimerUpdate")       -- (seconds)
local RE_ScoreUpdate      = makeRemote("ScoreUpdate")       -- (playerName, score)
local RE_GameStarted      = makeRemote("GameStarted")       -- ()
local RE_GameEnded        = makeRemote("GameEnded")         -- (winner, winScore, scoreTable, reason)
local RE_PlayerEliminated = makeRemote("PlayerEliminated")  -- (playerName)

-- ── Shared values ─────────────────────────────────────────────
local gameStateValue = Instance.new("StringValue")
gameStateValue.Name   = "GameState"
gameStateValue.Value  = "Waiting"
gameStateValue.Parent = ReplicatedStorage

local timeValue = Instance.new("IntValue")
timeValue.Name   = "TimeRemaining"
timeValue.Value  = GAME_DURATION
timeValue.Parent = ReplicatedStorage

local scoresFolder = Instance.new("Folder")
scoresFolder.Name   = "PlayerScores"
scoresFolder.Parent = ReplicatedStorage

-- ── BindableEvents (ItemSpawner → GameManager) ────────────────
local BE_ItemCollected = Instance.new("BindableEvent")  -- (player)
BE_ItemCollected.Name   = "ItemCollected"
BE_ItemCollected.Parent = ReplicatedStorage

local BE_SetTotalItems = Instance.new("BindableEvent")  -- (count)
BE_SetTotalItems.Name   = "SetTotalItems"
BE_SetTotalItems.Parent = ReplicatedStorage

local BE_PlayerEliminated = Instance.new("BindableEvent")  -- (player)
BE_PlayerEliminated.Name   = "PlayerEliminated"
BE_PlayerEliminated.Parent = ReplicatedStorage

-- ── Runtime state ─────────────────────────────────────────────
local state             = "Waiting"
local timeRemaining     = GAME_DURATION
local scores            = {}   -- [playerName] = number
local eliminatedPlayers = {}   -- [playerName] = true
local totalItems        = 0
local collectedItems    = 0
local timerThread       = nil

-- ── Helpers ───────────────────────────────────────────────────
local function ensureScore(player)
    if scores[player.Name] then return end
    scores[player.Name] = 0
    local v = Instance.new("IntValue")
    v.Name   = player.Name
    v.Value  = 0
    v.Parent = scoresFolder
end

local function addScore(player, amount)
    ensureScore(player)
    scores[player.Name] = scores[player.Name] + amount
    local v = scoresFolder:FindFirstChild(player.Name)
    if v then v.Value = scores[player.Name] end
    RE_ScoreUpdate:FireAllClients(player.Name, scores[player.Name])
end

local function activePlayers()
    local list = {}
    for _, p in ipairs(Players:GetPlayers()) do
        if not eliminatedPlayers[p.Name] then
            table.insert(list, p)
        end
    end
    return list
end

local function buildSortedScoreTable()
    local t = {}
    for name, score in pairs(scores) do
        table.insert(t, {
            name       = name,
            score      = score,
            eliminated = eliminatedPlayers[name] == true,
        })
    end
    -- Active players first (sorted by score), then eliminated (sorted by score)
    table.sort(t, function(a, b)
        if a.eliminated ~= b.eliminated then
            return not a.eliminated  -- active before eliminated
        end
        return a.score > b.score
    end)
    return t
end

-- ── Game flow ─────────────────────────────────────────────────
local function endGame(reason)
    if state ~= "Playing" then return end
    state = "Ended"
    gameStateValue.Value = "Ended"

    if timerThread then task.cancel(timerThread) timerThread = nil end

    local sorted      = buildSortedScoreTable()
    local winnerName  = sorted[1] and sorted[1].name  or "Nobody"
    local winnerScore = sorted[1] and sorted[1].score or 0

    RE_GameEnded:FireAllClients(winnerName, winnerScore, sorted, reason)
    print(string.format("[GameManager] Ended – %s | Winner: %s (%d pts)", reason, winnerName, winnerScore))
end

local function eliminatePlayer(player)
    if eliminatedPlayers[player.Name] then return end
    eliminatedPlayers[player.Name] = true

    RE_PlayerEliminated:FireAllClients(player.Name)
    print("[GameManager] " .. player.Name .. " eliminated!")

    -- End game if no active players remain
    if #activePlayers() == 0 then
        endGame("All players eliminated!")
    end
end

local function startGame()
    if state ~= "Waiting" then return end
    state = "Playing"
    gameStateValue.Value = "Playing"
    timeRemaining     = GAME_DURATION
    collectedItems    = 0
    scores            = {}
    eliminatedPlayers = {}

    for _, v in ipairs(scoresFolder:GetChildren()) do v:Destroy() end
    for _, player in ipairs(Players:GetPlayers()) do ensureScore(player) end

    RE_GameStarted:FireAllClients()
    print("[GameManager] Game started!")

    timerThread = task.spawn(function()
        while state == "Playing" and timeRemaining > 0 do
            task.wait(1)
            if state ~= "Playing" then break end
            timeRemaining = timeRemaining - 1
            timeValue.Value = timeRemaining
            RE_TimerUpdate:FireAllClients(timeRemaining)
        end
        if state == "Playing" then
            endGame("Time's up!")
        end
    end)
end

-- ── BindableEvent listeners ───────────────────────────────────
BE_SetTotalItems.Event:Connect(function(count)
    totalItems = count
    print("[GameManager] Total good items: " .. count)
end)

BE_ItemCollected.Event:Connect(function(player)
    if state ~= "Playing" then return end
    if eliminatedPlayers[player.Name] then return end  -- ignore eliminated players
    collectedItems = collectedItems + 1
    addScore(player, 1)
    if totalItems > 0 and collectedItems >= totalItems then
        endGame("All items collected!")
    end
end)

BE_PlayerEliminated.Event:Connect(function(player)
    if state ~= "Playing" then return end
    eliminatePlayer(player)
end)

-- ── Player join / leave ───────────────────────────────────────
Players.PlayerAdded:Connect(function(player)
    if state == "Playing" then
        ensureScore(player)
    elseif state == "Waiting" then
        task.delay(5, function()
            if state == "Waiting" and #Players:GetPlayers() >= MIN_PLAYERS then
                startGame()
            end
        end)
    end
end)

if #Players:GetPlayers() >= MIN_PLAYERS then
    task.delay(5, function()
        if state == "Waiting" then startGame() end
    end)
end
