-- ============================================================
-- DailyRewards.client.lua
-- Shows the daily surprise board after the intro cutscene
-- ============================================================

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService      = game:GetService("TweenService")

local player    = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local GameEvents    = ReplicatedStorage:WaitForChild("GameEvents")
local RE_DailyData  = GameEvents:WaitForChild("DailyRewardData")
local RE_ClaimDaily = GameEvents:WaitForChild("ClaimDailyReward")

-- Wait for CutsceneHandler to create IntroComplete
local introComplete = playerGui:WaitForChild("IntroComplete", 30)

-- Day accent colors
local DAY_COLORS = {
    Color3.fromRGB(255, 210,  50),  -- 1 gold
    Color3.fromRGB( 80, 180, 255),  -- 2 blue
    Color3.fromRGB(100, 230, 100),  -- 3 green
    Color3.fromRGB(255, 120,  50),  -- 4 orange
    Color3.fromRGB(180, 100, 255),  -- 5 purple
    Color3.fromRGB(255,  80, 160),  -- 6 pink
    Color3.fromRGB(255, 215,   0),  -- 7 mega gold
}

-- ── Build ScreenGui ───────────────────────────────────────────
local sg              = Instance.new("ScreenGui")
sg.Name               = "DailyRewardsGui"
sg.ResetOnSpawn       = false
sg.IgnoreGuiInset     = true
sg.DisplayOrder       = 60
sg.Parent             = playerGui

-- Dark overlay
local overlay                    = Instance.new("Frame")
overlay.Size                     = UDim2.new(1, 0, 1, 0)
overlay.BackgroundColor3         = Color3.fromRGB(0, 0, 0)
overlay.BackgroundTransparency   = 0.45
overlay.BorderSizePixel          = 0
overlay.Visible                  = false
overlay.ZIndex                   = 20
overlay.Parent                   = sg

-- Main panel
local panel                      = Instance.new("Frame")
panel.Size                       = UDim2.new(0, 640, 0, 390)
panel.Position                   = UDim2.new(0.5, -320, 0.5, -195)
panel.BackgroundColor3           = Color3.fromRGB(12, 8, 32)
panel.BackgroundTransparency     = 0.05
panel.BorderSizePixel            = 0
panel.ZIndex                     = 21
panel.Parent                     = overlay
local _c = Instance.new("UICorner"); _c.CornerRadius = UDim.new(0, 18); _c.Parent = panel
local _s = Instance.new("UIStroke"); _s.Color = Color3.fromRGB(255, 210, 0); _s.Thickness = 2.5; _s.Parent = panel

-- Title
local titleLbl                   = Instance.new("TextLabel")
titleLbl.Size                    = UDim2.new(1, -60, 0, 46)
titleLbl.Position                = UDim2.new(0, 10, 0, 8)
titleLbl.BackgroundTransparency  = 1
titleLbl.Text                    = "🎁  DAILY SURPRISE!"
titleLbl.TextColor3              = Color3.fromRGB(255, 215, 0)
titleLbl.TextScaled              = true
titleLbl.Font                    = Enum.Font.GothamBold
titleLbl.ZIndex                  = 22
titleLbl.Parent                  = panel

-- Subtitle
local subLbl                     = Instance.new("TextLabel")
subLbl.Size                      = UDim2.new(1, 0, 0, 20)
subLbl.Position                  = UDim2.new(0, 0, 0, 56)
subLbl.BackgroundTransparency    = 1
subLbl.Text                      = "Come back every day for bigger rewards!"
subLbl.TextColor3                = Color3.fromRGB(170, 160, 210)
subLbl.TextScaled                = true
subLbl.Font                      = Enum.Font.Gotham
subLbl.ZIndex                    = 22
subLbl.Parent                    = panel

-- Close button (✕)
local closeBtn                   = Instance.new("TextButton")
closeBtn.Size                    = UDim2.new(0, 34, 0, 34)
closeBtn.Position                = UDim2.new(1, -40, 0, 6)
closeBtn.BackgroundColor3        = Color3.fromRGB(55, 30, 75)
closeBtn.BorderSizePixel         = 0
closeBtn.Text                    = "✕"
closeBtn.TextColor3              = Color3.fromRGB(210, 160, 255)
closeBtn.TextScaled              = true
closeBtn.Font                    = Enum.Font.GothamBold
closeBtn.ZIndex                  = 22
closeBtn.Parent                  = panel
local _cc = Instance.new("UICorner"); _cc.CornerRadius = UDim.new(0, 8); _cc.Parent = closeBtn

