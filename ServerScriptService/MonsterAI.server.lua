-- ============================================================
-- MonsterAI.server.lua
-- Monsters chase players, eliminate on touch, rest, repeat
-- ============================================================

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService        = game:GetService("RunService")

local BE_PlayerEliminated = ReplicatedStorage:WaitForChild("PlayerEliminated")
local gameStateValue      = ReplicatedStorage:WaitForChild("GameState")

-- RemoteEvent: tells a specific client "a monster is/isn't chasing you"
local RE_MonsterChase = Instance.new("RemoteEvent")
RE_MonsterChase.Name   = "MonsterChase"
RE_MonsterChase.Parent = ReplicatedStorage

-- How many monsters are currently chasing each player (by name)
local chaseCount = {}

-- ── Config ────────────────────────────────────────────────────
local MONSTER_COUNT    = 8
local WANDER_SPEED     = 6     -- studs/sec while wandering
local CHASE_SPEED      = 16    -- studs/sec while chasing
local DETECT_RANGE     = 40    -- studs to start chasing
local CHASE_DURATION   = 20    -- seconds of chasing
local COOLDOWN         = 10    -- seconds of wandering after chase ends
local WANDER_CHANGE    = 4     -- seconds before picking new wander direction
local MONSTER_HEIGHT   = 3.5   -- Y position above ground
local GRACE_PERIOD     = 5     -- seconds after game start before monsters move
local MAP_LIMIT        = 170   -- stay within map bounds

-- ── Monster spawn positions (4 corners of map) ────────────────
local SPAWN_POSITIONS = {
    Vector3.new( 120, MONSTER_HEIGHT,  120),
    Vector3.new(-120, MONSTER_HEIGHT,  120),
    Vector3.new( 120, MONSTER_HEIGHT, -120),
    Vector3.new(-120, MONSTER_HEIGHT, -120),
    Vector3.new(   0, MONSTER_HEIGHT,  150),
    Vector3.new(   0, MONSTER_HEIGHT, -150),
    Vector3.new( 150, MONSTER_HEIGHT,    0),
    Vector3.new(-150, MONSTER_HEIGHT,    0),
}

-- ── Build monster model ───────────────────────────────────────
local function buildMonster(pos)
    local model = Instance.new("Model")
    model.Name  = "Monster"

    local function mp(size, offset, color, mat)
        local p = Instance.new("Part")
        p.Anchored      = true
        p.CanCollide    = true
        p.Size          = size
        p.CFrame        = CFrame.new(pos + offset)
        p.BrickColor    = BrickColor.new(color)
        p.Material      = mat or Enum.Material.SmoothPlastic
        p.TopSurface    = Enum.SurfaceType.Smooth
        p.BottomSurface = Enum.SurfaceType.Smooth
        p.CastShadow    = true
        p.Transparency  = 1   -- hidden until game starts
        p.Parent        = model
        return p
    end

    local body  = mp(Vector3.new(3, 4, 3),   Vector3.new(0, 0, 0),    "Really black")
    local head  = mp(Vector3.new(2.5,2.5,2.5),Vector3.new(0, 3.2, 0), "Really black")
    local eyeL  = mp(Vector3.new(0.5,0.4,0.3),Vector3.new(-0.6, 3.4,-1.2), "Bright red", Enum.Material.Neon)
    local eyeR  = mp(Vector3.new(0.5,0.4,0.3),Vector3.new( 0.6, 3.4,-1.2), "Bright red", Enum.Material.Neon)
    local armL  = mp(Vector3.new(0.8,3,0.8),  Vector3.new(-2,  0.5, 0), "Really black")
    local armR  = mp(Vector3.new(0.8,3,0.8),  Vector3.new( 2,  0.5, 0), "Really black")

    -- Red glow
    local light         = Instance.new("PointLight")
    light.Color         = Color3.fromRGB(255, 30, 30)
    light.Brightness    = 4
    light.Range         = 22
    light.Parent        = eyeL

    -- Touched → eliminate player
    body.Touched:Connect(function(hit)
        if gameStateValue.Value ~= "Playing" then return end
        local character = hit.Parent
        local player    = Players:GetPlayerFromCharacter(character)
        if player then
            BE_PlayerEliminated:Fire(player)
        end
    end)

    model.Parent = workspace

    -- Store all parts for easy CFrame updates
    local parts = {body, head, eyeL, eyeR, armL, armR}
    -- Store local offsets from body center
    local offsets = {
        Vector3.new( 0,   0,   0),    -- body
        Vector3.new( 0,   3.2, 0),    -- head
        Vector3.new(-0.6, 3.4,-1.2),  -- eyeL
        Vector3.new( 0.6, 3.4,-1.2),  -- eyeR
        Vector3.new(-2,   0.5, 0),    -- armL
        Vector3.new( 2,   0.5, 0),    -- armR
    }

    return {
        model   = model,
        parts   = parts,
        offsets = offsets,
        body    = body,
        state   = "idle",
        target  = nil,
        timer   = 0,
        pos     = pos,
    }
