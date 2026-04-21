-- ============================================================
-- CutsceneHandler.client.lua  —  BRAINROT EDITION 🗿
-- ============================================================

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService      = game:GetService("TweenService")

local player     = Players.LocalPlayer
local playerGui  = player:WaitForChild("PlayerGui")

local GameEvents      = ReplicatedStorage:WaitForChild("GameEvents")
local RE_GameStarted  = GameEvents:WaitForChild("GameStarted")
local RE_CutsceneDone = GameEvents:WaitForChild("CutsceneDone")

-- Signal for DailyRewards / lobby to wait on
local introComplete = Instance.new("BindableEvent")
introComplete.Name   = "IntroComplete"
introComplete.Parent = playerGui

-- ── Typewriter ────────────────────────────────────────────────
local function typewrite(label, text, speed)
    label.Text = ""
    for i = 1, #text do
        label.Text = string.sub(text, 1, i)
        task.wait(speed)
    end
end

-- ── Build the Sigma / Brainrot NPC from UI frames ─────────────
local function buildBrainrotNPC(parent)
    local STONE  = Color3.fromRGB(80,  75,  70)   -- sigma stone grey
    local YELLOW = Color3.fromRGB(255, 210,  0)   -- sigma eyes
    local GOLD   = Color3.fromRGB(255, 180,  0)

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

    -- Body
    rect(  0,  -20,  90, 140, STONE)           -- torso
    rect(  0,  -80, 140,  50, STONE)           -- shoulders
    rect(  0, -115,  35,  30, STONE)           -- neck
    -- Head (wide sigma head)
    rect(  0, -175, 110,  95, STONE)           -- head
    -- Crown 👑
    rect(-38, -238,  22,  40, GOLD)            -- crown spike L
    rect(  0, -248,  22,  50, GOLD)            -- crown spike M
    rect( 38, -238,  22,  40, GOLD)            -- crown spike R
    rect(  0, -218, 110,  12, GOLD)            -- crown base
    -- Sigma eyes (wide flat stare)
    local eyeL = rect(-28, -178,  32,  18, YELLOW)
    local eyeR = rect( 28, -178,  32,  18, YELLOW)
    -- Sigma pupils (dark)
    rect(-28, -178,  14,  10, Color3.fromRGB(20,15,10))
    rect( 28, -178,  14,  10, Color3.fromRGB(20,15,10))
    -- Flat mouth (sigma)
    rect(  0, -148,  55,   8, STONE)
    rect(-20, -148,  12,  14, Color3.fromRGB(40,35,30))
    rect( 20, -148,  12,  14, Color3.fromRGB(40,35,30))
    -- Arms
    rect(-95,  -15,  50,  20, STONE)           -- left arm
    rect( 95,  -15,  50,  20, STONE)           -- right arm
    -- Hands (fists)
    rect(-122, -15,  20,  28, STONE)
    rect( 122, -15,  20,  28, STONE)
    -- 🗿 text on chest
    local chest = rect(0, -10, 60, 36, Color3.fromRGB(60,56,52))
    local chestLbl = Instance.new("TextLabel")
    chestLbl.Size              = UDim2.new(1,0,1,0)
    chestLbl.BackgroundTransparency = 1
    chestLbl.Text              = "🗿"
    chestLbl.TextScaled        = true
    chestLbl.Font              = Enum.Font.GothamBold
    chestLbl.ZIndex            = 43
    chestLbl.Parent            = chest

    -- Eye glow
    local glow = Instance.new("Frame")
    glow.Position              = UDim2.new(0.5, -75, 0.5, -192)
    glow.Size                  = UDim2.new(0, 150, 0, 44)
    glow.BackgroundColor3      = Color3.fromRGB(255, 200, 0)
    glow.BackgroundTransparency = 0.55
    glow.BorderSizePixel       = 0
    glow.ZIndex                = 41
    glow.Parent                = parent
    local gc = Instance.new("UICorner"); gc.CornerRadius = UDim.new(0.5,0); gc.Parent = glow

    return eyeL, eyeR
end

