-- ============================================================
-- GameManager.server.lua
-- ============================================================

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- ── Debug / Cheat flags ───────────────────────────────────────
local DEBUG_MODE       = true     -- ⚠️ set false before publishing!
-- ─────────────────────────────────────────────────────────────

-- ── Configuration ─────────────────────────────────────────────
local GAME_DURATION    = 5 * 60   -- 300 seconds
local MIN_PLAYERS      = DEBUG_MODE and 1 or 2   -- 1 in debug, 2 in production
local COUNTDOWN_TIME   = DEBUG_MODE and 0 or 15  -- 15s countdown in production
local WAIT_FOR_MORE    = 0                        -- skip "waiting for more" phase
local POST_GAME_WAIT   = 5        -- seconds before lobby opens after game ends

-- ── RemoteEvents ──────────────────────────────────────────────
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
local RE_GameEnded        = makeRemote("GameEnded")         -- (winner, winScore, table, reason)
local RE_PlayerEliminated = makeRemote("PlayerEliminated")  -- (playerName)
local RE_LobbyUpdate      = makeRemote("LobbyUpdate")       -- (readyCount, required, countdown)
local RE_PlayerReady      = makeRemote("PlayerReady")       -- client → server: I want to play
local RE_CutsceneDone     = makeRemote("CutsceneDone")      -- client → server: cutscene finished

-- ── Shared values ─────────────────────────────────────────────
local gameStateValue = Instance.new("StringValue")
gameStateValue.Name   = "GameState"
gameStateValue.Value  = "Lobby"
gameStateValue.Parent = ReplicatedStorage

local timeValue = Instance.new("IntValue")
timeValue.Name   = "TimeRemaining"
timeValue.Value  = GAME_DURATION
timeValue.Parent = ReplicatedStorage

local scoresFolder = Instance.new("Folder")
scoresFolder.Name   = "PlayerScores"
scoresFolder.Parent = ReplicatedStorage

-- ── BindableEvents (ItemSpawner → GameManager) ────────────────
local BE_ItemCollected    = Instance.new("BindableEvent")
BE_ItemCollected.Name     = "ItemCollected"
BE_ItemCollected.Parent   = ReplicatedStorage

local BE_SetTotalItems    = Instance.new("BindableEvent")
BE_SetTotalItems.Name     = "SetTotalItems"
BE_SetTotalItems.Parent   = ReplicatedStorage

local BE_PlayerEliminated = Instance.new("BindableEvent")
BE_PlayerEliminated.Name  = "PlayerEliminated"
BE_PlayerEliminated.Parent = ReplicatedStorage

-- ── Teleport helpers ──────────────────────────────────────────
local GAME_SPAWN_POS  = Vector3.new(0,   4,   0)
local LOBBY_SPAWN_POS = Vector3.new(0, 304,   0)  -- sky island at Y=300

local function teleportPlayer(player, pos)
    local character = player.Character
    if not character then return end
    local root = character:FindFirstChild("HumanoidRootPart")
    if root then
        -- random offset so players don't stack on top of each other
        local offset = Vector3.new(math.random(-8, 8), 0, math.random(-8, 8))
        root.CFrame = CFrame.new(pos + offset)
    end
end

local function teleportAllToGame()
    for _, player in ipairs(Players:GetPlayers()) do
        teleportPlayer(player, GAME_SPAWN_POS)
    end
end

local function teleportAllToLobby()
    for _, player in ipairs(Players:GetPlayers()) do
        teleportPlayer(player, LOBBY_SPAWN_POS)
    end
end

-- ── Runtime state ─────────────────────────────────────────────
local state             = "Lobby"
local timeRemaining     = GAME_DURATION
local scores            = {}
local eliminatedPlayers = {}
local totalItems        = 0
local collectedItems    = 0
local timerThread       = nil
local countdownThread   = nil
local readyPlayers      = {}   -- [playerName] = true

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

local function getReadyCount()
    local count = 0
    for _, p in ipairs(Players:GetPlayers()) do
        if readyPlayers[p.Name] then count = count + 1 end
    end
    return count
