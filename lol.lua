-- ==================================================
-- SCRIPT: GAME HUB (Tabbed UI) - WITH FIXED CAMERA VIEW
-- ==================================================

if game.PlaceId ~= 10449761463 then
    game:GetService("StarterGui"):SetCore("SendNotification", {
        Title = "❌ ZeOrbit",
        Text = "This script only works in The Strongest Battlegrounds!",
        Duration = 5
    })
    task.wait(1.5)
    game:Shutdown()
    return
end

local Players = game:GetService("Players")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local UIS = game:GetService("UserInputService")
local VirtualInputManager = game:GetService("VirtualInputManager")
local RunService = game:GetService("RunService")
local Camera = workspace.CurrentCamera
local StarterGui = game:GetService("StarterGui")
local VirtualUser = game:GetService("VirtualUser")
local TeleportService = game:GetService("TeleportService")

-- Variables for Orbit
local orbitConnection = nil
local isOrbiting = false
local lastOrbitTarget = nil

-- Variables for View (Menggunakan logika Fixed Camera Lock dari ZeView TSB)
local viewingTarget = nil
local isViewing = false

-- Variables for Auto Skill
local isAutoSkillEnabled = false
local autoSkillThread = nil
local keys = {Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three, Enum.KeyCode.Four}

-- Variables for Teleport Low
local isTeleportLowEnabled = false
local teleportLowPart = nil
local teleportLowWalls = {}
local targetHpPercent = 30  -- Default 30%
local returnHpPercent = 80  -- Default 80%
local isAtSafeSpot = false
local teleportLowThread = nil
local originalPosition = nil

-- Variables for Anti AFK
local isAntiAFKEnabled = false
local antiAFKThread = nil

-- Variables for Server
local isRejoining = false

-- Variables for Skin (Hand Aura & Rainbow Aura) - SEMUA NON-AKTIF AWALNYA
local MY_USER_ID = player.UserId
local TweenService = game:GetService("TweenService")
local activeColor = Color3.fromRGB(180, 0, 255)
local activeSequence = ColorSequence.new(activeColor)
local rainbowEnabled = false
local handAuraEnabled = false
local hueValue = 0
local skinMonitorConnection = nil -- Untuk monitoring skin
local rainbowHeartbeatConnection = nil -- Untuk rainbow effect
local skinInitialized = false -- Flag untuk menandai skin sudah diinisialisasi

-- Blacklist Bagian Tubuh (Agar warna kulit tetap asli)
local skinWhitelist = {
    ["Head"] = true, ["Torso"] = true, ["Left Arm"] = true, ["Right Arm"] = true,
    ["Left Leg"] = true, ["Right Leg"] = true, ["LeftHand"] = true, ["RightHand"] = true,
    ["LeftLowerArm"] = true, ["RightLowerArm"] = true, ["LeftUpperArm"] = true, ["RightUpperArm"] = true,
    ["LeftLowerLeg"] = true, ["RightLowerLeg"] = true, ["LeftUpperLeg"] = true, ["RightUpperLeg"] = true,
    ["UpperTorso"] = true, ["LowerTorso"] = true, ["HumanoidRootPart"] = true
}

-- =======================================================
-- CREATE SAFE SPOT PART (UNDERGROUND) - SANGAT BESAR
-- =======================================================
local function createSafeSpot()
    -- Hancurkan part lama jika ada
    if teleportLowPart and teleportLowPart.Parent then
        teleportLowPart:Destroy()
    end
    
    -- Hancurkan walls lama jika ada
    for _, wall in ipairs(teleportLowWalls) do
        if wall and wall.Parent then
            wall:Destroy()
        end
    end
    teleportLowWalls = {}
    
    -- Buat platform utama SANGAT BESAR
    teleportLowPart = Instance.new("Part")
    teleportLowPart.Name = "ZeOrbitSafeSpot"
    teleportLowPart.Size = Vector3.new(500, 5, 500) -- SANGAT BESAR: 500x500
    teleportLowPart.Anchored = true
    teleportLowPart.CanCollide = true
    teleportLowPart.Transparency = 0.7
    teleportLowPart.Color = Color3.fromRGB(0, 255, 0)
    teleportLowPart.Material = Enum.Material.Neon
    
    -- Position sangat dalam di bawah tanah
    teleportLowPart.Position = Vector3.new(0, -500, 0) -- Lebih dalam
    teleportLowPart.Parent = workspace
    
    -- Add decal/image besar di tengah (FIXED: removed invalid properties)
    local decal = Instance.new("Decal")
    decal.Name = "ZeOrbitLogo"
    decal.Face = Enum.NormalId.Top
    decal.Texture = "rbxassetid://88757106740516"
    decal.Parent = teleportLowPart
    
    -- Tambahkan lampu/lighting untuk area
    local pointLight = Instance.new("PointLight")
    pointLight.Brightness = 2
    pointLight.Range = 300
    pointLight.Color = Color3.fromRGB(0, 255, 0)
    pointLight.Shadows = true
    pointLight.Parent = teleportLowPart
    
    print("Safe Spot created: 500x500 platform at Y=-500 (ONLY 1 PART)")
    return teleportLowPart
end

-- Panggil fungsi untuk membuat safe spot
createSafeSpot()

-- =======================================================
-- NOTIFICATION FUNCTION (Hanya untuk script load)
-- =======================================================
local function showNotification(title, text, duration)
    pcall(function()
        StarterGui:SetCore("SendNotification", {
            Title = title, 
            Text = text, 
            Duration = duration
        })
    end)
end

-- =======================================================
-- LAUNCHER LOGO SETUP (Posisi di pojok kanan atas)
-- =======================================================
local mainGui = Instance.new("ScreenGui")
mainGui.Name = "ZeOrbitGui"
mainGui.ResetOnSpawn = false
mainGui.Parent = playerGui

-- Logo Button (Lebih kecil dan di pojok kanan atas)
local openButton = Instance.new("ImageButton")
openButton.Name = "OpenButton"
openButton.Size = UDim2.new(0, 50, 0, 50) -- Diperkecil
openButton.Position = UDim2.new(1, -60, 0, 20) -- Pojok kanan atas
openButton.Image = "rbxassetid://88757106740516"
openButton.BackgroundTransparency = 1
openButton.ImageTransparency = 0.2
openButton.ScaleType = Enum.ScaleType.Fit
openButton.Active = true
openButton.Selectable = true
openButton.Parent = mainGui

-- Buat logo menjadi lingkaran
local openButtonCorner = Instance.new("UICorner")
openButtonCorner.CornerRadius = UDim.new(1, 0)
openButtonCorner.Parent = openButton

-- Main Frame
local mainFrame = Instance.new("Frame")
mainFrame.Name = "MainFrame"
mainFrame.Size = UDim2.new(0, 550, 0, 350)
mainFrame.Position = UDim2.new(0.5, -275, 0.5, -175)
mainFrame.BackgroundColor3 = Color3.fromRGB(28, 28, 38)
mainFrame.BorderSizePixel = 0
mainFrame.Visible = false
mainFrame.Parent = mainGui

local mainCorner = Instance.new("UICorner")
mainCorner.CornerRadius = UDim.new(0, 12)
mainCorner.Parent = mainFrame

-- Title Bar (Draggable)
local titleBar = Instance.new("Frame")
titleBar.Name = "TitleBar"
titleBar.Size = UDim2.new(1, 0, 0, 35)
titleBar.BackgroundColor3 = Color3.fromRGB(38, 38, 48)
titleBar.BorderSizePixel = 0
titleBar.Parent = mainFrame

local titleCorner = Instance.new("UICorner")
titleCorner.CornerRadius = UDim.new(0, 12)
titleCorner.Parent = titleBar

local titleLabel = Instance.new("TextLabel")
titleLabel.Name = "TitleLabel"
titleLabel.Size = UDim2.new(1, -120, 1, 0)
titleLabel.Position = UDim2.new(0, 10, 0, 0)
titleLabel.BackgroundTransparency = 1
titleLabel.Text = "ZeOrbit"
titleLabel.TextColor3 = Color3.fromRGB(0, 255, 255)
titleLabel.Font = Enum.Font.SourceSansBold
titleLabel.TextSize = 18
titleLabel.TextXAlignment = Enum.TextXAlignment.Left
titleLabel.Parent = titleBar

