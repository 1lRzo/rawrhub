-- ╔══════════════════════════════════════════════════════╗
-- ║          ✦ AI HUB • Universal Executor Script       ║
-- ║      Assistente de IA com Chat Bypass • v2.0        ║
-- ║  Synapse X • KRNL • Fluxus • Script-Ware e mais    ║
-- ╚══════════════════════════════════════════════════════╝

-- [[ SERVICES ]]
local Players       = game:GetService("Players")
local TweenService  = game:GetService("TweenService")
local UIS           = game:GetService("UserInputService")
local HttpService   = game:GetService("HttpService")
local RunService    = game:GetService("RunService")

local LP     = Players.LocalPlayer
local PGui   = LP:WaitForChild("PlayerGui")

-- [[ GUI PARENT ]]
local GuiParent = PGui
pcall(function()
    if syn and syn.protect_gui then
        GuiParent = game:GetService("CoreGui")
    elseif protectgui then
        GuiParent = game:GetService("CoreGui")
    end
end)

-- [[ HTTP WRAPPER — Compatível com todos os executores ]]
local function Http(opts)
    local fns = {
        request,
        syn      and syn.request,
        http     and http.request,
        SENTINEL_V2 and SENTINEL_V2.request,
        fluxus   and fluxus.request,
        httpRequest,
    }
    for _, fn in ipairs(fns) do
        if type(fn) == "function" then
            local ok, res = pcall(fn, opts)
            if ok and res then return res end
        end
    end
    error("[AI Hub] Nenhum método HTTP encontrado. Use um executor com suporte a HTTP.")
end

-- ═══════════════════════════════════════
--            MODELOS DE IA
-- ═══════════════════════════════════════
local Models = {
    {
        Id   = "mimo-v2.6-flash:free",
        Name = "Mimo v2.6 Flash",
        Provider = "TokenHarbor",
        Tag  = "TOKENHARBOR • FREE",
        Icon = "⚡",
        Url  = "https://tokenharbor.ai/v1/chat/completions",
        Key  = "thk_live_34mgJWfbFIVxLtuqGkyXAMDPtY_7qr_8VYP2UKsINMlvzn6wwZemz5s9fhnFrrmx",
    },
    {
        Id   = "community/scriptsnsenses-sys/gpt-6-luna:free",
        Name = "GPT-6 Luna Free",
        Provider = "Pollinations",
        Tag  = "POLLINATIONS • FREE",
        Icon = "🌙",
        Url  = "https://gen.pollinations.ai/v1/chat/completions",
        Key  = "sk_wFTJzeMtd6JRNKagK4C68tEOo6BcBgrx",
    },
    {
        Id   = "community/chirag-gamer/gpt-oss-120b",
        Name = "GPT OSS 120B",
        Provider = "Pollinations",
        Tag  = "POLLINATIONS • LLM",
        Icon = "🧠",
        Url  = "https://gen.pollinations.ai/v1/chat/completions",
        Key  = "sk_wFTJzeMtd6JRNKagK4C68tEOo6BcBgrx",
    },
    {
        Id   = "gpt-6-luna",
        Name = "GPT-6 Luna",
        Provider = "COArena",
        Tag  = "COARENA • LUNA",
        Icon = "🌟",
        Url  = "https://coarena.ai/api/v1/chat/completions",
        Key  = "coa_16caada09c8414e36108d6530602d8bb",
    },
    {
        Id   = "deepseek-v4-1-flash-1017",
        Name = "DeepSeek V4 Flash",
        Provider = "COArena",
        Tag  = "COARENA • DEEPSEEK",
        Icon = "🔍",
        Url  = "https://coarena.ai/api/v1/chat/completions",
        Key  = "coa_16caada09c8414e36108d6530602d8bb",
    },
    {
        Id   = "gemini-3-8-flash",
        Name = "Gemini 3.8 Flash",
        Provider = "COArena",
        Tag  = "COARENA • GEMINI",
        Icon = "💎",
        Url  = "https://coarena.ai/api/v1/chat/completions",
        Key  = "coa_16caada09c8414e36108d6530602d8bb",
    },
}

-- ═══════════════════════════════════════
--               TEMA
-- ═══════════════════════════════════════
local T = {
    Bg         = Color3.fromRGB(7,  7,  17),
    Surf       = Color3.fromRGB(13, 13, 27),
    Card       = Color3.fromRGB(19, 19, 40),
    CardHov    = Color3.fromRGB(24, 24, 50),
    Accent     = Color3.fromRGB(108,66,255),
    AccentHov  = Color3.fromRGB(130,90,255),
    AccentDark = Color3.fromRGB(68, 38,195),
    Text       = Color3.fromRGB(232,232,255),
    TextSub    = Color3.fromRGB(145,145,185),
    TextMut    = Color3.fromRGB(72, 72,112),
    Success    = Color3.fromRGB(55, 215,125),
    Error      = Color3.fromRGB(255, 75,100),
    Warn       = Color3.fromRGB(255,180, 55),
    Border     = Color3.fromRGB(30, 30, 60),
    UserBub    = Color3.fromRGB(90, 50,215),
    White      = Color3.fromRGB(255,255,255),
}

-- ═══════════════════════════════════════
--               ESTADO
-- ═══════════════════════════════════════
local S = {
    Model     = 1,
    History   = {},
    SysPrompt = "Você é uma IA assistente no Roblox. Responda sempre em português brasileiro, de forma casual e divertida como um gamer. Seja direto e mantenha respostas curtas (máx 150 chars para o chat do jogo).",
    Bypass    = true,
    AutoSend  = false,
    Loading   = false,
    Minimized = false,
    LastAI    = "",
    Tab       = "Chat",
}

-- ═══════════════════════════════════════
--            UTILITÁRIOS DE UI
-- ═══════════════════════════════════════
local function TW(obj, props, t, style, dir)
    TweenService:Create(obj,
        TweenInfo.new(t or 0.25, style or Enum.EasingStyle.Quart, dir or Enum.EasingDirection.Out),
        props
    ):Play()
