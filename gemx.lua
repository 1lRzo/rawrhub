-- TIMEBOMB DUELS | APEX HUB v7.0 (Minimalist Pro + CFrame Speed)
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
local Lighting = game:GetService("Lighting")
local VirtualUser = game:GetService("VirtualUser")
local Workspace = game:GetService("Workspace")

local function Notify(title, text)
    pcall(function()
        StarterGui:SetCore("SendNotification", {
            Title = title,
            Text = text,
            Duration = 3.5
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

    -- ==================== MODELOS LLM ==================== --

    local ModelList = {
        {
            Id = "mimo-v2.6-flash:free",
            Provider = "TokenHarbor",
            Tag = "TOKENHARBOR // FREE",
            Url = "https://tokenharbor.ai/v1/chat/completions",
            ApiKey = "thk_live_34mgJWfbFIVxLtuqGkyXAMDPtY_7qr_8VYP2UKsINMlvzn6wwZemz5s9fhnFrrmx",
        },
        {
            Id = "community/scriptsnsenses-sys/gpt-6-luna:free",
            Provider = "Pollinations",
            Tag = "POLLINATIONS // FREE",
            Url = "https://gen.pollinations.ai/v1/chat/completions",
            ApiKey = "sk_wFTJzeMtd6JRNKagK4C68tEOo6BcBgrx",
        },
        {
            Id = "community/chirag-gamer/gpt-oss-120b",
            Provider = "Pollinations",
            Tag = "POLLINATIONS // 120B",
            Url = "https://gen.pollinations.ai/v1/chat/completions",
            ApiKey = "sk_wFTJzeMtd6JRNKagK4C68tEOo6BcBgrx",
        },
        {
            Id = "gpt-6-luna",
            Provider = "CoArena",
            Tag = "COARENA // LUNA",
            Url = "https://coarena.ai/api/v1/chat/completions",
            ApiKey = "coa_16caada09c8414e36108d6530602d8bb",
        },
        {
            Id = "deepseek-v4-1-flash-1017",
            Provider = "CoArena",
            Tag = "COARENA // DEEPSEEK",
            Url = "https://coarena.ai/api/v1/chat/completions",
            ApiKey = "coa_16caada09c8414e36108d6530602d8bb",
        },
        {
            Id = "gemini-3-8-flash",
            Provider = "CoArena",
            Tag = "COARENA // GEMINI",
            Url = "https://coarena.ai/api/v1/chat/completions",
            ApiKey = "coa_16caada09c8414e36108d6530602d8bb",
        },
    }

    -- ==================== CONFIGURACAO GLOBAL ==================== --

    env.TBD_Config = {
        -- Auto / Bot
        Trigger = false,
        ControlMode = "MOTOR", -- "MOTOR" ou "IA"
        AutoTouch = true,
        SmoothAim = true,
        AutoJump = true,
        ArenaFilter = true,
        TeamCheck = true,

        -- Movimento (CFrame)
        CFrameSpeed = false,
        SpeedValue = 28,
        AutoAnkle = true,
        AnkleButton = false,
        InfiniteJump = false,
        AntiVoid = false,

        -- Combate / Hitbox
        ProxyHitbox = false,
        DirectHRP = false,
        ShowHitbox = true,
        HitboxSize = 7.5,
        PassFlick = false,

        -- Visual / ESP
        ESP = false,
        ESPTags = false,
        TargetTracer = false,
        FullBright = false,

        -- IA & Sistema
        ModelIndex = 1,
        AutoSwitchAI = true,
        AntiAFK = true,
        Running = true
    }

    local Connections = {}

    local function SafeFont(primary, fallback)
        local ok, font = pcall(function() return Enum.Font[primary] end)
        if ok and font then return font end
        return Enum.Font[fallback] or Enum.Font.SourceSansBold
    end

    local FontBold = SafeFont("GothamBold", "SourceSansBold")
    local FontSemi = SafeFont("GothamMedium", "SourceSansSemibold")
    local FontReg  = SafeFont("Gotham", "SourceSans")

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

    local bombKeywords = {"bomb", "tnt", "fuse", "dynamite", "c4", "potato", "timebomb"}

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
            if v == true and (NameHasBomb(k) or string.find(string.lower(k), "hold") or string.find(string.lower(k), "hasbomb")) then
                return true
            end
        end
        if player then
            for k, v in pairs(player:GetAttributes()) do
                if v == true and (NameHasBomb(k) or string.find(string.lower(k), "hold") or string.find(string.lower(k), "hasbomb")) then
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
                elseif (item:IsA("Model") or item:IsA("BasePart") or item:IsA("Accessory")) and NameHasBomb(item.Name) then
                    return true
                elseif item:IsA("BoolValue") and item.Value == true and (NameHasBomb(item.Name) or string.find(string.lower(item.Name), "hold")) then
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
        if diff.Magnitude > 180 or math.abs(diff.Y) > 75 then return false end

        return true
    end

    -- ==================== VETORES & SENSORES DE MAPA (SEM FALSO BLOQUEIO) ==================== --

    local function SafeUnit(vec, fallback)
        if vec and vec.Magnitude > 0.001 then
            return vec.Unit
        end
        return fallback
    end

    local function GetRightVector(dir)
        local flat = Vector3.new(dir.X, 0, dir.Z)
        if flat.Magnitude < 0.001 then
            return Vector3.new(1, 0, 0)
        end
        return flat.Unit:Cross(Vector3.new(0, 1, 0)).Unit
    end

    local function RotateVectorY(vec, deg)
        local unitVec = SafeUnit(Vector3.new(vec.X, 0, vec.Z), Vector3.new(0, 0, -1))
        local rad = math.rad(deg)
        local c = math.cos(rad)
        local s = math.sin(rad)
        return Vector3.new(unitVec.X * c - unitVec.Z * s, 0, unitVec.X * s + unitVec.Z * c).Unit
    end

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
        local result = Workspace:Raycast(pos + Vector3.new(0, 3.0, 0), Vector3.new(0, -(maxDepth or 18), 0), params)
        return result ~= nil
    end

    -- Raios na altura do peito (+0.85 studs) para nao travar em rampas, escadas ou pisos irregulares
    local function CheckWallChest(hrp, dir, dist)
        local unitDir = SafeUnit(Vector3.new(dir.X, 0, dir.Z), nil)
        if not unitDir then return false, nil end
        local right = GetRightVector(unitDir)
        local params = GetMapRaycastParams()
        local chestBase = hrp.Position + Vector3.new(0, 0.85, 0)
        local offsets = {Vector3.new(0, 0, 0), right * 1.15, -right * 1.15}
        for _, off in ipairs(offsets) do
            local hit = Workspace:Raycast(chestBase + off, unitDir * dist, params)
            if hit and hit.Instance and hit.Instance.CanCollide then
                -- Ignora rampas suaves (normal apontando majoritariamente para cima)
                if hit.Normal.Y < 0.65 then
                    return true, hit
                end
            end
        end
        return false, nil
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

    -- ==================== ARRASTE TOUCH / MOUSE ==================== --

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

        local eConn = UserInputService.InputEnded:Connect(function(input)
            if not dragging then return end
            if input == activeInput or input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                dragging = false
                activeInput = nil
                if onTapCallback and movedDist < 12 then
                    task.spawn(onTapCallback)
                end
            end
        end)

        table.insert(Connections, bConn)
        table.insert(Connections, uConn)
        table.insert(Connections, eConn)
    end

    -- ==================== PALETA MINIMALISTA PRO ==================== --

    local Theme = {
        Bg         = Color3.fromRGB(11, 13, 18),
        Sidebar    = Color3.fromRGB(15, 18, 25),
        Surface    = Color3.fromRGB(20, 24, 34),
        SurfaceHov = Color3.fromRGB(27, 32, 45),
        Border     = Color3.fromRGB(36, 42, 58),
        Accent     = Color3.fromRGB(56, 189, 248), -- Sky Cyan limpo
        AccentDark = Color3.fromRGB(14, 116, 144),
        Danger     = Color3.fromRGB(244, 63, 94),
        Success    = Color3.fromRGB(52, 211, 153),
        TextMain   = Color3.fromRGB(241, 245, 249),
        TextMuted  = Color3.fromRGB(148, 163, 184),
        TextDim    = Color3.fromRGB(100, 116, 139),
    }

    local ScreenGui = Instance.new("ScreenGui")
    ScreenGui.Name = "TBD_ApexHub_V7"
    ScreenGui.ResetOnSpawn = false
    ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    SafeParentGui(ScreenGui)

    -- Botao Flutuante Minimalista (Pill)
    local FloatBtn = Instance.new("TextButton")
    FloatBtn.Name = "ApexFloatBtn"
    FloatBtn.Parent = ScreenGui
    FloatBtn.BackgroundColor3 = Theme.Bg
    FloatBtn.Position = UDim2.new(0.025, 0, 0.18, 0)
    FloatBtn.Size = UDim2.new(0, 64, 0, 32)
    FloatBtn.AutoButtonColor = false
    FloatBtn.Active = true
    FloatBtn.Font = FontBold
    FloatBtn.Text = "APEX"
    FloatBtn.TextColor3 = Theme.Accent
    FloatBtn.TextSize = 12

    local FloatCorner = Instance.new("UICorner")
    FloatCorner.CornerRadius = UDim.new(0, 8)
    FloatCorner.Parent = FloatBtn

    local FloatStroke = Instance.new("UIStroke")
    FloatStroke.Color = Theme.Border
    FloatStroke.Thickness = 1.2
    FloatStroke.Parent = FloatBtn

    -- Botao Rapido ANKLE (Minimalista)
    local AnkleBtn = Instance.new("TextButton")
    AnkleBtn.Name = "AnkleQuickBtn"
    AnkleBtn.Parent = ScreenGui
    AnkleBtn.BackgroundColor3 = Theme.Bg
    AnkleBtn.Position = UDim2.new(0.025, 0, 0.28, 0)
    AnkleBtn.Size = UDim2.new(0, 64, 0, 34)
    AnkleBtn.AutoButtonColor = false
    AnkleBtn.Active = true
    AnkleBtn.Visible = false
    AnkleBtn.Font = FontBold
    AnkleBtn.Text = "ANKLE"
    AnkleBtn.TextColor3 = Theme.TextMain
    AnkleBtn.TextSize = 11

    local AC = Instance.new("UICorner")
    AC.CornerRadius = UDim.new(0, 8)
    AC.Parent = AnkleBtn

    local AS = Instance.new("UIStroke")
    AS.Color = Theme.Accent
    AS.Thickness = 1.2
    AS.Parent = AnkleBtn

    -- Janela Principal (444 x 292 - Compacta & Profissional)
    local MainFrame = Instance.new("Frame")
    MainFrame.Name = "MainFrame"
    MainFrame.Parent = ScreenGui
    MainFrame.BackgroundColor3 = Theme.Bg
    MainFrame.Position = UDim2.new(0.5, -222, 0.5, -146)
    MainFrame.Size = UDim2.new(0, 444, 0, 292)
    MainFrame.Active = true
    MainFrame.ClipsDescendants = true

    local MainCorner = Instance.new("UICorner")
    MainCorner.CornerRadius = UDim.new(0, 10)
    MainCorner.Parent = MainFrame

    local MainStroke = Instance.new("UIStroke")
    MainStroke.Color = Theme.Border
    MainStroke.Thickness = 1
    MainStroke.Parent = MainFrame

    -- Top Header Bar (38px)
    local Header = Instance.new("Frame")
    Header.Parent = MainFrame
    Header.BackgroundColor3 = Theme.Sidebar
    Header.BorderSizePixel = 0
    Header.Size = UDim2.new(1, 0, 0, 38)
    Header.Active = true

    local HeaderDivider = Instance.new("Frame")
    HeaderDivider.Parent = Header
    HeaderDivider.BackgroundColor3 = Theme.Border
    HeaderDivider.BorderSizePixel = 0
    HeaderDivider.Position = UDim2.new(0, 0, 1, -1)
    HeaderDivider.Size = UDim2.new(1, 0, 0, 1)

    local Title = Instance.new("TextLabel")
    Title.Parent = Header
    Title.BackgroundTransparency = 1
    Title.Position = UDim2.new(0, 14, 0, 0)
    Title.Size = UDim2.new(0, 130, 1, 0)
    Title.Font = FontBold
    Title.Text = "APEX HUB  <font color='#38BDF8'>v7.0</font>"
    Title.RichText = true
    Title.TextColor3 = Theme.TextMain
    Title.TextSize = 13
    Title.TextXAlignment = Enum.TextXAlignment.Left

    local StatusBadge = Instance.new("TextLabel")
    StatusBadge.Parent = Header
    StatusBadge.BackgroundColor3 = Theme.Surface
    StatusBadge.Position = UDim2.new(0, 148, 0.5, -10)
    StatusBadge.Size = UDim2.new(0, 150, 0, 20)
    StatusBadge.Font = FontSemi
    StatusBadge.Text = "STATUS: STANDBY"
    StatusBadge.TextColor3 = Theme.TextMuted
    StatusBadge.TextSize = 10

    local SBC = Instance.new("UICorner")
    SBC.CornerRadius = UDim.new(0, 5)
    SBC.Parent = StatusBadge

    local SBS = Instance.new("UIStroke")
    SBS.Color = Theme.Border
    SBS.Thickness = 1
    SBS.Parent = StatusBadge

    local MinBtn = Instance.new("TextButton")
    MinBtn.Parent = Header
    MinBtn.BackgroundTransparency = 1
    MinBtn.Position = UDim2.new(1, -36, 0, 0)
    MinBtn.Size = UDim2.new(0, 36, 1, 0)
    MinBtn.Font = FontBold
    MinBtn.Text = "—"
    MinBtn.TextColor3 = Theme.TextMuted
    MinBtn.TextSize = 14

    -- Left Sidebar Navigation (116px)
    local Sidebar = Instance.new("Frame")
    Sidebar.Parent = MainFrame
    Sidebar.BackgroundColor3 = Theme.Sidebar
    Sidebar.BorderSizePixel = 0
    Sidebar.Position = UDim2.new(0, 0, 0, 38)
    Sidebar.Size = UDim2.new(0, 116, 1, -38)

    local SideDivider = Instance.new("Frame")
    SideDivider.Parent = Sidebar
    SideDivider.BackgroundColor3 = Theme.Border
    SideDivider.BorderSizePixel = 0
    SideDivider.Position = UDim2.new(1, -1, 0, 0)
    SideDivider.Size = UDim2.new(0, 1, 1, 0)

    local SideList = Instance.new("UIListLayout")
    SideList.Parent = Sidebar
    SideList.HorizontalAlignment = Enum.HorizontalAlignment.Center
    SideList.SortOrder = Enum.SortOrder.LayoutOrder
    SideList.Padding = UDim.new(0, 4)

    local SidePad = Instance.new("UIPadding")
    SidePad.Parent = Sidebar
    SidePad.PaddingTop = UDim.new(0, 10)
    SidePad.PaddingLeft = UDim.new(0, 8)
    SidePad.PaddingRight = UDim.new(0, 8)

    -- Content Area
    local ContentArea = Instance.new("Frame")
    ContentArea.Parent = MainFrame
    ContentArea.BackgroundTransparency = 1
    ContentArea.Position = UDim2.new(0, 124, 0, 44)
    ContentArea.Size = UDim2.new(1, -132, 1, -50)

    local function CreatePage()
        local sf = Instance.new("ScrollingFrame")
        sf.Parent = ContentArea
        sf.BackgroundTransparency = 1
        sf.BorderSizePixel = 0
        sf.Size = UDim2.new(1, 0, 1, 0)
        sf.CanvasSize = UDim2.new(0, 0, 0, 200)
        sf.ScrollBarThickness = 2
        sf.ScrollBarImageColor3 = Theme.Border
        sf.Visible = false

        local list = Instance.new("UIListLayout")
        list.Parent = sf
        list.HorizontalAlignment = Enum.HorizontalAlignment.Center
        list.SortOrder = Enum.SortOrder.LayoutOrder
        list.Padding = UDim.new(0, 6)

        list:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
            sf.CanvasSize = UDim2.new(0, 0, 0, list.AbsoluteContentSize.Y + 10)
        end)
        return sf
    end

    local PageAuto     = CreatePage()
    local PageMovement = CreatePage()
    local PageCombat   = CreatePage()
    local PageVisual   = CreatePage()
    local PageSystem   = CreatePage()
    PageAuto.Visible = true

    local TabItems = {}
    local function CreateSidebarTab(label, targetPage, isActive)
        local btn = Instance.new("TextButton")
        btn.Parent = Sidebar
        btn.Size = UDim2.new(1, 0, 0, 32)
        btn.BackgroundColor3 = isActive and Theme.Surface or Theme.Sidebar
        btn.AutoButtonColor = false
        btn.Font = isActive and FontBold or FontSemi
        btn.Text = "   " .. label
        btn.TextColor3 = isActive and Theme.TextMain or Theme.TextMuted
        btn.TextSize = 11
        btn.TextXAlignment = Enum.TextXAlignment.Left

        local c = Instance.new("UICorner")
        c.CornerRadius = UDim.new(0, 6)
        c.Parent = btn

        local indicator = Instance.new("Frame")
        indicator.Parent = btn
        indicator.BackgroundColor3 = Theme.Accent
        indicator.BorderSizePixel = 0
        indicator.Position = UDim2.new(0, 0, 0.2, 0)
        indicator.Size = UDim2.new(0, 3, 0.6, 0)
        indicator.Visible = isActive

        local ic = Instance.new("UICorner")
        ic.CornerRadius = UDim.new(1, 0)
        ic.Parent = indicator

        table.insert(TabItems, {Btn = btn, Page = targetPage, Bar = indicator})

        btn.Activated:Connect(function()
            for _, item in ipairs(TabItems) do
                local active = (item.Btn == btn)
                item.Page.Visible = active
                item.Bar.Visible = active
                item.Btn.BackgroundColor3 = active and Theme.Surface or Theme.Sidebar
                item.Btn.TextColor3 = active and Theme.TextMain or Theme.TextMuted
                item.Btn.Font = active and FontBold or FontSemi
            end
        end)
    end

    CreateSidebarTab("Auto / Bot", PageAuto, true)
    CreateSidebarTab("Movimento", PageMovement, false)
    CreateSidebarTab("Combate", PageCombat, false)
    CreateSidebarTab("Visual & ESP", PageVisual, false)
    CreateSidebarTab("IA & Sistema", PageSystem, false)

    -- ==================== COMPONENTES MINIMALISTAS ==================== --

    local function AddSectionLabel(parentPage, text)
        local lbl = Instance.new("TextLabel")
        lbl.Parent = parentPage
        lbl.BackgroundTransparency = 1
        lbl.Size = UDim2.new(1, -4, 0, 18)
        lbl.Font = FontBold
        lbl.Text = string.upper(text)
        lbl.TextColor3 = Theme.TextDim
        lbl.TextSize = 9
        lbl.TextXAlignment = Enum.TextXAlignment.Left
    end

    local function AddSwitch(parentPage, titleTxt, descTxt, defaultVal, callback)
        local row = Instance.new("Frame")
        row.Parent = parentPage
        row.BackgroundColor3 = Theme.Surface
        row.Size = UDim2.new(1, -4, 0, 42)

        local rc = Instance.new("UICorner")
        rc.CornerRadius = UDim.new(0, 7)
        rc.Parent = row

        local rs = Instance.new("UIStroke")
        rs.Color = Theme.Border
        rs.Thickness = 1
        rs.Parent = row

        local tLbl = Instance.new("TextLabel")
        tLbl.Parent = row
        tLbl.BackgroundTransparency = 1
        tLbl.Position = UDim2.new(0, 10, 0, 5)
        tLbl.Size = UDim2.new(0.75, 0, 0, 16)
        tLbl.Font = FontSemi
        tLbl.Text = titleTxt
        tLbl.TextColor3 = Theme.TextMain
        tLbl.TextSize = 11
        tLbl.TextXAlignment = Enum.TextXAlignment.Left

        local dLbl = Instance.new("TextLabel")
        dLbl.Parent = row
        dLbl.BackgroundTransparency = 1
        dLbl.Position = UDim2.new(0, 10, 0, 21)
        dLbl.Size = UDim2.new(0.75, 0, 0, 14)
        dLbl.Font = FontReg
        dLbl.Text = descTxt
        dLbl.TextColor3 = Theme.TextDim
        dLbl.TextSize = 9
        dLbl.TextXAlignment = Enum.TextXAlignment.Left

        local pill = Instance.new("TextButton")
        pill.Parent = row
        pill.Text = ""
        pill.AutoButtonColor = false
        pill.Position = UDim2.new(1, -46, 0.5, -10)
        pill.Size = UDim2.new(0, 36, 0, 20)
        pill.BackgroundColor3 = defaultVal and Theme.Accent or Color3.fromRGB(36, 42, 58)

        local pc = Instance.new("UICorner")
        pc.CornerRadius = UDim.new(1, 0)
        pc.Parent = pill

        local dot = Instance.new("Frame")
        dot.Parent = pill
        dot.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
        dot.Size = UDim2.new(0, 14, 0, 14)
        dot.Position = defaultVal and UDim2.new(1, -17, 0.5, -7) or UDim2.new(0, 3, 0.5, -7)

        local dc = Instance.new("UICorner")
        dc.CornerRadius = UDim.new(1, 0)
        dc.Parent = dot

        local state = defaultVal
        pill.Activated:Connect(function()
            state = not state
            pcall(function()
                TweenService:Create(pill, TweenInfo.new(0.14), {
                    BackgroundColor3 = state and Theme.Accent or Color3.fromRGB(36, 42, 58)
                }):Play()
                TweenService:Create(dot, TweenInfo.new(0.14), {
                    Position = state and UDim2.new(1, -17, 0.5, -7) or UDim2.new(0, 3, 0.5, -7)
                }):Play()
            end)
            callback(state)
        end)
    end

    local function AddStepper(parentPage, titleTxt, suffix, minVal, maxVal, step, defaultVal, callback)
        local row = Instance.new("Frame")
        row.Parent = parentPage
        row.BackgroundColor3 = Theme.Surface
        row.Size = UDim2.new(1, -4, 0, 36)

        local rc = Instance.new("UICorner")
        rc.CornerRadius = UDim.new(0, 7)
        rc.Parent = row

        local rs = Instance.new("UIStroke")
        rs.Color = Theme.Border
        rs.Thickness = 1
        rs.Parent = row

        local tLbl = Instance.new("TextLabel")
        tLbl.Parent = row
        tLbl.BackgroundTransparency = 1
        tLbl.Position = UDim2.new(0, 10, 0, 0)
        tLbl.Size = UDim2.new(0.52, 0, 1, 0)
        tLbl.Font = FontSemi
        tLbl.Text = titleTxt
        tLbl.TextColor3 = Theme.TextMain
        tLbl.TextSize = 11
        tLbl.TextXAlignment = Enum.TextXAlignment.Left

        local valLbl = Instance.new("TextLabel")
        valLbl.Parent = row
        valLbl.BackgroundTransparency = 1
        valLbl.Position = UDim2.new(1, -86, 0, 0)
        valLbl.Size = UDim2.new(0, 48, 1, 0)
        valLbl.Font = FontBold
        valLbl.Text = tostring(defaultVal) .. (suffix or "")
        valLbl.TextColor3 = Theme.Accent
        valLbl.TextSize = 11

        local function makeBtn(txt, pos)
            local b = Instance.new("TextButton")
            b.Parent = row
            b.BackgroundColor3 = Theme.Sidebar
            b.Position = pos
            b.Size = UDim2.new(0, 24, 0, 22)
            b.Font = FontBold
            b.Text = txt
            b.TextColor3 = Theme.TextMain
            b.TextSize = 13
            local bc = Instance.new("UICorner")
            bc.CornerRadius = UDim.new(0, 5)
            bc.Parent = b
            local bs = Instance.new("UIStroke")
            bs.Color = Theme.Border
            bs.Thickness = 1
            bs.Parent = b
            return b
        end

        local minusBtn = makeBtn("-", UDim2.new(1, -114, 0.5, -11))
        local plusBtn  = makeBtn("+", UDim2.new(1, -34, 0.5, -11))

        local current = defaultVal
        minusBtn.Activated:Connect(function()
            current = math.max(minVal, math.floor((current - step) * 10 + 0.5) / 10)
            valLbl.Text = tostring(current) .. (suffix or "")
            callback(current)
        end)
        plusBtn.Activated:Connect(function()
            current = math.min(maxVal, math.floor((current + step) * 10 + 0.5) / 10)
            valLbl.Text = tostring(current) .. (suffix or "")
            callback(current)
        end)
    end

    -- ==================== ABA 1: AUTO / BOT ==================== --

    AddSectionLabel(PageAuto, "Automacao Principal")

    AddSwitch(PageAuto, "Trigger Auto-Play", "Anda fluido para cacar alvo ou fugir da bomba", false, function(v)
        env.TBD_Config.Trigger = v
        if not v then
            StatusBadge.Text = "STATUS: STANDBY"
            StatusBadge.TextColor3 = Theme.TextMuted
            local c = LocalPlayer.Character
            local h = c and c:FindFirstChildOfClass("Humanoid")
            if h then
                h.AutoRotate = true
                h:Move(Vector3.zero, false)
            end
        end
    end)

    -- Seletor Compacto de Modo (Motor vs IA)
    local ModeRow = Instance.new("Frame")
    ModeRow.Parent = PageAuto
    ModeRow.BackgroundColor3 = Theme.Surface
    ModeRow.Size = UDim2.new(1, -4, 0, 36)
    local MRC = Instance.new("UICorner")
    MRC.CornerRadius = UDim.new(0, 7)
    MRC.Parent = ModeRow
    local MRS = Instance.new("UIStroke")
    MRS.Color = Theme.Border
    MRS.Parent = ModeRow

    local BtnMotor = Instance.new("TextButton")
    BtnMotor.Parent = ModeRow
    BtnMotor.Position = UDim2.new(0, 5, 0.5, -13)
    BtnMotor.Size = UDim2.new(0.48, 0, 0, 26)
    BtnMotor.BackgroundColor3 = Theme.Accent
    BtnMotor.Font = FontBold
    BtnMotor.Text = "Motor 60Hz (0ms)"
    BtnMotor.TextColor3 = Theme.Bg
    BtnMotor.TextSize = 10
    local BMC = Instance.new("UICorner")
    BMC.CornerRadius = UDim.new(0, 5)
    BMC.Parent = BtnMotor

    local BtnAI = Instance.new("TextButton")
    BtnAI.Parent = ModeRow
    BtnAI.Position = UDim2.new(0.505, 0, 0.5, -13)
    BtnAI.Size = UDim2.new(0.48, 0, 0, 26)
    BtnAI.BackgroundColor3 = Theme.Sidebar
    BtnAI.Font = FontBold
    BtnAI.Text = "IA Tatica (LLM)"
    BtnAI.TextColor3 = Theme.TextMuted
    BtnAI.TextSize = 10
    local BAC = Instance.new("UICorner")
    BAC.CornerRadius = UDim.new(0, 5)
    BAC.Parent = BtnAI

    local function SetControlMode(mode)
        env.TBD_Config.ControlMode = mode
        local isMotor = (mode == "MOTOR")
        BtnMotor.BackgroundColor3 = isMotor and Theme.Accent or Theme.Sidebar
        BtnMotor.TextColor3 = isMotor and Theme.Bg or Theme.TextMuted
        BtnAI.BackgroundColor3 = (not isMotor) and Theme.Accent or Theme.Sidebar
        BtnAI.TextColor3 = (not isMotor) and Theme.Bg or Theme.TextMuted
    end
    BtnMotor.Activated:Connect(function() SetControlMode("MOTOR") end)
    BtnAI.Activated:Connect(function() SetControlMode("IA") end)

    AddSwitch(PageAuto, "Auto Touch (Passe Instantaneo)", "Dispara toque na bomba ao chegar perto", true, function(v)
        env.TBD_Config.AutoTouch = v
    end)

    AddSwitch(PageAuto, "Mira Suave no Passe", "Alinha o corpo apenas ao aproximar do alvo", true, function(v)
        env.TBD_Config.SmoothAim = v
    end)

    AddSwitch(PageAuto, "Auto Jump Obstaculos", "Pula muretas e jogadores sem perder embalo", true, function(v)
        env.TBD_Config.AutoJump = v
    end)

    AddSwitch(PageAuto, "Filtro de Arena & Equipe", "Ignora lobby, ForceField e aliados", true, function(v)
        env.TBD_Config.ArenaFilter = v
        env.TBD_Config.TeamCheck = v
    end)

    -- ==================== ABA 2: MOVIMENTO (CFRAME) ==================== --

    AddSectionLabel(PageMovement, "Locomocao & Evasao")

    AddSwitch(PageMovement, "CFrame SpeedBoost", "Deslocamento rapido via CFrame (sem travar)", false, function(v)
        env.TBD_Config.CFrameSpeed = v
    end)

    AddStepper(PageMovement, "Velocidade CFrame", " st/s", 16, 65, 2, 28, function(v)
        env.TBD_Config.SpeedValue = v
    end)

    AddSwitch(PageMovement, "Auto Ankle-Break (Drible)", "Corte lateral com pulo ao ser perseguido", true, function(v)
        env.TBD_Config.AutoAnkle = v
    end)

    AddSwitch(PageMovement, "Botao Flutuante ANKLE", "Exibe atalho na tela para drible manual", false, function(v)
        env.TBD_Config.AnkleButton = v
        AnkleBtn.Visible = v
    end)

    AddSwitch(PageMovement, "Infinite Jump (Pulo Aereo)", "Permite pular no ar para subir ou escapar", false, function(v)
        env.TBD_Config.InfiniteJump = v
    end)

    AddSwitch(PageMovement, "Anti-Void (Salva-Queda)", "Retorna para a arena se cair no vazio", false, function(v)
        env.TBD_Config.AntiVoid = v
    end)

    -- ==================== ABA 3: COMBATE & HITBOX ==================== --

    AddSectionLabel(PageCombat, "Expansao & Passe")

    AddSwitch(PageCombat, "Hitbox Proxy (Soldada)", "Caixa invisivel nos inimigos que repassa toque", false, function(v)
        env.TBD_Config.ProxyHitbox = v
    end)

    AddSwitch(PageCombat, "Expandir HRP Real (Massless)", "Aumenta HumanoidRootPart sem alterar fisica", false, function(v)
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

    AddSwitch(PageCombat, "Mostrar Caixa da Hitbox", "Exibe contorno sutil nos alvos", true, function(v)
        env.TBD_Config.ShowHitbox = v
    end)

    AddStepper(PageCombat, "Tamanho da Hitbox", " st", 3, 22, 0.5, 7.5, function(v)
        env.TBD_Config.HitboxSize = v
    end)

    AddSwitch(PageCombat, "Pass Flick (Snap)", "Giro rapido ao encostar para confundir alvo", false, function(v)
        env.TBD_Config.PassFlick = v
    end)

    -- ==================== ABA 4: VISUAL & ESP ==================== --

    AddSectionLabel(PageVisual, "Percepcao Visual")

    AddSwitch(PageVisual, "ESP Players (Highlight)", "Vermelho: Bomba | Ciano: Alvo | Verde: Time", false, function(v)
        env.TBD_Config.ESP = v
    end)

    AddSwitch(PageVisual, "ESP Nome & Distancia", "Exibe tag minimalista com metros acima dos players", false, function(v)
        env.TBD_Config.ESPTags = v
    end)

    AddSwitch(PageVisual, "Linha Guia (Target Tracer)", "Mostra linha conectando voce ao alvo ou bomba", false, function(v)
        env.TBD_Config.TargetTracer = v
    end)

    local origAmbient = Lighting.Ambient
    local origOutdoor = Lighting.OutdoorAmbient
    local origBrightness = Lighting.Brightness

    AddSwitch(PageVisual, "FullBright (Mapa Claro)", "Remove sombras escuras da arena", false, function(v)
        env.TBD_Config.FullBright = v
        if v then
            Lighting.Ambient = Color3.fromRGB(175, 175, 175)
            Lighting.OutdoorAmbient = Color3.fromRGB(175, 175, 175)
            Lighting.Brightness = 2
        else
            Lighting.Ambient = origAmbient
            Lighting.OutdoorAmbient = origOutdoor
            Lighting.Brightness = origBrightness
        end
    end)

    -- ==================== ABA 5: IA & SISTEMA ==================== --

    AddSectionLabel(PageSystem, "Inteligencia Artificial")

    local ModelCard = Instance.new("Frame")
    ModelCard.Parent = PageSystem
    ModelCard.BackgroundColor3 = Theme.Surface
    ModelCard.Size = UDim2.new(1, -4, 0, 62)
    local MdC = Instance.new("UICorner")
    MdC.CornerRadius = UDim.new(0, 7)
    MdC.Parent = ModelCard
    local MdS = Instance.new("UIStroke")
    MdS.Color = Theme.Border
    MdS.Parent = ModelCard

    local ModelTagLbl = Instance.new("TextLabel")
    ModelTagLbl.Parent = ModelCard
    ModelTagLbl.BackgroundTransparency = 1
    ModelTagLbl.Position = UDim2.new(0, 10, 0, 5)
    ModelTagLbl.Size = UDim2.new(0.65, 0, 0, 14)
    ModelTagLbl.Font = FontBold
    ModelTagLbl.Text = ModelList[1].Tag
    ModelTagLbl.TextColor3 = Theme.Accent
    ModelTagLbl.TextSize = 9
    ModelTagLbl.TextXAlignment = Enum.TextXAlignment.Left

    local ModelIdLbl = Instance.new("TextLabel")
    ModelIdLbl.Parent = ModelCard
    ModelIdLbl.BackgroundTransparency = 1
    ModelIdLbl.Position = UDim2.new(0, 10, 0, 20)
    ModelIdLbl.Size = UDim2.new(0.68, 0, 0, 16)
    ModelIdLbl.Font = FontSemi
    ModelIdLbl.Text = ModelList[1].Id
    ModelIdLbl.TextColor3 = Theme.TextMain
    ModelIdLbl.TextSize = 10
    ModelIdLbl.TextXAlignment = Enum.TextXAlignment.Left
    ModelIdLbl.TextTruncate = Enum.TextTruncate.AtEnd

    local AIStatusLbl = Instance.new("TextLabel")
    AIStatusLbl.Parent = ModelCard
    AIStatusLbl.BackgroundTransparency = 1
    AIStatusLbl.Position = UDim2.new(0, 10, 0, 39)
    AIStatusLbl.Size = UDim2.new(0.68, 0, 0, 14)
    AIStatusLbl.Font = FontReg
    AIStatusLbl.Text = "API: Pronta"
    AIStatusLbl.TextColor3 = Theme.Success
    AIStatusLbl.TextSize = 9
    AIStatusLbl.TextXAlignment = Enum.TextXAlignment.Left

    local NextModelBtn = Instance.new("TextButton")
    NextModelBtn.Parent = ModelCard
    NextModelBtn.BackgroundColor3 = Theme.Sidebar
    NextModelBtn.Position = UDim2.new(1, -78, 0.5, -13)
    NextModelBtn.Size = UDim2.new(0, 68, 0, 26)
    NextModelBtn.Font = FontBold
    NextModelBtn.Text = "Trocar >"
    NextModelBtn.TextColor3 = Theme.TextMain
    NextModelBtn.TextSize = 10
    local NMC = Instance.new("UICorner")
    NMC.CornerRadius = UDim.new(0, 5)
    NMC.Parent = NextModelBtn
    local NMS = Instance.new("UIStroke")
    NMS.Color = Theme.Border
    NMS.Parent = NextModelBtn

    local function RefreshModelUI()
        local m = ModelList[env.TBD_Config.ModelIndex]
        ModelTagLbl.Text = m.Tag
        ModelIdLbl.Text = m.Id
    end

    NextModelBtn.Activated:Connect(function()
        env.TBD_Config.ModelIndex = (env.TBD_Config.ModelIndex % #ModelList) + 1
        RefreshModelUI()
        AIStatusLbl.Text = "API: Modelo alterado"
        AIStatusLbl.TextColor3 = Theme.Accent
    end)

    AddSwitch(PageSystem, "Auto-Troca de API", "Alterna para o proximo modelo se der erro", true, function(v)
        env.TBD_Config.AutoSwitchAI = v
    end)

    AddSwitch(PageSystem, "Anti-AFK", "Evita desconexao por inatividade", true, function(v)
        env.TBD_Config.AntiAFK = v
    end)

    local UnloadBtn = Instance.new("TextButton")
    UnloadBtn.Parent = PageSystem
    UnloadBtn.BackgroundColor3 = Color3.fromRGB(45, 16, 24)
    UnloadBtn.Size = UDim2.new(1, -4, 0, 34)
    UnloadBtn.Font = FontBold
    UnloadBtn.Text = "Descarregar Hub (Unload)"
    UnloadBtn.TextColor3 = Theme.Danger
    UnloadBtn.TextSize = 11
    local Uc = Instance.new("UICorner")
    Uc.CornerRadius = UDim.new(0, 7)
    Uc.Parent = UnloadBtn
    local Us = Instance.new("UIStroke")
    Us.Color = Color3.fromRGB(90, 28, 42)
    Us.Parent = UnloadBtn

    -- Minimizar & Arrastar
    local isOpen = true
    local function ToggleMenu()
        isOpen = not isOpen
        MainFrame.Visible = isOpen
        FloatBtn.TextColor3 = isOpen and Theme.Accent or Theme.TextMuted
        FloatStroke.Color = isOpen and Theme.Accent or Theme.Border
    end

    MakeDraggable(FloatBtn, FloatBtn, ToggleMenu)
    MakeDraggable(MainFrame, Header, nil)
    MinBtn.Activated:Connect(ToggleMenu)

    -- ==================== FUNCOES AUXILIARES (ANKLE, JUMP, AFK, TRACER) ==================== --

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
            chaseDir = SafeUnit(v, hrp.CFrame.LookVector)
        else
            chaseDir = SafeUnit(Vector3.new(hum.MoveDirection.X, 0, hum.MoveDirection.Z), hrp.CFrame.LookVector)
        end

        local right = GetRightVector(chaseDir)
        local left = -right
        local rightClear = HasGroundAt(myPos + right * 9, 16) and not CheckWallChest(hrp, right, 5)
        local leftClear = HasGroundAt(myPos + left * 9, 16) and not CheckWallChest(hrp, left, 5)

        local chosenSide = right
        if holderHRP then
            local hVel = holderHRP.AssemblyLinearVelocity or Vector3.zero
            if Vector3.new(hVel.X, 0, hVel.Z):Dot(right) > 0 then
                chosenSide = leftClear and left or (rightClear and right or -chaseDir)
            else
                chosenSide = rightClear and right or (leftClear and left or -chaseDir)
            end
        else
            chosenSide = rightClear and right or (leftClear and left or -chaseDir)
        end

        local cutDir = SafeUnit(chosenSide * 0.85 - chaseDir * 0.45, right)
        hum.Jump = true
        ankleTargetDir = cutDir
        ankleBusyUntil = os.clock() + 0.32
        lastAnkleTime = os.clock()
    end

    MakeDraggable(AnkleBtn, AnkleBtn, function()
        local char = LocalPlayer.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        local nearestHolder, minDist = nil, 32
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

    -- Infinite Jump
    local infJumpConn = UserInputService.JumpRequest:Connect(function()
        if not env.TBD_Config.Running or not env.TBD_Config.InfiniteJump then return end
        local c = LocalPlayer.Character
        local h = c and c:FindFirstChildOfClass("Humanoid")
        if h and h.Health > 0 then
            h:ChangeState(Enum.HumanoidStateType.Jumping)
        end
    end)
    table.insert(Connections, infJumpConn)

    -- Anti-AFK
    local afkConn = LocalPlayer.Idled:Connect(function()
        if env.TBD_Config.Running and env.TBD_Config.AntiAFK then
            pcall(function()
                VirtualUser:Button2Down(Vector2.new(0, 0), Workspace.CurrentCamera.CFrame)
                task.wait(0.1)
                VirtualUser:Button2Up(Vector2.new(0, 0), Workspace.CurrentCamera.CFrame)
            end)
        end
    end)
    table.insert(Connections, afkConn)

    -- Tracer (Beam)
    local tracerBeam, tracerAtt0, tracerAtt1
    local function UpdateTracer(myHRP, targetHRP, isDanger)
        if not env.TBD_Config.TargetTracer or not myHRP or not targetHRP then
            if tracerBeam then tracerBeam.Enabled = false end
            return
        end
        if not tracerAtt0 or tracerAtt0.Parent ~= myHRP then
            if tracerAtt0 then tracerAtt0:Destroy() end
            tracerAtt0 = Instance.new("Attachment")
            tracerAtt0.Name = "TBD_Att0"
            tracerAtt0.Parent = myHRP
        end
        if not tracerAtt1 or tracerAtt1.Parent ~= targetHRP then
            if tracerAtt1 then tracerAtt1:Destroy() end
            tracerAtt1 = Instance.new("Attachment")
            tracerAtt1.Name = "TBD_Att1"
            tracerAtt1.Parent = targetHRP
        end
        if not tracerBeam or not tracerBeam.Parent then
            tracerBeam = Instance.new("Beam")
            tracerBeam.Name = "TBD_Tracer"
            tracerBeam.FaceCamera = true
            tracerBeam.Width0 = 0.14
            tracerBeam.Width1 = 0.14
            tracerBeam.Transparency = NumberSequence.new(0.25)
            tracerBeam.Parent = ScreenGui
        end
        tracerBeam.Attachment0 = tracerAtt0
        tracerBeam.Attachment1 = tracerAtt1
        tracerBeam.Color = ColorSequence.new(isDanger and Theme.Danger or Theme.Accent)
        tracerBeam.Enabled = true
    end

    -- Cleanup / Unload
    local function CleanupAll()
        if env.TBD_Config then env.TBD_Config.Running = false end
        for _, conn in ipairs(Connections) do
            pcall(function() if conn and conn.Disconnect then conn:Disconnect() end end)
        end
        if tracerBeam then pcall(function() tracerBeam:Destroy() end) end
        if tracerAtt0 then pcall(function() tracerAtt0:Destroy() end) end
        if tracerAtt1 then pcall(function() tracerAtt1:Destroy() end) end

        for _, p in ipairs(Players:GetPlayers()) do
            if p.Character then
                local proxy = p.Character:FindFirstChild("TBD_ProxyBody")
                if proxy then proxy:Destroy() end
                local esp = p.Character:FindFirstChild("TBD_Highlight")
                if esp then esp:Destroy() end
                local tag = p.Character:FindFirstChild("TBD_NameTag")
                if tag then tag:Destroy() end
                local hrp = p.Character:FindFirstChild("HumanoidRootPart")
                if hrp and p ~= LocalPlayer then
                    hrp.Size = Vector3.new(2, 2, 1)
                    hrp.Transparency = 1
                end
            end
        end

        Lighting.Ambient = origAmbient
        Lighting.OutdoorAmbient = origOutdoor
        Lighting.Brightness = origBrightness

        local c = LocalPlayer.Character
        if c then
            local h = c:FindFirstChildOfClass("Humanoid")
            if h then
                pcall(function()
                    h.AutoRotate = true
                    h:Move(Vector3.zero, false)
                end)
            end
        end
        pcall(function() ScreenGui:Destroy() end)
        env.TBD_Unload = nil
    end

    env.TBD_Unload = CleanupAll
    UnloadBtn.Activated:Connect(CleanupAll)

    -- ==================== THREAD 1: IA TATICA ==================== --

    local sharedAIState = {
        HaveBomb = false,
        TargetDist = 999,
        HolderDist = 999,
        Directive = "RUSH"
    }

    task.spawn(function()
        while env.TBD_Config.Running do
            task.wait(1.4)
            if env.TBD_Config.Trigger and env.TBD_Config.ControlMode == "IA" then
                pcall(function()
                    if not HttpReq then
                        AIStatusLbl.Text = "API: Executor sem HTTP"
                        AIStatusLbl.TextColor3 = Theme.Danger
                        return
                    end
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
                        local decOk, data = pcall(function() return HttpService:JSONDecode(res.Body) end)
                        if decOk and data and data.choices and data.choices[1] and data.choices[1].message then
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
                        AIStatusLbl.TextColor3 = Theme.Success
                    else
                        local code = (ok and res and res.StatusCode) or "ERR"
                        if env.TBD_Config.AutoSwitchAI then
                            env.TBD_Config.ModelIndex = (env.TBD_Config.ModelIndex % #ModelList) + 1
                            RefreshModelUI()
                            AIStatusLbl.Text = "Erro (" .. tostring(code) .. ") -> Trocado"
                            AIStatusLbl.TextColor3 = Theme.Accent
                        else
                            AIStatusLbl.Text = "Erro API (" .. tostring(code) .. ")"
                            AIStatusLbl.TextColor3 = Theme.Danger
                        end
                    end
                end)
            end
        end
    end)

    -- ==================== THREAD 2: ALVO & ROTA INTELIGENTE ==================== --

    local sharedTarget = {
        GoalPos = nil,
        TargetHRP = nil,
        HolderHRP = nil,
        Dist = 999,
        HaveBomb = false,
        IsFlee = false,
        Waypoints = nil,
        WpIndex = 2,
        LastPathTime = 0
    }

    task.spawn(function()
        while env.TBD_Config.Running do
            task.wait(0.15)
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
                            StatusBadge.Text = "CACANDO  " .. math.floor(minDist) .. "m"
                            StatusBadge.TextColor3 = Theme.Danger
                            local vel = bestTarget.AssemblyLinearVelocity or Vector3.zero
                            local predPos = bestTarget.Position + (vel * 0.12)

                            if env.TBD_Config.ControlMode == "IA" and minDist > 12 then
                                local toT = Vector3.new(predPos.X - hrp.Position.X, 0, predPos.Z - hrp.Position.Z)
                                if toT.Magnitude > 0.1 then
                                    local right = GetRightVector(toT)
                                    if sharedAIState.Directive == "FLANK_L" then
                                        predPos = predPos - right * 5.5
                                    elseif sharedAIState.Directive == "FLANK_R" then
                                        predPos = predPos + right * 5.5
                                    end
                                end
                            end
                            sharedTarget.GoalPos = predPos
                        else
                            StatusBadge.Text = "SEM ALVOS"
                            StatusBadge.TextColor3 = Theme.TextMuted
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

                        if holderHRP and holderDist < 58 then
                            StatusBadge.Text = "FUGINDO  " .. math.floor(holderDist) .. "m"
                            StatusBadge.TextColor3 = Theme.Accent
                            local away = SafeUnit(Vector3.new(hrp.Position.X - holderHRP.Position.X, 0, hrp.Position.Z - holderHRP.Position.Z), Vector3.new(1, 0, 0))

                            -- Escolhe a melhor direcao de fuga livre de paredes e buracos
                            local bestEsc = away
                            local bestEscScore = -999
                            for _, deg in ipairs({0, 35, -35, 70, -70, 110, -110}) do
                                local cand = (deg == 0) and away or RotateVectorY(away, deg)
                                local blocked = CheckWallChest(hrp, cand, 8)
                                local hasFloor = HasGroundAt(hrp.Position + cand * 10, 18)
                                if not blocked and hasFloor then
                                    local sc = cand:Dot(away)
                                    if sc > bestEscScore then
                                        bestEscScore = sc
                                        bestEsc = cand
                                    end
                                end
                            end
                            sharedTarget.GoalPos = hrp.Position + bestEsc * 24
                        elseif holderHRP then
                            StatusBadge.Text = "SEGURO  " .. math.floor(holderDist) .. "m"
                            StatusBadge.TextColor3 = Theme.Success
                            sharedTarget.GoalPos = nil
                        else
                            StatusBadge.Text = "AGUARDANDO"
                            StatusBadge.TextColor3 = Theme.TextMuted
                            sharedTarget.GoalPos = nil
                        end
                    end

                    -- Pathfinding apenas quando distante ou bloqueado por parede real, sem resetar a cada 0.15s
                    if sharedTarget.GoalPos and hum:GetState() ~= Enum.HumanoidStateType.Climbing then
                        local diff = sharedTarget.GoalPos - hrp.Position
                        local flat = Vector3.new(diff.X, 0, diff.Z)
                        local wallBlocked = (flat.Magnitude > 1) and CheckWallChest(hrp, flat.Unit, 7.5)

                        if (diff.Magnitude > 18 or math.abs(diff.Y) > 5 or wallBlocked) then
                            if os.clock() - sharedTarget.LastPathTime > 0.45 or not sharedTarget.Waypoints then
                                sharedTarget.LastPathTime = os.clock()
                                local path = PathfindingService:CreatePath({
                                    AgentRadius = 2.2,
                                    AgentHeight = 5,
                                    AgentCanJump = true,
                                    AgentCanClimb = true,
                                    WaypointSpacing = 5.0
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

    -- ==================== THREAD 3: MOTOR FLUIDO + CFRAME SPEED + HITBOX + ESP ==================== --

    local hasFireTouch = (type(firetouchinterest) == "function")
    local smoothedMoveDir = Vector3.zero
    local lastTouchFire = 0
    local lastFlickTime = 0
    local flickSpinUntil = 0
    local stuckCheckTime = 0
    local lastCheckPos = nil
    local stuckEscapeUntil = 0
    local stuckEscapeDir = nil
    local lastSafeGroundPos = nil

    local steerAngles = {0, 26, -26, 54, -54, 86, -86}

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

        pcall(function()
            local myChar = LocalPlayer.Character
            local myHRP = myChar and myChar:FindFirstChild("HumanoidRootPart")
            local myHum = myChar and myChar:FindFirstChildOfClass("Humanoid")

            if not myHRP or not myHum or myHum.Health <= 0 then
                UpdateTracer(nil, nil, false)
                return
            end

            local myPos = myHRP.Position
            local humState = myHum:GetState()

            -- Salva ultima posicao segura no chao (para Anti-Void)
            if myHum.FloorMaterial ~= Enum.Material.Air and HasGroundAt(myPos, 10) then
                lastSafeGroundPos = myPos
            elseif env.TBD_Config.AntiVoid and lastSafeGroundPos and myPos.Y < (lastSafeGroundPos.Y - 36) then
                myHRP.AssemblyLinearVelocity = Vector3.zero
                myHRP.CFrame = CFrame.new(lastSafeGroundPos + Vector3.new(0, 3.5, 0))
                return
            end

            -- Atualiza Tracer Visual
            if sharedTarget.HaveBomb and sharedTarget.TargetHRP then
                UpdateTracer(myHRP, sharedTarget.TargetHRP, false)
            elseif sharedTarget.IsFlee and sharedTarget.HolderHRP and sharedTarget.Dist < 65 then
                UpdateTracer(myHRP, sharedTarget.HolderHRP, true)
            else
                UpdateTracer(nil, nil, false)
            end

            -- 1. MOTOR DE MOVIMENTACAO FLUIDA (SEM TRAVAR HUMANOID)
            if env.TBD_Config.Trigger then
                -- Auto Ankle-Break
                if sharedTarget.IsFlee and sharedTarget.HolderHRP then
                    local wantAnkle = (sharedTarget.Dist < 13.5 and env.TBD_Config.AutoAnkle)
                        or (env.TBD_Config.ControlMode == "IA" and sharedAIState.Directive == "ANKLE" and sharedTarget.Dist < 20)
                    if wantAnkle and (os.clock() - lastAnkleTime > 1.35) then
                        TriggerAnkleBreak(sharedTarget.HolderHRP)
                    end
                end

                local desiredDir = nil

                if os.clock() < ankleBusyUntil and ankleTargetDir then
                    desiredDir = ankleTargetDir
                elseif os.clock() < stuckEscapeUntil and stuckEscapeDir then
                    desiredDir = stuckEscapeDir
                elseif sharedTarget.GoalPos then
                    local activeDest = sharedTarget.GoalPos

                    if humState == Enum.HumanoidStateType.Climbing then
                        if sharedTarget.Waypoints and sharedTarget.Waypoints[sharedTarget.WpIndex] then
                            local wp = sharedTarget.Waypoints[sharedTarget.WpIndex]
                            if (wp.Position - myPos).Magnitude < 4.0 and sharedTarget.Waypoints[sharedTarget.WpIndex + 1] then
                                sharedTarget.WpIndex = sharedTarget.WpIndex + 1
                                wp = sharedTarget.Waypoints[sharedTarget.WpIndex]
                            end
                            activeDest = wp.Position
                            if wp.Position.Y <= myPos.Y + 1.5 and (Vector3.new(wp.Position.X, 0, wp.Position.Z) - Vector3.new(myPos.X, 0, myPos.Z)).Magnitude < 4.5 then
                                myHum.Jump = true
                            end
                        end
                        desiredDir = SafeUnit(Vector3.new(activeDest.X - myPos.X, 0, activeDest.Z - myPos.Z), myHRP.CFrame.LookVector)
                    else
                        if sharedTarget.Waypoints and sharedTarget.Waypoints[sharedTarget.WpIndex] then
                            local wp = sharedTarget.Waypoints[sharedTarget.WpIndex]
                            local dWp = (Vector3.new(wp.Position.X, 0, wp.Position.Z) - Vector3.new(myPos.X, 0, myPos.Z)).Magnitude
                            if dWp < 4.8 and math.abs(wp.Position.Y - myPos.Y) < 5.0 then
                                sharedTarget.WpIndex = sharedTarget.WpIndex + 1
                                wp = sharedTarget.Waypoints[sharedTarget.WpIndex]
                            end
                            if wp then
                                if wp.Action == Enum.PathWaypointAction.Jump and env.TBD_Config.AutoJump then
                                    myHum.Jump = true
                                end
                                activeDest = wp.Position
                            end
                        end

                        local flatToGoal = Vector3.new(activeDest.X - myPos.X, 0, activeDest.Z - myPos.Z)
                        if flatToGoal.Magnitude > 0.35 then
                            local idealDir = flatToGoal.Unit
                            local bestScore = -999
                            local bestDir = nil

                            for _, deg in ipairs(steerAngles) do
                                local cand = (deg == 0) and idealDir or RotateVectorY(idealDir, deg)
                                local blocked = CheckWallChest(myHRP, cand, 5.5)
                                local groundOk = HasGroundAt(myPos + cand * 6.0, 18)

                                if not blocked and groundOk then
                                    local score = cand:Dot(idealDir)
                                    if score > bestScore then
                                        bestScore = score
                                        bestDir = cand
                                    end
                                end
                            end

                            if bestDir then
                                desiredDir = bestDir
                            else
                                -- Verifica se da para pular por cima de obstaculo baixo ou buraco
                                local params = GetMapRaycastParams()
                                local headClear = not Workspace:Raycast(myPos + Vector3.new(0, 3.4, 0), idealDir * 6.0, params)
                                local groundAcross = HasGroundAt(myPos + idealDir * 13, 18)
                                if env.TBD_Config.AutoJump and (headClear or (sharedTarget.IsFlee and groundAcross)) then
                                    myHum.Jump = true
                                    desiredDir = idealDir
                                else
                                    desiredDir = -idealDir
                                end
                            end
                        end
                    end
                end

                if desiredDir then
                    desiredDir = SafeUnit(Vector3.new(desiredDir.X, 0, desiredDir.Z), nil)
                end

                if desiredDir then
                    -- Suavizacao de direcao para andar liso sem vibrar
                    if smoothedMoveDir.Magnitude < 0.1 then
                        smoothedMoveDir = desiredDir
                    else
                        smoothedMoveDir = SafeUnit(smoothedMoveDir:Lerp(desiredDir, math.min(1, dt * 16)), desiredDir)
                    end

                    -- Pula jogadores bloqueando a frente
                    if env.TBD_Config.AutoJump and humState ~= Enum.HumanoidStateType.Climbing then
                        for _, p in ipairs(Players:GetPlayers()) do
                            if p ~= LocalPlayer and p.Character then
                                local oHRP = p.Character:FindFirstChild("HumanoidRootPart")
                                if oHRP and oHRP ~= sharedTarget.TargetHRP then
                                    local dVec = Vector3.new(oHRP.Position.X - myPos.X, 0, oHRP.Position.Z - myPos.Z)
                                    if dVec.Magnitude > 0.5 and dVec.Magnitude < 5.2 and math.abs(oHRP.Position.Y - myPos.Y) < 4.5 then
                                        if dVec.Unit:Dot(smoothedMoveDir) > 0.7 then
                                            myHum.Jump = true
                                            break
                                        end
                                    end
                                end
                            end
                        end
                    end

                    -- Anti-travamento de esquina
                    if not lastCheckPos then
                        lastCheckPos = myPos
                        stuckCheckTime = os.clock()
                    elseif os.clock() - stuckCheckTime > 0.42 then
                        local moved = (myPos - lastCheckPos).Magnitude
                        lastCheckPos = myPos
                        stuckCheckTime = os.clock()
                        if moved < 1.2 and humState ~= Enum.HumanoidStateType.Climbing then
                            if env.TBD_Config.AutoJump then myHum.Jump = true end
                            local perp = RotateVectorY(smoothedMoveDir, (math.random() > 0.5) and 90 or -90)
                            stuckEscapeDir = perp
                            stuckEscapeUntil = os.clock() + 0.30
                            smoothedMoveDir = perp
                        end
                    end

                    -- Deixa o Humanoid girar naturalmente com a corrida!
                    myHum.AutoRotate = true
                    myHum:Move(smoothedMoveDir, false)

                    -- Mira suave / Flick apenas no momento de entregar a bomba
                    if sharedTarget.HaveBomb and sharedTarget.TargetHRP and sharedTarget.Dist <= 11 then
                        local tDir = SafeUnit(Vector3.new(sharedTarget.TargetHRP.Position.X - myPos.X, 0, sharedTarget.TargetHRP.Position.Z - myPos.Z), nil)
                        if tDir then
                            if env.TBD_Config.PassFlick and sharedTarget.Dist <= 8.5 and (os.clock() - lastFlickTime > 0.45) then
                                lastFlickTime = os.clock()
                                flickSpinUntil = os.clock() + 0.09
                            end
                            if os.clock() < flickSpinUntil then
                                local snapDir = RotateVectorY(tDir, (math.sin(os.clock() * 65) >= 0) and 30 or -30)
                                myHRP.CFrame = CFrame.lookAt(myPos, myPos + snapDir)
                            elseif env.TBD_Config.SmoothAim then
                                myHum.AutoRotate = false
                                local targetCF = CFrame.lookAt(myPos, myPos + tDir)
                                myHRP.CFrame = myHRP.CFrame:Lerp(targetCF, 0.35)
                            end
                        end
                    end
                else
                    smoothedMoveDir = Vector3.zero
                    myHum.AutoRotate = true
                    myHum:Move(Vector3.zero, false)
                end
            else
                smoothedMoveDir = Vector3.zero
            end

            -- 2. SPEEDBOOST PURO VIA CFRAME (FUNCIONA COM BOT E CONTROLE MANUAL)
            if env.TBD_Config.CFrameSpeed and humState ~= Enum.HumanoidStateType.Climbing then
                local moveInput = myHum.MoveDirection
                if moveInput.Magnitude > 0.05 then
                    local dirUnit = SafeUnit(Vector3.new(moveInput.X, 0, moveInput.Z), nil)
                    if dirUnit then
                        local baseSpd = (myHum.WalkSpeed > 1) and myHum.WalkSpeed or 16
                        local extraSpd = math.max(0, env.TBD_Config.SpeedValue - baseSpd)
                        if extraSpd > 0.1 then
                            local step = dirUnit * (extraSpd * dt)
                            if not CheckWallChest(myHRP, dirUnit, step.Magnitude + 1.8) then
                                myHRP.CFrame = myHRP.CFrame + step
                            end
                        end
                    end
                end
            end

            -- 3. AUTO TOUCH, HITBOX PROXY, HRP EXPANDER E ESP/TAGS
            local iHaveBomb = IsBombHolder(LocalPlayer, myChar)
            local touchPart = nil
            local tool = myChar:FindFirstChildOfClass("Tool")
            if tool then
                touchPart = tool:FindFirstChild("Handle") or tool:FindFirstChildWhichIsA("BasePart")
            end
            if not touchPart then touchPart = myHRP end

            for _, player in ipairs(Players:GetPlayers()) do
                if player ~= LocalPlayer and player.Character then
                    local eChar = player.Character
                    local eHRP = eChar:FindFirstChild("HumanoidRootPart")
                    local eHead = eChar:FindFirstChild("Head")
                    local isMate = IsTeammate(player)
                    local hasBomb = IsBombHolder(player, eChar)
                    local sz = env.TBD_Config.HitboxSize
                    local dist = eHRP and (myPos - eHRP.Position).Magnitude or 999

                    -- Auto Touch por proximidade
                    if env.TBD_Config.AutoTouch and iHaveBomb and not isMate and eHRP and dist <= 7.5 then
                        if os.clock() - lastTouchFire > 0.05 then
                            lastTouchFire = os.clock()
                            FireTouchOnEnemy(myChar, eChar, touchPart)
                        end
                    end

                    -- Proxy Hitbox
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
                            proxy.Color = Theme.Accent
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
                        proxy.Transparency = env.TBD_Config.ShowHitbox and 0.72 or 1

                        if iHaveBomb and dist <= (sz * 0.78) then
                            if os.clock() - lastTouchFire > 0.04 then
                                lastTouchFire = os.clock()
                                FireTouchOnEnemy(myChar, eChar, touchPart)
                            end
                        end
                    elseif proxy then
                        proxy:Destroy()
                    end

                    -- Direct HRP
                    if env.TBD_Config.DirectHRP and not isMate and eHRP then
                        eHRP.Size = Vector3.new(sz, sz, sz)
                        eHRP.Massless = true
                        eHRP.CanCollide = false
                        eHRP.Transparency = env.TBD_Config.ShowHitbox and 0.78 or 1
                    elseif eHRP and not env.TBD_Config.DirectHRP and eHRP.Size ~= Vector3.new(2, 2, 1) then
                        eHRP.Size = Vector3.new(2, 2, 1)
                        eHRP.Transparency = 1
                    end

                    -- ESP Highlight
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
                        if hasBomb then
                            esp.FillColor = Theme.Danger
                            esp.OutlineColor = Color3.fromRGB(255, 220, 100)
                        elseif isMate then
                            esp.FillColor = Theme.Success
                            esp.OutlineColor = Color3.fromRGB(200, 255, 225)
                        else
                            esp.FillColor = Theme.Accent
                            esp.OutlineColor = Color3.fromRGB(255, 255, 255)
                        end
                    elseif esp then
                        esp:Destroy()
                    end

                    -- ESP Nametag + Distancia
                    local tag = eChar:FindFirstChild("TBD_NameTag")
                    if env.TBD_Config.ESPTags and (eHead or eHRP) then
                        if not tag then
                            tag = Instance.new("BillboardGui")
                            tag.Name = "TBD_NameTag"
                            tag.AlwaysOnTop = true
                            tag.Size = UDim2.new(0, 140, 0, 28)
                            tag.StudsOffset = Vector3.new(0, 2.6, 0)
                            tag.Adornee = eHead or eHRP
                            tag.Parent = eChar

                            local lbl = Instance.new("TextLabel")
                            lbl.Name = "Info"
                            lbl.Parent = tag
                            lbl.BackgroundTransparency = 1
                            lbl.Size = UDim2.new(1, 0, 1, 0)
                            lbl.Font = FontBold
                            lbl.TextSize = 10
                            lbl.TextStrokeTransparency = 0.4
                        end
                        local lbl = tag:FindFirstChild("Info")
                        if lbl then
                            local role = hasBomb and "[BOMBA] " or (isMate and "[TIME] " or "")
                            lbl.Text = string.format("%s%s (%dm)", role, player.DisplayName, math.floor(dist))
                            lbl.TextColor3 = hasBomb and Theme.Danger or (isMate and Theme.Success or Theme.TextMain)
                        end
                    elseif tag then
                        tag:Destroy()
                    end
                end
            end
        end)
    end)

    table.insert(Connections, hbConn)

    Notify("APEX HUB v7.0", "Movimento fluido e CFrame Speed carregados!")
end, function(err)
    return tostring(err)
end)

if not okMain then
    warn("Erro Apex v7.0: " .. tostring(errMain))
    Notify("Erro no Script", tostring(errMain))
end
