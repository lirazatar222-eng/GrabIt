-- ============================================================
-- GameHUD.client.lua
-- Placement: LocalScript inside StarterGui
-- ============================================================

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService      = game:GetService("TweenService")
local RunService        = game:GetService("RunService")

local player        = Players.LocalPlayer
local GAME_DURATION      = 5 * 60

local MarketplaceService  = game:GetService("MarketplaceService")

local GameEvents          = ReplicatedStorage:WaitForChild("GameEvents")
local RE_TimerUpdate      = GameEvents:WaitForChild("TimerUpdate")
local RE_ScoreUpdate      = GameEvents:WaitForChild("ScoreUpdate")
local RE_GameStarted      = GameEvents:WaitForChild("GameStarted")
local RE_GameEnded        = GameEvents:WaitForChild("GameEnded")
local RE_PlayerEliminated = GameEvents:WaitForChild("PlayerEliminated")
local RE_LobbyUpdate      = GameEvents:WaitForChild("LobbyUpdate")
local RE_PlayerReady      = GameEvents:WaitForChild("PlayerReady")
local RE_SpinnerActivated = GameEvents:WaitForChild("SpinnerActivated")
local RE_DebugBoost       = GameEvents:WaitForChild("DebugBoost")
local timeValue           = ReplicatedStorage:WaitForChild("TimeRemaining")

-- ── ScreenGui ─────────────────────────────────────────────────
local screenGui             = Instance.new("ScreenGui")
screenGui.Name              = "GameHUD"
screenGui.ResetOnSpawn      = false
screenGui.IgnoreGuiInset    = true
screenGui.ZIndexBehavior    = Enum.ZIndexBehavior.Sibling
screenGui.Parent            = player:WaitForChild("PlayerGui")

local function roundFrame(parent, size, pos, bg, alpha)
    local f = Instance.new("Frame")
    f.Size                   = size
    f.Position               = pos
    f.BackgroundColor3       = bg or Color3.fromRGB(0,0,0)
    f.BackgroundTransparency = alpha or 0.45
    f.BorderSizePixel        = 0
    f.Parent                 = parent
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, 10)
    c.Parent = f
    return f
end

local function makeLabel(parent, size, pos, text, font, color)
    local l = Instance.new("TextLabel")
    l.Size                   = size
    l.Position               = pos
    l.BackgroundTransparency = 1
    l.Text                   = text
    l.TextColor3             = color or Color3.fromRGB(255,255,255)
    l.TextScaled             = true
    l.Font                   = font or Enum.Font.GothamBold
    l.Parent                 = parent
    return l
end

-- ═══════════════════════════════════════════════════════════════
-- LOBBY SCREEN
-- ═══════════════════════════════════════════════════════════════

local lobbyScreen               = Instance.new("Frame")
lobbyScreen.Size                = UDim2.new(1, 0, 1, 0)
lobbyScreen.BackgroundColor3    = Color3.fromRGB(5, 5, 18)
lobbyScreen.BackgroundTransparency = 0.45
lobbyScreen.BorderSizePixel     = 0
lobbyScreen.Visible             = true
lobbyScreen.ZIndex              = 5
lobbyScreen.Parent              = screenGui

-- helper: add black outline to any TextLabel so it's readable on any background
local function addOutline(label)
    local s = Instance.new("UIStroke")
    s.Color     = Color3.fromRGB(0, 0, 0)
    s.Thickness = 2.5
    s.Parent    = label
end

-- ── "To start a game you need at least 2 players" ────────────
local needLabel                 = Instance.new("TextLabel")
needLabel.Size                  = UDim2.new(0.8, 0, 0, 50)
needLabel.Position              = UDim2.new(0.1, 0, 0.08, 0)
needLabel.BackgroundTransparency = 1
needLabel.Text                  = "To start a game you need at least 2 players"
needLabel.TextColor3            = Color3.fromRGB(255, 255, 255)
needLabel.TextScaled            = true
needLabel.Font                  = Enum.Font.GothamBold
needLabel.ZIndex                = 6
needLabel.Parent                = lobbyScreen
addOutline(needLabel)