-- ── Run the cutscene ──────────────────────────────────────────
local function runCutscene()
    local sg = Instance.new("ScreenGui")
    sg.Name           = "IntroCutscene"
    sg.ResetOnSpawn   = false
    sg.IgnoreGuiInset = true
    sg.DisplayOrder   = 100
    sg.Parent         = playerGui

    -- Background (dark + slight green tint — sigma vibe)
    local bg = Instance.new("Frame")
    bg.Size             = UDim2.new(1,0,1,0)
    bg.BackgroundColor3 = Color3.fromRGB(8, 10, 6)
    bg.BorderSizePixel  = 0
    bg.ZIndex           = 40
    bg.Parent           = sg

    -- Gold fog at bottom
    local fog = Instance.new("Frame")
    fog.Size             = UDim2.new(1,0,0.3,0)
    fog.Position         = UDim2.new(0,0,0.7,0)
    fog.BackgroundColor3 = Color3.fromRGB(180, 140, 0)
    fog.BackgroundTransparency = 0.55
    fog.BorderSizePixel  = 0
    fog.ZIndex           = 41
    fog.Parent           = sg
    local fc = Instance.new("UIGradient")
    fc.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 1),
        NumberSequenceKeypoint.new(1, 0),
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
    npcContainer.Position             = UDim2.new(-0.38,0,0,0)
    npcContainer.BackgroundTransparency = 1
    npcContainer.ZIndex               = 41
    npcContainer.Parent               = sg

    local eyeL, eyeR = buildBrainrotNPC(npcContainer)

    -- Slide NPC in
    TweenService:Create(npcContainer,
        TweenInfo.new(0.7, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
        { Position = UDim2.new(-0.14,0,0,0) }):Play()

    -- Eye pulse (sigma stare)
    local eyePulse = true
    task.spawn(function()
        while eyePulse do
            TweenService:Create(eyeL, TweenInfo.new(0.5),
                { BackgroundColor3 = Color3.fromRGB(255, 255, 80) }):Play()
            TweenService:Create(eyeR, TweenInfo.new(0.5),
                { BackgroundColor3 = Color3.fromRGB(255, 255, 80) }):Play()
            task.wait(0.5)
            TweenService:Create(eyeL, TweenInfo.new(0.5),
                { BackgroundColor3 = Color3.fromRGB(220, 160, 0) }):Play()
            TweenService:Create(eyeR, TweenInfo.new(0.5),
                { BackgroundColor3 = Color3.fromRGB(220, 160, 0) }):Play()
            task.wait(0.5)
        end
    end)

    -- Dialog box
    local dialogBox = Instance.new("Frame")
    dialogBox.Size                 = UDim2.new(0.42,0,0,200)
    dialogBox.Position             = UDim2.new(0.54,0,0.5,-100)
    dialogBox.BackgroundColor3     = Color3.fromRGB(10, 12, 6)
    dialogBox.BackgroundTransparency = 0.1
    dialogBox.BorderSizePixel      = 0
    dialogBox.ZIndex               = 45
    dialogBox.Parent               = sg
    local dc = Instance.new("UICorner"); dc.CornerRadius = UDim.new(0,12); dc.Parent = dialogBox
    local ds = Instance.new("UIStroke"); ds.Color = Color3.fromRGB(255, 210, 0); ds.Thickness = 2.5; ds.Parent = dialogBox

    local nameLabel = Instance.new("TextLabel")
    nameLabel.Size                   = UDim2.new(1,-16,0,36)
    nameLabel.Position               = UDim2.new(0,8,0,8)
    nameLabel.BackgroundTransparency = 1
    nameLabel.Text                   = "🌯  BURRITO BANDITO"
    nameLabel.TextColor3             = Color3.fromRGB(255, 210, 0)
    nameLabel.TextScaled             = true
    nameLabel.Font                   = Enum.Font.GothamBold
    nameLabel.TextXAlignment         = Enum.TextXAlignment.Left
    nameLabel.ZIndex                 = 46
    nameLabel.Parent                 = dialogBox

    local divider = Instance.new("Frame")
    divider.Size             = UDim2.new(1,-16,0,2)
    divider.Position         = UDim2.new(0,8,0,46)
    divider.BackgroundColor3 = Color3.fromRGB(200, 160, 0)
    divider.BorderSizePixel  = 0
    divider.ZIndex           = 46
    divider.Parent           = dialogBox

    local dialogLabel = Instance.new("TextLabel")
    dialogLabel.Size                   = UDim2.new(1,-16,0,145)
    dialogLabel.Position               = UDim2.new(0,8,0,52)
    dialogLabel.BackgroundTransparency = 1
    dialogLabel.Text                   = ""
    dialogLabel.TextColor3             = Color3.fromRGB(220, 215, 180)
    dialogLabel.TextScaled             = true
    dialogLabel.Font                   = Enum.Font.Gotham
    dialogLabel.TextXAlignment         = Enum.TextXAlignment.Left
    dialogLabel.TextWrapped            = true
    dialogLabel.ZIndex                 = 46
    dialogLabel.Parent                 = dialogBox

    -- Audio
    local voice        = Instance.new("Sound")
    voice.SoundId      = "rbxassetid://123849057409625"
    voice.Volume       = 1
    voice.Parent       = workspace

    -- ── Sequence ──────────────────────────────────────────────
    task.wait(0.6)

    -- Wait for audio to load (max 5s) then play
    local loadWait = 0
    while not voice.IsLoaded and loadWait < 5 do
        task.wait(0.1)
        loadWait = loadWait + 0.1
    end
    voice:Play()

    typewrite(dialogLabel,
        "Collect ALL the brainrots on the map\nand bring them to me. Until we meet again.",
        0.045)

    -- Wait for audio to finish — max 12s so it never gets stuck
    local voiceStart = tick()
    while voice.IsPlaying and (tick() - voiceStart) < 12 do
        task.wait(0.1)
    end
    voice:Stop()

    task.wait(0.4)

    -- Screen shake
    for _ = 1, 7 do
        TweenService:Create(bg, TweenInfo.new(0.07),
            { Position = UDim2.new(0, math.random(-7,7), 0, math.random(-5,5)) }):Play()
        task.wait(0.07)
    end
    TweenService:Create(bg, TweenInfo.new(0.1),
        { Position = UDim2.new(0,0,0,0) }):Play()

    -- Quick flash
    local flash = Instance.new("Frame")
    flash.Size             = UDim2.new(1,0,1,0)
    flash.BackgroundColor3 = Color3.fromRGB(255, 220, 0)
    flash.BackgroundTransparency = 0
    flash.BorderSizePixel  = 0
    flash.ZIndex           = 55
    flash.Parent           = sg
    TweenService:Create(flash, TweenInfo.new(0.3),
        { BackgroundTransparency = 1 }):Play()
    task.delay(0.32, function() flash:Destroy() end)

    task.wait(1.4)

    -- Fade out
    eyePulse = false
    TweenService:Create(bg,           TweenInfo.new(0.55), { BackgroundTransparency = 1 }):Play()
    TweenService:Create(fog,          TweenInfo.new(0.55), { BackgroundTransparency = 1 }):Play()
    TweenService:Create(topBar,       TweenInfo.new(0.35), { BackgroundTransparency = 1 }):Play()
    TweenService:Create(botBar,       TweenInfo.new(0.35), { BackgroundTransparency = 1 }):Play()
    TweenService:Create(npcContainer, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.In),
        { Position = UDim2.new(-0.38,0,0,0) }):Play()
    TweenService:Create(dialogBox,    TweenInfo.new(0.35), { BackgroundTransparency = 1 }):Play()
    for _, child in ipairs(dialogBox:GetChildren()) do
        if child:IsA("TextLabel") then
            TweenService:Create(child, TweenInfo.new(0.35), { TextTransparency = 1 }):Play()
        elseif child:IsA("Frame") then
            TweenService:Create(child, TweenInfo.new(0.35), { BackgroundTransparency = 1 }):Play()
        end
    end

    task.delay(2, function() voice:Destroy() end)
    task.wait(0.6)
    sg:Destroy()

    introComplete:Fire()
    RE_CutsceneDone:FireServer()
end

-- ── Trigger on game start ─────────────────────────────────────
local GameEvents2     = ReplicatedStorage:WaitForChild("GameEvents")
local RE_GameStarted2 = GameEvents2:WaitForChild("GameStarted")

RE_GameStarted2.OnClientEvent:Connect(function()
    task.spawn(runCutscene)
end)