-- ── 7-day cards ───────────────────────────────────────────────
local CARD_W   = 78
local CARD_GAP = 7
local TOTAL_W  = 7 * CARD_W + 6 * CARD_GAP   -- 546 + 42 = 588
local START_X  = (640 - TOTAL_W) / 2           -- ~26

local dayCards = {}

for d = 1, 7 do
    local card                   = Instance.new("Frame")
    card.Size                    = UDim2.new(0, CARD_W, 0, 168)
    card.Position                = UDim2.new(0, START_X + (d-1)*(CARD_W+CARD_GAP), 0, 82)
    card.BackgroundColor3        = Color3.fromRGB(28, 18, 55)
    card.BackgroundTransparency  = 0.3
    card.BorderSizePixel         = 0
    card.ZIndex                  = 22
    card.Parent                  = panel
    local cc = Instance.new("UICorner"); cc.CornerRadius = UDim.new(0, 10); cc.Parent = card
    local cs = Instance.new("UIStroke"); cs.Color = Color3.fromRGB(80, 60, 120); cs.Thickness = 1.5; cs.Parent = card

    -- "DAY X" label
    local dayLbl                 = Instance.new("TextLabel")
    dayLbl.Size                  = UDim2.new(1, 0, 0, 20)
    dayLbl.Position              = UDim2.new(0, 0, 0, 4)
    dayLbl.BackgroundTransparency = 1
    dayLbl.Text                  = "DAY " .. d
    dayLbl.TextColor3            = Color3.fromRGB(150, 130, 190)
    dayLbl.TextScaled            = true
    dayLbl.Font                  = Enum.Font.GothamBold
    dayLbl.ZIndex                = 23
    dayLbl.Parent                = card

    -- Icon (emoji)
    local iconLbl                = Instance.new("TextLabel")
    iconLbl.Size                 = UDim2.new(1, 0, 0, 46)
    iconLbl.Position             = UDim2.new(0, 0, 0, 26)
    iconLbl.BackgroundTransparency = 1
    iconLbl.TextScaled           = true
    iconLbl.Font                 = Enum.Font.GothamBold
    iconLbl.ZIndex               = 23
    iconLbl.Parent               = card

    -- Reward text
    local rewardLbl              = Instance.new("TextLabel")
    rewardLbl.Size               = UDim2.new(1, -6, 0, 62)
    rewardLbl.Position           = UDim2.new(0, 3, 0, 74)
    rewardLbl.BackgroundTransparency = 1
    rewardLbl.TextColor3         = Color3.fromRGB(215, 210, 235)
    rewardLbl.TextScaled         = true
    rewardLbl.TextWrapped        = true
    rewardLbl.Font               = Enum.Font.Gotham
    rewardLbl.ZIndex             = 23
    rewardLbl.Parent             = card

    -- Status badge (bottom)
    local statusLbl              = Instance.new("TextLabel")
    statusLbl.Size               = UDim2.new(1, 0, 0, 22)
    statusLbl.Position           = UDim2.new(0, 0, 1, -24)
    statusLbl.BackgroundTransparency = 1
    statusLbl.TextScaled         = true
    statusLbl.Font               = Enum.Font.GothamBold
    statusLbl.ZIndex             = 23
    statusLbl.Parent             = card

    -- Invisible button overlay — used in debug mode so each card is clickable
    local cardBtn                = Instance.new("TextButton")
    cardBtn.Size                 = UDim2.new(1, 0, 1, 0)
    cardBtn.BackgroundTransparency = 1
    cardBtn.Text                 = ""
    cardBtn.ZIndex               = 25
    cardBtn.Visible              = false
    cardBtn.Parent               = card

    dayCards[d] = {
        card      = card,
        stroke    = cs,
        dayLbl    = dayLbl,
        iconLbl   = iconLbl,
        rewardLbl = rewardLbl,
        statusLbl = statusLbl,
        cardBtn   = cardBtn,
    }
end

-- ── Claim button ──────────────────────────────────────────────
local claimBtn                   = Instance.new("TextButton")
claimBtn.Size                    = UDim2.new(0, 220, 0, 50)
claimBtn.Position                = UDim2.new(0.5, -110, 0, 262)
claimBtn.BackgroundColor3        = Color3.fromRGB(35, 175, 60)
claimBtn.BorderSizePixel         = 0
claimBtn.Text                    = "🎁  CLAIM!"
claimBtn.TextColor3              = Color3.fromRGB(255, 255, 255)
claimBtn.TextScaled              = true
claimBtn.Font                    = Enum.Font.GothamBold
claimBtn.ZIndex                  = 22
claimBtn.Parent                  = panel
local _bc = Instance.new("UICorner"); _bc.CornerRadius = UDim.new(0, 14); _bc.Parent = claimBtn
local _bs = Instance.new("UIStroke"); _bs.Color = Color3.fromRGB(100, 255, 120); _bs.Thickness = 2; _bs.Parent = claimBtn