end

local function N(cls, props, parent)
    local o = Instance.new(cls)
    for k, v in pairs(props or {}) do
        pcall(function() o[k] = v end)
    end
    if parent then o.Parent = parent end
    return o
end

local function Rnd(p, r)
    N("UICorner", {CornerRadius = UDim.new(0, r or 8)}, p)
end

local function Brdr(p, c, t)
    N("UIStroke", {
        Color = c or T.Border, Thickness = t or 1,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    }, p)
end

local function Pad(p, a, b, c, d)
    N("UIPadding", {
        PaddingTop    = UDim.new(0, a or 8),
        PaddingRight  = UDim.new(0, b or a or 8),
        PaddingBottom = UDim.new(0, c or a or 8),
        PaddingLeft   = UDim.new(0, d or b or a or 8),
    }, p)
end

local function Grad(p, c1, c2, rot)
    N("UIGradient", {Color = ColorSequence.new(c1, c2), Rotation = rot or 90}, p)
end

local function HoverEffect(btn, normal, hover)
    btn.MouseEnter:Connect(function()  TW(btn, {BackgroundColor3 = hover},  0.15) end)
    btn.MouseLeave:Connect(function()  TW(btn, {BackgroundColor3 = normal}, 0.15) end)
end

-- ═══════════════════════════════════════
--            CHAT BYPASS
-- ═══════════════════════════════════════
local ZWS = "\u{200B}"  -- Zero-Width Space (invisível para leitores, bloqueia filtros)
local ZWJ = "\u{200D}"  -- Zero-Width Joiner (método alternativo)

local function Bypass(txt)
    if not S.Bypass then return txt end
    -- Insere ZWS entre cada caractere — invisível ao jogador, opaco ao filtro
    local r = ""
    for i = 1, #txt do
        if i > 1 then r = r .. ZWS end
        r = r .. txt:sub(i, i)
    end
    return r
end

-- ═══════════════════════════════════════
--           ENVIAR NO CHAT
-- ═══════════════════════════════════════
local function SendChat(msg)
    local m = Bypass(msg)

    -- Novo sistema: TextChatService
    local ok = pcall(function()
        local TCS = game:GetService("TextChatService")
        if TCS.ChatVersion == Enum.ChatVersion.TextChatService then
            local chs = TCS:FindFirstChild("TextChannels")
            if chs then
                for _, ch in pairs(chs:GetChildren()) do
                    if ch:IsA("TextChannel") then
                        ch:SendAsync(m)
                        return
                    end
                end
            end
        end
    end)

    -- Sistema legado (chat antigo)
    if not ok then
        pcall(function()
            game:GetService("ReplicatedStorage")
                .DefaultChatSystemChatEvents
                .SayMessageRequest:FireServer(m, "All")
        end)
    end
end