-- ── Player count "1 / 2" ─────────────────────────────────────
local countLabel                = Instance.new("TextLabel")
countLabel.Size                 = UDim2.new(0.3, 0, 0, 60)
countLabel.Position             = UDim2.new(0.35, 0, 0.18, 0)
countLabel.BackgroundTransparency = 1
countLabel.Text                 = "1 / 2"
countLabel.TextColor3           = Color3.fromRGB(255, 230, 0)
countLabel.TextScaled           = true
countLabel.Font                 = Enum.Font.GothamBold
countLabel.ZIndex               = 6
countLabel.Parent               = lobbyScreen
addOutline(countLabel)

-- ── Countdown / status ───────────────────────────────────────
local countdownLabel            = Instance.new("TextLabel")
countdownLabel.Size             = UDim2.new(0.6, 0, 0, 30)
countdownLabel.Position         = UDim2.new(0.2, 0, 0.30, 0)
countdownLabel.BackgroundTransparency = 1
countdownLabel.Text             = "Waiting for players..."
countdownLabel.TextColor3       = Color3.fromRGB(255, 255, 255)
countdownLabel.TextScaled       = true
countdownLabel.Font             = Enum.Font.Gotham
countdownLabel.ZIndex           = 6
countdownLabel.Parent           = lobbyScreen
addOutline(countdownLabel)

-- ── HOW TO PLAY panel ────────────────────────────────────────
local rulesPanel                    = Instance.new("Frame")
rulesPanel.Size                     = UDim2.new(0.54, 0, 0, 260)
rulesPanel.Position                 = UDim2.new(0.23, 0, 0.38, 0)
rulesPanel.BackgroundColor3         = Color3.fromRGB(10, 8, 30)
rulesPanel.BackgroundTransparency   = 0.25
rulesPanel.BorderSizePixel          = 0
rulesPanel.ZIndex                   = 6
rulesPanel.Parent                   = lobbyScreen
local rpc = Instance.new("UICorner"); rpc.CornerRadius = UDim.new(0, 14); rpc.Parent = rulesPanel
local rps = Instance.new("UIStroke"); rps.Color = Color3.fromRGB(255, 210, 0); rps.Thickness = 2; rps.Parent = rulesPanel

-- Title inside panel
local rulesTitle                    = Instance.new("TextLabel")
rulesTitle.Size                     = UDim2.new(1, 0, 0, 38)
rulesTitle.Position                 = UDim2.new(0, 0, 0, 6)
rulesTitle.BackgroundTransparency   = 1
rulesTitle.Text                     = "⚔  HOW TO PLAY  ⚔"
rulesTitle.TextColor3               = Color3.fromRGB(255, 215, 0)
rulesTitle.TextScaled               = true
rulesTitle.Font                     = Enum.Font.GothamBold
rulesTitle.ZIndex                   = 7
rulesTitle.Parent                   = rulesPanel
addOutline(rulesTitle)

-- Divider line
local div = Instance.new("Frame")
div.Size             = UDim2.new(0.85, 0, 0, 2)
div.Position         = UDim2.new(0.075, 0, 0, 48)
div.BackgroundColor3 = Color3.fromRGB(255, 210, 0)
div.BackgroundTransparency = 0.4
div.BorderSizePixel  = 0
div.ZIndex           = 7
div.Parent           = rulesPanel

-- Rules: { text, bgColor, textColor }
local rules = {
    { "🚽   Walk over brainrots to score",        Color3.fromRGB(30, 80, 20),   Color3.fromRGB(120, 255, 80)  },
    { "☠️   L + RATIO = you are OUT",             Color3.fromRGB(80, 15, 15),   Color3.fromRGB(255, 80, 80)   },
    { "🗿   SIGMA GRINDSET = 10 points",          Color3.fromRGB(70, 55, 0),    Color3.fromRGB(255, 215, 0)   },
    { "⚡   Last player standing wins",           Color3.fromRGB(0,  55, 80),   Color3.fromRGB(80, 210, 255)  },
    { "⏱   Most points when time ends wins",     Color3.fromRGB(55, 25, 70),   Color3.fromRGB(200, 120, 255) },
}