end

-- ── Move all monster parts together ───────────────────────────
local function moveMonster(m, newPos, lookDir)
    local cf = CFrame.new(newPos, newPos + lookDir)
    m.pos = newPos
    for i, p in ipairs(m.parts) do
        p.CFrame = cf * CFrame.new(m.offsets[i])
    end
end

-- ── Set monster visibility ────────────────────────────────────
local function setVisible(m, visible)
    for _, p in ipairs(m.parts) do
        p.Transparency = visible and 0 or 1
    end
end

-- ── Get nearest active player ─────────────────────────────────
local function getNearestPlayer(pos)
    local best, bestDist = nil, math.huge
    for _, player in ipairs(Players:GetPlayers()) do
        local char = player.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
        if root then
            local d = (root.Position - pos).Magnitude
            if d < bestDist then
                best, bestDist = player, d
            end
        end
    end
    return best, bestDist
end

-- ── Create all monsters ───────────────────────────────────────
local monsters = {}
for _, pos in ipairs(SPAWN_POSITIONS) do
    table.insert(monsters, buildMonster(pos))
end

-- ── Pick a random wander target within map ───────────────────
local function randomWanderTarget()
    return Vector3.new(
        math.random(-MAP_LIMIT, MAP_LIMIT),
        MONSTER_HEIGHT,
        math.random(-MAP_LIMIT, MAP_LIMIT)
    )
end

-- ── Chase sound helpers ───────────────────────────────────────
local function beginChase(monster, player)
    chaseCount[player.Name] = (chaseCount[player.Name] or 0) + 1
    if chaseCount[player.Name] == 1 then
        -- First monster to start chasing this player → notify client
        RE_MonsterChase:FireClient(player, true)
    end
end

local function endChase(monster, player)
    if not player then return end
    chaseCount[player.Name] = math.max(0, (chaseCount[player.Name] or 0) - 1)
    if chaseCount[player.Name] == 0 then
        -- No more monsters chasing this player → stop sound
        RE_MonsterChase:FireClient(player, false)
    end
end

-- ── Reset monsters to start positions ────────────────────────
local function resetMonsters()
    -- Stop chase sound for anyone still being chased
    for name, count in pairs(chaseCount) do
        if count > 0 then
            local player = Players:FindFirstChild(name)
            if player then
                RE_MonsterChase:FireClient(player, false)
            end
        end
    end
    chaseCount = {}

    for i, m in ipairs(monsters) do
        local pos = SPAWN_POSITIONS[i]
        moveMonster(m, pos, Vector3.new(0, 0, -1))
        m.state        = "wandering"
        m.target       = nil
        m.timer        = 0
        m.wanderTarget = randomWanderTarget()
        m.wanderTimer  = WANDER_CHANGE
        setVisible(m, false)
    end
end

resetMonsters()