local copyrightLabel = Instance.new("TextLabel")
copyrightLabel.Name = "CopyrightLabel"
copyrightLabel.Size = UDim2.new(0, 70, 1, 0)
copyrightLabel.Position = UDim2.new(1, -105, 0, 0)
copyrightLabel.BackgroundTransparency = 1
copyrightLabel.Text = "© vinzee"
copyrightLabel.Font = Enum.Font.SourceSans
copyrightLabel.TextSize = 14
copyrightLabel.TextColor3 = Color3.fromRGB(0, 255, 255)
copyrightLabel.TextXAlignment = Enum.TextXAlignment.Left
copyrightLabel.Parent = titleBar

local closeButton = Instance.new("TextButton")
closeButton.Name = "CloseButton"
closeButton.Size = UDim2.new(0, 30, 1, 0)
closeButton.Position = UDim2.new(1, -35, 0, 0)
closeButton.Text = "X"
closeButton.Font = Enum.Font.SourceSansBold
closeButton.TextSize = 20
closeButton.TextColor3 = Color3.fromRGB(255, 255, 255)
closeButton.BackgroundColor3 = Color3.fromRGB(180, 50, 50)
closeButton.Parent = titleBar

-- Tab Buttons (4 TAB dengan urutan yang benar: Orbit > Tools > Skin > Server)
local tabButtonsFrame = Instance.new("Frame")
tabButtonsFrame.Size = UDim2.new(1, -20, 0, 35)
tabButtonsFrame.Position = UDim2.new(0, 10, 0, 40)
tabButtonsFrame.BackgroundTransparency = 1
tabButtonsFrame.Parent = mainFrame

local tabLayout = Instance.new("UIListLayout")
tabLayout.FillDirection = Enum.FillDirection.Horizontal
tabLayout.Padding = UDim.new(0, 3) -- Padding lebih kecil untuk 4 tab
tabLayout.Parent = tabButtonsFrame

-- Orbit Tab Button (PERTAMA)
local orbitTabButton = Instance.new("TextButton")
orbitTabButton.Name = "OrbitTabButton"
orbitTabButton.Size = UDim2.new(0.25, -2, 1, 0) -- Lebar diubah untuk 4 tab
orbitTabButton.Text = "Orbit"
orbitTabButton.TextColor3 = Color3.fromRGB(255, 255, 255)
orbitTabButton.Font = Enum.Font.SourceSansBold
orbitTabButton.TextSize = 14 -- Diperkecil sedikit
orbitTabButton.BackgroundColor3 = Color3.fromRGB(50, 50, 60)
orbitTabButton.BorderSizePixel = 0
orbitTabButton.Parent = tabButtonsFrame

-- Tools Tab Button (KEDUA - Pindah ke posisi kedua)
local toolsTabButton = Instance.new("TextButton")
toolsTabButton.Name = "ToolsTabButton"
toolsTabButton.Size = UDim2.new(0.25, -2, 1, 0)
toolsTabButton.Text = "Tools"
toolsTabButton.TextColor3 = Color3.fromRGB(200, 200, 200)
toolsTabButton.Font = Enum.Font.SourceSansBold
toolsTabButton.TextSize = 14
toolsTabButton.BackgroundColor3 = Color3.fromRGB(38, 38, 48)
toolsTabButton.BorderSizePixel = 0
toolsTabButton.Parent = tabButtonsFrame

-- Skin Tab Button (KETIGA)
local skinTabButton = Instance.new("TextButton")
skinTabButton.Name = "SkinTabButton"
skinTabButton.Size = UDim2.new(0.25, -2, 1, 0)
skinTabButton.Text = "Skin"
skinTabButton.TextColor3 = Color3.fromRGB(200, 200, 200)
skinTabButton.Font = Enum.Font.SourceSansBold
skinTabButton.TextSize = 14
skinTabButton.BackgroundColor3 = Color3.fromRGB(38, 38, 48)
skinTabButton.BorderSizePixel = 0
skinTabButton.Parent = tabButtonsFrame

-- Server Tab Button (TERAKHIR/KEEMPAT - Pindah ke posisi terakhir)
local serverTabButton = Instance.new("TextButton")
serverTabButton.Name = "ServerTabButton"
serverTabButton.Size = UDim2.new(0.25, -2, 1, 0)
serverTabButton.Text = "Server"
serverTabButton.TextColor3 = Color3.fromRGB(200, 200, 200)
serverTabButton.Font = Enum.Font.SourceSansBold
serverTabButton.TextSize = 14
serverTabButton.BackgroundColor3 = Color3.fromRGB(38, 38, 48)
serverTabButton.BorderSizePixel = 0
serverTabButton.Parent = tabButtonsFrame

-- Tab Contents
local contentFrame = Instance.new("Frame")
contentFrame.Size = UDim2.new(1, -20, 1, -90)
contentFrame.Position = UDim2.new(0, 10, 0, 80)
contentFrame.BackgroundTransparency = 1
contentFrame.Parent = mainFrame

-- Orbit Tab Content (PERTAMA)
local orbitTabContent = Instance.new("Frame")
orbitTabContent.Name = "OrbitTabContent"
orbitTabContent.Size = UDim2.new(1, 0, 1, 0)
orbitTabContent.BackgroundTransparency = 1
orbitTabContent.Visible = true
orbitTabContent.Parent = contentFrame

local playerListFrame = Instance.new("ScrollingFrame")
playerListFrame.Name = "PlayerListFrame"
playerListFrame.Size = UDim2.new(1, 0, 1, -50)
playerListFrame.BackgroundColor3 = Color3.fromRGB(38, 38, 48)
playerListFrame.BorderSizePixel = 0
playerListFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
playerListFrame.ScrollBarThickness = 6
playerListFrame.Parent = orbitTabContent

local playerListLayout = Instance.new("UIListLayout")
playerListLayout.Padding = UDim.new(0, 5)
playerListLayout.SortOrder = Enum.SortOrder.LayoutOrder
playerListLayout.Parent = playerListFrame

local listCorner = Instance.new("UICorner")
listCorner.CornerRadius = UDim.new(0, 8)
listCorner.Parent = playerListFrame

-- Stop Buttons
local stopButtonsFrame = Instance.new("Frame")
stopButtonsFrame.Size = UDim2.new(1, 0, 0, 40)
stopButtonsFrame.Position = UDim2.new(0, 0, 1, -40)
stopButtonsFrame.BackgroundTransparency = 1
stopButtonsFrame.Parent = orbitTabContent

local stopOrbitButton = Instance.new("TextButton")
stopOrbitButton.Name = "StopOrbitButton"
stopOrbitButton.Size = UDim2.new(0.48, -2, 1, 0)
stopOrbitButton.Position = UDim2.new(0, 0, 0, 0)
stopOrbitButton.Text = "Stop Orbit"
stopOrbitButton.Font = Enum.Font.SourceSansBold
stopOrbitButton.TextSize = 16
stopOrbitButton.TextColor3 = Color3.fromRGB(255, 255, 255)
stopOrbitButton.BackgroundColor3 = Color3.fromRGB(180, 50, 50)
stopOrbitButton.BorderSizePixel = 0
stopOrbitButton.Parent = stopButtonsFrame

local stopViewButton = Instance.new("TextButton")
stopViewButton.Name = "StopViewButton"
stopViewButton.Size = UDim2.new(0.48, -2, 1, 0)
stopViewButton.Position = UDim2.new(0.52, 0, 0, 0)
stopViewButton.Text = "Stop View"
stopViewButton.Font = Enum.Font.SourceSansBold
stopViewButton.TextSize = 16
stopViewButton.TextColor3 = Color3.fromRGB(255, 255, 255)
stopViewButton.BackgroundColor3 = Color3.fromRGB(180, 50, 50)
stopViewButton.BorderSizePixel = 0
stopViewButton.Parent = stopButtonsFrame

-- Tools Tab Content (KEDUA)
local toolsTabContent = Instance.new("Frame")
toolsTabContent.Name = "ToolsTabContent"
toolsTabContent.Size = UDim2.new(1, 0, 1, 0)
toolsTabContent.BackgroundTransparency = 1
toolsTabContent.Visible = false
toolsTabContent.Parent = contentFrame