for i, data in ipairs(rules) do
    local row                       = Instance.new("Frame")
    row.Size                        = UDim2.new(0.88, 0, 0, 32)
    row.Position                    = UDim2.new(0.06, 0, 0, 54 + (i-1) * 38)
    row.BackgroundColor3            = data[2]
    row.BackgroundTransparency      = 0.3
    row.BorderSizePixel             = 0
    row.ZIndex                      = 7
    row.Parent                      = rulesPanel
    local rc = Instance.new("UICorner"); rc.CornerRadius = UDim.new(0, 8); rc.Parent = row

    local lbl                       = Instance.new("TextLabel")
    lbl.Size                        = UDim2.new(1, -10, 1, 0)
    lbl.Position                    = UDim2.new(0, 8, 0, 0)
    lbl.BackgroundTransparency      = 1
    lbl.Text                        = data[1]
    lbl.TextColor3                  = data[3]
    lbl.TextScaled                  = true
    lbl.Font                        = Enum.Font.GothamBold
    lbl.TextXAlignment              = Enum.TextXAlignment.Left
    lbl.ZIndex                      = 8
    lbl.Parent                      = row
    addOutline(lbl)
end

-- (no PLAY button — game starts automatically when enough players join)
local readyBtn = Instance.new("TextButton")  -- kept as invisible dummy for server logic
readyBtn.Visible = false
readyBtn.Parent  = lobbyScreen

-- Ready button state toggle
local isReady = false
readyBtn.MouseButton1Click:Connect(function()
    RE_PlayerReady:FireServer()
    isReady = not isReady
    if isReady then
        readyBtn.BackgroundColor3 = Color3.fromRGB(160, 40, 40)
        readyBtn.Text             = "✖  CANCEL"
    else
        readyBtn.BackgroundColor3 = Color3.fromRGB(40, 160, 60)
        readyBtn.Text             = "✔  PLAY"
    end
end)

-- ═══════════════════════════════════════════════════════════════
-- HUD (shown during game)
-- ═══════════════════════════════════════════════════════════════

local timerFrame  = roundFrame(screenGui, UDim2.new(0,200,0,65), UDim2.new(0.5,-100,0,12))
local timerLabel  = makeLabel(timerFrame, UDim2.new(1,0,0.55,0), UDim2.new(0,0,0,0),
    "8:00", Enum.Font.GothamBold, Color3.fromRGB(255,255,255))
local statusLabel = makeLabel(timerFrame, UDim2.new(1,0,0.45,0), UDim2.new(0,0,0.55,0),
    "Collect items!", Enum.Font.Gotham, Color3.fromRGB(100,255,100))
timerFrame.Visible = false

local scoreFrame      = roundFrame(screenGui, UDim2.new(0,155,0,65), UDim2.new(1,-167,0,12))
makeLabel(scoreFrame, UDim2.new(1,0,0.42,0), UDim2.new(0,0,0,0),
    "YOUR SCORE", Enum.Font.GothamBold, Color3.fromRGB(255,215,0))
local scoreValueLabel = makeLabel(scoreFrame, UDim2.new(1,0,0.58,0), UDim2.new(0,0,0.42,0),
    "0", Enum.Font.GothamBold, Color3.fromRGB(255,255,255))
scoreFrame.Visible    = false

-- ═══════════════════════════════════════════════════════════════
-- MINIMAP (top-center, shown during game)
-- Map is 400×400 studs, centered at 0,0 (X: -200→200, Z: -200→200)
-- ═══════════════════════════════════════════════════════════════
local MAP_SIZE    = 400   -- studs
local MAP_HALF    = MAP_SIZE / 2

