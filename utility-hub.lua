-- TIMEBOMB DUELS | APEX ENGINE v6.0 (Motor 60Hz + Multi-LLM AI)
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
local HttpService = game:GetService("HttpService")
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

    -- ==================== LISTA DE MODELOS E APIS ==================== --

    local ModelList = {
        {
            Id = "mimo-v2.6-flash:free",
            Provider = "TokenHarbor",
            Tag = "TOKENHARBOR - FREE",
            Url = "https://tokenharbor.ai/v1/chat/completions",
            ApiKey = "thk_live_34mgJWfbFIVxLtuqGkyXAMDPtY_7qr_8VYP2UKsINMlvzn6wwZemz5s9fhnFrrmx",
        },
        {
            Id = "community/scriptsnsenses-sys/gpt-6-luna:free",
            Provider = "Pollinations",
            Tag = "POLLINATIONS - FREE",
            Url = "https://gen.pollinations.ai/v1/chat/completions",
            ApiKey = "sk_wFTJzeMtd6JRNKagK4C68tEOo6BcBgrx",
        },
        {
            Id = "community/chirag-gamer/gpt-oss-120b",
            Provider = "Pollinations",
            Tag = "POLLINATIONS - LLM",
            Url = "https://gen.pollinations.ai/v1/chat/completions",
            ApiKey = "sk_wFTJzeMtd6JRNKagK4C68tEOo6BcBgrx",
        },
        {
            Id = "gpt-6-luna",
            Provider = "CoArena",
            Tag = "COARENA - LUNA",
            Url = "https://coarena.ai/api/v1/chat/completions",
            ApiKey = "coa_16caada09c8414e36108d6530602d8bb",
        },
        {
            Id = "deepseek-v4-1-flash-1017",
            Provider = "CoArena",
            Tag = "COARENA - DEEPSEEK",
            Url = "https://coarena.ai/api/v1/chat/completions",
            ApiKey = "coa_16caada09c8414e36108d6530602d8bb",
        },
        {
            Id = "gemini-3-8-flash",
            Provider = "CoArena",
            Tag = "COARENA - GEMINI",
            Url = "https://coarena.ai/api/v1/chat/completions",
            ApiKey = "coa_16caada09c8414e36108d6530602d8bb",
        },
    }

    env.TBD_Config = {
        Trigger = false,
        ControlMode = "MOTOR", -- "MOTOR" ou "IA"
        ModelIndex = 1,
        AutoSwitchAI = true,
        ShiftLock = true,
        PassFlick = false,
        AutoAnkle = true,
        AnkleButton = false,
        JumpPlayers = true,
        ArenaFilter = true,
        TeamCheck = true,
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

    -- Funcao HTTP compativel com qualquer executor
    local function GetHttpRequestFunc()
        if type(request) == "function" then return request end
        if type(http_request) == "function" then return http_request end
        if type(syn) == "table" and type(syn.request) == "function" then return syn.request end
        if type(http) == "table" and type(http.request) == "function" then return http.request end
        if type(fluxus) == "table" and type(fluxus.request) == "function" then return fluxus.request end
        return nil
    end
    local HttpReq = GetHttpRequestFunc()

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

        if IsInLobbyState(player) then return false end

        local myTag = GetMatchTag(LocalPlayer)
        local theirTag = GetMatchTag(player)
        if myTag and theirTag and myTag ~= theirTag then return false end

        local diff = eHRP.Position - myHRP.Position
        if diff.Magnitude > 145 or math.abs(diff.Y) > 65 then return false end

        local cached = arenaReachCache[player]
        if not cached or (os.clock() - cached.t > 1.2) then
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

    -- ==================== SENSORES DE MAPA & STEERING ==================== --

    local function GetMapRaycastParams()
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        local ignoreList = {}
        for _, p in ipairs(Players:GetPlayers()) do
            if p.Character then table.insert(ignoreList, p.Character) end
        end
        params.FilterDescendantsInstances = ignoreList
        return params
    end

    local function HasGroundAt(pos, maxDepth)
        local params = GetMapRaycastParams()
        local result = Workspace:Raycast(pos + Vector3.new(0, 2.5, 0), Vector3.new(0, -(maxDepth or 15), 0), params)
        return result ~= nil
    end

    local function CastWallRay(origin, dir, dist)
        local params = GetMapRaycastParams()
        return Workspace:Raycast(origin, dir * dist, params)
    end

    local function CheckObstacleFront(hrp, dir, dist)
        local right = dir:Cross(Vector3.new(0, 1, 0)).Unit
        local offsets = {Vector3.new(0, 0, 0), right * 1.4, -right * 1.4, Vector3.new(0, -1.2, 0)}
        for _, off in ipairs(offsets) do
            local hit = CastWallRay(hrp.Position + off, dir, dist)
            if hit then return true, hit end
        end
        return false, nil
    end

    local function RotateVectorY(vec, deg)
        local rad = math.rad(deg)
        local c = math.cos(rad)
        local s = math.sin(rad)
        return Vector3.new(vec.X * c - vec.Z * s, 0, vec.X * s + vec.Z * c).Unit
    end

    local function FindNearestLadder(myPos, targetPos)
        if targetPos.Y - myPos.Y < 5.0 then return nil end
        local bestTruss, bestDist = nil, 50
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
        local dragStart, startPos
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
                if delta.Magnitude > movedDist then movedDist = delta.Magnitude end
                guiObject.Position = UDim2.new(
                    startPos.X.Scale, startPos.X.Offset + delta.X,
                    startPos.Y.Scale, startPos.Y.Offset + delta.Y
                )
            end
        end)

        table.insert(Connections, bConn)
        table.insert(Connections, uConn)
    end

    -- ==================== INTERFACE NEO-OBSIDIAN + INTRO ==================== --

    local ScreenGui = Instance.new("ScreenGui")
    ScreenGui.Name = "TBD_ApexEngine_V6"
    ScreenGui.ResetOnSpawn = false
    ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    SafeParentGui(ScreenGui)

    -- TELA DE INTRO ANIMADA
    local IntroCard = Instance.new("Frame")
    IntroCard.Parent = ScreenGui
    IntroCard.BackgroundColor3 = Color3.fromRGB(7, 8, 14)
    IntroCard.BackgroundTransparency = 0.08
    IntroCard.Position = UDim2.new(0.5, -145, 0.5, -65)
    IntroCard.Size = UDim2.new(0, 290, 0, 130)

    local IC = Instance.new("UICorner")
    IC.CornerRadius = UDim.new(0, 18)
    IC.Parent = IntroCard

    local IS = Instance.new("UIStroke")
    IS.Color = Color3.fromRGB(0, 240, 255)
    IS.Thickness = 2
    IS.Parent = IntroCard

    local IntroTitle = Instance.new("TextLabel")
    IntroTitle.Parent = IntroCard
    IntroTitle.BackgroundTransparency = 1
    IntroTitle.Position = UDim2.new(0, 0, 0, 22)
    IntroTitle.Size = UDim2.new(1, 0, 0, 34)
    IntroTitle.Font = FontBlack
    IntroTitle.Text = "APEX // TRIGGER"
    IntroTitle.TextColor3 = Color3.fromRGB(0, 240, 255)
    IntroTitle.TextSize = 22

    local IntroSub = Instance.new("TextLabel")
    IntroSub.Parent = IntroCard
    IntroSub.BackgroundTransparency = 1
    IntroSub.Position = UDim2.new(0, 0, 0, 56)
    IntroSub.Size = UDim2.new(1, 0, 0, 20)
    IntroSub.Font = FontBold
    IntroSub.Text = "Iniciando Motor 60Hz..."
    IntroSub.TextColor3 = Color3.fromRGB(215, 220, 240)
    IntroSub.TextSize = 11

    local BarTrack = Instance.new("Frame")
    BarTrack.Parent = IntroCard
    BarTrack.BackgroundColor3 = Color3.fromRGB(22, 25, 38)
    BarTrack.Position = UDim2.new(0.1, 0, 0, 92)
    BarTrack.Size = UDim2.new(0.8, 0, 0, 8)
    local BTC = Instance.new("UICorner")
    BTC.CornerRadius = UDim.new(1, 0)
    BTC.Parent = BarTrack

    local BarFill = Instance.new("Frame")
    BarFill.Parent = BarTrack
    BarFill.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    BarFill.Size = UDim2.new(0, 0, 1, 0)
    local BFC = Instance.new("UICorner")
    BFC.CornerRadius = UDim.new(1, 0)
    BFC.Parent = BarFill

    local BarGrad = Instance.new("UIGradient")
    BarGrad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(0, 240, 255)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 42, 109))
    })
    BarGrad.Parent = BarFill

    -- Botao Flutuante Principal
    local FloatBtn = Instance.new("TextButton")
    FloatBtn.Name = "FloatToggle"
    FloatBtn.Parent = ScreenGui
    FloatBtn.BackgroundColor3 = Color3.fromRGB(10, 12, 20)
    FloatBtn.Position = UDim2.new(0.03, 0, 0.2, 0)
    FloatBtn.Size = UDim2.new(0, 52, 0, 52)
    FloatBtn.AutoButtonColor = false
    FloatBtn.Active = true
    FloatBtn.Visible = false
    FloatBtn.Font = FontBlack
    FloatBtn.Text = "APEX"
    FloatBtn.TextColor3 = Color3.fromRGB(0, 240, 255)
    FloatBtn.TextSize = 12

    local FloatCorner = Instance.new("UICorner")
    FloatCorner.CornerRadius = UDim.new(1, 0)
    FloatCorner.Parent = FloatBtn

    local FloatStroke = Instance.new("UIStroke")
    FloatStroke.Color = Color3.fromRGB(0, 240, 255)
    FloatStroke.Thickness = 2
    FloatStroke.Parent = FloatBtn

    -- Botao Rapido ANKLE
    local AnkleBtn = Instance.new("TextButton")
    AnkleBtn.Name = "AnkleQuickBtn"
    AnkleBtn.Parent = ScreenGui
    AnkleBtn.BackgroundColor3 = Color3.fromRGB(24, 14, 40)
    AnkleBtn.Position = UDim2.new(0.03, 0, 0.34, 0)
    AnkleBtn.Size = UDim2.new(0, 54, 0, 54)
    AnkleBtn.AutoButtonColor = false
    AnkleBtn.Active = true
    AnkleBtn.Visible = false
    AnkleBtn.Font = FontBlack
    AnkleBtn.Text = "ANKLE"
    AnkleBtn.TextColor3 = Color3.fromRGB(190, 125, 255)
    AnkleBtn.TextSize = 11

    local AC = Instance.new("UICorner")
    AC.CornerRadius = UDim.new(1, 0)
    AC.Parent = AnkleBtn

    local AS = Instance.new("UIStroke")
    AS.Color = Color3.fromRGB(155, 70, 255)
    AS.Thickness = 2
    AS.Parent = AnkleBtn

    -- Janela Principal Neo-Obsidian
    local MainFrame = Instance.new("Frame")
    MainFrame.Name = "MainFrame"
    MainFrame.Parent = ScreenGui
    MainFrame.BackgroundColor3 = Color3.fromRGB(7, 8, 13)
    MainFrame.BackgroundTransparency = 0.05
    MainFrame.Position = UDim2.new(0.5, -180, 0.5, -175)
    MainFrame.Size = UDim2.new(0, 360, 0, 350)
    MainFrame.Active = true
    MainFrame.Visible = false
    MainFrame.ClipsDescendants = true

    local MainCorner = Instance.new("UICorner")
    MainCorner.CornerRadius = UDim.new(0, 18)
    MainCorner.Parent = MainFrame

    local MainStroke = Instance.new("UIStroke")
    MainStroke.Color = Color3.fromRGB(0, 210, 235)
    MainStroke.Transparency = 0.55
    MainStroke.Thickness = 1.6
    MainStroke.Parent = MainFrame

    local BgGrad = Instance.new("UIGradient")
    BgGrad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(18, 22, 36)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(7, 8, 13))
    })
    BgGrad.Rotation = 135
    BgGrad.Parent = MainFrame

    -- Cabecalho Glass
    local Header = Instance.new("Frame")
    Header.Parent = MainFrame
    Header.BackgroundColor3 = Color3.fromRGB(14, 17, 28)
    Header.Size = UDim2.new(1, 0, 0, 48)
    Header.Active = true

    local HeaderLine = Instance.new("Frame")
    HeaderLine.Parent = Header
    HeaderLine.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    HeaderLine.BorderSizePixel = 0
    HeaderLine.Position = UDim2.new(0, 0, 1, -2)
    HeaderLine.Size = UDim2.new(1, 0, 0, 2)
    HeaderLine.BackgroundTransparency = 0.35

    local LineGrad = Instance.new("UIGradient")
    LineGrad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(0, 240, 255)),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(122, 40, 255)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 42, 109))
    })
    LineGrad.Parent = HeaderLine

    local Title = Instance.new("TextLabel")
    Title.Parent = Header
    Title.BackgroundTransparency = 1
    Title.Position = UDim2.new(0, 14, 0, 5)
    Title.Size = UDim2.new(0.45, 0, 0, 20)
    Title.Font = FontBlack
    Title.Text = "APEX ENGINE"
    Title.TextColor3 = Color3.fromRGB(255, 255, 255)
    Title.TextSize = 14
    Title.TextXAlignment = Enum.TextXAlignment.Left

    local SubModeLbl = Instance.new("TextLabel")
    SubModeLbl.Parent = Header
    SubModeLbl.BackgroundTransparency = 1
    SubModeLbl.Position = UDim2.new(0, 14, 0, 25)
    SubModeLbl.Size = UDim2.new(0.45, 0, 0, 14)
    SubModeLbl.Font = FontBold
    SubModeLbl.Text = "MODO: MOTOR 60HZ"
    SubModeLbl.TextColor3 = Color3.fromRGB(0, 240, 255)
    SubModeLbl.TextSize = 9
    SubModeLbl.TextXAlignment = Enum.TextXAlignment.Left

    local StatusPill = Instance.new("TextLabel")
    StatusPill.Parent = Header
    StatusPill.BackgroundColor3 = Color3.fromRGB(22, 26, 42)
    StatusPill.Position = UDim2.new(0.46, 0, 0.5, -12)
    StatusPill.Size = UDim2.new(0, 132, 0, 24)
    StatusPill.Font = FontBold
    StatusPill.Text = "TRIGGER: OFF"
    StatusPill.TextColor3 = Color3.fromRGB(160, 175, 200)
    StatusPill.TextSize = 10

    local PillCorner = Instance.new("UICorner")
    PillCorner.CornerRadius = UDim.new(1, 0)
    PillCorner.Parent = StatusPill

    local PillStroke = Instance.new("UIStroke")
    PillStroke.Color = Color3.fromRGB(48, 56, 82)
    PillStroke.Thickness = 1
    PillStroke.Parent = StatusPill

    local MinBtn = Instance.new("TextButton")
    MinBtn.Parent = Header
    MinBtn.BackgroundTransparency = 1
    MinBtn.Position = UDim2.new(1, -38, 0, 0)
    MinBtn.Size = UDim2.new(0, 38, 1, 0)
    MinBtn.Font = FontBold
    MinBtn.Text = "-"
    MinBtn.TextColor3 = Color3.fromRGB(200, 210, 230)
    MinBtn.TextSize = 20

    -- Abas Estilizadas
    local TabBar = Instance.new("Frame")
    TabBar.Parent = MainFrame
    TabBar.BackgroundColor3 = Color3.fromRGB(14, 17, 28)
    TabBar.Position = UDim2.new(0, 12, 0, 56)
    TabBar.Size = UDim2.new(1, -24, 0, 34)

    local TBC = Instance.new("UICorner")
    TBC.CornerRadius = UDim.new(0, 10)
    TBC.Parent = TabBar

    local TabLayout = Instance.new("UIListLayout")
    TabLayout.Parent = TabBar
    TabLayout.FillDirection = Enum.FillDirection.Horizontal
    TabLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    TabLayout.VerticalAlignment = Enum.VerticalAlignment.Center
    TabLayout.Padding = UDim.new(0, 4)

    local PagesFolder = Instance.new("Frame")
    PagesFolder.Parent = MainFrame
    PagesFolder.BackgroundTransparency = 1
    PagesFolder.Position = UDim2.new(0, 12, 0, 96)
    PagesFolder.Size = UDim2.new(1, -24, 1, -106)

    local function CreatePage()
        local sf = Instance.new("ScrollingFrame")
        sf.Parent = PagesFolder
        sf.BackgroundTransparency = 1
        sf.Size = UDim2.new(1, 0, 1, 0)
        sf.CanvasSize = UDim2.new(0, 0, 0, 300)
        sf.ScrollBarThickness = 3
        sf.ScrollBarImageColor3 = Color3.fromRGB(0, 240, 255)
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

    local PageTrigger = CreatePage()
    local PageCombat = CreatePage()
    local PageAI = CreatePage()
    PageTrigger.Visible = true

    local TabButtons = {}
    local function CreateTab(text, targetPage, isActive)
        local btn = Instance.new("TextButton")
        btn.Parent = TabBar
        btn.Size = UDim2.new(0.32, 0, 0.82, 0)
        btn.BackgroundColor3 = isActive and Color3.fromRGB(0, 195, 225) or Color3.fromRGB(20, 24, 38)
        btn.Font = FontBold
        btn.Text = text
        btn.TextColor3 = isActive and Color3.fromRGB(10, 12, 20) or Color3.fromRGB(170, 180, 205)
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
                        BackgroundColor3 = active and Color3.fromRGB(0, 195, 225) or Color3.fromRGB(20, 24, 38),
                        TextColor3 = active and Color3.fromRGB(10, 12, 20) or Color3.fromRGB(170, 180, 205)
                    }):Play()
                end)
            end
        end)
    end

    CreateTab("Trigger & IA", PageTrigger, true)
    CreateTab("Hitbox & Speed", PageCombat, false)
    CreateTab("Modelos & Hub", PageAI, false)

    -- Componentes UI
    local function AddSwitch(parentPage, labelText, subText, defaultVal, callback)
        local card = Instance.new("Frame")
        card.Parent = parentPage
        card.BackgroundColor3 = Color3.fromRGB(16, 19, 30)
        card.Size = UDim2.new(1, -4, 0, 46)

        local cc = Instance.new("UICorner")
        cc.CornerRadius = UDim.new(0, 11)
        cc.Parent = card

        local cs = Instance.new("UIStroke")
        cs.Color = defaultVal and Color3.fromRGB(0, 210, 235) or Color3.fromRGB(34, 40, 62)
        cs.Thickness = 1
        cs.Parent = card

        local lbl = Instance.new("TextLabel")
        lbl.Parent = card
        lbl.BackgroundTransparency = 1
        lbl.Position = UDim2.new(0, 11, 0, 5)
        lbl.Size = UDim2.new(0.74, 0, 0, 18)
        lbl.Font = FontBold
        lbl.Text = labelText
        lbl.TextColor3 = Color3.fromRGB(240, 244, 255)
        lbl.TextSize = 12
        lbl.TextXAlignment = Enum.TextXAlignment.Left

        local sub = Instance.new("TextLabel")
        sub.Parent = card
        sub.BackgroundTransparency = 1
        sub.Position = UDim2.new(0, 11, 0, 23)
        sub.Size = UDim2.new(0.74, 0, 0, 16)
        sub.Font = FontReg
        sub.Text = subText
        sub.TextColor3 = Color3.fromRGB(130, 142, 168)
        sub.TextSize = 10
        sub.TextXAlignment = Enum.TextXAlignment.Left

        local track = Instance.new("TextButton")
        track.Parent = card
        track.Text = ""
        track.AutoButtonColor = false
        track.Position = UDim2.new(1, -54, 0.5, -12)
        track.Size = UDim2.new(0, 44, 0, 24)
        track.BackgroundColor3 = defaultVal and Color3.fromRGB(0, 225, 245) or Color3.fromRGB(40, 46, 68)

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
                TweenService:Create(track, TweenInfo.new(0.14), {
                    BackgroundColor3 = state and Color3.fromRGB(0, 225, 245) or Color3.fromRGB(40, 46, 68)
                }):Play()
                TweenService:Create(knob, TweenInfo.new(0.14), {
                    Position = state and UDim2.new(1, -21, 0.5, -9) or UDim2.new(0, 3, 0.5, -9)
                }):Play()
            end)
            cs.Color = state and Color3.fromRGB(0, 210, 235) or Color3.fromRGB(34, 40, 62)
            callback(state)
        end)
    end

    local function AddStepper(parentPage, labelText, minVal, maxVal, step, defaultVal, callback)
        local card = Instance.new("Frame")
        card.Parent = parentPage
        card.BackgroundColor3 = Color3.fromRGB(16, 19, 30)
        card.Size = UDim2.new(1, -4, 0, 40)

        local cc = Instance.new("UICorner")
        cc.CornerRadius = UDim.new(0, 11)
        cc.Parent = card

        local cs = Instance.new("UIStroke")
        cs.Color = Color3.fromRGB(34, 40, 62)
        cs.Thickness = 1
        cs.Parent = card

        local lbl = Instance.new("TextLabel")
        lbl.Parent = card
        lbl.BackgroundTransparency = 1
        lbl.Position = UDim2.new(0, 11, 0, 0)
        lbl.Size = UDim2.new(0.5, 0, 1, 0)
        lbl.Font = FontBold
        lbl.Text = labelText
        lbl.TextColor3 = Color3.fromRGB(220, 228, 245)
        lbl.TextSize = 11
        lbl.TextXAlignment = Enum.TextXAlignment.Left

        local valLbl = Instance.new("TextLabel")
        valLbl.Parent = card
        valLbl.BackgroundTransparency = 1
        valLbl.Position = UDim2.new(1, -80, 0, 0)
        valLbl.Size = UDim2.new(0, 38, 1, 0)
        valLbl.Font = FontBlack
        valLbl.Text = tostring(defaultVal)
        valLbl.TextColor3 = Color3.fromRGB(0, 240, 255)
        valLbl.TextSize = 12

        local function makeStepBtn(txt, pos)
            local b = Instance.new("TextButton")
            b.Parent = card
            b.BackgroundColor3 = Color3.fromRGB(28, 34, 54)
            b.Position = pos
            b.Size = UDim2.new(0, 28, 0, 26)
            b.Font = FontBold
            b.Text = txt
            b.TextColor3 = Color3.fromRGB(255, 255, 255)
            b.TextSize = 14
            local bc = Instance.new("UICorner")
            bc.CornerRadius = UDim.new(0, 7)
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

    -- Seletor de Modo (MOTOR vs IA)
    local ModeCard = Instance.new("Frame")
    ModeCard.Parent = PageTrigger
    ModeCard.BackgroundColor3 = Color3.fromRGB(16, 19, 30)
    ModeCard.Size = UDim2.new(1, -4, 0, 44)
    local MC = Instance.new("UICorner")
    MC.CornerRadius = UDim.new(0, 11)
    MC.Parent = ModeCard
    local MS = Instance.new("UIStroke")
    MS.Color = Color3.fromRGB(122, 40, 255)
    MS.Transparency = 0.4
    MS.Parent = ModeCard

    local BtnMotorMode = Instance.new("TextButton")
    BtnMotorMode.Parent = ModeCard
    BtnMotorMode.Position = UDim2.new(0, 6, 0.5, -15)
    BtnMotorMode.Size = UDim2.new(0.47, 0, 0, 30)
    BtnMotorMode.BackgroundColor3 = Color3.fromRGB(0, 200, 230)
    BtnMotorMode.Font = FontBlack
    BtnMotorMode.Text = "MOTOR (0ms)"
    BtnMotorMode.TextColor3 = Color3.fromRGB(8, 10, 16)
    BtnMotorMode.TextSize = 11
    local BMC = Instance.new("UICorner")
    BMC.CornerRadius = UDim.new(0, 8)
    BMC.Parent = BtnMotorMode

    local BtnAIMode = Instance.new("TextButton")
    BtnAIMode.Parent = ModeCard
    BtnAIMode.Position = UDim2.new(0.51, 0, 0.5, -15)
    BtnAIMode.Size = UDim2.new(0.47, 0, 0, 30)
    BtnAIMode.BackgroundColor3 = Color3.fromRGB(26, 30, 48)
    BtnAIMode.Font = FontBlack
    BtnAIMode.Text = "IA + MOTOR (LLM)"
    BtnAIMode.TextColor3 = Color3.fromRGB(185, 190, 220)
    BtnAIMode.TextSize = 11
    local BAC = Instance.new("UICorner")
    BAC.CornerRadius = UDim.new(0, 8)
    BAC.Parent = BtnAIMode

    local function UpdateModeButtons(mode)
        env.TBD_Config.ControlMode = mode
        local isMotor = (mode == "MOTOR")
        BtnMotorMode.BackgroundColor3 = isMotor and Color3.fromRGB(0, 200, 230) or Color3.fromRGB(26, 30, 48)
        BtnMotorMode.TextColor3 = isMotor and Color3.fromRGB(8, 10, 16) or Color3.fromRGB(185, 190, 220)
        BtnAIMode.BackgroundColor3 = (not isMotor) and Color3.fromRGB(130, 60, 255) or Color3.fromRGB(26, 30, 48)
        BtnAIMode.TextColor3 = (not isMotor) and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(185, 190, 220)
        SubModeLbl.Text = isMotor and "MODO: MOTOR 60HZ" or ("MODO: IA (" .. ModelList[env.TBD_Config.ModelIndex].Provider .. ")")
        SubModeLbl.TextColor3 = isMotor and Color3.fromRGB(0, 240, 255) or Color3.fromRGB(185, 120, 255)
    end

    BtnMotorMode.MouseButton1Click:Connect(function() UpdateModeButtons("MOTOR") end)
    BtnAIMode.MouseButton1Click:Connect(function() UpdateModeButtons("IA") end)

    -- ==================== CONTEUDO DAS ABAS ==================== --

    AddSwitch(PageTrigger, "Trigger (Agressivo)", "Motor continuo 60Hz sem paradinhas", false, function(v)
        env.TBD_Config.Trigger = v
        if not v then
            StatusPill.Text = "TRIGGER: OFF"
            StatusPill.TextColor3 = Color3.fromRGB(160, 175, 200)
            local c = LocalPlayer.Character
            local h = c and c:FindFirstChildOfClass("Humanoid")
            if h then
                h.AutoRotate = true
                h:Move(Vector3.zero, false)
            end
        end
    end)

    AddSwitch(PageTrigger, "ShiftLock Dinamico", "Trava postura do corpo (sem prender camera)", true, function(v)
        env.TBD_Config.ShiftLock = v
        if not v then
            local c = LocalPlayer.Character
            local h = c and c:FindFirstChildOfClass("Humanoid")
            if h then h.AutoRotate = true end
        end
    end)

    AddSwitch(PageTrigger, "Flick de Passe (Snap)", "Giro rapido do corpo para passar bomba", false, function(v)
        env.TBD_Config.PassFlick = v
    end)

    AddSwitch(PageTrigger, "Auto Ankle-Break", "Corte brusco de fuga quando perseguido", true, function(v)
        env.TBD_Config.AutoAnkle = v
    end)

    AddSwitch(PageTrigger, "Botao ANKLE na Tela", "Botao roxo para quebrar tornozelo manual", false, function(v)
        env.TBD_Config.AnkleButton = v
        AnkleBtn.Visible = v
    end)

    AddSwitch(PageTrigger, "Pular Players & Apenas Arena", "Salta bloqueios e ignora lobby/fora", true, function(v)
        env.TBD_Config.JumpPlayers = v
        env.TBD_Config.ArenaFilter = v
    end)

    AddSwitch(PageTrigger, "Ignorar Equipe (Team Check)", "Nao foca aliados em modo de time", true, function(v)
        env.TBD_Config.TeamCheck = v
    end)

    -- ABA 2: HITBOX & SPEED
    AddSwitch(PageCombat, "Novo Corpo (Proxy + Trigger)", "Cria corpo soldado com disparo de toque", false, function(v)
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

    AddSwitch(PageCombat, "Mostrar Caixa da Hitbox", "Exibe ForceField ciano ao redor dos alvos", true, function(v)
        env.TBD_Config.ShowHitbox = v
    end)

    AddStepper(PageCombat, "Tamanho da Hitbox", 3, 22, 0.5, 7.5, function(v)
        env.TBD_Config.HitboxSize = v
    end)

    AddSwitch(PageCombat, "SpeedBoost Anti-Reset", "Forca velocidade mesmo se o jogo travar", false, function(v)
        env.TBD_Config.SpeedBoost = v
        if not v then
            local c = LocalPlayer.Character
            local h = c and c:FindFirstChildOfClass("Humanoid")
            if h then pcall(function() h.WalkSpeed = 16 end) end
        end
    end)

    AddStepper(PageCombat, "Velocidade (Speed)", 16, 38, 1, 23, function(v)
        env.TBD_Config.SpeedValue = v
    end)

    -- ABA 3: MODELOS & VISUAL
    local ModelCard = Instance.new("Frame")
    ModelCard.Parent = PageAI
    ModelCard.BackgroundColor3 = Color3.fromRGB(16, 19, 30)
    ModelCard.Size = UDim2.new(1, -4, 0, 74)
    local MdC = Instance.new("UICorner")
    MdC.CornerRadius = UDim.new(0, 11)
    MdC.Parent = ModelCard
    local MdS = Instance.new("UIStroke")
    MdS.Color = Color3.fromRGB(130, 60, 255)
    MdS.Thickness = 1
    MdS.Parent = ModelCard

    local ModelTagLbl = Instance.new("TextLabel")
    ModelTagLbl.Parent = ModelCard
    ModelTagLbl.BackgroundTransparency = 1
    ModelTagLbl.Position = UDim2.new(0, 10, 0, 6)
    ModelTagLbl.Size = UDim2.new(0.7, 0, 0, 16)
    ModelTagLbl.Font = FontBlack
    ModelTagLbl.Text = ModelList[1].Tag
    ModelTagLbl.TextColor3 = Color3.fromRGB(185, 120, 255)
    ModelTagLbl.TextSize = 10
    ModelTagLbl.TextXAlignment = Enum.TextXAlignment.Left

    local ModelIdLbl = Instance.new("TextLabel")
    ModelIdLbl.Parent = ModelCard
    ModelIdLbl.BackgroundTransparency = 1
    ModelIdLbl.Position = UDim2.new(0, 10, 0, 23)
    ModelIdLbl.Size = UDim2.new(0.9, 0, 0, 18)
    ModelIdLbl.Font = FontBold
    ModelIdLbl.Text = ModelList[1].Id
    ModelIdLbl.TextColor3 = Color3.fromRGB(240, 244, 255)
    ModelIdLbl.TextSize = 11
    ModelIdLbl.TextXAlignment = Enum.TextXAlignment.Left
    ModelIdLbl.TextTruncate = Enum.TextTruncate.AtEnd

    local AIStatusLbl = Instance.new("TextLabel")
    AIStatusLbl.Parent = ModelCard
    AIStatusLbl.BackgroundTransparency = 1
    AIStatusLbl.Position = UDim2.new(0, 10, 0, 46)
    AIStatusLbl.Size = UDim2.new(0.65, 0, 0, 18)
    AIStatusLbl.Font = FontReg
    AIStatusLbl.Text = "Status: Pronta para consulta"
    AIStatusLbl.TextColor3 = Color3.fromRGB(140, 230, 180)
    AIStatusLbl.TextSize = 10
    AIStatusLbl.TextXAlignment = Enum.TextXAlignment.Left

    local NextModelBtn = Instance.new("TextButton")
    NextModelBtn.Parent = ModelCard
    NextModelBtn.BackgroundColor3 = Color3.fromRGB(36, 40, 64)
    NextModelBtn.Position = UDim2.new(1, -86, 0, 42)
    NextModelBtn.Size = UDim2.new(0, 76, 0, 24)
    NextModelBtn.Font = FontBold
    NextModelBtn.Text = "Trocar IA >"
    NextModelBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    NextModelBtn.TextSize = 10
    local NMC = Instance.new("UICorner")
    NMC.CornerRadius = UDim.new(0, 6)
    NMC.Parent = NextModelBtn

    local function RefreshModelUI()
        local m = ModelList[env.TBD_Config.ModelIndex]
        ModelTagLbl.Text = m.Tag
        ModelIdLbl.Text = m.Id
        if env.TBD_Config.ControlMode == "IA" then
            SubModeLbl.Text = "MODO: IA (" .. m.Provider .. ")"
        end
    end

    NextModelBtn.MouseButton1Click:Connect(function()
        env.TBD_Config.ModelIndex = (env.TBD_Config.ModelIndex % #ModelList) + 1
        RefreshModelUI()
        AIStatusLbl.Text = "Status: Modelo alterado"
        AIStatusLbl.TextColor3 = Color3.fromRGB(0, 240, 255)
    end)

    AddSwitch(PageAI, "Troca Automatica se Falhar", "Alterna para proxima API em erro/timeout", true, function(v)
        env.TBD_Config.AutoSwitchAI = v
    end)

    AddSwitch(PageAI, "ESP Avancado (Highlight)", "Vermelho: Bomba | Ciano: Alvo | Verde: Time", false, function(v)
        env.TBD_Config.ESP = v
    end)

    local UnloadBtn = Instance.new("TextButton")
    UnloadBtn.Parent = PageAI
    UnloadBtn.BackgroundColor3 = Color3.fromRGB(65, 18, 32)
    UnloadBtn.Size = UDim2.new(1, -4, 0, 40)
    UnloadBtn.Font = FontBlack
    UnloadBtn.Text = "[X] DESCARREGAR HUB (UNLOAD)"
    UnloadBtn.TextColor3 = Color3.fromRGB(255, 110, 140)
    UnloadBtn.TextSize = 11
    local Uc = Instance.new("UICorner")
    Uc.CornerRadius = UDim.new(0, 11)
    Uc.Parent = UnloadBtn

    -- Minimizar & Arrastar
    local isOpen = true
    local function ToggleMenu()
        isOpen = not isOpen
        MainFrame.Visible = isOpen
        local cor = isOpen and Color3.fromRGB(0, 240, 255) or Color3.fromRGB(255, 42, 109)
        FloatStroke.Color = cor
        FloatBtn.TextColor3 = cor
    end

    MakeDraggable(FloatBtn, FloatBtn, ToggleMenu)
    MakeDraggable(MainFrame, Header, nil)
    MinBtn.MouseButton1Click:Connect(ToggleMenu)

    -- ==================== ANKLE BREAK & UNLOAD ==================== --

    local ankleBusyUntil = 0
    local ankleTargetDir = nil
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
            chaseDir = hum.MoveDirection.Magnitude > 0.1 and hum.MoveDirection.Unit or hrp.CFrame.LookVector
        end

        local right = chaseDir:Cross(Vector3.new(0, 1, 0)).Unit
        local left = -right
        local rightClear = HasGroundAt(myPos + right * 9, 14) and not CheckObstacleFront(hrp, right, 5)
        local leftClear = HasGroundAt(myPos + left * 9, 14) and not CheckObstacleFront(hrp, left, 5)

        local chosenSide = right
        if holderHRP then
            local hVel = holderHRP.AssemblyLinearVelocity or Vector3.new(0, 0, 0)
            if Vector3.new(hVel.X, 0, hVel.Z):Dot(right) > 0 then
                chosenSide = leftClear and left or (rightClear and right or -chaseDir)
            else
                chosenSide = rightClear and right or (leftClear and left or -chaseDir)
            end
        else
            chosenSide = rightClear and right or (leftClear and left or -chaseDir)
        end

        local cutDir = (chosenSide * 0.85 - chaseDir * 0.45).Unit
        hrp.CFrame = CFrame.lookAt(myPos, Vector3.new(myPos.X + cutDir.X, myPos.Y, myPos.Z + cutDir.Z))
        hum.Jump = true

        ankleTargetDir = cutDir
        ankleBusyUntil = os.clock() + 0.34
        lastAnkleTime = os.clock()
    end

    MakeDraggable(AnkleBtn, AnkleBtn, function()
        local char = LocalPlayer.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        local nearestHolder, minDist = nil, 30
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
            if h then
                pcall(function()
                    h.WalkSpeed = 16
                    h.AutoRotate = true
                    h:Move(Vector3.zero, false)
                end)
            end
        end
        pcall(function() ScreenGui:Destroy() end)
        env.TBD_Unload = nil
    end

    env.TBD_Unload = CleanupAll
    UnloadBtn.MouseButton1Click:Connect(CleanupAll)

    -- ==================== THREAD 1: IA TATICA (LLM API COM AUTO-TROCA) ==================== --

    local sharedAIState = {
        HaveBomb = false,
        TargetDist = 999,
        HolderDist = 999,
        Directive = "RUSH" -- RUSH, FLANK_L, FLANK_R, KITE, ANKLE
    }

    task.spawn(function()
        while env.TBD_Config.Running do
            task.wait(1.4)
            if env.TBD_Config.Trigger and env.TBD_Config.ControlMode == "IA" then
                if not HttpReq then
                    AIStatusLbl.Text = "Executor sem HTTP -> Usando Motor"
                    AIStatusLbl.TextColor3 = Color3.fromRGB(255, 180, 70)
                else
                    local m = ModelList[env.TBD_Config.ModelIndex]
                    local prompt = string.format(
                        "Timebomb Duels state: haveBomb=%s, targetDist=%.1f, threatDist=%.1f. Reply ONLY ONE WORD: RUSH, FLANK_L, FLANK_R, KITE, or ANKLE.",
                        tostring(sharedAIState.HaveBomb),
                        sharedAIState.TargetDist,
                        sharedAIState.HolderDist
                    )

                    local payload = HttpService:JSONEncode({
                        model = m.Id,
                        messages = {
                            {role = "system", content = "You are a competitive Timebomb Duels tactical selector. Output strictly one directive word."},
                            {role = "user", content = prompt}
                        },
                        max_tokens = 12,
                        temperature = 0.2
                    })

                    local ok, res = pcall(function()
                        return HttpReq({
                            Url = m.Url,
                            Method = "POST",
                            Headers = {
                                ["Content-Type"] = "application/json",
                                ["Authorization"] = "Bearer " .. m.ApiKey
                            },
                            Body = payload
                        })
                    end)

                    local parsedOk = false
                    if ok and res and res.StatusCode and res.StatusCode >= 200 and res.StatusCode < 300 and res.Body then
                        local decOk, data = pcall(function()
                            return HttpService:JSONDecode(res.Body)
                        end)
                        if decOk and data and data.choices and data.choices[1] and data.choices[1].message and data.choices[1].message.content then
                            local txt = string.upper(tostring(data.choices[1].message.content))
                            for _, cmd in ipairs({"FLANK_L", "FLANK_R", "ANKLE", "KITE", "RUSH"}) do
                                if string.find(txt, cmd, 1, true) then
                                    sharedAIState.Directive = cmd
                                    parsedOk = true
                                    break
                                end
                            end
                        end
                    end

                    if parsedOk then
                        AIStatusLbl.Text = m.Provider .. " -> " .. sharedAIState.Directive
                        AIStatusLbl.TextColor3 = Color3.fromRGB(100, 245, 175)
                    else
                        local code = (ok and res and res.StatusCode) or "ERR"
                        if env.TBD_Config.AutoSwitchAI then
                            env.TBD_Config.ModelIndex = (env.TBD_Config.ModelIndex % #ModelList) + 1
                            RefreshModelUI()
                            AIStatusLbl.Text = "Erro (" .. tostring(code) .. ") -> Trocou p/ " .. ModelList[env.TBD_Config.ModelIndex].Provider
                            AIStatusLbl.TextColor3 = Color3.fromRGB(255, 165, 80)
                        else
                            AIStatusLbl.Text = "Erro API (" .. tostring(code) .. ")"
                            AIStatusLbl.TextColor3 = Color3.fromRGB(255, 95, 110)
                        end
                    end
                end
            end
        end
    end)

    -- ==================== THREAD 2: ROTA ASSINCRONA (ZERO PARADINHA) ==================== --

    local sharedTarget = {
        GoalPos = nil,
        TargetHRP = nil,
        HolderHRP = nil,
        Dist = 999,
        HaveBomb = false,
        IsFlee = false,
        Waypoints = nil,
        WpIndex = 2
    }

    task.spawn(function()
        while env.TBD_Config.Running do
            task.wait(0.16)
            if env.TBD_Config.Trigger then
                pcall(function()
                    local char = LocalPlayer.Character
                    local hrp = char and char:FindFirstChild("HumanoidRootPart")
                    local hum = char and char:FindFirstChildOfClass("Humanoid")
                    if not hrp or not hum or hum.Health <= 0 then
                        sharedTarget.GoalPos = nil
                        return
                    end

                    local iHaveBomb = IsBombHolder(LocalPlayer, char)
                    sharedTarget.HaveBomb = iHaveBomb
                    sharedAIState.HaveBomb = iHaveBomb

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

                        sharedTarget.TargetHRP = bestTarget
                        sharedTarget.HolderHRP = nil
                        sharedTarget.IsFlee = false
                        sharedTarget.Dist = minDist
                        sharedAIState.TargetDist = minDist

                        if bestTarget then
                            StatusPill.Text = "CACANDO (" .. math.floor(minDist) .. "m)"
                            StatusPill.TextColor3 = Color3.fromRGB(255, 70, 120)
                            local vel = bestTarget.AssemblyLinearVelocity or Vector3.zero
                            local predPos = bestTarget.Position + (vel * 0.14)

                            if env.TBD_Config.ControlMode == "IA" and minDist > 12 then
                                local toT = Vector3.new(predPos.X - hrp.Position.X, 0, predPos.Z - hrp.Position.Z)
                                if toT.Magnitude > 0.1 then
                                    local right = toT.Unit:Cross(Vector3.new(0, 1, 0)).Unit
                                    if sharedAIState.Directive == "FLANK_L" then
                                        predPos = predPos - right * 5.5
                                    elseif sharedAIState.Directive == "FLANK_R" then
                                        predPos = predPos + right * 5.5
                                    end
                                end
                            end
                            sharedTarget.GoalPos = predPos
                        else
                            StatusPill.Text = "SEM ALVOS"
                            StatusPill.TextColor3 = Color3.fromRGB(160, 175, 200)
                            sharedTarget.GoalPos = nil
                        end
                    else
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

                        sharedTarget.TargetHRP = nil
                        sharedTarget.HolderHRP = holderHRP
                        sharedTarget.IsFlee = true
                        sharedTarget.Dist = holderDist
                        sharedAIState.HolderDist = holderDist

                        if holderHRP and holderDist < 50 then
                            StatusPill.Text = "FUGINDO (" .. math.floor(holderDist) .. "m)"
                            StatusPill.TextColor3 = Color3.fromRGB(0, 240, 255)
                            local away = Vector3.new(hrp.Position.X - holderHRP.Position.X, 0, hrp.Position.Z - holderHRP.Position.Z)
                            local escDir = away.Magnitude > 0.1 and away.Unit or Vector3.new(1, 0, 0)
                            sharedTarget.GoalPos = hrp.Position + escDir * 24
                        elseif holderHRP then
                            StatusPill.Text = "SEGURO"
                            StatusPill.TextColor3 = Color3.fromRGB(100, 245, 165)
                            sharedTarget.GoalPos = nil
                        else
                            StatusPill.Text = "AGUARDANDO"
                            StatusPill.TextColor3 = Color3.fromRGB(220, 200, 110)
                            sharedTarget.GoalPos = nil
                        end
                    end

                    -- Pathfinding separado para nao travar movimento nem quebrar escadas
                    if sharedTarget.GoalPos and hum:GetState() ~= Enum.HumanoidStateType.Climbing then
                        local diff = sharedTarget.GoalPos - hrp.Position
                        local wallBlocked = false
                        if diff.Magnitude > 0.5 then
                            local flat = Vector3.new(diff.X, 0, diff.Z)
                            if flat.Magnitude > 0.5 then
                                wallBlocked = CheckObstacleFront(hrp, flat.Unit, 6.5)
                            end
                        end

                        if diff.Magnitude > 14 or math.abs(diff.Y) > 4.5 or wallBlocked then
                            local path = PathfindingService:CreatePath({
                                AgentRadius = 2.4,
                                AgentHeight = 5,
                                AgentCanJump = true,
                                AgentCanClimb = true,
                                WaypointSpacing = 3.5,
                                Costs = { Climb = 1 }
                            })
                            local ok = pcall(function()
                                path:ComputeAsync(hrp.Position, sharedTarget.GoalPos)
                            end)
                            if (not ok or path.Status ~= Enum.PathStatus.Success) and (sharedTarget.GoalPos.Y - hrp.Position.Y > 5) then
                                local ladder = FindNearestLadder(hrp.Position, sharedTarget.GoalPos)
                                if ladder then
                                    ok = pcall(function() path:ComputeAsync(hrp.Position, ladder.Position) end)
                                end
                            end
                            if ok and path.Status == Enum.PathStatus.Success then
                                sharedTarget.Waypoints = path:GetWaypoints()
                                sharedTarget.WpIndex = 2
                            else
                                sharedTarget.Waypoints = nil
                            end
                        else
                            sharedTarget.Waypoints = nil
                        end
                    end
                end)
            else
                sharedTarget.GoalPos = nil
                sharedTarget.Waypoints = nil
            end
        end
    end)

    -- ==================== THREAD 3: MOTOR 60HZ + FLICK + HITBOX + ESP ==================== --

    local hasFireTouch = (type(firetouchinterest) == "function")
    local moveActiveTime = 0
    local lastTouchFire = 0
    local lastFlickTime = 0
    local flickSpinUntil = 0
    local stuckCheckTime = 0
    local lastCheckPos = nil
    local stuckEscapeUntil = 0
    local stuckEscapeDir = nil

    local candidateAngles = {0, 24, -24, 52, -52, 85, -85, 120, -120}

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

        -- 1. MOTOR CONTINUO DE MOVIMENTO (60HZ SEM PARADINHAS)
        if env.TBD_Config.Trigger and myHRP and myHum and myHum.Health > 0 then
            local myPos = myHRP.Position
            local humState = myHum:GetState()

            -- Auto Ankle Break (por proximidade ou diretiva da IA)
            if sharedTarget.IsFlee and sharedTarget.HolderHRP then
                local wantAnkle = (sharedTarget.Dist < 13.5 and env.TBD_Config.AutoAnkle) or (env.TBD_Config.ControlMode == "IA" and sharedAIState.Directive == "ANKLE" and sharedTarget.Dist < 20)
                if wantAnkle and (os.clock() - lastAnkleTime > 1.3) then
                    TriggerAnkleBreak(sharedTarget.HolderHRP)
                end
            end

            local finalMoveDir = nil

            if os.clock() < ankleBusyUntil and ankleTargetDir then
                finalMoveDir = ankleTargetDir
            elseif os.clock() < stuckEscapeUntil and stuckEscapeDir then
                finalMoveDir = stuckEscapeDir
            elseif sharedTarget.GoalPos then
                local activeDest = sharedTarget.GoalPos

                -- Se estiver escalando escada (TrussPart)
                if humState == Enum.HumanoidStateType.Climbing then
                    if sharedTarget.Waypoints and sharedTarget.Waypoints[sharedTarget.WpIndex] then
                        local wp = sharedTarget.Waypoints[sharedTarget.WpIndex]
                        if (wp.Position - myPos).Magnitude < 3.6 and sharedTarget.Waypoints[sharedTarget.WpIndex + 1] then
                            sharedTarget.WpIndex = sharedTarget.WpIndex + 1
                            wp = sharedTarget.Waypoints[sharedTarget.WpIndex]
                        end
                        activeDest = wp.Position
                        if wp.Position.Y <= myPos.Y + 1.5 and (Vector3.new(wp.Position.X, 0, wp.Position.Z) - Vector3.new(myPos.X, 0, myPos.Z)).Magnitude < 4 then
                            myHum.Jump = true
                        end
                    end
                    local flatClimb = Vector3.new(activeDest.X - myPos.X, 0, activeDest.Z - myPos.Z)
                    finalMoveDir = flatClimb.Magnitude > 0.1 and flatClimb.Unit or myHRP.CFrame.LookVector
                else
                    -- Segue Waypoints sem esperar MoveToFinished
                    if sharedTarget.Waypoints and sharedTarget.Waypoints[sharedTarget.WpIndex] then
                        local wp = sharedTarget.Waypoints[sharedTarget.WpIndex]
                        local dWp = (Vector3.new(wp.Position.X, 0, wp.Position.Z) - Vector3.new(myPos.X, 0, myPos.Z)).Magnitude
                        if dWp < 4.0 and math.abs(wp.Position.Y - myPos.Y) < 4.5 then
                            sharedTarget.WpIndex = sharedTarget.WpIndex + 1
                            wp = sharedTarget.Waypoints[sharedTarget.WpIndex]
                        end
                        if wp then
                            if wp.Action == Enum.PathWaypointAction.Jump then
                                myHum.Jump = true
                            end
                            activeDest = wp.Position
                        end
                    end

                    local flatToGoal = Vector3.new(activeDest.X - myPos.X, 0, activeDest.Z - myPos.Z)
                    if flatToGoal.Magnitude > 0.4 then
                        local idealDir = flatToGoal.Unit

                        -- Leque de 9 sensores: desliza em volta de paredes e evita buracos antes de bater!
                        local bestScore = -999
                        local bestDir = nil

                        for _, deg in ipairs(candidateAngles) do
                            local cand = (deg == 0) and idealDir or RotateVectorY(idealDir, deg)
                            local blocked = CheckObstacleFront(myHRP, cand, 5.2)
                            local groundOk = HasGroundAt(myPos + cand * 5.2, 14)

                            if not blocked and groundOk then
                                local score = cand:Dot(idealDir)
                                if score > bestScore then
                                    bestScore = score
                                    bestDir = cand
                                end
                            end
                        end

                        if bestDir then
                            finalMoveDir = bestDir
                        else
                            -- Verifica se e buraco pulavel na fuga de emergencia ou mureta baixa
                            local groundAcross = HasGroundAt(myPos + idealDir * 13, 14)
                            local highWall = CastWallRay(myPos + Vector3.new(0, 3.2, 0), idealDir, 5.2)
                            if (sharedTarget.IsFlee and sharedTarget.Dist < 22 and groundAcross) or (not highWall and HasGroundAt(myPos + idealDir * 5.2, 14)) then
                                myHum.Jump = true
                                finalMoveDir = idealDir
                            else
                                finalMoveDir = -idealDir
                            end
                        end
                    end
                end
            end

            if finalMoveDir then
                -- Pular por cima de jogador bloqueando a linha frontal
                if env.TBD_Config.JumpPlayers and humState ~= Enum.HumanoidStateType.Climbing then
                    for _, p in ipairs(Players:GetPlayers()) do
                        if p ~= LocalPlayer and p.Character then
                            local oHRP = p.Character:FindFirstChild("HumanoidRootPart")
                            if oHRP and oHRP ~= sharedTarget.TargetHRP then
                                local dVec = Vector3.new(oHRP.Position.X - myPos.X, 0, oHRP.Position.Z - myPos.Z)
                                if dVec.Magnitude > 0.5 and dVec.Magnitude < 5.5 and math.abs(oHRP.Position.Y - myPos.Y) < 4.5 then
                                    if dVec.Unit:Dot(finalMoveDir) > 0.65 then
                                        myHum.Jump = true
                                        break
                                    end
                                end
                            end
                        end
                    end
                end

                -- Detector de travamento (backup)
                if not lastCheckPos then
                    lastCheckPos = myPos
                    stuckCheckTime = os.clock()
                elseif os.clock() - stuckCheckTime > 0.35 then
                    local moved = (myPos - lastCheckPos).Magnitude
                    lastCheckPos = myPos
                    stuckCheckTime = os.clock()
                    if moved < 1.1 and humState ~= Enum.HumanoidStateType.Climbing then
                        myHum.Jump = true
                        local perp = RotateVectorY(finalMoveDir, (math.random() > 0.5) and 95 or -95)
                        stuckEscapeDir = perp
                        stuckEscapeUntil = os.clock() + 0.28
                        finalMoveDir = perp
                    end
                end

                -- Movimento continuo instantaneo (sem paradas)
                myHum:Move(finalMoveDir, false)

                -- ShiftLock Dinamico (apenas personagem, sem tocar na camera)
                if env.TBD_Config.ShiftLock and humState ~= Enum.HumanoidStateType.Climbing then
                    myHum.AutoRotate = false
                    local lookDir = finalMoveDir
                    if sharedTarget.HaveBomb and sharedTarget.TargetHRP then
                        local tDir = Vector3.new(sharedTarget.TargetHRP.Position.X - myPos.X, 0, sharedTarget.TargetHRP.Position.Z - myPos.Z)
                        if tDir.Magnitude > 0.2 then lookDir = tDir.Unit end
                    elseif sharedTarget.IsFlee and sharedTarget.HolderHRP and sharedTarget.Dist < 19 then
                        -- Em distancia curta de fuga, postura ShiftLock olhando de lado/ameaca como player real
                        local hDir = Vector3.new(sharedTarget.HolderHRP.Position.X - myPos.X, 0, sharedTarget.HolderHRP.Position.Z - myPos.Z)
                        if hDir.Magnitude > 0.2 then lookDir = hDir.Unit end
                    end

                    -- Flick de Passe rapido (snap-twist no personagem, NAO na camera)
                    if env.TBD_Config.PassFlick and sharedTarget.HaveBomb and sharedTarget.TargetHRP and sharedTarget.Dist <= 9.5 then
                        if os.clock() - lastFlickTime > 0.4 then
                            lastFlickTime = os.clock()
                            flickSpinUntil = os.clock() + 0.1
                        end
                    end

                    if os.clock() < flickSpinUntil and sharedTarget.TargetHRP then
                        local snapDir = RotateVectorY(lookDir, (math.sin(os.clock() * 60) >= 0) and 28 or -28)
                        myHRP.CFrame = CFrame.lookAt(myPos, myPos + snapDir)
                    else
                        local targetCF = CFrame.lookAt(myPos, myPos + lookDir)
                        myHRP.CFrame = myHRP.CFrame:Lerp(targetCF, 0.45)
                    end
                else
                    myHum.AutoRotate = true
                end
            else
                myHum:Move(Vector3.zero, false)
                myHum.AutoRotate = true
            end
        end

        -- 2. SPEEDBOOST ANTI-RESET (CFrame Guard)
        if env.TBD_Config.SpeedBoost and myHum and myHRP and myHum.Health > 0 then
            local targetSpd = env.TBD_Config.SpeedValue
            pcall(function() myHum.WalkSpeed = targetSpd end)

            local moveDir = myHum.MoveDirection
            if moveDir.Magnitude > 0.05 and myHum:GetState() ~= Enum.HumanoidStateType.Climbing then
                moveActiveTime = moveActiveTime + dt
                local currentSpd = myHum.WalkSpeed
                local extraSpd = math.max(0, targetSpd - currentSpd)

                if extraSpd < 0.5 and moveActiveTime > 0.16 then
                    local realHoriz = Vector3.new(myHRP.AssemblyLinearVelocity.X, 0, myHRP.AssemblyLinearVelocity.Z).Magnitude
                    if realHoriz < (targetSpd - 2.0) then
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

        -- 3. PROXY HITBOX, HRP EXPANDER E ESP
        local iHaveBomb = IsBombHolder(LocalPlayer, myChar)
        local touchPart = nil
        if myChar then
            local tool = myChar:FindFirstChildOfClass("Tool")
            if tool then
                touchPart = tool:FindFirstChild("Handle") or tool:FindFirstChildWhichIsA("BasePart")
            end
            if not touchPart then touchPart = myHRP end
        end

        for _, player in ipairs(Players:GetPlayers()) do
            if player ~= LocalPlayer and player.Character then
                local eChar = player.Character
                local eHRP = eChar:FindFirstChild("HumanoidRootPart")
                local isMate = IsTeammate(player)
                local sz = env.TBD_Config.HitboxSize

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
                        proxy.Color = Color3.fromRGB(0, 240, 255)
                        proxy.Size = Vector3.new(sz, sz, sz)
                        proxy.CFrame = eHRP.CFrame
                        pcall(function() proxy.CollisionGroup = eHRP.CollisionGroup end)
                        proxy.Parent = eChar

                        local weld = Instance.new("WeldConstraint")
                        weld.Part0 = eHRP
                        weld.Part1 = proxy
                        weld.Parent = proxy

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

                    if iHaveBomb and myHRP and (myHRP.Position - eHRP.Position).Magnitude <= (sz * 0.78) then
                        if os.clock() - lastTouchFire > 0.04 then
                            lastTouchFire = os.clock()
                            FireTouchOnEnemy(myChar, eChar, touchPart)
                        end
                    end
                elseif proxy then
                    proxy:Destroy()
                end

                if env.TBD_Config.DirectHRP and not isMate and eHRP then
                    eHRP.Size = Vector3.new(sz, sz, sz)
                    eHRP.Massless = true
                    eHRP.CanCollide = false
                    eHRP.Transparency = env.TBD_Config.ShowHitbox and 0.75 or 1
                elseif eHRP and not env.TBD_Config.DirectHRP and eHRP.Size ~= Vector3.new(2, 2, 1) then
                    eHRP.Size = Vector3.new(2, 2, 1)
                    eHRP.Transparency = 1
                end

                local esp = eChar:FindFirstChild("TBD_Highlight")
                if env.TBD_Config.ESP then
                    if not esp then
                        esp = Instance.new("Highlight")
                        esp.Name = "TBD_Highlight"
                        esp.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                        esp.FillTransparency = 0.62
                        esp.OutlineTransparency = 0.05
                        esp.Parent = eChar
                    end
                    if IsBombHolder(player, eChar) then
                        esp.FillColor = Color3.fromRGB(255, 42, 109)
                        esp.OutlineColor = Color3.fromRGB(255, 210, 0)
                    elseif isMate then
                        esp.FillColor = Color3.fromRGB(40, 235, 130)
                        esp.OutlineColor = Color3.fromRGB(180, 255, 210)
                    else
                        esp.FillColor = Color3.fromRGB(0, 225, 255)
                        esp.OutlineColor = Color3.fromRGB(255, 255, 255)
                    end
                elseif esp then
                    esp:Destroy()
                end
            end
        end
    end)

    table.insert(Connections, hbConn)

    -- ==================== SEQUENCIA ANIMADA DA INTRO ==================== --

    task.spawn(function()
        pcall(function()
            TweenService:Create(BarFill, TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                Size = UDim2.new(0.45, 0, 1, 0)
            }):Play()
        end)
        task.wait(0.55)
        IntroSub.Text = "Sincronizando IA & Sensores..."
        pcall(function()
            TweenService:Create(BarFill, TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                Size = UDim2.new(1, 0, 1, 0)
            }):Play()
        end)
        task.wait(0.6)
        IntroSub.Text = "Pronto!"
        task.wait(0.25)

        pcall(function()
            TweenService:Create(IntroCard, TweenInfo.new(0.28), {
                BackgroundTransparency = 1
            }):Play()
            TweenService:Create(IntroTitle, TweenInfo.new(0.25), {TextTransparency = 1}):Play()
            TweenService:Create(IntroSub, TweenInfo.new(0.25), {TextTransparency = 1}):Play()
            TweenService:Create(IS, TweenInfo.new(0.25), {Transparency = 1}):Play()
            TweenService:Create(BarTrack, TweenInfo.new(0.25), {BackgroundTransparency = 1}):Play()
            TweenService:Create(BarFill, TweenInfo.new(0.25), {BackgroundTransparency = 1}):Play()
        end)
        task.wait(0.3)
        IntroCard:Destroy()

        FloatBtn.Visible = true
        MainFrame.Visible = true
        Notify("APEX ENGINE v6.0", "Motor 60Hz e Multi-IA prontos!")
    end)
end, function(err)
    return tostring(err)
end)

if not okMain then
    warn("Erro Apex v6.0: " .. tostring(errMain))
    Notify("Erro no Script", tostring(errMain))
end