-- Status message (shown after claiming / already claimed)
local msgLbl                     = Instance.new("TextLabel")
msgLbl.Size                      = UDim2.new(1, 0, 0, 26)
msgLbl.Position                  = UDim2.new(0, 0, 0, 325)
msgLbl.BackgroundTransparency    = 1
msgLbl.Text                      = ""
msgLbl.TextColor3                = Color3.fromRGB(100, 255, 140)
msgLbl.TextScaled                = true
msgLbl.Font                      = Enum.Font.Gotham
msgLbl.ZIndex                    = 22
msgLbl.Parent                    = panel

-- ── Update card visuals ───────────────────────────────────────
local pulseThread

local cardConnections = {}  -- store debug click connections so we can clean up

local function updateCards(data)
    if pulseThread then task.cancel(pulseThread) end

    -- Clean up old debug connections
    for _, conn in ipairs(cardConnections) do conn:Disconnect() end
    cardConnections = {}

    local rewards   = data.rewards
    local streak    = data.streak    or 0
    local nextDay   = data.nextDay   or 1
    local canClaim  = data.canClaim
    local debugMode = data.debugMode or false

    for d = 1, 7 do
        local dc  = dayCards[d]
        local r   = rewards[d]
        local col = DAY_COLORS[d]

        dc.iconLbl.Text   = r.icon
        dc.rewardLbl.Text = r.label

        if d < nextDay then
            -- Already claimed this day
            dc.card.BackgroundColor3     = Color3.fromRGB(18, 50, 20)
            dc.card.BackgroundTransparency = 0.35
            dc.stroke.Color              = Color3.fromRGB(60, 190, 70)
            dc.stroke.Thickness          = 1.5
            dc.dayLbl.TextColor3         = Color3.fromRGB(90, 210, 100)
            dc.rewardLbl.TextColor3      = Color3.fromRGB(140, 230, 145)
            dc.statusLbl.Text            = "✓"
            dc.statusLbl.TextColor3      = Color3.fromRGB(80, 255, 100)

        elseif d == nextDay then
            -- Today's reward
            dc.card.BackgroundColor3     = Color3.fromRGB(38, 22, 75)
            dc.card.BackgroundTransparency = 0.1
            dc.stroke.Color              = col
            dc.stroke.Thickness          = 2.5
            dc.dayLbl.TextColor3         = col
            dc.rewardLbl.TextColor3      = Color3.fromRGB(235, 230, 255)
            if canClaim then
                dc.statusLbl.Text        = "← TODAY"
                dc.statusLbl.TextColor3  = col
                -- Pulse glow
                pulseThread = task.spawn(function()
                    while overlay.Visible do
                        TweenService:Create(dc.card, TweenInfo.new(0.65),
                            { BackgroundTransparency = 0.05 }):Play()
                        task.wait(0.65)
                        TweenService:Create(dc.card, TweenInfo.new(0.65),
                            { BackgroundTransparency = 0.28 }):Play()
                        task.wait(0.65)
                    end
                end)
            else
                dc.statusLbl.Text        = "✓ CLAIMED"
                dc.statusLbl.TextColor3  = col
            end

        else
            -- Future days (locked)
            dc.card.BackgroundColor3     = Color3.fromRGB(18, 12, 38)
            dc.card.BackgroundTransparency = 0.5
            dc.stroke.Color              = Color3.fromRGB(60, 48, 90)
            dc.stroke.Thickness          = 1
            dc.dayLbl.TextColor3         = Color3.fromRGB(100, 88, 130)
            dc.rewardLbl.TextColor3      = Color3.fromRGB(110, 100, 140)
            dc.statusLbl.Text            = "🔒"
            dc.statusLbl.TextColor3      = Color3.fromRGB(100, 88, 130)
        end
    end

    if debugMode then
        -- ── Debug mode: every card is clickable ───────────────
        claimBtn.Visible = false
        msgLbl.Text      = "🛠  DEBUG — click any day to claim it"
        msgLbl.TextColor3 = Color3.fromRGB(255, 200, 60)

        for d = 1, 7 do
            local dc  = dayCards[d]
            local col = DAY_COLORS[d]

            -- Override all cards to look available
            dc.card.BackgroundColor3    = Color3.fromRGB(38, 22, 75)
            dc.card.BackgroundTransparency = 0.15
            dc.stroke.Color             = col
            dc.stroke.Thickness         = 2
            dc.dayLbl.TextColor3        = col
            dc.rewardLbl.TextColor3     = Color3.fromRGB(230, 225, 255)
            dc.statusLbl.Text           = "🛠"
            dc.statusLbl.TextColor3     = col
            dc.cardBtn.Visible          = true

            -- Hover highlight
            local baseAlpha = 0.15
            dc.cardBtn.MouseEnter:Connect(function()
                dc.card.BackgroundTransparency = 0.0
            end)
            dc.cardBtn.MouseLeave:Connect(function()
                dc.card.BackgroundTransparency = baseAlpha
            end)

            -- Click → claim that specific day
            local conn = dc.cardBtn.MouseButton1Click:Connect(function()
                msgLbl.Text      = "⏳ Claiming Day " .. d .. "..."
                msgLbl.TextColor3 = Color3.fromRGB(255, 255, 120)
                RE_ClaimDaily:FireServer(d)
            end)
            table.insert(cardConnections, conn)
        end
    else
        -- ── Normal mode ───────────────────────────────────────
        for d = 1, 7 do
            dayCards[d].cardBtn.Visible = false
        end

        if canClaim then
            claimBtn.Visible          = true
            claimBtn.Active           = true
            claimBtn.Text             = "🎁  CLAIM DAY " .. nextDay .. "!"
            claimBtn.BackgroundColor3 = Color3.fromRGB(35, 175, 60)
            msgLbl.Text               = ""
        else
            claimBtn.Visible  = false
            local nextStreakDay = (streak >= 7) and 1 or (streak + 1)
            msgLbl.Text       = "✓ Come back tomorrow for Day " .. nextStreakDay .. "!"
            msgLbl.TextColor3 = Color3.fromRGB(160, 150, 200)
        end
    end