local minimapFrame              = Instance.new("Frame")
minimapFrame.Size               = UDim2.new(0, 160, 0, 160)
minimapFrame.Position           = UDim2.new(0, 12, 0, 12)
minimapFrame.BackgroundColor3   = Color3.fromRGB(10, 10, 25)
minimapFrame.BackgroundTransparency = 0.2
minimapFrame.BorderSizePixel    = 0
minimapFrame.Visible            = true
minimapFrame.ZIndex             = 4
minimapFrame.Parent             = screenGui

local minimapCorner             = Instance.new("UICorner")
minimapCorner.CornerRadius      = UDim.new(0, 8)
minimapCorner.Parent            = minimapFrame

local minimapStroke             = Instance.new("UIStroke")
minimapStroke.Color             = Color3.fromRGB(80, 80, 120)
minimapStroke.Thickness         = 1.5
minimapStroke.Parent            = minimapFrame

-- "MAP" label at top of minimap
local minimapTitle              = Instance.new("TextLabel")
minimapTitle.Size               = UDim2.new(1, 0, 0, 18)
minimapTitle.Position           = UDim2.new(0, 0, 0, 2)
minimapTitle.BackgroundTransparency = 1
minimapTitle.Text               = "MAP"
minimapTitle.TextColor3         = Color3.fromRGB(160, 160, 200)
minimapTitle.TextScaled         = true
minimapTitle.Font               = Enum.Font.GothamBold
minimapTitle.ZIndex             = 5
minimapTitle.Parent             = minimapFrame

-- Inner map area (leaves space for the title)
local mapArea                   = Instance.new("Frame")
mapArea.Size                    = UDim2.new(1, -8, 1, -24)
mapArea.Position                = UDim2.new(0, 4, 0, 22)
mapArea.BackgroundColor3        = Color3.fromRGB(30, 80, 30)  -- grass green
mapArea.BackgroundTransparency  = 0.3
mapArea.BorderSizePixel         = 0
mapArea.ZIndex                  = 4
mapArea.Parent                  = minimapFrame

local mapAreaCorner             = Instance.new("UICorner")
mapAreaCorner.CornerRadius      = UDim.new(0, 4)
mapAreaCorner.Parent            = mapArea

-- Helper: convert world XZ to minimap UDim2 position (relative to mapArea)
local function worldToMinimap(worldX, worldZ)
    local nx = (worldX + MAP_HALF) / MAP_SIZE   -- 0→1
    local nz = (worldZ + MAP_HALF) / MAP_SIZE   -- 0→1
    return UDim2.new(nx, -4, nz, -4)
end

-- Helper: draw a static landmark dot on the minimap
local function addLandmark(wx, wz, size, color, alpha)
    local dot           = Instance.new("Frame")
    dot.Size            = UDim2.new(0, size, 0, size)
    dot.Position        = worldToMinimap(wx, wz)
    dot.BackgroundColor3 = color
    dot.BackgroundTransparency = alpha or 0
    dot.BorderSizePixel = 0
    dot.ZIndex          = 5
    dot.Parent          = mapArea
    local c             = Instance.new("UICorner")
    c.CornerRadius      = UDim.new(0.5, 0)
    c.Parent            = dot
    return dot
end

-- ── Static landmarks ──────────────────────────────────────────
-- Central plaza (light grey square)
local plazaDot = Instance.new("Frame")
plazaDot.Size               = UDim2.new(0.18, 0, 0.18, 0)
plazaDot.Position           = UDim2.new(0.41, 0, 0.41, 0)
plazaDot.BackgroundColor3   = Color3.fromRGB(160, 160, 160)
plazaDot.BackgroundTransparency = 0.4
plazaDot.BorderSizePixel    = 0
plazaDot.ZIndex             = 5
plazaDot.Parent             = mapArea

-- Elevated platforms (blue dots)
local platforms = {
    {-80, -80}, {0, -80}, {80, -80},
    {-80,   0},           {80,   0},
    {-80,  80}, {0,  80}, {80,  80},
    {0, 0},
}
for _, p in ipairs(platforms) do
    addLandmark(p[1], p[2], 6, Color3.fromRGB(80, 140, 255), 0.1)
end

