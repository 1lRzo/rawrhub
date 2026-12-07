-- TIMEBOMB DUELS | APEX HUB v4.1 (Bulletproof Edition)
-- Compativel com Delta, Arceus X, Fluxus, Codex, Vega X, Hydrogen, Wave, Solara, Xeno

local StarterGui = game:GetService("StarterGui")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local PathfindingService = game:GetService("PathfindingService")
local CoreGui = game:GetService("CoreGui")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local function Notify(title, text)
    pcall(function()
        StarterGui:SetCore("SendNotification", {
            Title = title,
            Text = text,
            Duration = 4
        })
    end)
end

local okMain, errMain = xpcall(function()
    if not game:IsLoaded() then
        pcall(function() game.Loaded:Wait() end)
    end

    while not Players.LocalPlayer do
        task.wait()
    end
    local LocalPlayer = Players.LocalPlayer

    local env = (type(getgenv) == "function" and getgenv()) or _G

    -- Se ja estiver aberto, descarrega o anterior e reinicia limpo
    if type(env.TBD_Unload) == "function" then
        pcall(env.TBD_Unload)
    end

    env.TBD_Config = {
        AutoPlay = false,
        AutoFlick = false,
        TeamCheck = true,
        ProxyHitbox = false,
        ShowHitbox = true,
        HitboxSize = 6.5,
        ESP = false,
        SpeedBoost = false,
        SpeedValue = 22,
        Running = true
    }

    local Connections = {}

    -- Fontes seguras (evita crash caso a fonte Gotham tenha sido removida no cliente)
    local function SafeFont(primary, fallback)
        local ok, font = pcall(function()
            return Enum.Font[primary]
        end)
        if ok and font then
            return font
        end
        return Enum.Font[fallback] or Enum.Font.SourceSansBold
    end

    local FontBold = SafeFont("MontserratBold", "SourceSansBold")
    local FontBlack = SafeFont("MontserratBlack", "SourceSansBold")
    local FontReg = SafeFont("Montserrat", "SourceSans")

    -- Parenteamento seguro da GUI (tenta gethui -> protect_gui -> CoreGui -> PlayerGui)
    local function SafeParentGui(gui)
        local placed = false
        if type(gethui) == "function" then
            local ok, hui = pcall(gethui)
            if ok and typeof(hui) == "Instance" then
                local ok2 = pcall(function() gui.Parent = hui end)
                if ok2 and gui.Parent then placed = true end
            end
        end
        if not placed and type(syn) == "table" and type(syn.protect_gui) == "function" then
            pcall(function()
                syn.protect_gui(gui)
                gui.Parent = CoreGui
            end)
            if gui.Parent then placed = true end
        end
        if not placed then
            pcall(function() gui.Parent = CoreGui end)
            if gui.Parent then placed = true end
        end
        if not placed then
            local pg = LocalPlayer:WaitForChild("PlayerGui", 5)
            if pg then
                gui.Parent = pg
            end
        end
    end

    -- ==================== DETECCAO DE BOMBA E TIME ==================== --

    local bombKeywords = {"bomb", "tnt", "fuse", "dynamite", "c4", "potato"}

    local function NameHasBomb(str)
        if type(str) ~= "string" then return false end
        local lower = string.lower(str)
        for _, kw in ipairs(bombKeywords) do
            if string.find(lower, kw, 1, true) then
                return true
            end
        end
        return false
    end

    local function IsBombHolder(player, character)
        if not character then return false end

        -- 1. Atributos no Character ou Player
        for k, v in pairs(character:GetAttributes()) do
            if v == true and (NameHasBomb(k) or string.find(string.lower(k), "hold") or string.find(string.lower(k), "tag")) then
                return true
            end
        end
        if player then
            for k, v in pairs(player:GetAttributes()) do
                if v == true and (NameHasBomb(k) or string.find(string.lower(k), "hold") or string.find(string.lower(k), "tag")) then
                    return true
                end
            end
        end

        -- 2. Tags do CollectionService
        for _, tag in ipairs(CollectionService:GetTags(character)) do
            if NameHasBomb(tag) or string.find(string.lower(tag), "hold") then
                return true
            end
        end

        -- 3. Filhos diretos (Tool, Modelos, Sons, BoolValues)
        for _, item in ipairs(character:GetChildren()) do
            if item.Name ~= "TBD_ProxyBody" and item.Name ~= "TBD_Highlight" then
                if item:IsA("Tool") then
                    return true
                elseif NameHasBomb(item.Name) then
                    return true
                elseif item:IsA("BoolValue") and item.Value == true and NameHasBomb(item.Name) then
                    return true
                elseif item:IsA("Highlight") then
                    return true
                end
            end
        end

        -- 4. Sons de tic-tac / pavio tocando dentro do personagem
        for _, desc in ipairs(character:GetDescendants()) do
            if desc:IsA("Sound") and desc.IsPlaying then
                local ln = string.lower(desc.Name)
                if string.find(ln, "tick") or string.find(ln, "fuse") or string.find(ln, "beep") or string.find(ln, "bomb") then
                    return true
                end
            end
        end

        -- 5. Ponteiro global em Workspace ou ReplicatedStorage
        for _, container in ipairs({Workspace, ReplicatedStorage}) do
            for _, obj in ipairs(container:GetChildren()) do
                if obj:IsA("ObjectValue") and (obj.Value == character or obj.Value == player) then
                    if NameHasBomb(obj.Name) or string.find(string.lower(obj.Name), "holder") or string.find(string.lower(obj.Name), "carrier") then
                        return true
                    end
                end
            end
        end

        return false
    end

    local function IsTeammate(player)
        if player == LocalPlayer then return true end
        if not env.TBD_Config.TeamCheck then return false end

        if LocalPlayer.Team and player.Team and not LocalPlayer.Neutral and not player.Neutral then
            local multiTeams = false
            for _, p in ipairs(Players:GetPlayers()) do
                if p.Team and p.Team ~= LocalPlayer.Team then
                    multiTeams = true
                    break
                end
            end
            if multiTeams then
                return player.Team == LocalPlayer.Team
            end
        end

        local myAttr = LocalPlayer:GetAttribute("Team") or (LocalPlayer.Character and LocalPlayer.Character:GetAttribute("Team"))
        local theirAttr = player:GetAttribute("Team") or (player.Character and player.Character:GetAttribute("Team"))
        if myAttr and theirAttr then
            return myAttr == theirAttr
        end

        return false
    end

    -- ==================== RAYCAST ANTI-BURACO / PAREDE ==================== --

    local function GetMapRaycastParams()
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        local ignoreList = {}
        for _, p in ipairs(Players:GetPlayers()) do
            if p.Character then
                table.insert(ignoreList, p.Character)
            end
        end
        params.FilterDescendantsInstances = ignoreList
        return params
    end

    local function HasGroundAt(pos, maxDepth)
        local params = GetMapRaycastParams()
        local result = Workspace:Raycast(pos + Vector3.new(0, 2.5, 0), Vector3.new(0, -(maxDepth or 16), 0), params)
        return result ~= nil
    end

    local function HasWallAhead(pos, dir, dist)
        local params = GetMapRaycastParams()
        local result = Workspace:Raycast(pos, dir * dist, params)
        return result ~= nil
    end

    -- ==================== ARRASTE TOUCH E MOUSE ==================== --

    local function MakeDraggable(guiObject, dragHandle, onTapCallback)
        local dragging = false
        local activeInput = nil
        local dragStart = nil
        local startPos = nil
        local movedDist = 0

        local bConn = dragHandle.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                dragging = true
                activeInput = input
                dragStart = input.Position
                startPos = guiObject.Position
                movedDist = 0

                local eConn
                eConn = input.Changed:Connect(function()
                    if input.UserInputState == Enum.UserInputState.End or input.UserInputState == Enum.UserInputState.Cancel then
                        dragging = false
                        activeInput = nil
                        if eConn then eConn:Disconnect() end
                        if onTapCallback and movedDist < 12 then
                            onTapCallback()
                        end
                    end
                end)
            end
        end)

        local uConn = UserInputService.InputChanged:Connect(function(input)
            if not dragging then return end
            if input == activeInput or (activeInput and activeInput.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseMovement) then
                local delta = input.Position - dragStart
                if delta.Magnitude > movedDist then
                    movedDist = delta.Magnitude
                end
                guiObject.Position = UDim2.new(
                    startPos.X.Scale, startPos.X.Offset + delta.X,
                    startPos.Y.Scale, startPos.Y.Offset + delta.Y
                )
            end
        end)

        table.insert(Connections, bConn)
        table.insert(Connections, uConn)
    end

    -- ==================== INTERFACE GRAFICA ==================== --

    local ScreenGui = Instance.new("ScreenGui")
    ScreenGui.Name = "TBD_ApexHub_V4"
    ScreenGui.ResetOnSpawn = false
    ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    SafeParentGui(ScreenGui)

    -- Botao Flutuante (TextButton garante funcionamento no Touch de celular)
    local FloatBtn = Instance.new("TextButton")
    FloatBtn.Name = "FloatToggle"
    FloatBtn.Parent = ScreenGui
    FloatBtn.BackgroundColor3 = Color3.fromRGB(16, 18, 28)
    FloatBtn.Position = UDim2.new(0.04, 0, 0.2, 0)
    FloatBtn.Size = UDim2.new(0, 50, 0, 50)
    FloatBtn.AutoButtonColor = false
    FloatBtn.Active = true
    FloatBtn.Font = FontBlack
    FloatBtn.Text = "TBD"
    FloatBtn.TextColor3 = Color3.fromRGB(0, 245, 195)
    FloatBtn.TextSize = 13

    local FloatCorner = Instance.new("UICorner")
    FloatCorner.CornerRadius = UDim.new(1, 0)
    FloatCorner.Parent = FloatBtn

    local FloatStroke = Instance.new("UIStroke")
    FloatStroke.Color = Color3.fromRGB(0, 245, 195)
    FloatStroke.Thickness = 2
    FloatStroke.Parent = FloatBtn

    -- Janela Principal
    local MainFrame = Instance.new("Frame")
    MainFrame.Name = "MainFrame"
    MainFrame.Parent = ScreenGui
    MainFrame.BackgroundColor3 = Color3.fromRGB(12, 14, 22)
    MainFrame.Position = UDim2.new(0.5, -170, 0.5, -165)
    MainFrame.Size = UDim2.new(0, 340, 0, 330)
    MainFrame.Active = true
    MainFrame.ClipsDescendants = true

    local MainCorner = Instance.new("UICorner")
    MainCorner.CornerRadius = UDim.new(0, 14)
    MainCorner.Parent = MainFrame

    local MainStroke = Instance.new("UIStroke")
    MainStroke.Color = Color3.fromRGB(45, 52, 78)
    MainStroke.Thickness = 1.5
    MainStroke.Parent = MainFrame

    local BgGrad = Instance.new("UIGradient")
    BgGrad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(20, 24, 38)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(10, 11, 18))
    })
    BgGrad.Rotation = 135
    BgGrad.Parent = MainFrame

    -- Cabecalho
    local Header = Instance.new("Frame")
    Header.Parent = MainFrame
    Header.BackgroundColor3 = Color3.fromRGB(18, 21, 33)
    Header.Size = UDim2.new(1, 0, 0, 44)
    Header.Active = true

    local HeaderLine = Instance.new("Frame")
    HeaderLine.Parent = Header
    HeaderLine.BackgroundColor3 = Color3.fromRGB(0, 245, 195)
    HeaderLine.BorderSizePixel = 0
    HeaderLine.Position = UDim2.new(0, 0, 1, -1)
    HeaderLine.Size = UDim2.new(1, 0, 0, 1)
    HeaderLine.BackgroundTransparency = 0.5

    local Title = Instance.new("TextLabel")
    Title.Parent = Header
    Title.BackgroundTransparency = 1
    Title.Position = UDim2.new(0, 14, 0, 0)
    Title.Size = UDim2.new(0.42, 0, 1, 0)
    Title.Font = FontBlack
    Title.Text = "APEX v4.1"
    Title.TextColor3 = Color3.fromRGB(255, 255, 255)
    Title.TextSize = 14
    Title.TextXAlignment = Enum.TextXAlignment.Left

    local StatusPill = Instance.new("TextLabel")
    StatusPill.Parent = Header
    StatusPill.BackgroundColor3 = Color3.fromRGB(28, 32, 48)
    StatusPill.Position = UDim2.new(0.45, 0, 0.5, -11)
    StatusPill.Size = UDim2.new(0, 122, 0, 22)
    StatusPill.Font = FontBold
    StatusPill.Text = "IA: INATIVA"
    StatusPill.TextColor3 = Color3.fromRGB(160, 170, 190)
    StatusPill.TextSize = 10

    local PillCorner = Instance.new("UICorner")
    PillCorner.CornerRadius = UDim.new(1, 0)
    PillCorner.Parent = StatusPill

    local MinBtn = Instance.new("TextButton")
    MinBtn.Parent = Header
    MinBtn.BackgroundTransparency = 1
    MinBtn.Position = UDim2.new(1, -38, 0, 0)
    MinBtn.Size = UDim2.new(0, 38, 1, 0)
    MinBtn.Font = FontBold
    MinBtn.Text = "-"
    MinBtn.TextColor3 = Color3.fromRGB(180, 190, 210)
    MinBtn.TextSize = 18

    -- Abas
    local TabBar = Instance.new("Frame")
    TabBar.Parent = MainFrame
    TabBar.BackgroundTransparency = 1
    TabBar.Position = UDim2.new(0, 12, 0, 50)
    TabBar.Size = UDim2.new(1, -24, 0, 30)

    local TabLayout = Instance.new("UIListLayout")
    TabLayout.Parent = TabBar
    TabLayout.FillDirection = Enum.FillDirection.Horizontal
    TabLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    TabLayout.Padding = UDim.new(0, 8)

    local PagesFolder = Instance.new("Frame")
    PagesFolder.Parent = MainFrame
    PagesFolder.BackgroundTransparency = 1
    PagesFolder.Position = UDim2.new(0, 12, 0, 88)
    PagesFolder.Size = UDim2.new(1, -24, 1, -98)

    local function CreatePage()
        local sf = Instance.new("ScrollingFrame")
        sf.Parent = PagesFolder
        sf.BackgroundTransparency = 1
        sf.Size = UDim2.new(1, 0, 1, 0)
        sf.CanvasSize = UDim2.new(0, 0, 0, 260)
        sf.ScrollBarThickness = 3
        sf.ScrollBarImageColor3 = Color3.fromRGB(0, 245, 195)
        sf.Visible = false

        local list = Instance.new("UIListLayout")
        list.Parent = sf
        list.HorizontalAlignment = Enum.HorizontalAlignment.Center
        list.SortOrder = Enum.SortOrder.LayoutOrder
        list.Padding = UDim.new(0, 7)

        list:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
            sf.CanvasSize = UDim2.new(0, 0, 0, list.AbsoluteContentSize.Y + 14)
        end)
        return sf
    end

    local PageCombat = CreatePage()
    local PageVisual = CreatePage()
    PageCombat.Visible = true

    local TabButtons = {}
    local function CreateTab(text, targetPage, isActive)
        local btn = Instance.new("TextButton")
        btn.Parent = TabBar
        btn.Size = UDim2.new(0.48, 0, 1, 0)
        btn.BackgroundColor3 = isActive and Color3.fromRGB(0, 180, 145) or Color3.fromRGB(22, 26, 40)
        btn.Font = FontBold
        btn.Text = text
        btn.TextColor3 = isActive and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(160, 170, 190)
        btn.TextSize = 11

        local c = Instance.new("UICorner")
        c.CornerRadius = UDim.new(0, 8)
        c.Parent = btn

        table.insert(TabButtons, {Button = btn, Page = targetPage})

        btn.MouseButton1Click:Connect(function()
            for _, item in ipairs(TabButtons) do
                local active = (item.Button == btn)
                item.Page.Visible = active
                pcall(function()
                    TweenService:Create(item.Button, TweenInfo.new(0.18), {
                        BackgroundColor3 = active and Color3.fromRGB(0, 180, 145) or Color3.fromRGB(22, 26, 40),
                        TextColor3 = active and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(160, 170, 190)
                    }):Play()
                end)
            end
        end)
    end

    CreateTab("IA & Combate", PageCombat, true)
    CreateTab("Hitbox & ESP", PageVisual, false)

    local function AddSwitch(parentPage, labelText, subText, defaultVal, callback)
        local card = Instance.new("Frame")
        card.Parent = parentPage
        card.BackgroundColor3 = Color3.fromRGB(20, 23, 35)
        card.Size = UDim2.new(1, -4, 0, 46)

        local cc = Instance.new("UICorner")
        cc.CornerRadius = UDim.new(0, 10)
        cc.Parent = card

        local cs = Instance.new("UIStroke")
        cs.Color = defaultVal and Color3.fromRGB(0, 180, 145) or Color3.fromRGB(36, 42, 62)
        cs.Thickness = 1
        cs.Parent = card

        local lbl = Instance.new("TextLabel")
        lbl.Parent = card
        lbl.BackgroundTransparency = 1
        lbl.Position = UDim2.new(0, 10, 0, 5)
        lbl.Size = UDim2.new(0.72, 0, 0, 18)
        lbl.Font = FontBold
        lbl.Text = labelText
        lbl.TextColor3 = Color3.fromRGB(235, 240, 250)
        lbl.TextSize = 12
        lbl.TextXAlignment = Enum.TextXAlignment.Left

        local sub = Instance.new("TextLabel")
        sub.Parent = card
        sub.BackgroundTransparency = 1
        sub.Position = UDim2.new(0, 10, 0, 23)
        sub.Size = UDim2.new(0.72, 0, 0, 16)
        sub.Font = FontReg
        sub.Text = subText
        sub.TextColor3 = Color3.fromRGB(130, 140, 165)
        sub.TextSize = 10
        sub.TextXAlignment = Enum.TextXAlignment.Left

        local track = Instance.new("TextButton")
        track.Parent = card
        track.Text = ""
        track.AutoButtonColor = false
        track.Position = UDim2.new(1, -54, 0.5, -12)
        track.Size = UDim2.new(0, 44, 0, 24)
        track.BackgroundColor3 = defaultVal and Color3.fromRGB(0, 210, 165) or Color3.fromRGB(45, 50, 70)

        local tc = Instance.new("UICorner")
        tc.CornerRadius = UDim.new(1, 0)
        tc.Parent = track

        local knob = Instance.new("Frame")
        knob.Parent = track
        knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
        knob.Size = UDim2.new(0, 18, 0, 18)
        knob.Position = defaultVal and UDim2.new(1, -21, 0.5, -9) or UDim2.new(0, 3, 0.5, -9)

        local kc = Instance.new("UICorner")
        kc.CornerRadius = UDim.new(1, 0)
        kc.Parent = knob

        local state = defaultVal
        track.MouseButton1Click:Connect(function()
            state = not state
            pcall(function()
                TweenService:Create(track, TweenInfo.new(0.16), {
                    BackgroundColor3 = state and Color3.fromRGB(0, 210, 165) or Color3.fromRGB(45, 50, 70)
                }):Play()
                TweenService:Create(knob, TweenInfo.new(0.16), {
                    Position = state and UDim2.new(1, -21, 0.5, -9) or UDim2.new(0, 3, 0.5, -9)
                }):Play()
            end)
            cs.Color = state and Color3.fromRGB(0, 180, 145) or Color3.fromRGB(36, 42, 62)
            callback(state)
        end)
    end

    local function AddStepper(parentPage, labelText, minVal, maxVal, step, defaultVal, callback)
        local card = Instance.new("Frame")
        card.Parent = parentPage
        card.BackgroundColor3 = Color3.fromRGB(20, 23, 35)
        card.Size = UDim2.new(1, -4, 0, 40)

        local cc = Instance.new("UICorner")
        cc.CornerRadius = UDim.new(0, 10)
        cc.Parent = card

        local cs = Instance.new("UIStroke")
        cs.Color = Color3.fromRGB(36, 42, 62)
        cs.Thickness = 1
        cs.Parent = card

        local lbl = Instance.new("TextLabel")
        lbl.Parent = card
        lbl.BackgroundTransparency = 1
        lbl.Position = UDim2.new(0, 10, 0, 0)
        lbl.Size = UDim2.new(0.5, 0, 1, 0)
        lbl.Font = FontBold
        lbl.Text = labelText
        lbl.TextColor3 = Color3.fromRGB(220, 225, 240)
        lbl.TextSize = 11
        lbl.TextXAlignment = Enum.TextXAlignment.Left

        local valLbl = Instance.new("TextLabel")
        valLbl.Parent = card
        valLbl.BackgroundTransparency = 1
        valLbl.Position = UDim2.new(1, -80, 0, 0)
        valLbl.Size = UDim2.new(0, 38, 1, 0)
        valLbl.Font = FontBlack
        valLbl.Text = tostring(defaultVal)
        valLbl.TextColor3 = Color3.fromRGB(0, 245, 195)
        valLbl.TextSize = 12

        local function makeStepBtn(txt, pos)
            local b = Instance.new("TextButton")
            b.Parent = card
            b.BackgroundColor3 = Color3.fromRGB(32, 37, 56)
            b.Position = pos
            b.Size = UDim2.new(0, 28, 0, 26)
            b.Font = FontBold
            b.Text = txt
            b.TextColor3 = Color3.fromRGB(255, 255, 255)
            b.TextSize = 14
            local bc = Instance.new("UICorner")
            bc.CornerRadius = UDim.new(0, 6)
            bc.Parent = b
            return b
        end

        local minusBtn = makeStepBtn("-", UDim2.new(1, -112, 0.5, -13))
        local plusBtn = makeStepBtn("+", UDim2.new(1, -38, 0.5, -13))

        local current = defaultVal
        minusBtn.MouseButton1Click:Connect(function()
            current = math.max(minVal, math.floor((current - step) * 10 + 0.5) / 10)
            valLbl.Text = tostring(current)
            callback(current)
        end)
        plusBtn.MouseButton1Click:Connect(function()
            current = math.min(maxVal, math.floor((current + step) * 10 + 0.5) / 10)
            valLbl.Text = tostring(current)
            callback(current)
        end)
    end

    -- ==================== OPCOES DO HUB ==================== --

    AddSwitch(PageCombat, "Auto-Play Inteligente", "Desvia de buracos, paredes e decide fuga", false, function(v)
        env.TBD_Config.AutoPlay = v
        if not v then
            StatusPill.Text = "IA: INATIVA"
            StatusPill.TextColor3 = Color3.fromRGB(160, 170, 190)
        end
    end)

    AddSwitch(PageCombat, "Auto-Flick (Curto Alcance)", "Gira rapido no alvo ao chegar perto", false, function(v)
        env.TBD_Config.AutoFlick = v
    end)

    AddSwitch(PageCombat, "Ignorar Equipe (Team Check)", "Nao persegue aliados em modo time", true, function(v)
        env.TBD_Config.TeamCheck = v
    end)

    AddSwitch(PageCombat, "Speed Boost", "Aumenta velocidade de movimento", false, function(v)
        env.TBD_Config.SpeedBoost = v
        if not v then
            local c = LocalPlayer.Character
            local h = c and c:FindFirstChildOfClass("Humanoid")
            if h then h.WalkSpeed = 16 end
        end
    end)

    AddStepper(PageCombat, "Velocidade (WalkSpeed)", 16, 35, 1, 22, function(v)
        env.TBD_Config.SpeedValue = v
    end)

    AddSwitch(PageVisual, "Novo Corpo (Proxy Hitbox)", "Cria corpo auxiliar soldado nos inimigos", false, function(v)
        env.TBD_Config.ProxyHitbox = v
    end)

    AddSwitch(PageVisual, "Mostrar Caixa da Hitbox", "Exibe contorno ForceField do novo corpo", true, function(v)
        env.TBD_Config.ShowHitbox = v
    end)

    AddStepper(PageVisual, "Tamanho do Novo Corpo", 3, 18, 0.5, 6.5, function(v)
        env.TBD_Config.HitboxSize = v
    end)

    AddSwitch(PageVisual, "ESP Avancado (Highlight)", "Vermelho: Bomba | Ciano: Alvo | Verde: Time", false, function(v)
        env.TBD_Config.ESP = v
    end)

    local UnloadBtn = Instance.new("TextButton")
    UnloadBtn.Parent = PageVisual
    UnloadBtn.BackgroundColor3 = Color3.fromRGB(55, 22, 28)
    UnloadBtn.Size = UDim2.new(1, -4, 0, 36)
    UnloadBtn.Font = FontBold
    UnloadBtn.Text = "[X] Descarregar Hub (Unload)"
    UnloadBtn.TextColor3 = Color3.fromRGB(255, 110, 110)
    UnloadBtn.TextSize = 12
    local Uc = Instance.new("UICorner")
    Uc.CornerRadius = UDim.new(0, 10)
    Uc.Parent = UnloadBtn

    -- Minimizar / Arrastar
    local isOpen = true
    local function ToggleMenu()
        isOpen = not isOpen
        MainFrame.Visible = isOpen
        local cor = isOpen and Color3.fromRGB(0, 245, 195) or Color3.fromRGB(255, 90, 95)
        FloatStroke.Color = cor
        FloatBtn.TextColor3 = cor
    end

    MakeDraggable(FloatBtn, FloatBtn, ToggleMenu)
    MakeDraggable(MainFrame, Header, nil)
    MinBtn.MouseButton1Click:Connect(ToggleMenu)

    local function CleanupAll()
        if env.TBD_Config then
            env.TBD_Config.Running = false
        end
        for _, conn in ipairs(Connections) do
            pcall(function()
                if conn and conn.Disconnect then conn:Disconnect() end
            end)
        end
        for _, p in ipairs(Players:GetPlayers()) do
            if p.Character then
                local proxy = p.Character:FindFirstChild("TBD_ProxyBody")
                if proxy then proxy:Destroy() end
                local esp = p.Character:FindFirstChild("TBD_Highlight")
                if esp then esp:Destroy() end
            end
        end
        local c = LocalPlayer.Character
        if c then
            local h = c:FindFirstChildOfClass("Humanoid")
            if h then h.WalkSpeed = 16 end
        end
        pcall(function() ScreenGui:Destroy() end)
        env.TBD_Unload = nil
    end

    env.TBD_Unload = CleanupAll
    UnloadBtn.MouseButton1Click:Connect(CleanupAll)

    -- ==================== NAVEGACAO INTELIGENTE ==================== --

    local lastPathTime = 0
    local cachedWaypoints = nil
    local currentWaypointIdx = 2
    local lastFlickTime = 0

    local function SmartHumanMove(hum, hrp, targetPos, isEmergencyFlee, holderDist)
        local myPos = hrp.Position
        local flatDir = Vector3.new(targetPos.X - myPos.X, 0, targetPos.Z - myPos.Z)
        if flatDir.Magnitude < 0.5 then return end
        local dir = flatDir.Unit

        local groundAhead = HasGroundAt(myPos + dir * 5.5, 14)
        local wallAhead = HasWallAhead(myPos, dir, 4.2)

        if not groundAhead then
            local groundAcross = HasGroundAt(myPos + dir * 13, 14)
            if groundAcross and isEmergencyFlee and holderDist and holderDist < 22 then
                hum.Jump = true
                hum:MoveTo(myPos + dir * 14)
                return
            else
                local rightDir = dir:Cross(Vector3.new(0, 1, 0)).Unit
                local leftDir = -rightDir
                local rightSafe = HasGroundAt(myPos + rightDir * 7, 14) and not HasWallAhead(myPos, rightDir, 4.5)
                local leftSafe = HasGroundAt(myPos + leftDir * 7, 14) and not HasWallAhead(myPos, leftDir, 4.5)

                if rightSafe and leftSafe then
                    local chosen = (math.sin(os.clock() * 1.5) > 0) and rightDir or leftDir
                    hum:MoveTo(myPos + chosen * 10)
                elseif rightSafe then
                    hum:MoveTo(myPos + rightDir * 10)
                elseif leftSafe then
                    hum:MoveTo(myPos + leftDir * 10)
                else
                    hum.Jump = true
                    hum:MoveTo(myPos - dir * 6)
                end
                return
            end
        end

        if wallAhead then
            local highWall = HasWallAhead(myPos + Vector3.new(0, 3.2, 0), dir, 4.2)
            if not highWall then
                hum.Jump = true
            end
        end

        local distToTarget = flatDir.Magnitude
        if distToTarget > 14 or wallAhead then
            if os.clock() - lastPathTime > 0.28 or not cachedWaypoints then
                lastPathTime = os.clock()
                local path = PathfindingService:CreatePath({
                    AgentRadius = 2.4,
                    AgentHeight = 5,
                    AgentCanJump = true,
                    AgentCanClimb = true
                })
                local ok = pcall(function()
                    path:ComputeAsync(myPos, targetPos)
                end)
                if ok and path.Status == Enum.PathStatus.Success then
                    cachedWaypoints = path:GetWaypoints()
                    currentWaypointIdx = 2
                else
                    cachedWaypoints = nil
                end
            end

            if cachedWaypoints and cachedWaypoints[currentWaypointIdx] then
                local wp = cachedWaypoints[currentWaypointIdx]
                if (Vector3.new(wp.Position.X, 0, wp.Position.Z) - Vector3.new(myPos.X, 0, myPos.Z)).Magnitude < 4 then
                    currentWaypointIdx = currentWaypointIdx + 1
                    wp = cachedWaypoints[currentWaypointIdx]
                end
                if wp then
                    if wp.Action == Enum.PathWaypointAction.Jump then
                        hum.Jump = true
                    end
                    local sway = dir:Cross(Vector3.new(0, 1, 0)) * (math.sin(os.clock() * 4) * 1.2)
                    hum:MoveTo(wp.Position + sway)
                    return
                end
            end
        end

        local strafeOffset = dir:Cross(Vector3.new(0, 1, 0)) * (math.sin(os.clock() * 5.2) * 1.8)
        hum:MoveTo(targetPos + strafeOffset)
    end

    -- Loop da IA (Otimizado para Mobile)
    task.spawn(function()
        while env.TBD_Config.Running do
            task.wait(0.08 + math.random() * 0.04)

            if env.TBD_Config.AutoPlay then
                pcall(function()
                    local char = LocalPlayer.Character
                    local hrp = char and char:FindFirstChild("HumanoidRootPart")
                    local hum = char and char:FindFirstChildOfClass("Humanoid")

                    if hrp and hum and hum.Health > 0 then
                        local iHaveBomb = IsBombHolder(LocalPlayer, char)

                        if iHaveBomb then
                            local bestTarget, minDist = nil, math.huge
                            for _, p in ipairs(Players:GetPlayers()) do
                                if not IsTeammate(p) and p.Character then
                                    local eHRP = p.Character:FindFirstChild("HumanoidRootPart")
                                    local eHum = p.Character:FindFirstChildOfClass("Humanoid")
                                    if eHRP and eHum and eHum.Health > 0 and not IsBombHolder(p, p.Character) then
                                        local d = (hrp.Position - eHRP.Position).Magnitude
                                        if d < minDist then
                                            minDist = d
                                            bestTarget = eHRP
                                        end
                                    end
                                end
                            end

                            if bestTarget then
                                StatusPill.Text = "CACANDO ALVO"
                                StatusPill.TextColor3 = Color3.fromRGB(255, 110, 90)
                                local vel = bestTarget.AssemblyLinearVelocity or Vector3.new(0, 0, 0)
                                local predPos = bestTarget.Position + (vel * 0.14)

                                if env.TBD_Config.AutoFlick and minDist <= 10.5 and (os.clock() - lastFlickTime > 0.45) then
                                    lastFlickTime = os.clock()
                                    local lookPos = Vector3.new(predPos.X, hrp.Position.Y, predPos.Z)
                                    hrp.CFrame = CFrame.lookAt(hrp.Position, lookPos)
                                    local cam = Workspace.CurrentCamera
                                    if cam then
                                        cam.CFrame = CFrame.lookAt(cam.CFrame.Position, bestTarget.Position)
                                    end
                                end

                                SmartHumanMove(hum, hrp, predPos, false, nil)
                            else
                                StatusPill.Text = "SEM ALVOS"
                                StatusPill.TextColor3 = Color3.fromRGB(160, 170, 190)
                            end
                        else
                            local holderHRP, holderDist = nil, math.huge
                            for _, p in ipairs(Players:GetPlayers()) do
                                if p ~= LocalPlayer and p.Character and IsBombHolder(p, p.Character) then
                                    local bHRP = p.Character:FindFirstChild("HumanoidRootPart")
                                    if bHRP then
                                        local d = (hrp.Position - bHRP.Position).Magnitude
                                        if d < holderDist then
                                            holderDist = d
                                            holderHRP = bHRP
                                        end
                                    end
                                end
                            end

                            if holderHRP and holderDist < 42 then
                                StatusPill.Text = "FUGINDO (" .. math.floor(holderDist) .. "m)"
                                StatusPill.TextColor3 = Color3.fromRGB(0, 245, 195)

                                local awayVec = Vector3.new(hrp.Position.X - holderHRP.Position.X, 0, hrp.Position.Z - holderHRP.Position.Z)
                                if awayVec.Magnitude < 0.1 then awayVec = Vector3.new(1, 0, 0) end
                                local escapeDir = awayVec.Unit

                                if holderDist < 11 then
                                    local side = escapeDir:Cross(Vector3.new(0, 1, 0)) * (math.sin(os.clock() * 6) >= 0 and 1 or -1)
                                    escapeDir = (escapeDir + side * 0.6).Unit
                                    if math.random() < 0.35 then
                                        hum.Jump = true
                                    end
                                end

                                SmartHumanMove(hum, hrp, hrp.Position + escapeDir * 20, true, holderDist)
                            elseif holderHRP then
                                StatusPill.Text = "SEGURO"
                                StatusPill.TextColor3 = Color3.fromRGB(110, 235, 140)
                            else
                                StatusPill.Text = "AGUARDANDO"
                                StatusPill.TextColor3 = Color3.fromRGB(200, 200, 130)
                            end
                        end
                    end
                end)
            end
        end
    end)

    -- ==================== LOOP VISUAL, PROXY HITBOX E VELOCIDADE ==================== --

    local hasFireTouch = (type(firetouchinterest) == "function")

    local renderConn = RunService.RenderStepped:Connect(function()
        if not env.TBD_Config.Running then return end

        local myChar = LocalPlayer.Character
        local myHRP = myChar and myChar:FindFirstChild("HumanoidRootPart")
        local myHum = myChar and myChar:FindFirstChildOfClass("Humanoid")

        if myHum and env.TBD_Config.SpeedBoost then
            myHum.WalkSpeed = env.TBD_Config.SpeedValue
        end

        local iHaveBomb = IsBombHolder(LocalPlayer, myChar)
        local touchPart = nil
        if myChar then
            local tool = myChar:FindFirstChildOfClass("Tool")
            if tool then
                touchPart = tool:FindFirstChild("Handle") or tool:FindFirstChildWhichIsA("BasePart")
            end
            if not touchPart then
                touchPart = myHRP
            end
        end

        for _, player in ipairs(Players:GetPlayers()) do
            if player ~= LocalPlayer and player.Character then
                local eChar = player.Character
                local eHRP = eChar:FindFirstChild("HumanoidRootPart")
                local isMate = IsTeammate(player)

                -- 1. NOVO CORPO (PROXY HITBOX SOLDADO)
                local proxy = eChar:FindFirstChild("TBD_ProxyBody")
                if env.TBD_Config.ProxyHitbox and not isMate and eHRP then
                    local sz = env.TBD_Config.HitboxSize
                    if not proxy then
                        proxy = Instance.new("Part")
                        proxy.Name = "TBD_ProxyBody"
                        proxy.Shape = Enum.PartType.Block
                        proxy.Anchored = false
                        proxy.CanCollide = false
                        proxy.CanTouch = true
                        proxy.CanQuery = true
                        proxy.Massless = true
                        proxy.Material = Enum.Material.ForceField
                        proxy.Color = Color3.fromRGB(0, 245, 195)
                        proxy.Size = Vector3.new(sz, sz, sz)
                        proxy.CFrame = eHRP.CFrame
                        proxy.Parent = eChar

                        local weld = Instance.new("WeldConstraint")
                        weld.Part0 = eHRP
                        weld.Part1 = proxy
                        weld.Parent = proxy
                    end
                    proxy.Size = Vector3.new(sz, sz, sz)
                    proxy.Transparency = env.TBD_Config.ShowHitbox and 0.68 or 1

                    if hasFireTouch and iHaveBomb and myHRP and touchPart then
                        if (myHRP.Position - eHRP.Position).Magnitude <= (sz * 0.8) then
                            pcall(function()
                                firetouchinterest(touchPart, eHRP, 0)
                                firetouchinterest(touchPart, eHRP, 1)
                                if myHRP ~= touchPart then
                                    firetouchinterest(myHRP, eHRP, 0)
                                    firetouchinterest(myHRP, eHRP, 1)
                                end
                            end)
                        end
                    end
                elseif proxy then
                    proxy:Destroy()
                end

                -- 2. ESP AVANCADO (HIGHLIGHT)
                local esp = eChar:FindFirstChild("TBD_Highlight")
                if env.TBD_Config.ESP then
                    if not esp then
                        esp = Instance.new("Highlight")
                        esp.Name = "TBD_Highlight"
                        esp.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                        esp.FillTransparency = 0.65
                        esp.OutlineTransparency = 0.1
                        esp.Parent = eChar
                    end
                    if IsBombHolder(player, eChar) then
                        esp.FillColor = Color3.fromRGB(255, 55, 55)
                        esp.OutlineColor = Color3.fromRGB(255, 180, 0)
                    elseif isMate then
                        esp.FillColor = Color3.fromRGB(50, 230, 110)
                        esp.OutlineColor = Color3.fromRGB(160, 255, 190)
                    else
                        esp.FillColor = Color3.fromRGB(0, 210, 255)
                        esp.OutlineColor = Color3.fromRGB(255, 255, 255)
                    end
                elseif esp then
                    esp:Destroy()
                end
            end
        end
    end)

    table.insert(Connections, renderConn)
    Notify("Apex Hub v4.1", "Carregado com sucesso! Toque em TBD para abrir/minimizar.")
end, function(err)
    return tostring(err)
end)

if not okMain then
    warn("Erro no Apex Hub: " .. tostring(errMain))
    Notify("Erro no Script", tostring(errMain))
end