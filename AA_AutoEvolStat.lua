-- ============================================================================
-- AA_AutoEvolStat.lua (v1.2.3) — Anime Adventures Auto Farm 7500 Takedowns
-- & Auto Roll Stat Cube + Evolve + Auto Roll Summer2026 (< 1M Pearls)
-- + Discord Webhook (SS / SSS Ping + Roll Proof + Dedup) + Re-Equip (Slots 4, 5, 6)
-- + Compact Nousigi-Style Companion UI (chi bam vao logo tron moi bat/tat UI)
--
-- Chuc nang:
--   1. Whitelist theo ten tai khoan (khong nam trong list -> thoat ngay, 0 RAM, 0 UI).
--   2. Chi chay xu ly o Sanh (Lobby PlaceId 8304191830), UI giong AA_DailyCompanion.
--   3. Tu dong bat "Disable Auto Joiners" cua Nousigi (dong bo UI checkbox + RAM + crash-safe)
--      truoc khi lam, xong tu tat lai tra quyen cho Nousigi.
--   4. Kiem tra 3 loai unit: Fishi (ishmael), Water Goddess (aqua), Armored Crusader (darkness):
--      - Neu du >= 7,500 takedowns:
--        + Kiem tra Stat Cube (reroll_stat_all >= 1). Het Cube -> BO QUA, KHONG evol!
--        + Chua co do evol -> tu mua o Summer Market (5,000 Pearls/mon):
--            Fishi -> Captain's Hat (ishmael_hat)
--            Water Goddess -> Lotus Scepter (aqua_staff)
--            Armored Crusader -> Crusader Sword (darkness_sword)
--        + Xac nhan server san sang evol (get_evolve_ready_units) -> Roll All 1 lan
--          (reroll_base_stats_all) -> Evol (evolve_unit) -> gui Discord Webhook
--          (ping <@UserId> kem allowed_mentions neu co it nhat 1 dong tu SS tro len: SS / SSS).
--   5. Neu thieu bat ky loai nao trong 3 loai chua evol (1B) va Pearls >= 1,000,000:
--      - Tu dong roll banner Summer2026 (10x = 1,500 Pearls) lien tuc cho toi khi Pearls
--        tut xuong duoi 1,000,000 (2A) hoac tui unit day (dung an toan, giu nguyen setting
--        Auto-Sell co san cua acc - 3B).
--   6. Auto Equip lai dung 3 slot cuoi (Slot 4, 5, 6 — giu nguyen Slot 1, 2, 3),
--      moi loai toi da 1 con chua evol; khong du 3 loai thi co loai nao gan loai do.
--   7. Nut "Test Webhook Ping" ngay tren UI de kiem tra ping Discord truc tiep.
--
-- Cach dung (truyen Webhook qua getgenv() de khong lo link tren GitHub public):
--   getgenv().AA_EVOL_WEBHOOK      = "https://discord.com/api/webhooks/..."
--   getgenv().AA_EVOL_PING_USER_ID = "452715592558968842"
--   getgenv().AA_EVOL_MIN_PEARLS   = 1000000 -- tuy chon (mac dinh 1,000,000 Pearls)
--   loadstring(game:HttpGet("https://raw.githubusercontent.com/hayuzz/aa-daily/main/AA_AutoEvolStat.lua"))()
-- ============================================================================

local LOBBY_PLACE_ID = 8304191830

-- ===== CAU HINH CO THE SUA TRUC TIEP TREN GITHUB HOAC GHI DE QUA getgenv() =====
local DEFAULT_WHITELIST = {
    "fsiffyrbb9473",
    "hau1promax",
    "hau1promax22",
    "h4yuz1",
    "ILoveKafka209",
    "MasterIceBreakerr",
    "Kietcaolanh",
}

local DEFAULT_WEBHOOK_URL    = "" -- Truyen qua getgenv().AA_EVOL_WEBHOOK (chi can 1 lan, script tu nho cuc bo theo acc)
local DEFAULT_PING_USER_ID   = "452715592558968842"
local DEFAULT_PING_MIN_GRADE = "SS" -- Chi ping Discord khi co it nhat 1 dong tu SS tro len (SS / SSS)
local MIN_TAKEDOWNS        = 7500
local SUMMER_BANNER_ID     = "Summer2026"
local SUMMER_COST_ONE      = 150
local SUMMER_COST_TEN      = 1500
local DEFAULT_MIN_PEARLS   = 1000000 -- Roll Summer2026 xuong duoi muc nay (< 1M Pearls)
local DEFAULT_ROLL_DELAY   = 0.65    -- Giay nghi giua moi luot summon 10x
local SKIP_LOCKED_UNITS    = true    -- Khong dung vao unit da khoa PIN / auto-lock Unique
local DRY_RUN              = false   -- Dat true (hoac getgenv().AA_EVOL_DRY_RUN = true) de test khong ton tai nguyen

local TARGETS = {
    {
        slot        = "4",
        unitId      = "ishmael",
        evolvedId   = "ishmael_evolved",
        name        = "Fishi",
        evolvedName = "Fishi (Obsession)",
        itemId      = "ishmael_hat",
        itemName    = "Captain's Hat",
        itemCost    = 5000,
    },
    {
        slot        = "5",
        unitId      = "aqua",
        evolvedId   = "aqua_evolved",
        name        = "Water Goddess",
        evolvedName = "Water Goddess (Holy)",
        itemId      = "aqua_staff",
        itemName    = "Lotus Scepter",
        itemCost    = 5000,
    },
    {
        slot        = "6",
        unitId      = "darkness",
        evolvedId   = "darkness_evolved",
        name        = "Armored Crusader",
        evolvedName = "Armored Crusader (Noble)",
        itemId      = "darkness_sword",
        itemName    = "Crusader Sword",
        itemCost    = 5000,
    },
}

local STAT_CUBE_ITEM_ID = "reroll_stat_all"

local GRADE_ORDER = {
    ["SSS"] = 14, ["SS"] = 13, ["S+"] = 12, ["S"] = 11, ["S-"] = 10,
    ["A+"]  = 9,  ["A"]  = 8,  ["A-"] = 7,
    ["B+"]  = 6,  ["B"]  = 5,  ["B-"] = 4,
    ["C+"]  = 3,  ["C"]  = 2,  ["C-"] = 1,
}

local UNIT_STAT_BOUNDS = {
    potency_stat = { min = 0.90, max = 1.20 },
    speed_stat   = { min = 0.95, max = 1.10 },
    range_stat   = { min = 0.95, max = 1.10 },
}

local function getEnvTable()
    if type(getgenv) == "function" then
        local ok, g = pcall(getgenv)
        if ok and type(g) == "table" then return g end
    end
    return _G
end

-- ===== GENERATION GUARD (DUNG CHUNG getgenv + _G DE CHONG CHAY TRUNG 2 BAN) =====
local _ROOT_ENV = getEnvTable()
local _NEXT_GEN = math.max(tonumber(_ROOT_ENV.__AA_AUTOEVOL_GEN) or 0, tonumber(_G.__AA_AUTOEVOL_GEN) or 0) + 1
_ROOT_ENV.__AA_AUTOEVOL_GEN = _NEXT_GEN
_G.__AA_AUTOEVOL_GEN = _NEXT_GEN
local MY_GEN = _NEXT_GEN

local function isAlive()
    return _ROOT_ENV.__AA_AUTOEVOL_GEN == MY_GEN and _G.__AA_AUTOEVOL_GEN == MY_GEN
end

_ROOT_ENV.__AA_EVOL_INFLIGHT = _ROOT_ENV.__AA_EVOL_INFLIGHT or {}
_ROOT_ENV.__AA_EVOL_SENT_UUIDS = _ROOT_ENV.__AA_EVOL_SENT_UUIDS or {}

local function isWhitelisted(playerName)
    local env = getEnvTable()
    local src = (type(env.AA_EVOL_WHITELIST) == "table") and env.AA_EVOL_WHITELIST or DEFAULT_WHITELIST
    local targetLow = string.lower(tostring(playerName or ""))
    if targetLow == "" then return false end
    for k, v in pairs(src) do
        if type(k) == "number" and type(v) == "string" then
            if string.lower(v) == targetLow then return true end
        elseif type(k) == "string" and v == true then
            if string.lower(k) == targetLow then return true end
        end
    end
    return false
end

local function sanitizeDiscordId(raw)
    if raw == nil then return "" end
    if type(raw) == "number" then
        -- Snowflake 18 chu so vuot do chinh xac float64 -> tranh gui nham ID lech so cuoi!
        local sNum = tostring(raw)
        if sNum:find("[eE]") or #sNum > 15 then
            warn("[AA-AutoEvol] AA_EVOL_PING_USER_ID phai de trong dau ngoac kep (string), VD: \"452715592558968842\"! Dang dung ID mac dinh.")
            return ""
        end
        return sNum:gsub("[^%d]", "")
    end
    local digits = tostring(raw):gsub("[^%d]", "")
    if #digits >= 15 and #digits <= 22 then
        return digits
    end
    return ""
end

local function trimStr(s)
    return tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", "")
end

local function fmtPearlsShort(n)
    local v = tonumber(n) or 0
    if v >= 1000000 then
        return string.format("%.2fM", v / 1000000)
    elseif v >= 1000 then
        return string.format("%.1fk", v / 1000)
    end
    return tostring(math.floor(v))
end

local function isDryRun()
    local env = getEnvTable()
    if env.AA_EVOL_DRY_RUN ~= nil then return env.AA_EVOL_DRY_RUN == true end
    return DRY_RUN == true
end

local function round1(n)
    return math.floor((tonumber(n) or 0) * 10 + 0.5) / 10
end

local function fmtPct(p)
    local n = tonumber(p) or 0
    return string.format("%s%.1f%%", n >= 0 and "+" or "", n)
end