end

local function activePlayers()
    local list = {}
    for _, p in ipairs(Players:GetPlayers()) do
        if not eliminatedPlayers[p.Name] then table.insert(list, p) end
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
    table.sort(t, function(a, b)
        if a.eliminated ~= b.eliminated then return not a.eliminated end
        return a.score > b.score
    end)
    return t
end

local function broadcastLobby(countdown, waitMore)
    RE_LobbyUpdate:FireAllClients(getReadyCount(), MIN_PLAYERS, countdown or -1, waitMore or -1)
end

-- ── Game flow ─────────────────────────────────────────────────
local function resetToLobby()
    state = "Lobby"
    gameStateValue.Value = "Lobby"
    readyPlayers = {}
    task.delay(0.2, teleportAllToLobby)
    broadcastLobby()
    print("[GameManager] Lobby open — waiting for players.")
end

local function startGame()
    if state == "Playing" then return end
    state = "Playing"
    gameStateValue.Value = "Playing"
    timeRemaining     = GAME_DURATION
    collectedItems    = 0
    scores            = {}
    eliminatedPlayers = {}

    for _, v in ipairs(scoresFolder:GetChildren()) do v:Destroy() end
    for _, p in ipairs(Players:GetPlayers()) do ensureScore(p) end

    -- Fire cutscene on all clients — each client teleports itself when done
    RE_GameStarted:FireAllClients()
    print("[GameManager] Game started — waiting for clients to finish cutscene...")

    timerThread = task.spawn(function()
        while state == "Playing" and timeRemaining > 0 do
            task.wait(1)
            if state ~= "Playing" then break end
            timeRemaining = timeRemaining - 1
            timeValue.Value = timeRemaining
            RE_TimerUpdate:FireAllClients(timeRemaining)
        end
        if state == "Playing" then
            -- endGame will be called here via the timer reaching 0
            local sorted      = buildSortedScoreTable()
            local winnerName  = sorted[1] and sorted[1].name  or "Nobody"
            local winnerScore = sorted[1] and sorted[1].score or 0
            state = "Ended"
            gameStateValue.Value = "Ended"
            RE_GameEnded:FireAllClients(winnerName, winnerScore, sorted, "Time's up!")
            print(string.format("[GameManager] Ended – Time's up! | Winner: %s (%d pts)", winnerName, winnerScore))
            task.delay(POST_GAME_WAIT, resetToLobby)
        end
    end)
end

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

    task.delay(POST_GAME_WAIT, resetToLobby)
end

local function eliminatePlayer(player)
    if eliminatedPlayers[player.Name] then return end
    eliminatedPlayers[player.Name] = true
    RE_PlayerEliminated:FireAllClients(player.Name)
    print("[GameManager] " .. player.Name .. " eliminated!")

    local remaining = activePlayers()
    if #remaining == 0 then
        endGame("All players eliminated!")
    elseif #remaining == 1 and #Players:GetPlayers() > 1 then
        -- One player left standing — they win immediately
        endGame(remaining[1].Name .. " is the last one standing!")
    end
end

-- ── Lobby countdown ───────────────────────────────────────────
-- Phase 1: WAIT_FOR_MORE seconds after MIN_PLAYERS ready (waiting for more)
-- Phase 2: COUNTDOWN_TIME seconds final countdown before start
local function startCountdown()
    if countdownThread then task.cancel(countdownThread) end
    countdownThread = task.spawn(function()
        -- Phase 1: wait for more players (30s)
        print("[GameManager] Minimum players reached. Waiting " .. WAIT_FOR_MORE .. "s for more...")
        for i = WAIT_FOR_MORE, 1, -1 do
            if state ~= "Lobby" then return end
            if getReadyCount() < MIN_PLAYERS then
                broadcastLobby(-1, -1)
                print("[GameManager] Wait cancelled — dropped below minimum.")
                return
            end
            broadcastLobby(-1, i)
            task.wait(1)
        end

        -- Phase 2: final COUNTDOWN_TIME second countdown
        print("[GameManager] Starting final countdown...")
        for i = COUNTDOWN_TIME, 1, -1 do
            if state ~= "Lobby" then return end
            if getReadyCount() < MIN_PLAYERS then
                broadcastLobby(-1, -1)
                print("[GameManager] Countdown cancelled — dropped below minimum.")
                return
            end
            broadcastLobby(i, -1)
            task.wait(1)
        end

        if state == "Lobby" and getReadyCount() >= MIN_PLAYERS then
            startGame()
        end
    end)