-- Tunnels (dark rectangles, approximate positions)
local tunnel1 = Instance.new("Frame")
tunnel1.Size              = UDim2.new(0.25, 0, 0.04, 0)
tunnel1.Position          = UDim2.new(0.375, 0, 0.22, 0)
tunnel1.BackgroundColor3  = Color3.fromRGB(60, 40, 20)
tunnel1.BackgroundTransparency = 0.2
tunnel1.BorderSizePixel   = 0
tunnel1.ZIndex            = 5
tunnel1.Parent            = mapArea

local tunnel2 = Instance.new("Frame")
tunnel2.Size              = UDim2.new(0.04, 0, 0.25, 0)
tunnel2.Position          = UDim2.new(0.72, 0, 0.375, 0)
tunnel2.BackgroundColor3  = Color3.fromRGB(60, 40, 20)
tunnel2.BackgroundTransparency = 0.2
tunnel2.BorderSizePixel   = 0
tunnel2.ZIndex            = 5
tunnel2.Parent            = mapArea

-- Maze (NE corner, orange tint)
local mazeDot = Instance.new("Frame")
mazeDot.Size              = UDim2.new(0.18, 0, 0.18, 0)
mazeDot.Position          = UDim2.new(0.72, 0, 0.1, 0)
mazeDot.BackgroundColor3  = Color3.fromRGB(200, 120, 40)
mazeDot.BackgroundTransparency = 0.4
mazeDot.BorderSizePixel   = 0
mazeDot.ZIndex            = 5
mazeDot.Parent            = mapArea

-- SpawnLocation (center, white)
addLandmark(0, 0, 8, Color3.fromRGB(255, 255, 255), 0.1)

-- ── Player dot (moves in real-time) ──────────────────────────
local playerDot             = Instance.new("Frame")
playerDot.Size              = UDim2.new(0, 8, 0, 8)
playerDot.BackgroundColor3  = Color3.fromRGB(255, 80, 80)
playerDot.BorderSizePixel   = 0
playerDot.ZIndex            = 6
playerDot.Parent            = mapArea

local playerDotCorner       = Instance.new("UICorner")
playerDotCorner.CornerRadius = UDim.new(0.5, 0)
playerDotCorner.Parent      = playerDot

-- Update player dot position every frame
local minimapConnection
local function startMinimapTracking()
    if minimapConnection then minimapConnection:Disconnect() end
    minimapConnection = RunService.Heartbeat:Connect(function()
        local char = player.Character
        if not char then return end
        local root = char:FindFirstChild("HumanoidRootPart")
        if not root then return end
        local wx = math.clamp(root.Position.X, -MAP_HALF, MAP_HALF)
        local wz = math.clamp(root.Position.Z, -MAP_HALF, MAP_HALF)
        playerDot.Position = worldToMinimap(wx, wz)
    end)
end

local function stopMinimapTracking()
    if minimapConnection then
        minimapConnection:Disconnect()
        minimapConnection = nil
    end
end

-- ── Spinner booster button (bottom-right, shown during game) ─
local spinnerBtn                  = Instance.new("TextButton")
spinnerBtn.Size                   = UDim2.new(0, 180, 0, 60)
spinnerBtn.Position               = UDim2.new(1, -192, 1, -80)
spinnerBtn.BackgroundColor3       = Color3.fromRGB(130, 40, 200)
spinnerBtn.BorderSizePixel        = 0
spinnerBtn.Text                   = "⚡ SPEED UP"
spinnerBtn.TextColor3             = Color3.fromRGB(255, 255, 255)
spinnerBtn.TextScaled             = true
spinnerBtn.Font                   = Enum.Font.GothamBold
spinnerBtn.Visible                = false
spinnerBtn.ZIndex                 = 5
spinnerBtn.Parent                 = screenGui

local spinnerCorner               = Instance.new("UICorner")
spinnerCorner.CornerRadius        = UDim.new(0, 12)
spinnerCorner.Parent              = spinnerBtn

local spinnerStroke               = Instance.new("UIStroke")
spinnerStroke.Color               = Color3.fromRGB(200, 120, 255)
spinnerStroke.Thickness           = 2
spinnerStroke.Parent              = spinnerBtn

