-- ============================================================
-- Scoreboard.lua
-- Placement: LocalScript inside StarterGui
-- ============================================================

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService      = game:GetService("TweenService")

local player     = Players.LocalPlayer

local GameEvents     = ReplicatedStorage:WaitForChild("GameEvents")
local RE_GameEnded   = GameEvents:WaitForChild("GameEnded")
local RE_GameStarted = GameEvents:WaitForChild("GameStarted")

-- ── Build GUI ─────────────────────────────────────────────────
local screenGui             = Instance.new("ScreenGui")
screenGui.Name              = "ScoreboardGui"
screenGui.ResetOnSpawn      = false
screenGui.IgnoreGuiInset    = true
screenGui.ZIndexBehavior    = Enum.ZIndexBehavior.Sibling
screenGui.Parent            = player:WaitForChild("PlayerGui")

local backdrop              = Instance.new("Frame")
backdrop.Size               = UDim2.new(1, 0, 1, 0)
backdrop.BackgroundColor3   = Color3.fromRGB(0, 0, 0)
backdrop.BackgroundTransparency = 0.55
backdrop.BorderSizePixel    = 0
backdrop.Visible            = false
backdrop.Parent             = screenGui

local panel                 = Instance.new("Frame")
panel.Size                  = UDim2.new(0, 520, 0, 500)
panel.Position              = UDim2.new(0.5, -260, 0.5, -250)
panel.BackgroundColor3      = Color3.fromRGB(14, 14, 26)
panel.BorderSizePixel       = 0
panel.Visible               = false
panel.Parent                = screenGui

local panelCorner           = Instance.new("UICorner")
panelCorner.CornerRadius    = UDim.new(0, 18)
panelCorner.Parent          = panel

-- Header
local header                = Instance.new("Frame")
header.Size                 = UDim2.new(1, 0, 0, 64)
header.BackgroundColor3     = Color3.fromRGB(255, 140, 0)
header.BorderSizePixel      = 0
header.Parent               = panel

local headerCorner          = Instance.new("UICorner")
headerCorner.CornerRadius   = UDim.new(0, 18)
headerCorner.Parent         = header

local headerFill            = Instance.new("Frame")
headerFill.Size             = UDim2.new(1, 0, 0.5, 0)
headerFill.Position         = UDim2.new(0, 0, 0.5, 0)
headerFill.BackgroundColor3 = Color3.fromRGB(255, 140, 0)
headerFill.BorderSizePixel  = 0
headerFill.Parent           = header

local headerLabel           = Instance.new("TextLabel")
headerLabel.Size            = UDim2.new(1, 0, 1, 0)
headerLabel.BackgroundTransparency = 1
headerLabel.Text            = "GAME OVER"
headerLabel.TextColor3      = Color3.fromRGB(255, 255, 255)
headerLabel.TextScaled      = true
headerLabel.Font            = Enum.Font.GothamBold
headerLabel.Parent          = header

-- Winner line
local winnerLabel           = Instance.new("TextLabel")
winnerLabel.Size            = UDim2.new(1, -20, 0, 46)
winnerLabel.Position        = UDim2.new(0, 10, 0, 70)
winnerLabel.BackgroundTransparency = 1
winnerLabel.Text            = ""
winnerLabel.TextColor3      = Color3.fromRGB(255, 215, 0)
winnerLabel.TextScaled      = true
winnerLabel.Font            = Enum.Font.GothamBold
winnerLabel.Parent          = panel

-- Reason line
local reasonLabel           = Instance.new("TextLabel")
reasonLabel.Size            = UDim2.new(1, -20, 0, 26)
reasonLabel.Position        = UDim2.new(0, 10, 0, 116)
reasonLabel.BackgroundTransparency = 1
reasonLabel.Text            = ""
reasonLabel.TextColor3      = Color3.fromRGB(160, 160, 180)
reasonLabel.TextScaled      = true
reasonLabel.Font            = Enum.Font.Gotham
reasonLabel.Parent          = panel