local toolsLayout = Instance.new("UIListLayout")
toolsLayout.Padding = UDim.new(0, 8)
toolsLayout.Parent = toolsTabContent

-- Auto Skill Button
local autoSkillButton = Instance.new("TextButton")
autoSkillButton.Name = "AutoSkillButton"
autoSkillButton.Size = UDim2.new(1, 0, 0, 40)
autoSkillButton.Text = "Auto Skill: OFF"
autoSkillButton.TextColor3 = Color3.fromRGB(255, 255, 255)
autoSkillButton.Font = Enum.Font.SourceSansBold
autoSkillButton.TextSize = 16
autoSkillButton.BackgroundColor3 = Color3.fromRGB(180, 50, 50)
autoSkillButton.BorderSizePixel = 0
autoSkillButton.Parent = toolsTabContent

-- Anti AFK Button
local antiAFKButton = Instance.new("TextButton")
antiAFKButton.Name = "AntiAFKButton"
antiAFKButton.Size = UDim2.new(1, 0, 0, 40)
antiAFKButton.Text = "Anti AFK: OFF"
antiAFKButton.TextColor3 = Color3.fromRGB(255, 255, 255)
antiAFKButton.Font = Enum.Font.SourceSansBold
antiAFKButton.TextSize = 16
antiAFKButton.BackgroundColor3 = Color3.fromRGB(180, 50, 50)
antiAFKButton.BorderSizePixel = 0
antiAFKButton.Parent = toolsTabContent

-- Teleport Low Toggle
local teleportToggleFrame = Instance.new("Frame")
teleportToggleFrame.Size = UDim2.new(1, 0, 0, 40)
teleportToggleFrame.BackgroundColor3 = Color3.fromRGB(38, 38, 48)
teleportToggleFrame.Parent = toolsTabContent

local teleportToggle = Instance.new("TextButton")
teleportToggle.Size = UDim2.new(1, 0, 1, 0)
teleportToggle.Text = "Teleport Low: OFF"
teleportToggle.Font = Enum.Font.SourceSansBold
teleportToggle.TextSize = 16
teleportToggle.TextColor3 = Color3.fromRGB(255, 255, 255)
teleportToggle.BackgroundColor3 = Color3.fromRGB(180, 50, 50)
teleportToggle.Parent = teleportToggleFrame

-- HP Settings Frame
local hpSettingsFrame = Instance.new("Frame")
hpSettingsFrame.Size = UDim2.new(1, 0, 0, 80)
hpSettingsFrame.BackgroundColor3 = Color3.fromRGB(38, 38, 48)
hpSettingsFrame.Parent = toolsTabContent

local hpSettingsTitle = Instance.new("TextLabel")
hpSettingsTitle.Size = UDim2.new(1, -10, 0, 20)
hpSettingsTitle.Position = UDim2.new(0, 5, 0, 5)
hpSettingsTitle.BackgroundTransparency = 1
hpSettingsTitle.Text = "HP Settings"
hpSettingsTitle.Font = Enum.Font.SourceSansBold
hpSettingsTitle.TextSize = 14
hpSettingsTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
hpSettingsTitle.TextXAlignment = Enum.TextXAlignment.Left
hpSettingsTitle.Parent = hpSettingsFrame

-- Compact Target HP Input
local targetHpFrame = Instance.new("Frame")
targetHpFrame.Size = UDim2.new(1, -10, 0, 25)
targetHpFrame.Position = UDim2.new(0, 5, 0, 30)
targetHpFrame.BackgroundTransparency = 1
targetHpFrame.Parent = hpSettingsFrame

local targetHpLabel = Instance.new("TextLabel")
targetHpLabel.Size = UDim2.new(0.4, 0, 1, 0)
targetHpLabel.BackgroundTransparency = 1
targetHpLabel.Text = "Teleport ≤"
targetHpLabel.Font = Enum.Font.SourceSans
targetHpLabel.TextSize = 12
targetHpLabel.TextColor3 = Color3.fromRGB(200, 200, 200)
targetHpLabel.TextXAlignment = Enum.TextXAlignment.Left
targetHpLabel.Parent = targetHpFrame

local targetHpSlider = Instance.new("TextBox")
targetHpSlider.Size = UDim2.new(0.3, 0, 1, 0)
targetHpSlider.Position = UDim2.new(0.42, 0, 0, 0)
targetHpSlider.BackgroundColor3 = Color3.fromRGB(50, 50, 60)
targetHpSlider.Text = tostring(targetHpPercent)
targetHpSlider.Font = Enum.Font.SourceSans
targetHpSlider.TextSize = 12
targetHpSlider.TextColor3 = Color3.fromRGB(255, 255, 255)
targetHpSlider.Parent = targetHpFrame

local targetHpPercentLabel = Instance.new("TextLabel")
targetHpPercentLabel.Size = UDim2.new(0.2, 0, 1, 0)
targetHpPercentLabel.Position = UDim2.new(0.75, 0, 0, 0)
targetHpPercentLabel.BackgroundTransparency = 1
targetHpPercentLabel.Text = "% HP"
targetHpPercentLabel.Font = Enum.Font.SourceSans
targetHpPercentLabel.TextSize = 12
targetHpPercentLabel.TextColor3 = Color3.fromRGB(200, 200, 200)
targetHpPercentLabel.Parent = targetHpFrame

-- Compact Return HP Input
local returnHpFrame = Instance.new("Frame")
returnHpFrame.Size = UDim2.new(1, -10, 0, 25)
returnHpFrame.Position = UDim2.new(0, 5, 0, 55)
returnHpFrame.BackgroundTransparency = 1
returnHpFrame.Parent = hpSettingsFrame

local returnHpLabel = Instance.new("TextLabel")
returnHpLabel.Size = UDim2.new(0.4, 0, 1, 0)
returnHpLabel.BackgroundTransparency = 1
returnHpLabel.Text = "Return ≥"
returnHpLabel.Font = Enum.Font.SourceSans
returnHpLabel.TextSize = 12
returnHpLabel.TextColor3 = Color3.fromRGB(200, 200, 200)
returnHpLabel.TextXAlignment = Enum.TextXAlignment.Left
returnHpLabel.Parent = returnHpFrame

local returnHpSlider = Instance.new("TextBox")
returnHpSlider.Size = UDim2.new(0.3, 0, 1, 0)
returnHpSlider.Position = UDim2.new(0.42, 0, 0, 0)
returnHpSlider.BackgroundColor3 = Color3.fromRGB(50, 50, 60)
returnHpSlider.Text = tostring(returnHpPercent)
returnHpSlider.Font = Enum.Font.SourceSans
returnHpSlider.TextSize = 12
returnHpSlider.TextColor3 = Color3.fromRGB(255, 255, 255)
returnHpSlider.Parent = returnHpFrame

local returnHpPercentLabel = Instance.new("TextLabel")
returnHpPercentLabel.Size = UDim2.new(0.2, 0, 1, 0)
returnHpPercentLabel.Position = UDim2.new(0.75, 0, 0, 0)
returnHpPercentLabel.BackgroundTransparency = 1
returnHpPercentLabel.Text = "% HP"
returnHpPercentLabel.Font = Enum.Font.SourceSans
returnHpPercentLabel.TextSize = 12
returnHpPercentLabel.TextColor3 = Color3.fromRGB(200, 200, 200)
returnHpPercentLabel.Parent = returnHpFrame

-- Status Display
local statusFrame = Instance.new("Frame")
statusFrame.Size = UDim2.new(1, 0, 0, 40)
statusFrame.BackgroundColor3 = Color3.fromRGB(38, 38, 48)
statusFrame.Parent = toolsTabContent

local statusLabel = Instance.new("TextLabel")
statusLabel.Size = UDim2.new(1, -10, 1, -10)
statusLabel.Position = UDim2.new(0, 5, 0, 5)
statusLabel.BackgroundTransparency = 1
statusLabel.Text = "Status: Ready"
statusLabel.Font = Enum.Font.SourceSans
statusLabel.TextSize = 12
statusLabel.TextColor3 = Color3.fromRGB(200, 200, 200)
statusLabel.TextWrapped = true
statusLabel.Parent = statusFrame

