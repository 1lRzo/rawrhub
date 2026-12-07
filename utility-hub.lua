--[[ Hub de Utilidades - corpsenotreal ]]
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local player = Players.LocalPlayer
local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")

-- UI simples
local gui = Instance.new("ScreenGui")
gui.Name = "UtilityHub"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local frame = Instance.new("Frame")
frame.Size = UDim2.fromOffset(260, 180)
frame.Position = UDim2.fromOffset(20, 20)
frame.BackgroundColor3 = Color3.fromRGB(25, 25, 35)
frame.Active = true
frame.Draggable = true
frame.Parent = gui

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, 0, 0, 30)
title.BackgroundTransparency = 1
title.Text = "Hub de Utilidades"
title.TextColor3 = Color3.fromRGB(255, 255, 255)
title.Font = Enum.Font.GothamBold
title.TextSize = 16
title.Parent = frame

local speedEnabled, jumpEnabled = false, false

local function makeButton(text, yPos, callback)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, -20, 0, 34)
    btn.Position = UDim2.fromOffset(10, yPos)
    btn.BackgroundColor3 = Color3.fromRGB(60, 60, 90)
    btn.Text = text
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.Font = Enum.Font.Gotham
    btn.TextSize = 14
    btn.Parent = frame
    btn.MouseButton1Click:Connect(callback)
    return btn
end

makeButton("Velocidade: OFF", 40, function(btn)
    speedEnabled = not speedEnabled
    if humanoid then humanoid.WalkSpeed = speedEnabled and 60 or 16 end
    btn.Text = "Velocidade: " .. (speedEnabled and "ON" or "OFF")
end)

makeButton("Pulo Alto: OFF", 84, function(btn)
    jumpEnabled = not jumpEnabled
    if humanoid then humanoid.UseJumpPower = true; humanoid.JumpPower = jumpEnabled and 120 or 50 end
    btn.Text = "Pulo Alto: " .. (jumpEnabled and "ON" or "OFF")
end)

makeButton("Renascer", 128, function()
    player:LoadCharacter()
end)

print("Hub de Utilidades carregado!")