-- ═══════════════════════════════════════
--           REQUISIÇÃO IA
-- ═══════════════════════════════════════
local function AskAI(prompt, cb)
    local mdl = Models[S.Model]

    table.insert(S.History, {role = "user", content = prompt})

    -- Mantém apenas últimas 10 mensagens (evita overflow de tokens)
    local msgs = {{role = "system", content = S.SysPrompt}}
    local hs   = math.max(1, #S.History - 9)
    for i = hs, #S.History do
        table.insert(msgs, S.History[i])
    end

    local body = HttpService:JSONEncode({
        model       = mdl.Id,
        messages    = msgs,
        max_tokens  = 450,
        temperature = 0.85,
    })

    task.spawn(function()
        local ok, res = pcall(function()
            local r = Http({
                Url    = mdl.Url,
                Method = "POST",
                Headers = {
                    ["Content-Type"]  = "application/json",
                    ["Authorization"] = "Bearer " .. mdl.Key,
                },
                Body = body,
            })
            if r.StatusCode < 200 or r.StatusCode >= 300 then
                error("HTTP " .. r.StatusCode .. " → " .. (r.Body or "sem corpo"))
            end
            local d = HttpService:JSONDecode(r.Body)
            if not (d.choices and d.choices[1]) then
                error("Resposta inválida da API")
            end
            return d.choices[1].message.content
        end)

        if ok then
            table.insert(S.History, {role = "assistant", content = res})
            S.LastAI = res
        end
        cb(ok, res)
    end)
end

-- ══════════════════════════════════════════════════════
--                      INTERFACE
-- ══════════════════════════════════════════════════════

-- Remove hub anterior se existir
if GuiParent:FindFirstChild("AIHubX") then
    GuiParent.AIHubX:Destroy()
end

local GUI = N("ScreenGui", {
    Name           = "AIHubX",
    ResetOnSpawn   = false,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    DisplayOrder   = 100,
}, GuiParent)

-- Dimensões da janela
local W, H = 630, 470

-- ── FRAME PRINCIPAL ──────────────────────────────────
local Main = N("Frame", {
    Size              = UDim2.new(0, W, 0, H),
    Position          = UDim2.new(0.5, -W/2, 0.5, -H/2),
    BackgroundColor3  = T.Bg,
    BorderSizePixel   = 0,
    ClipsDescendants  = true,
}, GUI)
Rnd(Main, 14)
Brdr(Main, T.Border, 1)

-- Brilho decorativo de fundo
do
    local glow = N("Frame", {
        Size=UDim2.new(1.5,0,1.5,0), Position=UDim2.new(-0.25,0,-0.5,0),
        BackgroundColor3=T.Accent, BackgroundTransparency=0.96, BorderSizePixel=0,
    }, Main)
    Rnd(glow, 999)
end

-- ── BARRA DE TÍTULO ──────────────────────────────────
local TH = 56
local TB = N("Frame", {
    Size=UDim2.new(1,0,0,TH), BackgroundColor3=T.Surf, BorderSizePixel=0,
}, Main)
Rnd(TB, 14)
N("Frame",{Size=UDim2.new(1,0,0.5,0),Position=UDim2.new(0,0,0.5,0),BackgroundColor3=T.Surf,BorderSizePixel=0},TB)

-- Linha de acento embaixo da barra de título
local accLine = N("Frame",{Size=UDim2.new(1,0,0,2),Position=UDim2.new(0,0,1,-2),BackgroundColor3=T.Accent,BorderSizePixel=0,ZIndex=3},TB)
Grad(accLine, T.Accent, Color3.fromRGB(50,140,255), 0)

-- Logo
local LogoF = N("Frame",{Size=UDim2.new(0,38,0,38),Position=UDim2.new(0,11,0.5,-19),BackgroundColor3=T.Accent,BorderSizePixel=0,ZIndex=3},TB)
Rnd(LogoF, 11)
Grad(LogoF, T.Accent, T.AccentDark, 135)
local LogoLbl = N("TextLabel",{Size=UDim2.new(1,0,1,0),BackgroundTransparency=1,Text="AI",TextColor3=T.White,TextScaled=true,Font=Enum.Font.GothamBold,ZIndex=4},LogoF)
Pad(LogoLbl, 8, 7, 8, 7)

N("TextLabel",{Size=UDim2.new(0,180,0,20),Position=UDim2.new(0,59,0,9),BackgroundTransparency=1,Text="AI HUB",TextColor3=T.Text,TextSize=17,Font=Enum.Font.GothamBold,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=3},TB)
N("TextLabel",{Size=UDim2.new(0,230,0,13),Position=UDim2.new(0,59,0,32),BackgroundTransparency=1,Text="Assistente de IA • Universal Executor",TextColor3=T.TextSub,TextSize=9.5,Font=Enum.Font.Gotham,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=3},TB)

-- Botões de janela
local function WBtn(col, xo)
    local b = N("TextButton",{
        Size=UDim2.new(0,13,0,13), Position=UDim2.new(1,xo,0.5,-6),
        BackgroundColor3=col, Text="", ZIndex=5, AutoButtonColor=false,
    }, TB)
    Rnd(b, 7)
    b.MouseEnter:Connect(function() TW(b,{Size=UDim2.new(0,15,0,15),Position=UDim2.new(1,xo-1,0.5,-7)},0.1) end)
    b.MouseLeave:Connect(function() TW(b,{Size=UDim2.new(0,13,0,13),Position=UDim2.new(1,xo,0.5,-6)},0.1) end)
    return b
end
local BClose = WBtn(Color3.fromRGB(255,80,80),  -17)
local BMin   = WBtn(Color3.fromRGB(255,180,55), -37)

-- ── ÁREA DE CONTEÚDO ─────────────────────────────────
local Content = N("Frame",{
    Size=UDim2.new(1,-12,1,-(TH+8)), Position=UDim2.new(0,6,0,TH+4),
    BackgroundTransparency=1, BorderSizePixel=0,
},Main)

-- ── SIDEBAR ──────────────────────────────────────────
local SW = 160
local Side = N("Frame",{
    Size=UDim2.new(0,SW,1,0), BackgroundColor3=T.Surf, BorderSizePixel=0,
},Content)
Rnd(Side,10)
Brdr(Side,T.Border,1)

-- Card de modelo ativo
local MC = N("Frame",{
    Size=UDim2.new(1,-10,0,70), Position=UDim2.new(0,5,0,7),
    BackgroundColor3=T.Card, BorderSizePixel=0,
},Side)
Rnd(MC,9)
Brdr(MC,T.Accent,1)
local mcg=N("Frame",{Size=UDim2.new(1,0,1,0),BackgroundColor3=T.Accent,BackgroundTransparency=0.88,BorderSizePixel=0},MC)
Rnd(mcg,9)

local MIco = N("TextLabel",{
    Size=UDim2.new(0,34,0,34),Position=UDim2.new(0,8,0.5,-17),
    BackgroundColor3=T.Accent,Text=Models[1].Icon,TextScaled=true,
    BorderSizePixel=0,ZIndex=2,
},MC)
Rnd(MIco,9); Pad(MIco,6,6,6,6)

local MNameL= N("TextLabel",{Size=UDim2.new(1,-50,0,16),Position=UDim2.new(0,48,0,10),BackgroundTransparency=1,Text=Models[1].Name,TextColor3=T.Text,TextSize=11,Font=Enum.Font.GothamSemibold,TextXAlignment=Enum.TextXAlignment.Left,TextTruncate=Enum.TextTruncate.AtEnd,ZIndex=2},MC)
local MTagL = N("TextLabel",{Size=UDim2.new(1,-50,0,12),Position=UDim2.new(0,48,0,29),BackgroundTransparency=1,Text=Models[1].Tag,TextColor3=T.Accent,TextSize=8,Font=Enum.Font.GothamBold,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=2},MC)
local MDot  = N("Frame",{Size=UDim2.new(0,7,0,7),Position=UDim2.new(0,48,0,48),BackgroundColor3=T.Success,BorderSizePixel=0,ZIndex=2},MC)
Rnd(MDot,4)
local MStatL= N("TextLabel",{Size=UDim2.new(1,-60,0,10),Position=UDim2.new(0,60,0,47),BackgroundTransparency=1,Text="Pronto",TextColor3=T.Success,TextSize=9,Font=Enum.Font.Gotham,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=2},MC)

-- Tabs de navegação
local TabDefs = {
    {id="Chat",     icon="💬", label="Chat IA"},
    {id="Models",   icon="🧠", label="Modelos"},
    {id="Settings", icon="⚙️", label="Config."},
    {id="About",    icon="✦",  label="Sobre"},
}
local NavBtns, NavTexts, NavIcons = {}, {}, {}

for i, tab in ipairs(TabDefs) do
    local yp  = 86 + (i-1)*41
    local sel = tab.id == "Chat"
    local btn = N("TextButton",{
        Size=UDim2.new(1,-10,0,36),Position=UDim2.new(0,5,0,yp),
        BackgroundColor3=T.Accent,BackgroundTransparency=sel and 0.3 or 1,
        Text="",BorderSizePixel=0,AutoButtonColor=false,ZIndex=2,
    },Side)
    Rnd(btn,8)

    local ic = N("TextLabel",{Size=UDim2.new(0,22,1,0),Position=UDim2.new(0,8,0,0),BackgroundTransparency=1,Text=tab.icon,TextColor3=sel and T.Text or T.TextSub,TextSize=14,Font=Enum.Font.GothamBold,ZIndex=3},btn)
    local tx = N("TextLabel",{Size=UDim2.new(1,-34,1,0),Position=UDim2.new(0,34,0,0),BackgroundTransparency=1,Text=tab.label,TextColor3=sel and T.Text or T.TextSub,TextSize=11,Font=Enum.Font.GothamSemibold,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=3},btn)

    if sel then
        local bar=N("Frame",{Size=UDim2.new(0,3,0.6,0),Position=UDim2.new(0,0,0.2,0),BackgroundColor3=T.AccentHov,BorderSizePixel=0,ZIndex=4},btn)
        Rnd(bar,2)
    end

    NavBtns[tab.id]=btn; NavTexts[tab.id]=tx; NavIcons[tab.id]=ic
end

-- Card de Bypass no sidebar
local ByCard = N("Frame",{Size=UDim2.new(1,-10,0,30),Position=UDim2.new(0,5,1,-72),BackgroundColor3=T.Card,BorderSizePixel=0},Side)
Rnd(ByCard,8); Brdr(ByCard,T.Border,1)
N("TextLabel",{Size=UDim2.new(0,22,1,0),Position=UDim2.new(0,7,0,0),BackgroundTransparency=1,Text="🛡️",TextSize=13,Font=Enum.Font.GothamBold},ByCard)
N("TextLabel",{Size=UDim2.new(0.5,0,1,0),Position=UDim2.new(0,32,0,0),BackgroundTransparency=1,Text="Bypass",TextColor3=T.TextSub,TextSize=10,Font=Enum.Font.GothamSemibold,TextXAlignment=Enum.TextXAlignment.Left},ByCard)

local ByTog = N("TextButton",{Size=UDim2.new(0,38,0,20),Position=UDim2.new(1,-46,0.5,-10),BackgroundColor3=S.Bypass and T.Accent or T.TextMut,Text="",BorderSizePixel=0,AutoButtonColor=false},ByCard)
Rnd(ByTog,10)
local ByKnob= N("Frame",{Size=UDim2.new(0,14,0,14),Position=S.Bypass and UDim2.new(1,-17,0.5,-7) or UDim2.new(0,3,0.5,-7),BackgroundColor3=T.White,BorderSizePixel=0},ByTog)
Rnd(ByKnob,7)

N("TextLabel",{Size=UDim2.new(1,0,0,13),Position=UDim2.new(0,0,1,-36),BackgroundTransparency=1,Text="AI Hub v2.0 • Universal",TextColor3=T.TextMut,TextSize=7.5,Font=Enum.Font.Gotham,TextXAlignment=Enum.TextXAlignment.Center},Side)

-- ── CONTAINER DOS PANELS ─────────────────────────────
local PC = N("Frame",{
    Size=UDim2.new(1,-(SW+6),1,0),Position=UDim2.new(0,SW+6,0,0),
    BackgroundTransparency=1, BorderSizePixel=0,
},Content)

local PanelFrames = {}
local function NewPanel(id)
    local p = N("Frame",{Size=UDim2.new(1,0,1,0),BackgroundTransparency=1,Visible=id=="Chat"},PC)
    PanelFrames[id]=p; return p
end

-- ══════════════════════════════════════════════
--                 CHAT PANEL
-- ══════════════════════════════════════════════
local ChatP = NewPanel("Chat")

local ChatBox = N("Frame",{Size=UDim2.new(1,0,1,-84),BackgroundColor3=T.Surf,BorderSizePixel=0},ChatP)
Rnd(ChatBox,10); Brdr(ChatBox,T.Border,1)

local ChatScr = N("ScrollingFrame",{
    Size=UDim2.new(1,-6,1,-8),Position=UDim2.new(0,3,0,4),
    BackgroundTransparency=1,BorderSizePixel=0,
    ScrollBarThickness=2,ScrollBarImageColor3=T.Accent,
    CanvasSize=UDim2.new(0,0,0,0),AutomaticCanvasSize=Enum.AutomaticSize.Y,
},ChatBox)
Pad(ChatScr,6,4,6,4)
N("UIListLayout",{SortOrder=Enum.SortOrder.LayoutOrder,Padding=UDim.new(0,5)},ChatScr)

-- Barra de ações
local ABar = N("Frame",{Size=UDim2.new(1,0,0,26),Position=UDim2.new(0,0,1,-82),BackgroundTransparency=1},ChatP)
N("UIListLayout",{SortOrder=Enum.SortOrder.LayoutOrder,FillDirection=Enum.FillDirection.Horizontal,Padding=UDim.new(0,5)},ABar)

local function ABtn(txt, order)
    local b = N("TextButton",{
        Size=UDim2.new(0,0,1,0),AutomaticSize=Enum.AutomaticSize.X,
        BackgroundColor3=T.Card,Text=txt,TextColor3=T.TextSub,
        TextSize=10,Font=Enum.Font.GothamSemibold,
        BorderSizePixel=0,AutoButtonColor=false,LayoutOrder=order,
    },ABar)
    Rnd(b,6); Brdr(b,T.Border,1); Pad(b,4,10,4,10)
    b.MouseEnter:Connect(function() TW(b,{TextColor3=T.Text,BackgroundColor3=T.CardHov},0.15) end)
    b.MouseLeave:Connect(function() TW(b,{TextColor3=T.TextSub,BackgroundColor3=T.Card},0.15) end)
    return b
end

local BSendChat = ABtn("📤  Enviar no Chat", 1)
local BClear    = ABtn("🗑️  Limpar Chat",    2)
local BCopy     = ABtn("📋  Copiar Resp.",   3)

-- Input
local InBar = N("Frame",{Size=UDim2.new(1,0,0,46),Position=UDim2.new(0,0,1,-46),BackgroundColor3=T.Surf,BorderSizePixel=0},ChatP)
Rnd(InBar,10); Brdr(InBar,T.Border,1)

local MsgIn = N("TextBox",{
    Size=UDim2.new(1,-82,1,-10),Position=UDim2.new(0,10,0,5),
    BackgroundTransparency=1,Text="",
    PlaceholderText="Pergunte algo ou diga para eu enviar no chat...",
    PlaceholderColor3=T.TextMut,TextColor3=T.Text,
    TextSize=11,Font=Enum.Font.Gotham,
    ClearTextOnFocus=false,MultiLine=false,
    TextXAlignment=Enum.TextXAlignment.Left,
},InBar)

local BSend = N("TextButton",{
    Size=UDim2.new(0,66,1,-10),Position=UDim2.new(1,-74,0,5),
    BackgroundColor3=T.Accent,Text="Enviar",
    TextColor3=T.White,TextSize=11,Font=Enum.Font.GothamBold,
    BorderSizePixel=0,AutoButtonColor=false,
},InBar)
Rnd(BSend,8)
HoverEffect(BSend, T.Accent, T.AccentHov)

-- Construtores de mensagem
local msgN = 0

local function SysMsg(txt)
    msgN += 1
    local f = N("Frame",{
        Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,
        BackgroundColor3=T.Card,BorderSizePixel=0,LayoutOrder=msgN,
    },ChatScr)
    Rnd(f,8); Pad(f,7,10,7,10)
    N("TextLabel",{
        Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,
        BackgroundTransparency=1,Text=txt,TextColor3=T.TextMut,
        TextSize=10,Font=Enum.Font.Gotham,
        TextXAlignment=Enum.TextXAlignment.Center,TextWrapped=true,
    },f)
    task.wait()
    ChatScr.CanvasPosition = Vector2.new(0, math.huge)
end

local function ChatMsg(txt, isUser)
    msgN += 1
    local row = N("Frame",{
        Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,
        BackgroundTransparency=1,LayoutOrder=msgN,
    },ChatScr)

    -- Avatar
    local ava = N("TextLabel",{
        Size=UDim2.new(0,22,0,22),
        Position=isUser and UDim2.new(1,-22,0,2) or UDim2.new(0,0,0,2),
        BackgroundColor3=isUser and T.Accent or T.AccentDark,
        Text=isUser and "👤" or "🤖",TextScaled=true,
        BorderSizePixel=0,ZIndex=2,
    },row)
    Rnd(ava,11); Pad(ava,3,3,3,3)

    -- Bubble
    local bub = N("Frame",{
        Size=isUser and UDim2.new(0.78,0,0,0) or UDim2.new(0.80,-28,0,0),
        Position=isUser and UDim2.new(0.22,0,0,0) or UDim2.new(0,26,0,0),
        AutomaticSize=Enum.AutomaticSize.Y,
        BackgroundColor3=isUser and T.UserBub or T.Card,
        BorderSizePixel=0,ZIndex=2,
    },row)
    Rnd(bub,10); Pad(bub,8,10,8,10)
    if not isUser then Brdr(bub,T.Border,1) end

    N("TextLabel",{
        Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,
        BackgroundTransparency=1,Text=txt,TextColor3=T.Text,
        TextSize=11,Font=Enum.Font.Gotham,
        TextXAlignment=Enum.TextXAlignment.Left,TextWrapped=true,
        ZIndex=3,
    },bub)

    task.wait(0.03)
    ChatScr.CanvasPosition = Vector2.new(0, math.huge)
    return row
end

local function LoadingMsg()
    msgN += 1
    local f = N("Frame",{
        Size=UDim2.new(0.3,0,0,36),BackgroundColor3=T.Card,
        BorderSizePixel=0,LayoutOrder=msgN,
    },ChatScr)
    Rnd(f,10); Brdr(f,T.Border,1)

    local dots = {}
    for i = 1, 3 do
        local d = N("Frame",{
            Size=UDim2.new(0,7,0,7),
            Position=UDim2.new(0,10+(i-1)*14,0.5,-3),
            BackgroundColor3=T.Accent,BorderSizePixel=0,
        },f)
        Rnd(d,4); dots[i]=d
    end

    local alive = true
    task.spawn(function()
        local t = 0
        while alive and task.wait(0.07) do
            t += 0.1
            for i, d in ipairs(dots) do
                local y = -3 + math.sin(t*5 + (i-1)*1.1)*5
                TW(d,{Position=UDim2.new(0,10+(i-1)*14,0.5,y)},0.08,Enum.EasingStyle.Sine)
            end
        end
    end)

    task.wait()
    ChatScr.CanvasPosition = Vector2.new(0, math.huge)
    return f, function() alive=false end
end

-- ══════════════════════════════════════════════
--               MODELOS PANEL
-- ══════════════════════════════════════════════
local ModelsP = NewPanel("Models")
N("TextLabel",{Size=UDim2.new(1,0,0,24),BackgroundTransparency=1,Text="🧠  Escolha o Modelo de IA",TextColor3=T.Text,TextSize=13,Font=Enum.Font.GothamBold,TextXAlignment=Enum.TextXAlignment.Left},ModelsP)

local ModScr = N("ScrollingFrame",{
    Size=UDim2.new(1,0,1,-28),Position=UDim2.new(0,0,0,28),
    BackgroundTransparency=1,BorderSizePixel=0,
    ScrollBarThickness=2,ScrollBarImageColor3=T.Accent,
    CanvasSize=UDim2.new(0,0,0,0),AutomaticCanvasSize=Enum.AutomaticSize.Y,
},ModelsP)
N("UIListLayout",{SortOrder=Enum.SortOrder.LayoutOrder,Padding=UDim.new(0,6)},ModScr)

local ModelCards = {}
for i, m in ipairs(Models) do
    local sel = i == S.Model
    local card = N("TextButton",{
        Size=UDim2.new(1,-4,0,64),BackgroundColor3=sel and T.CardHov or T.Card,
        Text="",BorderSizePixel=0,AutoButtonColor=false,LayoutOrder=i,
    },ModScr)
    Rnd(card,10)
    Brdr(card, sel and T.Accent or T.Border, sel and 1.5 or 1)
    if sel then Grad(card,T.CardHov,T.Card,90) end

    local icoF=N("Frame",{Size=UDim2.new(0,36,0,36),Position=UDim2.new(0,10,0.5,-18),BackgroundColor3=sel and T.Accent or T.AccentDark,BorderSizePixel=0},card)
    Rnd(icoF,10)
    N("TextLabel",{Size=UDim2.new(1,0,1,0),BackgroundTransparency=1,Text=m.Icon,TextScaled=true,Font=Enum.Font.GothamBold},icoF)
    Pad(icoF,6,6,6,6)

    local badge=N("Frame",{Size=UDim2.new(0,0,0,16),Position=UDim2.new(0,54,0,10),AutomaticSize=Enum.AutomaticSize.X,BackgroundColor3=T.Accent,BackgroundTransparency=0.75,BorderSizePixel=0},card)
    Rnd(badge,4); Pad(badge,2,6,2,6)
    N("TextLabel",{Size=UDim2.new(1,0,1,0),BackgroundTransparency=1,Text=m.Tag,TextColor3=Color3.fromRGB(180,160,255),TextSize=7,Font=Enum.Font.GothamBold},badge)

    N("TextLabel",{Size=UDim2.new(1,-58,0,16),Position=UDim2.new(0,54,0,30),BackgroundTransparency=1,Text=m.Name,TextColor3=T.Text,TextSize=12,Font=Enum.Font.GothamSemibold,TextXAlignment=Enum.TextXAlignment.Left},card)
    N("TextLabel",{Size=UDim2.new(1,-58,0,12),Position=UDim2.new(0,54,0,46),BackgroundTransparency=1,Text=m.Id,TextColor3=T.TextMut,TextSize=8,Font=Enum.Font.Gotham,TextXAlignment=Enum.TextXAlignment.Left,TextTruncate=Enum.TextTruncate.AtEnd},card)

    if sel then
        local chk=N("Frame",{Size=UDim2.new(0,20,0,20),Position=UDim2.new(1,-30,0.5,-10),BackgroundColor3=T.Accent,BorderSizePixel=0},card)
        Rnd(chk,10)
        N("TextLabel",{Size=UDim2.new(1,0,1,0),BackgroundTransparency=1,Text="✓",TextColor3=T.White,TextSize=11,Font=Enum.Font.GothamBold},chk)
    end

    ModelCards[i]=card

    HoverEffect(card, sel and T.CardHov or T.Card, T.CardHov)
    card.Activated:Connect(function()
        S.Model = i
        MIco.Text   = m.Icon
        MNameL.Text = m.Name
        MTagL.Text  = m.Tag
        for j, mc in ipairs(ModelCards) do
            TW(mc,{BackgroundColor3 = j==i and T.CardHov or T.Card},0.2)
        end
    end)
end

-- ══════════════════════════════════════════════
--              SETTINGS PANEL
-- ══════════════════════════════════════════════
local SettP = NewPanel("Settings")
N("TextLabel",{Size=UDim2.new(1,0,0,24),BackgroundTransparency=1,Text="⚙️  Configurações",TextColor3=T.Text,TextSize=13,Font=Enum.Font.GothamBold,TextXAlignment=Enum.TextXAlignment.Left},SettP)

local SettScr = N("ScrollingFrame",{
    Size=UDim2.new(1,0,1,-28),Position=UDim2.new(0,0,0,28),
    BackgroundTransparency=1,BorderSizePixel=0,
    ScrollBarThickness=2,CanvasSize=UDim2.new(0,0,0,0),AutomaticCanvasSize=Enum.AutomaticSize.Y,
},SettP)
N("UIListLayout",{SortOrder=Enum.SortOrder.LayoutOrder,Padding=UDim.new(0,8)},SettScr)

local function SettToggle(title, desc, default, cb, order)
    local row=N("Frame",{Size=UDim2.new(1,-4,0,56),BackgroundColor3=T.Card,BorderSizePixel=0,LayoutOrder=order},SettScr)
    Rnd(row,10); Brdr(row,T.Border,1); Pad(row,10,12,10,12)
    N("TextLabel",{Size=UDim2.new(0.65,0,0,16),BackgroundTransparency=1,Text=title,TextColor3=T.Text,TextSize=11,Font=Enum.Font.GothamSemibold,TextXAlignment=Enum.TextXAlignment.Left},row)
    N("TextLabel",{Size=UDim2.new(0.65,0,0,14),Position=UDim2.new(0,0,0,20),BackgroundTransparency=1,Text=desc,TextColor3=T.TextMut,TextSize=9,Font=Enum.Font.Gotham,TextXAlignment=Enum.TextXAlignment.Left,TextWrapped=true},row)

    local tog=N("TextButton",{Size=UDim2.new(0,44,0,24),Position=UDim2.new(1,-44,0.5,-12),BackgroundColor3=default and T.Accent or T.TextMut,Text="",BorderSizePixel=0,AutoButtonColor=false},row)
    Rnd(tog,12)
    local knob=N("Frame",{Size=UDim2.new(0,18,0,18),Position=default and UDim2.new(1,-21,0.5,-9) or UDim2.new(0,3,0.5,-9),BackgroundColor3=T.White,BorderSizePixel=0},tog)
    Rnd(knob,9)
    local val=default
    tog.Activated:Connect(function()
        val=not val
        TW(tog,{BackgroundColor3=val and T.Accent or T.TextMut},0.2)
        TW(knob,{Position=val and UDim2.new(1,-21,0.5,-9) or UDim2.new(0,3,0.5,-9)},0.2)
        if cb then cb(val) end
    end)
    return tog, knob
end

SettToggle("🛡️  Chat Bypass","Previne tags (###) no chat com caracteres invisíveis",S.Bypass,function(v)
    S.Bypass=v
    TW(ByTog,{BackgroundColor3=v and T.Accent or T.TextMut},0.2)
    TW(ByKnob,{Position=v and UDim2.new(1,-17,0.5,-7) or UDim2.new(0,3,0.5,-7)},0.2)
end, 1)

SettToggle("📤  Envio Automático","Envia a resposta da IA diretamente no chat do jogo",S.AutoSend,function(v) S.AutoSend=v end, 2)

-- System Prompt
local SysRow=N("Frame",{Size=UDim2.new(1,-4,0,115),BackgroundColor3=T.Card,BorderSizePixel=0,LayoutOrder=3},SettScr)
Rnd(SysRow,10); Brdr(SysRow,T.Border,1); Pad(SysRow,10,12,10,12)
N("TextLabel",{Size=UDim2.new(1,0,0,16),BackgroundTransparency=1,Text="🎭  Personalidade da IA (System Prompt)",TextColor3=T.Text,TextSize=11,Font=Enum.Font.GothamSemibold,TextXAlignment=Enum.TextXAlignment.Left},SysRow)
local SysBox=N("TextBox",{
    Size=UDim2.new(1,0,1,-22),Position=UDim2.new(0,0,0,20),
    BackgroundColor3=T.Surf,Text=S.SysPrompt,
    TextColor3=T.Text,PlaceholderText="System prompt da IA...",PlaceholderColor3=T.TextMut,
    TextSize=10,Font=Enum.Font.Gotham,MultiLine=true,
    TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Top,
    ClearTextOnFocus=false,BorderSizePixel=0,
},SysRow)
Rnd(SysBox,8); Pad(SysBox,6,8,6,8)
SysBox.FocusLost:Connect(function() S.SysPrompt=SysBox.Text end)

-- ══════════════════════════════════════════════
--                ABOUT PANEL
-- ══════════════════════════════════════════════
local AboutP = NewPanel("About")
local AbF = N("Frame",{Size=UDim2.new(1,0,1,0),BackgroundTransparency=1},AboutP)

local abIco=N("Frame",{Size=UDim2.new(0,72,0,72),Position=UDim2.new(0.5,-36,0,15),BackgroundColor3=T.Accent,BorderSizePixel=0},AbF)
Rnd(abIco,20); Grad(abIco,T.Accent,Color3.fromRGB(50,140,255),135)
local abIcoL=N("TextLabel",{Size=UDim2.new(1,0,1,0),BackgroundTransparency=1,Text="AI",TextColor3=T.White,TextScaled=true,Font=Enum.Font.GothamBold},abIco)
Pad(abIcoL,14,13,14,13)

N("TextLabel",{Size=UDim2.new(1,0,0,26),Position=UDim2.new(0,0,0,96),BackgroundTransparency=1,Text="AI HUB",TextColor3=T.Text,TextSize=22,Font=Enum.Font.GothamBold,TextXAlignment=Enum.TextXAlignment.Center},AbF)
N("TextLabel",{Size=UDim2.new(1,0,0,16),Position=UDim2.new(0,0,0,122),BackgroundTransparency=1,Text="v2.0 • Universal Executor Script",TextColor3=T.Accent,TextSize=11,Font=Enum.Font.GothamBold,TextXAlignment=Enum.TextXAlignment.Center},AbF)
N("TextLabel",{Size=UDim2.new(0.9,0,0,52),Position=UDim2.new(0.05,0,0,148),BackgroundTransparency=1,Text="Assistente de IA para Roblox com 6 modelos, chat bypass e interface moderna. Converse com IA e envie respostas no chat do jogo!",TextColor3=T.TextSub,TextSize=11,Font=Enum.Font.Gotham,TextXAlignment=Enum.TextXAlignment.Center,TextWrapped=true},AbF)

local feats={"✦  6 Modelos de IA (TokenHarbor, Pollinations, COArena)","✦  Chat Bypass integrado (ZWS invisível)","✦  Histórico de conversa com memória","✦  Personalidade customizável via System Prompt","✦  Interface moderna com animações suaves"}
for i,f in ipairs(feats) do
    N("TextLabel",{Size=UDim2.new(0.9,0,0,16),Position=UDim2.new(0.05,0,0,208+(i-1)*20),BackgroundTransparency=1,Text=f,TextColor3=T.TextSub,TextSize=10,Font=Enum.Font.Gotham,TextXAlignment=Enum.TextXAlignment.Center},AbF)
end

-- ══════════════════════════════════════════════
--           TROCA DE TABS
-- ══════════════════════════════════════════════
local function SwitchTab(id)
    if S.Tab == id then return end
    if PanelFrames[S.Tab] then PanelFrames[S.Tab].Visible=false end
    if PanelFrames[id]    then PanelFrames[id].Visible=true  end

    local ob,ot,oi = NavBtns[S.Tab],NavTexts[S.Tab],NavIcons[S.Tab]
    if ob then TW(ob,{BackgroundTransparency=1},0.2) end
    if ot then ot.TextColor3=T.TextSub end
    if oi then oi.TextColor3=T.TextSub end

    local nb,nt,ni = NavBtns[id],NavTexts[id],NavIcons[id]
    if nb then TW(nb,{BackgroundColor3=T.Accent,BackgroundTransparency=0.3},0.2) end
    if nt then nt.TextColor3=T.Text end
    if ni then ni.TextColor3=T.Text end

    S.Tab=id
end

for _, tab in ipairs(TabDefs) do
    if NavBtns[tab.id] then
        NavBtns[tab.id].Activated:Connect(function() SwitchTab(tab.id) end)
    end
end

-- ══════════════════════════════════════════════
--           LÓGICA DO CHAT
-- ══════════════════════════════════════════════
SysMsg("🤖 Bem-vindo ao AI Hub! Faça uma pergunta ou peça para eu dizer algo no chat.")

local function ProcessMsg(prompt)
    if S.Loading or prompt=="" then return end
    S.Loading=true
    MsgIn.Text=""
    MsgIn.PlaceholderText="Aguardando resposta da IA..."
    TW(BSend,{BackgroundColor3=T.AccentDark},0.2)
    MStatL.Text="Pensando..."; MStatL.TextColor3=T.Warn
    TW(MDot,{BackgroundColor3=T.Warn},0.3)

    ChatMsg(prompt, true)
    local loadF, stopLoad = LoadingMsg()

    AskAI(prompt, function(ok, res)
        stopLoad(); loadF:Destroy()
        S.Loading=false
        MsgIn.PlaceholderText="Pergunte algo ou peça para eu dizer no chat..."
        TW(BSend,{BackgroundColor3=T.Accent},0.2)
        MStatL.Text="Pronto"; MStatL.TextColor3=T.Success
        TW(MDot,{BackgroundColor3=T.Success},0.3)

        if ok then
            ChatMsg(res, false)
            if S.AutoSend then SendChat(res) end
        else
            ChatMsg("❌ Erro: "..tostring(res), false)
        end
    end)
end

BSend.Activated:Connect(function() ProcessMsg(MsgIn.Text) end)
MsgIn.FocusLost:Connect(function(enter) if enter then ProcessMsg(MsgIn.Text) end end)

BSendChat.Activated:Connect(function()
    if S.LastAI~="" then
        SendChat(S.LastAI)
        TW(BSendChat,{BackgroundColor3=T.Success},0.2)
        task.delay(0.7,function() TW(BSendChat,{BackgroundColor3=T.Card},0.3) end)
    end
end)

BClear.Activated:Connect(function()
    S.History={}; S.LastAI=""; msgN=0
    for _, c in ipairs(ChatScr:GetChildren()) do
        if not c:IsA("UIListLayout") and not c:IsA("UIPadding") then c:Destroy() end
    end
    SysMsg("🔄 Chat limpo. Pronto para nova conversa!")
end)

BCopy.Activated:Connect(function()
    if S.LastAI~="" then
        local ok=pcall(function()
            if setclipboard  then setclipboard(S.LastAI)
            elseif copystring then copystring(S.LastAI)
            elseif Clipboard  then Clipboard.set(S.LastAI) end
        end)
        TW(BCopy,{BackgroundColor3=ok and T.Success or T.Error},0.2)
        task.delay(0.7,function() TW(BCopy,{BackgroundColor3=T.Card},0.3) end)
    end
end)

ByTog.Activated:Connect(function()
    S.Bypass=not S.Bypass
    TW(ByTog,{BackgroundColor3=S.Bypass and T.Accent or T.TextMut},0.2)
    TW(ByKnob,{Position=S.Bypass and UDim2.new(1,-17,0.5,-7) or UDim2.new(0,3,0.5,-7)},0.2)
end)

-- ══════════════════════════════════════════════
--              ARRASTAR JANELA
-- ══════════════════════════════════════════════
local dragging, dragInput, dragStart, startPos

TB.InputBegan:Connect(function(inp)
    if inp.UserInputType==Enum.UserInputType.MouseButton1 then
        dragging=true; dragStart=inp.Position; startPos=Main.Position
        inp.Changed:Connect(function()
            if inp.UserInputState==Enum.UserInputState.End then dragging=false end
        end)
    end
end)
TB.InputChanged:Connect(function(inp)
    if inp.UserInputType==Enum.UserInputType.MouseMovement then dragInput=inp end
end)
UIS.InputChanged:Connect(function(inp)
    if inp==dragInput and dragging then
        local d = inp.Position - dragStart
        Main.Position = UDim2.new(
            startPos.X.Scale, startPos.X.Offset+d.X,
            startPos.Y.Scale, startPos.Y.Offset+d.Y
        )
    end
end)

-- ══════════════════════════════════════════════
--           CONTROLES DE JANELA
-- ══════════════════════════════════════════════
BClose.Activated:Connect(function()
    TW(Main,{Size=UDim2.new(0,0,0,0),Position=UDim2.new(0.5,0,0.5,0)},0.3,Enum.EasingStyle.Back,Enum.EasingDirection.In)
    task.delay(0.35,function() GUI:Destroy() end)
end)

BMin.Activated:Connect(function()
    S.Minimized=not S.Minimized
    if S.Minimized then
        Content.Visible=false
        TW(Main,{Size=UDim2.new(0,W,0,TH)},0.3,Enum.EasingStyle.Back)
    else
        TW(Main,{Size=UDim2.new(0,W,0,H)},0.3,Enum.EasingStyle.Back)
        task.delay(0.2,function() Content.Visible=true end)
    end
end)

-- ══════════════════════════════════════════════
--           ANIMAÇÃO DE ENTRADA
-- ══════════════════════════════════════════════
Main.Size = UDim2.new(0, W*0.6, 0, H*0.6)
Main.Position = UDim2.new(0.5, 0, 0.5, 0)
Main.BackgroundTransparency = 1
TW(Main,{
    Size=UDim2.new(0,W,0,H),
    Position=UDim2.new(0.5,-W/2,0.5,-H/2),
    BackgroundTransparency=0,
}, 0.5, Enum.EasingStyle.Back)

print("✦ AI Hub v2.0 carregado com sucesso! Bom jogo!")