-- Skin Tab Content (KETIGA)
local skinTabContent = Instance.new("Frame")
skinTabContent.Name = "SkinTabContent"
skinTabContent.Size = UDim2.new(1, 0, 1, 0)
skinTabContent.BackgroundTransparency = 1
skinTabContent.Visible = false
skinTabContent.Parent = contentFrame

local skinLayout = Instance.new("UIListLayout")
skinLayout.Padding = UDim.new(0, 8)
skinLayout.Parent = skinTabContent

-- Hand Aura Button
local handAuraButton = Instance.new("TextButton")
handAuraButton.Name = "HandAuraButton"
handAuraButton.Size = UDim2.new(1, 0, 0, 40)
handAuraButton.Text = "Hand Aura: OFF"
handAuraButton.TextColor3 = Color3.fromRGB(255, 255, 255)
handAuraButton.Font = Enum.Font.SourceSansBold
handAuraButton.TextSize = 16
handAuraButton.BackgroundColor3 = Color3.fromRGB(180, 50, 50)
handAuraButton.BorderSizePixel = 0
handAuraButton.Parent = skinTabContent

-- Rainbow Aura Button
local rainbowAuraButton = Instance.new("TextButton")
rainbowAuraButton.Name = "RainbowAuraButton"
rainbowAuraButton.Size = UDim2.new(1, 0, 0, 40)
rainbowAuraButton.Text = "Rainbow Aura: OFF"
rainbowAuraButton.TextColor3 = Color3.fromRGB(255, 255, 255)
rainbowAuraButton.Font = Enum.Font.SourceSansBold
rainbowAuraButton.TextSize = 16
rainbowAuraButton.BackgroundColor3 = Color3.fromRGB(180, 50, 50)
rainbowAuraButton.BorderSizePixel = 0
rainbowAuraButton.Parent = skinTabContent

-- Random Color Button
local randomColorButton = Instance.new("TextButton")
randomColorButton.Name = "RandomColorButton"
randomColorButton.Size = UDim2.new(1, 0, 0, 40)
randomColorButton.Text = "Random Color"
randomColorButton.TextColor3 = Color3.fromRGB(255, 255, 255)
randomColorButton.Font = Enum.Font.SourceSansBold
randomColorButton.TextSize = 16
randomColorButton.BackgroundColor3 = Color3.fromRGB(50, 50, 180)
randomColorButton.BorderSizePixel = 0
randomColorButton.Parent = skinTabContent

-- Skin Status
local skinStatusLabel = Instance.new("TextLabel")
skinStatusLabel.Size = UDim2.new(1, 0, 0, 30)
skinStatusLabel.BackgroundTransparency = 1
skinStatusLabel.Text = "Skin Modifier Ready (Disabled - Turn ON manually)"
skinStatusLabel.Font = Enum.Font.SourceSans
skinStatusLabel.TextSize = 12
skinStatusLabel.TextColor3 = Color3.fromRGB(200, 200, 200)
skinStatusLabel.TextWrapped = true
skinStatusLabel.Parent = skinTabContent

-- Server Tab Content (TERAKHIR/KEEMPAT)
local serverTabContent = Instance.new("Frame")
serverTabContent.Name = "ServerTabContent"
serverTabContent.Size = UDim2.new(1, 0, 1, 0)
serverTabContent.BackgroundTransparency = 1
serverTabContent.Visible = false
serverTabContent.Parent = contentFrame

local serverLayout = Instance.new("UIListLayout")
serverLayout.Padding = UDim.new(0, 15)
serverLayout.Parent = serverTabContent

-- Server Info Frame
local serverInfoFrame = Instance.new("Frame")
serverInfoFrame.Size = UDim2.new(1, 0, 0, 100)
serverInfoFrame.BackgroundColor3 = Color3.fromRGB(38, 38, 48)
serverInfoFrame.Parent = serverTabContent

local serverInfoCorner = Instance.new("UICorner")
serverInfoCorner.CornerRadius = UDim.new(0, 8)
serverInfoCorner.Parent = serverInfoFrame

local serverInfoTitle = Instance.new("TextLabel")
serverInfoTitle.Size = UDim2.new(1, -10, 0, 25)
serverInfoTitle.Position = UDim2.new(0, 5, 0, 5)
serverInfoTitle.BackgroundTransparency = 1
serverInfoTitle.Text = "Server Information"
serverInfoTitle.Font = Enum.Font.SourceSansBold
serverInfoTitle.TextSize = 16
serverInfoTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
serverInfoTitle.TextXAlignment = Enum.TextXAlignment.Left
serverInfoTitle.Parent = serverInfoFrame

local serverIdLabel = Instance.new("TextLabel")
serverIdLabel.Size = UDim2.new(1, -10, 0, 20)
serverIdLabel.Position = UDim2.new(0, 5, 0, 35)
serverIdLabel.BackgroundTransparency = 1
serverIdLabel.Text = "Server ID: " .. tostring(game.JobId)
serverIdLabel.Font = Enum.Font.SourceSans
serverIdLabel.TextSize = 14
serverIdLabel.TextColor3 = Color3.fromRGB(200, 200, 255)
serverIdLabel.TextXAlignment = Enum.TextXAlignment.Left
serverIdLabel.Parent = serverInfoFrame

local playerCountLabel = Instance.new("TextLabel")
playerCountLabel.Size = UDim2.new(1, -10, 0, 20)
playerCountLabel.Position = UDim2.new(0, 5, 0, 60)
playerCountLabel.BackgroundTransparency = 1
playerCountLabel.Text = "Players: " .. tostring(#Players:GetPlayers()) .. "/20"
playerCountLabel.Font = Enum.Font.SourceSans
playerCountLabel.TextSize = 14
playerCountLabel.TextColor3 = Color3.fromRGB(200, 255, 200)
playerCountLabel.TextXAlignment = Enum.TextXAlignment.Left
playerCountLabel.Parent = serverInfoFrame

-- Server Control Buttons
local serverControlFrame = Instance.new("Frame")
serverControlFrame.Size = UDim2.new(1, 0, 0, 150)
serverControlFrame.BackgroundTransparency = 1
serverControlFrame.Parent = serverTabContent

local serverControlLayout = Instance.new("UIListLayout")
serverControlLayout.Padding = UDim.new(0, 10)
serverControlLayout.Parent = serverControlFrame

-- Hop Server Button
local hopServerButton = Instance.new("TextButton")
hopServerButton.Name = "HopServerButton"
hopServerButton.Size = UDim2.new(1, 0, 0, 50)
hopServerButton.Text = "Hop Server"
hopServerButton.Font = Enum.Font.SourceSansBold
hopServerButton.TextSize = 18
hopServerButton.TextColor3 = Color3.fromRGB(255, 255, 255)
hopServerButton.BackgroundColor3 = Color3.fromRGB(50, 150, 255)
hopServerButton.BorderSizePixel = 0
hopServerButton.Parent = serverControlFrame

-- Rejoin Server Button
local rejoinServerButton = Instance.new("TextButton")
rejoinServerButton.Name = "RejoinServerButton"
rejoinServerButton.Size = UDim2.new(1, 0, 0, 50)
rejoinServerButton.Text = "Rejoin Server"
rejoinServerButton.Font = Enum.Font.SourceSansBold
rejoinServerButton.TextSize = 18
rejoinServerButton.TextColor3 = Color3.fromRGB(255, 255, 255)
rejoinServerButton.BackgroundColor3 = Color3.fromRGB(255, 150, 50)
rejoinServerButton.BorderSizePixel = 0
rejoinServerButton.Parent = serverControlFrame

-- Server Status Label
local serverStatusLabel = Instance.new("TextLabel")
serverStatusLabel.Size = UDim2.new(1, 0, 0, 30)
serverStatusLabel.BackgroundTransparency = 1
serverStatusLabel.Text = "Ready to execute server actions"
serverStatusLabel.Font = Enum.Font.SourceSans
serverStatusLabel.TextSize = 14
serverStatusLabel.TextColor3 = Color3.fromRGB(200, 200, 200)
serverStatusLabel.TextWrapped = true
serverStatusLabel.Parent = serverTabContent

-- Add corners to frames
local function addCorner(frame)
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 8)
    corner.Parent = frame
    return corner