-- Column headers
local colHeader             = Instance.new("Frame")
colHeader.Size              = UDim2.new(1, -20, 0, 28)
colHeader.Position          = UDim2.new(0, 10, 0, 148)
colHeader.BackgroundTransparency = 1
colHeader.Parent            = panel

local function colLabel(parent, text, xPos, width, color)
    local l = Instance.new("TextLabel")
    l.Size               = UDim2.new(0, width, 1, 0)
    l.Position           = UDim2.new(0, xPos, 0, 0)
    l.BackgroundTransparency = 1
    l.Text               = text
    l.TextColor3         = color or Color3.fromRGB(130, 130, 160)
    l.TextScaled         = true
    l.Font               = Enum.Font.GothamBold
    l.TextXAlignment     = Enum.TextXAlignment.Left
    l.Parent             = parent
    return l
end

colLabel(colHeader, "RANK",   0,   50)
colLabel(colHeader, "PLAYER", 55,  280)
colLabel(colHeader, "SCORE",  340, 130, Color3.fromRGB(255, 215, 0))

-- Column headers row for "STATUS"
colLabel(colHeader, "STATUS", 440, 70, Color3.fromRGB(200, 80, 80))

-- Scrolling list
local listFrame             = Instance.new("ScrollingFrame")
listFrame.Size              = UDim2.new(1, -20, 1, -195)
listFrame.Position          = UDim2.new(0, 10, 0, 180)
listFrame.BackgroundColor3  = Color3.fromRGB(22, 22, 38)
listFrame.BorderSizePixel   = 0
listFrame.ScrollBarThickness = 5
listFrame.CanvasSize        = UDim2.new(0, 0, 0, 0)
listFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
listFrame.Parent            = panel

local listCorner            = Instance.new("UICorner")
listCorner.CornerRadius     = UDim.new(0, 10)
listCorner.Parent           = listFrame

local listLayout            = Instance.new("UIListLayout")
listLayout.SortOrder        = Enum.SortOrder.LayoutOrder
listLayout.Padding          = UDim.new(0, 3)
listLayout.Parent           = listFrame

local listPadding           = Instance.new("UIPadding")
listPadding.PaddingTop      = UDim.new(0, 4)
listPadding.PaddingLeft     = UDim.new(0, 4)
listPadding.PaddingRight    = UDim.new(0, 4)
listPadding.Parent          = listFrame

-- ── Score row builder ─────────────────────────────────────────
local RANK_COLORS = {
    Color3.fromRGB(255, 215, 0),
    Color3.fromRGB(192, 192, 192),
    Color3.fromRGB(205, 127, 50),
}
local RANK_BG = {
    Color3.fromRGB(70, 55, 5),
    Color3.fromRGB(45, 45, 55),
    Color3.fromRGB(55, 38, 18),
}