end

local function onPlayerReady(player)
    if state ~= "Lobby" then return end
    if readyPlayers[player.Name] then
        readyPlayers[player.Name] = nil
        if countdownThread then task.cancel(countdownThread) countdownThread = nil end
        broadcastLobby(-1, -1)
        print("[GameManager] " .. player.Name .. " unreadied. (" .. getReadyCount() .. "/" .. MIN_PLAYERS .. ")")
    else
        readyPlayers[player.Name] = true
        print("[GameManager] " .. player.Name .. " is ready. (" .. getReadyCount() .. "/" .. MIN_PLAYERS .. ")")
        if getReadyCount() >= MIN_PLAYERS then
            startCountdown()
        else
            broadcastLobby(-1, -1)
        end
    end
end

-- ── Daily bonus (from DailyRewards) ──────────────────────────
local BE_DailyBonus = ReplicatedStorage:WaitForChild("DailyBonus")
BE_DailyBonus.Event:Connect(function(player, amount)
    if state ~= "Playing" then return end
    addScore(player, amount)
end)

-- ── BindableEvent listeners ───────────────────────────────────
BE_SetTotalItems.Event:Connect(function(count)
    totalItems = count
end)

BE_ItemCollected.Event:Connect(function(player, points)
    if state ~= "Playing" then return end
    if eliminatedPlayers[player.Name] then return end
    collectedItems = collectedItems + 1
    addScore(player, points or 1)
    if totalItems > 0 and collectedItems >= totalItems then
        endGame("All items collected!")
    end
end)

BE_PlayerEliminated.Event:Connect(function(player)
    if state ~= "Playing" then return end
    eliminatePlayer(player)
end)

-- ── RemoteEvent: player clicks Play / Ready ───────────────────
RE_PlayerReady.OnServerEvent:Connect(onPlayerReady)

-- ── RemoteEvent: cutscene done → teleport this player to game ─
RE_CutsceneDone.OnServerEvent:Connect(function(player)
    if state == "Playing" then
        teleportPlayer(player, GAME_SPAWN_POS)
    end
end)

-- ── Player join / leave ───────────────────────────────────────
Players.PlayerAdded:Connect(function(player)
    -- Connect CharacterAdded FIRST (before character might spawn)
    player.CharacterAdded:Connect(function()
        if state == "Playing" and not eliminatedPlayers[player.Name] then
            -- respawn during game → teleport back to game map
            task.wait(0.5)
            teleportPlayer(player, GAME_SPAWN_POS)
        elseif state == "Lobby" then
            -- respawn in lobby → teleport to lobby island
            task.wait(0.5)
            teleportPlayer(player, LOBBY_SPAWN_POS)
        end
    end)

    if state == "Playing" then
        ensureScore(player)
    elseif state == "Lobby" then
        task.wait(1.5)  -- let client + character load
        -- teleport to lobby island explicitly
        teleportPlayer(player, LOBBY_SPAWN_POS)
        -- auto-ready
        readyPlayers[player.Name] = true
        broadcastLobby(-1)
        if getReadyCount() >= MIN_PLAYERS then
            startCountdown()
        end
    end
end)

Players.PlayerRemoving:Connect(function(player)
    readyPlayers[player.Name] = nil
    if state == "Lobby" then
        if countdownThread and getReadyCount() < MIN_PLAYERS then
            task.cancel(countdownThread)
            countdownThread = nil
        end
        broadcastLobby(-1, -1)
    end
end)

-- Start in Lobby
resetToLobby()
