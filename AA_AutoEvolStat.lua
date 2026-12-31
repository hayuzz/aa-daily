-- ============================================================================
-- AA_AutoEvolStat.lua (v2.1.1) — Anime Adventures Auto Farm 7500 Takedowns
-- & Auto Roll All + Perf Cube (< A- -> A-) + Auto Transfer Potential (A+/S-
-- tu F/W/A da Evol, bao ve tuyet doi S/S+/SS/SSS) + Auto Roll MistyVillage
-- (xa het Dawn Coin lay Gold khi thieu Gold Transfer, bat Auto-Sell an toan
-- giu Shiny Legend + Mythic + Secret) + Evolve + Auto Roll Summer2026 (< 1M)
-- + Discord Webhook (SS/SSS Ping) + Re-Equip (Slots 4, 5, 6)
--
-- Chuc nang chinh (chi pham vi 3 unit F=Fishi, W=Water Goddess, A=Armored Crusader):
--   1. Whitelist theo ten tai khoan (khong nam trong list -> thoat ngay, 0 RAM, 0 UI).
--   2. Chi chay xu ly o Sanh (Lobby PlaceId 8304191830), UI giong AA_DailyCompanion.
--   3. Tu dong bat "Disable Auto Joiners" cua Nousigi truoc khi lam, xong tu tat lai.
--   4. Xu ly cac unit F/W/A chua evol da du >= 7,500 takedowns:
--      - [1A + 4A] Neu ca 3 dong stat hien tai deu < A+ va con Stat Cube (reroll_stat_all)
--        -> Roll All 1 lan (co xac minh doi stat/tru Cube). Neu da co >= 1 dong A+ hoac >= S
--        thi KHONG Roll All (giu nguyen stat tot). Het Stat Cube -> bo qua Roll All sang buoc sau.
--      - Neu co dong < A- -> dung Perf Cube (reroll_stat_specific) roll len >= A- (tu A- tro len
--        KHONG dung Perf Cube, de buoc Transfer nang len A+/S-).
--      - Neu van con dong < A+ -> tim phoi trong 3 con F/W/A DA EVOL (2B) co dong A+ hoac S-
--        khop dong dang thieu (uu tien S- truoc A+ - 3A) de Transfer Potential (5,000 Gold/dong).
--      - NEU HET GOLD KHI TRANSFER: tu bat Auto-Sell (Rare, Epic, Legend, Shiny Rare, Shiny Epic,
--        Traits — chi bat muc chua bat; khoa tat tuyet doi Shiny Legend, Mythic, Secret) -> xa het
--        Dawn Coin tai banner MistyVillage lay Gold -> quay lai Transfer tiep! Neu het ca Dawn Coin
--        ma van < 5,000 Gold -> cu Evol binh thuong!
--      - KHIEN BAO VE TUYET DOI: Khong bao gio dung / hien te bat ky unit nao ngoai F/W/A da evol,
--        khong dung unit co bat ky 1 dong nao tu S tro len (S, S+, SS, SSS), khong dung Locked,
--        Shiny, co Trait Mythic/Secret, hoac dang trang bi.
--      - Neu ca 3 dong deu >= A+ -> mua do Evol (5,000 Pearls neu thieu) -> Evol -> gui Webhook.
--      - Neu het ca Perfect Stat Cube lan phoi Transfer ma van con dong < A+ -> BO QUA EVOL.
--   5. Thieu F/W/A chua evol va Pearls >= 1,000,000 -> roll Summer2026 xuong < 1M Pearls.
--   6. Auto Equip lai dung 3 slot cuoi (Slot 4, 5, 6 — giu nguyen Slot 1, 2, 3).
--   7. Discord Webhook chi ping <@UserId> khi co it nhat 1 dong tu SS tro len (SS / SSS).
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
local MISTY_BANNER_ID      = "MistyVillage"
local DAWN_COIN_ITEM_ID    = "swordsmith_dawn_coin"
local MISTY_COST_ONE       = 50
local MISTY_COST_TEN       = 500
local DEFAULT_MIN_PEARLS   = 1000000 -- Roll Summer2026 xuong duoi muc nay (< 1M Pearls)

-- Ke hoach Auto-Sell khi xa Dawn Coin lay Gold:
--   - Chi goi toggle_setting neu trang thai hien tai KHAC want (Nousigi bat roi thi khoi dong!)
--   - Khoa tat tuyet doi Shiny Legendary, Mythic, Shiny Mythic, Secret, Shiny Secret!
local MISTY_AUTOSELL_PLAN = {
    { key = "autosell_rare",            want = true,  protect = false },
    { key = "autosell_epic",            want = true,  protect = false },
    { key = "autosell_legendary",       want = true,  protect = false },
    { key = "autosell_rare_shiny",      want = true,  protect = false },
    { key = "autosell_epic_shiny",      want = true,  protect = false },
    { key = "autosell_traits",          want = true,  protect = false },
    { key = "quick_summon",             want = true,  protect = false },
    { key = "autosell_legendary_shiny", want = false, protect = true  },
    { key = "autosell_mythic",          want = false, protect = true  },
    { key = "autosell_mythic_shiny",    want = false, protect = true  },
    { key = "autosell_secret",          want = false, protect = true  },
    { key = "autosell_secret_shiny",    want = false, protect = true  },
}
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

local STAT_CUBE_ITEM_ID     = "reroll_stat_all"
local SPECIFIC_CUBE_ITEM_ID = "reroll_stat_specific"
local TRANSFER_GOLD_PER_LINE = 5000

local PERF_ROLL_STOP_ORD  = 7  -- A- (dong >= A- KHONG dung Perf Cube -> chi Transfer len A+!)
local TARGET_STAT_MIN_ORD = 9  -- A+ (tat ca 3 dong phai >= A+ moi Evol)
local PROTECTED_MIN_ORD   = 11 -- S tro len (S=11, S+=12, SS=13, SSS=14) -> GIU TUYET DOI!

local STAT_KEYS_ORDER = {
    { traitKey = "potency_stat", fuseName = "Attack",   label = "DMG" },
    { traitKey = "speed_stat",   fuseName = "Cooldown", label = "SPA" },
    { traitKey = "range_stat",   fuseName = "Range",    label = "RNG" },
}

