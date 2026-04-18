-- ============================================================
-- GameHUD.lua
-- Placement: LocalScript inside StarterGui
-- ============================================================

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService      = game:GetService("TweenService")

local player        = Players.LocalPlayer
local GAME_DURATION = 8 * 60

local GameEvents          = ReplicatedStorage:WaitForChild("GameEvents")
local RE_TimerUpdate      = GameEvents:WaitForChild("TimerUpdate")
local RE_ScoreUpdate      = GameEvents:WaitForChild("ScoreUpdate")
local RE_GameStarted      = GameEvents:WaitForChild("GameStarted")
local RE_GameEnded        = GameEvents:WaitForChild("GameEnded")
local RE_PlayerEliminated = GameEvents:WaitForChild("PlayerEliminated")
local timeValue           = ReplicatedStorage:WaitForChild("TimeRemaining")

-- ── Build HUD ─────────────────────────────────────────────────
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
    f.BackgroundColor3       = bg or Color3.fromRGB(0, 0, 0)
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
    l.TextColor3             = color or Color3.fromRGB(255, 255, 255)
    l.TextScaled             = true
    l.Font                   = font or Enum.Font.GothamBold
    l.Parent                 = parent
    return l
end

-- Timer panel (top-centre)
local timerFrame = roundFrame(screenGui, UDim2.new(0, 200, 0, 65), UDim2.new(0.5, -100, 0, 12))
local timerLabel = makeLabel(timerFrame, UDim2.new(1, 0, 0.55, 0), UDim2.new(0, 0, 0, 0),
    "8:00", Enum.Font.GothamBold, Color3.fromRGB(255, 255, 255))
local statusLabel = makeLabel(timerFrame, UDim2.new(1, 0, 0.45, 0), UDim2.new(0, 0, 0.55, 0),
    "Waiting for players…", Enum.Font.Gotham, Color3.fromRGB(180, 180, 180))

-- Score panel (top-right)
local scoreFrame = roundFrame(screenGui, UDim2.new(0, 155, 0, 65), UDim2.new(1, -167, 0, 12))
makeLabel(scoreFrame, UDim2.new(1, 0, 0.42, 0), UDim2.new(0, 0, 0, 0),
    "YOUR SCORE", Enum.Font.GothamBold, Color3.fromRGB(255, 215, 0))
local scoreValueLabel = makeLabel(scoreFrame, UDim2.new(1, 0, 0.58, 0), UDim2.new(0, 0, 0.42, 0),
    "0", Enum.Font.GothamBold, Color3.fromRGB(255, 255, 255))

-- ── Elimination overlay ───────────────────────────────────────
local elimOverlay             = Instance.new("Frame")
elimOverlay.Size              = UDim2.new(1, 0, 1, 0)
elimOverlay.BackgroundColor3  = Color3.fromRGB(120, 0, 0)
elimOverlay.BackgroundTransparency = 0.35
elimOverlay.BorderSizePixel   = 0
elimOverlay.Visible           = false
elimOverlay.ZIndex            = 10
elimOverlay.Parent            = screenGui

-- Big "YOU'RE OUT!" text
local elimBigLabel            = Instance.new("TextLabel")
elimBigLabel.Size             = UDim2.new(0.8, 0, 0, 120)
elimBigLabel.Position         = UDim2.new(0.1, 0, 0.3, 0)
elimBigLabel.BackgroundTransparency = 1
elimBigLabel.Text             = "YOU'RE OUT!"
elimBigLabel.TextColor3       = Color3.fromRGB(255, 60, 60)
elimBigLabel.TextScaled       = true
elimBigLabel.Font             = Enum.Font.GothamBold
elimBigLabel.ZIndex           = 11
elimBigLabel.Parent           = elimOverlay

-- Sub-text
local elimSubLabel            = Instance.new("TextLabel")
elimSubLabel.Size             = UDim2.new(0.8, 0, 0, 50)
elimSubLabel.Position         = UDim2.new(0.1, 0, 0.55, 0)
elimSubLabel.BackgroundTransparency = 1
elimSubLabel.Text             = "You collected a bad item. Watch the others finish!"
elimSubLabel.TextColor3       = Color3.fromRGB(220, 180, 180)
elimSubLabel.TextScaled       = true
elimSubLabel.Font             = Enum.Font.Gotham
elimSubLabel.ZIndex           = 11
elimSubLabel.Parent           = elimOverlay

-- Skull icon
local elimSkull               = Instance.new("TextLabel")
elimSkull.Size                = UDim2.new(0, 100, 0, 100)
elimSkull.Position            = UDim2.new(0.5, -50, 0.12, 0)
elimSkull.BackgroundTransparency = 1
elimSkull.Text                = "💀"
elimSkull.TextScaled          = true
elimSkull.ZIndex              = 11
elimSkull.Parent              = elimOverlay

-- ── Helpers ───────────────────────────────────────────────────
local function formatTime(secs)
    return string.format("%d:%02d", math.floor(secs / 60), secs % 60)
end

local function flashScore()
    scoreValueLabel.TextColor3 = Color3.fromRGB(80, 255, 120)
    task.delay(0.25, function()
        scoreValueLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
    end)
end

local function showEliminationOverlay()
    elimOverlay.Visible              = true
    elimOverlay.BackgroundTransparency = 1
    TweenService:Create(elimOverlay, TweenInfo.new(0.6, Enum.EasingStyle.Quad), {
        BackgroundTransparency = 0.35,
    }):Play()
end

-- ── Event handlers ────────────────────────────────────────────
RE_GameStarted.OnClientEvent:Connect(function()
    timerLabel.Text        = formatTime(GAME_DURATION)
    timerLabel.TextColor3  = Color3.fromRGB(255, 255, 255)
    statusLabel.Text       = "Collect items!"
    statusLabel.TextColor3 = Color3.fromRGB(100, 255, 100)
    scoreValueLabel.Text   = "0"
    elimOverlay.Visible    = false
end)

RE_TimerUpdate.OnClientEvent:Connect(function(secs)
    timerLabel.Text = formatTime(secs)
    if secs <= 30 then
        timerLabel.TextColor3  = Color3.fromRGB(255, 70, 70)
        statusLabel.Text       = "Hurry!"
        statusLabel.TextColor3 = Color3.fromRGB(255, 70, 70)
    elseif secs <= 60 then
        timerLabel.TextColor3  = Color3.fromRGB(255, 200, 0)
        statusLabel.Text       = "1 minute left!"
        statusLabel.TextColor3 = Color3.fromRGB(255, 200, 0)
    end
end)

RE_ScoreUpdate.OnClientEvent:Connect(function(playerName, score)
    if playerName == player.Name then
        scoreValueLabel.Text = tostring(score)
        flashScore()
    end
end)

RE_PlayerEliminated.OnClientEvent:Connect(function(playerName)
    if playerName == player.Name then
        showEliminationOverlay()
        statusLabel.Text       = "Eliminated!"
        statusLabel.TextColor3 = Color3.fromRGB(255, 60, 60)
    end
end)

RE_GameEnded.OnClientEvent:Connect(function()
    timerLabel.Text        = "GAME OVER"
    timerLabel.TextColor3  = Color3.fromRGB(255, 80, 80)
    statusLabel.Text       = "Check the scoreboard!"
    statusLabel.TextColor3 = Color3.fromRGB(200, 200, 200)
    -- Hide elimination overlay so the scoreboard is visible
    task.delay(0.5, function()
        elimOverlay.Visible = false
    end)
end)

timerLabel.Text = formatTime(timeValue.Value)