-- "SPEED ACTIVE" badge (shown after purchase)
local speedActiveBadge            = Instance.new("Frame")
speedActiveBadge.Size             = UDim2.new(0, 180, 0, 38)
speedActiveBadge.Position         = UDim2.new(1, -192, 1, -80)
speedActiveBadge.BackgroundColor3 = Color3.fromRGB(40, 200, 80)
speedActiveBadge.BorderSizePixel  = 0
speedActiveBadge.Visible          = false
speedActiveBadge.ZIndex           = 5
speedActiveBadge.Parent           = screenGui

local speedActiveCorner           = Instance.new("UICorner")
speedActiveCorner.CornerRadius    = UDim.new(0, 12)
speedActiveCorner.Parent          = speedActiveBadge

local speedActiveLabel            = Instance.new("TextLabel")
speedActiveLabel.Size             = UDim2.new(1, 0, 1, 0)
speedActiveLabel.BackgroundTransparency = 1
speedActiveLabel.Text             = "⚡ SPEED UP ACTIVE!"
speedActiveLabel.TextColor3       = Color3.fromRGB(255, 255, 255)
speedActiveLabel.TextScaled       = true
speedActiveLabel.Font             = Enum.Font.GothamBold
speedActiveLabel.ZIndex           = 6
speedActiveLabel.Parent           = speedActiveBadge

spinnerBtn.MouseButton1Click:Connect(function()
    -- Read the product ID that BoosterHandler resolved at startup
    local idValue = ReplicatedStorage:FindFirstChild("SpeedUpProductId")
    local productId = idValue and idValue.Value or 0
    if productId == 0 then
        -- ID not found yet (or product not configured) — free debug boost
        RE_DebugBoost:FireServer()
    else
        -- Open the real Roblox purchase dialog
        MarketplaceService:PromptProductPurchase(player, productId)
    end
end)

-- Fired on purchase AND on join if player already owns the boost
RE_SpinnerActivated.OnClientEvent:Connect(function()
    spinnerBtn.Visible        = false   -- hide buy button permanently
    speedActiveBadge.Visible  = true    -- show "SPEED ACTIVE" badge
end)

-- ── Monster chase sound (Scary Strings from Workspace) ───────
local soundFolder = workspace:WaitForChild("collectVoice"):WaitForChild("Sound Effect Scary")
local chaseSound  = soundFolder:WaitForChild("Scary Strings")
chaseSound.Looped  = true
chaseSound.Volume  = 1

local chaseVignette              = Instance.new("Frame")
chaseVignette.Size               = UDim2.new(1, 0, 1, 0)
chaseVignette.BackgroundColor3   = Color3.fromRGB(180, 0, 0)
chaseVignette.BackgroundTransparency = 1   -- invisible by default
chaseVignette.BorderSizePixel    = 0
chaseVignette.ZIndex             = 9
chaseVignette.Parent             = screenGui

local chaseUIGradient            = Instance.new("UIGradient")
chaseUIGradient.Transparency     = NumberSequence.new({
    NumberSequenceKeypoint.new(0,   0.4),   -- edges: semi-opaque red
    NumberSequenceKeypoint.new(0.4, 0.85),  -- mid: mostly transparent
    NumberSequenceKeypoint.new(0.5, 1),     -- center: fully transparent
    NumberSequenceKeypoint.new(0.6, 0.85),
    NumberSequenceKeypoint.new(1,   0.4),
})
chaseUIGradient.Parent = chaseVignette

local chaseActive = false

local function startChaseEffect()
    if chaseActive then return end
    chaseActive = true
    chaseSound:Play()
    TweenService:Create(chaseVignette, TweenInfo.new(0.4),
        {BackgroundTransparency = 0}):Play()
end

local function stopChaseEffect()
    if not chaseActive then return end
    chaseActive = false
    chaseSound:Stop()
    TweenService:Create(chaseVignette, TweenInfo.new(0.6),
        {BackgroundTransparency = 1}):Play()
end