-- ── AI loop ───────────────────────────────────────────────────
local lastTick   = tick()
local gameStart  = 0

RunService.Heartbeat:Connect(function()
    if gameStateValue.Value ~= "Playing" then return end
    if tick() - gameStart < GRACE_PERIOD then return end

    local now = tick()
    local dt  = math.min(now - lastTick, 0.1)
    lastTick  = now

    for _, m in ipairs(monsters) do

        -- ── WANDERING: move randomly, detect players ──────────
        if m.state == "wandering" then
            m.wanderTimer = m.wanderTimer - dt

            -- Pick new wander direction periodically or when close to target
            local toTarget = (m.wanderTarget - m.pos)
            if m.wanderTimer <= 0 or toTarget.Magnitude < 5 then
                m.wanderTarget = randomWanderTarget()
                m.wanderTimer  = WANDER_CHANGE
            end

            -- Move toward wander target
            local dir    = (m.wanderTarget - m.pos)
            local moveDir = dir.Unit
            local newPos = m.pos + moveDir * WANDER_SPEED * dt
            newPos = Vector3.new(newPos.X, MONSTER_HEIGHT, newPos.Z)
            moveMonster(m, newPos, moveDir)

            -- Detect nearby player → start chasing
            local player, dist = getNearestPlayer(m.pos)
            if player and dist < DETECT_RANGE then
                m.state  = "chasing"
                m.target = player
                m.timer  = CHASE_DURATION
                beginChase(m, player)
            end

        -- ── CHASING: run toward player for CHASE_DURATION ────
        elseif m.state == "chasing" then
            m.timer = m.timer - dt
            local char = m.target and m.target.Character
            local root = char and char:FindFirstChild("HumanoidRootPart")

            if not root or m.timer <= 0 then
                -- Chase time up → cooldown wandering
                endChase(m, m.target)
                m.state        = "cooldown"
                m.timer        = COOLDOWN
                m.target       = nil
                m.wanderTarget = randomWanderTarget()
                m.wanderTimer  = WANDER_CHANGE
            else
                local targetPos = Vector3.new(root.Position.X, MONSTER_HEIGHT, root.Position.Z)
                local dir       = (targetPos - m.pos)
                if dir.Magnitude > 1 then
                    local moveDir = dir.Unit
                    local newPos  = m.pos + moveDir * math.min(CHASE_SPEED * dt, dir.Magnitude)
                    newPos = Vector3.new(newPos.X, MONSTER_HEIGHT, newPos.Z)
                    moveMonster(m, newPos, moveDir)
                end
            end

        -- ── COOLDOWN: wander freely for COOLDOWN seconds ──────
        elseif m.state == "cooldown" then
            m.timer       = m.timer - dt
            m.wanderTimer = m.wanderTimer - dt

            if m.wanderTimer <= 0 or (m.wanderTarget - m.pos).Magnitude < 5 then
                m.wanderTarget = randomWanderTarget()
                m.wanderTimer  = WANDER_CHANGE
            end

            local dir     = (m.wanderTarget - m.pos)
            local moveDir = dir.Unit
            local newPos  = m.pos + moveDir * WANDER_SPEED * dt
            newPos = Vector3.new(newPos.X, MONSTER_HEIGHT, newPos.Z)
            moveMonster(m, newPos, moveDir)

            if m.timer <= 0 then
                m.state = "wandering"   -- back to normal wandering + detection
            end
        end
    end
end)

-- ── Show/hide on game state change ───────────────────────────
gameStateValue.Changed:Connect(function(newState)
    if newState == "Playing" then
        gameStart = tick()
        lastTick  = tick()
        -- Show monsters after grace period
        task.delay(GRACE_PERIOD, function()
            if gameStateValue.Value == "Playing" then
                for _, m in ipairs(monsters) do
                    setVisible(m, true)
                end
            end
        end)
    else
        resetMonsters()
    end
end)

print("[MonsterAI] Ready — " .. MONSTER_COUNT .. " monsters loaded.")