end

addCorner(autoSkillButton)
addCorner(antiAFKButton)
addCorner(teleportToggleFrame)
addCorner(hpSettingsFrame)
addCorner(statusFrame)
addCorner(stopOrbitButton)
addCorner(stopViewButton)
addCorner(targetHpSlider)
addCorner(returnHpSlider)
addCorner(handAuraButton)
addCorner(rainbowAuraButton)
addCorner(randomColorButton)
addCorner(hopServerButton)
addCorner(rejoinServerButton)

-- =======================================================
-- SKIN FUNCTIONS (Hand Aura & Rainbow Aura)
-- SEMUA FUNGSI SKIN TIDAK AKTIF SAMPAI DI-AKTIFKAN MANUAL
-- =======================================================

-- Deteksi Warna Biru
local function isColorBlue(col)
    return col.B > col.R and col.B > col.G
end

-- Fungsi Cek Kepemilikan
local function isMyObject(v)
    -- 1. Cek apakah ada di dalam karakter kita
    if v:IsDescendantOf(player.Character) then return true end
    
    -- 2. Cek apakah nama ancestor adalah nama kita atau ID kita
    local ancestor = v.Parent
    while ancestor and ancestor ~= game do
        if ancestor.Name == player.Name or ancestor.Name == tostring(MY_USER_ID) then
            return true
        end
        ancestor = ancestor.Parent
    end
    
    return false
end

-- Core Color Changer (Hanya aktif saat fitur skin diaktifkan)
local function applyTargetColor(v)
    if not v or not v.Parent then return end
    if not handAuraEnabled and not rainbowEnabled then return end -- Hanya aktif jika fitur diaktifkan
    
    -- VALIDASI ID: Hanya eksekusi jika milik kita
    if not isMyObject(v) then return end
    
    -- JANGAN ubah warna jika ini adalah bagian tubuh (Kulit)
    if v:IsA("BasePart") and skinWhitelist[v.Name] then return end
    
    if v:IsA("ParticleEmitter") or v:IsA("Trail") or v:IsA("Beam") then
        local success, kp = pcall(function() return v.Color.Keypoints end)
        if success and (isColorBlue(kp[1].Value) or v.Name == "PurpleTrail") then
            v.Color = activeSequence
        end
    elseif v:IsA("Light") or (v:IsA("BasePart") and not skinWhitelist[v.Name]) or v:IsA("MeshPart") then
        if isColorBlue(v.Color) then
            v.Color = activeColor
        end
    elseif v:IsA("Texture") or v:IsA("Decal") then
        if isColorBlue(v.Color3) then
            v.Color3 = activeColor
        end
    end
end

-- Trail Tangan (Tanpa Kepala)
local function addTrailToPart(part)
    if not part or part.Name == "Head" or part:FindFirstChild("PurpleTrail") then return end
    if not part:IsDescendantOf(player.Character) then return end -- Hanya untuk badan kita
    
    local att0 = Instance.new("Attachment", part)
    att0.Name = "TrailAtt0"
    att0.Position = Vector3.new(0, 0.5, 0)
    local att1 = Instance.new("Attachment", part)
    att1.Name = "TrailAtt1"
    att1.Position = Vector3.new(0, -0.5, 0)
    
    local trail = Instance.new("Trail", part)
    trail.Name = "PurpleTrail"
    trail.Attachment0 = att0
    trail.Attachment1 = att1
    trail.Color = activeSequence
    trail.Lifetime = 0.4
    trail.LightEmission = 1
    trail.Transparency = NumberSequence.new(0.2, 1)
    trail.WidthScale = NumberSequence.new(0.4)
end

-- Hapus Trail dari Part
local function removeTrailFromPart(part)
    if not part then return end
    
    -- Hapus trail
    local trail = part:FindFirstChild("PurpleTrail")
    if trail then
        trail:Destroy()
    end
    
    -- Hapus attachments
    local att0 = part:FindFirstChild("TrailAtt0")
    local att1 = part:FindFirstChild("TrailAtt1")
    if att0 then att0:Destroy() end
    if att1 then att1:Destroy() end
end

-- Inisialisasi sistem skin (hanya dipanggil saat pertama kali mengaktifkan fitur)
local function initializeSkinSystem()
    if skinInitialized then return end
    
    skinInitialized = true
    
    -- Mulai monitoring untuk objek baru
    if not skinMonitorConnection then
        skinMonitorConnection = workspace.DescendantAdded:Connect(function(obj)
            if handAuraEnabled and obj:IsA("BasePart") and (obj.Name:find("Hand") or obj.Name:find("Arm")) and obj:IsDescendantOf(player.Character) then
                addTrailToPart(obj)
            end
            applyTargetColor(obj)
        end)
    end
    
    -- Terapkan warna ke objek yang sudah ada
    if player.Character then
        for _, v in ipairs(player.Character:GetDescendants()) do
            applyTargetColor(v)
        end
    end
    
    -- Mulai rainbow heartbeat jika rainbow enabled
    if rainbowEnabled and not rainbowHeartbeatConnection then
        rainbowHeartbeatConnection = RunService.Heartbeat:Connect(function(dt)
            if rainbowEnabled then
                hueValue = (hueValue + (dt * 1.0)) % 1
                activeColor = Color3.fromHSV(hueValue, 0.8, 1)
                activeSequence = ColorSequence.new(activeColor)
                
                -- Update Karakter
                if player.Character then
                    for _, v in ipairs(player.Character:GetDescendants()) do
                        if not skinWhitelist[v.Name] then
                            if v:IsA("ParticleEmitter") or v:IsA("Trail") or v:IsA("Beam") then
                                v.Color = activeSequence
                            elseif v:IsA("Light") or v:IsA("BasePart") then
                                v.Color = activeColor
                            end
                        end
                    end
                end
            end
        end)
    end
    
    print("Skin System Initialized")
end

-- Cleanup sistem skin (dipanggil saat semua fitur skin dimatikan)
local function cleanupSkinSystem()
    if not skinInitialized then return end
    
    -- Hentikan monitoring
    if skinMonitorConnection then
        skinMonitorConnection:Disconnect()
        skinMonitorConnection = nil
    end
    
    -- Hentikan rainbow heartbeat
    if rainbowHeartbeatConnection then
        rainbowHeartbeatConnection:Disconnect()
        rainbowHeartbeatConnection = nil
    end
    
    -- Reset flag
    skinInitialized = false
    
    print("Skin System Cleaned Up")
end

-- Tambah/Hapus Hand Aura
local function toggleHandAura()
    handAuraEnabled = not handAuraEnabled
    
    if handAuraEnabled then
        -- Inisialisasi sistem skin jika belum
        initializeSkinSystem()
        
        handAuraButton.Text = "Hand Aura: ON"
        handAuraButton.BackgroundColor3 = Color3.fromRGB(50, 180, 50)
        skinStatusLabel.Text = "Hand Aura Activated"
        
        -- Tambah trail ke tangan
        if player.Character then
            for _, part in ipairs(player.Character:GetChildren()) do
                if part:IsA("BasePart") and (part.Name:find("Hand") or part.Name:find("Arm")) then
                    addTrailToPart(part)
                end
            end
        end
    else
        handAuraButton.Text = "Hand Aura: OFF"
        handAuraButton.BackgroundColor3 = Color3.fromRGB(180, 50, 50)
        skinStatusLabel.Text = "Hand Aura Deactivated"
        
        -- Hapus trail dari tangan
        if player.Character then
            for _, part in ipairs(player.Character:GetChildren()) do
                if part:IsA("BasePart") then
                    removeTrailFromPart(part)
                end
            end
        end
        
        -- Jika semua fitur skin dimatikan, cleanup sistem
        if not rainbowEnabled then
            cleanupSkinSystem()
            skinStatusLabel.Text = "Skin Modifier Disabled"
        end
    end
end

