-- TIMEBOMB DUELS | APEX ENGINE v7.0
-- Motor 60Hz (Zero Paradinha) + Multi-IA + SpeedBypass + Hitbox 3 Camadas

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
        ControlMode = "MOTOR",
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
        ReverseHitbox = false,
        DirectHRP = false,
        ShowHitbox = true,
        HitboxSize = 8.0,
        ESP = false,
        SpeedBoost = false,
        SpeedValue = 25,
        Running = true
    }

    local Connections = {}
    local UI = {}
    local State = {
        BombHolderChar = nil,
        LastBombScan = 0,
        ArenaCache = {},
        AIState = { HaveBomb = false, TargetDist = 999, HolderDist = 999, Directive = "RUSH" },
        Target = { GoalPos = nil, TargetHRP = nil, HolderHRP = nil, Dist = 999, HaveBomb = false, IsFlee = false, Waypoints = nil, WpIndex = 2 },
        AnkleBusyUntil = 0,
        AnkleDir = nil,
        LastAnkle = 0,
        LastFlick = 0,
        FlickUntil = 0,
        LastTouchFire = 0,
        StuckTime = 0,
        LastStuckPos = nil,
        EscapeUntil = 0,
        EscapeDir = nil
    }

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
                if pcall(function() gui.Parent = hui end) and gui.Parent then placed = true end
            end
        end
        if not placed and type(syn) == "table" and type(syn.protect_gui) == "function" then
            pcall(function() syn.protect_gui(gui) gui.Parent = CoreGui end)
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

    local function GetHttpRequestFunc()
        if type(request) == "function" then return request end
        if type(http_request) == "function" then return http_request end
        if type(syn) == "table" and type(syn.request) == "function" then return syn.request end
        if type(http) == "table" and type(http.request) == "function" then return http.request end
        if type(fluxus) == "table" and type(fluxus.request) == "function" then return fluxus.request end
        return nil
    end
    local HttpReq = GetHttpRequestFunc()

    -- ==================== DETECCAO PROFUNDA DA BOMBA ==================== --

    local bombKeywords = {"bomb", "tnt", "fuse", "dynamite", "c4", "potato", "timebomb", "explos"}

    local function NameHasBomb(str)
        if type(str) ~= "string" then return false end
        local lower = string.lower(str)
        for _, kw in ipairs(bombKeywords) do
            if string.find(lower, kw, 1, true) then return true end
        end
        return false
    end

    local function CheckPlayerHasBomb(player, char)
        if not char then return false end

        -- 1. Atributos no Character e Player
        for k, v in pairs(char:GetAttributes()) do
            if v == true and (NameHasBomb(k) or string.find(string.lower(k), "hold") or string.find(string.lower(k), "tag") or string.find(string.lower(k), "carri")) then
                return true
            end
        end
        if player then
            for k, v in pairs(player:GetAttributes()) do
                if v == true and (NameHasBomb(k) or string.find(string.lower(k), "hold") or string.find(string.lower(k), "tag") or string.find(string.lower(k), "carri")) then
                    return true
                end
            end
        end

        -- 2. Tags do CollectionService
        for _, tag in ipairs(CollectionService:GetTags(char)) do
            if NameHasBomb(tag) or string.find(string.lower(tag), "hold") then return true end
        end

        -- 3. Varredura em TODOS os descendentes do Character (inclusive maos, torso, cabeca)
        for _, desc in ipairs(char:GetDescendants()) do
            if desc.Name ~= "TBD_ProxyBody" and desc.Name ~= "TBD_Highlight" and desc.Name ~= "TBD_MyReach" then
                if desc:IsA("Tool") then
                    return true
                elseif NameHasBomb(desc.Name) and (desc:IsA("Model") or desc:IsA("BasePart") or desc:IsA("Accessory") or desc:IsA("Folder")) then
                    return true
                elseif desc:IsA("BoolValue") and desc.Value == true and (NameHasBomb(desc.Name) or string.find(string.lower(desc.Name), "hold")) then
                    return true
                elseif desc:IsA("Highlight") and desc.Enabled then
                    return true
                elseif desc:IsA("Sound") and desc.IsPlaying then
                    local ln = string.lower(desc.Name)
                    if string.find(ln, "tick") or string.find(ln, "fuse") or string.find(ln, "beep") or string.find(ln, "bomb") or string.find(ln, "timer") then
                        return true
                    end
                elseif desc:IsA("BillboardGui") and desc.Enabled then
                    for _, lbl in ipairs(desc:GetDescendants()) do
                        if lbl:IsA("TextLabel") and lbl.Visible then
                            local t = tostring(lbl.Text)
                            if string.match(t, "^%d+%.?%d*s?$") or string.match(t, "^0:%d+$") then
                                return true
                            end
                        end
                    end
                end
            end
        end

        -- 4. Se for o jogador local, checa aviso na PlayerGui ("pass the bomb" / "you have")
        if player == LocalPlayer then
            local pg = LocalPlayer:FindFirstChild("PlayerGui")
            if pg then
                for _, guiObj in ipairs(pg:GetDescendants()) do
                    if guiObj:IsA("TextLabel") and guiObj.Visible then
                        local lt = string.lower(tostring(guiObj.Text))
                        if string.find(lt, "pass the bomb") or string.find(lt, "you have the bomb") or string.find(lt, "holding the bomb") then
                            return true
                        end
                    end
                end
            end
        end

        return false
    end

    -- Varredura em Workspace/ReplicatedStorage para bombas presas por Weld ou ObjectValues
    local function ScanGlobalBombHolder()
        if os.clock() - State.LastBombScan < 0.12 then
            return State.BombHolderChar
        end
        State.LastBombScan = os.clock()

        for _, p in ipairs(Players:GetPlayers()) do
            if p.Character and CheckPlayerHasBomb(p, p.Character) then
                State.BombHolderChar = p.Character
                return p.Character
            end
        end

        -- Checa ObjectValues globais
        for _, container in ipairs({Workspace, ReplicatedStorage}) do
            for _, obj in ipairs(container:GetDescendants()) do
                if obj:IsA("ObjectValue") and obj.Value then
                    local ln = string.lower(obj.Name)
                    if NameHasBomb(ln) or string.find(ln, "holder") or string.find(ln, "carrier") then
                        for _, p in ipairs(Players:GetPlayers()) do
                            if p.Character and (obj.Value == p or obj.Value == p.Character) then
                                State.BombHolderChar = p.Character
                                return p.Character
                            end
                        end
                    end
                end
            end
        end

        -- Checa modelos de bomba soltos no Workspace colados/flutuando no player
        for _, obj in ipairs(Workspace:GetChildren()) do
            if (obj:IsA("Model") or obj:IsA("BasePart")) and NameHasBomb(obj.Name) then
                local pos = obj:IsA("Model") and (obj:GetPivot().Position) or obj.Position
                local closestChar, bestD = nil, 7.5
                for _, p in ipairs(Players:GetPlayers()) do
                    local hrp = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
                    if hrp then
                        local d = (hrp.Position - pos).Magnitude
                        if d < bestD then
                            bestD = d
                            closestChar = p.Character
                        end
                    end
                end
                if closestChar then
                    State.BombHolderChar = closestChar
                    return closestChar
                end
            end
        end

        State.BombHolderChar = nil
        return nil
    end

    local function IsBombHolder(player, character)
        if not character then return false end
        if State.BombHolderChar == character then return true end
        return CheckPlayerHasBomb(player, character)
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
            if multiTeams then return player.Team == LocalPlayer.Team end
        end

        local myAttr = LocalPlayer:GetAttribute("Team") or (LocalPlayer.Character and LocalPlayer.Character:GetAttribute("Team"))
        local theirAttr = player:GetAttribute("Team") or (player.Character and player.Character:GetAttribute("Team"))
        if myAttr and theirAttr then return myAttr == theirAttr end
        return false
    end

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

    local function IsInSameMatch(player, myHRP)
        if player == LocalPlayer then return false end
        local eChar = player.Character
        if not eChar then return false end
        local eHRP = eChar:FindFirstChild("HumanoidRootPart")
        local eHum = eChar:FindFirstChildOfClass("Humanoid")
        if not eHRP or not eHum or eHum.Health <= 0 then return false end
        if not env.TBD_Config.ArenaFilter then return true end

        if eChar:FindFirstChildOfClass("ForceField") then return false end
        if player:GetAttribute("InLobby") == true or eChar:GetAttribute("InLobby") == true then return false end
        if player:GetAttribute("InMatch") == false or player:GetAttribute("Playing") == false then return false end

        local myTag = GetMatchTag(LocalPlayer)
        local theirTag = GetMatchTag(player)
        if myTag and theirTag and myTag ~= theirTag then return false end

        local diff = eHRP.Position - myHRP.Position
        if diff.Magnitude > 145 or math.abs(diff.Y) > 65 then return false end

        local cached = State.ArenaCache[player]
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
                    local testPath = PathfindingService:CreatePath({ AgentRadius = 2.0, AgentHeight = 5, AgentCanJump = true, AgentCanClimb = true })
                    local ok = pcall(function() testPath:ComputeAsync(myHRP.Position, eHRP.Position) end)
                    if ok and testPath.Status == Enum.PathStatus.NoPath then
                        reachable = false
                    end
                end
            end
            State.ArenaCache[player] = {ok = reachable, t = os.clock()}
            cached = State.ArenaCache[player]
        end
        return cached.ok
    end

    -- ==================== SENSORES DE MAPA (SEM BATER EM RAMPAS!) ==================== --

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

    -- Raio de parede somente na altura do tronco/peito (+0.6) para nao travar em degraus ou rampas!
    local function CheckObstacleFront(hrp, dir, dist)
        local right = dir:Cross(Vector3.new(0, 1, 0)).Unit
        local offsets = {Vector3.new(0, 0.7, 0), Vector3.new(0, 0.7, 0) + right * 1.35, Vector3.new(0, 0.7, 0) - right * 1.35}
        for _, off in ipairs(offsets) do
            local hit = CastWallRay(hrp.Position + off, dir, dist)
            if hit then return true, hit end
        end
        return false, nil
    end

    -- Raio leve para SpeedBoost (altura +1.2 para deslizar sobre qualquer rampa/escada)
    local function CheckSpeedWall(hrp, dir, dist)
        local hit = CastWallRay(hrp.Position + Vector3.new(0, 1.2, 0), dir, dist)
        return hit ~= nil
    end

    local function RotateVectorY(vec, deg)
        local rad = math.rad(deg)
        local c = math.cos(rad)
        local s = math.sin(rad)
        return Vector3.new(vec.X * c - vec.Z * s, 0, vec.X * s + vec.Z * c).Unit
    end

    local function FindNearestLadder(myPos, targetPos)
        if targetPos.Y - myPos.Y < 5.0 then return nil end
        local bestTruss, bestDist = nil, 55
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
                        if onTapCallback and movedDist < 12 then onTapCallback() end
                    end
                end)
            end
        end)

        local uConn = UserInputService.InputChanged:Connect(function(input)
            if not dragging then return end
            if input == activeInput or (activeInput and activeInput.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseMovement) then
                local delta = input.Position - dragStart
                if delta.Magnitude > movedDist then movedDist = delta.Magnitude end
                guiObject.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
            end
        end)

        table.insert(Connections, bConn)
        table.insert(Connections, uConn)
    end

    -- ==================== INTERFACE NEO-OBSIDIAN v7.0 ==================== --

    UI.ScreenGui = Instance.new("ScreenGui")
    UI.ScreenGui.Name = "TBD_ApexEngine_V7"
    UI.ScreenGui.ResetOnSpawn = false
    UI.ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    SafeParentGui(UI.ScreenGui)

    -- Intro Card
    UI.IntroCard = Instance.new("Frame")
    UI.IntroCard.Parent = UI.ScreenGui
    UI.IntroCard.BackgroundColor3 = Color3.fromRGB(7, 8, 14)
    UI.IntroCard.BackgroundTransparency = 0.06
    UI.IntroCard.Position = UDim2.new(0.5, -145, 0.5, -62)
    UI.IntroCard.Size = UDim2.new(0, 290, 0, 124)
    local ic = Instance.new("UICorner") ic.CornerRadius = UDim.new(0, 18) ic.Parent = UI.IntroCard
    UI.IntroStroke = Instance.new("UIStroke") UI.IntroStroke.Color = Color3.fromRGB(0, 240, 255) UI.IntroStroke.Thickness = 2 UI.IntroStroke.Parent = UI.IntroCard

    UI.IntroTitle = Instance.new("TextLabel")
    UI.IntroTitle.Parent = UI.IntroCard
    UI.IntroTitle.BackgroundTransparency = 1
    UI.IntroTitle.Position = UDim2.new(0, 0, 0, 20)
    UI.IntroTitle.Size = UDim2.new(1, 0, 0, 32)
    UI.IntroTitle.Font = FontBlack
    UI.IntroTitle.Text = "APEX // v7.0"
    UI.IntroTitle.TextColor3 = Color3.fromRGB(0, 240, 255)
    UI.IntroTitle.TextSize = 22

    UI.IntroSub = Instance.new("TextLabel")
    UI.IntroSub.Parent = UI.IntroCard
    UI.IntroSub.BackgroundTransparency = 1
    UI.IntroSub.Position = UDim2.new(0, 0, 0, 54)
    UI.IntroSub.Size = UDim2.new(1, 0, 0, 18)
    UI.IntroSub.Font = FontBold
    UI.IntroSub.Text = "Motor 60Hz + Bypass Speed + Hitbox..."
    UI.IntroSub.TextColor3 = Color3.fromRGB(215, 220, 240)
    UI.IntroSub.TextSize = 11

    UI.BarTrack = Instance.new("Frame")
    UI.BarTrack.Parent = UI.IntroCard
    UI.BarTrack.BackgroundColor3 = Color3.fromRGB(22, 25, 38)
    UI.BarTrack.Position = UDim2.new(0.1, 0, 0, 88)
    UI.BarTrack.Size = UDim2.new(0.8, 0, 0, 8)
    local btc = Instance.new("UICorner") btc.CornerRadius = UDim.new(1, 0) btc.Parent = UI.BarTrack

    UI.BarFill = Instance.new("Frame")
    UI.BarFill.Parent = UI.BarTrack
    UI.BarFill.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    UI.BarFill.Size = UDim2.new(0, 0, 1, 0)
    local bfc = Instance.new("UICorner") bfc.CornerRadius = UDim.new(1, 0) bfc.Parent = UI.BarFill
    local bfg = Instance.new("UIGradient")
    bfg.Color = ColorSequence.new({ColorSequenceKeypoint.new(0, Color3.fromRGB(0, 240, 255)), ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 42, 109))})
    bfg.Parent = UI.BarFill

    -- Botoes Flutuantes
    UI.FloatBtn = Instance.new("TextButton")
    UI.FloatBtn.Parent = UI.ScreenGui
    UI.FloatBtn.BackgroundColor3 = Color3.fromRGB(10, 12, 20)
    UI.FloatBtn.Position = UDim2.new(0.03, 0, 0.2, 0)
    UI.FloatBtn.Size = UDim2.new(0, 52, 0, 52)
    UI.FloatBtn.AutoButtonColor = false
    UI.FloatBtn.Active = true
    UI.FloatBtn.Visible = false
    UI.FloatBtn.Font = FontBlack
    UI.FloatBtn.Text = "APEX"
    UI.FloatBtn.TextColor3 = Color3.fromRGB(0, 240, 255)
    UI.FloatBtn.TextSize = 12
    local fc = Instance.new("UICorner") fc.CornerRadius = UDim.new(1, 0) fc.Parent = UI.FloatBtn
    UI.FloatStroke = Instance.new("UIStroke") UI.FloatStroke.Color = Color3.fromRGB(0, 240, 255) UI.FloatStroke.Thickness = 2 UI.FloatStroke.Parent = UI.FloatBtn

    UI.AnkleBtn = Instance.new("TextButton")
    UI.AnkleBtn.Parent = UI.ScreenGui
    UI.AnkleBtn.BackgroundColor3 = Color3.fromRGB(24, 14, 40)
    UI.AnkleBtn.Position = UDim2.new(0.03, 0, 0.34, 0)
    UI.AnkleBtn.Size = UDim2.new(0, 54, 0, 54)
    UI.AnkleBtn.AutoButtonColor = false
    UI.AnkleBtn.Active = true
    UI.AnkleBtn.Visible = false
    UI.AnkleBtn.Font = FontBlack
    UI.AnkleBtn.Text = "ANKLE"
    UI.AnkleBtn.TextColor3 = Color3.fromRGB(190, 125, 255)
    UI.AnkleBtn.TextSize = 11
    local ac = Instance.new("UICorner") ac.CornerRadius = UDim.new(1, 0) ac.Parent = UI.AnkleBtn
    local as = Instance.new("UIStroke") as.Color = Color3.fromRGB(155, 70, 255) as.Thickness = 2 as.Parent = UI.AnkleBtn

    -- Janela Principal
    UI.MainFrame = Instance.new("Frame")
    UI.MainFrame.Parent = UI.ScreenGui
    UI.MainFrame.BackgroundColor3 = Color3.fromRGB(7, 8, 13)
    UI.MainFrame.BackgroundTransparency = 0.05
    UI.MainFrame.Position = UDim2.new(0.5, -180, 0.5, -175)
    UI.MainFrame.Size = UDim2.new(0, 360, 0, 350)
    UI.MainFrame.Active = true
    UI.MainFrame.Visible = false
    UI.MainFrame.ClipsDescendants = true
    local mc = Instance.new("UICorner") mc.CornerRadius = UDim.new(0, 18) mc.Parent = UI.MainFrame
    local ms = Instance.new("UIStroke") ms.Color = Color3.fromRGB(0, 210, 235) ms.Transparency = 0.55 ms.Thickness = 1.6 ms.Parent = UI.MainFrame
    local bgg = Instance.new("UIGradient") bgg.Color = ColorSequence.new({ColorSequenceKeypoint.new(0, Color3.fromRGB(18, 22, 36)), ColorSequenceKeypoint.new(1, Color3.fromRGB(7, 8, 13))}) bgg.Rotation = 135 bgg.Parent = UI.MainFrame

    UI.Header = Instance.new("Frame")
    UI.Header.Parent = UI.MainFrame
    UI.Header.BackgroundColor3 = Color3.fromRGB(14, 17, 28)
    UI.Header.Size = UDim2.new(1, 0, 0, 48)
    UI.Header.Active = true

    local hl = Instance.new("Frame") hl.Parent = UI.Header hl.BackgroundColor3 = Color3.fromRGB(255, 255, 255) hl.BorderSizePixel = 0 hl.Position = UDim2.new(0, 0, 1, -2) hl.Size = UDim2.new(1, 0, 0, 2) hl.BackgroundTransparency = 0.35
    local hlg = Instance.new("UIGradient") hlg.Color = ColorSequence.new({ColorSequenceKeypoint.new(0, Color3.fromRGB(0, 240, 255)), ColorSequenceKeypoint.new(0.5, Color3.fromRGB(122, 40, 255)), ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 42, 109))}) hlg.Parent = hl

    local ttl = Instance.new("TextLabel") ttl.Parent = UI.Header ttl.BackgroundTransparency = 1 ttl.Position = UDim2.new(0, 14, 0, 5) ttl.Size = UDim2.new(0.45, 0, 0, 20) ttl.Font = FontBlack ttl.Text = "APEX v7.0" ttl.TextColor3 = Color3.fromRGB(255, 255, 255) ttl.TextSize = 14 ttl.TextXAlignment = Enum.TextXAlignment.Left

    UI.SubModeLbl = Instance.new("TextLabel")
    UI.SubModeLbl.Parent = UI.Header
    UI.SubModeLbl.BackgroundTransparency = 1
    UI.SubModeLbl.Position = UDim2.new(0, 14, 0, 25)
    UI.SubModeLbl.Size = UDim2.new(0.45, 0, 0, 14)
    UI.SubModeLbl.Font = FontBold
    UI.SubModeLbl.Text = "MODO: MOTOR 60HZ"
    UI.SubModeLbl.TextColor3 = Color3.fromRGB(0, 240, 255)
    UI.SubModeLbl.TextSize = 9
    UI.SubModeLbl.TextXAlignment = Enum.TextXAlignment.Left

    UI.StatusPill = Instance.new("TextLabel")
    UI.StatusPill.Parent = UI.Header
    UI.StatusPill.BackgroundColor3 = Color3.fromRGB(22, 26, 42)
    UI.StatusPill.Position = UDim2.new(0.46, 0, 0.5, -12)
    UI.StatusPill.Size = UDim2.new(0, 134, 0, 24)
    UI.StatusPill.Font = FontBold
    UI.StatusPill.Text = "TRIGGER: OFF"
    UI.StatusPill.TextColor3 = Color3.fromRGB(160, 175, 200)
    UI.StatusPill.TextSize = 10
    local pc = Instance.new("UICorner") pc.CornerRadius = UDim.new(1, 0) pc.Parent = UI.StatusPill
    local ps = Instance.new("UIStroke") ps.Color = Color3.fromRGB(48, 56, 82) ps.Thickness = 1 ps.Parent = UI.StatusPill

    UI.MinBtn = Instance.new("TextButton")
    UI.MinBtn.Parent = UI.Header
    UI.MinBtn.BackgroundTransparency = 1
    UI.MinBtn.Position = UDim2.new(1, -38, 0, 0)
    UI.MinBtn.Size = UDim2.new(0, 38, 1, 0)
    UI.MinBtn.Font = FontBold
    UI.MinBtn.Text = "-"
    UI.MinBtn.TextColor3 = Color3.fromRGB(200, 210, 230)
    UI.MinBtn.TextSize = 20

    UI.TabBar = Instance.new("Frame")
    UI.TabBar.Parent = UI.MainFrame
    UI.TabBar.BackgroundColor3 = Color3.fromRGB(14, 17, 28)
    UI.TabBar.Position = UDim2.new(0, 12, 0, 56)
    UI.TabBar.Size = UDim2.new(1, -24, 0, 34)
    local tbc = Instance.new("UICorner") tbc.CornerRadius = UDim.new(0, 10) tbc.Parent = UI.TabBar
    local tbl = Instance.new("UIListLayout") tbl.Parent = UI.TabBar tbl.FillDirection = Enum.FillDirection.Horizontal tbl.HorizontalAlignment = Enum.HorizontalAlignment.Center tbl.VerticalAlignment = Enum.VerticalAlignment.Center tbl.Padding = UDim.new(0, 4)

    UI.PagesFolder = Instance.new("Frame")
    UI.PagesFolder.Parent = UI.MainFrame
    UI.PagesFolder.BackgroundTransparency = 1
    UI.PagesFolder.Position = UDim2.new(0, 12, 0, 96)
    UI.PagesFolder.Size = UDim2.new(1, -24, 1, -106)

    local function CreatePage()
        local sf = Instance.new("ScrollingFrame")
        sf.Parent = UI.PagesFolder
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

    UI.PageTrigger = CreatePage()
    UI.PageCombat = CreatePage()
    UI.PageAI = CreatePage()
    UI.PageTrigger.Visible = true

    local TabButtons = {}
    local function CreateTab(text, targetPage, isActive)
        local btn = Instance.new("TextButton")
        btn.Parent = UI.TabBar
        btn.Size = UDim2.new(0.32, 0, 0.82, 0)
        btn.BackgroundColor3 = isActive and Color3.fromRGB(0, 195, 225) or Color3.fromRGB(20, 24, 38)
        btn.Font = FontBold
        btn.Text = text
        btn.TextColor3 = isActive and Color3.fromRGB(10, 12, 20) or Color3.fromRGB(170, 180, 205)
        btn.TextSize = 11
        local c = Instance.new("UICorner") c.CornerRadius = UDim.new(0, 8) c.Parent = btn
        table.insert(TabButtons, {Button = btn, Page = targetPage})

        btn.MouseButton1Click:Connect(function()
            for _, item in ipairs(TabButtons) do
                local active = (item.Button == btn)
                item.Page.Visible = active
                pcall(function()
                    TweenService:Create(item.Button, TweenInfo.new(0.15), {
                        BackgroundColor3 = active and Color3.fromRGB(0, 195, 225) or Color3.fromRGB(20, 24, 38),
                        TextColor3 = active and Color3.fromRGB(10, 12, 20) or Color3.fromRGB(170, 180, 205)
                    }):Play()
                end)
            end
        end)
    end

    CreateTab("Trigger & IA", UI.PageTrigger, true)
    CreateTab("Hitbox & Speed", UI.PageCombat, false)
    CreateTab("Modelos & Hub", UI.PageAI, false)

    local function AddSwitch(parentPage, labelText, subText, defaultVal, callback)
        local card = Instance.new("Frame")
        card.Parent = parentPage
        card.BackgroundColor3 = Color3.fromRGB(16, 19, 30)
        card.Size = UDim2.new(1, -4, 0, 46)
        local cc = Instance.new("UICorner") cc.CornerRadius = UDim.new(0, 11) cc.Parent = card
        local cs = Instance.new("UIStroke") cs.Color = defaultVal and Color3.fromRGB(0, 210, 235) or Color3.fromRGB(34, 40, 62) cs.Thickness = 1 cs.Parent = card

        local lbl = Instance.new("TextLabel") lbl.Parent = card lbl.BackgroundTransparency = 1 lbl.Position = UDim2.new(0, 11, 0, 5) lbl.Size = UDim2.new(0.74, 0, 0, 18) lbl.Font = FontBold lbl.Text = labelText lbl.TextColor3 = Color3.fromRGB(240, 244, 255) lbl.TextSize = 12 lbl.TextXAlignment = Enum.TextXAlignment.Left
        local sub = Instance.new("TextLabel") sub.Parent = card sub.BackgroundTransparency = 1 sub.Position = UDim2.new(0, 11, 0, 23) sub.Size = UDim2.new(0.74, 0, 0, 16) sub.Font = FontReg sub.Text = subText sub.TextColor3 = Color3.fromRGB(130, 142, 168) sub.TextSize = 10 sub.TextXAlignment = Enum.TextXAlignment.Left

        local track = Instance.new("TextButton") track.Parent = card track.Text = "" track.AutoButtonColor = false track.Position = UDim2.new(1, -54, 0.5, -12) track.Size = UDim2.new(0, 44, 0, 24) track.BackgroundColor3 = defaultVal and Color3.fromRGB(0, 225, 245) or Color3.fromRGB(40, 46, 68)
        local tc = Instance.new("UICorner") tc.CornerRadius = UDim.new(1, 0) tc.Parent = track
        local knob = Instance.new("Frame") knob.Parent = track knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255) knob.Size = UDim2.new(0, 18, 0, 18) knob.Position = defaultVal and UDim2.new(1, -21, 0.5, -9) or UDim2.new(0, 3, 0.5, -9)
        local kc = Instance.new("UICorner") kc.CornerRadius = UDim.new(1, 0) kc.Parent = knob

        local state = defaultVal
        track.MouseButton1Click:Connect(function()
            state = not state
            pcall(function()
                TweenService:Create(track, TweenInfo.new(0.14), { BackgroundColor3 = state and Color3.fromRGB(0, 225, 245) or Color3.fromRGB(40, 46, 68) }):Play()
                TweenService:Create(knob, TweenInfo.new(0.14), { Position = state and UDim2.new(1, -21, 0.5, -9) or UDim2.new(0, 3, 0.5, -9) }):Play()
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
        local cc = Instance.new("UICorner") cc.CornerRadius = UDim.new(0, 11) cc.Parent = card
        local cs = Instance.new("UIStroke") cs.Color = Color3.fromRGB(34, 40, 62) cs.Thickness = 1 cs.Parent = card

        local lbl = Instance.new("TextLabel") lbl.Parent = card lbl.BackgroundTransparency = 1 lbl.Position = UDim2.new(0, 11, 0, 0) lbl.Size = UDim2.new(0.5, 0, 1, 0) lbl.Font = FontBold lbl.Text = labelText lbl.TextColor3 = Color3.fromRGB(220, 228, 245) lbl.TextSize = 11 lbl.TextXAlignment = Enum.TextXAlignment.Left
        local valLbl = Instance.new("TextLabel") valLbl.Parent = card valLbl.BackgroundTransparency = 1 valLbl.Position = UDim2.new(1, -80, 0, 0) valLbl.Size = UDim2.new(0, 38, 1, 0) valLbl.Font = FontBlack valLbl.Text = tostring(defaultVal) valLbl.TextColor3 = Color3.fromRGB(0, 240, 255) valLbl.TextSize = 12

        local function makeStepBtn(txt, pos)
            local b = Instance.new("TextButton") b.Parent = card b.BackgroundColor3 = Color3.fromRGB(28, 34, 54) b.Position = pos b.Size = UDim2.new(0, 28, 0, 26) b.Font = FontBold b.Text = txt b.TextColor3 = Color3.fromRGB(255, 255, 255) b.TextSize = 14
            local bc = Instance.new("UICorner") bc.CornerRadius = UDim.new(0, 7) bc.Parent = b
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
    local modeCard = Instance.new("Frame") modeCard.Parent = UI.PageTrigger modeCard.BackgroundColor3 = Color3.fromRGB(16, 19, 30) modeCard.Size = UDim2.new(1, -4, 0, 44)
    local mCardC = Instance.new("UICorner") mCardC.CornerRadius = UDim.new(0, 11) mCardC.Parent = modeCard
    local mCardS = Instance.new("UIStroke") mCardS.Color = Color3.fromRGB(122, 40, 255) mCardS.Transparency = 0.4 mCardS.Parent = modeCard

    UI.BtnMotor = Instance.new("TextButton") UI.BtnMotor.Parent = modeCard UI.BtnMotor.Position = UDim2.new(0, 6, 0.5, -15) UI.BtnMotor.Size = UDim2.new(0.47, 0, 0, 30) UI.BtnMotor.BackgroundColor3 = Color3.fromRGB(0, 200, 230) UI.BtnMotor.Font = FontBlack UI.BtnMotor.Text = "MOTOR (0ms)" UI.BtnMotor.TextColor3 = Color3.fromRGB(8, 10, 16) UI.BtnMotor.TextSize = 11
    local bmc = Instance.new("UICorner") bmc.CornerRadius = UDim.new(0, 8) bmc.Parent = UI.BtnMotor

    UI.BtnAI = Instance.new("TextButton") UI.BtnAI.Parent = modeCard UI.BtnAI.Position = UDim2.new(0.51, 0, 0.5, -15) UI.BtnAI.Size = UDim2.new(0.47, 0, 0, 30) UI.BtnAI.BackgroundColor3 = Color3.fromRGB(26, 30, 48) UI.BtnAI.Font = FontBlack UI.BtnAI.Text = "IA + MOTOR (LLM)" UI.BtnAI.TextColor3 = Color3.fromRGB(185, 190, 220) UI.BtnAI.TextSize = 11
    local bac = Instance.new("UICorner") bac.CornerRadius = UDim.new(0, 8) bac.Parent = UI.BtnAI

    local function UpdateModeButtons(mode)
        env.TBD_Config.ControlMode = mode
        local isMotor = (mode == "MOTOR")
        UI.BtnMotor.BackgroundColor3 = isMotor and Color3.fromRGB(0, 200, 230) or Color3.fromRGB(26, 30, 48)
        UI.BtnMotor.TextColor3 = isMotor and Color3.fromRGB(8, 10, 16) or Color3.fromRGB(185, 190, 220)
        UI.BtnAI.BackgroundColor3 = (not isMotor) and Color3.fromRGB(130, 60, 255) or Color3.fromRGB(26, 30, 48)
        UI.BtnAI.TextColor3 = (not isMotor) and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(185, 190, 220)
        UI.SubModeLbl.Text = isMotor and "MODO: MOTOR 60HZ" or ("MODO: IA (" .. ModelList[env.TBD_Config.ModelIndex].Provider .. ")")
        UI.SubModeLbl.TextColor3 = isMotor and Color3.fromRGB(0, 240, 255) or Color3.fromRGB(185, 120, 255)
    end
    UI.BtnMotor.MouseButton1Click:Connect(function() UpdateModeButtons("MOTOR") end)
    UI.BtnAI.MouseButton1Click:Connect(function() UpdateModeButtons("IA") end)

    -- ABA 1: TRIGGER & IA
    AddSwitch(UI.PageTrigger, "Trigger (Agressivo)", "Motor continuo 60Hz sem paradinhas", false, function(v)
        env.TBD_Config.Trigger = v
        if not v then
            UI.StatusPill.Text = "TRIGGER: OFF"
            UI.StatusPill.TextColor3 = Color3.fromRGB(160, 175, 200)
            local c = LocalPlayer.Character
            local h = c and c:FindFirstChildOfClass("Humanoid")
            if h then h.AutoRotate = true h:Move(Vector3.zero, false) end
        end
    end)

    AddSwitch(UI.PageTrigger, "ShiftLock Dinamico", "Postura travada do corpo (nao trava camera)", true, function(v)
        env.TBD_Config.ShiftLock = v
        if not v then
            local c = LocalPlayer.Character
            local h = c and c:FindFirstChildOfClass("Humanoid")
            if h then h.AutoRotate = true end
        end
    end)

    AddSwitch(UI.PageTrigger, "Flick de Passe (Snap)", "Giro rapido do corpo para passar bomba", false, function(v)
        env.TBD_Config.PassFlick = v
    end)

    AddSwitch(UI.PageTrigger, "Auto Ankle-Break", "Corte brusco de fuga quando perseguido", true, function(v)
        env.TBD_Config.AutoAnkle = v
    end)

    AddSwitch(UI.PageTrigger, "Botao ANKLE na Tela", "Botao roxo para ankle-break manual", false, function(v)
        env.TBD_Config.AnkleButton = v
        UI.AnkleBtn.Visible = v
    end)

    AddSwitch(UI.PageTrigger, "Pular Players & Apenas Arena", "Salta bloqueios e foca so na partida", true, function(v)
        env.TBD_Config.JumpPlayers = v
        env.TBD_Config.ArenaFilter = v
    end)

    AddSwitch(UI.PageTrigger, "Ignorar Equipe (Team Check)", "Nao foca aliados em modo de time", true, function(v)
        env.TBD_Config.TeamCheck = v
    end)

    -- ABA 2: HITBOX & SPEED
    AddSwitch(UI.PageCombat, "Novo Corpo (Proxy + Trigger)", "Cria corpo novo soldado nos inimigos", false, function(v)
        env.TBD_Config.ProxyHitbox = v
    end)

    AddSwitch(UI.PageCombat, "Reverse Hitbox (Sua Bomba)", "Expande alcance direto da sua bomba/corpo", false, function(v)
        env.TBD_Config.ReverseHitbox = v
    end)

    AddSwitch(UI.PageCombat, "Expandir HRP Real (Forcado)", "Reforca hitbox real em RenderStepped/Heartbeat", false, function(v)
        env.TBD_Config.DirectHRP = v
        if not v then
            for _, p in ipairs(Players:GetPlayers()) do
                if p ~= LocalPlayer and p.Character then
                    local hrp = p.Character:FindFirstChild("HumanoidRootPart")
                    if hrp then hrp.Size = Vector3.new(2, 2, 1) hrp.Transparency = 1 end
                end
            end
        end
    end)

    AddSwitch(UI.PageCombat, "Mostrar Caixa da Hitbox", "Exibe ForceField ciano ao redor dos corpos", true, function(v)
        env.TBD_Config.ShowHitbox = v
    end)

    AddStepper(UI.PageCombat, "Tamanho da Hitbox", 3, 22, 0.5, 8.0, function(v)
        env.TBD_Config.HitboxSize = v
    end)

    AddSwitch(UI.PageCombat, "SpeedBoost Bypass (TP-Walk)", "Velocidade real via CFrame sem reset do jogo", false, function(v)
        env.TBD_Config.SpeedBoost = v
    end)

    AddStepper(UI.PageCombat, "Velocidade (Speed)", 16, 40, 1, 25, function(v)
        env.TBD_Config.SpeedValue = v
    end)

    -- ABA 3: MODELOS & HUB
    local modelCard = Instance.new("Frame") modelCard.Parent = UI.PageAI modelCard.BackgroundColor3 = Color3.fromRGB(16, 19, 30) modelCard.Size = UDim2.new(1, -4, 0, 76)
    local mdc = Instance.new("UICorner") mdc.CornerRadius = UDim.new(0, 11) mdc.Parent = modelCard
    local mds = Instance.new("UIStroke") mds.Color = Color3.fromRGB(130, 60, 255) mds.Thickness = 1 mds.Parent = modelCard

    UI.ModelTagLbl = Instance.new("TextLabel") UI.ModelTagLbl.Parent = modelCard UI.ModelTagLbl.BackgroundTransparency = 1 UI.ModelTagLbl.Position = UDim2.new(0, 10, 0, 6) UI.ModelTagLbl.Size = UDim2.new(0.7, 0, 0, 16) UI.ModelTagLbl.Font = FontBlack UI.ModelTagLbl.Text = ModelList[1].Tag UI.ModelTagLbl.TextColor3 = Color3.fromRGB(185, 120, 255) UI.ModelTagLbl.TextSize = 10 UI.ModelTagLbl.TextXAlignment = Enum.TextXAlignment.Left
    UI.ModelIdLbl = Instance.new("TextLabel") UI.ModelIdLbl.Parent = modelCard UI.ModelIdLbl.BackgroundTransparency = 1 UI.ModelIdLbl.Position = UDim2.new(0, 10, 0, 23) UI.ModelIdLbl.Size = UDim2.new(0.9, 0, 0, 18) UI.ModelIdLbl.Font = FontBold UI.ModelIdLbl.Text = ModelList[1].Id UI.ModelIdLbl.TextColor3 = Color3.fromRGB(240, 244, 255) UI.ModelIdLbl.TextSize = 11 UI.ModelIdLbl.TextXAlignment = Enum.TextXAlignment.Left UI.ModelIdLbl.TextTruncate = Enum.TextTruncate.AtEnd
    UI.AIStatusLbl = Instance.new("TextLabel") UI.AIStatusLbl.Parent = modelCard UI.AIStatusLbl.BackgroundTransparency = 1 UI.AIStatusLbl.Position = UDim2.new(0, 10, 0, 47) UI.AIStatusLbl.Size = UDim2.new(0.62, 0, 0, 18) UI.AIStatusLbl.Font = FontReg UI.AIStatusLbl.Text = "Status: Pronta" UI.AIStatusLbl.TextColor3 = Color3.fromRGB(140, 230, 180) UI.AIStatusLbl.TextSize = 10 UI.AIStatusLbl.TextXAlignment = Enum.TextXAlignment.Left

    local nextMBtn = Instance.new("TextButton") nextMBtn.Parent = modelCard nextMBtn.BackgroundColor3 = Color3.fromRGB(36, 40, 64) nextMBtn.Position = UDim2.new(1, -86, 0, 43) nextMBtn.Size = UDim2.new(0, 76, 0, 24) nextMBtn.Font = FontBold nextMBtn.Text = "Trocar IA >" nextMBtn.TextColor3 = Color3.fromRGB(255, 255, 255) nextMBtn.TextSize = 10
    local nmc = Instance.new("UICorner") nmc.CornerRadius = UDim.new(0, 6) nmc.Parent = nextMBtn

    local function RefreshModelUI()
        local m = ModelList[env.TBD_Config.ModelIndex]
        UI.ModelTagLbl.Text = m.Tag
        UI.ModelIdLbl.Text = m.Id
        if env.TBD_Config.ControlMode == "IA" then
            UI.SubModeLbl.Text = "MODO: IA (" .. m.Provider .. ")"
        end
    end

    nextMBtn.MouseButton1Click:Connect(function()
        env.TBD_Config.ModelIndex = (env.TBD_Config.ModelIndex % #ModelList) + 1
        RefreshModelUI()
        UI.AIStatusLbl.Text = "Status: Modelo trocado"
        UI.AIStatusLbl.TextColor3 = Color3.fromRGB(0, 240, 255)
    end)

    AddSwitch(UI.PageAI, "Troca Automatica se Falhar", "Alterna para proxima API em erro/timeout", true, function(v)
        env.TBD_Config.AutoSwitchAI = v
    end)

    AddSwitch(UI.PageAI, "ESP Avancado (Highlight)", "Vermelho: Bomba | Ciano: Alvo | Verde: Time", false, function(v)
        env.TBD_Config.ESP = v
    end)

    local unloadBtn = Instance.new("TextButton") unloadBtn.Parent = UI.PageAI unloadBtn.BackgroundColor3 = Color3.fromRGB(65, 18, 32) unloadBtn.Size = UDim2.new(1, -4, 0, 40) unloadBtn.Font = FontBlack unloadBtn.Text = "[X] DESCARREGAR HUB (UNLOAD)" unloadBtn.TextColor3 = Color3.fromRGB(255, 110, 140) unloadBtn.TextSize = 11
    local uc = Instance.new("UICorner") uc.CornerRadius = UDim.new(0, 11) uc.Parent = unloadBtn

    -- Minimizar / Arrastar
    local isOpen = true
    local function ToggleMenu()
        isOpen = not isOpen
        UI.MainFrame.Visible = isOpen
        local cor = isOpen and Color3.fromRGB(0, 240, 255) or Color3.fromRGB(255, 42, 109)
        UI.FloatStroke.Color = cor
        UI.FloatBtn.TextColor3 = cor
    end
    MakeDraggable(UI.FloatBtn, UI.FloatBtn, ToggleMenu)
    MakeDraggable(UI.MainFrame, UI.Header, nil)
    UI.MinBtn.MouseButton1Click:Connect(ToggleMenu)

    -- ==================== ANKLE BREAK & UNLOAD ==================== --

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

        State.AnkleDir = cutDir
        State.AnkleBusyUntil = os.clock() + 0.34
        State.LastAnkle = os.clock()
    end

    MakeDraggable(UI.AnkleBtn, UI.AnkleBtn, function()
        local char = LocalPlayer.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        local nearestHolder, minDist = nil, 32
        if hrp then
            local bChar = ScanGlobalBombHolder()
            if bChar and bChar ~= char then
                local bHRP = bChar:FindFirstChild("HumanoidRootPart")
                if bHRP and (bHRP.Position - hrp.Position).Magnitude < minDist then
                    nearestHolder = bHRP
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
                for _, name in ipairs({"TBD_ProxyBody", "TBD_Highlight", "TBD_MyReach"}) do
                    local f = p.Character:FindFirstChild(name)
                    if f then f:Destroy() end
                end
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
                pcall(function() h.WalkSpeed = 16 h.AutoRotate = true h:Move(Vector3.zero, false) end)
            end
        end
        pcall(function() UI.ScreenGui:Destroy() end)
        env.TBD_Unload = nil
    end

    env.TBD_Unload = CleanupAll
    unloadBtn.MouseButton1Click:Connect(CleanupAll)

    -- ==================== THREAD 1: IA TATICA (LLM API COM AUTO-TROCA) ==================== --

    task.spawn(function()
        while env.TBD_Config.Running do
            if env.TBD_Config.Trigger and env.TBD_Config.ControlMode == "IA" then
                if not HttpReq then
                    UI.AIStatusLbl.Text = "Executor sem HTTP -> Usando Motor"
                    UI.AIStatusLbl.TextColor3 = Color3.fromRGB(255, 180, 70)
                    task.wait(1.5)
                else
                    local m = ModelList[env.TBD_Config.ModelIndex]
                    local prompt = string.format(
                        "Timebomb Duels: haveBomb=%s, targetDist=%.1f, threatDist=%.1f. Reply ONLY ONE WORD: RUSH, FLANK_L, FLANK_R, KITE, or ANKLE.",
                        tostring(State.AIState.HaveBomb),
                        State.AIState.TargetDist,
                        State.AIState.HolderDist
                    )

                    local payload = HttpService:JSONEncode({
                        model = m.Id,
                        messages = {
                            {role = "system", content = "Reply with strictly one tactical word: RUSH, FLANK_L, FLANK_R, KITE, or ANKLE."},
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
                        local decOk, data = pcall(function() return HttpService:JSONDecode(res.Body) end)
                        if decOk and data and data.choices and data.choices[1] and data.choices[1].message and data.choices[1].message.content then
                            local txt = string.upper(tostring(data.choices[1].message.content))
                            for _, cmd in ipairs({"FLANK_L", "FLANK_R", "ANKLE", "KITE", "RUSH"}) do
                                if string.find(txt, cmd, 1, true) then
                                    State.AIState.Directive = cmd
                                    parsedOk = true
                                    break
                                end
                            end
                        end
                    end

                    if parsedOk then
                        UI.AIStatusLbl.Text = m.Provider .. " -> " .. State.AIState.Directive
                        UI.AIStatusLbl.TextColor3 = Color3.fromRGB(100, 245, 175)
                        UI.SubModeLbl.Text = "IA: " .. m.Provider .. " (" .. State.AIState.Directive .. ")"
                        task.wait(1.1)
                    else
                        local code = (ok and res and res.StatusCode) or "ERR"
                        if env.TBD_Config.AutoSwitchAI then
                            env.TBD_Config.ModelIndex = (env.TBD_Config.ModelIndex % #ModelList) + 1
                            RefreshModelUI()
                            UI.AIStatusLbl.Text = "Erro (" .. tostring(code) .. ") -> " .. ModelList[env.TBD_Config.ModelIndex].Provider
                            UI.AIStatusLbl.TextColor3 = Color3.fromRGB(255, 165, 80)
                            task.wait(0.35)
                        else
                            UI.AIStatusLbl.Text = "Erro API (" .. tostring(code) .. ")"
                            UI.AIStatusLbl.TextColor3 = Color3.fromRGB(255, 95, 110)
                            task.wait(1.2)
                        end
                    end
                end
            else
                task.wait(0.3)
            end
        end
    end)

    -- ==================== THREAD 2: ROTA ASSINCRONA (ZERO PARADINHA) ==================== --

    task.spawn(function()
        while env.TBD_Config.Running do
            task.wait(0.14)
            if env.TBD_Config.Trigger then
                pcall(function()
                    local char = LocalPlayer.Character
                    local hrp = char and char:FindFirstChild("HumanoidRootPart")
                    local hum = char and char:FindFirstChildOfClass("Humanoid")
                    if not hrp or not hum or hum.Health <= 0 then
                        State.Target.GoalPos = nil
                        return
                    end

                    local bombChar = ScanGlobalBombHolder()
                    local iHaveBomb = (bombChar == char)
                    State.Target.HaveBomb = iHaveBomb
                    State.AIState.HaveBomb = iHaveBomb

                    if iHaveBomb then
                        local bestTarget, minDist = nil, math.huge
                        for _, p in ipairs(Players:GetPlayers()) do
                            if not IsTeammate(p) and IsInSameMatch(p, hrp) then
                                local eHRP = p.Character:FindFirstChild("HumanoidRootPart")
                                if eHRP and p.Character ~= bombChar then
                                    local d = (hrp.Position - eHRP.Position).Magnitude
                                    if d < minDist then
                                        minDist = d
                                        bestTarget = eHRP
                                    end
                                end
                            end
                        end

                        State.Target.TargetHRP = bestTarget
                        State.Target.HolderHRP = nil
                        State.Target.IsFlee = false
                        State.Target.Dist = minDist
                        State.AIState.TargetDist = minDist

                        if bestTarget then
                            UI.StatusPill.Text = "CACANDO (" .. math.floor(minDist) .. "m)"
                            UI.StatusPill.TextColor3 = Color3.fromRGB(255, 70, 120)
                            local vel = bestTarget.AssemblyLinearVelocity or Vector3.zero
                            local predPos = bestTarget.Position + (vel * 0.14)

                            if env.TBD_Config.ControlMode == "IA" and minDist > 12 then
                                local toT = Vector3.new(predPos.X - hrp.Position.X, 0, predPos.Z - hrp.Position.Z)
                                if toT.Magnitude > 0.1 then
                                    local right = toT.Unit:Cross(Vector3.new(0, 1, 0)).Unit
                                    if State.AIState.Directive == "FLANK_L" then
                                        predPos = predPos - right * 5.5
                                    elseif State.AIState.Directive == "FLANK_R" then
                                        predPos = predPos + right * 5.5
                                    end
                                end
                            end
                            State.Target.GoalPos = predPos
                        else
                            UI.StatusPill.Text = "SEM ALVOS"
                            UI.StatusPill.TextColor3 = Color3.fromRGB(160, 175, 200)
                            State.Target.GoalPos = nil
                        end
                    else
                        local holderHRP, holderDist = nil, math.huge
                        if bombChar and bombChar ~= char then
                            local bPlayer = Players:GetPlayerFromCharacter(bombChar)
                            if not bPlayer or IsInSameMatch(bPlayer, hrp) then
                                local bHRP = bombChar:FindFirstChild("HumanoidRootPart")
                                if bHRP then
                                    holderHRP = bHRP
                                    holderDist = (hrp.Position - bHRP.Position).Magnitude
                                end
                            end
                        end

                        State.Target.TargetHRP = nil
                        State.Target.HolderHRP = holderHRP
                        State.Target.IsFlee = true
                        State.Target.Dist = holderDist
                        State.AIState.HolderDist = holderDist

                        if holderHRP and holderDist < 52 then
                            UI.StatusPill.Text = "FUGINDO (" .. math.floor(holderDist) .. "m)"
                            UI.StatusPill.TextColor3 = Color3.fromRGB(0, 240, 255)
                            local away = Vector3.new(hrp.Position.X - holderHRP.Position.X, 0, hrp.Position.Z - holderHRP.Position.Z)
                            local escDir = away.Magnitude > 0.1 and away.Unit or Vector3.new(1, 0, 0)
                            State.Target.GoalPos = hrp.Position + escDir * 24
                        elseif holderHRP then
                            UI.StatusPill.Text = "SEGURO"
                            UI.StatusPill.TextColor3 = Color3.fromRGB(100, 245, 165)
                            State.Target.GoalPos = nil
                        else
                            UI.StatusPill.Text = "AGUARDANDO"
                            UI.StatusPill.TextColor3 = Color3.fromRGB(220, 200, 110)
                            State.Target.GoalPos = nil
                        end
                    end

                    if State.Target.GoalPos and hum:GetState() ~= Enum.HumanoidStateType.Climbing then
                        local diff = State.Target.GoalPos - hrp.Position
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
                            local ok = pcall(function() path:ComputeAsync(hrp.Position, State.Target.GoalPos) end)
                            if (not ok or path.Status ~= Enum.PathStatus.Success) and (State.Target.GoalPos.Y - hrp.Position.Y > 5) then
                                local ladder = FindNearestLadder(hrp.Position, State.Target.GoalPos)
                                if ladder then
                                    ok = pcall(function() path:ComputeAsync(hrp.Position, ladder.Position) end)
                                end
                            end
                            if ok and path.Status == Enum.PathStatus.Success then
                                State.Target.Waypoints = path:GetWaypoints()
                                State.Target.WpIndex = 2
                            else
                                State.Target.Waypoints = nil
                            end
                        else
                            State.Target.Waypoints = nil
                        end
                    end
                end)
            else
                State.Target.GoalPos = nil
                State.Target.Waypoints = nil
            end
        end
    end)

    -- ==================== THREAD 3: MOTOR 60HZ + SPEEDBYPASS + HITBOX 3 CAMADAS ==================== --

    local hasFireTouch = (type(firetouchinterest) == "function")
    local candidateAngles = {0, 24, -24, 52, -52, 85, -85, 120, -120}

    local function FireTouchOnEnemy(myChar, eChar, touchPart)
        if not hasFireTouch or not touchPart then return end
        local myHRP = myChar:FindFirstChild("HumanoidRootPart")
        local myTool = myChar:FindFirstChildOfClass("Tool")
        local bombHandle = myTool and (myTool:FindFirstChild("Handle") or myTool:FindFirstChildWhichIsA("BasePart"))

        for _, desc in ipairs(eChar:GetChildren()) do
            if desc:IsA("BasePart") and desc.Name ~= "TBD_MyReach" then
                pcall(function()
                    firetouchinterest(touchPart, desc, 0)
                    firetouchinterest(touchPart, desc, 1)
                    if bombHandle and bombHandle ~= touchPart then
                        firetouchinterest(bombHandle, desc, 0)
                        firetouchinterest(bombHandle, desc, 1)
                    end
                    if myHRP and myHRP ~= touchPart then
                        firetouchinterest(myHRP, desc, 0)
                        firetouchinterest(myHRP, desc, 1)
                    end
                end)
            end
        end
    end

    -- Reforco de HRP no RenderStepped para impedir o jogo de resetar o tamanho antes do frame
    local rsConn = RunService.RenderStepped:Connect(function()
        if not env.TBD_Config.Running then return end
        if env.TBD_Config.DirectHRP then
            local sz = env.TBD_Config.HitboxSize
            for _, p in ipairs(Players:GetPlayers()) do
                if p ~= LocalPlayer and not IsTeammate(p) and p.Character then
                    local eHRP = p.Character:FindFirstChild("HumanoidRootPart")
                    if eHRP then
                        eHRP.Size = Vector3.new(sz, sz, sz)
                        eHRP.Massless = true
                        eHRP.CanCollide = false
                        eHRP.CanTouch = true
                        eHRP.CanQuery = true
                        eHRP.Transparency = env.TBD_Config.ShowHitbox and 0.72 or 1
                    end
                end
            end
        end
    end)
    table.insert(Connections, rsConn)

    local hbConn = RunService.Heartbeat:Connect(function(dt)
        if not env.TBD_Config.Running then return end

        local myChar = LocalPlayer.Character
        local myHRP = myChar and myChar:FindFirstChild("HumanoidRootPart")
        local myHum = myChar and myChar:FindFirstChildOfClass("Humanoid")

        -- 1. MOTOR CONTINUO DE MOVIMENTO (60HZ SEM PARADINHAS)
        if env.TBD_Config.Trigger and myHRP and myHum and myHum.Health > 0 then
            local myPos = myHRP.Position
            local humState = myHum:GetState()

            if State.Target.IsFlee and State.Target.HolderHRP then
                local wantAnkle = (State.Target.Dist < 13.5 and env.TBD_Config.AutoAnkle) or (env.TBD_Config.ControlMode == "IA" and State.AIState.Directive == "ANKLE" and State.Target.Dist < 20)
                if wantAnkle and (os.clock() - State.LastAnkle > 1.3) then
                    TriggerAnkleBreak(State.Target.HolderHRP)
                end
            end

            local finalMoveDir = nil

            if os.clock() < State.AnkleBusyUntil and State.AnkleDir then
                finalMoveDir = State.AnkleDir
            elseif os.clock() < State.EscapeUntil and State.EscapeDir then
                finalMoveDir = State.EscapeDir
            elseif State.Target.GoalPos then
                local activeDest = State.Target.GoalPos

                if humState == Enum.HumanoidStateType.Climbing then
                    if State.Target.Waypoints and State.Target.Waypoints[State.Target.WpIndex] then
                        local wp = State.Target.Waypoints[State.Target.WpIndex]
                        if (wp.Position - myPos).Magnitude < 3.6 and State.Target.Waypoints[State.Target.WpIndex + 1] then
                            State.Target.WpIndex = State.Target.WpIndex + 1
                            wp = State.Target.Waypoints[State.Target.WpIndex]
                        end
                        activeDest = wp.Position
                        if wp.Position.Y <= myPos.Y + 1.5 and (Vector3.new(wp.Position.X, 0, wp.Position.Z) - Vector3.new(myPos.X, 0, myPos.Z)).Magnitude < 4 then
                            myHum.Jump = true
                        end
                    end
                    local flatClimb = Vector3.new(activeDest.X - myPos.X, 0, activeDest.Z - myPos.Z)
                    finalMoveDir = flatClimb.Magnitude > 0.1 and flatClimb.Unit or myHRP.CFrame.LookVector
                else
                    if State.Target.Waypoints and State.Target.Waypoints[State.Target.WpIndex] then
                        local wp = State.Target.Waypoints[State.Target.WpIndex]
                        local dWp = (Vector3.new(wp.Position.X, 0, wp.Position.Z) - Vector3.new(myPos.X, 0, myPos.Z)).Magnitude
                        if dWp < 4.0 and math.abs(wp.Position.Y - myPos.Y) < 4.5 then
                            State.Target.WpIndex = State.Target.WpIndex + 1
                            wp = State.Target.Waypoints[State.Target.WpIndex]
                        end
                        if wp then
                            if wp.Action == Enum.PathWaypointAction.Jump then myHum.Jump = true end
                            activeDest = wp.Position
                        end
                    end

                    local flatToGoal = Vector3.new(activeDest.X - myPos.X, 0, activeDest.Z - myPos.Z)
                    if flatToGoal.Magnitude > 0.4 then
                        local idealDir = flatToGoal.Unit
                        local bestScore, bestDir = -999, nil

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
                            local groundAcross = HasGroundAt(myPos + idealDir * 13, 14)
                            local highWall = CastWallRay(myPos + Vector3.new(0, 3.2, 0), idealDir, 5.2)
                            if (State.Target.IsFlee and State.Target.Dist < 22 and groundAcross) or (not highWall and HasGroundAt(myPos + idealDir * 5.2, 14)) then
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
                if env.TBD_Config.JumpPlayers and humState ~= Enum.HumanoidStateType.Climbing then
                    for _, p in ipairs(Players:GetPlayers()) do
                        if p ~= LocalPlayer and p.Character then
                            local oHRP = p.Character:FindFirstChild("HumanoidRootPart")
                            if oHRP and oHRP ~= State.Target.TargetHRP then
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

                if not State.LastStuckPos then
                    State.LastStuckPos = myPos
                    State.StuckTime = os.clock()
                elseif os.clock() - State.StuckTime > 0.35 then
                    local moved = (myPos - State.LastStuckPos).Magnitude
                    State.LastStuckPos = myPos
                    State.StuckTime = os.clock()
                    if moved < 1.1 and humState ~= Enum.HumanoidStateType.Climbing then
                        myHum.Jump = true
                        local perp = RotateVectorY(finalMoveDir, (math.random() > 0.5) and 95 or -95)
                        State.EscapeDir = perp
                        State.EscapeUntil = os.clock() + 0.28
                        finalMoveDir = perp
                    end
                end

                myHum:Move(finalMoveDir, false)

                if env.TBD_Config.ShiftLock and humState ~= Enum.HumanoidStateType.Climbing then
                    myHum.AutoRotate = false
                    local lookDir = finalMoveDir
                    if State.Target.HaveBomb and State.Target.TargetHRP then
                        local tDir = Vector3.new(State.Target.TargetHRP.Position.X - myPos.X, 0, State.Target.TargetHRP.Position.Z - myPos.Z)
                        if tDir.Magnitude > 0.2 then lookDir = tDir.Unit end
                    elseif State.Target.IsFlee and State.Target.HolderHRP and State.Target.Dist < 19 then
                        local hDir = Vector3.new(State.Target.HolderHRP.Position.X - myPos.X, 0, State.Target.HolderHRP.Position.Z - myPos.Z)
                        if hDir.Magnitude > 0.2 then lookDir = hDir.Unit end
                    end

                    if env.TBD_Config.PassFlick and State.Target.HaveBomb and State.Target.TargetHRP and State.Target.Dist <= 9.5 then
                        if os.clock() - State.LastFlick > 0.4 then
                            State.LastFlick = os.clock()
                            State.FlickUntil = os.clock() + 0.1
                        end
                    end

                    if os.clock() < State.FlickUntil and State.Target.TargetHRP then
                        local snapDir = RotateVectorY(lookDir, (math.sin(os.clock() * 60) >= 0) and 28 or -28)
                        myHRP.CFrame = CFrame.lookAt(myPos, myPos + snapDir)
                    else
                        myHRP.CFrame = myHRP.CFrame:Lerp(CFrame.lookAt(myPos, myPos + lookDir), 0.45)
                    end
                else
                    myHum.AutoRotate = true
                end
            else
                myHum:Move(Vector3.zero, false)
                myHum.AutoRotate = true
            end
        end

        -- 2. SPEEDBOOST BYPASS PURO (Nao mexe no WalkSpeed e nao trava em rampas!)
        if env.TBD_Config.SpeedBoost and myHum and myHRP and myHum.Health > 0 then
            local moveDir = myHum.MoveDirection
            if moveDir.Magnitude > 0.05 and myHum:GetState() ~= Enum.HumanoidStateType.Climbing then
                local currentBase = math.min(myHum.WalkSpeed, 16)
                local extraSpd = math.max(0, env.TBD_Config.SpeedValue - currentBase)
                if extraSpd > 0.2 then
                    local dirUnit = Vector3.new(moveDir.X, 0, moveDir.Z)
                    if dirUnit.Magnitude > 0.01 then
                        dirUnit = dirUnit.Unit
                        local step = dirUnit * (extraSpd * dt)
                        if not CheckSpeedWall(myHRP, dirUnit, step.Magnitude + 1.8) then
                            myHRP.CFrame = myHRP.CFrame + step
                        end
                    end
                end
            end
        end

        -- 3. HITBOX 3 CAMADAS (NOVO CORPO + REVERSE HITBOX + HRP REAL) + ESP
        local bombChar = ScanGlobalBombHolder()
        local iHaveBomb = (myChar ~= nil and bombChar == myChar)
        local touchPart = nil
        local sz = env.TBD_Config.HitboxSize

        if myChar then
            local tool = myChar:FindFirstChildOfClass("Tool")
            if tool then
                touchPart = tool:FindFirstChild("Handle") or tool:FindFirstChildWhichIsA("BasePart")
            end
            if not touchPart then touchPart = myHRP end

            -- REVERSE HITBOX (Expande sua propria bomba / cria aura fisica de toque em voce)
            local myReach = myChar:FindFirstChild("TBD_MyReach")
            if env.TBD_Config.ReverseHitbox and myHRP then
                if tool and touchPart and touchPart:IsA("BasePart") then
                    touchPart.Massless = true
                    touchPart.CanCollide = false
                    touchPart.CanTouch = true
                    touchPart.Size = Vector3.new(sz * 0.7, sz * 0.7, sz * 0.7)
                end
                if not myReach then
                    myReach = Instance.new("Part")
                    myReach.Name = "TBD_MyReach"
                    myReach.Shape = Enum.PartType.Ball
                    myReach.Anchored = false
                    myReach.CanCollide = false
                    myReach.CanTouch = true
                    myReach.CanQuery = true
                    myReach.Massless = true
                    myReach.Material = Enum.Material.ForceField
                    myReach.Color = Color3.fromRGB(255, 42, 109)
                    myReach.Size = Vector3.new(sz, sz, sz)
                    myReach.CFrame = myHRP.CFrame
                    pcall(function() myReach.CollisionGroup = myHRP.CollisionGroup end)
                    myReach.Parent = myChar

                    local w = Instance.new("WeldConstraint")
                    w.Part0 = myHRP
                    w.Part1 = myReach
                    w.Parent = myReach

                    myReach.Touched:Connect(function(hit)
                        if hit and hit.Parent and hit.Parent ~= myChar and hit.Parent:FindFirstChildOfClass("Humanoid") then
                            local tp = Players:GetPlayerFromCharacter(hit.Parent)
                            if tp and not IsTeammate(tp) and ScanGlobalBombHolder() == myChar then
                                FireTouchOnEnemy(myChar, hit.Parent, touchPart)
                            end
                        end
                    end)
                end
                myReach.Size = Vector3.new(sz, sz, sz)
                myReach.Transparency = env.TBD_Config.ShowHitbox and 0.78 or 1
            elseif myReach then
                myReach:Destroy()
            end
        end

        for _, player in ipairs(Players:GetPlayers()) do
            if player ~= LocalPlayer and player.Character then
                local eChar = player.Character
                local eHRP = eChar:FindFirstChild("HumanoidRootPart")
                local isMate = IsTeammate(player)

                -- NOVO CORPO PROXY SOLDADO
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
                            if mc and hit and hit:IsDescendantOf(mc) and ScanGlobalBombHolder() == mc then
                                local tp = nil
                                local tl = mc:FindFirstChildOfClass("Tool")
                                if tl then tp = tl:FindFirstChild("Handle") or tl:FindFirstChildWhichIsA("BasePart") end
                                FireTouchOnEnemy(mc, eChar, tp or mc:FindFirstChild("HumanoidRootPart"))
                            end
                        end)
                    end
                    proxy.Size = Vector3.new(sz, sz, sz)
                    proxy.Transparency = env.TBD_Config.ShowHitbox and 0.68 or 1

                    if iHaveBomb and myHRP and (myHRP.Position - eHRP.Position).Magnitude <= (sz * 0.85) then
                        if os.clock() - State.LastTouchFire > 0.04 then
                            State.LastTouchFire = os.clock()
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
                    eHRP.CanTouch = true
                    eHRP.Transparency = env.TBD_Config.ShowHitbox and 0.72 or 1
                elseif eHRP and not env.TBD_Config.DirectHRP and eHRP.Size ~= Vector3.new(2, 2, 1) then
                    eHRP.Size = Vector3.new(2, 2, 1)
                    eHRP.Transparency = 1
                end

                -- ESP HIGHLIGHT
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
                    if eChar == bombChar then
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

    -- ==================== ANIMACAO DA INTRO ==================== --

    task.spawn(function()
        pcall(function()
            TweenService:Create(UI.BarFill, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.new(0.5, 0, 1, 0) }):Play()
        end)
        task.wait(0.45)
        UI.IntroSub.Text = "Sincronizando Multi-IA & Hitboxes..."
        pcall(function()
            TweenService:Create(UI.BarFill, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.new(1, 0, 1, 0) }):Play()
        end)
        task.wait(0.5)
        UI.IntroSub.Text = "Pronto!"
        task.wait(0.2)

        pcall(function()
            TweenService:Create(UI.IntroCard, TweenInfo.new(0.25), {BackgroundTransparency = 1}):Play()
            TweenService:Create(UI.IntroTitle, TweenInfo.new(0.22), {TextTransparency = 1}):Play()
            TweenService:Create(UI.IntroSub, TweenInfo.new(0.22), {TextTransparency = 1}):Play()
            TweenService:Create(UI.IntroStroke, TweenInfo.new(0.22), {Transparency = 1}):Play()
            TweenService:Create(UI.BarTrack, TweenInfo.new(0.22), {BackgroundTransparency = 1}):Play()
            TweenService:Create(UI.BarFill, TweenInfo.new(0.22), {BackgroundTransparency = 1}):Play()
        end)
        task.wait(0.26)
        UI.IntroCard:Destroy()

        UI.FloatBtn.Visible = true
        UI.MainFrame.Visible = true
        Notify("APEX v7.0", "Carregado! Motor 60Hz, Bypass Speed e Hitbox 3 Camadas.")
    end)
end, function(err)
    return tostring(err)
end)

if not okMain then
    warn("Erro Apex v7.0: " .. tostring(errMain))
    Notify("Erro no Script", tostring(errMain))
end