-- ===== MAIN BOOT =====
task.spawn(function()
    if not game:IsLoaded() then
        pcall(function() game.Loaded:Wait() end)
    end
    if not isAlive() then return end

    local Players           = game:GetService("Players")
    local ReplicatedStorage = game:GetService("ReplicatedStorage")
    local HttpService       = game:GetService("HttpService")
    local CoreGui           = game:GetService("CoreGui")
    local UIS               = game:GetService("UserInputService")
    local GuiService        = game:GetService("GuiService")

    local lp = Players.LocalPlayer
    local waitLp = 0
    while not lp and waitLp < 20 do
        task.wait(0.25)
        waitLp += 0.25
        lp = Players.LocalPlayer
    end
    if not lp or not isAlive() then return end

    local userName = lp.Name
    if not isWhitelisted(userName) then
        return
    end

    -- Don dep GUI cu neu re-execute
    local envTbl = getEnvTable()
    if envTbl.AA_AutoEvol_Gui then
        pcall(function() envTbl.AA_AutoEvol_Gui:Destroy() end)
        envTbl.AA_AutoEvol_Gui = nil
    end

    local httpReq = request or http_request or (syn and syn.request) or (fluxus and fluxus.request) or (http and http.request)
    local CONFIG_FILE = "AA_AutoEvol_" .. userName:gsub("[^%w_%-]", "_") .. ".json"

    -- ===== PER-ACCOUNT PERSISTENT CONFIG + CRASH-SAFE STATE =====
    local Config = {
        Enabled             = true,
        PauseNousigiJoiners = true,
        AutoBuyItem         = true,
        AutoRollBeforeEvol  = true,
        AutoRollSummer      = true,
        AutoEquipSlots      = true,
        SendWebhook         = true,
        NousigiPausedByUs   = false,
        MinPearlsToKeep     = DEFAULT_MIN_PEARLS,
        WebhookUrl          = "",
        PingUserId          = "",
    }

    pcall(function()
        if type(isfile) == "function" and type(readfile) == "function" and isfile(CONFIG_FILE) then
            local raw = readfile(CONFIG_FILE)
            if type(raw) == "string" and #raw > 1 then
                local saved = HttpService:JSONDecode(raw)
                if type(saved) == "table" then
                    for k, v in pairs(saved) do
                        if Config[k] ~= nil and type(v) == type(Config[k]) then
                            Config[k] = v
                        end
                    end
                end
            end
        end
    end)

    local function SaveConfig()
        if type(writefile) ~= "function" then return end
        local okE, raw = pcall(function() return HttpService:JSONEncode(Config) end)
        if okE and type(raw) == "string" then
            pcall(writefile, CONFIG_FILE, raw)
        end
    end

    -- Dong bo Webhook & Ping User ID tu getgenv() vao Config cuc bo (nho luon cho lan sau)
    do
        local envNow = getEnvTable()
        local changed = false
        local envWh = trimStr(envNow.AA_EVOL_WEBHOOK)
        if envWh ~= "" and envWh ~= Config.WebhookUrl then
            Config.WebhookUrl = envWh
            changed = true
        end
        local envPid = sanitizeDiscordId(envNow.AA_EVOL_PING_USER_ID)
        if envPid ~= "" and envPid ~= Config.PingUserId then
            Config.PingUserId = envPid
            changed = true
        end
        if changed then SaveConfig() end
    end

    local function getWebhookUrl()
        local env = getEnvTable()
        local u = trimStr(env.AA_EVOL_WEBHOOK)
        if u ~= "" then return u end
        u = trimStr(Config.WebhookUrl)
        if u ~= "" then return u end
        return trimStr(DEFAULT_WEBHOOK_URL)
    end

    local function getPingUserId()
        local env = getEnvTable()
        local id = sanitizeDiscordId(env.AA_EVOL_PING_USER_ID)
        if id ~= "" then return id end
        id = sanitizeDiscordId(Config.PingUserId)
        if id ~= "" then return id end
        return sanitizeDiscordId(DEFAULT_PING_USER_ID)
    end

    local function getPingMinGrade()
        local env = getEnvTable()
        local raw = trimStr(env.AA_EVOL_PING_MIN_GRADE):upper():gsub("%s+", "")
        if raw ~= "" and GRADE_ORDER[raw] then
            return raw, GRADE_ORDER[raw]
        end
        return DEFAULT_PING_MIN_GRADE, GRADE_ORDER[DEFAULT_PING_MIN_GRADE] or 13
    end

    local function getMinPearlsToKeep()
        local env = getEnvTable()
        local ev = tonumber(env.AA_EVOL_MIN_PEARLS)
        if ev and ev >= 0 then return math.floor(ev) end
        local cv = tonumber(Config.MinPearlsToKeep)
        if cv and cv >= 0 then return math.floor(cv) end
        return DEFAULT_MIN_PEARLS
    end

    local function getRollDelaySec()
        local env = getEnvTable()
        local d = tonumber(env.AA_EVOL_ROLL_DELAY) or DEFAULT_ROLL_DELAY
        return math.clamp(d, 0.35, 5.0)
    end

    local function IsLobby()
        local ok, val = pcall(function()
            return workspace._MAP_CONFIG.IsLobby.Value
        end)
        if ok and type(val) == "boolean" then
            return val == true
        end
        return game.PlaceId == LOBBY_PLACE_ID
    end

    -- ===== COMPACT NOUSIGI-STYLE COMPANION UI (GIONG AA_DailyCompanion) =====
    local Theme = {
        Bg      = Color3.fromRGB(23, 24, 28),
        Top     = Color3.fromRGB(28, 29, 34),
        Card    = Color3.fromRGB(33, 35, 41),
        Border  = Color3.fromRGB(48, 51, 60),
        Accent  = Color3.fromRGB(115, 168, 248),
        Gold    = Color3.fromRGB(238, 182, 92),
        Green   = Color3.fromRGB(70, 200, 125),
        Red     = Color3.fromRGB(235, 95, 95),
        Off     = Color3.fromRGB(16, 17, 20),
        Text    = Color3.fromRGB(240, 242, 246),
        Muted   = Color3.fromRGB(150, 155, 170),
    }

    local function corner(p, r)
        local c = Instance.new("UICorner")
        c.CornerRadius = UDim.new(0, r or 6)
        c.Parent = p
    end

    local function stroke(p, col)
        local s = Instance.new("UIStroke")
        s.Color = col or Theme.Border
        s.Thickness = 1
        s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
        s.Parent = p
    end

    local Gui = Instance.new("ScreenGui")
    Gui.Name = "AA_AutoEvolStat"
    Gui.ResetOnSpawn = false
    Gui.IgnoreGuiInset = true
    Gui.DisplayOrder = 96
    Gui.Parent = (type(gethui) == "function" and gethui()) or CoreGui
    if type(getgenv) == "function" then
        pcall(function() getgenv().AA_AutoEvol_Gui = Gui end)
    end

    local uiConns = {}
    local function trackConn(c)
        if c then table.insert(uiConns, c) end
        return c
    end

    local Main = Instance.new("Frame")
    Main.Size = UDim2.fromOffset(290, 412)
    Main.Position = UDim2.new(0, 318, 0, 90)
    Main.BackgroundColor3 = Theme.Bg
    Main.BorderSizePixel = 0
    Main.ClipsDescendants = true
    Main.Visible = IsLobby() -- O Sanh mo san, vao tran tu thu gon thanh logo tron
    Main.Parent = Gui
    corner(Main, 9)
    stroke(Main, Theme.Border)

    local Top = Instance.new("Frame")
    Top.Size = UDim2.new(1, 0, 0, 34)
    Top.BackgroundColor3 = Theme.Top
    Top.BorderSizePixel = 0
    Top.Parent = Main

    local Title = Instance.new("TextLabel")
    Title.Size = UDim2.new(1, -60, 1, 0)
    Title.Position = UDim2.new(0, 12, 0, 0)
    Title.BackgroundTransparency = 1
    Title.RichText = true
    Title.Font = Enum.Font.GothamBold
    Title.TextSize = 13
    Title.TextXAlignment = Enum.TextXAlignment.Left
    Title.Text = string.format(
        '<font color="rgb(115,168,248)">Auto Evol</font> <font color="rgb(238,182,92)">[%s]</font>',
        tostring(userName)
    )
    Title.Parent = Top

    local MinBtn = Instance.new("TextButton")
    MinBtn.Size = UDim2.fromOffset(24, 24)
    MinBtn.Position = UDim2.new(1, -30, 0.5, -12)
    MinBtn.BackgroundColor3 = Theme.Card
    MinBtn.Font = Enum.Font.GothamBold
    MinBtn.TextSize = 15
    MinBtn.TextColor3 = Theme.Text
    MinBtn.Text = "-"
    MinBtn.AutoButtonColor = false
    MinBtn.Parent = Top
    corner(MinBtn, 5)

    -- Drag khung chinh (dung UIS.InputEnded, KHONG dung inp.Changed de tranh leak singleton MouseButton1!)
    do
        local dragging, dragType, startInput, startPos = false, nil, nil, nil
        Top.InputBegan:Connect(function(inp)
            if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
                dragging = true
                dragType = inp.UserInputType
                startInput = inp.Position
                startPos = Main.Position
            end
        end)
        trackConn(UIS.InputChanged:Connect(function(inp)
            if dragging and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
                local d = inp.Position - startInput
                Main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
            end
        end))
        trackConn(UIS.InputEnded:Connect(function(inp)
            if dragging and inp.UserInputType == dragType then
                dragging = false
                dragType = nil
            end
        end))
    end

    local Body = Instance.new("Frame")
    Body.Size = UDim2.new(1, 0, 1, -34)
    Body.Position = UDim2.new(0, 0, 0, 34)
    Body.BackgroundTransparency = 1
    Body.Parent = Main

    local pad = Instance.new("UIPadding")
    pad.PaddingLeft = UDim.new(0, 10)
    pad.PaddingRight = UDim.new(0, 10)
    pad.PaddingTop = UDim.new(0, 8)
    pad.PaddingBottom = UDim.new(0, 8)
    pad.Parent = Body

    local lay = Instance.new("UIListLayout")
    lay.Padding = UDim.new(0, 6)
    lay.SortOrder = Enum.SortOrder.LayoutOrder
    lay.Parent = Body

    -- Nut logo tron luon hien o goc duoi trai (nam tren logo DQ cua Daily): CHI bam dung trong hinh tron logo moi bat/tat UI!
    local BubbleBtn = Instance.new("TextButton")
    BubbleBtn.Name = "EvolLogoToggle"
    BubbleBtn.Size = UDim2.fromOffset(44, 44)
    BubbleBtn.Position = UDim2.new(0, 14, 1, -164)
    BubbleBtn.BackgroundColor3 = Theme.Top
    BubbleBtn.Font = Enum.Font.GothamBold
    BubbleBtn.TextSize = 13
    BubbleBtn.TextColor3 = Theme.Gold
    BubbleBtn.Text = "EV"
    BubbleBtn.AutoButtonColor = false
    BubbleBtn.Visible = true
    BubbleBtn.Parent = Gui
    corner(BubbleBtn, 22)

    local BubbleStroke = Instance.new("UIStroke")
    BubbleStroke.Color = Theme.Gold
    BubbleStroke.Thickness = 1.5
    BubbleStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    BubbleStroke.Parent = BubbleBtn

    local BubbleDot = Instance.new("Frame")
    BubbleDot.Size = UDim2.fromOffset(10, 10)
    BubbleDot.Position = UDim2.new(1, -10, 0, 2)
    BubbleDot.BackgroundColor3 = Theme.Green
    BubbleDot.BorderSizePixel = 0
    BubbleDot.Parent = BubbleBtn
    corner(BubbleDot, 5)
    stroke(BubbleDot, Theme.Bg)

    local minimized = not Main.Visible
    local function SetMinimized(state)
        minimized = state == true
        Main.Visible = not minimized
        BubbleBtn.Visible = true
    end

    MinBtn.MouseButton1Click:Connect(function()
        SetMinimized(true)
    end)

    -- Keo tha logo tron + CHI click dung trong hinh tron logo moi bat/tat UI (khong bao gio kich hoat khi click ngoai!)
    do
        local dragging, moved, dragType, startInput, startPos = false, false, nil, nil, nil
        local function isInsideLogoCircle(pos)
            local ap = BubbleBtn.AbsolutePosition
            local as = BubbleBtn.AbsoluteSize
            local r = math.min(as.X, as.Y) * 0.5
            local cx = ap.X + as.X * 0.5
            local cy = ap.Y + as.Y * 0.5
            local dx = pos.X - cx
            local dy = pos.Y - cy
            return (dx * dx + dy * dy) <= ((r + 1) * (r + 1))
        end

        BubbleBtn.InputBegan:Connect(function(inp)
            if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
                if not isInsideLogoCircle(inp.Position) then return end
                dragging = true
                moved = false
                dragType = inp.UserInputType
                startInput = inp.Position
                startPos = BubbleBtn.Position
            end
        end)
        trackConn(UIS.InputChanged:Connect(function(inp)
            if dragging and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
                local d = inp.Position - startInput
                if d.Magnitude > 5 then moved = true end
                BubbleBtn.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
            end
        end))
        trackConn(UIS.InputEnded:Connect(function(inp)
            if dragging and inp.UserInputType == dragType then
                dragging = false
                dragType = nil
                if not moved and isInsideLogoCircle(inp.Position) then
                    SetMinimized(not minimized)
                end
            end
        end))
    end

    local StatusBox = Instance.new("TextLabel")
    StatusBox.Size = UDim2.new(1, 0, 0, 48)
    StatusBox.BackgroundColor3 = Theme.Card
    StatusBox.Font = Enum.Font.Gotham
    StatusBox.TextSize = 11
    StatusBox.TextColor3 = Theme.Accent
    StatusBox.TextXAlignment = Enum.TextXAlignment.Left
    StatusBox.TextYAlignment = Enum.TextYAlignment.Top
    StatusBox.TextWrapped = true
    StatusBox.Text = "Dang khoi dong..."
    StatusBox.LayoutOrder = 1
    StatusBox.Parent = Body
    corner(StatusBox, 6)
    stroke(StatusBox, Theme.Border)
    local sp = Instance.new("UIPadding")
    sp.PaddingLeft = UDim.new(0, 8)
    sp.PaddingRight = UDim.new(0, 8)
    sp.PaddingTop = UDim.new(0, 6)
    sp.Parent = StatusBox

    local function SetStatus(txt, col)
        local s = tostring(txt)
        pcall(function()
            StatusBox.Text = s
            StatusBox.TextColor3 = col or Theme.Accent
            BubbleDot.BackgroundColor3 = col or Theme.Accent
        end)
        print("[AA-AutoEvol] " .. s)
    end

    local function AddToggleRow(order, text, getFn, setFn)
        local row = Instance.new("Frame")
        row.Size = UDim2.new(1, 0, 0, 28)
        row.BackgroundColor3 = Theme.Card
        row.LayoutOrder = order
        row.Parent = Body
        corner(row, 6)
        stroke(row, Theme.Border)

        local lbl = Instance.new("TextLabel")
        lbl.Size = UDim2.new(1, -56, 1, 0)
        lbl.Position = UDim2.new(0, 10, 0, 0)
        lbl.BackgroundTransparency = 1
        lbl.Font = Enum.Font.GothamMedium
        lbl.TextSize = 12
        lbl.TextColor3 = Theme.Text
        lbl.TextXAlignment = Enum.TextXAlignment.Left
        lbl.Text = text
        lbl.Parent = row

        local sw = Instance.new("TextButton")
        sw.Size = UDim2.fromOffset(36, 18)
        sw.Position = UDim2.new(1, -44, 0.5, -9)
        sw.Text = ""
        sw.AutoButtonColor = false
        sw.Parent = row
        corner(sw, 9)

        local kn = Instance.new("Frame")
        kn.Size = UDim2.fromOffset(12, 12)
        kn.BackgroundColor3 = Color3.new(1, 1, 1)
        kn.BorderSizePixel = 0
        kn.Parent = sw
        corner(kn, 6)

        local function refresh()
            local on = getFn()
            sw.BackgroundColor3 = on and Theme.Accent or Theme.Off
            kn.Position = on and UDim2.fromOffset(21, 3) or UDim2.fromOffset(3, 3)
        end
        sw.MouseButton1Click:Connect(function()
            setFn(not getFn())
            refresh()
            SaveConfig()
        end)
        refresh()
    end

    AddToggleRow(2, "Bat Auto Evol Stat", function() return Config.Enabled end, function(v) Config.Enabled = v end)
    AddToggleRow(3, "Tam tat Auto Joiner Nousigi", function() return Config.PauseNousigiJoiners end, function(v) Config.PauseNousigiJoiners = v end)
    AddToggleRow(4, "Tu mua do Evol (5k Pearls)", function() return Config.AutoBuyItem end, function(v) Config.AutoBuyItem = v end)
    AddToggleRow(5, "Roll All 1 lan truoc khi Evol", function() return Config.AutoRollBeforeEvol end, function(v) Config.AutoRollBeforeEvol = v end)
    AddToggleRow(6, "Tu roll Summer (< 1M Pearls)", function() return Config.AutoRollSummer end, function(v) Config.AutoRollSummer = v end)
    AddToggleRow(7, "Auto Equip Slot 4-6 chua Evol", function() return Config.AutoEquipSlots end, function(v) Config.AutoEquipSlots = v end)
    AddToggleRow(8, "Gui Discord Webhook (SS/SSS ping)", function() return Config.SendWebhook end, function(v) Config.SendWebhook = v end)

    local RunBtn = Instance.new("TextButton")
    RunBtn.Size = UDim2.new(1, 0, 0, 28)
    RunBtn.BackgroundColor3 = Theme.Accent
    RunBtn.Font = Enum.Font.GothamBold
    RunBtn.TextSize = 12
    RunBtn.TextColor3 = Color3.new(1, 1, 1)
    RunBtn.Text = ">  Kiem tra & Chay ngay"
    RunBtn.AutoButtonColor = false
    RunBtn.LayoutOrder = 9
    RunBtn.Parent = Body
    corner(RunBtn, 6)

    local TestWhBtn = Instance.new("TextButton")
    TestWhBtn.Size = UDim2.new(1, 0, 0, 26)
    TestWhBtn.BackgroundColor3 = Theme.Card
    TestWhBtn.Font = Enum.Font.GothamBold
    TestWhBtn.TextSize = 11.5
    TestWhBtn.TextColor3 = Theme.Gold
    TestWhBtn.Text = "Test Webhook Ping"
    TestWhBtn.AutoButtonColor = false
    TestWhBtn.LayoutOrder = 10
    TestWhBtn.Parent = Body
    corner(TestWhBtn, 6)
    stroke(TestWhBtn, Theme.Gold)

    -- ===== NOUSIGI "Disable Auto Joiners" PAUSE / RESUME (DONG BO UI + RAM + CRASH-SAFE) =====
    local nousigiPauseHeld = false
    local nousigiPauseToken = 0
    local nousigiSettingsTbl = nil

    local function FindNousigiAutoJoinSetting()
        if type(nousigiSettingsTbl) == "table" and rawget(nousigiSettingsTbl, "Disable Auto Joiners") ~= nil then
            return nousigiSettingsTbl
        end
        if type(getgc) ~= "function" then return nil end

        for _, t in ipairs(getgc(true)) do
            if type(t) == "table" and type(rawget(t, "Settings")) == "table" and type(t.JoinersDisabled) == "function" then
                local ajs = t.Settings["Auto Join Setting"]
                if type(ajs) == "table" and rawget(ajs, "Disable Auto Joiners") ~= nil then
                    nousigiSettingsTbl = ajs
                    return ajs
                end
            end
        end
        for _, t in ipairs(getgc(true)) do
            if type(t) == "table" and rawget(t, "Disable Auto Joiners") ~= nil and rawget(t, "Joiner Priority") ~= nil then
                nousigiSettingsTbl = t
                return t
            end
        end
        return nil
    end

    local function FindNousigiDisableCheckbox()
        local ng = CoreGui:FindFirstChild("RobloxGui") and CoreGui.RobloxGui:FindFirstChild("Nousigi Hub GUI")
        if not ng and type(gethui) == "function" then
            local okH, hui = pcall(gethui)
            if okH and hui then ng = hui:FindFirstChild("Nousigi Hub GUI") end
        end
        if not ng then ng = CoreGui:FindFirstChild("Nousigi Hub GUI", true) end
        if not ng then return nil, nil end
        local cb = ng:FindFirstChild("input-checkbox-Disable Auto Joiners", true)
        if not cb then return nil, nil end
        local btn = cb:FindFirstChild("checkbox-btn", true)
        local boxChecked = cb:FindFirstChild("checkbox-box-checked", true)
        return btn, boxChecked
    end

    local function FireNousigiCheckboxBtn(btn)
        if not btn then return false end
        if type(firesignal) == "function" then
            for _, sigName in ipairs({ "MouseButton1Click", "MouseButton1Down", "Activated" }) do
                local okS, sig = pcall(function() return btn[sigName] end)
                if okS and sig then
                    local hasConn = true
                    if type(getconnections) == "function" then
                        local okC, cs = pcall(getconnections, sig)
                        hasConn = (okC and type(cs) == "table" and #cs > 0)
                    end
                    if hasConn then
                        pcall(firesignal, sig)
                        return true
                    end
                end
            end
        end
        if type(getconnections) == "function" then
            for _, sigName in ipairs({ "MouseButton1Click", "MouseButton1Down", "Activated" }) do
                local okS, sig = pcall(function() return btn[sigName] end)
                if okS and sig then
                    local okC, cs = pcall(getconnections, sig)
                    if okC and type(cs) == "table" and #cs > 0 then
                        for _, c in ipairs(cs) do pcall(function() c:Fire() end) end
                        return true
                    end
                end
            end
        end
        return false
    end

    local function GetNousigiDisableState()
        local tbl = FindNousigiAutoJoinSetting()
        if tbl then
            return tbl["Disable Auto Joiners"] == true, true
        end
        local _, boxChecked = FindNousigiDisableCheckbox()
        if boxChecked then
            return boxChecked.BackgroundTransparency < 0.5, true
        end
        return false, false
    end

    local function SetNousigiDisableState(targetBool)
        local cur, found = GetNousigiDisableState()
        if not found then return false end
        if cur == targetBool then return true end

        local btn = select(1, FindNousigiDisableCheckbox())
        if btn and FireNousigiCheckboxBtn(btn) then
            task.wait(0.2)
            local afterCur = select(1, GetNousigiDisableState())
            if afterCur == targetBool then
                return true
            end
        end

        local tbl = FindNousigiAutoJoinSetting()
        if tbl then
            tbl["Disable Auto Joiners"] = targetBool
            return true
        end
        return false
    end

    local function RestoreNousigiDiskFlag()
        if type(isfile) ~= "function" or type(readfile) ~= "function" or type(writefile) ~= "function" then return end
        local p = "Nousigi Hub/" .. userName .. "_AnimeAdventures.json"
        pcall(function()
            if isfile(p) then
                local raw = readfile(p)
                if type(raw) == "string" and raw:find('"Disable Auto Joiners"%s*:%s*true') then
                    local fixed = raw:gsub('("Disable Auto Joiners"%s*:%s*)true', '%1false', 1)
                    writefile(p, fixed)
                end
            end
        end)
    end

    local function ApplyNousigiPauseNow()
        if not nousigiPauseHeld or not Config.PauseNousigiJoiners then return false end
        local cur, found = GetNousigiDisableState()
        if not found then return false end
        if not cur then
            if not Config.NousigiPausedByUs then
                Config.NousigiPausedByUs = true
                SaveConfig()
            end
            return SetNousigiDisableState(true)
        end
        return true
    end

    local function AcquireNousigiPause()
        if not Config.PauseNousigiJoiners or not IsLobby() then return end
        nousigiPauseHeld = true
        nousigiPauseToken += 1
        local myTok = nousigiPauseToken
        ApplyNousigiPauseNow()

        task.spawn(function()
            while Gui.Parent and isAlive() and nousigiPauseHeld and nousigiPauseToken == myTok and IsLobby() do
                ApplyNousigiPauseNow()
                task.wait(0.25)
            end
        end)
    end

    local function ReleaseNousigiPause()
        nousigiPauseHeld = false
        nousigiPauseToken += 1
        if not Config.NousigiPausedByUs then return end
        local okDone = SetNousigiDisableState(false)
        if okDone then
            RestoreNousigiDiskFlag()
            Config.NousigiPausedByUs = false
            SaveConfig()
        else
            task.spawn(function()
                local dl = os.clock() + 12
                while os.clock() < dl and Config.NousigiPausedByUs and not nousigiPauseHeld do
                    if SetNousigiDisableState(false) then
                        RestoreNousigiDiskFlag()
                        Config.NousigiPausedByUs = false
                        SaveConfig()
                        return
                    end
                    task.wait(0.4)
                end
            end)
        end
    end

    Gui.Destroying:Connect(function()
        for _, c in ipairs(uiConns) do pcall(function() c:Disconnect() end) end
        pcall(ReleaseNousigiPause)
    end)

    pcall(function()
        lp.OnTeleport:Connect(function(state)
            if state == Enum.TeleportState.Started or state == Enum.TeleportState.InProgress then
                if Config.NousigiPausedByUs then
                    nousigiPauseHeld = false
                    nousigiPauseToken += 1
                    local tbl = FindNousigiAutoJoinSetting()
                    local btn = select(1, FindNousigiDisableCheckbox())
                    if btn and (not tbl or tbl["Disable Auto Joiners"] == true) then
                        FireNousigiCheckboxBtn(btn)
                    end
                    if tbl then tbl["Disable Auto Joiners"] = false end
                    RestoreNousigiDiskFlag()
                    Config.NousigiPausedByUs = false
                    SaveConfig()
                end
            end
        end)
    end)

    -- ===== HELPERS DOC DU LIEU + DISCORD WEBHOOK (CHAY DUOC O CA SANH LAN TRONG TRAN) =====
    local function findSessionAndCollection()
        local session, col = nil, nil
        if type(getgc) ~= "function" then return nil, nil end
        for _, t in ipairs(getgc(true)) do
            if type(t) == "table" then
                if not session and rawget(t, "inventory") and rawget(t, "profile_data") then
                    session = t
                    if type(t.collection) == "table" and type(t.collection.collection_profile_data) == "table" then
                        col = t.collection.collection_profile_data
                        break
                    end
                end
                if not col and rawget(t, "owned_units") and rawget(t, "equipped_units") then
                    col = t
                end
                if session and col then break end
            end
        end
        return session, col
    end

    local function getSummerPearls()
        local st = lp:FindFirstChild("_stats")
        local v = st and st:FindFirstChild("_resourceSummerPearls")
        return v and tonumber(v.Value) or 0
    end

    local function getItemCount(session, itemId)
        if session and session.inventory and type(session.inventory.get_number_of_owned_item) == "function" then
            local ok, n = pcall(function() return session.inventory:get_number_of_owned_item(itemId) end)
            if ok and tonumber(n) then return tonumber(n) end
        end
        if session and type(session.profile_data) == "table" and type(session.profile_data.item_inventory) == "table" then
            local entry = session.profile_data.item_inventory[itemId]
            if type(entry) == "number" then return entry end
            if type(entry) == "table" then return tonumber(entry.amount or entry.count or 0) or 0 end
        end
        return 0
    end

    local function postDiscordWebhook(payload)
        local url = getWebhookUrl()
        if url == "" then
            return false, "Chua cau hinh AA_EVOL_WEBHOOK!"
        end
        if not httpReq then
            return false, "Executor khong ho tro HTTP request!"
        end

        local postUrl = url
        if not postUrl:find("?", 1, true) then
            postUrl = postUrl .. "?wait=true"
        end

        local okEnc, body = pcall(function() return HttpService:JSONEncode(payload) end)
        if not okEnc or not body then
            return false, "Loi encode JSON webhook"
        end

        for attempt = 1, 2 do
            local okH, resp = pcall(function()
                return httpReq({
                    Url     = postUrl,
                    Method  = "POST",
                    Headers = { ["Content-Type"] = "application/json" },
                    Body    = body,
                })
            end)
            if not okH or type(resp) ~= "table" then
                return false, "Loi mang: " .. tostring(resp)
            end
            local sc = tonumber(resp.StatusCode) or 0
            if sc >= 200 and sc < 300 then
                local mentionOk = nil
                if type(resp.Body) == "string" and #resp.Body > 2 then
                    local okD, dec = pcall(function() return HttpService:JSONDecode(resp.Body) end)
                    if okD and type(dec) == "table" and type(dec.mentions) == "table" then
                        mentionOk = #dec.mentions
                    end
                end
                return true, string.format("HTTP %d%s", sc, mentionOk ~= nil and (" | mentions=" .. tostring(mentionOk)) or "")
            elseif sc == 429 and attempt == 1 then
                local waitSec = 1.5
                pcall(function()
                    local dec = HttpService:JSONDecode(resp.Body or "")
                    if type(dec) == "table" and tonumber(dec.retry_after) then
                        waitSec = math.clamp(tonumber(dec.retry_after) + 0.25, 0.5, 5)
                    end
                end)
                task.wait(waitSec)
            else
                return false, string.format("HTTP %d: %s", sc, tostring(resp.Body or ""):sub(1, 90))
            end
        end
        return false, "Gui Webhook that bai"
    end

    local testingWebhook = false
    local function sendTestWebhookPing()
        if testingWebhook or not isAlive() then return end
        testingWebhook = true
        TestWhBtn.Text = "... Dang gui Test Ping ..."
        TestWhBtn.TextColor3 = Theme.Muted

        local pingId = getPingUserId()
        local pearlsNow = getSummerPearls()
        local sNow = select(1, findSessionAndCollection())
        local cubesNow = sNow and getItemCount(sNow, STAT_CUBE_ITEM_ID) or 0
        local minKeep = getMinPearlsToKeep()

        if pingId == "" then
            SetStatus("Test Webhook loi: Chua co Discord User ID!", Theme.Red)
            TestWhBtn.Text = "Test Webhook Ping"
            TestWhBtn.TextColor3 = Theme.Gold
            testingWebhook = false
            return
        end

        local minPingGrade = select(1, getPingMinGrade())
        local payload = {
            username         = "AA Auto Evol Stat",
            content          = "<@" .. pingId .. "> [TEST PING] Kiem tra ping tu **" .. userName .. "** thanh cong!",
            allowed_mentions = { parse = { "users" } },
            embeds           = {{
                title = "🔔 Test Webhook Ping (" .. minPingGrade .. " / SSS)",
                color = 0xFACC15,
                fields = {
                    { name = "Tai khoan",     value = "**" .. userName .. "**", inline = true },
                    { name = "Ping User ID",  value = "`" .. pingId .. "`",     inline = true },
                    { name = "Stat Cubes",    value = tostring(cubesNow),       inline = true },
                    { name = "Summer Pearls", value = string.format("%s (%d)", fmtPearlsShort(pearlsNow), pearlsNow), inline = true },
                    { name = "Giu Pearls",    value = fmtPearlsShort(minKeep),  inline = true },
                    { name = "Auto Roll",     value = Config.AutoRollSummer and "Bat" or "Tat", inline = true },
                },
                footer = { text = "AA_AutoEvolStat v1.2.3 • Chi ping khi ra stat tu " .. minPingGrade .. " tro len (SS / SSS)" },
                timestamp = os.date("!%Y-%m-%dT%H:%M:%SZ"),
            }},
        }

        local okW, infoW = postDiscordWebhook(payload)
        if okW then
            SetStatus(string.format("Test Ping OK! (<@%s> | %s)", pingId, infoW), Theme.Green)
        else
            SetStatus("Test Ping LOI: " .. tostring(infoW), Theme.Red)
        end

        TestWhBtn.Text = "Test Webhook Ping"
        TestWhBtn.TextColor3 = Theme.Gold
        testingWebhook = false
    end

    TestWhBtn.MouseButton1Click:Connect(function()
        task.spawn(sendTestWebhookPing)
    end)

    -- Neu dang o trong tran (khong phai Sanh): khoi phuc Nousigi neu lan truoc crash, giu UI thu gon thanh logo (van bam Test Webhook Ping duoc!)
    if not IsLobby() then
        if Config.NousigiPausedByUs then
            ReleaseNousigiPause()
        end
        RunBtn.MouseButton1Click:Connect(function()
            SetStatus("Chi chay duoc o Sanh (Lobby)!", Theme.Gold)
        end)
        SetStatus("Dang o trong tran -> cho ve Sanh de kiem tra.", Theme.Muted)
        return
    end

    -- ===== HELPERS GOI REMOTE & TINH STAT RANK O SANH =====
    local endpoints = ReplicatedStorage:WaitForChild("endpoints", 25)
    local c2s = endpoints and endpoints:WaitForChild("client_to_server", 15)
    local s2c = endpoints and endpoints:FindFirstChild("server_to_client")
    if not c2s then
        SetStatus("Khong tim thay endpoints.client_to_server!", Theme.Red)
        return
    end

    local traitCore = nil
    pcall(function()
        local Loader = require(ReplicatedStorage:WaitForChild("src", 15):WaitForChild("Loader", 10))
        traitCore = Loader.load_core_service(script, "TraitServiceCore")
    end)

    local function invokeRemote(name, ...)
        local r = c2s:FindFirstChild(name)
        if not r then return false, "missing_remote:" .. tostring(name) end
        local ok, r1, r2 = pcall(r.InvokeServer, r, ...)
        if not ok then return false, tostring(r1) end
        if r1 == false then return false, r2 or "server_rejected" end
        if type(r1) == "table" and (r1.ok == false or r1.success == false or r1.error ~= nil) then
            return false, r1.error or "server_rejected"
        end
        return true, r1, r2
    end

    local function calcUnitStatRank(unitId, statKey, rawVal)
        if type(rawVal) ~= "number" or rawVal ~= rawVal then return "?", 0 end
        local pct = round1((rawVal - 1) * 100)
        if traitCore and type(traitCore.calculate_stat_rank) == "function" and unitId then
            local okR, r = pcall(traitCore.calculate_stat_rank, unitId, nil, statKey, rawVal)
            if okR and type(r) == "string" then
                local normR = r:upper():gsub("%s+", "")
                if GRADE_ORDER[normR] then
                    return normR, pct
                end
            end
        end
        local b = UNIT_STAT_BOUNDS[statKey]
        if not b then return "?", pct end
        local norm = (rawVal - b.min) / (b.max - b.min)
        local rk
        if norm >= 1 then rk = "SSS"
        elseif norm >= 0.975 then rk = "SS"
        elseif norm >= 0.95 then rk = "S+"
        elseif norm >= 0.925 then rk = "S"
        elseif norm >= 0.9 then rk = "S-"
        elseif norm >= (37 / 45) then rk = "A+"
        elseif norm >= (67 / 90) then rk = "A"
        elseif norm >= (2 / 3) then rk = "A-"
        elseif norm >= (5 / 9) then rk = "B+"
        elseif norm >= (4 / 9) then rk = "B"
        elseif norm >= (1 / 3) then rk = "B-"
        elseif norm >= (2 / 9) then rk = "C+"
        elseif norm >= (1 / 9) then rk = "C"
        else rk = "C-" end
        return rk, pct
    end

    local function formatStatsInline(unitId, ts)
        if type(ts) ~= "table" then return "?/?/?" end
        local gD = select(1, calcUnitStatRank(unitId, "potency_stat", ts.potency_stat))
        local gS = select(1, calcUnitStatRank(unitId, "speed_stat",   ts.speed_stat))
        local gR = select(1, calcUnitStatRank(unitId, "range_stat",   ts.range_stat))
        return string.format("%s/%s/%s", gD, gS, gR)
    end

    local function sendEvolWebhook(targetInfo, unitObj, cubesLeft, pearlsLeft, fallbackTd, rollInfoText)
        if not Config.SendWebhook then return true, "disabled", "?", false end

        local ts = type(unitObj.trait_stats) == "table" and unitObj.trait_stats or {}
        local uid = tostring(unitObj.unit_id or targetInfo.evolvedId)
        local gD, pD = calcUnitStatRank(uid, "potency_stat", ts.potency_stat)
        local gS, pS = calcUnitStatRank(uid, "speed_stat",   ts.speed_stat)
        local gR, pR = calcUnitStatRank(uid, "range_stat",   ts.range_stat)

        local bestOrd = math.max(GRADE_ORDER[gD] or 0, GRADE_ORDER[gS] or 0, GRADE_ORDER[gR] or 0)
        local minPingGrade, minPingOrd = getPingMinGrade() -- Mac dinh SS (13): chi ping SS (13) & SSS (14)
        local isHigh = bestOrd >= minPingOrd

        local color = 0x64748B
        local titleTag = ""
        if bestOrd >= 14 then
            color = 0xFACC15; titleTag = " [SSS!]"
        elseif bestOrd >= 13 then
            color = 0x22D3EE; titleTag = " [SS!]"
        elseif bestOrd >= 12 then
            color = 0x818CF8; titleTag = " [S+!]"
        end

        local pingId = getPingUserId()
        local shouldPing = (isHigh and pingId ~= "")
        local contentStr = shouldPing and ("<@" .. pingId .. "> Ra stat cao tu **" .. minPingGrade .. "** tro len!") or ""
        local shinyTag = (unitObj.shiny == true) and " [Shiny]" or ""
        local rawTd = tonumber(unitObj.total_takedowns) or 0
        local td = (rawTd > 0) and rawTd or (tonumber(fallbackTd) or 0)

        local fields = {
            { name = "Tai khoan",  value = "**" .. userName .. "**", inline = true },
            { name = "Takedowns",  value = tostring(td),             inline = true },
            { name = "Stat Cubes", value = tostring(cubesLeft),      inline = true },
            { name = "DMG",        value = string.format("**%s** (`%s`)", gD, fmtPct(pD)), inline = true },
            { name = "SPA",        value = string.format("**%s** (`%s`)", gS, fmtPct(pS)), inline = true },
            { name = "RNG",        value = string.format("**%s** (`%s`)", gR, fmtPct(pR)), inline = true },
        }
        if type(rollInfoText) == "string" and rollInfoText ~= "" then
            table.insert(fields, { name = "Roll truoc Evol", value = rollInfoText, inline = false })
        end

        local payload = {
            username = "AA Auto Evol Stat",
            content  = contentStr,
            embeds   = {{
                title = (isHigh and "🔥 " or "✅ ") .. targetInfo.evolvedName .. shinyTag .. titleTag,
                color = color,
                fields = fields,
                footer = { text = string.format("AA_AutoEvolStat v1.2.3 • Summer Pearls con lai: %d (%s)", pearlsLeft, fmtPearlsShort(pearlsLeft)) },
                timestamp = os.date("!%Y-%m-%dT%H:%M:%SZ"),
            }},
        }
        if shouldPing then
            payload.allowed_mentions = { parse = { "users" } }
        end

        local okW, infoW = postDiscordWebhook(payload)
        local statSummary = string.format("%s/%s/%s", gD, gS, gR)
        if okW then
            print(string.format("[AA-AutoEvol] Da gui Webhook (%s | DMG %s %s | SPA %s %s | RNG %s %s | Ping=%s | %s)",
                targetInfo.evolvedName, gD, fmtPct(pD), gS, fmtPct(pS), gR, fmtPct(pR), tostring(shouldPing), infoW))
        else
            warn("[AA-AutoEvol] Gui Webhook that bai: " .. tostring(infoW))
        end
        return okW, infoW, statSummary, shouldPing
    end

    -- ===== PIPELINE CHINH (CO THE CHAY TU DONG HOAC BAM NUT TREN UI) =====
    local isRunning = false
    local stopRequested = false

    local function runCheck(manualTrigger)
        if isRunning or not isAlive() then return end
        if not IsLobby() then
            SetStatus("Chi chay duoc o Sanh (Lobby)!", Theme.Gold)
            return
        end
        if not manualTrigger and not Config.Enabled then
            SetStatus("Dang tat Auto Evol Stat (bat cong tac de chay).", Theme.Muted)
            if Config.NousigiPausedByUs then ReleaseNousigiPause() end
            return
        end

        isRunning = true
        stopRequested = false
        RunBtn.Text = "X  Dung lai (Stop)"
        RunBtn.BackgroundColor3 = Theme.Red

        local dry = isDryRun()

        -- Bat khoa Disable Auto Joiners cua Nousigi ngay khi bat dau check de Nousigi khong TP som!
        if not dry and Config.PauseNousigiJoiners then
            SetStatus("Dang bat Disable Auto Joiners tren Nousigi...", Theme.Gold)
            AcquireNousigiPause()
            task.wait(0.25)
        end

        local okExec, errExec = xpcall(function()
            local session, col = nil, nil
            local loadDeadline = os.clock() + 45
            while isAlive() and os.clock() < loadDeadline do
                session, col = findSessionAndCollection()
                if session and col and type(col.owned_units) == "table" and next(col.owned_units) ~= nil and type(col.equipped_units) == "table" then
                    break
                end
                task.wait(0.4)
            end
            if not (session and col and type(col.owned_units) == "table" and type(col.equipped_units) == "table") then
                SetStatus("Het thoi gian cho load Collection/Inventory!", Theme.Red)
                return
            end

            -- LUON doc bang live (AA thay reference moi cho equipped_units / owned_units sau moi thao tac!)
            local function getColData()
                if session and type(session.collection) == "table" and type(session.collection.collection_profile_data) == "table" then
                    return session.collection.collection_profile_data
                end
                return col
            end
            local function getOwned()
                local c = getColData()
                return (type(c) == "table" and type(c.owned_units) == "table") and c.owned_units or {}
            end
            local function getEquipped()
                local c = getColData()
                return (type(c) == "table" and type(c.equipped_units) == "table") and c.equipped_units or {}
            end
            local function findEquippedSlotOf(targetUuid)
                local eq = getEquipped()
                for _, s in ipairs({ "1", "2", "3", "4", "5", "6" }) do
                    if eq[s] == targetUuid then return s end
                end
                return nil
            end

            -- Bao ve tuyet doi Slot 1, 2, 3
            local protectedUuids = {}
            do
                local eq0 = getEquipped()
                for _, s in ipairs({ "1", "2", "3" }) do
                    local u = eq0[s]
                    if type(u) == "string" and u ~= "" then protectedUuids[u] = true end
                end
            end

            local function isUnitLocked(u)
                return SKIP_LOCKED_UNITS and (u._locked == true or u.locked == true)
            end
            local function findTargetMetaByUnitId(unitId)
                for _, t in ipairs(TARGETS) do
                    if t.unitId == unitId then return t end
                end
                return nil
            end
            local function isServerEvolveReady(targetUuid)
                local okR, resR = invokeRemote("get_evolve_ready_units")
                if not okR or type(resR) ~= "table" then return true, "fallback" end
                for _, id in pairs(resR) do
                    if tostring(id) == tostring(targetUuid) then return true, "verified" end
                end
                return false, "not_ready"
            end

            local function collectReadyQueue()
                local owned = getOwned()
                local equipped = getEquipped()
                local q, seen = {}, {}
                for _, slotKey in ipairs({ "4", "5", "6" }) do
                    local uuid = equipped[slotKey]
                    local u = uuid and owned[uuid] or nil
                    if type(u) == "table" and not protectedUuids[uuid] and not isUnitLocked(u) then
                        local meta = findTargetMetaByUnitId(u.unit_id)
                        local td = tonumber(u.total_takedowns) or 0
                        if meta and td >= MIN_TAKEDOWNS then
                            seen[uuid] = true
                            table.insert(q, { uuid = uuid, meta = meta, td = td })
                        end
                    end
                end
                for k, u in pairs(owned) do
                    if type(u) == "table" then
                        local uuid = tostring(u.uuid or k)
                        if not seen[uuid] and not protectedUuids[uuid] and not isUnitLocked(u) then
                            local meta = findTargetMetaByUnitId(u.unit_id)
                            local td = tonumber(u.total_takedowns) or 0
                            if meta and td >= MIN_TAKEDOWNS then
                                seen[uuid] = true
                                table.insert(q, { uuid = uuid, meta = meta, td = td })
                            end
                        end
                    end
                end
                return q
            end

            local function pickBestUnevolved(unitId, excludeSet)
                local owned = getOwned()
                local bestUuid, bestTd = nil, -1
                for k, u in pairs(owned) do
                    if type(u) == "table" and u.unit_id == unitId then
                        local uuid = tostring(u.uuid or k)
                        if not protectedUuids[uuid] and not (excludeSet and excludeSet[uuid]) and not isUnitLocked(u) then
                            local td = tonumber(u.total_takedowns) or 0
                            if td < MIN_TAKEDOWNS and td > bestTd then
                                bestTd = td
                                bestUuid = uuid
                            end
                        end
                    end
                end
                return bestUuid, bestTd
            end

            local function planSlotEquips()
                local owned = getOwned()
                local equipped = getEquipped()
                local keepByType = {}
                for _, s in ipairs({ "4", "5", "6" }) do
                    local uuid = equipped[s]
                    local u = (type(uuid) == "string" and uuid ~= "") and owned[uuid] or nil
                    if type(u) == "table" then
                        local meta = findTargetMetaByUnitId(u.unit_id)
                        local td = tonumber(u.total_takedowns) or 0
                        if meta and td < MIN_TAKEDOWNS and not keepByType[meta.unitId] then
                            keepByType[meta.unitId] = { slot = s, uuid = uuid, td = td }
                        end
                    end
                end
                local toEquip, usedPick = {}, {}
                for _, info in pairs(keepByType) do usedPick[info.uuid] = true end
                for _, meta in ipairs(TARGETS) do
                    if not keepByType[meta.unitId] then
                        local candUuid, candTd = pickBestUnevolved(meta.unitId, usedPick)
                        if candUuid then
                            usedPick[candUuid] = true
                            table.insert(toEquip, { meta = meta, uuid = candUuid, td = candTd })
                        end
                    end
                end
                return keepByType, toEquip
            end

            local function unequipVerified(slotLabel, targetUuid)
                for attempt = 1, 3 do
                    if not findEquippedSlotOf(targetUuid) then return true end
                    SetStatus(string.format("Dang thao Slot %s%s...", slotLabel, attempt > 1 and (" (#" .. attempt .. ")") or ""), Theme.Accent)
                    invokeRemote("unequip_unit", targetUuid)
                    local dead = os.clock() + 2.5
                    while os.clock() < dead do
                        if not findEquippedSlotOf(targetUuid) then
                            task.wait(0.65)
                            return true
                        end
                        task.wait(0.15)
                    end
                    task.wait(0.75)
                end
                return false
            end

            local function equipVerified(item)
                for attempt = 1, 3 do
                    if findEquippedSlotOf(item.uuid) then return true end
                    SetStatus(string.format("Dang trang bi %s (%d/%d)%s...",
                        item.meta.name, item.td, MIN_TAKEDOWNS, attempt > 1 and (" (#" .. attempt .. ")") or ""), Theme.Accent)
                    invokeRemote("equip_unit", item.uuid)
                    local dead = os.clock() + 2.5
                    while os.clock() < dead do
                        local placedSlot = findEquippedSlotOf(item.uuid)
                        if placedSlot then
                            print(string.format("[AA-AutoEvol] Da trang bi %s vao Slot %s!", item.meta.name, placedSlot))
                            task.wait(0.65)
                            return true
                        end
                        task.wait(0.15)
                    end
                    task.wait(0.75)
                end
                return false
            end

            -- BUOC 1: QUET & EVOL CAC UNIT MUC TIEU DA DU >= 7,500 TAKEDOWNS
            local readyQueue = collectReadyQueue()
            local evolvedCount = 0
            local whFailCount = 0
            local lastWhErr = ""
            local rolledPulls = 0
            local skippedNoCube = 0
            local whConfigured = (getWebhookUrl() ~= "")
            print(string.format("[AA-AutoEvol] Tim thay %d unit du >= %d td | Cubes: %d | Pearls: %d | WH=%s",
                #readyQueue, MIN_TAKEDOWNS, getItemCount(session, STAT_CUBE_ITEM_ID), getSummerPearls(),
                whConfigured and "OK" or "CHUA_CAU_HINH"))

            if Config.SendWebhook and not whConfigured and #readyQueue > 0 then
                SetStatus("Canh bao: Chua gan AA_EVOL_WEBHOOK -> se KHONG gui Discord!", Theme.Gold)
                task.wait(0.8)
            end

            local function hasValidTraitStats(u)
                if type(u) ~= "table" or type(u.trait_stats) ~= "table" then return false end
                local ts = u.trait_stats
                return type(ts.potency_stat) == "number"
                    and type(ts.speed_stat) == "number"
                    and type(ts.range_stat) == "number"
            end

            local function copyTraitStats(u)
                if not hasValidTraitStats(u) then return nil end
                return {
                    potency_stat = u.trait_stats.potency_stat,
                    speed_stat   = u.trait_stats.speed_stat,
                    range_stat   = u.trait_stats.range_stat,
                }
            end

            local function statsChanged(beforeTs, u)
                if not beforeTs or not hasValidTraitStats(u) then return false end
                local ts = u.trait_stats
                return ts.potency_stat ~= beforeTs.potency_stat
                    or ts.speed_stat ~= beforeTs.speed_stat
                    or ts.range_stat ~= beforeTs.range_stat
            end

            for _, entry in ipairs(readyQueue) do
                if not isAlive() or stopRequested then break end
                local uuid = entry.uuid
                local meta = entry.meta
                local uObj = getOwned()[uuid]
                if type(uObj) == "table" and uObj.unit_id == meta.unitId then
                    local cubes = getItemCount(session, STAT_CUBE_ITEM_ID)
                    if Config.AutoRollBeforeEvol and cubes < 1 then
                        skippedNoCube += 1
                        SetStatus(string.format("Bo qua %s (%d td): Het Stat Cube (0)!", meta.name, entry.td), Theme.Gold)
                    else
                        local hasItem = getItemCount(session, meta.itemId) >= 1
                        if not hasItem and Config.AutoBuyItem then
                            local pearls = getSummerPearls()
                            if pearls < meta.itemCost then
                                SetStatus(string.format("Thieu Pearls mua %s (%d/%d).", meta.itemName, pearls, meta.itemCost), Theme.Gold)
                            elseif dry then
                                print(string.format("[AA-AutoEvol] [DRY-RUN] Se mua %s (%d Pearls).", meta.itemName, meta.itemCost))
                                hasItem = true
                            else
                                SetStatus(string.format("Dang mua 1x %s...", meta.itemName), Theme.Accent)
                                local okBuy, resBuy = invokeRemote("buy_item_generic", meta.itemId, "event", "event_shop", "1")
                                if okBuy then
                                    local wDead = os.clock() + 5
                                    while os.clock() < wDead do
                                        if getItemCount(session, meta.itemId) >= 1 then hasItem = true; break end
                                        task.wait(0.25)
                                    end
                                else
                                    SetStatus("Loi mua " .. meta.itemName .. ": " .. tostring(resBuy), Theme.Red)
                                end
                            end
                        end

                        if hasItem then
                            if dry then
                                print(string.format("[AA-AutoEvol] [DRY-RUN] Se Roll All + Evol %s (%s).", meta.name, uuid))
                            else
                                local srvReady = isServerEvolveReady(uuid)
                                if not srvReady then
                                    task.wait(0.5)
                                    srvReady = isServerEvolveReady(uuid)
                                end
                                if not srvReady then
                                    SetStatus(string.format("Server bao %s chua san sang evol -> bo qua.", meta.name), Theme.Gold)
                                elseif _ROOT_ENV.__AA_EVOL_INFLIGHT[uuid] and (os.clock() - _ROOT_ENV.__AA_EVOL_INFLIGHT[uuid]) < 30 then
                                    print("[AA-AutoEvol] Bo qua " .. meta.name .. " (" .. uuid .. ") vi dang co luong khac xu ly.")
                                else
                                    _ROOT_ENV.__AA_EVOL_INFLIGHT[uuid] = os.clock()
                                    local rollOk = true
                                    local rollInfoText = "⏭️ Da tat tuy chon Roll All"

                                    if Config.AutoRollBeforeEvol then
                                        rollOk = false
                                        local cubesBeforeRoll = getItemCount(session, STAT_CUBE_ITEM_ID)
                                        local beforeRollTs = copyTraitStats(uObj)
                                        local beforeLuck = tonumber(uObj.stat_luck) or 0
                                        local beforeRollSummary = formatStatsInline(uObj.unit_id or meta.unitId, beforeRollTs)
                                        local rollStatsEvt, rollLuckEvt, lastRollServerMsg = nil, false, ""
                                        local rStatsConn, rLuckConn, rMsgConn = nil, nil, nil

                                        if s2c then
                                            local remRStats = s2c:FindFirstChild("unit_base_stats_changed")
                                            if remRStats and remRStats:IsA("RemoteEvent") then
                                                rStatsConn = remRStats.OnClientEvent:Connect(function(uId, newTs)
                                                    if tostring(uId) == tostring(uuid) and type(newTs) == "table" then
                                                        rollStatsEvt = newTs
                                                    end
                                                end)
                                            end
                                            local remRLuck = s2c:FindFirstChild("unit_stat_luck_changed")
                                            if remRLuck and remRLuck:IsA("RemoteEvent") then
                                                rLuckConn = remRLuck.OnClientEvent:Connect(function(uId)
                                                    if tostring(uId) == tostring(uuid) then
                                                        rollLuckEvt = true
                                                    end
                                                end)
                                            end
                                            local remMsg = s2c:FindFirstChild("show_message")
                                            if remMsg and remMsg:IsA("RemoteEvent") then
                                                rMsgConn = remMsg.OnClientEvent:Connect(function(msgTxt)
                                                    if msgTxt ~= nil and tostring(msgTxt) ~= "" then
                                                        lastRollServerMsg = tostring(msgTxt)
                                                    end
                                                end)
                                            end
                                        end

                                        for rollTry = 1, 2 do
                                            if not isAlive() or stopRequested then break end
                                            -- Neu lan 1 bi lag 4s roi moi ve du lieu trong luc cho retry -> dung ngay, tranh ton 2 Cube!
                                            if rollTry > 1 then
                                                local curPre = getOwned()[uuid]
                                                local cubesPre = getItemCount(session, STAT_CUBE_ITEM_ID)
                                                local luckPre = (type(curPre) == "table" and tonumber(curPre.stat_luck)) or beforeLuck
                                                if rollStatsEvt ~= nil or rollLuckEvt or statsChanged(beforeRollTs, curPre) or cubesPre < cubesBeforeRoll or luckPre < beforeLuck then
                                                    rollOk = true
                                                    if type(curPre) == "table" then uObj = curPre end
                                                end
                                            end
                                            if not rollOk then
                                                rollStatsEvt = nil
                                                rollLuckEvt = false
                                                lastRollServerMsg = ""
                                                SetStatus(string.format("Dang Roll All cho %s%s...",
                                                    meta.name, rollTry > 1 and " (thu lai #2)" or ""), Theme.Accent)
                                                local okRoll, resRoll = invokeRemote("reroll_base_stats_all", uuid)
                                                if not okRoll then
                                                    lastRollServerMsg = tostring(resRoll)
                                                else
                                                    local rDead = os.clock() + 3.5
                                                    while isAlive() and not stopRequested and os.clock() < rDead do
                                                        local curR = getOwned()[uuid]
                                                        local cubesNowR = getItemCount(session, STAT_CUBE_ITEM_ID)
                                                        local curLuckR = (type(curR) == "table" and tonumber(curR.stat_luck)) or beforeLuck
                                                        if rollStatsEvt ~= nil
                                                            or rollLuckEvt
                                                            or statsChanged(beforeRollTs, curR)
                                                            or cubesNowR < cubesBeforeRoll
                                                            or curLuckR < beforeLuck
                                                        then
                                                            rollOk = true
                                                            if type(curR) == "table" then uObj = curR end
                                                            break
                                                        end
                                                        task.wait(0.15)
                                                    end
                                                end
                                            end
                                            if rollOk then
                                                task.wait(0.35)
                                                local freshR = getOwned()[uuid]
                                                if type(freshR) == "table" then uObj = freshR end
                                                local cubesAfterRoll = getItemCount(session, STAT_CUBE_ITEM_ID)
                                                local afterRollTs = rollStatsEvt or copyTraitStats(uObj)
                                                local afterRollSummary = formatStatsInline(uObj.unit_id or meta.unitId, afterRollTs)
                                                if cubesAfterRoll < cubesBeforeRoll then
                                                    rollInfoText = string.format("✅ Da roll (`%d → %d` Cube) | `%s` → `%s`",
                                                        cubesBeforeRoll, cubesAfterRoll, beforeRollSummary, afterRollSummary)
                                                else
                                                    rollInfoText = string.format("✅ Da roll (`%s` → `%s`)",
                                                        beforeRollSummary, afterRollSummary)
                                                end
                                                print(string.format("[AA-AutoEvol] Xac nhan Roll All OK cho %s: %s (cubes %d -> %d)",
                                                    meta.name, beforeRollSummary .. " -> " .. afterRollSummary, cubesBeforeRoll, cubesAfterRoll))
                                                break
                                            elseif rollTry == 1 then
                                                warn("[AA-AutoEvol] Roll All lan 1 chua xac nhan (" .. tostring(lastRollServerMsg) .. ") -> thu lai...")
                                                task.wait(1.0)
                                            end
                                        end

                                        if rStatsConn then pcall(function() rStatsConn:Disconnect() end) end
                                        if rLuckConn then pcall(function() rLuckConn:Disconnect() end) end
                                        if rMsgConn then pcall(function() rMsgConn:Disconnect() end) end

                                        if not rollOk then
                                            local reason = (lastRollServerMsg ~= "" and lastRollServerMsg) or "server khong doi stat/tru Cube"
                                            SetStatus("CHUA ROLL DUOC " .. meta.name .. " (" .. reason .. ") -> Bo qua Evol!", Theme.Red)
                                            warn("[AA-AutoEvol] Huy Evol " .. meta.name .. " vi Roll All khong xac nhan thanh cong: " .. reason)
                                        end
                                    end

                                    if rollOk and isAlive() and not stopRequested then
                                        -- Snapshot tat ca unit da evol co san + nghe unit_added / unit_base_stats_changed
                                        -- vi AA evolve_unit xoa old_uuid (unit_removed) va tao unit moi voi UUID MOI (unit_added)!
                                        local beforeEvolvedUuids = {}
                                        for k, u in pairs(getOwned()) do
                                            if type(u) == "table" and u.unit_id == meta.evolvedId then
                                                beforeEvolvedUuids[tostring(k)] = true
                                                if u.uuid ~= nil then beforeEvolvedUuids[tostring(u.uuid)] = true end
                                            end
                                        end
                                        local oldShiny = (uObj.shiny == true)
                                        local oldXp = tonumber(uObj.xp) or 0
                                        local capturedAdded = nil
                                        local capturedBaseStats = {}
                                        local addedConn, statsConn = nil, nil

                                        if s2c then
                                            local remAdded = s2c:FindFirstChild("unit_added")
                                            if remAdded and remAdded:IsA("RemoteEvent") then
                                                addedConn = remAdded.OnClientEvent:Connect(function(p)
                                                    if type(p) == "table" and p.unit_id == meta.evolvedId then
                                                        local pid = tostring(p.uuid or "")
                                                        if pid == "" or not beforeEvolvedUuids[pid] then
                                                            capturedAdded = p
                                                        end
                                                    end
                                                end)
                                            end
                                            local remStats = s2c:FindFirstChild("unit_base_stats_changed")
                                            if remStats and remStats:IsA("RemoteEvent") then
                                                statsConn = remStats.OnClientEvent:Connect(function(uId, newTs)
                                                    if uId ~= nil and type(newTs) == "table" then
                                                        capturedBaseStats[tostring(uId)] = newTs
                                                    end
                                                end)
                                            end
                                        end

                                        SetStatus(string.format("Dang Evol %s -> %s...", meta.name, meta.evolvedName), Theme.Accent)
                                        local okEv, resEv = invokeRemote("evolve_unit", uuid)
                                        if okEv then
                                            local evolvedOk = false
                                            local evolvedUuid = nil
                                            local evolvedObj = nil
                                            local eDead = os.clock() + 8.0

                                            while isAlive() and os.clock() < eDead do
                                                local ownedNow = getOwned()

                                                -- (A) Truong hop mutating cung UUID (legacy / tuong lai)
                                                local sameU = ownedNow[uuid]
                                                if type(sameU) == "table" and sameU.unit_id == meta.evolvedId then
                                                    evolvedOk = true
                                                    evolvedUuid = tostring(sameU.uuid or uuid)
                                                    evolvedObj = sameU
                                                    break
                                                end

                                                -- (B) Bat truc tiep tu server_to_client.unit_added
                                                if type(capturedAdded) == "table" and capturedAdded.unit_id == meta.evolvedId then
                                                    local cid = tostring(capturedAdded.uuid or "")
                                                    evolvedOk = true
                                                    evolvedUuid = (cid ~= "" and cid) or nil
                                                    evolvedObj = (evolvedUuid and ownedNow[evolvedUuid]) or capturedAdded
                                                    break
                                                end

                                                -- (C) Diff owned_units tim unit evolvedId moi xuat hien (UUID moi)
                                                local bestCand, bestCandId, bestScore = nil, nil, -1e9
                                                for k, u in pairs(ownedNow) do
                                                    if type(u) == "table" and u.unit_id == meta.evolvedId then
                                                        local uk = tostring(u.uuid or k)
                                                        if not beforeEvolvedUuids[tostring(k)] and not beforeEvolvedUuids[uk] then
                                                            local score = 0
                                                            if (u.shiny == true) == oldShiny then score += 1000 end
                                                            score -= math.abs((tonumber(u.xp) or 0) - oldXp) * 0.001
                                                            if score > bestScore then
                                                                bestScore = score
                                                                bestCand = u
                                                                bestCandId = uk
                                                            end
                                                        end
                                                    end
                                                end
                                                if bestCand then
                                                    evolvedOk = true
                                                    evolvedUuid = bestCandId
                                                    evolvedObj = bestCand
                                                    break
                                                end

                                                -- (D) Fallback tu gia tri tra ve cua evolve_unit (neu server tra ve)
                                                if type(resEv) == "table" and resEv.unit_id == meta.evolvedId then
                                                    local rid = tostring(resEv.uuid or "")
                                                    evolvedOk = true
                                                    evolvedUuid = (rid ~= "" and rid) or nil
                                                    evolvedObj = (evolvedUuid and ownedNow[evolvedUuid]) or resEv
                                                    break
                                                elseif type(resEv) == "string" and type(ownedNow[resEv]) == "table" and ownedNow[resEv].unit_id == meta.evolvedId then
                                                    evolvedOk = true
                                                    evolvedUuid = resEv
                                                    evolvedObj = ownedNow[resEv]
                                                    break
                                                end

                                                task.wait(0.2)
                                            end

                                            if evolvedOk and type(evolvedObj) == "table" then
                                                -- Cho trait_stats moi dong bo day du truoc khi doc gui Webhook
                                                local tsDead = os.clock() + 2.0
                                                task.wait(0.4)
                                                while isAlive() and os.clock() < tsDead do
                                                    local freshU = evolvedUuid and getOwned()[evolvedUuid] or nil
                                                    if type(freshU) == "table" then evolvedObj = freshU end
                                                    if not hasValidTraitStats(evolvedObj) and evolvedUuid and type(capturedBaseStats[evolvedUuid]) == "table" then
                                                        evolvedObj.trait_stats = capturedBaseStats[evolvedUuid]
                                                    end
                                                    if hasValidTraitStats(evolvedObj) then break end
                                                    task.wait(0.15)
                                                end
                                                if evolvedUuid and type(capturedBaseStats[evolvedUuid]) == "table" then
                                                    local freshFinal = getOwned()[evolvedUuid]
                                                    if type(freshFinal) == "table" and hasValidTraitStats(freshFinal) then
                                                        evolvedObj = freshFinal
                                                    else
                                                        evolvedObj.trait_stats = capturedBaseStats[evolvedUuid]
                                                    end
                                                end

                                                evolvedCount += 1
                                                local dedupKey = tostring(evolvedUuid or (meta.evolvedId .. "_" .. tostring(uuid)))
                                                if isAlive() and not _ROOT_ENV.__AA_EVOL_SENT_UUIDS[dedupKey] then
                                                    _ROOT_ENV.__AA_EVOL_SENT_UUIDS[dedupKey] = os.clock()
                                                    local okW, infoW, statSum, didPing = sendEvolWebhook(
                                                        meta,
                                                        evolvedObj,
                                                        getItemCount(session, STAT_CUBE_ITEM_ID),
                                                        getSummerPearls(),
                                                        entry.td,
                                                        rollInfoText
                                                    )
                                                    if okW then
                                                        SetStatus(string.format("Evol OK %s (%s)%s!",
                                                            meta.name, statSum, didPing and " [PING SS+!]" or ""), Theme.Green)
                                                    else
                                                        whFailCount += 1
                                                        lastWhErr = tostring(infoW)
                                                        SetStatus(string.format("Evol OK %s nhung LOI WH: %s",
                                                            meta.name, lastWhErr), Theme.Red)
                                                    end
                                                end
                                                task.wait(0.65)
                                            else
                                                local oldGone = (getOwned()[uuid] == nil)
                                                if oldGone then
                                                    evolvedCount += 1
                                                    SetStatus("Evol " .. meta.name .. " xong nhung khong tim thay UUID moi!", Theme.Gold)
                                                    warn("[AA-AutoEvol] Old UUID bien mat nhung khong tim thay " .. meta.evolvedId .. " trong owned_units!")
                                                else
                                                    SetStatus("Het gio cho Evol " .. meta.name .. " (server khong phan hoi).", Theme.Gold)
                                                end
                                            end
                                        else
                                            SetStatus("Loi Evol " .. meta.name .. ": " .. tostring(resEv), Theme.Red)
                                        end

                                        if addedConn then pcall(function() addedConn:Disconnect() end) end
                                        if statsConn then pcall(function() statsConn:Disconnect() end) end
                                    end
                                    _ROOT_ENV.__AA_EVOL_INFLIGHT[uuid] = nil
                                end
                            end
                        end
                    end
                end
            end

            -- BUOC 1.5: THIEU BAT KY LOAI NAO TRONG 3 LOAI CHUA EVOL (1B) -> ROLL SUMMER2026 XUONG DUOI 1M PEARLS (2A, GIU AUTO-SELL SAN 3B)
            local function findMissingTargetNames()
                local keepNow, equipNow = planSlotEquips()
                local haveType = {}
                for unitId in pairs(keepNow) do haveType[unitId] = true end
                for _, it in ipairs(equipNow) do haveType[it.meta.unitId] = true end
                local missing = {}
                for _, meta in ipairs(TARGETS) do
                    if not haveType[meta.unitId] then
                        table.insert(missing, meta.name)
                    end
                end
                return missing
            end

            if Config.AutoRollSummer and not stopRequested and isAlive() and IsLobby() then
                local missingNames = findMissingTargetNames()
                local minKeep = getMinPearlsToKeep()
                local startPearls = getSummerPearls()
                if #missingNames > 0 and startPearls >= minKeep and startPearls >= SUMMER_COST_ONE then
                    local missLabel = table.concat(missingNames, "/")
                    local rollDelay = getRollDelaySec()
                    if dry then
                        print(string.format("[AA-AutoEvol] [DRY-RUN] Thieu [%s] | Pearls %s >= %s -> se roll %s xuong duoi %s.",
                            missLabel, fmtPearlsShort(startPearls), fmtPearlsShort(minKeep), SUMMER_BANNER_ID, fmtPearlsShort(minKeep)))
                    else
                        SetStatus(string.format("Thieu %s -> Roll Summer (%s -> <%s)...",
                            missLabel, fmtPearlsShort(startPearls), fmtPearlsShort(minKeep)), Theme.Gold)
                        local stuckCount = 0
                        while isAlive() and not stopRequested and IsLobby() and Config.AutoRollSummer do
                            if not manualTrigger and not Config.Enabled then break end
                            local bal = getSummerPearls()
                            if bal < minKeep or bal < SUMMER_COST_ONE then
                                break
                            end
                            local mode = (bal >= SUMMER_COST_TEN) and "gems10" or "gems"
                            local pullCount = (mode == "gems10") and 10 or 1
                            local okRollB, resRollB = invokeRemote("buy_from_banner", SUMMER_BANNER_ID, mode)
                            if not okRollB then
                                stuckCount += 1
                                if stuckCount >= 3 then
                                    SetStatus("Dung roll Summer: " .. tostring(resRollB), Theme.Gold)
                                    break
                                end
                            else
                                local t0 = os.clock()
                                while isAlive() and not stopRequested and getSummerPearls() >= bal and (os.clock() - t0) < 2.5 do
                                    task.wait(0.15)
                                end
                                local afterBal = getSummerPearls()
                                if afterBal < bal then
                                    rolledPulls += pullCount
                                    stuckCount = 0
                                    SetStatus(string.format("Roll Summer: +%d | Con: %s Pearls (<%s dung)",
                                        rolledPulls, fmtPearlsShort(afterBal), fmtPearlsShort(minKeep)), Theme.Gold)
                                else
                                    stuckCount += 1
                                    if stuckCount >= 3 then
                                        SetStatus("Dung roll Summer: Pearls khong giam (tui day/cooldown).", Theme.Gold)
                                        break
                                    end
                                end
                            end
                            local wEnd = os.clock() + rollDelay
                            while isAlive() and not stopRequested and os.clock() < wEnd do
                                task.wait(0.1)
                            end
                        end
                        if rolledPulls > 0 then
                            task.wait(0.6) -- Cho owned_units dong bo truoc khi Equip Slot 4-6
                        end
                    end
                elseif #missingNames > 0 then
                    print(string.format("[AA-AutoEvol] Thieu [%s] nhung Pearls %s < %s -> bo qua roll Summer.",
                        table.concat(missingNames, "/"), fmtPearlsShort(startPearls), fmtPearlsShort(minKeep)))
                end
            end

            -- BUOC 2: AUTO EQUIP 3 SLOT CUOI (4, 5, 6) — MOI LOAI 1 CON CHUA EVOL
            if Config.AutoEquipSlots and not stopRequested then
                local keepByType, toEquip = planSlotEquips()
                if #toEquip > 0 then
                    local eqNow = getEquipped()
                    local freeSlots, removable = 0, {}
                    for _, s in ipairs({ "4", "5", "6" }) do
                        local uuid = eqNow[s]
                        if not uuid or uuid == "" then
                            freeSlots += 1
                        else
                            local isKept = false
                            for _, kInfo in pairs(keepByType) do
                                if kInfo.uuid == uuid then isKept = true; break end
                            end
                            if not isKept then table.insert(removable, { slot = s, uuid = uuid }) end
                        end
                    end
                    local needFree = math.max(0, #toEquip - freeSlots)
                    for i = 1, math.min(needFree, #removable) do
                        local rem = removable[i]
                        if dry then
                            print(string.format("[AA-AutoEvol] [DRY-RUN] Se thao Slot %s (%s).", rem.slot, rem.uuid))
                        else
                            unequipVerified(rem.slot, rem.uuid)
                        end
                    end
                    for _, item in ipairs(toEquip) do
                        if dry then
                            print(string.format("[AA-AutoEvol] [DRY-RUN] Se trang bi %s (%d/%d).", item.meta.name, item.td, MIN_TAKEDOWNS))
                        else
                            equipVerified(item)
                        end
                    end
                end
            end

            -- Cap nhat dong tom tat len StatusBox
            local finalKeep = select(1, planSlotEquips())
            local slotParts = {}
            for _, meta in ipairs(TARGETS) do
                local inf = finalKeep[meta.unitId]
                if inf then
                    table.insert(slotParts, string.format("S%s:%s(%d)", inf.slot, meta.name:sub(1, 5), inf.td))
                end
            end
            local cubesNow = getItemCount(session, STAT_CUBE_ITEM_ID)
            local pearlsEnd = getSummerPearls()
            local rollTag = rolledPulls > 0 and (" | Roll:" .. tostring(rolledPulls)) or ""
            local whTag = ""
            if whFailCount > 0 then
                whTag = " | WH LOI:" .. tostring(whFailCount) .. " (" .. lastWhErr:sub(1, 32) .. ")"
            elseif Config.SendWebhook and not whConfigured then
                whTag = " | CHUA CO WEBHOOK"
            end
            local summary = string.format(
                "%s Evol:%d%s | Cubes:%d | P:%s | %s%s%s",
                stopRequested and "Da dung!" or "Xong!",
                evolvedCount,
                rollTag,
                cubesNow,
                fmtPearlsShort(pearlsEnd),
                #slotParts > 0 and table.concat(slotParts, " ") or "Het unit chua evol",
                skippedNoCube > 0 and (" | Bo qua " .. skippedNoCube .. " (het Cube)") or "",
                whTag
            )
            SetStatus(summary, (whFailCount > 0 and Theme.Red) or ((stopRequested or (Config.SendWebhook and not whConfigured)) and Theme.Gold) or Theme.Green)
        end, debug.traceback)

        if not okExec then
            SetStatus("Loi: " .. tostring(errExec), Theme.Red)
        end

        if not dry then
            ReleaseNousigiPause()
        end

        RunBtn.Text = ">  Kiem tra & Chay ngay"
        RunBtn.BackgroundColor3 = Theme.Accent
        stopRequested = false
        isRunning = false
    end

    RunBtn.MouseButton1Click:Connect(function()
        if isRunning then
            stopRequested = true
            RunBtn.Text = "... Dang dung ..."
            RunBtn.BackgroundColor3 = Theme.Border
            SetStatus("Dang dung luong xu ly...", Theme.Gold)
            return
        end
        task.spawn(function() runCheck(true) end)
    end)

    -- Cho 1.2s de UI + Nousigi on dinh roi chay tu dong o Sanh
    task.wait(1.2)
    if isAlive() then
        runCheck(false)
    end
end)
