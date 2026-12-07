-- TIMEBOMB DUELS | APEX HUB v5.0 PRO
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

    if type(env.TBD_Unload) == "function" then
        pcall(env.TBD_Unload)
    end

    env.TBD_Config = {
        AutoPlay = false,
        AutoFlick = false,
        AutoAnkle = true,
        AnkleButton = false,
        TeamCheck = true,
        ArenaFilter = true,
        JumpPlayers = true,
        ProxyHitbox = false,
        DirectHRP = false,
        ShowHitbox = true,
        HitboxSize = 7.5,
        ESP = false,
        SpeedBoost = false,
        SpeedValue = 23,
        Running = true
    }

    local Connections = {}

    local function SafeFont(primary, fallback)
        local ok, font = pcall(function() return Enum.Font[primary] end)
        if ok and font then return font end
        return Enum.Font[fallback] or Enum.Font.SourceSansBold
    end

    local FontBold = SafeFont("MontserratBold", "SourceSansBold")
    local FontBlack = SafeFont("MontserratBlack", "SourceSansBold")
    local FontReg = SafeFont("Montserrat", "SourceSans")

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
            if pg then gui.Parent = pg end
        end
    end

    -- ==================== DETECCAO DE BOMBA, TIME E ARENA ==================== --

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

        for _, tag in ipairs(CollectionService:GetTags(character)) do
            if NameHasBomb(tag) or string.find(string.lower(tag), "hold") then
                return true
            end
        end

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

        for _, desc in ipairs(character:GetDescendants()) do
            if desc:IsA("Sound") and desc.IsPlaying then
                local ln = string.lower(desc.Name)
                if string.find(ln, "tick") or string.find(ln, "fuse") or string.find(ln, "beep") or string.find(ln, "bomb") then
                    return true
                end
            end
        end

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

    -- Verifica se o jogador pertence a MESMA partida/arena (ignora lobby e outras arenas)
    local arenaReachCache = {}

    local function GetMatchTag(p)
        local c = p.Character
        local keys = {"MatchId", "Match", "Arena", "DuelId", "Room", "GameId"}
        for _, k in ipairs(keys) do
            local val = p:GetAttribute(k) or (c and c:GetAttribute(k))
            if val ~= nil then return tostring(val) end
            local vObj = p:FindFirstChild(k) or (c and c:FindFirstChild(k))
            if vObj and vObj:IsA("ValueBase") then return tostring(vObj.Value) end
        end
        return nil
    end

    local function IsInLobbyState(p)
        local c = p.Character
        if not c then return true end
        if c:FindFirstChildOfClass("ForceField") then return true end
        if p:GetAttribute("InLobby") == true or c:GetAttribute("InLobby") == true then return true end
        if p:GetAttribute("InMatch") == false or p:GetAttribute("Playing") == false then return true end
        return false
    end

    local function IsInSameMatch(player, myHRP)
        if player == LocalPlayer then return false end
        local eChar = player.Character
        if not eChar then return false end
        local eHRP = eChar:FindFirstChild("HumanoidRootPart")
        local eHum = eChar:FindFirstChildOfClass("Humanoid")
        if not eHRP or not eHum or eHum.Health <= 0 then return false end

        if not env.TBD_Config.ArenaFilter then
            return true
        end

        -- 1. Ignora quem esta com ForceField / Flag de Lobby
        if IsInLobbyState(player) then
            return false
        end

        -- 2. Compara MatchId/Arena se o jogo utilizar atributos de partida
        local myTag = GetMatchTag(LocalPlayer)
        local theirTag = GetMatchTag(player)
        if myTag and theirTag and myTag ~= theirTag then
            return false
        end

        -- 3. Limite fisico da arena (evita focar quem esta no lobby ou outra arena)
        local diff = eHRP.Position - myHRP.Position
        if diff.Magnitude > 145 or math.abs(diff.Y) > 65 then
            return false
        end

        -- 4. Se houver barreira fisica fechada E Pathfinding der NoPath, esta fora da arena
        local cached = arenaReachCache[player]
        if not cached or (os.clock() - cached.t > 1.1) then
            local reachable = true
            if diff.Magnitude > 18 then
                local mapParams = RaycastParams.new()
                mapParams.FilterType = Enum.RaycastFilterType.Exclude
                local ign = {}
                for _, pl in ipairs(Players:GetPlayers()) do
                    if pl.Character then table.insert(ign, pl.Character) end
                end
                mapParams.FilterDescendantsInstances = ign
                local wallHit = Workspace:Raycast(myHRP.Position, diff, mapParams)
                if wallHit then
                    local testPath = PathfindingService:CreatePath({
                        AgentRadius = 2.0,
                        AgentHeight = 5,
                        AgentCanJump = true,
                        AgentCanClimb = true
                    })
                    local ok = pcall(function()
                        testPath:ComputeAsync(myHRP.Position, eHRP.Position)
                    end)
                    if ok and testPath.Status == Enum.PathStatus.NoPath then
                        reachable = false
                    end
                end
            end
            arenaReachCache[player] = {ok = reachable, t = os.clock()}
            cached = arenaReachCache[player]
        end

        return cached.ok
    end

    -- ==================== SENSORES DO MAPA E ESCADAS ==================== --

    local function GetMapRaycastParams(includeCharacters)
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        local ignoreList = {}
        if includeCharacters then
            if LocalPlayer.Character then
                table.insert(ignoreList, LocalPlayer.Character)
            end
        else
            for _, p in ipairs(Players:GetPlayers()) do
                if p.Character then table.insert(ignoreList, p.Character) end
            end
        end
        params.FilterDescendantsInstances = ignoreList
        return params
    end

    local function HasGroundAt(pos, maxDepth)
        local params = GetMapRaycastParams(false)
        local result = Workspace:Raycast(pos + Vector3.new(0, 2.5, 0), Vector3.new(0, -(maxDepth or 16), 0), params)
        return result ~= nil
    end

    local function CastWallRay(origin, dir, dist)
        local params = GetMapRaycastParams(false)
        return Workspace:Raycast(origin, dir * dist, params)
    end

    -- Multi-sensor frontal (evita raspar ombro na parede e ficar preso)
    local function CheckObstacleFront(hrp, dir, dist)
        local right = dir:Cross(Vector3.new(0, 1, 0)).Unit
        local offsets = {Vector3.new(0, 0, 0), right * 1.35, -right * 1.35}
        for _, off in ipairs(offsets) do
            local hit = CastWallRay(hrp.Position + off, dir, dist)
            if hit then
                return true, hit
            end
        end
        return false, nil
    end

    -- Encontra escada (TrussPart) proxima se o alvo estiver muito acima
    local function FindNearestLadder(myPos, targetPos)
        if targetPos.Y - myPos.Y < 5.5 then return nil end
        local bestTruss = nil
        local bestDist = 45
        for _, inst in ipairs(Workspace:GetDescendants()) do
            if inst:IsA("TrussPart") then
                local d = (inst.Position - myPos).Magnitude
                local topY = inst.Position.Y + (inst.Size.Y * 0.5)
                if d < bestDist and topY >= myPos.Y + 3 then
                    bestDist = d
                    bestTruss = inst
                end
            end
        end
        return bestTruss
    end

    -- ==================== ARRASTE TOUCH/MOUSE ==================== --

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

    -- ==================== INTERFACE GRAFICA v5.0 ==================== --

    local ScreenGui = Instance.new("ScreenGui")
    ScreenGui.Name = "TBD_ApexHub_V5"
    ScreenGui.ResetOnSpawn = false
    ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    SafeParentGui(ScreenGui)

    -- Botao Flutuante Principal (TBD)
    local FloatBtn = Instance.new("TextButton")
    FloatBtn.Name = "FloatToggle"
    FloatBtn.Parent = ScreenGui
    FloatBtn.BackgroundColor3 = Color3.fromRGB(14, 17, 26)
    FloatBtn.Position = UDim2.new(0.03, 0, 0.2, 0)
    FloatBtn.Size = UDim2.new(0, 50, 0, 50)
    FloatBtn.AutoButtonColor = false
    FloatBtn.Active = true
    FloatBtn.Font = FontBlack
    FloatBtn.Text = "TBD"
    FloatBtn.TextColor3 = Color3.fromRGB(0, 240, 185)
    FloatBtn.TextSize = 13

    local FloatCorner = Instance.new("UICorner")
    FloatCorner.CornerRadius = UDim.new(1, 0)
    FloatCorner.Parent = FloatBtn

    local FloatStroke = Instance.new("UIStroke")
    FloatStroke.Color = Color3.fromRGB(0, 240, 185)
    FloatStroke.Thickness = 2
    FloatStroke.Parent = FloatBtn

    -- Botao Flutuante Rapido de Ankle Break para Celular
    local AnkleBtn = Instance.new("TextButton")
    AnkleBtn.Name = "AnkleQuickBtn"
    AnkleBtn.Parent = ScreenGui
    AnkleBtn.BackgroundColor3 = Color3.fromRGB(28, 18, 42)
    AnkleBtn.Position = UDim2.new(0.03, 0, 0.34, 0)
    AnkleBtn.Size = UDim2.new(0, 54, 0, 54)
    AnkleBtn.AutoButtonColor = false
    AnkleBtn.Active = true
    AnkleBtn.Visible = false
    AnkleBtn.Font = FontBlack
    AnkleBtn.Text = "ANKLE"
    AnkleBtn.TextColor3 = Color3.fromRGB(190, 130, 255)
    AnkleBtn.TextSize = 11

    local AC = Instance.new("UICorner")
    AC.CornerRadius = UDim.new(1, 0)
    AC.Parent = AnkleBtn

    local AS = Instance.new("UIStroke")
    AS.Color = Color3.fromRGB(175, 100, 255)
    AS.Thickness = 2
    AS.Parent = AnkleBtn

    -- Janela Principal v5.0
    local MainFrame = Instance.new("Frame")
    MainFrame.Name = "MainFrame"
    MainFrame.Parent = ScreenGui
    MainFrame.BackgroundColor3 = Color3.fromRGB(11, 13, 20)
    MainFrame.Position = UDim2.new(0.5, -175, 0.5, -170)
    MainFrame.Size = UDim2.new(0, 350, 0, 340)
    MainFrame.Active = true
    MainFrame.ClipsDescendants = true

    local MainCorner = Instance.new("UICorner")
    MainCorner.CornerRadius = UDim.new(0, 16)
    MainCorner.Parent = MainFrame

    local MainStroke = Instance.new("UIStroke")
    MainStroke.Color = Color3.fromRGB(45, 55, 82)
    MainStroke.Thickness = 1.6
    MainStroke.Parent = MainFrame

    local BgGrad = Instance.new("UIGradient")
    BgGrad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(18, 22, 36)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(9, 10, 16))
    })
    BgGrad.Rotation = 130
    BgGrad.Parent = MainFrame

    -- Cabecalho
    local Header = Instance.new("Frame")
    Header.Parent = MainFrame
    Header.BackgroundColor3 = Color3.fromRGB(16, 19, 30)
    Header.Size = UDim2.new(1, 0, 0, 44)
    Header.Active = true

    local HeaderGlow = Instance.new("Frame")
    HeaderGlow.Parent = Header
    HeaderGlow.BackgroundColor3 = Color3.fromRGB(0, 240, 185)
    HeaderGlow.BorderSizePixel = 0
    HeaderGlow.Position = UDim2.new(0, 0, 1, -2)
    HeaderGlow.Size = UDim2.new(1, 0, 0, 2)
    HeaderGlow.BackgroundTransparency = 0.55

    local GlowGrad = Instance.new("UIGradient")
    GlowGrad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(0, 240, 185)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(140, 90, 255))
    })
    GlowGrad.Parent = HeaderGlow

    local Title = Instance.new("TextLabel")
    Title.Parent = Header
    Title.BackgroundTransparency = 1
    Title.Position = UDim2.new(0, 14, 0, 0)
    Title.Size = UDim2.new(0.4, 0, 1, 0)
    Title.Font = FontBlack
    Title.Text = "APEX v5.0"
    Title.TextColor3 = Color3.fromRGB(255, 255, 255)
    Title.TextSize = 14
    Title.TextXAlignment = Enum.TextXAlignment.Left

    local StatusPill = Instance.new("TextLabel")
    StatusPill.Parent = Header
    StatusPill.BackgroundColor3 = Color3.fromRGB(24, 28, 44)
    StatusPill.Position = UDim2.new(0.42, 0, 0.5, -11)
    StatusPill.Size = UDim2.new(0, 134, 0, 22)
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
    MinBtn.TextColor3 = Color3.fromRGB(190, 200, 220)
    MinBtn.TextSize = 20

    -- Barra de 3 Abas
    local TabBar = Instance.new("Frame")
    TabBar.Parent = MainFrame
    TabBar.BackgroundTransparency = 1
    TabBar.Position = UDim2.new(0, 12, 0, 52)
    TabBar.Size = UDim2.new(1, -24, 0, 30)

    local TabLayout = Instance.new("UIListLayout")
    TabLayout.Parent = TabBar
    TabLayout.FillDirection = Enum.FillDirection.Horizontal
    TabLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    TabLayout.Padding = UDim.new(0, 6)

    local PagesFolder = Instance.new("Frame")
    PagesFolder.Parent = MainFrame
    PagesFolder.BackgroundTransparency = 1
    PagesFolder.Position = UDim2.new(0, 12, 0, 90)
    PagesFolder.Size = UDim2.new(1, -24, 1, -100)

    local function CreatePage()
        local sf = Instance.new("ScrollingFrame")
        sf.Parent = PagesFolder
        sf.BackgroundTransparency = 1
        sf.Size = UDim2.new(1, 0, 1, 0)
        sf.CanvasSize = UDim2.new(0, 0, 0, 300)
        sf.ScrollBarThickness = 3
        sf.ScrollBarImageColor3 = Color3.fromRGB(0, 240, 185)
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

    local PageIA = CreatePage()
    local PageCombat = CreatePage()
    local PageVisual = CreatePage()
    PageIA.Visible = true

    local TabButtons = {}
    local function CreateTab(text, targetPage, isActive)
        local btn = Instance.new("TextButton")
        btn.Parent = TabBar
        btn.Size = UDim2.new(0.32, 0, 1, 0)
        btn.BackgroundColor3 = isActive and Color3.fromRGB(0, 175, 140) or Color3.fromRGB(22, 26, 40)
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
                    TweenService:Create(item.Button, TweenInfo.new(0.16), {
                        BackgroundColor3 = active and Color3.fromRGB(0, 175, 140) or Color3.fromRGB(22, 26, 40),
                        TextColor3 = active and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(160, 170, 190)
                    }):Play()
                end)
            end
        end)
    end

    CreateTab("IA & Jogo", PageIA, true)
    CreateTab("Hitbox & Speed", PageCombat, false)
    CreateTab("Visual & Hub", PageVisual, false)

    local function AddSwitch(parentPage, labelText, subText, defaultVal, callback)
        local card = Instance.new("Frame")
        card.Parent = parentPage
        card.BackgroundColor3 = Color3.fromRGB(19, 23, 35)
        card.Size = UDim2.new(1, -4, 0, 46)

        local cc = Instance.new("UICorner")
        cc.CornerRadius = UDim.new(0, 10)
        cc.Parent = card

        local cs = Instance.new("UIStroke")
        cs.Color = defaultVal and Color3.fromRGB(0, 175, 140) or Color3.fromRGB(36, 42, 62)
        cs.Thickness = 1
        cs.Parent = card

        local lbl = Instance.new("TextLabel")
        lbl.Parent = card
        lbl.BackgroundTransparency = 1
        lbl.Position = UDim2.new(0, 10, 0, 5)
        lbl.Size = UDim2.new(0.74, 0, 0, 18)
        lbl.Font = FontBold
        lbl.Text = labelText
        lbl.TextColor3 = Color3.fromRGB(235, 240, 250)
        lbl.TextSize = 12
        lbl.TextXAlignment = Enum.TextXAlignment.Left

        local sub = Instance.new("TextLabel")
        sub.Parent = card
        sub.BackgroundTransparency = 1
        sub.Position = UDim2.new(0, 10, 0, 23)
        sub.Size = UDim2.new(0.74, 0, 0, 16)
        sub.Font = FontReg
        sub.Text = subText
        sub.TextColor3 = Color3.fromRGB(130, 140, 165)
        sub.TextSize = 10
        sub.TextXAlignment = Enum.TextXAlignment.Left

        local track = Instance.new("TextButton")
        track.Parent = card
        track.Text = ""
        track.AutoButtonColor = false
        track.Position = UDim2.new(1, -52, 0.5, -12)
        track.Size = UDim2.new(0, 42, 0, 24)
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
                TweenService:Create(track, TweenInfo.new(0.15), {
                    BackgroundColor3 = state and Color3.fromRGB(0, 210, 165) or Color3.fromRGB(45, 50, 70)
                }):Play()
                TweenService:Create(knob, TweenInfo.new(0.15), {
                    Position = state and UDim2.new(1, -21, 0.5, -9) or UDim2.new(0, 3, 0.5, -9)
                }):Play()
            end)
            cs.Color = state and Color3.fromRGB(0, 175, 140) or Color3.fromRGB(36, 42, 62)
            callback(state)
        end)
    end

    local function AddStepper(parentPage, labelText, minVal, maxVal, step, defaultVal, callback)
        local card = Instance.new("Frame")
        card.Parent = parentPage
        card.BackgroundColor3 = Color3.fromRGB(19, 23, 35)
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
        valLbl.TextColor3 = Color3.fromRGB(0, 240, 185)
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

    -- ==================== CONTEUDO DAS ABAS ==================== --

    -- ABA 1: IA & JOGO
    AddSwitch(PageIA, "Auto-Play Pro (Arena)", "Sobe escadas, desvia de paredes e buracos", false, function(v)
        env.TBD_Config.AutoPlay = v
        if not v then
            StatusPill.Text = "IA: INATIVA"
            StatusPill.TextColor3 = Color3.fromRGB(160, 170, 190)
        end
    end)

    AddSwitch(PageIA, "Auto Ankle-Break", "Corta 110 graus + salto quando perseguido", true, function(v)
        env.TBD_Config.AutoAnkle = v
    end)

    AddSwitch(PageIA, "Botao ANKLE na Tela", "Botao flutuante para quebrar tornozelo manual", false, function(v)
        env.TBD_Config.AnkleButton = v
        AnkleBtn.Visible = v
    end)

    AddSwitch(PageIA, "Flick no Personagem", "Vira apenas seu corpo no alvo (nao a camera)", false, function(v)
        env.TBD_Config.AutoFlick = v
    end)

    AddSwitch(PageIA, "Pular por Cima de Players", "Salta se um jogador bloquear o caminho", true, function(v)
        env.TBD_Config.JumpPlayers = v
    end)

    AddSwitch(PageIA, "Focar Apenas na Partida", "Ignora lobby, espectadores e outras arenas", true, function(v)
        env.TBD_Config.ArenaFilter = v
    end)

    AddSwitch(PageIA, "Ignorar Equipe (Team Check)", "Nao persegue aliados em modo de time", true, function(v)
        env.TBD_Config.TeamCheck = v
    end)

    -- ABA 2: HITBOX & SPEED
    AddSwitch(PageCombat, "Novo Corpo (Proxy + Trigger)", "Cria corpo soldado com toque automatico", false, function(v)
        env.TBD_Config.ProxyHitbox = v
    end)

    AddSwitch(PageCombat, "Expandir HRP Real (Massless)", "Aumenta hitbox real sem pesar na fisica", false, function(v)
        env.TBD_Config.DirectHRP = v
        if not v then
            for _, p in ipairs(Players:GetPlayers()) do
                if p ~= LocalPlayer and p.Character then
                    local hrp = p.Character:FindFirstChild("HumanoidRootPart")
                    if hrp then
                        hrp.Size = Vector3.new(2, 2, 1)
                        hrp.Transparency = 1
                    end
                end
            end
        end
    end)

    AddSwitch(PageCombat, "Mostrar Caixa da Hitbox", "Exibe ForceField visivel nos alvos", true, function(v)
        env.TBD_Config.ShowHitbox = v
    end)

    AddStepper(PageCombat, "Tamanho da Hitbox", 3, 20, 0.5, 7.5, function(v)
        env.TBD_Config.HitboxSize = v
    end)

    AddSwitch(PageCombat, "SpeedBoost Anti-Reset", "Mantem velocidade mesmo se o jogo resetar", false, function(v)
        env.TBD_Config.SpeedBoost = v
        if not v then
            local c = LocalPlayer.Character
            local h = c and c:FindFirstChildOfClass("Humanoid")
            if h then pcall(function() h.WalkSpeed = 16 end) end
        end
    end)

    AddStepper(PageCombat, "Velocidade (Speed)", 16, 36, 1, 23, function(v)
        env.TBD_Config.SpeedValue = v
    end)

    -- ABA 3: VISUAL & HUB
    AddSwitch(PageVisual, "ESP Avancado (Highlight)", "Vermelho: Bomba | Ciano: Inimigo | Verde: Time", false, function(v)
        env.TBD_Config.ESP = v
    end)

    local UnloadBtn = Instance.new("TextButton")
    UnloadBtn.Parent = PageVisual
    UnloadBtn.BackgroundColor3 = Color3.fromRGB(55, 22, 28)
    UnloadBtn.Size = UDim2.new(1, -4, 0, 40)
    UnloadBtn.Font = FontBold
    UnloadBtn.Text = "[X] Descarregar Hub (Unload)"
    UnloadBtn.TextColor3 = Color3.fromRGB(255, 110, 110)
    UnloadBtn.TextSize = 12
    local Uc = Instance.new("UICorner")
    Uc.CornerRadius = UDim.new(0, 10)
    Uc.Parent = UnloadBtn

    -- Minimizar & Arraste
    local isOpen = true
    local function ToggleMenu()
        isOpen = not isOpen
        MainFrame.Visible = isOpen
        local cor = isOpen and Color3.fromRGB(0, 240, 185) or Color3.fromRGB(255, 90, 95)
        FloatStroke.Color = cor
        FloatBtn.TextColor3 = cor
    end

    MakeDraggable(FloatBtn, FloatBtn, ToggleMenu)
    MakeDraggable(MainFrame, Header, nil)
    MinBtn.MouseButton1Click:Connect(ToggleMenu)

    -- ==================== LOGICA DE ANKLE BREAK ==================== --

    local ankleBusyUntil = 0
    local ankleTargetPos = nil
    local lastAnkleTime = 0

    local function TriggerAnkleBreak(holderHRP)
        local char = LocalPlayer.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if not hrp or not hum or hum.Health <= 0 then return end

        local myPos = hrp.Position
        local chaseDir

        if holderHRP then
            local v = Vector3.new(myPos.X - holderHRP.Position.X, 0, myPos.Z - holderHRP.Position.Z)
            chaseDir = v.Magnitude > 0.1 and v.Unit or hrp.CFrame.LookVector
        else
            -- Se acionado manualmente sem holder especifico, usa direcao atual do movimento
            chaseDir = hum.MoveDirection.Magnitude > 0.1 and hum.MoveDirection.Unit or hrp.CFrame.LookVector
        end

        local right = chaseDir:Cross(Vector3.new(0, 1, 0)).Unit
        local left = -right

        -- Verifica qual lado do corte tem chao firme e sem parede (para nao cair em buraco no ankle break)
        local rightClear = HasGroundAt(myPos + right * 9, 14) and not CheckObstacleFront(hrp, right, 5)
        local leftClear = HasGroundAt(myPos + left * 9, 14) and not CheckObstacleFront(hrp, left, 5)

        local chosenSide = right
        if holderHRP then
            -- Corta para o lado OPOSTO a velocidade do perseguidor (fazendo ele passar direto!)
            local hVel = holderHRP.AssemblyLinearVelocity or Vector3.new(0, 0, 0)
            local dotRight = Vector3.new(hVel.X, 0, hVel.Z):Dot(right)
            if dotRight > 0 then
                chosenSide = leftClear and left or (rightClear and right or -chaseDir)
            else
                chosenSide = rightClear and right or (leftClear and left or -chaseDir)
            end
        else
            chosenSide = rightClear and right or (leftClear and left or -chaseDir)
        end

        -- Corte agudo (115 graus para tras/lado) + giro rapido do personagem + salto
        local cutDir = (chosenSide * 0.85 - chaseDir * 0.45).Unit
        local dest = myPos + (cutDir * 16)

        -- Gira o personagem instantaneamente para o corte (efeito ankle break real)
        hrp.CFrame = CFrame.lookAt(myPos, Vector3.new(dest.X, myPos.Y, dest.Z))
        hum:MoveTo(dest)
        hum.Jump = true

        ankleTargetPos = dest
        ankleBusyUntil = os.clock() + 0.38
        lastAnkleTime = os.clock()
    end

    MakeDraggable(AnkleBtn, AnkleBtn, function()
        local char = LocalPlayer.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        local nearestHolder = nil
        local minDist = 30
        if hrp then
            for _, p in ipairs(Players:GetPlayers()) do
                if p ~= LocalPlayer and p.Character and IsBombHolder(p, p.Character) then
                    local bHRP = p.Character:FindFirstChild("HumanoidRootPart")
                    if bHRP and (bHRP.Position - hrp.Position).Magnitude < minDist then
                        minDist = (bHRP.Position - hrp.Position).Magnitude
                        nearestHolder = bHRP
                    end
                end
            end
        end
        TriggerAnkleBreak(nearestHolder)
    end)

    -- ==================== UNLOAD LIMPO ==================== --

    local function CleanupAll()
        if env.TBD_Config then env.TBD_Config.Running = false end
        for _, conn in ipairs(Connections) do
            pcall(function() if conn and conn.Disconnect then conn:Disconnect() end end)
        end
        for _, p in ipairs(Players:GetPlayers()) do
            if p.Character then
                local proxy = p.Character:FindFirstChild("TBD_ProxyBody")
                if proxy then proxy:Destroy() end
                local esp = p.Character:FindFirstChild("TBD_Highlight")
                if esp then esp:Destroy() end
                local hrp = p.Character:FindFirstChild("HumanoidRootPart")
                if hrp and p ~= LocalPlayer then
                    hrp.Size = Vector3.new(2, 2, 1)
                    hrp.Transparency = 1
                end
            end
        end
        local c = LocalPlayer.Character
        if c then
            local h = c:FindFirstChildOfClass("Humanoid")
            if h then pcall(function() h.WalkSpeed = 16 end) end
        end
        pcall(function() ScreenGui:Destroy() end)
        env.TBD_Unload = nil
    end

    env.TBD_Unload = CleanupAll
    UnloadBtn.MouseButton1Click:Connect(CleanupAll)

    -- ==================== NAVEGACAO PRO (ESCADAS, PAREDES, BURACOS, JOGADORES) ==================== --

    local lastPathTime = 0
    local cachedWaypoints = nil
    local currentWaypointIdx = 2
    local lastFlickTime = 0

    local stuckTimer = 0
    local lastStuckPos = nil
    local evadeUntil = 0
    local evadeTarget = nil

    local function CheckBlockingPlayer(hrp, dir, targetHRP)
        if not env.TBD_Config.JumpPlayers then return false end
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LocalPlayer and p.Character then
                local oHRP = p.Character:FindFirstChild("HumanoidRootPart")
                if oHRP and oHRP ~= targetHRP then
                    local diff = Vector3.new(oHRP.Position.X - hrp.Position.X, 0, oHRP.Position.Z - hrp.Position.Z)
                    local d = diff.Magnitude
                    if d > 0.5 and d < 5.5 and math.abs(oHRP.Position.Y - hrp.Position.Y) < 4.5 then
                        if diff.Unit:Dot(dir) > 0.62 then
                            return true
                        end
                    end
                end
            end
        end
        return false
    end

    local function SmartNavMove(hum, hrp, targetPos, targetHRP, isEmergencyFlee, holderDist)
        local myPos = hrp.Position
        local humState = hum:GetState()

        -- 1. Se estiver no meio de um Ankle Break, deixa completar o corte
        if os.clock() < ankleBusyUntil and ankleTargetPos then
            hum:MoveTo(ankleTargetPos)
            return
        end

        -- 2. Se estiver escalando uma escada (TrussPart), NAO recalcular caminho!
        if humState == Enum.HumanoidStateType.Climbing then
            stuckTimer = 0
            lastStuckPos = myPos
            if cachedWaypoints and cachedWaypoints[currentWaypointIdx] then
                local wp = cachedWaypoints[currentWaypointIdx]
                if (wp.Position - myPos).Magnitude < 3.5 and cachedWaypoints[currentWaypointIdx + 1] then
                    currentWaypointIdx = currentWaypointIdx + 1
                    wp = cachedWaypoints[currentWaypointIdx]
                end
                hum:MoveTo(wp.Position)
                if wp.Position.Y <= myPos.Y + 1.5 and (Vector3.new(wp.Position.X, 0, wp.Position.Z) - Vector3.new(myPos.X, 0, myPos.Z)).Magnitude < 4 then
                    hum.Jump = true
                end
            else
                hum:MoveTo(targetPos)
            end
            return
        end

        -- 3. Se estiver em evasao temporaria de quina/parede
        if os.clock() < evadeUntil and evadeTarget then
            hum:MoveTo(evadeTarget)
            return
        end

        local flatDir = Vector3.new(targetPos.X - myPos.X, 0, targetPos.Z - myPos.Z)
        if flatDir.Magnitude < 0.5 then return end
        local dir = flatDir.Unit

        -- 4. DETECTOR DE TRAVAMENTO (Anti-Parede real)
        if not lastStuckPos then
            lastStuckPos = myPos
            stuckTimer = os.clock()
        elseif os.clock() - stuckTimer > 0.34 then
            local moved = (myPos - lastStuckPos).Magnitude
            lastStuckPos = myPos
            stuckTimer = os.clock()
            if moved < 1.1 and hum.MoveDirection.Magnitude > 0.1 then
                -- Travou em quina ou parede! Forca novo caminho e desvio lateral
                cachedWaypoints = nil
                local right = dir:Cross(Vector3.new(0, 1, 0)).Unit
                local angles = {right, -right, (dir + right).Unit, (dir - right).Unit, -dir}
                for _, testDir in ipairs(angles) do
                    if not CheckObstacleFront(hrp, testDir, 5.5) and HasGroundAt(myPos + testDir * 6, 14) then
                        evadeTarget = myPos + testDir * 10
                        evadeUntil = os.clock() + 0.32
                        hum.Jump = true
                        hum:MoveTo(evadeTarget)
                        return
                    end
                end
                hum.Jump = true
            end
        end

        -- 5. PULAR POR CIMA DE OUTRO PERSONAGEM BLOQUEANDO
        if CheckBlockingPlayer(hrp, dir, targetHRP) then
            hum.Jump = true
        end

        -- 6. SENSOR DE ABISMO / BURACO
        local groundAhead = HasGroundAt(myPos + dir * 5.2, 14)
        if not groundAhead then
            local groundAcross = HasGroundAt(myPos + dir * 13, 14)
            if groundAcross and isEmergencyFlee and holderDist and holderDist < 22 then
                hum.Jump = true
                hum:MoveTo(myPos + dir * 14)
                return
            else
                local rightDir = dir:Cross(Vector3.new(0, 1, 0)).Unit
                local leftDir = -rightDir
                local rightSafe = HasGroundAt(myPos + rightDir * 7, 14) and not CheckObstacleFront(hrp, rightDir, 4.5)
                local leftSafe = HasGroundAt(myPos + leftDir * 7, 14) and not CheckObstacleFront(hrp, leftDir, 4.5)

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

        -- 7. MULTI-SENSOR DE PAREDE E PATHFINDING COM ESCADAS
        local wallHit = CheckObstacleFront(hrp, dir, 4.8)
        if wallHit then
            local highWall = CastWallRay(myPos + Vector3.new(0, 3.2, 0), dir, 4.8)
            if not highWall then
                hum.Jump = true
            end
        end

        local distToTarget = flatDir.Magnitude
        local heightDiff = math.abs(targetPos.Y - myPos.Y)

        if distToTarget > 12 or wallHit or heightDiff > 4.5 then
            if os.clock() - lastPathTime > 0.28 or not cachedWaypoints then
                lastPathTime = os.clock()
                local goalPos = targetPos
                local path = PathfindingService:CreatePath({
                    AgentRadius = 2.4,
                    AgentHeight = 5,
                    AgentCanJump = true,
                    AgentCanClimb = true,
                    WaypointSpacing = 3,
                    Costs = { Climb = 1 }
                })
                local ok = pcall(function()
                    path:ComputeAsync(myPos, goalPos)
                end)

                -- Se Pathfinding falhou e o alvo esta bem acima, tenta ir para a escada Truss mais proxima
                if (not ok or path.Status ~= Enum.PathStatus.Success) and (targetPos.Y - myPos.Y > 5.5) then
                    local ladder = FindNearestLadder(myPos, targetPos)
                    if ladder then
                        local okLadder = pcall(function()
                            path:ComputeAsync(myPos, ladder.Position)
                        end)
                        if okLadder and path.Status == Enum.PathStatus.Success then
                            ok = true
                        end
                    end
                end

                if ok and path.Status == Enum.PathStatus.Success then
                    cachedWaypoints = path:GetWaypoints()
                    currentWaypointIdx = 2
                else
                    cachedWaypoints = nil
                end
            end

            if cachedWaypoints and cachedWaypoints[currentWaypointIdx] then
                local wp = cachedWaypoints[currentWaypointIdx]
                local distWp = (Vector3.new(wp.Position.X, 0, wp.Position.Z) - Vector3.new(myPos.X, 0, myPos.Z)).Magnitude
                if distWp < 3.6 and math.abs(wp.Position.Y - myPos.Y) < 4.5 then
                    currentWaypointIdx = currentWaypointIdx + 1
                    wp = cachedWaypoints[currentWaypointIdx]
                end
                if wp then
                    if wp.Action == Enum.PathWaypointAction.Jump then
                        hum.Jump = true
                    end
                    -- Sem sway lateral em Pathfinding para nao raspar na parede!
                    hum:MoveTo(wp.Position)
                    return
                end
            elseif wallHit then
                -- Fallback se pathfinding falhar perto de uma parede: desvia pro lado aberto
                local rightDir = dir:Cross(Vector3.new(0, 1, 0)).Unit
                local leftDir = -rightDir
                if not CheckObstacleFront(hrp, rightDir, 5) then
                    hum:MoveTo(myPos + rightDir * 8)
                elseif not CheckObstacleFront(hrp, leftDir, 5) then
                    hum:MoveTo(myPos + leftDir * 8)
                end
                return
            end
        end

        -- 8. Movimento livre em curto alcance sem paredes
        hum:MoveTo(targetPos)
    end

    -- ==================== LOOP PRINCIPAL DA IA ==================== --

    task.spawn(function()
        while env.TBD_Config.Running do
            task.wait(0.07 + math.random() * 0.03)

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
                                if not IsTeammate(p) and IsInSameMatch(p, hrp) then
                                    local eHRP = p.Character:FindFirstChild("HumanoidRootPart")
                                    if eHRP and not IsBombHolder(p, p.Character) then
                                        local d = (hrp.Position - eHRP.Position).Magnitude
                                        if d < minDist then
                                            minDist = d
                                            bestTarget = eHRP
                                        end
                                    end
                                end
                            end

                            if bestTarget then
                                StatusPill.Text = "CACANDO (" .. math.floor(minDist) .. "m)"
                                StatusPill.TextColor3 = Color3.fromRGB(255, 110, 90)
                                local vel = bestTarget.AssemblyLinearVelocity or Vector3.new(0, 0, 0)
                                local predPos = bestTarget.Position + (vel * 0.14)

                                -- FLICK APENAS NO PERSONAGEM (NAO NA CAMERA!)
                                if env.TBD_Config.AutoFlick and minDist <= 11.5 and (os.clock() - lastFlickTime > 0.35) then
                                    lastFlickTime = os.clock()
                                    local lookPos = Vector3.new(predPos.X, hrp.Position.Y, predPos.Z)
                                    hrp.CFrame = CFrame.lookAt(hrp.Position, lookPos)
                                end

                                SmartNavMove(hum, hrp, predPos, bestTarget, false, nil)
                            else
                                StatusPill.Text = "SEM ALVOS NA ARENA"
                                StatusPill.TextColor3 = Color3.fromRGB(160, 170, 190)
                            end
                        else
                            -- Fuga do portador da bomba (apenas quem esta na mesma partida)
                            local holderHRP, holderDist = nil, math.huge
                            for _, p in ipairs(Players:GetPlayers()) do
                                if p ~= LocalPlayer and IsInSameMatch(p, hrp) and IsBombHolder(p, p.Character) then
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

                            if holderHRP and holderDist < 48 then
                                StatusPill.Text = "FUGINDO (" .. math.floor(holderDist) .. "m)"
                                StatusPill.TextColor3 = Color3.fromRGB(0, 240, 185)

                                -- AUTO ANKLE BREAK quando o portador comete a perseguicao de perto!
                                if env.TBD_Config.AutoAnkle and holderDist < 13.5 and (os.clock() - lastAnkleTime > 1.35) then
                                    TriggerAnkleBreak(holderHRP)
                                    return
                                end

                                local awayVec = Vector3.new(hrp.Position.X - holderHRP.Position.X, 0, hrp.Position.Z - holderHRP.Position.Z)
                                if awayVec.Magnitude < 0.1 then awayVec = Vector3.new(1, 0, 0) end
                                local escapeDir = awayVec.Unit

                                SmartNavMove(hum, hrp, hrp.Position + escapeDir * 22, nil, true, holderDist)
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

    -- ==================== SPEEDBOOST ANTI-RESET, PROXY HITBOX & ESP ==================== --

    local hasFireTouch = (type(firetouchinterest) == "function")
    local moveActiveTime = 0
    local lastTouchFire = 0

    local function FireTouchOnEnemy(myChar, eChar, touchPart)
        if not hasFireTouch or not touchPart then return end
        local partsToHit = {}
        local eHRP = eChar:FindFirstChild("HumanoidRootPart")
        local eTorso = eChar:FindFirstChild("UpperTorso") or eChar:FindFirstChild("Torso")
        local eHead = eChar:FindFirstChild("Head")
        if eHRP then table.insert(partsToHit, eHRP) end
        if eTorso then table.insert(partsToHit, eTorso) end
        if eHead then table.insert(partsToHit, eHead) end

        local myHRP = myChar:FindFirstChild("HumanoidRootPart")
        for _, targetPart in ipairs(partsToHit) do
            pcall(function()
                firetouchinterest(touchPart, targetPart, 0)
                firetouchinterest(touchPart, targetPart, 1)
                if myHRP and myHRP ~= touchPart then
                    firetouchinterest(myHRP, targetPart, 0)
                    firetouchinterest(myHRP, targetPart, 1)
                end
            end)
        end
    end

    local hbConn = RunService.Heartbeat:Connect(function(dt)
        if not env.TBD_Config.Running then return end

        local myChar = LocalPlayer.Character
        local myHRP = myChar and myChar:FindFirstChild("HumanoidRootPart")
        local myHum = myChar and myChar:FindFirstChildOfClass("Humanoid")

        -- 1. SPEEDBOOST ANTI-RESET (Funciona mesmo se o jogo travar WalkSpeed em 16)
        if env.TBD_Config.SpeedBoost and myHum and myHRP and myHum.Health > 0 then
            local targetSpd = env.TBD_Config.SpeedValue
            pcall(function() myHum.WalkSpeed = targetSpd end)

            local moveDir = myHum.MoveDirection
            if moveDir.Magnitude > 0.05 and myHum:GetState() ~= Enum.HumanoidStateType.Climbing then
                moveActiveTime = moveActiveTime + dt
                local currentSpd = myHum.WalkSpeed
                local extraSpd = math.max(0, targetSpd - currentSpd)

                if extraSpd < 0.5 and moveActiveTime > 0.18 then
                    local realHoriz = Vector3.new(myHRP.AssemblyLinearVelocity.X, 0, myHRP.AssemblyLinearVelocity.Z).Magnitude
                    if realHoriz < (targetSpd - 2.2) then
                        extraSpd = math.max(0, targetSpd - math.max(16, realHoriz))
                    end
                end

                if extraSpd > 0.5 then
                    local dirUnit = Vector3.new(moveDir.X, 0, moveDir.Z)
                    if dirUnit.Magnitude > 0.01 then
                        dirUnit = dirUnit.Unit
                        local step = dirUnit * (extraSpd * dt)
                        if not CheckObstacleFront(myHRP, dirUnit, step.Magnitude + 2.2) then
                            myHRP.CFrame = myHRP.CFrame + step
                        end
                    end
                end
            else
                moveActiveTime = 0
            end
        else
            moveActiveTime = 0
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
                local sz = env.TBD_Config.HitboxSize

                -- 2. NOVO CORPO (PROXY HITBOX SOLDADO + TRIGGER REAL)
                local proxy = eChar:FindFirstChild("TBD_ProxyBody")
                if env.TBD_Config.ProxyHitbox and not isMate and eHRP then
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
                        proxy.Color = Color3.fromRGB(0, 240, 185)
                        proxy.Size = Vector3.new(sz, sz, sz)
                        proxy.CFrame = eHRP.CFrame
                        pcall(function() proxy.CollisionGroup = eHRP.CollisionGroup end)
                        proxy.Parent = eChar

                        local weld = Instance.new("WeldConstraint")
                        weld.Part0 = eHRP
                        weld.Part1 = proxy
                        weld.Parent = proxy

                        -- Evento de toque no novo corpo aciona passe na hitbox real do inimigo
                        proxy.Touched:Connect(function(hit)
                            local mc = LocalPlayer.Character
                            if mc and hit and hit:IsDescendantOf(mc) and IsBombHolder(LocalPlayer, mc) then
                                local tp = nil
                                local tl = mc:FindFirstChildOfClass("Tool")
                                if tl then tp = tl:FindFirstChild("Handle") or tl:FindFirstChildWhichIsA("BasePart") end
                                FireTouchOnEnemy(mc, eChar, tp or mc:FindFirstChild("HumanoidRootPart"))
                            end
                        end)
                    end
                    proxy.Size = Vector3.new(sz, sz, sz)
                    proxy.Transparency = env.TBD_Config.ShowHitbox and 0.68 or 1

                    if iHaveBomb and myHRP and (myHRP.Position - eHRP.Position).Magnitude <= (sz * 0.72) then
                        if os.clock() - lastTouchFire > 0.05 then
                            lastTouchFire = os.clock()
                            FireTouchOnEnemy(myChar, eChar, touchPart)
                        end
                    end
                elseif proxy then
                    proxy:Destroy()
                end

                -- 3. EXPANDIR HRP REAL (MASSLESS)
                if env.TBD_Config.DirectHRP and not isMate and eHRP then
                    eHRP.Size = Vector3.new(sz, sz, sz)
                    eHRP.Massless = true
                    eHRP.CanCollide = false
                    eHRP.Transparency = env.TBD_Config.ShowHitbox and 0.75 or 1
                elseif eHRP and not env.TBD_Config.DirectHRP and eHRP.Size ~= Vector3.new(2, 2, 1) then
                    eHRP.Size = Vector3.new(2, 2, 1)
                    eHRP.Transparency = 1
                end

                -- 4. ESP AVANCADO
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

    table.insert(Connections, hbConn)
    Notify("Apex Hub v5.0", "Carregado! Use as 3 abas ou o botao ANKLE.")
end, function(err)
    return tostring(err)
end)

if not okMain then
    warn("Erro Apex v5.0: " .. tostring(errMain))
    Notify("Erro no Script", tostring(errMain))
end