local EVOLVED_TARGET_SET = {
    ishmael_evolved  = true,
    aqua_evolved     = true,
    darkness_evolved = true,
}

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
        AutoRollSpecific    = true,
        AutoTransferStat    = true,
        AutoRollMistyForGold = true,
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
    Main.Size = UDim2.fromOffset(290, 516)
    Main.Position = UDim2.new(0, 318, 0, 72)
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

    AddToggleRow(2,  "Bat Auto Evol Stat", function() return Config.Enabled end, function(v) Config.Enabled = v end)
    AddToggleRow(3,  "Tam tat Auto Joiner Nousigi", function() return Config.PauseNousigiJoiners end, function(v) Config.PauseNousigiJoiners = v end)
    AddToggleRow(4,  "Tu mua do Evol (5k Pearls)", function() return Config.AutoBuyItem end, function(v) Config.AutoBuyItem = v end)
    AddToggleRow(5,  "Roll All 1 lan (khi 3 dong < A+)", function() return Config.AutoRollBeforeEvol end, function(v) Config.AutoRollBeforeEvol = v end)
    AddToggleRow(6,  "Perf Cube (< A- -> A-, giu >= A-)", function() return Config.AutoRollSpecific end, function(v) Config.AutoRollSpecific = v end)
    AddToggleRow(7,  "Transfer A+/S- tu F/W/A da Evol", function() return Config.AutoTransferStat end, function(v) Config.AutoTransferStat = v end)
    AddToggleRow(8,  "Het Gold -> Roll Misty (Dawn Coin)", function() return Config.AutoRollMistyForGold end, function(v) Config.AutoRollMistyForGold = v end)
    AddToggleRow(9,  "Tu roll Summer (< 1M Pearls)", function() return Config.AutoRollSummer end, function(v) Config.AutoRollSummer = v end)
    AddToggleRow(10, "Auto Equip Slot 4-6 chua Evol", function() return Config.AutoEquipSlots end, function(v) Config.AutoEquipSlots = v end)
    AddToggleRow(11, "Gui Discord Webhook (SS/SSS ping)", function() return Config.SendWebhook end, function(v) Config.SendWebhook = v end)

    local RunBtn = Instance.new("TextButton")
    RunBtn.Size = UDim2.new(1, 0, 0, 28)
    RunBtn.BackgroundColor3 = Theme.Accent
    RunBtn.Font = Enum.Font.GothamBold
    RunBtn.TextSize = 12
    RunBtn.TextColor3 = Color3.new(1, 1, 1)
    RunBtn.Text = ">  Kiem tra & Chay ngay"
    RunBtn.AutoButtonColor = false
    RunBtn.LayoutOrder = 12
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
    TestWhBtn.LayoutOrder = 13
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

    local function getGoldAmount()
        local st = lp:FindFirstChild("_stats")
        local v = st and st:FindFirstChild("gold_amount")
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
        local goldNow = getGoldAmount()
        local sNow = select(1, findSessionAndCollection())
        local cubesNow = sNow and getItemCount(sNow, STAT_CUBE_ITEM_ID) or 0
        local specCubesNow = sNow and getItemCount(sNow, SPECIFIC_CUBE_ITEM_ID) or 0
        local dawnNow = sNow and getItemCount(sNow, DAWN_COIN_ITEM_ID) or 0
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
                    { name = "Tai khoan",       value = "**" .. userName .. "**", inline = true },
                    { name = "Ping User ID",    value = "`" .. pingId .. "`",     inline = true },
                    { name = "Stat Cubes (All)",value = tostring(cubesNow),       inline = true },
                    { name = "Perfect Cubes",   value = tostring(specCubesNow),   inline = true },
                    { name = "Gold",            value = fmtPearlsShort(goldNow),  inline = true },
                    { name = "Dawn Coins",      value = tostring(dawnNow),        inline = true },
                    { name = "Summer Pearls",   value = string.format("%s (%d)", fmtPearlsShort(pearlsNow), pearlsNow), inline = true },
                },
                footer = { text = "AA_AutoEvolStat v2.1.1 • Perf Cube (< A-) + Transfer + Misty Gold | Chi ping SS / SSS" },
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

    local function sendEvolWebhook(targetInfo, unitObj, cubesLeft, specCubesLeft, pearlsLeft, fallbackTd, rollInfoText)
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
            { name = "Tai khoan",        value = "**" .. userName .. "**", inline = true },
            { name = "Takedowns",        value = tostring(td),             inline = true },
            { name = "Cubes (All/Perf)", value = string.format("%d / %d", tonumber(cubesLeft) or 0, tonumber(specCubesLeft) or 0), inline = true },
            { name = "DMG",              value = string.format("**%s** (`%s`)", gD, fmtPct(pD)), inline = true },
            { name = "SPA",              value = string.format("**%s** (`%s`)", gS, fmtPct(pS)), inline = true },
            { name = "RNG",              value = string.format("**%s** (`%s`)", gR, fmtPct(pR)), inline = true },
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
                footer = { text = string.format("AA_AutoEvolStat v2.1.1 • Pearls: %s | Gold: %s", fmtPearlsShort(pearlsLeft), fmtPearlsShort(getGoldAmount())) },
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

    local function getEvolvedDisplayName(unitId)
        for _, t in ipairs(TARGETS) do
            if t.evolvedId == unitId then return t.evolvedName end
            if t.unitId == unitId then return t.name end
        end
        return tostring(unitId or "Unknown")
    end

    local function sendTransferWebhook(info)
        if not Config.SendWebhook then return true, "disabled" end
        local hits = tonumber(info.hitCount) or 0
        local total = tonumber(info.totalCount) or 0
        local title, color
        if total > 0 and hits == total then
            title = "✅ Transfer Stat THANH CONG"
            color = 0x4ADE80
        elseif hits > 0 then
            title = string.format("⚠️ Transfer Stat MOT PHAN (%d/%d)", hits, total)
            color = 0xFACC15
        else
            title = "❌ Transfer Stat THAT BAI (50/50)"
            color = 0xF87171
        end

        local payload = {
            username = "AA Auto Evol Stat",
            content  = "",
            embeds   = {{
                title = title,
                color = color,
                fields = {
                    { name = "Tai khoan",            value = "**" .. userName .. "**", inline = true },
                    { name = "Chi phi Gold",         value = string.format("`%d Gold`", tonumber(info.goldCost) or 0), inline = true },
                    { name = "Gold con lai",         value = string.format("`%s`", fmtPearlsShort(info.goldLeft or getGoldAmount())), inline = true },
                    { name = "Con nguon (da xoa)",   value = string.format("**%s**\n`%s`", tostring(info.donorName), tostring(info.donorStats)), inline = true },
                    { name = "Con nhan (chua Evol)", value = string.format("**%s**\n`%s` -> `%s`", tostring(info.receiverName), tostring(info.recBefore), tostring(info.recAfter)), inline = true },
                    { name = "Chi tiet tung dong (50/50)", value = tostring(info.linesText or "Khong ro"), inline = false },
                },
                footer = { text = "AA_AutoEvolStat v2.1.1 • Transfer Potential (50/50) | Khong ping, chi log" },
                timestamp = os.date("!%Y-%m-%dT%H:%M:%SZ"),
            }},
        }
        local okW, infoW = postDiscordWebhook(payload)
        if okW then
            print(string.format("[AA-AutoEvol] Da gui Webhook Transfer (%s -> %s | %d/%d OK | %s)",
                tostring(info.donorName), tostring(info.receiverName), hits, total, tostring(infoW)))
        else
            warn("[AA-AutoEvol] Gui Webhook Transfer that bai: " .. tostring(infoW))
        end
        return okW, infoW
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

            -- BUOC 1: QUET & XU LY CAC UNIT MUC TIEU F/W/A DA DU >= 7,500 TAKEDOWNS
            -- (1A+4A Roll All -> Roll 1 Stat len A+ -> 2B+3A Transfer A+/S- -> Evol / Gold fallback)
            local readyQueue = collectReadyQueue()
            local evolvedCount = 0
            local whFailCount = 0
            local lastWhErr = ""
            local rolledPulls = 0
            local skippedIncomplete = 0
            local totalSpecUsed = 0
            local totalTransfers = 0
            local whConfigured = (getWebhookUrl() ~= "")
            print(string.format("[AA-AutoEvol] Tim thay %d unit du >= %d td | Cubes(All): %d | Perfect(1): %d | Gold: %d | Dawn: %d | Pearls: %d | WH=%s",
                #readyQueue, MIN_TAKEDOWNS,
                getItemCount(session, STAT_CUBE_ITEM_ID),
                getItemCount(session, SPECIFIC_CUBE_ITEM_ID),
                getGoldAmount(), getItemCount(session, DAWN_COIN_ITEM_ID), getSummerPearls(),
                whConfigured and "OK" or "CHUA_CAU_HINH"))

            if Config.SendWebhook and not whConfigured and #readyQueue > 0 then
                SetStatus("Canh bao: Chua gan AA_EVOL_WEBHOOK -> se KHONG gui Discord!", Theme.Gold)
                task.wait(0.8)
            end

            -- Nhom helper xu ly Stat / Roll 1 Stat / Transfer / Misty Gold vao 1 bang de tranh cham gioi han 200 local Luau
            local StatOps = {
                mistyTried = false,
                mistyPulls = 0,
            }

            function StatOps.getDawnCoins()
                return getItemCount(session, DAWN_COIN_ITEM_ID)
            end

            -- Bat Auto-Sell an toan truoc khi xa Dawn Coin (MistyVillage):
            --   + Chi goi toggle_setting khi gia tri hien tai KHAC want (Nousigi bat san roi thi KHONG cham!)
            --   + Xac minh sau cung: tuyet doi KHONG bat autosell Shiny Legendary / Mythic / Secret!
            function StatOps.ensureMistyAutoSell(isDry)
                local settingsFolder = lp:FindFirstChild("_settings") or lp:WaitForChild("_settings", 3)
                if not settingsFolder then
                    return false, "khong tim thay _settings"
                end

                local changed = 0
                for _, item in ipairs(MISTY_AUTOSELL_PLAN) do
                    if not isAlive() or stopRequested then
                        return false, "da dung"
                    end
                    local obj = settingsFolder:FindFirstChild(item.key)
                    if obj and obj:IsA("BoolValue") then
                        if obj.Value ~= item.want then
                            if isDry then
                                print(string.format("[AA-AutoEvol] [DRY-RUN] AutoSell %s: %s -> %s",
                                    item.key, tostring(obj.Value), tostring(item.want)))
                                changed += 1
                            else
                                for trySet = 1, 2 do
                                    local okS = select(1, invokeRemote("toggle_setting", item.key, item.want))
                                    local dead = os.clock() + 1.5
                                    while isAlive() and not stopRequested and os.clock() < dead do
                                        if obj.Value == item.want then break end
                                        task.wait(0.1)
                                    end
                                    if okS and obj.Value ~= item.want then
                                        pcall(function() obj.Value = item.want end)
                                    end
                                    if obj.Value == item.want then
                                        changed += 1
                                        break
                                    end
                                    if trySet == 1 then task.wait(0.35) end
                                end
                                task.wait(0.15)
                            end
                        end
                    end
                end

                -- Khien bao ve sau cung: neu bat ky muc duoc bao ve (Shiny Legend / Mythic / Secret) van la true -> HUY ROLL!
                if not isDry then
                    for _, item in ipairs(MISTY_AUTOSELL_PLAN) do
                        if item.protect then
                            local obj = settingsFolder:FindFirstChild(item.key)
                            if obj and obj:IsA("BoolValue") and obj.Value == true then
                                return false, "bao ve " .. item.key .. " van dang bat"
                            end
                        end
                    end
                end
                return true, changed
            end

            -- Xa het Dawn Coin tai banner MistyVillage de lay Gold khi thieu Gold Transfer
            function StatOps.rollAllMistyForGold(isDry)
                if not Config.AutoRollMistyForGold or not IsLobby() then
                    return 0, 0, ""
                end
                local startCoins = StatOps.getDawnCoins()
                if startCoins < MISTY_COST_ONE then
                    return 0, 0, string.format("Het DawnCoin(%d)", startCoins)
                end

                SetStatus(string.format("Het Gold -> Kiem tra Auto-Sell & xa %d Dawn Coin (Misty)...", startCoins), Theme.Gold)
                local okAS, infoAS = StatOps.ensureMistyAutoSell(isDry)
                if not okAS then
                    warn("[AA-AutoEvol] Huy roll Misty vi loi Auto-Sell: " .. tostring(infoAS))
                    return 0, 0, "Huy Misty(" .. tostring(infoAS):sub(1, 30) .. ")"
                end

                if isDry then
                    print(string.format("[AA-AutoEvol] [DRY-RUN] Het Gold -> se xa het %d Dawn Coin tai %s (AutoSell cap nhat: %d muc).",
                        startCoins, MISTY_BANNER_ID, tonumber(infoAS) or 0))
                    return 0, 0, string.format("[DRY] MistyRoll(%d Dawn)", startCoins)
                end

                local goldBefore = getGoldAmount()
                local pulls = 0
                local stuckCount = 0
                local rollDelay = getRollDelaySec()
                local stopReason = ""

                while isAlive() and not stopRequested and IsLobby() and Config.AutoRollMistyForGold do
                    if not manualTrigger and not Config.Enabled then break end
                    local bal = StatOps.getDawnCoins()
                    if bal < MISTY_COST_ONE then break end

                    local mode = (bal >= MISTY_COST_TEN) and "gems10" or "gems"
                    local pullCount = (mode == "gems10") and 10 or 1
                    local okRollM, resRollM = invokeRemote("buy_from_banner", MISTY_BANNER_ID, mode)
                    if not okRollM then
                        stuckCount += 1
                        if stuckCount >= 3 then
                            stopReason = "loi:" .. tostring(resRollM):sub(1, 24)
                            SetStatus("Dung roll Misty: " .. tostring(resRollM), Theme.Gold)
                            break
                        end
                    else
                        local t0 = os.clock()
                        while isAlive() and not stopRequested and StatOps.getDawnCoins() >= bal and (os.clock() - t0) < 2.5 do
                            task.wait(0.15)
                        end
                        local afterBal = StatOps.getDawnCoins()
                        if afterBal < bal then
                            pulls += pullCount
                            StatOps.mistyPulls += pullCount
                            stuckCount = 0
                            SetStatus(string.format("Roll Misty lay Gold: +%d | Con %d Dawn | Gold: %s",
                                pulls, afterBal, fmtPearlsShort(getGoldAmount())), Theme.Gold)
                        else
                            stuckCount += 1
                            if stuckCount >= 3 then
                                stopReason = "tui day/cooldown"
                                SetStatus("Dung roll Misty: Dawn Coin khong giam (tui day/cooldown).", Theme.Gold)
                                break
                            end
                        end
                    end

                    local wEnd = os.clock() + rollDelay
                    while isAlive() and not stopRequested and os.clock() < wEnd do
                        task.wait(0.1)
                    end
                end

                if pulls > 0 then
                    task.wait(0.6) -- Cho Gold cap nhat sau luot summon cuoi
                end
                local goldGain = math.max(0, getGoldAmount() - goldBefore)
                local coinsLeft = StatOps.getDawnCoins()
                local note = string.format("MistyRoll x%d(+%s Gold | con %d Dawn%s)",
                    pulls, fmtPearlsShort(goldGain), coinsLeft,
                    stopReason ~= "" and (" | " .. stopReason) or "")
                print("[AA-AutoEvol] " .. note)
                return pulls, goldGain, note
            end

            function StatOps.hasValid(u)
                if type(u) ~= "table" or type(u.trait_stats) ~= "table" then return false end
                local ts = u.trait_stats
                return type(ts.potency_stat) == "number"
                    and type(ts.speed_stat) == "number"
                    and type(ts.range_stat) == "number"
            end

            function StatOps.copy(u)
                if not StatOps.hasValid(u) then return nil end
                return {
                    potency_stat = u.trait_stats.potency_stat,
                    speed_stat   = u.trait_stats.speed_stat,
                    range_stat   = u.trait_stats.range_stat,
                }
            end

            function StatOps.changed(beforeTs, u)
                if not beforeTs or not StatOps.hasValid(u) then return false end
                local ts = u.trait_stats
                return ts.potency_stat ~= beforeTs.potency_stat
                    or ts.speed_stat ~= beforeTs.speed_stat
                    or ts.range_stat ~= beforeTs.range_stat
            end

            function StatOps.evalLines(u)
                local res = {}
                if not StatOps.hasValid(u) then return res, false end
                local uid = u.unit_id
                for _, def in ipairs(STAT_KEYS_ORDER) do
                    local raw = u.trait_stats[def.traitKey]
                    local rk, pct = calcUnitStatRank(uid, def.traitKey, raw)
                    local ord = GRADE_ORDER[rk] or 0
                    res[def.traitKey] = {
                        traitKey = def.traitKey,
                        fuseName = def.fuseName,
                        label    = def.label,
                        raw      = raw,
                        rank     = rk,
                        pct      = pct,
                        ord      = ord,
                    }
                end
                return res, true
            end

            function StatOps.missingBelowOrd(u, minOrd)
                local eval, ok = StatOps.evalLines(u)
                local missing = {}
                if not ok then
                    for _, def in ipairs(STAT_KEYS_ORDER) do table.insert(missing, def) end
                    return missing
                end
                for _, def in ipairs(STAT_KEYS_ORDER) do
                    local info = eval[def.traitKey]
                    if not info or info.ord < minOrd then
                        table.insert(missing, def)
                    end
                end
                return missing
            end

            function StatOps.missingBelowAPlus(u)
                return StatOps.missingBelowOrd(u, TARGET_STAT_MIN_ORD)
            end

            function StatOps.hasAnyAtLeast(u, minOrd)
                local eval, ok = StatOps.evalLines(u)
                if not ok then return false end
                for _, def in ipairs(STAT_KEYS_ORDER) do
                    local info = eval[def.traitKey]
                    if info and info.ord >= minOrd then return true end
                end
                return false
            end

            function StatOps.hasProtectedTrait(u)
                if type(u) ~= "table" or type(u.traits) ~= "table" then return false end
                if traitCore and type(traitCore.unit_has_mythic_trait) == "function" then
                    local okM, isM = pcall(traitCore.unit_has_mythic_trait, u)
                    if okM and isM == true then return true end
                end
                for _, tr in pairs(u.traits) do
                    if type(tr) == "table" and tr.trait then
                        if traitCore and type(traitCore.get_trait_rarity) == "function" then
                            local okR, rar = pcall(traitCore.get_trait_rarity, tr.trait, tr.tier)
                            if okR and (rar == "Mythic" or rar == "Secret") then return true end
                        end
                        local low = string.lower(tostring(tr.trait))
                        if low:find("unique") or low:find("golden") or low:find("divine") or low:find("celestial") or low:find("reaper") then
                            return true
                        end
                    end
                end
                return false
            end

            -- KHIEN BAO VE TUYET DOI CHO PHOI TRANSFER (2B: CHI F/W/A DA EVOL, KHONG CO BAT KY DONG >= S!)
            function StatOps.isSafeEvolvedDonor(uuid, u, receiverUuid)
                if type(u) ~= "table" then return false, nil end
                if tostring(uuid) == tostring(receiverUuid) then return false, nil end
                if not EVOLVED_TARGET_SET[u.unit_id] then return false, nil end
                if protectedUuids[uuid] or findEquippedSlotOf(uuid) ~= nil then return false, nil end
                if isUnitLocked(u) or u._locked == true or u.locked == true or u.favorite == true or u._favorite == true then return false, nil end
                if u.shiny == true then return false, nil end
                if StatOps.hasProtectedTrait(u) then return false, nil end

                local eval, ok = StatOps.evalLines(u)
                if not ok then return false, nil end -- Fail-closed: khong doc duoc stat -> KHONG hien te!

                -- TUYET DOI GIU UNIT CO BAT KY 1 DONG NAO TU S TRO LEN (S=11, S+=12, SS=13, SSS=14)
                for _, def in ipairs(STAT_KEYS_ORDER) do
                    local info = eval[def.traitKey]
                    if not info or info.ord <= 0 or info.ord >= PROTECTED_MIN_ORD then
                        return false, nil
                    end
                end
                return true, eval
            end

            -- Chon phoi tot nhat (3A: uu tien S- truoc A+, gom duoc nhieu dong thieu nhat)
            function StatOps.findBestDonor(receiverUuid, missingDefs, excludeUuids)
                local owned = getOwned()
                local best = nil
                for k, u in pairs(owned) do
                    if type(u) == "table" then
                        local dUuid = tostring(u.uuid or k)
                        if not (excludeUuids and excludeUuids[dUuid]) then
                            local safe, eval = StatOps.isSafeEvolvedDonor(dUuid, u, receiverUuid)
                            if safe and eval then
                                local matched = {}
                                local score = 0
                                for _, def in ipairs(missingDefs) do
                                    local info = eval[def.traitKey]
                                    if info and info.ord >= TARGET_STAT_MIN_ORD and info.ord < PROTECTED_MIN_ORD then
                                        table.insert(matched, { def = def, info = info })
                                        if info.ord == 10 then -- S- (uu tien cao nhat - 3A)
                                            score += 1000 + (info.raw * 10)
                                        else -- A+ (ord == 9)
                                            score += 200 + (info.raw * 10)
                                        end
                                    end
                                end
                                if #matched > 0 then
                                    -- Tie-breaker: cung muc do khop thi hien te con it dong A+/S- du thua hon truoc
                                    local matchedKeys = {}
                                    for _, m in ipairs(matched) do matchedKeys[m.def.traitKey] = true end
                                    local unusedGood = 0
                                    for _, def in ipairs(STAT_KEYS_ORDER) do
                                        if not matchedKeys[def.traitKey] then
                                            local inf = eval[def.traitKey]
                                            if inf and inf.ord >= TARGET_STAT_MIN_ORD then
                                                unusedGood += (inf.ord == 10) and 3 or 1
                                            end
                                        end
                                    end
                                    score -= unusedGood * 5
                                    -- Sap xep matched: S- truoc A+ (neu thieu Gold phai cat bot dong -> giu S-!)
                                    table.sort(matched, function(a, b)
                                        if a.info.ord ~= b.info.ord then return a.info.ord > b.info.ord end
                                        return a.info.raw > b.info.raw
                                    end)
                                    if not best or score > best.score then
                                        best = {
                                            uuid    = dUuid,
                                            unitId  = u.unit_id,
                                            matched = matched,
                                            score   = score,
                                        }
                                    end
                                end
                            end
                        end
                    end
                end
                return best
            end

            -- Roll All 1 lan (co xac minh doi stat/tru Cube + chong lag)
            function StatOps.doRollAllVerified(uuid, meta)
                local curU = getOwned()[uuid]
                local cubesBefore = getItemCount(session, STAT_CUBE_ITEM_ID)
                local beforeTs = StatOps.copy(curU)
                local beforeLuck = (type(curU) == "table" and tonumber(curU.stat_luck)) or 0
                local beforeSum = formatStatsInline(curU and curU.unit_id or meta.unitId, beforeTs)
                local rollStatsEvt, rollLuckEvt, lastMsg = nil, false, ""
                local c1, c2, c3 = nil, nil, nil

                if s2c then
                    local r1 = s2c:FindFirstChild("unit_base_stats_changed")
                    if r1 and r1:IsA("RemoteEvent") then
                        c1 = r1.OnClientEvent:Connect(function(uId, newTs)
                            if tostring(uId) == tostring(uuid) and type(newTs) == "table" then rollStatsEvt = newTs end
                        end)
                    end
                    local r2 = s2c:FindFirstChild("unit_stat_luck_changed")
                    if r2 and r2:IsA("RemoteEvent") then
                        c2 = r2.OnClientEvent:Connect(function(uId)
                            if tostring(uId) == tostring(uuid) then rollLuckEvt = true end
                        end)
                    end
                    local r3 = s2c:FindFirstChild("show_message")
                    if r3 and r3:IsA("RemoteEvent") then
                        c3 = r3.OnClientEvent:Connect(function(msgTxt)
                            if msgTxt ~= nil and tostring(msgTxt) ~= "" then lastMsg = tostring(msgTxt) end
                        end)
                    end
                end

                local okDone = false
                for rollTry = 1, 2 do
                    if not isAlive() or stopRequested then break end
                    if rollTry > 1 then
                        local preU = getOwned()[uuid]
                        local preC = getItemCount(session, STAT_CUBE_ITEM_ID)
                        local preL = (type(preU) == "table" and tonumber(preU.stat_luck)) or beforeLuck
                        if rollStatsEvt ~= nil or rollLuckEvt or StatOps.changed(beforeTs, preU) or preC < cubesBefore or preL < beforeLuck then
                            okDone = true
                        end
                    end
                    if not okDone then
                        rollStatsEvt = nil; rollLuckEvt = false; lastMsg = ""
                        SetStatus(string.format("Roll All %s%s...", meta.name, rollTry > 1 and " (#2)" or ""), Theme.Accent)
                        local okR, resR = invokeRemote("reroll_base_stats_all", uuid)
                        if not okR then
                            lastMsg = tostring(resR)
                        else
                            local dead = os.clock() + 3.5
                            while isAlive() and not stopRequested and os.clock() < dead do
                                local cU = getOwned()[uuid]
                                local cC = getItemCount(session, STAT_CUBE_ITEM_ID)
                                local cL = (type(cU) == "table" and tonumber(cU.stat_luck)) or beforeLuck
                                if rollStatsEvt ~= nil or rollLuckEvt or StatOps.changed(beforeTs, cU) or cC < cubesBefore or cL < beforeLuck then
                                    okDone = true
                                    break
                                end
                                task.wait(0.15)
                            end
                        end
                    end
                    if okDone then break elseif rollTry == 1 then task.wait(0.9) end
                end

                if c1 then pcall(function() c1:Disconnect() end) end
                if c2 then pcall(function() c2:Disconnect() end) end
                if c3 then pcall(function() c3:Disconnect() end) end

                if okDone then
                    task.wait(0.35)
                    local afterU = getOwned()[uuid]
                    local afterTs = rollStatsEvt or StatOps.copy(afterU)
                    local afterSum = formatStatsInline(afterU and afterU.unit_id or meta.unitId, afterTs)
                    return true, string.format("RollAll(`%s`->`%s`)", beforeSum, afterSum)
                end
                return false, (lastMsg ~= "" and lastMsg or "server khong doi stat")
            end

            -- Roll 1 Stat (Perfect Stat Cube: reroll_base_stats_specific) chi roll dong < A- (giu >= A- de Transfer!)
            function StatOps.doRollSpecificVerified(uuid, meta, def)
                local curU = getOwned()[uuid]
                local evalNow = select(1, StatOps.evalLines(curU))
                if evalNow[def.traitKey] and evalNow[def.traitKey].ord >= PERF_ROLL_STOP_ORD then
                    return true, "already_ok"
                end
                local cubesBefore = getItemCount(session, SPECIFIC_CUBE_ITEM_ID)
                if cubesBefore < 1 then return false, "no_specific_cube" end

                local beforeVal = (type(curU) == "table" and type(curU.trait_stats) == "table") and curU.trait_stats[def.traitKey] or nil
                local beforeLuck = (type(curU) == "table" and tonumber(curU.stat_luck)) or 0
                local evtSeen, luckSeen, lastMsg = false, false, ""
                local c1, c2, c3 = nil, nil, nil

                if s2c then
                    local r1 = s2c:FindFirstChild("unit_base_stats_changed")
                    if r1 and r1:IsA("RemoteEvent") then
                        c1 = r1.OnClientEvent:Connect(function(uId, newTs)
                            if tostring(uId) == tostring(uuid) and type(newTs) == "table" then evtSeen = true end
                        end)
                    end
                    local r2 = s2c:FindFirstChild("unit_stat_luck_changed")
                    if r2 and r2:IsA("RemoteEvent") then
                        c2 = r2.OnClientEvent:Connect(function(uId)
                            if tostring(uId) == tostring(uuid) then luckSeen = true end
                        end)
                    end
                    local r3 = s2c:FindFirstChild("show_message")
                    if r3 and r3:IsA("RemoteEvent") then
                        c3 = r3.OnClientEvent:Connect(function(msgTxt)
                            if msgTxt ~= nil and tostring(msgTxt) ~= "" then lastMsg = tostring(msgTxt) end
                        end)
                    end
                end

                local okDone = false
                for rTry = 1, 2 do
                    if not isAlive() or stopRequested then break end
                    if rTry > 1 then
                        local pU = getOwned()[uuid]
                        local pV = (type(pU) == "table" and type(pU.trait_stats) == "table") and pU.trait_stats[def.traitKey] or nil
                        local pC = getItemCount(session, SPECIFIC_CUBE_ITEM_ID)
                        local pL = (type(pU) == "table" and tonumber(pU.stat_luck)) or beforeLuck
                        if evtSeen or luckSeen or pV ~= beforeVal or pC < cubesBefore or pL < beforeLuck then
                            okDone = true
                        end
                    end
                    if not okDone then
                        evtSeen = false; luckSeen = false; lastMsg = ""
                        local okR, resR = invokeRemote("reroll_base_stats_specific", uuid, def.traitKey)
                        if not okR then
                            lastMsg = tostring(resR)
                        else
                            local dead = os.clock() + 3.2
                            while isAlive() and not stopRequested and os.clock() < dead do
                                local cU = getOwned()[uuid]
                                local cV = (type(cU) == "table" and type(cU.trait_stats) == "table") and cU.trait_stats[def.traitKey] or nil
                                local cC = getItemCount(session, SPECIFIC_CUBE_ITEM_ID)
                                local cL = (type(cU) == "table" and tonumber(cU.stat_luck)) or beforeLuck
                                if evtSeen or luckSeen or cV ~= beforeVal or cC < cubesBefore or cL < beforeLuck then
                                    okDone = true
                                    break
                                end
                                task.wait(0.12)
                            end
                        end
                    end
                    if okDone then break elseif rTry == 1 then task.wait(1.0) end
                end

                if c1 then pcall(function() c1:Disconnect() end) end
                if c2 then pcall(function() c2:Disconnect() end) end
                if c3 then pcall(function() c3:Disconnect() end) end

                if okDone then
                    task.wait(0.55)
                    return true, "ok"
                end
                return false, (lastMsg ~= "" and lastMsg or "specific_roll_unverified")
            end

            -- Transfer Potential (unit_fuse_stats) tu phoi F/W/A da Evol -> Receiver chua Evol
            function StatOps.doTransferVerified(donorUuid, receiverUuid, fuseLines)
                -- Kiem tra lai khien bao ve ngay truoc khi goi remote (KHONG BAO GIO bo qua!)
                local curDonor = getOwned()[donorUuid]
                local safeNow = select(1, StatOps.isSafeEvolvedDonor(donorUuid, curDonor, receiverUuid))
                if not safeNow then
                    return false, "donor_failed_safety_guard", nil
                end

                local curRec = getOwned()[receiverUuid]
                local recEval = select(1, StatOps.evalLines(curRec))
                local toFuse = {}
                local toReceive = {}
                for _, item in ipairs(fuseLines) do
                    local rInfo = recEval and recEval[item.def.traitKey]
                    -- Khong bao gio transfer de len dong da >= A+ (dac biet S/S+/SS/SSS!) tren receiver
                    if not rInfo or rInfo.ord < TARGET_STAT_MIN_ORD then
                        toFuse[item.def.fuseName] = true
                    end
                end
                if next(toFuse) == nil then
                    return false, "empty_fuse_lines", nil
                end
                for _, def in ipairs(STAT_KEYS_ORDER) do
                    if not toFuse[def.fuseName] then
                        toReceive[def.fuseName] = true
                    end
                end

                local fuseResult, statsUpdated, lastMsg = nil, false, ""
                local c1, c2, c3 = nil, nil, nil
                if s2c then
                    local r1 = s2c:FindFirstChild("show_unit_result_on_stat_fuse_ui")
                    if r1 and r1:IsA("RemoteEvent") then
                        c1 = r1.OnClientEvent:Connect(function(recId, resTbl)
                            if tostring(recId) == tostring(receiverUuid) then
                                fuseResult = (type(resTbl) == "table") and resTbl or {}
                            end
                        end)
                    end
                    local r2 = s2c:FindFirstChild("unit_base_stats_changed")
                    if r2 and r2:IsA("RemoteEvent") then
                        c2 = r2.OnClientEvent:Connect(function(uId)
                            if tostring(uId) == tostring(receiverUuid) then statsUpdated = true end
                        end)
                    end
                    local r3 = s2c:FindFirstChild("show_message")
                    if r3 and r3:IsA("RemoteEvent") then
                        c3 = r3.OnClientEvent:Connect(function(msgTxt)
                            if msgTxt ~= nil and tostring(msgTxt) ~= "" then lastMsg = tostring(msgTxt) end
                        end)
                    end
                end

                local okF, resF = invokeRemote("unit_fuse_stats", donorUuid, receiverUuid, toFuse, toReceive)
                local confirmed = false
                if okF then
                    local dead = os.clock() + 4.5
                    while isAlive() and not stopRequested and os.clock() < dead do
                        if fuseResult ~= nil or getOwned()[donorUuid] == nil or statsUpdated then
                            confirmed = true
                            break
                        end
                        task.wait(0.15)
                    end
                else
                    lastMsg = tostring(resF)
                end

                if c1 then pcall(function() c1:Disconnect() end) end
                if c2 then pcall(function() c2:Disconnect() end) end
                if c3 then pcall(function() c3:Disconnect() end) end

                if confirmed then
                    task.wait(0.45)
                    return true, "ok", fuseResult
                end
                return false, (lastMsg ~= "" and lastMsg or "transfer_unconfirmed"), nil
            end

            for _, entry in ipairs(readyQueue) do
                if not isAlive() or stopRequested then break end
                local uuid = entry.uuid
                local meta = entry.meta
                local uObj = getOwned()[uuid]
                if type(uObj) == "table" and uObj.unit_id == meta.unitId then
                    local srvReady = dry and true or isServerEvolveReady(uuid)
                    if not dry and not srvReady then
                        task.wait(0.5)
                        srvReady = isServerEvolveReady(uuid)
                    end

                    if not srvReady then
                        SetStatus(string.format("Server bao %s chua san sang evol -> bo qua.", meta.name), Theme.Gold)
                    elseif _ROOT_ENV.__AA_EVOL_INFLIGHT[uuid] and (os.clock() - _ROOT_ENV.__AA_EVOL_INFLIGHT[uuid]) < 60 then
                        print("[AA-AutoEvol] Bo qua " .. meta.name .. " (" .. uuid .. ") vi dang co luong khac xu ly.")
                    else
                        _ROOT_ENV.__AA_EVOL_INFLIGHT[uuid] = os.clock()
                        local prepNotes = {}
                        local beforePrepSum = formatStatsInline(uObj.unit_id or meta.unitId, uObj.trait_stats)
                        local blockedByGold = false

                        -- === BUOC 1A: ROLL ALL 1 LAN (CHI KHI CA 3 DONG DEU < A+ VA CON STAT CUBE; 4A: HET CUBE THI BO QUA SANG BUOC SAU) ===
                        local alreadyHasAPlus = StatOps.hasAnyAtLeast(uObj, TARGET_STAT_MIN_ORD)
                        local cubesAllNow = getItemCount(session, STAT_CUBE_ITEM_ID)
                        if Config.AutoRollBeforeEvol and not alreadyHasAPlus and cubesAllNow >= 1 then
                            if dry then
                                table.insert(prepNotes, "[DRY] RollAll x1")
                                print(string.format("[AA-AutoEvol] [DRY-RUN] %s (%s): 3 dong < A+ -> se Roll All 1 lan (con %d Cube).",
                                    meta.name, beforePrepSum, cubesAllNow))
                            else
                                local okRA, msgRA = StatOps.doRollAllVerified(uuid, meta)
                                if okRA then
                                    table.insert(prepNotes, msgRA)
                                else
                                    table.insert(prepNotes, "RollAll loi(" .. tostring(msgRA) .. ")")
                                    warn("[AA-AutoEvol] Roll All khong xac nhan cho " .. meta.name .. ": " .. tostring(msgRA))
                                end
                                uObj = getOwned()[uuid] or uObj
                            end
                        elseif alreadyHasAPlus then
                            table.insert(prepNotes, "Giu stat san(`" .. beforePrepSum .. "`)")
                        elseif Config.AutoRollBeforeEvol and cubesAllNow < 1 then
                            table.insert(prepNotes, "Het CubeAll(0)")
                        end

                        -- === BUOC 1B: ROLL 1 STAT (PERF CUBE) CHI CHO DONG < A- (TU A- TRO LEN BO QUA DE TRANSFER!) ===
                        local specUsedForUnit = 0
                        if Config.AutoRollSpecific and not stopRequested and isAlive() then
                            local needPerf = StatOps.missingBelowOrd(uObj, PERF_ROLL_STOP_ORD)
                            if #needPerf > 0 then
                                local specAvail = getItemCount(session, SPECIFIC_CUBE_ITEM_ID)
                                if dry then
                                    local missNames = {}
                                    for _, d in ipairs(needPerf) do table.insert(missNames, d.label) end
                                    print(string.format("[AA-AutoEvol] [DRY-RUN] %s co dong < A- o [%s] | Perf Cubes: %d",
                                        meta.name, table.concat(missNames, ","), specAvail))
                                    if specAvail > 0 then
                                        table.insert(prepNotes, "[DRY] PerfCube(" .. table.concat(missNames, ",") .. ")")
                                    end
                                else
                                    local specFailStreak = 0
                                    local lastSpecErr = ""
                                    local rolledLabels, rolledSeen = {}, {}
                                    for _, def in ipairs(needPerf) do
                                        while isAlive() and not stopRequested do
                                            uObj = getOwned()[uuid] or uObj
                                            local curEval = select(1, StatOps.evalLines(uObj))
                                            local lineInfo = curEval[def.traitKey]
                                            if lineInfo and lineInfo.ord >= PERF_ROLL_STOP_ORD then
                                                break -- Da len >= A- (A-/A/A+/S-/S/S+/SS/SSS) -> DUNG PERF CUBE, DE TRANSFER!
                                            end
                                            local spLeft = getItemCount(session, SPECIFIC_CUBE_ITEM_ID)
                                            if spLeft < 1 then break end
                                            SetStatus(string.format("Perf Cube [%s] %s (hien %s | con %d Perf)...",
                                                def.label, meta.name, lineInfo and lineInfo.rank or "?", spLeft), Theme.Accent)
                                            local okSp, msgSp = StatOps.doRollSpecificVerified(uuid, meta, def)
                                            if okSp then
                                                if msgSp == "ok" then
                                                    specUsedForUnit += 1
                                                    totalSpecUsed += 1
                                                    if not rolledSeen[def.label] then
                                                        rolledSeen[def.label] = true
                                                        table.insert(rolledLabels, def.label)
                                                    end
                                                end
                                                specFailStreak = 0
                                            else
                                                specFailStreak += 1
                                                lastSpecErr = tostring(msgSp)
                                                warn("[AA-AutoEvol] Perf Cube [" .. def.label .. "] loi: " .. lastSpecErr)
                                                if specFailStreak >= 3 then break end
                                                task.wait(1.2)
                                            end
                                        end
                                        if getItemCount(session, SPECIFIC_CUBE_ITEM_ID) < 1 or specFailStreak >= 3 then
                                            break
                                        end
                                    end
                                    local spAfter = getItemCount(session, SPECIFIC_CUBE_ITEM_ID)
                                    if specUsedForUnit > 0 then
                                        uObj = getOwned()[uuid] or uObj
                                        local errSuffix = (specFailStreak >= 3 and lastSpecErr ~= "") and (" | loi:" .. lastSpecErr:sub(1, 30)) or ""
                                        table.insert(prepNotes, string.format("PerfCube x%d[%s](`%s` | con %d Perf%s)",
                                            specUsedForUnit,
                                            table.concat(rolledLabels, ","),
                                            formatStatsInline(uObj.unit_id or meta.unitId, uObj.trait_stats),
                                            spAfter,
                                            errSuffix))
                                    elseif specAvail < 1 then
                                        table.insert(prepNotes, "Het PerfCube(0)")
                                    elseif specFailStreak >= 3 and lastSpecErr ~= "" then
                                        table.insert(prepNotes, "PerfCube loi(" .. lastSpecErr:sub(1, 35) .. ")")
                                    end
                                end
                            end
                        end

                        -- === BUOC 1C: HET CUC PERF CUBE MA VAN CON < A+ -> TRANSFER TU PHOI F/W/A DA EVOL (2B + 3A) ===
                        local tfTries, tfHits = 0, 0
                        local goldBlockNote = nil
                        if Config.AutoTransferStat and not stopRequested and isAlive() then
                            uObj = getOwned()[uuid] or uObj
                            local triedDonors = {}
                            for _ = 1, 40 do
                                if not isAlive() or stopRequested then break end
                                uObj = getOwned()[uuid] or uObj
                                local missingNow = StatOps.missingBelowAPlus(uObj)
                                if #missingNow == 0 then break end

                                local donor = StatOps.findBestDonor(uuid, missingNow, triedDonors)
                                if not donor then break end -- Het phoi F/W/A hop le!

                                local goldNow = getGoldAmount()
                                local needGoldForDonor = math.max(1, #donor.matched) * TRANSFER_GOLD_PER_LINE
                                if goldNow < needGoldForDonor and Config.AutoRollMistyForGold and not StatOps.mistyTried then
                                    local dawnNow = StatOps.getDawnCoins()
                                    if dawnNow >= MISTY_COST_ONE then
                                        StatOps.mistyTried = true
                                        local _, _, mNote = StatOps.rollAllMistyForGold(dry)
                                        if mNote and mNote ~= "" then
                                            table.insert(prepNotes, mNote)
                                        end
                                        goldNow = getGoldAmount()
                                    elseif goldNow < TRANSFER_GOLD_PER_LINE then
                                        StatOps.mistyTried = true
                                        table.insert(prepNotes, string.format("Het DawnCoin(%d)", dawnNow))
                                    end
                                end

                                if goldNow < TRANSFER_GOLD_PER_LINE then
                                    -- Het ca Gold lan Dawn Coin -> giu fallback Evol binh thuong!
                                    blockedByGold = true
                                    goldBlockNote = string.format("Thieu Gold(%d) -> Evol bth", goldNow)
                                    SetStatus(string.format("%s: Co phoi Transfer nhung thieu Gold (%d/%d) -> Evol bth!",
                                        meta.name, goldNow, TRANSFER_GOLD_PER_LINE), Theme.Gold)
                                    break
                                end

                                local maxLinesByGold = math.max(1, math.floor(goldNow / TRANSFER_GOLD_PER_LINE))
                                local fuseLines = {}
                                local lineDesc = {}
                                for i = 1, math.min(#donor.matched, maxLinesByGold) do
                                    local m = donor.matched[i]
                                    table.insert(fuseLines, m)
                                    table.insert(lineDesc, m.def.label .. ":" .. m.info.rank)
                                end

                                if dry then
                                    print(string.format("[AA-AutoEvol] [DRY-RUN] Se Transfer [%s] tu phoi %s (%s) -> %s (ton %d Gold, hien %d Gold).",
                                        table.concat(lineDesc, ","), donor.unitId, donor.uuid, meta.name, #fuseLines * TRANSFER_GOLD_PER_LINE, goldNow))
                                    table.insert(prepNotes, "[DRY] Transfer(" .. table.concat(lineDesc, ",") .. ")")
                                    break
                                end

                                triedDonors[donor.uuid] = true
                                local donorObjSnap = getOwned()[donor.uuid]
                                local donorNameDisp = getEvolvedDisplayName(donor.unitId)
                                local donorStatsSnap = formatStatsInline(donor.unitId, donorObjSnap and donorObjSnap.trait_stats)
                                local recEvalBefore = select(1, StatOps.evalLines(uObj))
                                local recStatsBefore = formatStatsInline(uObj.unit_id or meta.unitId, uObj.trait_stats)
                                local goldCostTf = #fuseLines * TRANSFER_GOLD_PER_LINE

                                SetStatus(string.format("Transfer [%s] -> %s (%dk Gold)...",
                                    table.concat(lineDesc, ","), meta.name, goldCostTf / 1000), Theme.Accent)

                                local okTf, msgTf, resTbl = StatOps.doTransferVerified(donor.uuid, uuid, fuseLines)
                                if not okTf and tostring(msgTf):lower():find("equip") and findEquippedSlotOf(uuid) then
                                    -- Neu server tu choi vi receiver dang trang bi -> thao ra thu lai 1 lan
                                    unequipVerified(findEquippedSlotOf(uuid), uuid)
                                    okTf, msgTf, resTbl = StatOps.doTransferVerified(donor.uuid, uuid, fuseLines)
                                end

                                if okTf then
                                    tfTries += 1
                                    totalTransfers += 1
                                    local afterTfU = getOwned()[uuid] or uObj
                                    local recEvalAfter = select(1, StatOps.evalLines(afterTfU))
                                    local recStatsAfter = formatStatsInline(afterTfU.unit_id or meta.unitId, afterTfU.trait_stats)

                                    local lineHits = 0
                                    local detailLines = {}
                                    for _, m in ipairs(fuseLines) do
                                        local bInfo = recEvalBefore and recEvalBefore[m.def.traitKey]
                                        local aInfo = recEvalAfter and recEvalAfter[m.def.traitKey]
                                        local won
                                        if type(resTbl) == "table" and resTbl[m.def.fuseName] ~= nil then
                                            won = (resTbl[m.def.fuseName] == true)
                                        elseif bInfo and aInfo then
                                            won = (aInfo.raw ~= bInfo.raw and aInfo.ord >= TARGET_STAT_MIN_ORD)
                                        else
                                            won = false
                                        end
                                        if won then
                                            lineHits += 1
                                            tfHits += 1
                                        end
                                        local bRk = bInfo and bInfo.rank or "?"
                                        local aRk = aInfo and aInfo.rank or "?"
                                        table.insert(detailLines, string.format(
                                            "- **%s**: phoi **%s** (`%s`) | `%s` -> `%s` — %s",
                                            m.def.label, m.info.rank, fmtPct(m.info.pct), bRk, aRk,
                                            won and "✅ **THANH CONG**" or "❌ **THAT BAI**"
                                        ))
                                    end

                                    print(string.format("[AA-AutoEvol] Transfer #%d (%s -> %s: %s) | %d/%d OK",
                                        tfTries, donorNameDisp, meta.name, table.concat(lineDesc, ","), lineHits, #fuseLines))

                                    local okWhT, errWhT = sendTransferWebhook({
                                        donorName    = donorNameDisp,
                                        donorStats   = donorStatsSnap,
                                        receiverName = meta.name,
                                        recBefore    = recStatsBefore,
                                        recAfter     = recStatsAfter,
                                        linesText    = table.concat(detailLines, "\n"),
                                        hitCount     = lineHits,
                                        totalCount   = #fuseLines,
                                        goldCost     = goldCostTf,
                                        goldLeft     = getGoldAmount(),
                                    })
                                    if not okWhT then
                                        whFailCount += 1
                                        lastWhErr = tostring(errWhT)
                                    end
                                else
                                    warn("[AA-AutoEvol] Transfer that bai (" .. tostring(msgTf) .. ") -> thu phoi khac/dung.")
                                    if tostring(msgTf):lower():find("gold") then
                                        if Config.AutoRollMistyForGold and not StatOps.mistyTried and StatOps.getDawnCoins() >= MISTY_COST_ONE then
                                            StatOps.mistyTried = true
                                            local _, _, mNote = StatOps.rollAllMistyForGold(dry)
                                            if mNote and mNote ~= "" then
                                                table.insert(prepNotes, mNote)
                                            end
                                            if getGoldAmount() >= TRANSFER_GOLD_PER_LINE then
                                                triedDonors[donor.uuid] = nil
                                            else
                                                blockedByGold = true
                                                goldBlockNote = string.format("Thieu Gold(%d) -> Evol bth", getGoldAmount())
                                                break
                                            end
                                        else
                                            blockedByGold = true
                                            goldBlockNote = "Thieu Gold -> Evol bth"
                                            break
                                        end
                                    end
                                end
                            end
                            if tfTries > 0 then
                                uObj = getOwned()[uuid] or uObj
                                table.insert(prepNotes, string.format("Transfer %d/%d OK(`%s`)",
                                    tfHits, tfTries, formatStatsInline(uObj.unit_id or meta.unitId, uObj.trait_stats)))
                            end
                            if goldBlockNote then
                                table.insert(prepNotes, goldBlockNote)
                            end
                        end

                        -- === BUOC 1D: CONG QUYET DINH EVOL ===
                        uObj = getOwned()[uuid] or uObj
                        local finalMissing = StatOps.missingBelowAPlus(uObj)
                        local canEvolve = (#finalMissing == 0) or blockedByGold

                        if not canEvolve then
                            skippedIncomplete += 1
                            local missTags = {}
                            for _, d in ipairs(finalMissing) do table.insert(missTags, d.label) end
                            SetStatus(string.format("Bo qua Evol %s (%s): Thieu A+ o [%s] (het Perfect Cube & phoi)!",
                                meta.name, formatStatsInline(uObj.unit_id or meta.unitId, uObj.trait_stats), table.concat(missTags, ",")), Theme.Gold)
                            _ROOT_ENV.__AA_EVOL_INFLIGHT[uuid] = nil
                        else
                            -- Chi mua do Evol (5,000 Pearls) SAU KHI da du dieu kien Evol!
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

                            local rollInfoText = (#prepNotes > 0) and table.concat(prepNotes, " -> ") or ("Stat truoc Evol: `" .. formatStatsInline(uObj.unit_id or meta.unitId, uObj.trait_stats) .. "`")

                            if hasItem and dry then
                                print(string.format("[AA-AutoEvol] [DRY-RUN] DU DIEU KIEN EVOL %s (%s) | %s", meta.name, uuid, rollInfoText))
                                _ROOT_ENV.__AA_EVOL_INFLIGHT[uuid] = nil
                            elseif hasItem and isAlive() and not stopRequested then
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
                                        local sameU = ownedNow[uuid]
                                        if type(sameU) == "table" and sameU.unit_id == meta.evolvedId then
                                            evolvedOk = true
                                            evolvedUuid = tostring(sameU.uuid or uuid)
                                            evolvedObj = sameU
                                            break
                                        end
                                        if type(capturedAdded) == "table" and capturedAdded.unit_id == meta.evolvedId then
                                            local cid = tostring(capturedAdded.uuid or "")
                                            evolvedOk = true
                                            evolvedUuid = (cid ~= "" and cid) or nil
                                            evolvedObj = (evolvedUuid and ownedNow[evolvedUuid]) or capturedAdded
                                            break
                                        end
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
                                        local tsDead = os.clock() + 2.0
                                        task.wait(0.4)
                                        while isAlive() and os.clock() < tsDead do
                                            local freshU = evolvedUuid and getOwned()[evolvedUuid] or nil
                                            if type(freshU) == "table" then evolvedObj = freshU end
                                            if not StatOps.hasValid(evolvedObj) and evolvedUuid and type(capturedBaseStats[evolvedUuid]) == "table" then
                                                evolvedObj.trait_stats = capturedBaseStats[evolvedUuid]
                                            end
                                            if StatOps.hasValid(evolvedObj) then break end
                                            task.wait(0.15)
                                        end
                                        if evolvedUuid and type(capturedBaseStats[evolvedUuid]) == "table" then
                                            local freshFinal = getOwned()[evolvedUuid]
                                            if type(freshFinal) == "table" and StatOps.hasValid(freshFinal) then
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
                                                getItemCount(session, SPECIFIC_CUBE_ITEM_ID),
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
                                        else
                                            SetStatus("Het gio cho Evol " .. meta.name .. " (server khong phan hoi).", Theme.Gold)
                                        end
                                    end
                                else
                                    SetStatus("Loi Evol " .. meta.name .. ": " .. tostring(resEv), Theme.Red)
                                end

                                if addedConn then pcall(function() addedConn:Disconnect() end) end
                                if statsConn then pcall(function() statsConn:Disconnect() end) end
                                _ROOT_ENV.__AA_EVOL_INFLIGHT[uuid] = nil
                            else
                                _ROOT_ENV.__AA_EVOL_INFLIGHT[uuid] = nil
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
            local specNow = getItemCount(session, SPECIFIC_CUBE_ITEM_ID)
            local pearlsEnd = getSummerPearls()
            local rollTag = rolledPulls > 0 and (" | Roll:" .. tostring(rolledPulls)) or ""
            local extraTag = ""
            if totalSpecUsed > 0 then extraTag = extraTag .. " | R1:" .. tostring(totalSpecUsed) end
            if totalTransfers > 0 then extraTag = extraTag .. " | TF:" .. tostring(totalTransfers) end
            if StatOps.mistyPulls > 0 then extraTag = extraTag .. " | Misty:" .. tostring(StatOps.mistyPulls) end
            local whTag = ""
            if whFailCount > 0 then
                whTag = " | WH LOI:" .. tostring(whFailCount) .. " (" .. lastWhErr:sub(1, 32) .. ")"
            elseif Config.SendWebhook and not whConfigured then
                whTag = " | CHUA CO WEBHOOK"
            end
            local summary = string.format(
                "%s Evol:%d%s%s | C:%d/%d | P:%s | %s%s%s",
                stopRequested and "Da dung!" or "Xong!",
                evolvedCount,
                rollTag,
                extraTag,
                cubesNow,
                specNow,
                fmtPearlsShort(pearlsEnd),
                #slotParts > 0 and table.concat(slotParts, " ") or "Het unit chua evol",
                skippedIncomplete > 0 and (" | Bo qua " .. skippedIncomplete .. " (<A+)") or "",
                whTag
            )
            SetStatus(summary, (whFailCount > 0 and Theme.Red) or ((stopRequested or (Config.SendWebhook and not whConfigured)) and Theme.Gold) or Theme.Green)
        end, debug.traceback)

        if not okExec then
            warn("[AA-AutoEvol] Loi: " .. tostring(errExec))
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