-- Toggle Rainbow Aura
local function toggleRainbowAura()
    rainbowEnabled = not rainbowEnabled
    
    if rainbowEnabled then
        -- Inisialisasi sistem skin jika belum
        initializeSkinSystem()
        
        rainbowAuraButton.Text = "Rainbow Aura: ON"
        rainbowAuraButton.BackgroundColor3 = Color3.fromRGB(50, 180, 50)
        skinStatusLabel.Text = "Rainbow Aura Activated"
        
        -- Mulai rainbow heartbeat jika belum ada
        if not rainbowHeartbeatConnection then
            rainbowHeartbeatConnection = RunService.Heartbeat:Connect(function(dt)
                if rainbowEnabled then
                    hueValue = (hueValue + (dt * 1.0)) % 1
                    activeColor = Color3.fromHSV(hueValue, 0.8, 1)
                    activeSequence = ColorSequence.new(activeColor)
                    
                    -- Update Karakter
                    if player.Character then
                        for _, v in ipairs(player.Character:GetDescendants()) do
                            if not skinWhitelist[v.Name] then
                                if v:IsA("ParticleEmitter") or v:IsA("Trail") or v:IsA("Beam") then
                                    v.Color = activeSequence
                                elseif v:IsA("Light") or v:IsA("BasePart") then
                                    v.Color = activeColor
                                end
                            end
                        end
                    end
                end
            end)
        end
    else
        rainbowAuraButton.Text = "Rainbow Aura: OFF"
        rainbowAuraButton.BackgroundColor3 = Color3.fromRGB(180, 50, 50)
        skinStatusLabel.Text = "Rainbow Aura Deactivated"
        
        -- Hentikan rainbow heartbeat
        if rainbowHeartbeatConnection then
            rainbowHeartbeatConnection:Disconnect()
            rainbowHeartbeatConnection = nil
        end
        
        -- Jika semua fitur skin dimatikan, cleanup sistem
        if not handAuraEnabled then
            cleanupSkinSystem()
            skinStatusLabel.Text = "Skin Modifier Disabled"
        end
    end
end

-- Set Random Color
local function setRandomColor()
    -- Inisialisasi sistem skin jika belum dan fitur skin aktif
    if (handAuraEnabled or rainbowEnabled) and not skinInitialized then
        initializeSkinSystem()
    end
    
    local hue = math.random()
    activeColor = Color3.fromHSV(hue, 0.8, 1)
    activeSequence = ColorSequence.new(activeColor)
    skinStatusLabel.Text = "Random Color Applied"
    
    -- Update warna pada objek yang sudah ada (jika fitur skin aktif)
    if handAuraEnabled or rainbowEnabled then
        if player.Character then
            for _, v in ipairs(player.Character:GetDescendants()) do
                if not skinWhitelist[v.Name] then
                    if v:IsA("ParticleEmitter") or v:IsA("Trail") or v:IsA("Beam") then
                        v.Color = activeSequence
                    elseif v:IsA("Light") or v:IsA("BasePart") then
                        v.Color = activeColor
                    end
                end
            end
        end
    else
        skinStatusLabel.Text = "Random Color Saved (Turn ON Hand/Rainbow Aura to apply)"
    end
end

-- =======================================================
-- LOGIC FUNCTIONS (ORBIT, TOOLS, SERVER)
-- =======================================================

-- Rainbow color effect untuk UI
local function createRainbowLoop(uiElement)
    task.spawn(function()
        local hue = 0
        while uiElement.Parent do
            uiElement.TextColor3 = Color3.fromHSV(hue, 1, 1)
            hue = hue + 0.01
            if hue >= 1 then
                hue = 0
            end
            task.wait(0.05)
        end
    end)
end

createRainbowLoop(titleLabel)
createRainbowLoop(copyrightLabel)

-- Orbit function
local function startOrbit(targetPlayer)
    if orbitConnection then
        orbitConnection:Disconnect()
        orbitConnection = nil
    end

    local localCharacter = player.Character
    local targetCharacter = targetPlayer.Character
    if not (localCharacter and targetCharacter) then return end

    local localRoot = localCharacter:FindFirstChild("HumanoidRootPart")
    local targetRoot = targetCharacter:FindFirstChild("HumanoidRootPart")
    if not (localRoot and targetRoot) then return end

    local orbitSpeed = 100
    local orbitRadius = 4.6
    local angle = 0

    isOrbiting = true
    lastOrbitTarget = targetPlayer
    
    orbitConnection = RunService.Heartbeat:Connect(function(delta)
        localCharacter = player.Character
        targetCharacter = targetPlayer.Character
        
        if not (localCharacter and targetCharacter and targetCharacter.Parent) then
            if orbitConnection then
                orbitConnection:Disconnect()
                orbitConnection = nil
                isOrbiting = false
            end
            return
        end

        localRoot = localCharacter:FindFirstChild("HumanoidRootPart")
        targetRoot = targetCharacter:FindFirstChild("HumanoidRootPart")
        if not (localRoot and targetRoot) then return end

        angle = angle + (delta * orbitSpeed)
        local offset = Vector3.new(math.cos(angle) * orbitRadius, 0, math.sin(angle) * orbitRadius)
        local pos = targetRoot.Position + offset
        localRoot.CFrame = CFrame.lookAt(pos, targetRoot.Position)
    end)
end

-- View function (Menggunakan LOGIKA FIXED CAMERA LOCK dari ZeView TSB)
local function startView(targetPlayer)
    if targetPlayer ~= player and targetPlayer.Character then
        viewingTarget = targetPlayer
        isViewing = true
        Camera.CameraType = Enum.CameraType.Scriptable
    end
end

local function stopOrbit()
    if orbitConnection then
        orbitConnection:Disconnect()
        orbitConnection = nil
    end
    isOrbiting = false
    lastOrbitTarget = nil
end

-- Stop View function (Menggunakan LOGIKA dari ZeView TSB)
local function stopView()
    viewingTarget = nil
    isViewing = false
    Camera.CameraType = Enum.CameraType.Custom
    if player.Character then
        local humanoid = player.Character:FindFirstChildWhichIsA("Humanoid")
        if humanoid then
            Camera.CameraSubject = humanoid
        end
    end
end