end

-- ── Show / hide animations ────────────────────────────────────
local function showPanel()
    overlay.Visible  = true
    panel.Size       = UDim2.new(0, 0, 0, 0)
    panel.Position   = UDim2.new(0.5, 0, 0.5, 0)
    TweenService:Create(panel,
        TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
            Size     = UDim2.new(0, 640, 0, 390),
            Position = UDim2.new(0.5, -320, 0.5, -195),
        }):Play()
end

local function hidePanel()
    if pulseThread then task.cancel(pulseThread) end
    TweenService:Create(panel,
        TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.In), {
            Size     = UDim2.new(0, 0, 0, 0),
            Position = UDim2.new(0.5, 0, 0.5, 0),
        }):Play()
    task.delay(0.25, function() overlay.Visible = false end)
end

-- ── Buttons ───────────────────────────────────────────────────
closeBtn.MouseButton1Click:Connect(hidePanel)

claimBtn.MouseButton1Click:Connect(function()
    if not claimBtn.Active then return end
    claimBtn.Active           = false
    claimBtn.Text             = "⏳ Claiming..."
    claimBtn.BackgroundColor3 = Color3.fromRGB(60, 60, 130)
    RE_ClaimDaily:FireServer()
end)

-- ── Receive data from server ──────────────────────────────────
local pendingData = nil   -- data received before cutscene ended

RE_DailyData.OnClientEvent:Connect(function(data)
    updateCards(data)

    if data.justClaimed then
        claimBtn.Visible  = false
        msgLbl.Text       = "🎉  " .. data.reward.label .. " — good luck!"
        msgLbl.TextColor3 = Color3.fromRGB(100, 255, 150)
        -- Close after 2.5s
        task.delay(2.5, hidePanel)
        return
    end

    -- Show panel only if player can claim AND intro is done
    if data.canClaim then
        local introGui = playerGui:FindFirstChild("IntroComplete")
        if introGui then
            -- Cutscene already done — show immediately
            showPanel()
        else
            -- Store and wait for cutscene to finish
            pendingData = data
        end
    end
end)

-- Show the board right after the intro cutscene ends
if introComplete then
    introComplete.Event:Connect(function()
        if pendingData and pendingData.canClaim then
            task.wait(0.6)   -- small pause after cutscene fade
            updateCards(pendingData)
            showPanel()
            pendingData = nil
        end
    end)
end

print("[DailyRewards] Client ready.")
