-- TIMEBOMB DUELS | APEX ENGINE v5.1
-- Delta | Arceus X | Fluxus | Codex | Vega X | Hydrogen | Wave | Solara | Xeno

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
        StarterGui:SetCore("SendNotification", { Title = title, Text = text, Duration = 4 })
    end)
end

local okMain, errMain = xpcall(function()
    if not game:IsLoaded() then pcall(function() game.Loaded:Wait() end) end
    while not Players.LocalPlayer do task.wait() end
    local LocalPlayer = Players.LocalPlayer
    local env = (type(getgenv) == "function" and getgenv()) or _G

    if type(env.TBD_Unload) == "function" then pcall(env.TBD_Unload) end

    env.TBD_Config = {
        AutoPlay = false,
        AutoFlick = false,
        AnkleBreak = true,
        JumpOver = true,
        LadderClimb = true,
        TeamCheck = true,
        RivalLock = true,
        ProxyHitbox = false,
        ShowHitbox = true,
        HitboxSize = 6.5,
        PumpSize = 5.5,
        ESP = false,
        SpeedBoost = false,
        SpeedValue = 22,
        Assist = 65,
        ManualPriority = true,
        SmartJump = true,
        MantleUp = true,
        BackshotAfterBoom = false,
        Running = true
    }

    local Connections = {}
    local function Add(conn) table.insert(Connections, conn); return conn end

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
                pcall(function() gui.Parent = hui end)
                placed = gui.Parent ~= nil
            end
        end
        if not placed and type(syn) == "table" and type(syn.protect_gui) == "function" then
            pcall(function() syn.protect_gui(gui); gui.Parent = CoreGui end)
            placed = gui.Parent ~= nil
        end
        if not placed then
            pcall(function() gui.Parent = CoreGui end)
            placed = gui.Parent ~= nil
        end
        if not placed then
            local pg = LocalPlayer:WaitForChild("PlayerGui", 5)
            if pg then gui.Parent = pg end
        end
    end

    -- ==================== ENTRADA DO USUARIO ==================== --

    local controls = nil
    task.spawn(function()
        local ok, res = pcall(function()
            local ps = LocalPlayer:WaitForChild("PlayerScripts", 10)
            local pm = ps and ps:WaitForChild("PlayerModule", 10)
            if not pm then return nil end
            return require(pm)
        end)
        if ok and res then
            pcall(function() controls = res:GetControls() end)
        end
    end)

    local function UserDir()
        if not controls then return nil end
        local ok, mv = pcall(function() return controls:GetMoveVector() end)
        if not ok or not mv or mv.Magnitude < 0.12 then return nil end
        local cam = Workspace.CurrentCamera
        if not cam then return nil end
        local cf = cam.CFrame
        local d = (cf.LookVector * -mv.Z + cf.RightVector * mv.X)
        d = Vector3.new(d.X, 0, d.Z)
        if d.Magnitude < 0.05 then return nil end
        return d.Unit
    end

    -- ==================== DETECCAO ==================== --

    local bombKeywords = {"bomb", "tnt", "fuse", "dynamite", "c4", "potato"}

    local function NameHasBomb(str)
        if type(str) ~= "string" then return false end
        local lower = string.lower(str)
        for _, kw in ipairs(bombKeywords) do
            if string.find(lower, kw, 1, true) then return true end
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
            if NameHasBomb(tag) or string.find(string.lower(tag), "hold") then return true end
        end
        for _, item in ipairs(character:GetChildren()) do
            if item.Name ~= "TBD_ProxyBody" and item.Name ~= "TBD_Highlight" and item.Name ~= "TBD_Pump" then
                if item:IsA("Tool") then return true
                elseif NameHasBomb(item.Name) then return true
                elseif item:IsA("BoolValue") and item.Value and NameHasBomb(item.Name) then return true
                elseif item:IsA("Highlight") then return true end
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
                    local ln = string.lower(obj.Name)
                    if NameHasBomb(ln) or string.find(ln, "holder") or string.find(ln, "carrier") then return true end
                end
            end
        end
        return false
    end

    local function IsTeammate(player)
        if player == LocalPlayer then return true end
        if not env.TBD_Config.TeamCheck then return false end
        if LocalPlayer.Team and player.Team and not LocalPlayer.Neutral and not player.Neutral then
            local multi = false
            for _, p in ipairs(Players:GetPlayers()) do
                if p.Team and p.Team ~= LocalPlayer.Team then multi = true break end
            end
            if multi then return player.Team == LocalPlayer.Team end
        end
        local myAttr = LocalPlayer:GetAttribute("Team") or (LocalPlayer.Character and LocalPlayer.Character:GetAttribute("Team"))
        local theirAttr = player:GetAttribute("Team") or (player.Character and player.Character:GetAttribute("Team"))
        if myAttr and theirAttr then return myAttr == theirAttr end
        return false
    end

    -- ==================== RAYCAST ==================== --

    local ignoreCache = {}

    local function RefreshIgnore()
        local list = {}
        for _, p in ipairs(Players:GetPlayers()) do
            if p.Character then table.insert(list, p.Character) end
        end
        for _, d in ipairs(Workspace:GetDescendants()) do
            if d.Name == "TBD_Pump" or d.Name == "TBD_ProxyBody" or d.Name == "TBD_ClimbHelper" then
                table.insert(list, d)
            end
        end
        ignoreCache = list
    end

    local function MapParams()
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        params.FilterDescendantsInstances = ignoreCache
        params.IgnoreWater = true
        return params
    end

    local function GroundInfo(pos, depth)
        local result = Workspace:Raycast(pos + Vector3.new(0, 3, 0), Vector3.new(0, -(depth or 18), 0), MapParams())
        if not result then return false, 0, nil end
        if result.Normal.Y < 0.55 then return false, 0, result end
        return true, result.Distance, result
    end

    local function WallInfo(pos, dir, dist)
        local result = Workspace:Raycast(pos + Vector3.new(0, 0.5, 0), dir * dist, MapParams())
        if not result then return false, nil, 0 end
        return true, result.Normal, result.Distance
    end

    local function IsLadderPart(p)
        if not p or not p:IsA("BasePart") then return false end
        if p:IsA("TrussPart") then return true end
        local n = string.lower(p.Name)
        if string.find(n, "ladder") or string.find(n, "escada") or string.find(n, "climb")
            or string.find(n, "vine") or string.find(n, "rope") or string.find(n, "truss") then
            return true
        end
        return p:GetAttribute("Climbable") == true
    end

    local function Speed()
        return env.TBD_Config.SpeedBoost and env.TBD_Config.SpeedValue or 16
    end

    local function JumpReach()
        return Speed() * 0.62
    end

    -- ==================== DRAG ==================== --

    local function MakeDraggable(guiObject, handle, onTap)
        local dragging, activeInput, dragStart, startPos, moved = false, nil, nil, nil, 0
        Add(handle.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                dragging, activeInput, dragStart, startPos, moved = true, input, input.Position, guiObject.Position, 0
                Add(input.Changed:Connect(function()
                    if input.UserInputState == Enum.UserInputState.End or input.UserInputState == Enum.UserInputState.Cancel then
                        dragging = false
                        if onTap and moved < 12 then onTap() end
                    end
                end))
            end
        end))
        Add(UserInputService.InputChanged:Connect(function(input)
            if not dragging then return end
            if input == activeInput or (input.UserInputType == Enum.UserInputType.MouseMovement and activeInput and activeInput.UserInputType == Enum.UserInputType.MouseButton1) then
                local delta = input.Position - dragStart
                moved = math.max(moved, delta.Magnitude)
                guiObject.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
            end
        end))
    end

    -- ==================== UI ==================== --

    local ACCENT = Color3.fromRGB(0, 235, 190)
    local PINK = Color3.fromRGB(255, 90, 200)
    local DARK = Color3.fromRGB(11, 13, 20)

    local ScreenGui = Instance.new("ScreenGui")
    ScreenGui.Name = "TBD_ApexHub_V51"
    ScreenGui.ResetOnSpawn = false
    ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    ScreenGui.DisplayOrder = 999
    SafeParentGui(ScreenGui)

    local FloatBtn = Instance.new("TextButton")
    FloatBtn.Parent = ScreenGui
    FloatBtn.Position = UDim2.new(0.045, 0, 0.22, 0)
    FloatBtn.Size = UDim2.new(0, 48, 0, 48)
    FloatBtn.AutoButtonColor = false
    FloatBtn.BackgroundColor3 = Color3.fromRGB(14, 16, 26)
    FloatBtn.Font = FontBlack
    FloatBtn.Text = "TBD"
    FloatBtn.TextColor3 = ACCENT
    FloatBtn.TextSize = 12
    Instance.new("UICorner", FloatBtn).CornerRadius = UDim.new(1, 0)
    local FS = Instance.new("UIStroke", FloatBtn)
    FS.Color = ACCENT
    FS.Thickness = 2

    local MainFrame = Instance.new("Frame")
    MainFrame.Parent = ScreenGui
    MainFrame.BackgroundColor3 = DARK
    MainFrame.Position = UDim2.new(0.5, -178, 0.5, -195)
    MainFrame.Size = UDim2.new(0, 356, 0, 390)
    MainFrame.Active = true
    MainFrame.ClipsDescendants = true
    Instance.new("UICorner", MainFrame).CornerRadius = UDim.new(0, 16)
    local MS = Instance.new("UIStroke", MainFrame)
    MS.Color = Color3.fromRGB(48, 56, 84)
    MS.Thickness = 1.5
    local BgGrad = Instance.new("UIGradient", MainFrame)
    BgGrad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(22, 26, 40)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(9, 10, 16))
    })
    BgGrad.Rotation = 130

    local Header = Instance.new("Frame")
    Header.Parent = MainFrame
    Header.BackgroundColor3 = Color3.fromRGB(17, 20, 31)
    Header.Size = UDim2.new(1, 0, 0, 52)
    Header.Active = true

    local HeaderGrad = Instance.new("UIGradient", Header)
    HeaderGrad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(26, 32, 48)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(14, 16, 25))
    })

    local AccentBar = Instance.new("Frame")
    AccentBar.Parent = Header
    AccentBar.BackgroundColor3 = ACCENT
    AccentBar.BorderSizePixel = 0
    AccentBar.Size = UDim2.new(0, 3, 0, 26)
    AccentBar.Position = UDim2.new(0, 12, 0.5, -13)

    local Title = Instance.new("TextLabel")
    Title.Parent = Header
    Title.BackgroundTransparency = 1
    Title.Position = UDim2.new(0, 22, 0, 7)
    Title.Size = UDim2.new(0, 180, 0, 18)
    Title.Font = FontBlack
    Title.Text = "APEX ENGINE"
    Title.TextColor3 = Color3.fromRGB(255, 255, 255)
    Title.TextSize = 14
    Title.TextXAlignment = Enum.TextXAlignment.Left

    local SubTitle = Instance.new("TextLabel")
    SubTitle.Parent = Header
    SubTitle.BackgroundTransparency = 1
    SubTitle.Position = UDim2.new(0, 22, 0, 26)
    SubTitle.Size = UDim2.new(0, 190, 0, 16)
    SubTitle.Font = FontReg
    SubTitle.Text = "v5.1 · backshot + mantle"
    SubTitle.TextColor3 = Color3.fromRGB(120, 132, 158)
    SubTitle.TextSize = 9
    SubTitle.TextXAlignment = Enum.TextXAlignment.Left

    local StatusPill = Instance.new("TextLabel")
    StatusPill.Parent = Header
    StatusPill.BackgroundColor3 = Color3.fromRGB(28, 33, 50)
    StatusPill.Position = UDim2.new(1, -132, 0, 9)
    StatusPill.Size = UDim2.new(0, 82, 0, 20)
    StatusPill.Font = FontBold
    StatusPill.Text = "IDLE"
    StatusPill.TextColor3 = Color3.fromRGB(150, 160, 185)
    StatusPill.TextSize = 9
    Instance.new("UICorner", StatusPill).CornerRadius = UDim.new(1, 0)

    local function IconBtn(txt, xOff, color)
        local b = Instance.new("TextButton")
        b.Parent = Header
        b.BackgroundTransparency = 1
        b.Position = UDim2.new(1, xOff, 0, 0)
        b.Size = UDim2.new(0, 30, 0, 30)
        b.Font = FontBold
        b.Text = txt
        b.TextColor3 = color
        b.TextSize = 15
        return b
    end

    local MinBtn = IconBtn("-", -60, Color3.fromRGB(170, 180, 205))
    local CloseBtn = IconBtn("x", -30, Color3.fromRGB(255, 100, 105))

    local TabBar = Instance.new("Frame")
    TabBar.Parent = MainFrame
    TabBar.BackgroundTransparency = 1
    TabBar.Position = UDim2.new(0, 12, 0, 60)
    TabBar.Size = UDim2.new(1, -24, 0, 30)
    local TL = Instance.new("UIListLayout", TabBar)
    TL.FillDirection = Enum.FillDirection.Horizontal
    TL.Padding = UDim.new(0, 6)

    local Pages = Instance.new("Frame")
    Pages.Parent = MainFrame
    Pages.BackgroundTransparency = 1
    Pages.Position = UDim2.new(0, 12, 0, 98)
    Pages.Size = UDim2.new(1, -24, 1, -150)

    local function CreatePage()
        local sf = Instance.new("ScrollingFrame")
        sf.Parent = Pages
        sf.BackgroundTransparency = 1
        sf.Size = UDim2.new(1, 0, 1, 0)
        sf.BorderSizePixel = 0
        sf.ScrollBarThickness = 3
        sf.ScrollBarImageColor3 = ACCENT
        sf.Visible = false
        sf.CanvasSize = UDim2.new(0, 0, 0, 400)
        local list = Instance.new("UIListLayout", sf)
        list.Padding = UDim.new(0, 7)
        list.SortOrder = Enum.SortOrder.LayoutOrder
        Add(list:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
            sf.CanvasSize = UDim2.new(0, 0, 0, list.AbsoluteContentSize.Y + 16)
        end))
        return sf
    end

    local PageCombat = CreatePage()
    local PageMove = CreatePage()
    local PageVisual = CreatePage()
    PageCombat.Visible = true

    local TabButtons = {}
    local function CreateTab(text, page, active)
        local btn = Instance.new("TextButton")
        btn.Parent = TabBar
        btn.Size = UDim2.new(0.32, 0, 1, 0)
        btn.BackgroundColor3 = active and ACCENT or Color3.fromRGB(23, 27, 42)
        btn.Font = FontBold
        btn.Text = text
        btn.TextColor3 = active and Color3.fromRGB(6, 20, 16) or Color3.fromRGB(150, 160, 185)
        btn.TextSize = 10
        Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 9)
        table.insert(TabButtons, { Button = btn, Page = page })
        Add(btn.MouseButton1Click:Connect(function()
            for _, item in ipairs(TabButtons) do
                local on = item.Button == btn
                item.Page.Visible = on
                TweenService:Create(item.Button, TweenInfo.new(0.15), {
                    BackgroundColor3 = on and ACCENT or Color3.fromRGB(23, 27, 42),
                    TextColor3 = on and Color3.fromRGB(6, 20, 16) or Color3.fromRGB(150, 160, 185)
                }):Play()
            end
        end))
    end

    CreateTab("COMBATE", PageCombat, true)
    CreateTab("MOVIMENTO", PageMove, false)
    CreateTab("VISUAL", PageVisual, false)

    local function Section(parent, text)
        local lbl = Instance.new("TextLabel")
        lbl.Parent = parent
        lbl.BackgroundTransparency = 1
        lbl.Size = UDim2.new(1, -4, 0, 18)
        lbl.Font = FontBold
        lbl.Text = string.upper(text)
        lbl.TextColor3 = Color3.fromRGB(95, 108, 135)
        lbl.TextSize = 9
        lbl.TextXAlignment = Enum.TextXAlignment.Left
        return lbl
    end

    local function Card(parent, height)
        local card = Instance.new("Frame")
        card.Parent = parent
        card.BackgroundColor3 = Color3.fromRGB(20, 24, 36)
        card.Size = UDim2.new(1, -4, 0, height or 48)
        Instance.new("UICorner", card).CornerRadius = UDim.new(0, 10)
        local s = Instance.new("UIStroke", card)
        s.Color = Color3.fromRGB(37, 43, 64)
        s.Thickness = 1
        return card, s
    end

    local function AddSwitch(parent, label, sub, default, cb)
        local card, stroke = Card(parent, 48)
        local l = Instance.new("TextLabel")
        l.Parent = card
        l.BackgroundTransparency = 1
        l.Position = UDim2.new(0, 11, 0, 7)
        l.Size = UDim2.new(0.72, 0, 0, 16)
        l.Font = FontBold
        l.Text = label
        l.TextColor3 = Color3.fromRGB(232, 238, 250)
        l.TextSize = 11
        l.TextXAlignment = Enum.TextXAlignment.Left

        local s = Instance.new("TextLabel")
        s.Parent = card
        s.BackgroundTransparency = 1
        s.Position = UDim2.new(0, 11, 0, 24)
        s.Size = UDim2.new(0.72, 0, 0, 15)
        s.Font = FontReg
        s.Text = sub
        s.TextColor3 = Color3.fromRGB(120, 132, 158)
        s.TextSize = 9
        s.TextXAlignment = Enum.TextXAlignment.Left

        local track = Instance.new("TextButton")
        track.Parent = card
        track.Text = ""
        track.AutoButtonColor = false
        track.Position = UDim2.new(1, -56, 0.5, -12)
        track.Size = UDim2.new(0, 44, 0, 24)
        track.BackgroundColor3 = default and Color3.fromRGB(0, 200, 160) or Color3.fromRGB(44, 50, 72)
        Instance.new("UICorner", track).CornerRadius = UDim.new(1, 0)

        local knob = Instance.new("Frame")
        knob.Parent = track
        knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
        knob.Size = UDim2.new(0, 18, 0, 18)
        knob.Position = default and UDim2.new(1, -21, 0.5, -9) or UDim2.new(0, 3, 0.5, -9)
        Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)

        local state = default
        if default then stroke.Color = Color3.fromRGB(0, 165, 135) end

        Add(track.MouseButton1Click:Connect(function()
            state = not state
            TweenService:Create(track, TweenInfo.new(0.15), {
                BackgroundColor3 = state and Color3.fromRGB(0, 200, 160) or Color3.fromRGB(44, 50, 72)
            }):Play()
            TweenService:Create(knob, TweenInfo.new(0.15), {
                Position = state and UDim2.new(1, -21, 0.5, -9) or UDim2.new(0, 3, 0.5, -9)
            }):Play()
            stroke.Color = state and Color3.fromRGB(0, 165, 135) or Color3.fromRGB(37, 43, 64)
            cb(state)
        end))
    end

    local function AddSlider(parent, label, min, max, default, cb)
        local card, stroke = Card(parent, 52)
        local l = Instance.new("TextLabel")
        l.Parent = card
        l.BackgroundTransparency = 1
        l.Position = UDim2.new(0, 11, 0, 6)
        l.Size = UDim2.new(0.7, 0, 0, 16)
        l.Font = FontBold
        l.Text = label
        l.TextColor3 = Color3.fromRGB(232, 238, 250)
        l.TextSize = 11
        l.TextXAlignment = Enum.TextXAlignment.Left

        local val = Instance.new("TextLabel")
        val.Parent = card
        val.BackgroundTransparency = 1
        val.Position = UDim2.new(1, -66, 0, 5)
        val.Size = UDim2.new(0, 52, 0, 18)
        val.Font = FontBlack
        val.Text = tostring(default)
        val.TextColor3 = ACCENT
        val.TextSize = 12
        val.TextXAlignment = Enum.TextXAlignment.Right

        local bar = Instance.new("Frame")
        bar.Parent = card
        bar.BackgroundColor3 = Color3.fromRGB(38, 44, 66)
        bar.Position = UDim2.new(0, 11, 0, 33)
        bar.Size = UDim2.new(1, -22, 0, 6)
        bar.BorderSizePixel = 0
        Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)

        local fill = Instance.new("Frame")
        fill.Parent = bar
        fill.BackgroundColor3 = ACCENT
        fill.Size = UDim2.new((default - min) / (max - min), 0, 1, 0)
        fill.BorderSizePixel = 0
        Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)

        local hit = Instance.new("TextButton")
        hit.Parent = card
        hit.Text = ""
        hit.BackgroundTransparency = 1
        hit.Position = UDim2.new(0, 4, 0, 24)
        hit.Size = UDim2.new(1, -8, 0, 24)

        local dragging = false
        local function apply(x)
            local rel = math.clamp((x - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
            local v = math.floor((min + (max - min) * rel) * 10 + 0.5) / 10
            fill.Size = UDim2.new(rel, 0, 1, 0)
            val.Text = tostring(v)
            stroke.Color = Color3.fromRGB(0, 165, 135)
            cb(v)
        end

        Add(hit.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                dragging = true
                apply(input.Position.X)
            end
        end))
        Add(UserInputService.InputChanged:Connect(function(input)
            if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
                apply(input.Position.X)
            end
        end))
        Add(UserInputService.InputEnded:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                dragging = false
            end
        end))
    end

    local function AddButton(parent, text, color, cb, height)
        local b = Instance.new("TextButton")
        b.Parent = parent
        b.BackgroundColor3 = color
        b.Size = UDim2.new(1, -4, 0, height or 36)
        b.Font = FontBold
        b.Text = text
        b.TextColor3 = Color3.fromRGB(255, 255, 255)
        b.TextSize = 11
        Instance.new("UICorner", b).CornerRadius = UDim.new(0, 10)
        Add(b.MouseButton1Click:Connect(cb))
        return b
    end

    local SetStatus

    -- ==================== CONFIG UI ==================== --

    Section(PageCombat, "Acoes")
    local BackshotBtn = AddButton(PageCombat, "BACKSHOT NO ALVO  [R]", PINK, function()
        if env.TBD_StartBackshot then env.TBD_StartBackshot() end
    end, 42)
    local BSGrad = Instance.new("UIGradient", BackshotBtn)
    BSGrad.Color = ColorSequence.new(Color3.fromRGB(210, 40, 150), Color3.fromRGB(255, 120, 200))
    BSGrad.Rotation = 45

    Section(PageCombat, "Automacao")
    AddSwitch(PageCombat, "Auto-Play Inteligente", "Persegue, desvia e decide fuga", false, function(v)
        env.TBD_Config.AutoPlay = v
        if not v then SetStatus("IDLE", Color3.fromRGB(150, 160, 185)) end
    end)
    AddSwitch(PageCombat, "Auto-Flick (no personagem)", "Gira seu corpo no alvo, nao a camera", false, function(v)
        env.TBD_Config.AutoFlick = v
    end)
    AddSwitch(PageCombat, "Anklebreak (pump)", "Empurrao no toque pra derrubar o alvo", true, function(v)
        env.TBD_Config.AnkleBreak = v
    end)
    AddSwitch(PageCombat, "Backshot apos explosao", "Rouba as costas de quem estourou", false, function(v)
        env.TBD_Config.BackshotAfterBoom = v
    end)
    AddSwitch(PageCombat, "Focar so o rival da partida", "Ignora espectador e lobby", true, function(v)
        env.TBD_Config.RivalLock = v
    end)
    AddSwitch(PageCombat, "Ignorar Equipe", "Nao persegue aliado em modo time", true, function(v)
        env.TBD_Config.TeamCheck = v
    end)

    Section(PageMove, "Controle")
    AddSlider(PageMove, "Forca da IA (%)", 0, 100, 65, function(v)
        env.TBD_Config.Assist = v
    end)
    AddSwitch(PageMove, "Prioridade manual", "Seu dedo manda quando voce move", true, function(v)
        env.TBD_Config.ManualPriority = v
    end)

    Section(PageMove, "Locomocao")
    AddSwitch(PageMove, "Speed Boost", "Velocidade constante + pulo reforcado", false, function(v)
        env.TBD_Config.SpeedBoost = v
    end)
    AddSlider(PageMove, "Velocidade", 16, 60, 22, function(v)
        env.TBD_Config.SpeedValue = v
    end)
    AddSwitch(PageMove, "Salto com timing", "Calcula a borda antes de pular", true, function(v)
        env.TBD_Config.SmartJump = v
    end)
    AddSwitch(PageMove, "Subir plataforma (mantle)", "Sobe degrau alto sem tombar", true, function(v)
        env.TBD_Config.MantleUp = v
    end)
    AddSwitch(PageMove, "Pular por cima do alvo", "Salta o corpo em vez de travar nele", true, function(v)
        env.TBD_Config.JumpOver = v
    end)
    AddSwitch(PageMove, "Detectar e subir escada", "Truss nativo + escada fake", true, function(v)
        env.TBD_Config.LadderClimb = v
    end)

    Section(PageVisual, "Hitbox")
    AddSwitch(PageVisual, "Pump Hitbox", "Corpo de toque soldado em voce", false, function(v)
        env.TBD_Config.ProxyHitbox = v
    end)
    AddSwitch(PageVisual, "Mostrar Hitbox", "Deixa o volume visivel", true, function(v)
        env.TBD_Config.ShowHitbox = v
    end)
    AddSlider(PageVisual, "Tamanho do Pump", 3, 16, 5.5, function(v)
        env.TBD_Config.PumpSize = v
    end)
    AddSlider(PageVisual, "Tamanho do Alvo", 3, 18, 6.5, function(v)
        env.TBD_Config.HitboxSize = v
    end)

    Section(PageVisual, "Leitura")
    AddSwitch(PageVisual, "ESP (Highlight)", "Vermelho: bomba | Ciano: alvo", false, function(v)
        env.TBD_Config.ESP = v
    end)
    AddButton(PageVisual, "Recarregar Engine", Color3.fromRGB(30, 38, 60), function()
        if type(env.TBD_Unload) == "function" then env.TBD_Unload() end
    end)
    AddButton(PageVisual, "Descarregar (Unload)", Color3.fromRGB(58, 22, 28), function()
        if type(env.TBD_Unload) == "function" then env.TBD_Unload() end
    end)

    local Footer = Instance.new("Frame")
    Footer.Parent = MainFrame
    Footer.BackgroundColor3 = Color3.fromRGB(15, 18, 28)
    Footer.Position = UDim2.new(0, 0, 1, -44)
    Footer.Size = UDim2.new(1, 0, 0, 44)
    local FooterTop = Instance.new("Frame", Footer)
    FooterTop.BackgroundColor3 = Color3.fromRGB(37, 43, 64)
    FooterTop.BorderSizePixel = 0
    FooterTop.Size = UDim2.new(1, 0, 0, 1)

    local RivalLbl = Instance.new("TextLabel")
    RivalLbl.Parent = Footer
    RivalLbl.BackgroundTransparency = 1
    RivalLbl.Position = UDim2.new(0, 12, 0, 4)
    RivalLbl.Size = UDim2.new(1, -24, 0, 16)
    RivalLbl.Font = FontBold
    RivalLbl.Text = "RIVAL: —"
    RivalLbl.TextColor3 = ACCENT
    RivalLbl.TextSize = 10
    RivalLbl.TextXAlignment = Enum.TextXAlignment.Left

    local InfoLbl = Instance.new("TextLabel")
    InfoLbl.Parent = Footer
    InfoLbl.BackgroundTransparency = 1
    InfoLbl.Position = UDim2.new(0, 12, 0, 20)
    InfoLbl.Size = UDim2.new(1, -24, 0, 16)
    InfoLbl.Font = FontReg
    InfoLbl.Text = "aguardando partida"
    InfoLbl.TextColor3 = Color3.fromRGB(110, 122, 148)
    InfoLbl.TextSize = 9
    InfoLbl.TextXAlignment = Enum.TextXAlignment.Left

    SetStatus = function(txt, color)
        StatusPill.Text = txt
        StatusPill.TextColor3 = color
    end

    local isOpen = true
    local function Toggle()
        isOpen = not isOpen
        MainFrame.Visible = isOpen
        local c = isOpen and ACCENT or Color3.fromRGB(255, 90, 95)
        FS.Color = c
        FloatBtn.TextColor3 = c
    end

    MakeDraggable(FloatBtn, FloatBtn, Toggle)
    MakeDraggable(MainFrame, Header, nil)
    Add(MinBtn.MouseButton1Click:Connect(Toggle))
    Add(CloseBtn.MouseButton1Click:Connect(function()
        if type(env.TBD_Unload) == "function" then env.TBD_Unload() end
    end))

    -- ==================== TOQUE / HITBOX ==================== --

    local hasFireTouch = (type(firetouchinterest) == "function")
    local touchCooldown = {}
    local pump = nil

    local function EnsurePump(char, hrp)
        if pump and pump.Parent then return pump end
        pump = Instance.new("Part")
        pump.Name = "TBD_Pump"
        pump.Shape = Enum.PartType.Block
        pump.Anchored = false
        pump.CanCollide = false
        pump.CanTouch = true
        pump.CanQuery = false
        pump.Massless = true
        pump.Material = Enum.Material.ForceField
        pump.Color = ACCENT
        pump.Transparency = 1
        pump.Size = Vector3.new(env.TBD_Config.PumpSize, env.TBD_Config.PumpSize, env.TBD_Config.PumpSize)
        pump.CFrame = hrp.CFrame
        pump.Parent = char
        local w = Instance.new("WeldConstraint")
        w.Part0 = hrp
        w.Part1 = pump
        w.Parent = pump
        return pump
    end

    local function DestroyPump()
        if pump and pump.Parent then pump:Destroy() end
        pump = nil
    end

    local function TouchParts(char, tool)
        local list = {}
        if tool then
            local h = tool:FindFirstChild("Handle")
            if h and h:IsA("BasePart") then table.insert(list, h) end
        end
        if char then
            for _, n in ipairs({ "RightHand", "LeftHand", "RightLowerArm", "LeftLowerArm" }) do
                local p = char:FindFirstChild(n)
                if p and p:IsA("BasePart") then table.insert(list, p) end
            end
        end
        if pump and pump.Parent then table.insert(list, pump) end
        return list
    end

    local function FireTouches(myParts, targetChar)
        if not hasFireTouch or not targetChar then return end
        local now = os.clock()
        for _, mp in ipairs(myParts) do
            for _, tp in ipairs(targetChar:GetChildren()) do
                if tp:IsA("BasePart") then
                    local key = mp.Name .. tp.Name
                    local last = touchCooldown[key] or 0
                    if now - last > 0.04 then
                        touchCooldown[key] = now
                        pcall(function()
                            firetouchinterest(mp, tp, 0)
                            firetouchinterest(mp, tp, 1)
                        end)
                    end
                end
            end
        end
    end

    local includeParams = RaycastParams.new()
    includeParams.FilterType = Enum.RaycastFilterType.Include

    local function OverlapTarget(char)
        if not pump or not pump.Parent or not char then return {} end
        includeParams.FilterDescendantsInstances = { char }
        local ok, parts = pcall(function()
            return Workspace:GetPartsInPart(pump, includeParams)
        end)
        if ok and parts then return parts end
        return {}
    end

    -- ==================== RIVAL LOCK ==================== --

    local rival = nil
    local rivalChar = nil
    local rivalWasAlive = false
    local boomStamp = 0

    local function IsRivalValid()
        if not rival or not rival.Parent then return false end
        local c = rival.Character
        if not c or c ~= rivalChar then return false end
        local h = c:FindFirstChildOfClass("Humanoid")
        local r = c:FindFirstChild("HumanoidRootPart")
        if not h or not r or h.Health <= 0 then return false end
        local myChar = LocalPlayer.Character
        local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
        if myRoot and (myRoot.Position - r.Position).Magnitude > 400 then return false end
        return true
    end

    local function PickRival()
        local myChar = LocalPlayer.Character
        local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
        if not myRoot then return nil end
        local best, bestDist = nil, math.huge
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LocalPlayer and not IsTeammate(p) then
                local c = p.Character
                local h = c and c:FindFirstChildOfClass("Humanoid")
                local r = c and c:FindFirstChild("HumanoidRootPart")
                if c and h and r and h.Health > 0 then
                    local d = (myRoot.Position - r.Position).Magnitude
                    if d < bestDist and d < 300 then
                        bestDist = d
                        best = p
                    end
                end
            end
        end
        if best then
            rival = best
            rivalChar = best.Character
            RivalLbl.Text = "RIVAL: " .. best.Name
        end
        return best
    end

    local function GetTarget()
        if env.TBD_Config.RivalLock then
            if not IsRivalValid() then PickRival() end
            if IsRivalValid() then
                return rival.Character:FindFirstChild("HumanoidRootPart"), rival.Character
            end
            return nil, nil
        end
        local myChar = LocalPlayer.Character
        local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
        if not myRoot then return nil, nil end
        local best, bestDist = nil, math.huge
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LocalPlayer and not IsTeammate(p) then
                local c = p.Character
                local h = c and c:FindFirstChildOfClass("Humanoid")
                local r = c and c:FindFirstChild("HumanoidRootPart")
                if c and h and r and h.Health > 0 then
                    local d = (myRoot.Position - r.Position).Magnitude
                    if d < bestDist then bestDist = d; best = r; rivalChar = c end
                end
            end
        end
        return best, rivalChar
    end

    Add(LocalPlayer.CharacterAdded:Connect(function()
        rival = nil
        rivalChar = nil
        pump = nil
        task.wait(0.6)
        RefreshIgnore()
    end))
    Add(Players.PlayerRemoving:Connect(function(p)
        if p == rival then rival = nil; rivalChar = nil; RivalLbl.Text = "RIVAL: —" end
    end))

    -- Monitor de explosao do rival
    task.spawn(function()
        while env.TBD_Config.Running do
            task.wait(0.3)
            local c = rivalChar
            local h = c and c:FindFirstChildOfClass("Humanoid")
            if h then
                if h.Health <= 0 and rivalWasAlive then
                    rivalWasAlive = false
                    boomStamp = os.clock()
                    if env.TBD_Config.BackshotAfterBoom and env.TBD_StartBackshot then
                        task.delay(0.7, function()
                            if env.TBD_Config.Running and env.TBD_Config.AutoPlay then env.TBD_StartBackshot() end
                        end)
                    end
                elseif h.Health > 0 then
                    rivalWasAlive = true
                end
            end
        end
    end)

    -- ==================== ESCADA ==================== --

    local climbing = false

    local function TryLadder(hrp, hum, dir, goDown)
        if climbing or not env.TBD_Config.LadderClimb then return false end
        local probe = hrp.Position + dir * 3 + Vector3.new(0, 1.5, 0)
        local found = nil
        local ok, parts = pcall(function()
            return Workspace:GetPartBoundsInBox(CFrame.new(probe), Vector3.new(5, 7, 5), MapParams())
        end)
        if ok and parts then
            for _, p in ipairs(parts) do
                if IsLadderPart(p) and (p.CanCollide or p:IsA("TrussPart")) then found = p break end
            end
        end
        if not found then return false end

        climbing = true
        task.spawn(function()
            local helper
            if not found:IsA("TrussPart") then
                helper = Instance.new("TrussPart")
                helper.Name = "TBD_ClimbHelper"
                helper.Anchored = true
                helper.CanCollide = true
                helper.Massless = true
                helper.Transparency = 1
                helper.Size = Vector3.new(math.max(found.Size.X, 2), math.max(found.Size.Y, 6), math.max(found.Size.Z, 1))
                helper.CFrame = found.CFrame
                helper.Parent = Workspace
            end

            local flat = Vector3.new(found.CFrame.LookVector.X, 0, found.CFrame.LookVector.Z)
            if flat.Magnitude < 0.05 then flat = Vector3.new(1, 0, 0) end
            flat = flat.Unit
            if flat:Dot(-dir) < 0 then flat = -flat end
            local stand = found.Position + flat * 1.4
            local topY = found.Position.Y + found.Size.Y / 2 + 1.5
            local bottomY = found.Position.Y - found.Size.Y / 2 - 1.5

            hum.AutoRotate = false
            hum:ChangeState(Enum.HumanoidStateType.Climbing)
            local t0 = os.clock()
            while os.clock() - t0 < 6 and env.TBD_Config.Running do
                local h = hrp.Parent and hrp.Parent:FindFirstChildOfClass("Humanoid")
                if not h or h.Health <= 0 then break end
                if goDown then
                    if hrp.Position.Y <= bottomY then break end
                    hum:MoveTo(Vector3.new(stand.X, bottomY, stand.Z))
                else
                    if hrp.Position.Y >= topY - 1.5 then break end
                    hum:MoveTo(Vector3.new(stand.X, topY, stand.Z))
                end
                task.wait(0.1)
            end
            pcall(function() hum:ChangeState(Enum.HumanoidStateType.GettingUp) end)
            if not goDown then
                hum:MoveTo(stand + flat * 3)
                task.wait(0.25)
            end
            hum.AutoRotate = true
            if helper then helper:Destroy() end
            climbing = false
        end)
        return true
    end

    -- ==================== PLATAFORMA / MANTLE ==================== --

    local maxJumpHeight = 6.2

    local function FindPlatformAbove(hrp, dir)
        local origin = hrp.Position + Vector3.new(0, 1.5, 0)
        local box = CFrame.new(origin + Vector3.new(0, 3.5, 0) + dir * 2.5)
        local ok, parts = pcall(function()
            return Workspace:GetPartBoundsInBox(box, Vector3.new(6, 10, 6), MapParams())
        end)
        if not ok or not parts then return nil end
        local best, bestGap = nil, math.huge
        for _, p in ipairs(parts) do
            if p:IsA("BasePart") and p.CanCollide then
                local topProbe = p.Position + Vector3.new(0, p.Size.Y / 2 + 4, 0)
                local down = Workspace:Raycast(topProbe, Vector3.new(0, -20, 0), MapParams())
                if down and down.Instance == p and down.Normal.Y > 0.8 then
                    local topY = down.Position.Y
                    local gap = topY - hrp.Position.Y
                    if gap > 1.6 and gap <= maxJumpHeight and gap < bestGap then
                        local clear = Workspace:Raycast(Vector3.new(p.Position.X, topY + 1, p.Position.Z), Vector3.new(0, 5, 0), MapParams())
                        if not clear then
                            bestGap = gap
                            best = Vector3.new(p.Position.X, topY + 2.6, p.Position.Z)
                        end
                    end
                end
            end
        end
        return best
    end

    local function MantleJump(hum, hrp, dir, topPoint)
        JumpIfPossible(hum)
        task.spawn(function()
            local yaw = math.atan2(-dir.X, -dir.Z)
            local t0 = os.clock()
            local spd = Speed()
            while os.clock() - t0 < 0.6 do
                if not hrp.Parent then break end
                local p = hrp.Position
                hrp.CFrame = CFrame.new(p) * CFrame.Angles(0, yaw, 0)
                local flat = Vector3.new(topPoint.X - p.X, 0, topPoint.Z - p.Z)
                if flat.Magnitude > 0.15 then
                    flat = flat.Unit
                    if p.Y < topPoint.Y - 0.6 then
                        hrp.AssemblyLinearVelocity = Vector3.new(flat.X * spd * 0.8, 46, flat.Z * spd * 0.8)
                    else
                        hrp.AssemblyLinearVelocity = Vector3.new(flat.X * spd, math.max(hrp.AssemblyLinearVelocity.Y, 0), flat.Z * spd)
                    end
                end
                RunService.RenderStepped:Wait()
            end
            hrp.AssemblyAngularVelocity = Vector3.zero
        end)
    end

    local function FindUpRoute(hrp, targetPos)
        local ok, parts = pcall(function()
            return Workspace:GetPartBoundsInRadius(hrp.Position, 34, MapParams())
        end)
        if not ok or not parts then return nil end
        local best, bestD = nil, math.huge
        for _, p in ipairs(parts) do
            if IsLadderPart(p) and p.Position.Y + p.Size.Y / 2 > targetPos.Y - 4 then
                local d = (p.Position - hrp.Position).Magnitude
                if d < bestD then bestD = d; best = p end
            end
        end
        if best then return best.Position end
        return nil
    end

    -- ==================== STEERING ==================== --

    local lastPath = 0
    local waypoints = nil
    local wpIndex = 2
    local lastJump = 0
    local lastFlick = 0
    local lastPos = nil
    local stuckTimer = 0
    local lastTouchBurst = 0
    local mantle = nil

    local function CanJump(hum)
        local st = hum:GetState()
        return st ~= Enum.HumanoidStateType.Jumping
            and st ~= Enum.HumanoidStateType.Freefall
            and st ~= Enum.HumanoidStateType.Climbing
            and st ~= Enum.HumanoidStateType.FallingDown
    end

    function JumpIfPossible(hum)
        local now = os.clock()
        if now - lastJump < 0.35 then return end
        if not CanJump(hum) then return end
        lastJump = now
        hum.Jump = true
    end

    local function Steer(hum, hrp, dir, wantJump)
        local uDir = UserDir()
        if uDir then
            if env.TBD_Config.ManualPriority then
                hum:Move(uDir, false)
                if wantJump then JumpIfPossible(hum) end
                return
            end
            local w = 1 - env.TBD_Config.Assist / 100
            if w > 0.02 then
                dir = (dir * (1 - w) + uDir * w).Unit
            end
        end

        local wall, normal = WallInfo(hrp.Position, dir, 4.8)
        if wall and normal then
            local flatN = Vector3.new(normal.X, 0, normal.Z)
            if flatN.Magnitude > 0.05 then
                flatN = flatN.Unit
                local slide = dir - flatN * dir:Dot(flatN)
                if slide.Magnitude > 0.15 then
                    dir = slide.Unit
                else
                    local side = flatN:Cross(Vector3.new(0, 1, 0))
                    dir = (side:Dot(dir) >= 0) and side or -side
                end
            end
            local lowWall = not WallInfo(hrp.Position + Vector3.new(0, 3.4, 0), dir, 4.8)
            if lowWall or wantJump then JumpIfPossible(hum) end
        elseif wantJump then
            JumpIfPossible(hum)
        end
        hum:Move(dir, false)
    end

    local function Recover(hum, hrp, dir)
        JumpIfPossible(hum)
        local side = dir:Cross(Vector3.new(0, 1, 0))
        hum:Move((dir * 0.3 + side * (math.random() < 0.5 and 0.8 or -0.8)).Unit, false)
    end

    local function SmartGapJump(hum, hrp, dir)
        local reach = JumpReach()
        local edge = nil
        for d = 1, math.max(3, math.floor(reach)) do
            if not GroundInfo(hrp.Position + dir * d, 14) then edge = d break end
        end
        if not edge then return false end
        local landOK = false
        for d = edge + 1, edge + math.floor(reach) + 2 do
            if GroundInfo(hrp.Position + dir * d, 20) then landOK = true break end
        end
        if not landOK then return false end
        if edge <= 2.8 then JumpIfPossible(hum) end
        hum:Move(dir, false)
        return true
    end

    local function Navigate(hum, hrp, targetPos, fleeMode, holderDist)
        local myPos = hrp.Position
        local flat = Vector3.new(targetPos.X - myPos.X, 0, targetPos.Z - myPos.Z)
        if flat.Magnitude < 0.35 and math.abs(targetPos.Y - myPos.Y) < 1 then return end
        local dir = flat.Magnitude > 0.2 and flat.Unit or Vector3.new(0, 0, 1)

        local uDir = UserDir()
        if uDir and env.TBD_Config.ManualPriority then
            hum:Move(uDir, false)
            return
        end

        if lastPos and (myPos - lastPos).Magnitude < 0.45 then
            stuckTimer = stuckTimer + 0.09
        else
            stuckTimer = 0
        end
        lastPos = myPos
        if stuckTimer > 0.5 then
            Recover(hum, hrp, dir)
            stuckTimer = 0
            return
        end

        if TryLadder(hrp, hum, dir, targetPos.Y < myPos.Y - 3) then return end

        -- Alvo acima: plataforma, escada ou path vertical
        local heightGap = targetPos.Y - myPos.Y
        if heightGap > 2.2 and env.TBD_Config.MantleUp then
            local plat = FindPlatformAbove(hrp, dir)
            if plat then
                mantle = plat
                MantleJump(hum, hrp, dir, plat)
                return
            elseif heightGap > 5 then
                local route = FindUpRoute(hrp, targetPos)
                if route then
                    local rdir = Vector3.new(route.X - myPos.X, 0, route.Z - myPos.Z)
                    if rdir.Magnitude > 0.5 then
                        Steer(hum, hrp, rdir.Unit, false)
                        return
                    end
                end
            end
        end

        -- Borda com timing
        if env.TBD_Config.SmartJump and SmartGapJump(hum, hrp, dir) then
            if fleeMode and holderDist and holderDist < 22 then return end
        end

        local hasGround = GroundInfo(myPos + dir * 5, 20)
        if not hasGround then
            local right = dir:Cross(Vector3.new(0, 1, 0)).Unit
            local left = -right
            local rOK = GroundInfo(myPos + right * 7, 20)
            local lOK = GroundInfo(myPos + left * 7, 20)
            if rOK and lOK then
                Steer(hum, hrp, (math.sin(os.clock() * 2) > 0) and right or left, false)
            elseif rOK then
                Steer(hum, hrp, right, false)
            elseif lOK then
                Steer(hum, hrp, left, false)
            else
                JumpIfPossible(hum)
                hum:Move(-dir, false)
            end
            return
        end

        if env.TBD_Config.JumpOver and flat.Magnitude < 6.5 and not fleeMode then
            local enemyWall = WallInfo(myPos + Vector3.new(0, 1.2, 0), dir, 5)
            if enemyWall then
                JumpIfPossible(hum)
                Steer(hum, hrp, dir, true)
                return
            end
        end

        if flat.Magnitude > 16 then
            if os.clock() - lastPath > 0.32 or not waypoints then
                lastPath = os.clock()
                local path = PathfindingService:CreatePath({
                    AgentRadius = 2.2,
                    AgentHeight = 5,
                    AgentCanJump = true,
                    AgentCanClimb = true,
                    AgentJumpHeight = 8,
                    AgentMaxSlope = 45
                })
                local ok = pcall(function() path:ComputeAsync(myPos, targetPos) end)
                if ok and path.Status == Enum.PathStatus.Success then
                    waypoints = path:GetWaypoints()
                    wpIndex = 2
                else
                    waypoints = nil
                end
            end
            local wp = waypoints and waypoints[wpIndex]
            if wp then
                if (Vector3.new(wp.Position.X, 0, wp.Position.Z) - Vector3.new(myPos.X, 0, myPos.Z)).Magnitude < 4 then
                    wpIndex = wpIndex + 1
                    wp = waypoints[wpIndex]
                end
                if wp then
                    if wp.Action == Enum.PathWaypointAction.Jump then JumpIfPossible(hum) end
                    local wdir = Vector3.new(wp.Position.X - myPos.X, 0, wp.Position.Z - myPos.Z)
                    if wdir.Magnitude > 0.4 then
                        Steer(hum, hrp, wdir.Unit, wp.Action == Enum.PathWaypointAction.Jump)
                        return
                    end
                end
            end
        end

        Steer(hum, hrp, dir, false)
    end

    -- ==================== FLICK ==================== --

    local flicking = false

    local function Flick(hum, hrp, dir)
        if flicking then return end
        flicking = true
        task.spawn(function()
            pcall(function()
                local base = CFrame.lookAt(hrp.Position, hrp.Position + dir)
                local prev = hum.AutoRotate
                hum.AutoRotate = false
                local start = hrp.CFrame
                for i = 1, 6 do
                    local ang = math.rad(200 * (i / 6))
                    hrp.CFrame = CFrame.new(start.Position) * (start - start.Position) * CFrame.Angles(0, ang, 0) + start.Position
                    RunService.RenderStepped:Wait()
                end
                hrp.CFrame = base
                hum.AutoRotate = prev
            end)
            flicking = false
        end)
    end

    -- ==================== BACKSHOT ==================== --

    local backshotActive = false

    env.TBD_StartBackshot = function()
        if backshotActive then return end
        local char = LocalPlayer.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if not (hrp and hum and hum.Health > 0) then return end
        local target = GetTarget()
        if not target then
            Notify("Backshot", "Sem rival na partida.")
            return
        end
        backshotActive = true
        SetStatus("BACKSHOT", PINK)
        task.spawn(function()
            local t0 = os.clock()
            while os.clock() - t0 < 4 and backshotActive and env.TBD_Config.Running do
                local c = LocalPlayer.Character
                local r = c and c:FindFirstChild("HumanoidRootPart")
                local h = c and c:FindFirstChildOfClass("Humanoid")
                local t, tc = GetTarget()
                if not (r and h and h.Health > 0 and t and tc) then break end

                local look = Vector3.new(t.CFrame.LookVector.X, 0, t.CFrame.LookVector.Z)
                if look.Magnitude < 0.1 then look = Vector3.new(1, 0, 0) end
                look = look.Unit

                local rel = Vector3.new(r.Position.X - t.Position.X, 0, r.Position.Z - t.Position.Z)
                local dist = rel.Magnitude
                local relDir = dist > 0.2 and rel.Unit or -look
                local ang = math.deg(math.acos(math.clamp(relDir:Dot(-look), -1, 1)))

                local tool = c:FindFirstChildOfClass("Tool")
                local behind = t.Position - look * 3.2

                if ang < 42 or dist < 3.0 then
                    local d = Vector3.new(behind.X - r.Position.X, 0, behind.Z - r.Position.Z)
                    if d.Magnitude < 0.4 then d = -look end
                    h:Move(d.Unit, false)
                    FireTouches(TouchParts(c, tool), tc)
                    if dist < 2.3 then
                        FireTouches(TouchParts(c, tool), tc)
                        JumpIfPossible(h)
                        if os.clock() - lastFlick > 0.45 then
                            lastFlick = os.clock()
                            Flick(h, r, -look)
                        end
                    end
                else
                    local side = relDir:Cross(Vector3.new(0, 1, 0))
                    local orbit = (side * 0.85 - relDir * 0.3).Unit
                    if dist > 9 then
                        orbit = (relDir * 0.55 + orbit * 0.6).Unit
                        JumpIfPossible(h)
                    end
                    h:Move(orbit, false)
                end
                task.wait(0.055)
            end
            backshotActive = false
        end)
    end

    Add(UserInputService.InputBegan:Connect(function(input, processed)
        if processed then return end
        if UserInputService:GetFocusedTextBox() then return end
        if input.KeyCode == Enum.KeyCode.R then
            if env.TBD_StartBackshot then env.TBD_StartBackshot() end
        end
    end))

    -- ==================== LOOP COMBATE ==================== --

    task.spawn(function()
        while env.TBD_Config.Running do
            task.wait(0.09 + math.random() * 0.04)
            if env.TBD_Config.AutoPlay and not backshotActive then
                pcall(function()
                    local char = LocalPlayer.Character
                    local hrp = char and char:FindFirstChild("HumanoidRootPart")
                    local hum = char and char:FindFirstChildOfClass("Humanoid")
                    if not (hrp and hum and hum.Health > 0) then return end

                    local iHaveBomb = IsBombHolder(LocalPlayer, char)
                    local tool = char:FindFirstChildOfClass("Tool")

                    if iHaveBomb then
                        local target, tChar = GetTarget()
                        if not target or not tChar then
                            SetStatus("SEM RIVAL", Color3.fromRGB(160, 170, 190))
                            InfoLbl.Text = "procurando jogador da partida"
                            return
                        end

                        local dist = (hrp.Position - target.Position).Magnitude
                        SetStatus("CAÇANDO", Color3.fromRGB(255, 110, 90))
                        InfoLbl.Text = string.format("dist %.0f | touch %s", dist, hasFireTouch and "on" or "pump")

                        local vel = target.AssemblyLinearVelocity or Vector3.new(0, 0, 0)
                        local pred = target.Position + vel * 0.13
                        local dir = Vector3.new(pred.X - hrp.Position.X, 0, pred.Z - hrp.Position.Z)
                        if dir.Magnitude > 0.1 then dir = dir.Unit end

                        if env.TBD_Config.AutoFlick and dist <= 11 and os.clock() - lastFlick > 0.5 then
                            lastFlick = os.clock()
                            Flick(hum, hrp, dir)
                        end

                        local hits = OverlapTarget(tChar)
                        if #hits > 0 then
                            FireTouches(TouchParts(char, tool), tChar)
                            if env.TBD_Config.AnkleBreak and os.clock() - lastTouchBurst > 0.05 then
                                lastTouchBurst = os.clock()
                                local spd = Speed()
                                hrp.AssemblyLinearVelocity = Vector3.new(
                                    dir.X * spd * 1.25,
                                    math.max(hrp.AssemblyLinearVelocity.Y, 2),
                                    dir.Z * spd * 1.25
                                )
                                pcall(function()
                                    local eh = tChar:FindFirstChildOfClass("Humanoid")
                                    if eh and eh:GetState() ~= Enum.HumanoidStateType.FallingDown then
                                        eh:ChangeState(Enum.HumanoidStateType.FallingDown)
                                    end
                                end)
                            end
                        end

                        Navigate(hum, hrp, pred, false, nil)
                    else
                        local holderHRP, holderDist = nil, math.huge
                        if env.TBD_Config.RivalLock then
                            if not IsRivalValid() then PickRival() end
                            if IsRivalValid() then
                                local r = rival.Character:FindFirstChild("HumanoidRootPart")
                                if r then
                                    holderHRP = r
                                    holderDist = (hrp.Position - r.Position).Magnitude
                                end
                            end
                        else
                            for _, p in ipairs(Players:GetPlayers()) do
                                if p ~= LocalPlayer and p.Character and IsBombHolder(p, p.Character) then
                                    local r = p.Character:FindFirstChild("HumanoidRootPart")
                                    if r then
                                        local d = (hrp.Position - r.Position).Magnitude
                                        if d < holderDist then
                                            holderDist, holderHRP = d, r
                                        end
                                    end
                                end
                            end
                        end

                        if holderHRP and holderDist < 55 then
                            SetStatus("FUGINDO", Color3.fromRGB(0, 235, 190))
                            InfoLbl.Text = string.format("ameaça a %.0f studs", holderDist)
                            local away = Vector3.new(hrp.Position.X - holderHRP.Position.X, 0, hrp.Position.Z - holderHRP.Position.Z)
                            if away.Magnitude < 0.1 then away = Vector3.new(1, 0, 0) end
                            local esc = away.Unit
                            if holderDist < 12 then
                                local side = esc:Cross(Vector3.new(0, 1, 0)) * (math.sin(os.clock() * 6) >= 0 and 1 or -1)
                                esc = (esc + side * 0.55).Unit
                            end
                            Navigate(hum, hrp, hrp.Position + esc * 22, true, holderDist)
                        elseif holderHRP then
                            SetStatus("SEGURO", Color3.fromRGB(110, 235, 140))
                            InfoLbl.Text = "fora de alcance"
                        else
                            SetStatus("AGUARDANDO", Color3.fromRGB(200, 200, 130))
                        end
                    end
                end)
            end
        end
    end)

    -- ==================== LOOP VISUAL ==================== --

    Add(RunService.Heartbeat:Connect(function()
        if not env.TBD_Config.Running then return end
        local myChar = LocalPlayer.Character
        local myHRP = myChar and myChar:FindFirstChild("HumanoidRootPart")
        local myHum = myChar and myChar:FindFirstChildOfClass("Humanoid")

        if myHum and env.TBD_Config.SpeedBoost then
            myHum.WalkSpeed = env.TBD_Config.SpeedValue
            if myHum.UseJumpPower then myHum.JumpPower = 58 end
        elseif myHum then
            myHum.WalkSpeed = 16
        end

        if env.TBD_Config.ProxyHitbox and myHRP and myChar then
            local p = EnsurePump(myChar, myHRP)
            local sz = env.TBD_Config.PumpSize
            p.Size = Vector3.new(sz, sz, sz)
            p.Transparency = env.TBD_Config.ShowHitbox and 0.75 or 1
        else
            DestroyPump()
        end

        local iHaveBomb = IsBombHolder(LocalPlayer, myChar)
        for _, player in ipairs(Players:GetPlayers()) do
            if player ~= LocalPlayer and player.Character then
                local eChar = player.Character
                local eHRP = eChar:FindFirstChild("HumanoidRootPart")
                local mate = IsTeammate(player)
                local proxy = eChar:FindFirstChild("TBD_ProxyBody")

                if env.TBD_Config.ProxyHitbox and not mate and eHRP then
                    local sz = env.TBD_Config.HitboxSize
                    if not proxy then
                        proxy = Instance.new("Part")
                        proxy.Name = "TBD_ProxyBody"
                        proxy.Shape = Enum.PartType.Block
                        proxy.Anchored = false
                        proxy.CanCollide = false
                        proxy.CanTouch = true
                        proxy.CanQuery = false
                        proxy.Massless = true
                        proxy.Material = Enum.Material.ForceField
                        proxy.Color = ACCENT
                        proxy.Size = Vector3.new(sz, sz, sz)
                        proxy.CFrame = eHRP.CFrame
                        proxy.Parent = eChar
                        local w = Instance.new("WeldConstraint")
                        w.Part0 = eHRP
                        w.Part1 = proxy
                        w.Parent = proxy
                    end
                    proxy.Size = Vector3.new(sz, sz, sz)
                    proxy.Transparency = env.TBD_Config.ShowHitbox and 0.7 or 1

                    if hasFireTouch and iHaveBomb and #OverlapTarget(eChar) > 0 then
                        FireTouches(TouchParts(myChar, myChar and myChar:FindFirstChildOfClass("Tool")), eChar)
                    end
                elseif proxy then
                    proxy:Destroy()
                end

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
                    elseif mate then
                        esp.FillColor = Color3.fromRGB(50, 230, 110)
                        esp.OutlineColor = Color3.fromRGB(160, 255, 190)
                    else
                        esp.FillColor = Color3.fromRGB(0, 200, 255)
                        esp.OutlineColor = Color3.fromRGB(255, 255, 255)
                    end
                elseif esp then
                    esp:Destroy()
                end
            end
        end
    end))

    local charConn
    local function BindChar(c)
        if charConn then charConn:Disconnect() end
        local h = c:WaitForChild("Humanoid", 5)
        if h then
            charConn = h.StateChanged:Connect(function(_, st)
                if st == Enum.HumanoidStateType.Landed and env.TBD_Config.SpeedBoost then
                    h.WalkSpeed = env.TBD_Config.SpeedValue
                end
            end)
            Add(charConn)
        end
    end

    if LocalPlayer.Character then BindChar(LocalPlayer.Character) end
    Add(LocalPlayer.CharacterAdded:Connect(BindChar))
    Add(Players.PlayerAdded:Connect(function() task.wait(0.4); RefreshIgnore() end))

    RefreshIgnore()
    task.spawn(function()
        while env.TBD_Config.Running do
            task.wait(1)
            RefreshIgnore()
        end
    end)

    env.TBD_Unload = function()
        env.TBD_Config.Running = false
        for _, conn in ipairs(Connections) do
            pcall(function() if conn then conn:Disconnect() end end)
        end
        for _, p in ipairs(Players:GetPlayers()) do
            if p.Character then
                for _, n in ipairs({ "TBD_ProxyBody", "TBD_Highlight" }) do
                    local o = p.Character:FindFirstChild(n)
                    if o then o:Destroy() end
                end
            end
        end
        for _, d in ipairs(Workspace:GetDescendants()) do
            if d.Name == "TBD_Pump" or d.Name == "TBD_ClimbHelper" then d:Destroy() end
        end
        local c = LocalPlayer.Character
        local h = c and c:FindFirstChildOfClass("Humanoid")
        if h then h.WalkSpeed = 16 end
        pcall(function() ScreenGui:Destroy() end)
        env.TBD_Unload = nil
        env.TBD_StartBackshot = nil
    end

    SetStatus("PRONTO", ACCENT)
    Notify("Apex Engine v5.1", "Backshot [R], salto com timing e mantle ativos.")
end, function(err) return tostring(err) end)

if not okMain then
    warn("Apex erro: " .. tostring(errMain))
    Notify("Erro no Script", tostring(errMain))
end