local function createScoreRow(rank, name, score, isLocalPlayer, eliminated)
    -- Eliminated players always get a grey/dark row regardless of rank
    local rankColor = eliminated and Color3.fromRGB(100, 100, 100)
                      or (RANK_COLORS[rank] or Color3.fromRGB(160, 160, 180))
    local bg        = eliminated and Color3.fromRGB(35, 20, 20)
                      or (RANK_BG[rank] or Color3.fromRGB(30, 30, 48))

    local row               = Instance.new("Frame")
    row.Size                = UDim2.new(1, 0, 0, 46)
    row.BackgroundColor3    = bg
    row.BorderSizePixel     = 0
    row.LayoutOrder         = rank
    row.Parent              = listFrame

    local rowCorner         = Instance.new("UICorner")
    rowCorner.CornerRadius  = UDim.new(0, 7)
    rowCorner.Parent        = row

    if isLocalPlayer then
        local stroke            = Instance.new("UIStroke")
        stroke.Color            = eliminated and Color3.fromRGB(200, 60, 60)
                                             or  Color3.fromRGB(100, 200, 255)
        stroke.Thickness        = 2
        stroke.Parent           = row
    end

    -- Rank / medal
    local rankLbl            = Instance.new("TextLabel")
    rankLbl.Size             = UDim2.new(0, 48, 1, 0)
    rankLbl.BackgroundTransparency = 1
    rankLbl.Text             = tostring(rank)
    rankLbl.TextColor3       = rankColor
    rankLbl.TextScaled       = true
    rankLbl.Font             = Enum.Font.GothamBold
    rankLbl.Parent           = row

    if not eliminated then
        if rank == 1 then rankLbl.Text = "🥇" end
        if rank == 2 then rankLbl.Text = "🥈" end
        if rank == 3 then rankLbl.Text = "🥉" end
    end

    -- Name
    local nameText = name
    if rank == 1 and not eliminated then nameText = nameText .. " 👑" end
    if isLocalPlayer then nameText = nameText .. " (you)" end

    local nameLbl            = Instance.new("TextLabel")
    nameLbl.Size             = UDim2.new(1, -200, 1, 0)
    nameLbl.Position         = UDim2.new(0, 52, 0, 0)
    nameLbl.BackgroundTransparency = 1
    nameLbl.Text             = nameText
    nameLbl.TextColor3       = eliminated and Color3.fromRGB(120, 100, 100)
                               or Color3.fromRGB(235, 235, 235)
    nameLbl.TextScaled       = true
    nameLbl.Font             = Enum.Font.Gotham
    nameLbl.TextXAlignment   = Enum.TextXAlignment.Left
    nameLbl.Parent           = row

    -- Score
    local scoreLbl           = Instance.new("TextLabel")
    scoreLbl.Size            = UDim2.new(0, 100, 1, 0)
    scoreLbl.Position        = UDim2.new(1, -175, 0, 0)
    scoreLbl.BackgroundTransparency = 1
    scoreLbl.Text            = score .. " pts"
    scoreLbl.TextColor3      = rankColor
    scoreLbl.TextScaled      = true
    scoreLbl.Font            = Enum.Font.GothamBold
    scoreLbl.TextXAlignment  = Enum.TextXAlignment.Right
    scoreLbl.Parent          = row

    -- Status badge
    local statusLbl          = Instance.new("TextLabel")
    statusLbl.Size           = UDim2.new(0, 65, 0.7, 0)
    statusLbl.Position       = UDim2.new(1, -70, 0.15, 0)
    statusLbl.BackgroundColor3 = eliminated and Color3.fromRGB(160, 30, 30)
                                or Color3.fromRGB(30, 130, 60)
    statusLbl.BackgroundTransparency = 0.2
    statusLbl.Text           = eliminated and "💀 OUT" or "✔ Active"
    statusLbl.TextColor3     = Color3.fromRGB(255, 255, 255)
    statusLbl.TextScaled     = true
    statusLbl.Font           = Enum.Font.GothamBold
    statusLbl.BorderSizePixel = 0
    statusLbl.Parent         = row

    local statusCorner       = Instance.new("UICorner")
    statusCorner.CornerRadius = UDim.new(0, 5)
    statusCorner.Parent      = statusLbl

    return row
end

-- ── Show / Hide ───────────────────────────────────────────────
local function showScoreboard(winnerName, winnerScore, scoreTable, reason)
    for _, child in ipairs(listFrame:GetChildren()) do
        if child:IsA("Frame") then child:Destroy() end
    end

    winnerLabel.Text = string.format("Winner: %s  (%d pts)", winnerName, winnerScore)
    reasonLabel.Text = reason or ""

    for i, entry in ipairs(scoreTable) do
        createScoreRow(i, entry.name, entry.score, entry.name == player.Name, entry.eliminated)
    end

    backdrop.Visible = true
    panel.Visible    = true

    panel.Size     = UDim2.new(0, 0, 0, 0)
    panel.Position = UDim2.new(0.5, 0, 0.5, 0)

    TweenService:Create(panel, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
        Size     = UDim2.new(0, 520, 0, 500),
        Position = UDim2.new(0.5, -260, 0.5, -250),
    }):Play()
end

local function hideScoreboard()
    backdrop.Visible = false
    panel.Visible    = false
end

RE_GameEnded.OnClientEvent:Connect(showScoreboard)
RE_GameStarted.OnClientEvent:Connect(hideScoreboard)