task.spawn(function()
    local RE_MonsterChase = ReplicatedStorage:WaitForChild("MonsterChase")
    RE_MonsterChase.OnClientEvent:Connect(function(isChasing)
        if isChasing then
            startChaseEffect()
        else
            stopChaseEffect()
        end
    end)
end)

-- ── Elimination overlay ───────────────────────────────────────
local elimOverlay                    = Instance.new("Frame")
elimOverlay.Size                     = UDim2.new(1,0,1,0)
elimOverlay.BackgroundColor3         = Color3.fromRGB(120,0,0)
elimOverlay.BackgroundTransparency   = 0.35
elimOverlay.BorderSizePixel          = 0
elimOverlay.Visible                  = false
elimOverlay.ZIndex                   = 10
elimOverlay.Parent                   = screenGui

local elimBig                        = Instance.new("TextLabel")
elimBig.Size                         = UDim2.new(0.8,0,0,120)
elimBig.Position                     = UDim2.new(0.1,0,0.3,0)
elimBig.BackgroundTransparency       = 1
elimBig.Text                         = "YOU'RE OUT!"
elimBig.TextColor3                   = Color3.fromRGB(255,60,60)
elimBig.TextScaled                   = true
elimBig.Font                         = Enum.Font.GothamBold
elimBig.ZIndex                       = 11
elimBig.Parent                       = elimOverlay

local elimSub                        = Instance.new("TextLabel")
elimSub.Size                         = UDim2.new(0.8,0,0,50)
elimSub.Position                     = UDim2.new(0.1,0,0.55,0)
elimSub.BackgroundTransparency       = 1
elimSub.Text                         = "You collected a bad item. Watch the others finish!"
elimSub.TextColor3                   = Color3.fromRGB(220,180,180)
elimSub.TextScaled                   = true
elimSub.Font                         = Enum.Font.Gotham
elimSub.ZIndex                       = 11
elimSub.Parent                       = elimOverlay

local elimSkull                      = Instance.new("TextLabel")
elimSkull.Size                       = UDim2.new(0,100,0,100)
elimSkull.Position                   = UDim2.new(0.5,-50,0.12,0)
elimSkull.BackgroundTransparency     = 1
elimSkull.Text                       = "💀"
elimSkull.TextScaled                 = true
elimSkull.ZIndex                     = 11
elimSkull.Parent                     = elimOverlay

-- ── Helpers ───────────────────────────────────────────────────
local function formatTime(s)
    return string.format("%d:%02d", math.floor(s/60), s%60)
end

local function flashScore()
    scoreValueLabel.TextColor3 = Color3.fromRGB(80,255,120)
    task.delay(0.25, function()
        scoreValueLabel.TextColor3 = Color3.fromRGB(255,255,255)
    end)
end

-- ── Event handlers ────────────────────────────────────────────
RE_LobbyUpdate.OnClientEvent:Connect(function(readyCount, required, countdown, waitMore)
    countLabel.Text = string.format("%d / %d", readyCount, required)
    if countdown > 0 then
        -- Phase 2: final countdown
        countdownLabel.Text       = string.format("🚀 Starting in %d...", countdown)
        countdownLabel.TextColor3 = Color3.fromRGB(100, 255, 100)
    elseif waitMore > 0 then
        -- Phase 1: waiting for more players
        countdownLabel.Text       = string.format("⏳ Starting in %ds (waiting for more)...", waitMore)
        countdownLabel.TextColor3 = Color3.fromRGB(255, 200, 80)
    else
        countdownLabel.Text       = "Waiting for players..."
        countdownLabel.TextColor3 = Color3.fromRGB(160, 160, 180)
    end
end)

RE_GameStarted.OnClientEvent:Connect(function()
    lobbyScreen.Visible    = false
    timerFrame.Visible     = true
    scoreFrame.Visible     = true
    minimapFrame.Visible   = true
    elimOverlay.Visible    = false
    spinnerBtn.Visible       = true   -- show purchase button when game starts
    speedActiveBadge.Visible = false
    startMinimapTracking()
    timerLabel.Text        = formatTime(GAME_DURATION)
    timerLabel.TextColor3  = Color3.fromRGB(255,255,255)
    statusLabel.Text       = "Collect items!"
    statusLabel.TextColor3 = Color3.fromRGB(100,255,100)
    scoreValueLabel.Text   = "0"
    isReady                = false
end)

