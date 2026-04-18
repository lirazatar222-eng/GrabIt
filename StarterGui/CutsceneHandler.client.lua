-- ============================================================
-- CutsceneHandler.client.lua
-- Plays intro cutscene on JOIN, then signals lobby to appear
-- ============================================================

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService      = game:GetService("TweenService")

local player     = Players.LocalPlayer
local playerGui  = player:WaitForChild("PlayerGui")

local GameEvents      = ReplicatedStorage:WaitForChild("GameEvents")
local RE_GameStarted  = GameEvents:WaitForChild("GameStarted")
local RE_CutsceneDone = GameEvents:WaitForChild("CutsceneDone")

-- Signal for GameHUD to wait on before showing lobby
local introComplete = Instance.new("BindableEvent")
introComplete.Name  = "IntroComplete"
introComplete.Parent = playerGui

-- ── Typewriter ────────────────────────────────────────────────
local function typewrite(label, text, speed)
    label.Text = ""
    for i = 1, #text do
        label.Text = string.sub(text, 1, i)
        task.wait(speed)
    end
end

-- ── Draw scary NPC using UI frames ────────────────────────────
local function buildNPCGui(parent)
    local BLACK = Color3.fromRGB(10, 10, 10)
    local NEON  = Color3.fromRGB(255, 60, 60)

    local function rect(x, y, w, h, color, zi)
        local f = Instance.new("Frame")
        f.Position         = UDim2.new(0.5, x - w/2, 0.5, y - h/2)
        f.Size             = UDim2.new(0, w, 0, h)
        f.BackgroundColor3 = color
        f.BorderSizePixel  = 0
        f.ZIndex           = zi or 42
        f.Parent           = parent
        return f
    end

    rect( 0, -50,  80, 130, BLACK)           -- body
    rect( 0, -80, 130,  50, BLACK)           -- shoulders
    rect( 0,-120,  30,  30, BLACK)           -- neck
    rect( 0,-165,  90,  80, BLACK)           -- head
    rect( 0,-215, 130,  15, BLACK)           -- hat brim
    rect( 0,-255,  75,  80, BLACK)           -- hat top
    local eyeL = rect(-22,-170, 18, 14, NEON) -- left eye
    rect( 22,-170,  18,  14, NEON)           -- right eye
    rect(-15,-140,  12,   6, NEON)           -- mouth L
    rect(  0,-136,  12,   6, NEON)           -- mouth M
    rect( 15,-140,  12,   6, NEON)           -- mouth R
    rect(-90, -30,  50,  18, BLACK)          -- left arm
    rect( 90, -30,  50,  18, BLACK)          -- right arm
    rect(-118,-20,  16,  10, NEON)           -- left claw 1
    rect(-118,-36,  10,  10, NEON)           -- left claw 2
    rect(-118,-50,  12,  10, NEON)           -- left claw 3
    rect( 118,-20,  16,  10, NEON)           -- right claw 1
    rect( 118,-36,  10,  10, NEON)           -- right claw 2
    rect( 118,-50,  12,  10, NEON)           -- right claw 3
    rect(-30,  80,  30,  60, BLACK)          -- cape left
    rect( 30,  80,  30,  60, BLACK)          -- cape right
    rect(  0,  60,  50,  60, BLACK)          -- cape center

    -- eye glow
    local glow = Instance.new("Frame")
    glow.Position         = UDim2.new(0.5, -60, 0.5, -183)
    glow.Size             = UDim2.new(0, 120, 0, 50)
    glow.BackgroundColor3 = Color3.fromRGB(180, 0, 0)
    glow.BackgroundTransparency = 0.6
    glow.BorderSizePixel  = 0
    glow.ZIndex           = 41
    glow.Parent           = parent
    local gc = Instance.new("UICorner"); gc.CornerRadius = UDim.new(0.5,0); gc.Parent = glow

    return eyeL
end