-- Auto Skill function
local function startAutoSkill()
    isAutoSkillEnabled = true
    autoSkillButton.Text = "Auto Skill: ON"
    autoSkillButton.BackgroundColor3 = Color3.fromRGB(50, 180, 50)
    
    autoSkillThread = task.spawn(function()
        while isAutoSkillEnabled do
            local key = keys[math.random(1, #keys)]
            VirtualInputManager:SendKeyEvent(true, key, false, game)
            task.wait(0.05)
            VirtualInputManager:SendKeyEvent(false, key, false, game)
            task.wait(0.05)
        end
    end)
end

local function stopAutoSkill()
    isAutoSkillEnabled = false
    autoSkillButton.Text = "Auto Skill: OFF"
    autoSkillButton.BackgroundColor3 = Color3.fromRGB(180, 50, 50)
    if autoSkillThread then
        task.cancel(autoSkillThread)
        autoSkillThread = nil
    end
end

-- Anti AFK function
local function startAntiAFK()
    isAntiAFKEnabled = true
    antiAFKButton.Text = "Anti AFK: ON"
    antiAFKButton.BackgroundColor3 = Color3.fromRGB(50, 180, 50)
    
    antiAFKThread = task.spawn(function()
        while isAntiAFKEnabled do
            VirtualUser:Button2Down(Vector2.new(0,0), workspace.CurrentCamera.CFrame)
            task.wait(1)
            VirtualUser:Button2Up(Vector2.new(0,0), workspace.CurrentCamera.CFrame)
            task.wait(29)
        end
    end)
end

local function stopAntiAFK()
    isAntiAFKEnabled = false
    antiAFKButton.Text = "Anti AFK: OFF"
    antiAFKButton.BackgroundColor3 = Color3.fromRGB(180, 50, 50)
    if antiAFKThread then
        task.cancel(antiAFKThread)
        antiAFKThread = nil
    end
end

-- Teleport Low function
local function getPlayerHealth()
    local character = player.Character
    if character then
        local humanoid = character:FindFirstChild("Humanoid")
        if humanoid then
            return humanoid.Health, humanoid.MaxHealth
        end
    end
    return 0, 100
end

local function teleportToSafeSpot()
    local character = player.Character
    if character and teleportLowPart then
        local humanoidRootPart = character:FindFirstChild("HumanoidRootPart")
        if humanoidRootPart then
            -- Save original position
            originalPosition = humanoidRootPart.CFrame
            
            -- Teleport ke posisi acak di area besar (agar tidak semua di tengah)
            local randomX = math.random(-200, 200)
            local randomZ = math.random(-200, 200)
            local targetPosition = teleportLowPart.Position + Vector3.new(randomX, 3, randomZ)
            
            humanoidRootPart.CFrame = CFrame.new(targetPosition)
            isAtSafeSpot = true
            
            statusLabel.Text = string.format("Status: Safe Spot (Position: X=%d, Z=%d)", randomX, randomZ)
            statusLabel.TextColor3 = Color3.fromRGB(100, 255, 100)
            return true
        end
    end
    return false
end

local function teleportToOriginalPosition()
    if originalPosition and player.Character then
        local humanoidRootPart = player.Character:FindFirstChild("HumanoidRootPart")
        if humanoidRootPart then
            humanoidRootPart.CFrame = originalPosition
            isAtSafeSpot = false
            statusLabel.Text = "Status: Back to Battle"
            statusLabel.TextColor3 = Color3.fromRGB(255, 100, 100)
            return true
        end
    end
    return false
end

local function startTeleportLow()
    isTeleportLowEnabled = true
    teleportToggle.Text = "Teleport Low: ON"
    teleportToggle.BackgroundColor3 = Color3.fromRGB(50, 180, 50)
    statusLabel.Text = "Status: Monitoring HP"
    statusLabel.TextColor3 = Color3.fromRGB(100, 255, 100)
    
    -- Tampilkan safe spot lebih jelas
    if teleportLowPart then
        teleportLowPart.Transparency = 0.3
    end
    
    teleportLowThread = task.spawn(function()
        while isTeleportLowEnabled do
            local currentHealth, maxHealth = getPlayerHealth()
            local healthPercent = maxHealth > 0 and (currentHealth / maxHealth) * 100 or 0
            
            if not isAtSafeSpot then
                -- Check if we need to teleport to safe spot
                if healthPercent <= targetHpPercent and currentHealth > 0 then
                    if teleportToSafeSpot() then
                        -- Wait at safe spot until HP recovers
                        while isTeleportLowEnabled and isAtSafeSpot do
                            local newHealth, newMaxHealth = getPlayerHealth()
                            local newHealthPercent = newMaxHealth > 0 and (newHealth / newMaxHealth) * 100 or 0
                            
                            if newHealthPercent >= returnHpPercent then
                                teleportToOriginalPosition()
                                break
                            end
                            
                            statusLabel.Text = string.format("Status: Healing (%.1f%%) - Safe Area: 500x500", newHealthPercent)
                            task.wait(0.5)
                        end
                    end
                else
                    statusLabel.Text = string.format("Status: HP %.1f%% (Safe Area: 500x500 ready)", healthPercent)
                end
            else
                -- Already at safe spot, check HP
                local newHealth, newMaxHealth = getPlayerHealth()
                local newHealthPercent = newMaxHealth > 0 and (newHealth / newMaxHealth) * 100 or 0
                
                if newHealthPercent >= returnHpPercent then
                    teleportToOriginalPosition()
                else
                    statusLabel.Text = string.format("Status: Healing (%.1f%%) in 500x500 Safe Area", newHealthPercent)
                end
            end
            
            task.wait(0.5)
        end
        
        -- If disabled while at safe spot, return to original position
        if isAtSafeSpot then
            teleportToOriginalPosition()
        end
        
        -- Sembunyikan safe spot
        if teleportLowPart then
            teleportLowPart.Transparency = 0.7
        end
    end)
end

local function stopTeleportLow()
    isTeleportLowEnabled = false
    teleportToggle.Text = "Teleport Low: OFF"
    teleportToggle.BackgroundColor3 = Color3.fromRGB(180, 50, 50)
    statusLabel.Text = "Status: Ready"
    statusLabel.TextColor3 = Color3.fromRGB(200, 200, 200)
    
    if teleportLowThread then
        task.cancel(teleportLowThread)
        teleportLowThread = nil
    end
end

-- Server Functions
local function hopToRandomServer()
    if isRejoining then return end
    
    isRejoining = true
    serverStatusLabel.Text = "Finding new server..."
    serverStatusLabel.TextColor3 = Color3.fromRGB(255, 255, 100)
    
    -- Save current place ID
    local placeId = game.PlaceId
    
    -- Get servers (in a real implementation, you would use HttpService)
    task.spawn(function()
        task.wait(1) -- Simulate server search
        
        -- Try to teleport to the same place (server hop)
        TeleportService:Teleport(placeId)
        
        -- If teleport fails, show error
        task.wait(3)
        if isRejoining then
            serverStatusLabel.Text = "Failed to hop server"
            serverStatusLabel.TextColor3 = Color3.fromRGB(255, 100, 100)
            isRejoining = false
        end
    end)
end

local function rejoinServer()
    if isRejoining then return end
    
    isRejoining = true
    serverStatusLabel.Text = "Rejoining current server..."
    serverStatusLabel.TextColor3 = Color3.fromRGB(255, 255, 100)
    
    -- Get current server ID
    local jobId = game.JobId
    local placeId = game.PlaceId
    
    -- Try to rejoin the same server
    if jobId and #jobId > 0 then
        task.spawn(function()
            task.wait(1) -- Small delay
            
            TeleportService:TeleportToPlaceInstance(placeId, jobId)
            
            -- If rejoin fails
            task.wait(3)
            if isRejoining then
                serverStatusLabel.Text = "Failed to rejoin server"
                serverStatusLabel.TextColor3 = Color3.fromRGB(255, 100, 100)
                isRejoining = false
            end
        end)
    else
        -- If no jobId, just teleport to the place
        TeleportService:Teleport(placeId)
    end
end

local function updateServerInfo()
    -- Update player count
    playerCountLabel.Text = "Players: " .. tostring(#Players:GetPlayers()) .. "/20"
    
    -- Update server status
    if isRejoining then
        serverStatusLabel.TextColor3 = Color3.fromRGB(255, 255, 100)
    else
        serverStatusLabel.Text = "Ready to execute server actions"
        serverStatusLabel.TextColor3 = Color3.fromRGB(200, 200, 200)
    end
end

-- Update player list with Orbit and View buttons
local function updatePlayerList()
    for _, child in ipairs(playerListFrame:GetChildren()) do
        if child:IsA("Frame") then
            child:Destroy()
        end
    end

    local playersInGame = Players:GetPlayers()
    local playerCount = 0
    
    for _, p in ipairs(playersInGame) do
        if p ~= player then
            local playerButtonFrame = Instance.new("Frame")
            playerButtonFrame.Size = UDim2.new(1, -10, 0, 45)
            playerButtonFrame.Position = UDim2.new(0, 5, 0, playerCount * 50)
            playerButtonFrame.BackgroundTransparency = 1
            playerButtonFrame.Parent = playerListFrame

            -- Player Background for Name
            local playerNameBg = Instance.new("Frame")
            playerNameBg.Size = UDim2.new(0.5, -5, 1, 0)
            playerNameBg.BackgroundColor3 = Color3.fromRGB(50, 50, 60)
            playerNameBg.Parent = playerButtonFrame
            
            local playerNameCorner = Instance.new("UICorner")
            playerNameCorner.CornerRadius = UDim.new(0, 6)
            playerNameCorner.Parent = playerNameBg

            -- Player Name
            local playerNameLabel = Instance.new("TextLabel")
            playerNameLabel.Size = UDim2.new(1, -10, 1, 0)
            playerNameLabel.Position = UDim2.new(0, 5, 0, 0)
            playerNameLabel.BackgroundTransparency = 1
            playerNameLabel.Text = p.Name
            playerNameLabel.Font = Enum.Font.SourceSansSemibold
            playerNameLabel.TextSize = 16
            playerNameLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
            playerNameLabel.TextXAlignment = Enum.TextXAlignment.Left
            playerNameLabel.TextScaled = true
            playerNameLabel.Parent = playerNameBg
            
            -- Buttons Container
            local buttonsContainer = Instance.new("Frame")
            buttonsContainer.Size = UDim2.new(0.5, -5, 1, 0)
            buttonsContainer.Position = UDim2.new(0.5, 5, 0, 0)
            buttonsContainer.BackgroundTransparency = 1
            buttonsContainer.Parent = playerButtonFrame
            
            local buttonsLayout = Instance.new("UIListLayout")
            buttonsLayout.FillDirection = Enum.FillDirection.Horizontal
            buttonsLayout.Padding = UDim.new(0, 5)
            buttonsLayout.Parent = buttonsContainer
            
            -- Orbit Button
            local orbitButton = Instance.new("TextButton")
            orbitButton.Size = UDim2.new(0.48, -2, 1, 0)
            orbitButton.BackgroundColor3 = Color3.fromRGB(50, 50, 60)
            orbitButton.Text = "Orbit"
            orbitButton.Font = Enum.Font.SourceSansSemibold
            orbitButton.TextSize = 14
            orbitButton.TextColor3 = Color3.fromRGB(200, 200, 200)
            orbitButton.Parent = buttonsContainer

            local orbitButtonCorner = Instance.new("UICorner")
            orbitButtonCorner.CornerRadius = UDim.new(0, 6)
            orbitButtonCorner.Parent = orbitButton

            orbitButton.MouseButton1Click:Connect(function()
                startOrbit(p)
                lastOrbitTarget = p
            end)
            
            -- View Button (Menggunakan logika Fixed Camera Lock)
            local viewButton = Instance.new("TextButton")
            viewButton.Size = UDim2.new(0.48, -2, 1, 0)
            viewButton.BackgroundColor3 = Color3.fromRGB(50, 50, 60)
            viewButton.Text = "View"
            viewButton.Font = Enum.Font.SourceSansSemibold
            viewButton.TextSize = 14
            viewButton.TextColor3 = Color3.fromRGB(200, 200, 200)
            viewButton.Parent = buttonsContainer

            local viewButtonCorner = Instance.new("UICorner")
            viewButtonCorner.CornerRadius = UDim.new(0, 6)
            viewButtonCorner.Parent = viewButton

            viewButton.MouseButton1Click:Connect(function()
                startView(p)
            end)
            
            playerCount = playerCount + 1
        end
    end
    
    playerListFrame.CanvasSize = UDim2.new(0, 0, 0, playerCount * 50)
end

-- Auto update player list every 5 seconds
local function startAutoUpdates()
    while true do
        updatePlayerList()
        updateServerInfo()
        task.wait(5)
    end
end

-- LOGIKA KAMERA FIXED CAMERA LOCK (dari ZeView TSB) - DIPERBAIKI
RunService.RenderStepped:Connect(function()
    if viewingTarget and viewingTarget.Character then
        local part = viewingTarget.Character:FindFirstChild("HumanoidRootPart") or viewingTarget.Character:FindFirstChild("UpperTorso")
        if part and part.Position then -- PERBAIKAN: Cek apakah part dan Position ada
            local offset = Vector3.new(0, 3, -8)
            Camera.CFrame = CFrame.new(part.Position + offset, part.Position)
        end
    end
end)

-- Initial updates
updatePlayerList()
updateServerInfo()
task.spawn(startAutoUpdates)

-- =======================================================
-- UI EVENT HANDLERS
-- =======================================================

-- Tab switching dengan urutan yang benar: Orbit > Tools > Skin > Server
local function switchTab(tabName)
    orbitTabContent.Visible = (tabName == "Orbit")
    toolsTabContent.Visible = (tabName == "Tools")
    skinTabContent.Visible = (tabName == "Skin")
    serverTabContent.Visible = (tabName == "Server")
    
    orbitTabButton.BackgroundColor3 = (tabName == "Orbit") and Color3.fromRGB(50, 50, 60) or Color3.fromRGB(38, 38, 48)
    orbitTabButton.TextColor3 = (tabName == "Orbit") and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(200, 200, 200)
    
    toolsTabButton.BackgroundColor3 = (tabName == "Tools") and Color3.fromRGB(50, 50, 60) or Color3.fromRGB(38, 38, 48)
    toolsTabButton.TextColor3 = (tabName == "Tools") and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(200, 200, 200)
    
    skinTabButton.BackgroundColor3 = (tabName == "Skin") and Color3.fromRGB(50, 50, 60) or Color3.fromRGB(38, 38, 48)
    skinTabButton.TextColor3 = (tabName == "Skin") and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(200, 200, 200)
    
    serverTabButton.BackgroundColor3 = (tabName == "Server") and Color3.fromRGB(50, 50, 60) or Color3.fromRGB(38, 38, 48)
    serverTabButton.TextColor3 = (tabName == "Server") and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(200, 200, 200)
end

-- Button click events
openButton.MouseButton1Click:Connect(function()
    mainFrame.Visible = not mainFrame.Visible
    updatePlayerList() -- Refresh player list when opening
    updateServerInfo() -- Refresh server info
end)

closeButton.MouseButton1Click:Connect(function()
    mainFrame.Visible = false
end)

orbitTabButton.MouseButton1Click:Connect(function()
    switchTab("Orbit")
end)

toolsTabButton.MouseButton1Click:Connect(function()
    switchTab("Tools")
end)

skinTabButton.MouseButton1Click:Connect(function()
    switchTab("Skin")
end)

serverTabButton.MouseButton1Click:Connect(function()
    switchTab("Server")
end)

autoSkillButton.MouseButton1Click:Connect(function()
    if isAutoSkillEnabled then
        stopAutoSkill()
    else
        startAutoSkill()
    end
end)

antiAFKButton.MouseButton1Click:Connect(function()
    if isAntiAFKEnabled then
        stopAntiAFK()
    else
        startAntiAFK()
    end
end)

stopOrbitButton.MouseButton1Click:Connect(stopOrbit)
stopViewButton.MouseButton1Click:Connect(stopView)

teleportToggle.MouseButton1Click:Connect(function()
    if isTeleportLowEnabled then
        stopTeleportLow()
    else
        startTeleportLow()
    end
end)

-- Skin Tab Buttons
handAuraButton.MouseButton1Click:Connect(toggleHandAura)
rainbowAuraButton.MouseButton1Click:Connect(toggleRainbowAura)
randomColorButton.MouseButton1Click:Connect(setRandomColor)

-- Server Tab Buttons
hopServerButton.MouseButton1Click:Connect(hopToRandomServer)
rejoinServerButton.MouseButton1Click:Connect(rejoinServer)

-- HP settings input (Tanpa notifikasi)
targetHpSlider.FocusLost:Connect(function(enterPressed)
    if enterPressed then
        local value = tonumber(targetHpSlider.Text)
        if value and value >= 0 and value <= 100 then
            targetHpPercent = value
        else
            targetHpSlider.Text = tostring(targetHpPercent)
        end
    end
end)

returnHpSlider.FocusLost:Connect(function(enterPressed)
    if enterPressed then
        local value = tonumber(returnHpSlider.Text)
        if value and value >= 0 and value <= 100 then
            returnHpPercent = value
        else
            returnHpSlider.Text = tostring(returnHpPercent)
        end
    end
end)

-- Draggable Main GUI
local isDraggingFrame = false
local dragStartPositionFrame = Vector2.new(0, 0)
local frameStartPosition = Vector2.new(0, 0)

titleBar.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        isDraggingFrame = true
        dragStartPositionFrame = input.Position
        frameStartPosition = mainFrame.Position.Position
    end
end)

titleBar.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        isDraggingFrame = false
    end
end)

UIS.InputChanged:Connect(function(input)
    if isDraggingFrame and input.UserInputType == Enum.UserInputType.MouseMovement then
        local delta = input.Position - dragStartPositionFrame
        mainFrame.Position = UDim2.new(0, frameStartPosition.X + delta.X, 0, frameStartPosition.Y + delta.Y)
    end
end)

-- Auto hide/show safe spot when teleport low is toggled (Tanpa notifikasi)
teleportToggle.MouseButton1Click:Connect(function()
    if teleportLowPart then
        if isTeleportLowEnabled then
            teleportLowPart.Transparency = 0.3
        else
            teleportLowPart.Transparency = 0.7
        end
    end
end)

-- Notification when script loads (Hanya satu notifikasi)
task.wait(1)
showNotification("✅ ZeOrbit Loaded", "All features activated!\nClick the logo to open menu.", 5)

print("ZeOrbit Script Loaded Successfully!")