RE_TimerUpdate.OnClientEvent:Connect(function(secs)
    timerLabel.Text = formatTime(secs)
    if secs <= 30 then
        timerLabel.TextColor3  = Color3.fromRGB(255,70,70)
        statusLabel.Text       = "Hurry!"
        statusLabel.TextColor3 = Color3.fromRGB(255,70,70)
    elseif secs <= 60 then
        timerLabel.TextColor3  = Color3.fromRGB(255,200,0)
        statusLabel.Text       = "1 minute left!"
        statusLabel.TextColor3 = Color3.fromRGB(255,200,0)
    end
end)

-- ── Collection sound (Banana collect 8 from Workspace) ───────
local collectSound = soundFolder:WaitForChild("Banana collect 8")
collectSound.Volume = 1

RE_ScoreUpdate.OnClientEvent:Connect(function(playerName, score)
    if playerName == player.Name then
        scoreValueLabel.Text = tostring(score)
        flashScore()
        collectSound:Play()
    end
end)

RE_PlayerEliminated.OnClientEvent:Connect(function(playerName)
    if playerName == player.Name then
        stopChaseEffect()   -- stop chase sound when eliminated
        elimOverlay.Visible              = true
        elimOverlay.BackgroundTransparency = 1
        TweenService:Create(elimOverlay, TweenInfo.new(0.6, Enum.EasingStyle.Quad), {
            BackgroundTransparency = 0.35,
        }):Play()
        statusLabel.Text       = "Eliminated!"
        statusLabel.TextColor3 = Color3.fromRGB(255,60,60)
    end
end)

RE_GameEnded.OnClientEvent:Connect(function()
    stopChaseEffect()   -- stop chase sound when game ends

    -- Play end-game audio
    local endSound        = Instance.new("Sound")
    endSound.SoundId      = "rbxassetid://86412379868972"
    endSound.Volume       = 1
    endSound.Parent       = workspace
    local loadWait = 0
    while not endSound.IsLoaded and loadWait < 5 do
        task.wait(0.1)
        loadWait = loadWait + 0.1
    end
    endSound:Play()
    task.delay(15, function() endSound:Destroy() end)

    timerLabel.Text        = "GAME OVER"
    timerLabel.TextColor3  = Color3.fromRGB(255,80,80)
    statusLabel.Text       = "Check the scoreboard!"
    statusLabel.TextColor3 = Color3.fromRGB(200,200,200)
    task.delay(0.5, function() elimOverlay.Visible = false end)
    -- HUD hides when lobby reopens (RE_LobbyUpdate fires after POST_GAME_WAIT)
end)

-- When lobby opens again after game
RE_LobbyUpdate.OnClientEvent:Connect(function()
    if timerFrame.Visible == true then
        -- Game just ended and lobby is opening — handled by GameEnded + delay
    end
end)

-- Show lobby screen when server transitions back
local gameStateValue = ReplicatedStorage:WaitForChild("GameState")
gameStateValue.Changed:Connect(function(newState)
    if newState == "Lobby" then
        task.delay(0.3, function()
            timerFrame.Visible       = false
            scoreFrame.Visible       = false
            minimapFrame.Visible     = false
            spinnerBtn.Visible       = false
            speedActiveBadge.Visible = false
            stopMinimapTracking()
            isReady                  = false
            readyBtn.BackgroundColor3 = Color3.fromRGB(40,160,60)
            readyBtn.Text             = "✔  PLAY"
            countLabel.Text           = "0 / 2"
            countdownLabel.Text       = "Waiting for players..."
            countdownLabel.TextColor3 = Color3.fromRGB(160,160,180)
            lobbyScreen.Visible = true
        end)
    end
end)

timerLabel.Text = formatTime(timeValue.Value)