-- ── Run the cutscene ──────────────────────────────────────────
local function runCutscene()
    local sg = Instance.new("ScreenGui")
    sg.Name           = "IntroCutscene"
    sg.ResetOnSpawn   = false
    sg.IgnoreGuiInset = true
    sg.DisplayOrder   = 100
    sg.Parent         = playerGui

    -- Dark background
    local bg = Instance.new("Frame")
    bg.Size             = UDim2.new(1,0,1,0)
    bg.BackgroundColor3 = Color3.fromRGB(4, 0, 8)
    bg.BorderSizePixel  = 0
    bg.ZIndex           = 40
    bg.Parent           = sg

    -- Red fog at bottom
    local fog = Instance.new("Frame")
    fog.Size             = UDim2.new(1,0,0.3,0)
    fog.Position         = UDim2.new(0,0,0.7,0)
    fog.BackgroundColor3 = Color3.fromRGB(100,0,0)
    fog.BackgroundTransparency = 0.5
    fog.BorderSizePixel  = 0
    fog.ZIndex           = 41
    fog.Parent           = sg
    local fc = Instance.new("UIGradient")
    fc.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0,1),
        NumberSequenceKeypoint.new(1,0),
    })
    fc.Rotation = -90
    fc.Parent   = fog

    -- Cinematic bars
    local topBar = Instance.new("Frame")
    topBar.Size             = UDim2.new(1,0,0,70)
    topBar.BackgroundColor3 = Color3.fromRGB(0,0,0)
    topBar.BorderSizePixel  = 0
    topBar.ZIndex           = 50
    topBar.Parent           = sg

    local botBar = Instance.new("Frame")
    botBar.Size             = UDim2.new(1,0,0,70)
    botBar.Position         = UDim2.new(0,0,1,-70)
    botBar.BackgroundColor3 = Color3.fromRGB(0,0,0)
    botBar.BorderSizePixel  = 0
    botBar.ZIndex           = 50
    botBar.Parent           = sg

    -- NPC container (slides in from left)
    local npcContainer = Instance.new("Frame")
    npcContainer.Size                 = UDim2.new(1,0,1,0)
    npcContainer.Position             = UDim2.new(-0.35,0,0,0)
    npcContainer.BackgroundTransparency = 1
    npcContainer.ZIndex               = 41
    npcContainer.Parent               = sg

    local eyeRef = buildNPCGui(npcContainer)

    -- Slide NPC in
    TweenService:Create(npcContainer,
        TweenInfo.new(0.7, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
        {Position = UDim2.new(-0.15,0,0,0)}):Play()

    -- Eye pulse
    local eyePulse = true
    task.spawn(function()
        while eyePulse do
            TweenService:Create(eyeRef, TweenInfo.new(0.4),
                {BackgroundColor3 = Color3.fromRGB(255,255,100)}):Play()
            task.wait(0.4)
            TweenService:Create(eyeRef, TweenInfo.new(0.4),
                {BackgroundColor3 = Color3.fromRGB(220,30,30)}):Play()
            task.wait(0.4)
        end
    end)

    -- Dialog box
    local dialogBox = Instance.new("Frame")
    dialogBox.Size                 = UDim2.new(0.42,0,0,140)
    dialogBox.Position             = UDim2.new(0.55,0,0.5,-70)
    dialogBox.BackgroundColor3     = Color3.fromRGB(8,2,15)
    dialogBox.BackgroundTransparency = 0.1
    dialogBox.BorderSizePixel      = 0
    dialogBox.ZIndex               = 45
    dialogBox.Parent               = sg
    local dc = Instance.new("UICorner"); dc.CornerRadius = UDim.new(0,12); dc.Parent = dialogBox
    local ds = Instance.new("UIStroke"); ds.Color = Color3.fromRGB(200,30,30); ds.Thickness = 2.5; ds.Parent = dialogBox

    local nameLabel = Instance.new("TextLabel")
    nameLabel.Size                   = UDim2.new(1,-16,0,36)
    nameLabel.Position               = UDim2.new(0,8,0,8)
    nameLabel.BackgroundTransparency = 1
    nameLabel.Text                   = "☠  THE COLLECTOR"
    nameLabel.TextColor3             = Color3.fromRGB(255,50,50)
    nameLabel.TextScaled             = true
    nameLabel.Font                   = Enum.Font.GothamBold
    nameLabel.TextXAlignment         = Enum.TextXAlignment.Left
    nameLabel.ZIndex                 = 46
    nameLabel.Parent                 = dialogBox

    local divider = Instance.new("Frame")
    divider.Size             = UDim2.new(1,-16,0,2)
    divider.Position         = UDim2.new(0,8,0,46)
    divider.BackgroundColor3 = Color3.fromRGB(180,20,20)
    divider.BorderSizePixel  = 0
    divider.ZIndex           = 46
    divider.Parent           = dialogBox

    local dialogLabel = Instance.new("TextLabel")
    dialogLabel.Size                   = UDim2.new(1,-16,0,85)
    dialogLabel.Position               = UDim2.new(0,8,0,52)
    dialogLabel.BackgroundTransparency = 1
    dialogLabel.Text                   = ""
    dialogLabel.TextColor3             = Color3.fromRGB(210,210,210)
    dialogLabel.TextScaled             = true
    dialogLabel.Font                   = Enum.Font.Gotham
    dialogLabel.TextXAlignment         = Enum.TextXAlignment.Left
    dialogLabel.TextWrapped            = true
    dialogLabel.ZIndex                 = 46
    dialogLabel.Parent                 = dialogBox

    -- Sounds
    local collectVoice = Instance.new("Sound")
    collectVoice.SoundId = "rbxassetid://123849057409625"
    collectVoice.Volume  = 1
    collectVoice.Parent  = workspace

    local laugh = Instance.new("Sound")
    laugh.SoundId = "rbxassetid://153092315"
    laugh.Volume  = 1.2
    laugh.Parent  = workspace

    -- ── Sequence ──────────────────────────────────────────────
    task.wait(0.5)

    collectVoice:Play()
    typewrite(dialogLabel,
        "Collect all the items on the map...\nand then bring them to me.\nWe'll meet again!",
        0.04)

    while collectVoice.IsPlaying do task.wait(0.1) end

    task.wait(0.3)
    laugh:Play()

    -- Screen shake
    for i = 1, 6 do
        TweenService:Create(bg, TweenInfo.new(0.08),
            {Position = UDim2.new(0, math.random(-6,6), 0, math.random(-4,4))}):Play()
        task.wait(0.08)
    end
    TweenService:Create(bg, TweenInfo.new(0.1), {Position = UDim2.new(0,0,0,0)}):Play()

    task.wait(1.8)

    -- Fade everything out
    eyePulse = false
    TweenService:Create(bg,          TweenInfo.new(0.6), {BackgroundTransparency=1}):Play()
    TweenService:Create(fog,         TweenInfo.new(0.6), {BackgroundTransparency=1}):Play()
    TweenService:Create(topBar,      TweenInfo.new(0.4), {BackgroundTransparency=1}):Play()
    TweenService:Create(botBar,      TweenInfo.new(0.4), {BackgroundTransparency=1}):Play()
    TweenService:Create(npcContainer,TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.In),
        {Position = UDim2.new(-0.35,0,0,0)}):Play()
    TweenService:Create(dialogBox,   TweenInfo.new(0.4), {BackgroundTransparency=1}):Play()
    for _, child in ipairs(dialogBox:GetChildren()) do
        if child:IsA("TextLabel") then
            TweenService:Create(child, TweenInfo.new(0.4), {TextTransparency=1}):Play()
        elseif child:IsA("Frame") then
            TweenService:Create(child, TweenInfo.new(0.4), {BackgroundTransparency=1}):Play()
        end
    end

    task.wait(0.7)
    sg:Destroy()
    task.delay(2, function()
        collectVoice:Destroy()
        laugh:Destroy()
    end)

    -- Signal lobby to appear (intro on join) or teleport to game (game start)
    introComplete:Fire()
    RE_CutsceneDone:FireServer()  -- tells server: cutscene done, teleport me to game map
end

-- ── Run after PLAY is pressed (on game start) ────────────────
local GameEvents     = ReplicatedStorage:WaitForChild("GameEvents")
local RE_GameStarted = GameEvents:WaitForChild("GameStarted")

RE_GameStarted.OnClientEvent:Connect(function()
    task.spawn(runCutscene)
end)
