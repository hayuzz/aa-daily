--// =========================================================================
--// Anime Adventures - Daily Quest Companion v2.3 (Chay song song voi Nousigi)
--// - Cho game load XONG HOAN TOAN (het LoadingScreen + xong session + QuestsUI)
--// - Luu file rieng cho TUNG ACC + TUNG NGAY (AA_DailyCompanion/Daily_<acc>_<YYYY-MM-DD>.json)
--//   + Khop chuan chu ky 24h last_daily_quest_time cua game -> da xong hom nay se
--//     BO QUA NGAY 0s, KHONG BAO GIO TP NHAM DI CHALLENGE NUA!
--// - Tu lam nv Daily + Auto Nhap Code (Join Group + Favorite) + Misty Day + Tam tat Nousigi
--// =========================================================================

if getgenv and getgenv().AA_DailyCompanion_Gui then
    pcall(function() getgenv().AA_DailyCompanion_Gui:Destroy() end)
end

if not game:IsLoaded() then game.Loaded:Wait() end

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local UIS = game:GetService("UserInputService")
local CoreGui = game:GetService("CoreGui")
local GuiService = game:GetService("GuiService")
local GroupService = game:GetService("GroupService")
local VIM = game:GetService("VirtualInputManager")

local LocalPlayer = Players.LocalPlayer or Players:GetPropertyChangedSignal("LocalPlayer"):Wait() or Players.LocalPlayer

--// Config Persistence (Luu rieng cho TUNG ACC + TUNG NGAY!)
local LOBBY_PLACE_ID = 8304191830
local DAILY_RESET_SECONDS = 86400
local DAILY_DIR = "AA_DailyCompanion"
local CONFIG_FILE = "AA_DailyCompanion_" .. tostring(LocalPlayer.Name) .. ".json"
local BANNERS = { "EventClover", "Summer2026", "MistyVillage" }
local LOBBY_DELAYS = { 2.0, 3.0, 4.0, 5.0 }
local REDEEM_CODES = {
    "MATCHMAKINGFIX1226",
    "SORRY4SHUTDOWN",
    "NIGHTMAREARENA",
    "SWORDSMITH",
    "HEAVENSSTADIUM",
}

local function GetVNDateStr(ts)
    return os.date("!%Y-%m-%d", (ts or os.time()) + 7 * 3600)
end

local function GetVNDateTimeStr(ts)
    return os.date("!%Y-%m-%d %H:%M:%S", (ts or os.time()) + 7 * 3600)
end

local function EnsureDailyFolder()
    if type(makefolder) == "function" then
        pcall(function()
            if type(isfolder) ~= "function" or not isfolder(DAILY_DIR) then
                makefolder(DAILY_DIR)
            end
        end)
    end
end

local function GetDailyRecordPath(dateStr)
    local d = tostring(dateStr or GetVNDateStr())
    local fname = ("Daily_%s_%s.json"):format(tostring(LocalPlayer.Name), d)
    if type(isfolder) == "function" and isfolder(DAILY_DIR) then
        return DAILY_DIR .. "/" .. fname
    end
    return "AA_" .. fname
end

local Config = {
    Enabled = true, -- Acc nao khong muon chay thi gat tat tren UI -> chi luu rieng cho acc do
    PauseNousigiJoiners = true, -- Tu dong bat "Disable Auto Joiners" cua Nousigi trong luc lam Code/Daily -> xong tu tat lai!
    AutoRedeemCodes = true, -- Tu dong nhap danh sach code (tu dong y Join Group + Favorite, bo qua code da nhap)
    AutoMistyDayForCode = true, -- Gap loi "Clear the Misty Village Day Stage" -> tu join Matchmaking swordsmith_day cho Nousigi clear
    AutoSummonDaily = true,
    AutoChallengeSolo = true,
    AutoClaimDaily = true,
    UseDailyChallengeFallback = false,
    SummonBanner = "EventClover", -- EventClover (50 Gems) | Summer2026 (150 Pearls) | MistyVillage (50 Dawn)
    LobbyDelay = 3.0, -- Cho them sau khi GAME DA LOAD XONG (het Loading + co session) de packet dong bo du!
    RedeemedCodes = {}, -- Luu rieng tung acc nhung code da nhap / het han de khong spam lai
    NousigiPausedByUs = false, -- Co luu dia de phuc hoi chac chan "Disable Auto Joiners = false" ke ca sau khi TP/Crash!
    DailyState = { -- Ban sao nhanh cua trang thai ngay hien tai (dong bo voi file Daily_<acc>_<YYYY-MM-DD>.json)
        date = "",
        cycleTime = 0,
        expiresAt = 0,
        challengeDone = false,
        summonDone = false,
        allDailyDone = false,
        claimedTotal = 0,
        updatedAt = "",
    },
}

EnsureDailyFolder()

pcall(function()
    if isfile and isfile(CONFIG_FILE) then
        local saved = HttpService:JSONDecode(readfile(CONFIG_FILE))
        if type(saved) == "table" then
            for k, v in pairs(saved) do
                if k == "RedeemedCodes" and type(v) == "table" then
                    for ck, cv in pairs(v) do
                        if cv == true then Config.RedeemedCodes[tostring(ck):upper()] = true end
                    end
                elseif k == "DailyState" and type(v) == "table" then
                    for dk, dv in pairs(v) do
                        if Config.DailyState[dk] ~= nil then
                            Config.DailyState[dk] = dv
                        end
                    end
                elseif Config[k] ~= nil then
                    Config[k] = v
                end
            end
        end
    end
end)

local function SaveConfig()
    pcall(function()
        if writefile then
            writefile(CONFIG_FILE, HttpService:JSONEncode(Config))
        end
    end)
end

local function MakeFreshDayRecord(dateStr, cycleTime)
    local ct = tonumber(cycleTime) or 0
    return {
        account = tostring(LocalPlayer.Name),
        date = tostring(dateStr or GetVNDateStr()),
        cycleTime = ct,
        expiresAt = (ct > 0) and (ct + DAILY_RESET_SECONDS) or 0,
        challengeDone = false,
        summonDone = false,
        allDailyDone = false,
        claimedTotal = 0,
        remaining = {},
        redeemedCodes = {},
        updatedAt = GetVNDateTimeStr(),
    }
end

local function LoadTodayDailyRecord()
    local today = GetVNDateStr()
    local rec = nil
    pcall(function()
        local p = GetDailyRecordPath(today)
        if isfile and isfile(p) then
            local decoded = HttpService:JSONDecode(readfile(p))
            if type(decoded) == "table" then
                rec = decoded
            end
        end
    end)

    -- Neu chua co file cua ngay hom nay nhung Config.DailyState van con han chu ky 24h cua game (VD: vua qua 00:00 VN nhung AA chua reset 24h)
    if not rec and type(Config.DailyState) == "table" then
        local ds = Config.DailyState
        local exp = tonumber(ds.expiresAt) or 0
        if (exp > 0 and os.time() < (exp - 15)) or (ds.date == today and today ~= "") then
            rec = MakeFreshDayRecord(ds.date ~= "" and ds.date or today, ds.cycleTime)
            rec.expiresAt = exp
            rec.challengeDone = ds.challengeDone == true
            rec.summonDone = ds.summonDone == true
            rec.allDailyDone = ds.allDailyDone == true
            rec.claimedTotal = tonumber(ds.claimedTotal) or 0
            rec.updatedAt = tostring(ds.updatedAt or "")
        end
    end

    if not rec then
        rec = MakeFreshDayRecord(today, 0)
    end
    return rec
end

local function IsDayRecordActiveForCycle(rec, liveCycleTime)
    if type(rec) ~= "table" then return false end
    local lct = tonumber(liveCycleTime) or 0
    local rct = tonumber(rec.cycleTime) or 0
    local exp = tonumber(rec.expiresAt) or 0

    if lct > 0 then
        -- Co moc last_daily_quest_time that tu server -> so sanh CHINH XAC 100% theo chu ky Daily cua acc!
        if rct > 0 then
            return math.abs(rct - lct) <= 10
        end
        return false
    end

    -- Truoc khi game load xong (chua co liveCycleTime): kiem tra han 24h (expiresAt) hoac cung ngay VN
    if exp > 0 then
        return os.time() < (exp - 15)
    end
    return rec.date == GetVNDateStr()
end

local function SaveDailyRecord(rec)
    if type(rec) ~= "table" then return end
    EnsureDailyFolder()
    local today = GetVNDateStr()
    rec.account = tostring(LocalPlayer.Name)
    if not rec.date or rec.date == "" then rec.date = today end
    rec.updatedAt = GetVNDateTimeStr()

    local rcList = {}
    for code, ok in pairs(Config.RedeemedCodes or {}) do
        if ok == true then table.insert(rcList, code) end
    end
    table.sort(rcList)
    rec.redeemedCodes = rcList

    -- Dong bo vao Config.DailyState
    Config.DailyState = {
        date = tostring(rec.date),
        cycleTime = tonumber(rec.cycleTime) or 0,
        expiresAt = tonumber(rec.expiresAt) or 0,
        challengeDone = rec.challengeDone == true,
        summonDone = rec.summonDone == true,
        allDailyDone = rec.allDailyDone == true,
        claimedTotal = tonumber(rec.claimedTotal) or 0,
        updatedAt = tostring(rec.updatedAt),
    }
    SaveConfig()

    -- Luu file rieng cho TUNG ACC + TUNG NGAY: AA_DailyCompanion/Daily_<acc>_<YYYY-MM-DD>.json
    pcall(function()
        if writefile then
            writefile(GetDailyRecordPath(today), HttpService:JSONEncode(rec))
        end
    end)
end

--// =========================================================================
--// Game Helpers
--// =========================================================================
local Endpoints = ReplicatedStorage:WaitForChild("endpoints"):WaitForChild("client_to_server")

local function Invoke(name, ...)
    local remote = Endpoints:FindFirstChild(name)
    assert(remote, "Khong tim thay remote: " .. tostring(name))
    return remote:InvokeServer(...)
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

local function WaitDetectLobby(timeoutSec)
    local dl = os.clock() + (timeoutSec or 15)
    while os.clock() < dl do
        local mc = workspace:FindFirstChild("_MAP_CONFIG")
        local il = mc and mc:FindFirstChild("IsLobby")
        if il ~= nil then
            return il.Value == true
        end
        if game.PlaceId == LOBBY_PLACE_ID then
            return true
        end
        task.wait(0.2)
    end
    return IsLobby()
end

local cachedQuestData = nil
local cachedSession = nil
local QuestClassesCore = nil
local QuestServiceClient = nil
local EndpointsClient = nil
local GUIServiceMod = nil
local GameplaySettings = nil

local function EnsureGameModules()
    if QuestClassesCore and QuestServiceClient and EndpointsClient and GUIServiceMod and GameplaySettings then return end
    pcall(function()
        local src = ReplicatedStorage:FindFirstChild("src")
        local loaderMod = src and src:FindFirstChild("Loader")
        if not loaderMod then return end
        local Loader = require(loaderMod)
        if not QuestClassesCore then
            pcall(function() QuestClassesCore = Loader.load_core_service(script, "QuestClassesCore") end)
        end
        if not QuestServiceClient then
            pcall(function() QuestServiceClient = Loader.load_client_service(script, "QuestServiceClient") end)
        end
        if not EndpointsClient then
            pcall(function() EndpointsClient = Loader.load_client_service(script, "EndpointsClient") end)
        end
        if not GUIServiceMod then
            pcall(function() GUIServiceMod = Loader.load_client_service(script, "GUIService") end)
        end
        if not GameplaySettings then
            pcall(function() GameplaySettings = Loader.load_data(script, "GameplaySettings") end)
        end
    end)
end

local function FindDailyScroll()
    local pg = LocalPlayer:FindFirstChild("PlayerGui")
    if not pg then return nil end
    local qui = pg:FindFirstChild("QuestsUI")
    if not qui then return nil end
    local daily = qui:FindFirstChild("daily", true) or qui:FindFirstChild("Daily", true)
    if not daily then return nil end
    local scroll = daily:FindFirstChild("Scroll") or daily:FindFirstChildWhichIsA("ScrollingFrame", true)
    return scroll
end

local function IsDailyScrollPopulated(scroll)
    if not scroll then return false end
    if scroll:FindFirstChild("Empty") then return true end
    local count, readyCount = 0, 0
    for _, ch in ipairs(scroll:GetChildren()) do
        if ch:IsA("Frame") and ch.Name ~= "RefreshFrame" and (ch:FindFirstChild("ClaimQuest") or ch:FindFirstChild("QuestDescription")) then
            count += 1
            local cp = ch:FindFirstChild("CompletionProgress", true)
            local claimBtn = ch:FindFirstChild("ClaimQuest")
            local incObj = ch:FindFirstChild("Incomplete")
            local progOk = cp and cp:IsA("TextLabel") and cp.Text:match("%d+%s*/%s*%d+") ~= nil
            local btnSettled = (claimBtn and claimBtn.Visible == true) or (incObj and incObj.Visible == true)
            if progOk and btnSettled then
                readyCount += 1
            end
        end
    end
    return count > 0 and readyCount == count
end

local function IsQuestClaimableInUI(uuid)
    if not uuid then return false end
    local scroll = FindDailyScroll()
    if not scroll then return false end
    local frame = scroll:FindFirstChild(tostring(uuid))
    if not frame then return false end
    local claimBtn = frame:FindFirstChild("ClaimQuest")
    return claimBtn ~= nil and claimBtn.Visible == true
end

local function TryReadSessionFromService()
    EnsureGameModules()
    if QuestServiceClient and type(QuestServiceClient.session) == "table" then
        local s = QuestServiceClient.session
        local qh = rawget(s, "quest_handler")
        local qpd = type(qh) == "table" and rawget(qh, "quest_profile_data") or nil
        if type(qpd) == "table" and type(rawget(qpd, "quests")) == "table" then
            cachedSession = s
            cachedQuestData = qpd
            return true
        end
    end
    return false
end

local function IsLoadingScreenActive()
    local pg = LocalPlayer:FindFirstChild("PlayerGui")
    if not pg then return true end
    local ld = pg:FindFirstChild("Loading")
    if ld and ld:IsA("ScreenGui") and ld.Enabled ~= false then
        return true
    end
    return false
end

local function IsGameFullyLoadedInLobby()
    if not game:IsLoaded() then return false, "game.Loaded" end
    local mc = workspace:FindFirstChild("_MAP_CONFIG")
    if not mc then return false, "_MAP_CONFIG" end
    local mapLoaded = mc:FindFirstChild("MapLoaded")
    if mapLoaded and mapLoaded.Value ~= true then
        return false, "MapLoaded"
    end
    if IsLoadingScreenActive() then
        return false, "LoadingScreen"
    end
    local char = LocalPlayer.Character
    if not char or not char:FindFirstChild("HumanoidRootPart") then
        return false, "Character"
    end
    local stats = LocalPlayer:FindFirstChild("_stats")
    if not stats or #stats:GetChildren() == 0 then
        return false, "_stats"
    end
    if not TryReadSessionFromService() then
        return false, "QuestSession"
    end
    if EndpointsClient and not EndpointsClient.session then
        return false, "EndpointsSession"
    end
    return true, "ok"
end

-- Cho GAME LOAD XONG HOAN TOAN (het man hinh den Loading + co Character + _stats + session + QuestsUI + reset 24h)
-- Khong bao gio cho phep TP som khi game chua nhan du thong tin!
local function WaitForGameFullyLoaded(maxSec, statusFn)
    local startT = os.clock()
    local deadline = startT + (maxSec or 45)
    local lastStage = ""

    while os.clock() < deadline do
        if not IsLobby() then
            return false, nil, nil, "not_lobby"
        end
        local ready, stage = IsGameFullyLoadedInLobby()
        if ready then
            break
        end
        if stage ~= lastStage and type(statusFn) == "function" then
            lastStage = stage
            statusFn(("Dang cho game load xong (%s)..."):format(stage))
        end
        task.wait(0.3)
    end

    local readyNow, lastReason = IsGameFullyLoadedInLobby()
    if not readyNow then
        return false, cachedSession, cachedQuestData, lastReason
    end

    -- Cho QuestsUI nap xong cac frame daily (toi da 5s)
    local uiDeadline = os.clock() + 5
    while os.clock() < uiDeadline do
        if IsDailyScrollPopulated(FindDailyScroll()) then
            break
        end
        task.wait(0.25)
    end

    -- Neu den gio reset 24h (last_daily_quest_time + 86400 <= now) -> cho QuestServiceClient.refresh goi expire_quest xong!
    local dailyPeriod = (GameplaySettings and tonumber(GameplaySettings.DAILY_QUEST_T)) or DAILY_RESET_SECONDS
    local oldCycle = cachedQuestData and tonumber(cachedQuestData.last_daily_quest_time) or 0
    if oldCycle > 0 and (os.time() - oldCycle) >= dailyPeriod then
        if type(statusFn) == "function" then
            statusFn("Game dang reset Daily Quest 24h -> cho dong bo...")
        end
        local rDeadline = os.clock() + 6
        while os.clock() < rDeadline do
            TryReadSessionFromService()
            local curCycle = cachedQuestData and tonumber(cachedQuestData.last_daily_quest_time) or 0
            if curCycle > oldCycle then
                task.wait(0.8)
                break
            end
            task.wait(0.3)
        end
    end

    -- Cho them settle delay SAU KHI game da load xong hoan toan (de cac packet quest_progress_updated tu tran truoc kip ve)
    local settleSec = math.max(1.5, tonumber(Config.LobbyDelay) or 3.0)
    if type(statusFn) == "function" then
        statusFn(("Game da load xong -> cho %.1fs dong bo du lieu quest..."):format(settleSec))
    end
    task.wait(settleSec)

    TryReadSessionFromService()
    return (cachedSession ~= nil and cachedQuestData ~= nil), cachedSession, cachedQuestData, "ok"
end

local function FindQuestSources(timeoutSec)
    local startT = os.clock()
    local deadline = startT + (timeoutSec or 10)
    while os.clock() < deadline do
        if TryReadSessionFromService() then
            return cachedSession, cachedQuestData
        end
        task.wait(0.25)
    end
    return cachedSession, cachedQuestData
end

EnsureGameModules()

local function CountRemainingDaily(questData)
    local qMap = questData and questData.quests
    if type(qMap) ~= "table" then return 0 end
    local n = 0
    for _, q in pairs(qMap) do
        if type(q) == "table" and q.quest_type == "daily" then
            n += 1
        end
    end
    return n
end

local function GetQuestProgress(session, quest, questData)
    EnsureGameModules()
    if session and QuestClassesCore and type(QuestClassesCore.is_quest_complete) == "function" then
        local ok, complete, cur, req = pcall(QuestClassesCore.is_quest_complete, session, quest)
        if ok then
            local isDone = (complete == true) or IsQuestClaimableInUI(quest.uuid)
            return isDone, tonumber(cur) or 0, tonumber(req) or 1, true
        end
    end

    local qClass = quest.quest_info and quest.quest_info.quest_class
    local className = qClass and tostring(qClass.class) or ""
    if className == "test_free" then
        return true, 1, 1, true
    end
    if className == "daily_complete" then
        local maxDaily = (GameplaySettings and tonumber(GameplaySettings.DAILY_QUEST_COUNT)) or 5
        local rem = CountRemainingDaily(questData)
        local cur = math.max(0, maxDaily - rem + 1)
        local done = (rem > 0 and rem <= 1) or (cur >= maxDaily) or IsQuestClaimableInUI(quest.uuid)
        return done, cur, maxDaily, true
    end

    -- Field dung trong Anime Adventures la quest.quest_progress.amount (KHONG phai quest.progress!)
    local req = (qClass and tonumber(qClass.amount)) or 1
    local qp = type(quest.quest_progress) == "table" and quest.quest_progress or nil
    local hasProgress = (qp ~= nil and tonumber(qp.amount) ~= nil) or (tonumber(quest.progress) ~= nil)
    local cur = (qp and tonumber(qp.amount)) or tonumber(quest.progress) or 0
    local isDone = (cur >= req) or IsQuestClaimableInUI(quest.uuid)
    return isDone, cur, req, hasProgress
end

local function InferClassFromText(name, desc)
    local combined = (tostring(name or "") .. " " .. tostring(desc or "")):lower()
    if combined:find("summon", 1, true) or combined:find("triệu hồi", 1, true) or combined:find("trieu hoi", 1, true) then
        return "summon_unit"
    end
    if combined:find("challenge", 1, true) or combined:find("thử thách", 1, true) or combined:find("thu thach", 1, true) then
        return "finish_any_challenge"
    end
    if combined:find("free", 1, true) or combined:find("miễn phí", 1, true) then
        return "test_free"
    end
    if combined:find("daily quests complete", 1, true) or combined:find("complete all daily", 1, true) or combined:find("hoàn thành nhiệm vụ hàng ngày", 1, true) then
        return "daily_complete"
    end
    return ""
end

local function GetDailyQuests(session, questData)
    local out = {}
    -- 1. Uu tien doc truc tiep tu quest_profile_data (chinh xac, khong bi dich ngon ngu)
    local qMap = questData and questData.quests
    if type(qMap) == "table" then
        for _, q in pairs(qMap) do
            if type(q) == "table" and q.quest_type == "daily" and type(q.quest_info) == "table" then
                local complete, cur, req, hasProgress = GetQuestProgress(session, q, questData)
                local qClass = q.quest_info.quest_class
                table.insert(out, {
                    uuid = q.uuid,
                    name = tostring(q.quest_info.quest_name or "Daily"),
                    class = qClass and tostring(qClass.class) or "",
                    complete = complete,
                    cur = math.floor(cur),
                    req = math.ceil(req),
                    hasProgress = hasProgress,
                    blockClaim = q.quest_info.block_button_completion == true,
                })
            end
        end
        table.sort(out, function(a, b) return a.name < b.name end)
        return out, true
    end

    -- 2. Fallback: doc truc tiep tu PlayerGui.QuestsUI (tim dong, khong hardcode duong dan)
    local scroll = FindDailyScroll()
    if not scroll then
        return out, false
    end

    for _, frame in ipairs(scroll:GetChildren()) do
        if frame:IsA("Frame") and frame.Name ~= "Empty" and frame.Name ~= "RefreshFrame" and (frame:FindFirstChild("ClaimQuest") or frame:FindFirstChild("QuestDescription")) then
            local descObj = frame:FindFirstChild("QuestDescription")
            local desc = (descObj and descObj:IsA("TextLabel")) and descObj.Text or ""
            local qName = frame.Name
            for _, ch in ipairs(frame:GetChildren()) do
                if ch:IsA("TextLabel") and ch.Name ~= "QuestDescription" and ch.Text ~= "" then
                    qName = ch.Text
                    break
                end
            end
            local progText = ""
            local cp = frame:FindFirstChild("CompletionProgress", true)
            if cp and cp:IsA("TextLabel") then progText = cp.Text end
            local cStr, rStr = progText:match("(%d+)%s*/%s*(%d+)")
            local cur, req = tonumber(cStr) or 0, tonumber(rStr) or 1
            local claimBtn = frame:FindFirstChild("ClaimQuest")
            local complete = (claimBtn and claimBtn.Visible == true) or (cStr ~= nil and cur >= req)

            table.insert(out, {
                uuid = frame.Name,
                name = qName,
                class = InferClassFromText(qName, desc),
                complete = complete,
                cur = cur,
                req = req,
                hasProgress = (cStr ~= nil) or (claimBtn and claimBtn.Visible == true),
                blockClaim = false,
            })
        end
    end
    table.sort(out, function(a, b) return a.name < b.name end)
    return out, true
end

local function GetStatValue(statName)
    local ok, val = pcall(function()
        local st = LocalPlayer:FindFirstChild("_stats")
        local obj = st and st:FindFirstChild(statName)
        return obj and obj.Value
    end)
    return (ok and tonumber(val)) or 0
end

local function GetBannerBalance(session, bannerId)
    if bannerId == "EventClover" then
        return GetStatValue("gem_amount"), 50, "Gems"
    elseif bannerId == "Summer2026" then
        return GetStatValue("_resourceSummerPearls"), 150, "Pearls"
    elseif bannerId == "MistyVillage" then
        local n = 0
        if session and session.inventory and type(session.inventory.get_number_of_owned_item) == "function" then
            local ok, v = pcall(function() return session.inventory:get_number_of_owned_item("swordsmith_dawn_coin") end)
            if ok and tonumber(v) then n = tonumber(v) end
        end
        return n, 50, "Dawn Coins"
    end
    return GetStatValue("gem_amount"), 50, "Gems"
end

--// =========================================================================
--// Compact Nousigi-Style Companion UI
--// =========================================================================
local Theme = {
    Bg      = Color3.fromRGB(23, 24, 28),
    Top     = Color3.fromRGB(28, 29, 34),
    Card    = Color3.fromRGB(33, 35, 41),
    Border  = Color3.fromRGB(48, 51, 60),
    Accent  = Color3.fromRGB(115, 168, 248),
    Gold    = Color3.fromRGB(238, 182, 92),
    Green   = Color3.fromRGB(70, 200, 125),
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
Gui.Name = "AA_DailyCompanion"
Gui.ResetOnSpawn = false
Gui.IgnoreGuiInset = true
Gui.DisplayOrder = 95
Gui.Parent = (gethui and gethui()) or game:GetService("CoreGui")
if getgenv then getgenv().AA_DailyCompanion_Gui = Gui end

local uiConns = {}
local function trackConn(c)
    if c then table.insert(uiConns, c) end
    return c
end

local Main = Instance.new("Frame")
Main.Size = UDim2.fromOffset(290, 432)
Main.Position = UDim2.new(0, 18, 0, 90)
Main.BackgroundColor3 = Theme.Bg
Main.BorderSizePixel = 0
Main.ClipsDescendants = true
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
    '<font color="rgb(115,168,248)">Daily</font> <font color="rgb(238,182,92)">[%s]</font>',
    tostring(LocalPlayer.Name)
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

-- Drag (dung UIS.InputEnded, KHONG dung inp.Changed de tranh leak singleton MouseButton1!)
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

--// Nut logo tron luon hien o goc duoi trai: CHI bam dung trong hinh tron logo moi bat/tat UI!
local BubbleBtn = Instance.new("TextButton")
BubbleBtn.Name = "MiniBubble"
BubbleBtn.Size = UDim2.fromOffset(44, 44)
BubbleBtn.Position = UDim2.new(0, 14, 1, -112)
BubbleBtn.BackgroundColor3 = Theme.Top
BubbleBtn.Font = Enum.Font.GothamBold
BubbleBtn.TextSize = 13
BubbleBtn.TextColor3 = Theme.Accent
BubbleBtn.Text = "DQ"
BubbleBtn.AutoButtonColor = false
BubbleBtn.Visible = true
BubbleBtn.Parent = Gui
corner(BubbleBtn, 22)
local BubbleStroke = Instance.new("UIStroke")
BubbleStroke.Color = Theme.Accent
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

local minimized = false
local function SetMinimized(state)
    minimized = state == true
    Main.Visible = not minimized
    BubbleBtn.Visible = true
end

MinBtn.MouseButton1Click:Connect(function()
    SetMinimized(true)
end)

-- Keo tha logo tron + CHI click dung ben trong hinh tron logo moi bat/tat UI (khong bao gio bat nham khi click ngoai!)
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
StatusBox.Size = UDim2.new(1, 0, 0, 44)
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
    StatusBox.Text = tostring(txt)
    StatusBox.TextColor3 = col or Theme.Accent
    if BubbleDot then
        BubbleDot.BackgroundColor3 = col or Theme.Accent
    end
    print("[DailyCompanion] " .. tostring(txt))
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

AddToggleRow(2, "Bat Daily Companion", function() return Config.Enabled end, function(v) Config.Enabled = v end)
AddToggleRow(3, "Tam tat Auto Joiner Nousigi", function() return Config.PauseNousigiJoiners end, function(v) Config.PauseNousigiJoiners = v end)
AddToggleRow(4, ("Auto Nhap Code (%d code)"):format(#REDEEM_CODES), function() return Config.AutoRedeemCodes end, function(v) Config.AutoRedeemCodes = v end)
AddToggleRow(5, "Auto Matchmaking Misty Day (Code)", function() return Config.AutoMistyDayForCode end, function(v) Config.AutoMistyDayForCode = v end)
AddToggleRow(6, "Auto Summon Daily (1 / 5 lan)", function() return Config.AutoSummonDaily end, function(v) Config.AutoSummonDaily = v end)
AddToggleRow(7, "Auto Challenge Solo (2/2)", function() return Config.AutoChallengeSolo end, function(v) Config.AutoChallengeSolo = v end)
AddToggleRow(8, "Auto Claim Daily Quests", function() return Config.AutoClaimDaily end, function(v) Config.AutoClaimDaily = v end)

-- Banner selector row
local BannerBtn = Instance.new("TextButton")
BannerBtn.Size = UDim2.new(1, 0, 0, 28)
BannerBtn.BackgroundColor3 = Theme.Card
BannerBtn.Font = Enum.Font.GothamMedium
BannerBtn.TextSize = 12
BannerBtn.TextColor3 = Theme.Text
BannerBtn.Text = "Banner Summon: " .. Config.SummonBanner .. "  (bam doi)"
BannerBtn.AutoButtonColor = false
BannerBtn.LayoutOrder = 9
BannerBtn.Parent = Body
corner(BannerBtn, 6)
stroke(BannerBtn, Theme.Border)

BannerBtn.MouseButton1Click:Connect(function()
    local idx = table.find(BANNERS, Config.SummonBanner) or 1
    Config.SummonBanner = BANNERS[(idx % #BANNERS) + 1]
    BannerBtn.Text = "Banner Summon: " .. Config.SummonBanner .. "  (bam doi)"
    SaveConfig()
end)

-- Lobby Delay selector row (cho them SAU KHI game load xong hoan toan de dong bo quest/claim)
local DelayBtn = Instance.new("TextButton")
DelayBtn.Size = UDim2.new(1, 0, 0, 28)
DelayBtn.BackgroundColor3 = Theme.Card
DelayBtn.Font = Enum.Font.GothamMedium
DelayBtn.TextSize = 12
DelayBtn.TextColor3 = Theme.Text
DelayBtn.Text = string.format("Cho sau load: %.1fs  (bam doi)", tonumber(Config.LobbyDelay) or 3.0)
DelayBtn.AutoButtonColor = false
DelayBtn.LayoutOrder = 10
DelayBtn.Parent = Body
corner(DelayBtn, 6)
stroke(DelayBtn, Theme.Border)

DelayBtn.MouseButton1Click:Connect(function()
    local curVal = tonumber(Config.LobbyDelay) or 3.0
    local nextIdx = 1
    for i, v in ipairs(LOBBY_DELAYS) do
        if math.abs(v - curVal) < 0.05 then
            nextIdx = (i % #LOBBY_DELAYS) + 1
            break
        end
    end
    Config.LobbyDelay = LOBBY_DELAYS[nextIdx]
    DelayBtn.Text = string.format("Cho sau load: %.1fs  (bam doi)", Config.LobbyDelay)
    SaveConfig()
end)

-- Manual Run Button
local RunBtn = Instance.new("TextButton")
RunBtn.Size = UDim2.new(1, 0, 0, 28)
RunBtn.BackgroundColor3 = Theme.Accent
RunBtn.Font = Enum.Font.GothamBold
RunBtn.TextSize = 12
RunBtn.TextColor3 = Color3.new(1, 1, 1)
RunBtn.Text = ">  Kiem tra & Chay ngay"
RunBtn.AutoButtonColor = false
RunBtn.LayoutOrder = 11
RunBtn.Parent = Body
corner(RunBtn, 6)

--// =========================================================================
--// Nousigi Hub "Disable Auto Joiners" Pause / Resume (Dong bo UI + RAM + Crash-Safe!)
--// =========================================================================
local nousigiPauseHeld = false
local nousigiPauseToken = 0
local nousigiSettingsTbl = nil

local function FindNousigiAutoJoinSetting()
    if type(nousigiSettingsTbl) == "table" and rawget(nousigiSettingsTbl, "Disable Auto Joiners") ~= nil then
        return nousigiSettingsTbl
    end
    if type(getgc) ~= "function" then return nil end

    -- 1. Uu tien lay truc tiep tu runtime instance cua Nousigi (Settings["Auto Join Setting"])
    for _, t in ipairs(getgc(true)) do
        if type(t) == "table" and type(rawget(t, "Settings")) == "table" and type(t.JoinersDisabled) == "function" then
            local ajs = t.Settings["Auto Join Setting"]
            if type(ajs) == "table" and rawget(ajs, "Disable Auto Joiners") ~= nil then
                nousigiSettingsTbl = ajs
                return ajs
            end
        end
    end

    -- 2. Fallback: tim dung bang "Auto Join Setting" trong getgc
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

-- Set truc tiep trang thai "Disable Auto Joiners" tren Nousigi (uu tien firesignal MouseButton1Click len checkbox de dong bo ca UI + RAM + config)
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

    -- Fallback: sua thang trong RAM Settings["Auto Join Setting"]
    local tbl = FindNousigiAutoJoinSetting()
    if tbl then
        tbl["Disable Auto Joiners"] = targetBool
        return true
    end
    return false
end

local function ApplyNousigiPauseNow()
    if not nousigiPauseHeld or not Config.PauseNousigiJoiners then return false end
    local cur, found = GetNousigiDisableState()
    if not found then return false end

    -- Neu nguoi dung CHUA bat Disable Auto Joiners -> danh dau NousigiPausedByUs = true roi bat len
    if not cur then
        if not Config.NousigiPausedByUs then
            Config.NousigiPausedByUs = true
            SaveConfig()
        end
        return SetNousigiDisableState(true)
    end
    -- Neu cur == true va NousigiPausedByUs == true -> da duoc chinh script nay bat (giu nguyen!)
    -- Neu cur == true va NousigiPausedByUs == false -> nguoi dung TU BAT -> ton trong, khong danh dau!
    return true
end

local function AcquireNousigiPause()
    if not Config.PauseNousigiJoiners or not IsLobby() then return end
    nousigiPauseHeld = true
    nousigiPauseToken += 1
    local myTok = nousigiPauseToken
    ApplyNousigiPauseNow()

    -- Vong canh giu nhe: neu Nousigi load cham hon script 1-5s -> vua load xong la bat Disable Auto Joiners ngay!
    task.spawn(function()
        while Gui.Parent and nousigiPauseHeld and nousigiPauseToken == myTok and IsLobby() do
            ApplyNousigiPauseNow()
            task.wait(0.25)
        end
    end)
end

local function ReleaseNousigiPause()
    nousigiPauseHeld = false
    nousigiPauseToken += 1
    -- Chi tat "Disable Auto Joiners" neu CHINH SCRIPT NAY da bat no!
    if Config.NousigiPausedByUs then
        local okDone = SetNousigiDisableState(false)
        if okDone then
            Config.NousigiPausedByUs = false
            SaveConfig()
        else
            -- Neu Nousigi chua load xong -> cho toi da 12s de tat sach "Disable Auto Joiners" roi xoa co!
            task.spawn(function()
                local dl = os.clock() + 12
                while os.clock() < dl and Config.NousigiPausedByUs and not nousigiPauseHeld do
                    if SetNousigiDisableState(false) then
                        Config.NousigiPausedByUs = false
                        SaveConfig()
                        return
                    end
                    task.wait(0.4)
                end
            end)
        end
    end
end

local function RestoreNousigiDiskFlag()
    if type(isfile) ~= "function" or type(readfile) ~= "function" or type(writefile) ~= "function" then return end
    local p = "Nousigi Hub/" .. tostring(LocalPlayer.Name) .. "_AnimeAdventures.json"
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

-- Bao dam giai phong ngay neu script bi dong / chay lai / bat dau TP ra khoi sanh
Gui.Destroying:Connect(function()
    for _, c in ipairs(uiConns) do pcall(function() c:Disconnect() end) end
    pcall(ReleaseNousigiPause)
end)

pcall(function()
    LocalPlayer.OnTeleport:Connect(function(state)
        if state == Enum.TeleportState.Started or state == Enum.TeleportState.InProgress then
            if Config.NousigiPausedByUs then
                -- Dong bo ngay lap tuc (0 wait) de khong bi cat giua chung khi Roblox dong Lobby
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

--// =========================================================================
--// Auto Redeem Codes + Tu dong bam dong y Join Group / Favorite
--// =========================================================================
local sessionSkippedCodes = {}

local function HasAnyLocalPendingCode()
    if not Config.AutoRedeemCodes then return false end
    for _, code in ipairs(REDEEM_CODES) do
        local up = code:upper()
        if Config.RedeemedCodes[up] ~= true and not sessionSkippedCodes[up] then
            return true
        end
    end
    return false
end

local function FindRobloxPromptConfirmBtn()
    local allowExact = {
        ["join community"] = true,
        ["join group"] = true,
        ["join"] = true,
        ["tham gia cộng đồng"] = true,
        ["tham gia nhóm"] = true,
        ["tham gia"] = true,
        ["allow"] = true,
        ["favorite"] = true,
        ["confirm"] = true,
        ["đồng ý"] = true,
        ["cho phép"] = true,
        ["xác nhận"] = true,
        ["yêu thích"] = true,
    }
    local allowSubstr = {
        "join community",
        "join group",
        "tham gia cộng đồng",
        "tham gia nhóm",
    }
    local denyWords = { "cancel", "close", "decline", "hủy", "đóng", "từ chối", "don't", "leave", "rời" }

    local function isDenied(str)
        local low = tostring(str or ""):lower()
        for _, dw in ipairs(denyWords) do
            if low:find(dw, 1, true) then return true end
        end
        return false
    end

    local function isAllowedText(raw)
        if allowExact[raw] then return true end
        for _, sub in ipairs(allowSubstr) do
            if raw:find(sub, 1, true) then return true end
        end
        return false
    end

    local function isValidPromptBtn(btn)
        if not btn or not btn.Visible then return false end
        local sx, sy = btn.AbsoluteSize.X, btn.AbsoluteSize.Y
        if sx < 28 or sx > 750 or sy < 20 or sy > 180 then return false end
        local px, py = btn.AbsolutePosition.X, btn.AbsolutePosition.Y
        if px < -5 or py < -5 then return false end
        if isDenied(btn.Name) then return false end
        return true
    end

    local roots = {}
    local rg = CoreGui:FindFirstChild("RobloxGui")
    if rg then table.insert(roots, rg) end
    table.insert(roots, CoreGui)

    for _, root in ipairs(roots) do
        -- 1. Quet TextLabel / TextButton truoc roi leo len GuiButton cha gan nhat (tranh click nham khung nen DialogInner!)
        for _, d in ipairs(root:GetDescendants()) do
            if (d:IsA("TextLabel") or d:IsA("TextButton")) and d.Visible then
                local fn = d:GetFullName()
                if not fn:find("Nousigi", 1, true) and not fn:find("AA_DailyCompanion", 1, true) then
                    local raw = tostring(d.Text or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
                    if raw ~= "" and not isDenied(raw) and isAllowedText(raw) then
                        local btn = d:IsA("GuiButton") and d or d:FindFirstAncestorWhichIsA("GuiButton")
                        if isValidPromptBtn(btn) then
                            return btn
                        end
                    end
                end
            end
        end

        -- 2. Fallback theo ten nut goc cua Roblox CoreGui ("1-Join Community", "1-...") trong ActionsContainer (ho tro moi ngon ngu!)
        for _, d in ipairs(root:GetDescendants()) do
            if (d:IsA("ImageButton") or d:IsA("TextButton")) and d.Visible then
                local fn = d:GetFullName()
                if fn:find("ActionsContainer", 1, true) and d.Name:sub(1, 2) == "1-" and not fn:find("Nousigi", 1, true) then
                    if isValidPromptBtn(d) then
                        return d
                    end
                end
            end
        end
    end
    return nil
end

local function ClickGuiButtonVIM(btn)
    if not btn or not btn.Parent then return false end
    local inset = GuiService:GetGuiInset()
    local sg = btn:FindFirstAncestorOfClass("ScreenGui")
    local addY = (sg and sg.IgnoreGuiInset) and 0 or inset.Y
    local cx = math.floor(btn.AbsolutePosition.X + btn.AbsoluteSize.X / 2)
    local cy = math.floor(btn.AbsolutePosition.Y + btn.AbsoluteSize.Y / 2 + addY)
    pcall(function()
        VIM:SendMouseMoveEvent(cx, cy, game)
        task.wait(0.06)
        VIM:SendMouseButtonEvent(cx, cy, 0, true, game, 0)
        task.wait(0.09)
        VIM:SendMouseButtonEvent(cx, cy, 0, false, game, 0)
    end)
    return true, cx, cy
end

local function EnsureGroupJoined(groupId)
    groupId = tonumber(groupId) or 10611639
    local okIn, alreadyIn = pcall(LocalPlayer.IsInGroupAsync, LocalPlayer, groupId)
    if okIn and alreadyIn == true then
        return true
    end

    SetStatus(("Chua vao Group (%d) -> Mo bang Join & tu dong bam dong y..."):format(groupId), Theme.Gold)
    local promptFinished = false
    local joinedResult = false
    local promptStatusStr = "pending"

    task.spawn(function()
        local okP, resP = pcall(function()
            return GroupService:PromptJoinAsync(groupId)
        end)
        promptStatusStr = okP and tostring(resP) or ("err:" .. tostring(resP))
        if okP and (resP == Enum.GroupMembershipStatus.Joined or resP == Enum.GroupMembershipStatus.AlreadyMember) then
            joinedResult = true
        end
        promptFinished = true
    end)

    local deadline = os.clock() + 16
    local lastClickAt = 0
    local stableBtn, stablePosX, stablePosY, stableSince = nil, nil, nil, 0
    local clickCount = 0

    while os.clock() < deadline and not promptFinished do
        local btn = FindRobloxPromptConfirmBtn()
        if btn then
            local px = math.floor(btn.AbsolutePosition.X)
            local py = math.floor(btn.AbsolutePosition.Y)
            if btn ~= stableBtn or math.abs(px - (stablePosX or -9999)) > 2 or math.abs(py - (stablePosY or -9999)) > 2 then
                stableBtn, stablePosX, stablePosY = btn, px, py
                stableSince = os.clock()
            elseif (os.clock() - stableSince) >= 0.25 and (os.clock() - lastClickAt) >= 1.2 then
                -- Cho dialog tween dung yen (>=0.25s) moi click de khong truot nut!
                lastClickAt = os.clock()
                clickCount += 1
                local _, cx, cy = ClickGuiButtonVIM(btn)
                pcall(print, ("[DailyCompanion] Auto-click Group Prompt #%d: %s @ (%d, %d)"):format(clickCount, btn.Name, cx or 0, cy or 0))
            end
        end
        task.wait(0.15)
    end

    if joinedResult then
        SetStatus(("Da Join Group (%d) thanh cong! Cho 1s dong bo..."):format(groupId), Theme.Green)
        task.wait(1.0)
        return true
    end

    -- Xac nhan lai voi server Roblox
    task.wait(0.6)
    local okCheck, isInNow = pcall(LocalPlayer.IsInGroupAsync, LocalPlayer, groupId)
    if okCheck and isInNow == true then
        SetStatus(("Da xac nhan vao Group (%d)!"):format(groupId), Theme.Green)
        return true
    end

    pcall(print, ("[DailyCompanion] EnsureGroupJoined(%d) that bai (prompt=%s, clicks=%d)"):format(groupId, promptStatusStr, clickCount))
    return false
end

local function IsCodeAlreadyRedeemed(session, code)
    local up = tostring(code):upper()
    if Config.RedeemedCodes and Config.RedeemedCodes[up] == true then
        return true
    end
    local pd = session and session.profile_data
    local rc = type(pd) == "table" and pd.redeemed_codes
    if type(rc) == "table" and (rc[up] == true or rc[code] == true) then
        Config.RedeemedCodes[up] = true
        return true
    end
    return false
end

local function InvokeRedeemWithCapture(code, favConfirm)
    local lastMsg, lastKind = nil, nil
    local conn = nil
    pcall(function()
        local stc = ReplicatedStorage:FindFirstChild("endpoints") and ReplicatedStorage.endpoints:FindFirstChild("server_to_client")
        local sm = stc and stc:FindFirstChild("show_message")
        if sm and sm:IsA("RemoteEvent") then
            conn = sm.OnClientEvent:Connect(function(txt, kind)
                lastMsg = tostring(txt or "")
                lastKind = tostring(kind or "")
            end)
        end
    end)

    local ok, r1, r2, r3
    if favConfirm == true then
        -- Lan 2 (sau khi da vao Group): truyen true (giong CodesUI dong 144) de qua buoc Yeu thich game ma khong bi Potassium chan PromptSetFavorite!
        ok, r1, r2, r3 = pcall(Invoke, "redeem_code", code, true)
    else
        -- Lan 1: GOI 1 THAM SO (giong CodesUI dong 100) de server tra ve "needs_social", groupId, favFlag neu acc chua join group / chua favorite!
        ok, r1, r2, r3 = pcall(Invoke, "redeem_code", code)
    end
    task.wait(0.4)
    if conn then pcall(function() conn:Disconnect() end) end
    return ok, r1, r2, r3, lastMsg, lastKind
end

local function JoinMistyVillageDayMatchmaking()
    -- Neu dang dung trong MatchmakingUI roi thi khong goi trung
    local pg = LocalPlayer:FindFirstChild("PlayerGui")
    local mmUi = pg and pg:FindFirstChild("MatchmakingUI")
    if mmUi and mmUi:IsA("ScreenGui") and mmUi.Enabled then
        SetStatus("Dang o trong hang cho Matchmaking Misty Village Day!", Theme.Green)
        return true
    end

    local lastMsg, lastKind = nil, nil
    local conn = nil
    pcall(function()
        local stc = ReplicatedStorage:FindFirstChild("endpoints") and ReplicatedStorage.endpoints:FindFirstChild("server_to_client")
        local sm = stc and stc:FindFirstChild("show_message")
        if sm and sm:IsA("RemoteEvent") then
            conn = sm.OnClientEvent:Connect(function(txt, kind)
                lastMsg = tostring(txt or "")
                lastKind = tostring(kind or "")
            end)
        end
    end)

    SetStatus("Chua clear Misty Village Day -> Vao Matchmaking (swordsmith_day) cho Nousigi choi!", Theme.Accent)
    local ok = pcall(Invoke, "request_matchmaking", "swordsmith_day")
    task.wait(0.45)
    if conn then pcall(function() conn:Disconnect() end) end

    if ok and tostring(lastKind or ""):lower() ~= "error" then
        SetStatus("Da vao Matchmaking Misty Village Day! Cho vao man -> Nousigi clear xong ve sanh se tu nhap SWORDSMITH.", Theme.Green)
        return true
    end

    SetStatus("Khong vao duoc Matchmaking Misty Day: " .. tostring(lastMsg or "Loi khong xac dinh"), Theme.Gold)
    return false
end

local function RedeemPendingCodes(session)
    if not Config.AutoRedeemCodes then return 0, 0, false end

    -- Dong bo cac code da nhap tu profile_data truoc -> neu da nhap het thi thoat ngay trong 0.00s!
    local pending = {}
    local dirty = false
    for _, code in ipairs(REDEEM_CODES) do
        local up = code:upper()
        local wasSaved = Config.RedeemedCodes[up] == true
        if IsCodeAlreadyRedeemed(session, up) then
            if not wasSaved then dirty = true end
        elseif not sessionSkippedCodes[up] then
            table.insert(pending, up)
        end
    end
    if dirty then SaveConfig() end
    if #pending == 0 then
        return 0, 0, false
    end

    local redeemedNow, skippedReq = 0, 0
    local needMistyDayStage = false

    -- Kiem tra truoc xem acc da o trong Group AA (10611639) chua
    local okPreG, preInGroup = pcall(LocalPlayer.IsInGroupAsync, LocalPlayer, 10611639)
    local groupConfirmed = (okPreG and preInGroup == true)
    local groupJoinTried = false

    for _, code in ipairs(pending) do
        SetStatus(("Dang nhap code: %s..."):format(code), Theme.Accent)

        -- Neu DA vao Group -> gui kem true de qua luon buoc Favorite; neu CHUA vao Group -> gui 1 tham so de server bao "needs_social" + groupId!
        local ok, r1, r2, _, msg, kind = InvokeRedeemWithCapture(code, groupConfirmed)
        local lowMsg = tostring(msg or ""):lower()

        local needsSocial = ok and (
            r1 == "needs_social"
            or lowMsg:find("join the group", 1, true)
            or lowMsg:find("join group", 1, true)
            or lowMsg:find("favorite", 1, true)
        )

        if needsSocial then
            local gid = tonumber(r2) or 10611639
            if r1 ~= "needs_social" and not tonumber(r2) then
                -- Hoi lai bang 1 tham so de lay dung groupId tu server (phong truong hop game doi group)
                local ok1, sr1, sr2 = InvokeRedeemWithCapture(code, false)
                if ok1 and sr1 == "needs_social" and tonumber(sr2) then
                    gid = tonumber(sr2)
                end
            end

            if not groupConfirmed and not groupJoinTried then
                groupJoinTried = true
                local joined = EnsureGroupJoined(gid)
                if joined then
                    groupConfirmed = true
                    SetStatus(("Da Join Group -> Nhap lai code %s (kem Yeu thich)..."):format(code), Theme.Green)
                    ok, r1, r2, _, msg, kind = InvokeRedeemWithCapture(code, true)
                    lowMsg = tostring(msg or ""):lower()

                    -- Phong truong hop server Roblox cache IsInGroup cham 1-2s ngay sau khi vua Join Group -> thu lai toi da 2 lan
                    for retry = 1, 2 do
                        if ok and (r1 == "needs_social" or lowMsg:find("join the group", 1, true) or lowMsg:find("join group", 1, true)) then
                            SetStatus(("Cho server dong bo Group (%d/2) -> nhap lai %s..."):format(retry, code), Theme.Gold)
                            task.wait(1.8)
                            ok, r1, r2, _, msg, kind = InvokeRedeemWithCapture(code, true)
                            lowMsg = tostring(msg or ""):lower()
                        else
                            break
                        end
                    end
                else
                    SetStatus(("Khong tu dong Join Group (%d) duoc -> bo qua nhap code phien nay."):format(gid), Theme.Gold)
                    sessionSkippedCodes[code] = true
                    break
                end
            else
                -- Da o trong Group nhung server tra ve needs_social (can xac nhan Favorite = true)
                task.wait(0.5)
                ok, r1, r2, _, msg, kind = InvokeRedeemWithCapture(code, true)
                lowMsg = tostring(msg or ""):lower()
            end
        end

        if ok and r1 ~= "needs_social" then
            local isErr = tostring(kind or ""):lower() == "error"

            if lowMsg:find("already redeemed", 1, true) or lowMsg:find("đã nhập", 1, true) then
                Config.RedeemedCodes[code] = true
                dirty = true
                SetStatus(("Code %s da duoc nhap truoc do -> luu bo qua."):format(code), Theme.Muted)
            elseif lowMsg:find("unknown code", 1, true) or lowMsg:find("invalid", 1, true) or lowMsg:find("expired", 1, true) then
                Config.RedeemedCodes[code] = true
                dirty = true
                SetStatus(("Code %s het han / khong hop le -> bo qua."):format(code), Theme.Muted)
            elseif lowMsg:find("misty village", 1, true) and lowMsg:find("day", 1, true) then
                -- Phat hien "Clear the Misty Village Day Stage to redeem this code!" -> Danh dau join Matchmaking swordsmith_day!
                sessionSkippedCodes[code] = true
                skippedReq += 1
                needMistyDayStage = true
                SetStatus(("Code %s: can clear Misty Village Day Stage -> Chuan bi join Matchmaking!"):format(code), Theme.Gold)
            elseif isErr and (lowMsg:find("join the group", 1, true) or lowMsg:find("join group", 1, true) or lowMsg:find("favorite", 1, true)) then
                -- Van chua qua buoc Group/Favorite -> KHONG danh dau da nhap de lan sau thu lai!
                sessionSkippedCodes[code] = true
                skippedReq += 1
                SetStatus(("Code %s chua qua kiem tra Group/Favorite: %s"):format(code, tostring(msg)), Theme.Gold)
            elseif isErr and (lowMsg:find("clear", 1, true) or lowMsg:find("stage", 1, true) or lowMsg:find("level", 1, true) or lowMsg:find("must", 1, true) or lowMsg:find("require", 1, true)) then
                -- Chua du dieu kien khac -> KHONG khoa vinh vien!
                sessionSkippedCodes[code] = true
                skippedReq += 1
                SetStatus(("Code %s: %s"):format(code, tostring(msg)), Theme.Gold)
            elseif not isErr then
                Config.RedeemedCodes[code] = true
                dirty = true
                redeemedNow += 1
                SetStatus(("Da nhan code %s thanh cong!"):format(code), Theme.Green)
            else
                sessionSkippedCodes[code] = true
                SetStatus(("Code %s loi: %s"):format(code, tostring(msg or "Khong xac dinh")), Theme.Gold)
            end
        else
            sessionSkippedCodes[code] = true
        end
        task.wait(0.35)
    end

    if dirty then SaveConfig() end
    return redeemedNow, skippedReq, needMistyDayStage
end

--// =========================================================================
--// Core Daily Quest Execution (Runs BEFORE Nousigi's 5s join timer!)
--// =========================================================================
local running = false

local function WaitQuestsRemoved(questData, uuids, maxWaitSec)
    if #uuids == 0 then return end
    local deadline = os.clock() + (maxWaitSec or 1.6)
    while os.clock() < deadline do
        local stillLeft = false
        local qMap = questData and questData.quests
        local scroll = FindDailyScroll()
        for _, id in ipairs(uuids) do
            if type(qMap) == "table" then
                if qMap[id] ~= nil then
                    stillLeft = true
                    break
                end
            elseif scroll then
                if scroll:FindFirstChild(tostring(id)) ~= nil then
                    stillLeft = true
                    break
                end
            end
        end
        if not stillLeft then
            task.wait(0.15)
            return
        end
        task.wait(0.12)
    end
end

-- Claim nhieu vong: vong 1 nhan cac nv con (Challenge I, Summon, Kills...),
-- cho server xoa quest khoi profile -> vong 2 tu dong nhan luon qua tong (daily_complete)!
local function ClaimAllCompletedDaily(session, questData)
    if not Config.AutoClaimDaily then return 0 end
    local totalClaimed = 0
    for pass = 1, 3 do
        local quests = GetDailyQuests(session, questData)
        -- Uu tien nhan cac nv con truoc, nhan daily_complete sau cung
        table.sort(quests, function(a, b)
            local am = (a.class == "daily_complete") and 1 or 0
            local bm = (b.class == "daily_complete") and 1 or 0
            if am ~= bm then return am < bm end
            return a.name < b.name
        end)

        local claimedIds = {}
        for _, q in ipairs(quests) do
            if q.complete and not q.blockClaim then
                SetStatus(("Dang nhan qua Daily: %s (%d/%d)..."):format(q.name, q.cur, q.req), Theme.Green)
                local ok = pcall(Invoke, "redeem_quest", q.uuid)
                if ok then
                    totalClaimed += 1
                    table.insert(claimedIds, q.uuid)
                    task.wait(0.25)
                end
            end
        end

        if #claimedIds == 0 then
            break
        end
        -- Cho server xac nhan xoa quest (quest_removed) de mo khoa qua tong & tranh check trung
        WaitQuestsRemoved(questData, claimedIds, 1.8)
    end
    return totalClaimed
end

local function JoinSoloChallenge()
    local chRoot = workspace:FindFirstChild("_CHALLENGES")
    if not chRoot then
        SetStatus("Khong tim thay workspace._CHALLENGES", Theme.Gold)
        return false
    end

    local pods = {}
    local normalFolder = chRoot:FindFirstChild("Challenges")
    if normalFolder then
        for _, pod in ipairs(normalFolder:GetChildren()) do
            local pFolder = pod:FindFirstChild("Players")
            local pCount = pFolder and #pFolder:GetChildren() or 0
            local lvVal = pod:FindFirstChild("Level")
            local active = not lvVal or tostring(lvVal.Value or "") ~= ""
            table.insert(pods, { pod = pod, players = pCount, active = active })
        end
    end
    if Config.UseDailyChallengeFallback then
        local dailyFolder = chRoot:FindFirstChild("DailyChallenge")
        if dailyFolder then
            for _, pod in ipairs(dailyFolder:GetChildren()) do
                local pFolder = pod:FindFirstChild("Players")
                local pCount = pFolder and #pFolder:GetChildren() or 0
                table.insert(pods, { pod = pod, players = pCount, active = true })
            end
        end
    end

    -- Prioritize empty active pods (0 players -> clean Solo run)
    table.sort(pods, function(a, b)
        if a.active ~= b.active then return a.active end
        if a.players ~= b.players then return a.players < b.players end
        return a.pod.Name < b.pod.Name
    end)

    for _, item in ipairs(pods) do
        local name = item.pod.Name
        local okJoin, joined = pcall(Invoke, "request_join_lobby", name)
        if okJoin and joined ~= false then
            SetStatus("Da vao Challenge Solo (" .. name .. ") -> Start!", Theme.Green)
            task.wait(0.35)
            pcall(Invoke, "request_start_game", name)
            return true
        end
    end

    SetStatus("Khong vao duoc buc Challenge nao (tat ca dang ban).", Theme.Gold)
    return false
end

local function RunDailyCheck(forceManual)
    if running or (not Config.Enabled and not forceManual) then return end
    if not IsLobby() then
        SetStatus("Dang trong man choi -> de Nousigi xu ly.", Theme.Muted)
        return
    end

    -- Kiem tra nhanh file luu ngay hom nay: neu da xong het Daily + het Code -> bo qua ngay 0s, khong pause Nousigi!
    local savedDay = LoadTodayDailyRecord()
    if not forceManual and IsDayRecordActiveForCycle(savedDay, nil) and savedDay.allDailyDone == true and not HasAnyLocalPendingCode() then
        if Config.NousigiPausedByUs then
            ReleaseNousigiPause()
        end
        SetStatus(("Hom nay (%s) acc [%s] da luu xong Daily -> nhuong Nousigi!"):format(savedDay.date, LocalPlayer.Name), Theme.Green)
        SetMinimized(true)
        return
    end

    running = true
    AcquireNousigiPause()
    local keepNousigiPaused = false

    local ok, err = pcall(function()
        -- Buoc quan trong: CHO GAME LOAD XONG HOAN TOAN (het LoadingScreen + co Character + _stats + session + settle delay)
        local loadedOk, session, questData, failReason = WaitForGameFullyLoaded(45, function(msg)
            SetStatus(msg, Theme.Accent)
        end)

        if not loadedOk or not session or not questData then
            SetStatus(("Game chua load xong (%s) -> huy kiem tra (KHONG TP nham), tra lai Nousigi."):format(tostring(failReason)), Theme.Gold)
            return
        end

        -- Dong bo ho so ngay hom nay theo dung chu ky 24h (last_daily_quest_time) cua acc tren server!
        local liveCycle = tonumber(questData.last_daily_quest_time) or 0
        local dayRec = LoadTodayDailyRecord()
        if not IsDayRecordActiveForCycle(dayRec, liveCycle) then
            dayRec = MakeFreshDayRecord(GetVNDateStr(), liveCycle)
        else
            if liveCycle > 0 then
                dayRec.cycleTime = liveCycle
                dayRec.expiresAt = liveCycle + DAILY_RESET_SECONDS
            end
        end

        local quests, okRead = GetDailyQuests(session, questData)
        if not okRead then
            SetStatus("Khong doc duoc danh sach Daily Quest tu session -> huy (KHONG TP).", Theme.Gold)
            return
        end

        -- 0. Tu dong nhap danh sach code moi (bo qua ngay 0s neu acc da nhap het)
        local codesOk, codesReqSkip, needMistyDayStage = RedeemPendingCodes(session)

        -- 1. LUON Claim sach cac nv da xong (va qua tong daily_complete) TRUOC KHI tinh chuyen TP!
        local claimedBefore = ClaimAllCompletedDaily(session, questData)
        dayRec.claimedTotal = (tonumber(dayRec.claimedTotal) or 0) + claimedBefore

        -- 1.5. Neu SWORDSMITH bao can clear Misty Village Day Stage -> Join Matchmaking swordsmith_day ngay cho Nousigi choi!
        if needMistyDayStage and Config.AutoMistyDayForCode then
            SaveDailyRecord(dayRec)
            if JoinMistyVillageDayMatchmaking() then
                keepNousigiPaused = true -- Giu tam khoa trong luc cho Matchmaking TP (OnTeleport se tu dong tra false!)
                return
            end
        end

        -- 2. Kiem tra Summoning I / II (summon_unit)
        local hasIncompleteSummon = false
        if Config.AutoSummonDaily and (forceManual or not dayRec.summonDone) then
            for _, q in ipairs(GetDailyQuests(session, questData)) do
                if q.class == "summon_unit" and not q.complete and q.cur < q.req then
                    local need = math.max(0, q.req - q.cur)
                    local bal, cost, unitLabel = GetBannerBalance(session, Config.SummonBanner)
                    if bal < cost then
                        hasIncompleteSummon = true
                        SetStatus(("Thieu %s de lam %s (con %d/%d)."):format(unitLabel, q.name, bal, cost), Theme.Gold)
                    else
                        SetStatus(("Lam %s (%d/%d): summon %d lan tren %s..."):format(q.name, q.cur, q.req, need, Config.SummonBanner))
                        for i = 1, (need + 3) do
                            local doneNow = false
                            for _, curQ in ipairs(GetDailyQuests(session, questData)) do
                                if curQ.uuid == q.uuid and (curQ.complete or curQ.cur >= curQ.req) then
                                    doneNow = true
                                    break
                                end
                            end
                            if doneNow then break end
                            local curBal = select(1, GetBannerBalance(session, Config.SummonBanner))
                            if curBal < cost then break end
                            pcall(Invoke, "buy_from_banner", Config.SummonBanner, "gems")
                            task.wait(0.85)
                        end
                        task.wait(0.8)
                        local cSum = ClaimAllCompletedDaily(session, questData)
                        claimedBefore += cSum
                        dayRec.claimedTotal = (tonumber(dayRec.claimedTotal) or 0) + cSum
                    end
                end
            end
        end

        -- Kiem tra lai xem con nv Summon chua xong khong -> neu khong con thi luu summonDone = true cho ngay hom nay!
        for _, q in ipairs(GetDailyQuests(session, questData)) do
            if q.class == "summon_unit" and not q.complete and q.cur < q.req then
                hasIncompleteSummon = true
                break
            end
        end
        if not hasIncompleteSummon then
            dayRec.summonDone = true
        end

        -- 3. Kiem tra Challenge I (finish_any_challenge: 0/2 hoac 1/2)
        --    Chi TP khi:
        --      (a) Game da load xong hoan toan (khong con LoadingScreen, co session that)
        --      (b) File luu ngay hom nay CHUA danh dau challengeDone == true
        --      (c) Xac nhan 2 lan lien tiep cach nhau 0.9s deu thay CHUA xong (cur < req, khong Claimable)!
        local hasIncompleteChallenge = false
        if Config.AutoChallengeSolo then
            local function FindIncompleteChallenge()
                for _, q in ipairs(GetDailyQuests(session, questData)) do
                    if q.class == "finish_any_challenge" then
                        if q.complete or q.cur >= q.req or IsQuestClaimableInUI(q.uuid) then
                            return nil, q -- Da xong, can Claim chu KHONG duoc TP!
                        end
                        return q, nil
                    end
                end
                return nil, nil
            end

            local chQuest, chReadyToClaim = FindIncompleteChallenge()
            if chReadyToClaim then
                local cCh = ClaimAllCompletedDaily(session, questData)
                claimedBefore += cCh
                dayRec.claimedTotal = (tonumber(dayRec.claimedTotal) or 0) + cCh
                chQuest, chReadyToClaim = FindIncompleteChallenge()
            end

            if not chQuest and not chReadyToClaim then
                -- Khong con nv Challenge trong ngay -> luu challengeDone = true de hom nay KHONG bao gio TP nham nua!
                dayRec.challengeDone = true
            elseif chQuest then
                hasIncompleteChallenge = true
                if not forceManual and dayRec.challengeDone == true then
                    SetStatus(("Hom nay (%s) da luu xong Challenge -> khong TP lai!"):format(dayRec.date), Theme.Green)
                else
                    -- Xac nhan kep 2 lan cach nhau 0.9s + kiem tra khong con LoadingScreen truoc khi TP!
                    SetStatus(("Xac nhan lai %s (%d/%d) truoc khi vao Challenge..."):format(chQuest.name, chQuest.cur, chQuest.req), Theme.Gold)
                    task.wait(0.9)
                    TryReadSessionFromService()
                    if cachedSession then session = cachedSession end
                    if cachedQuestData then questData = cachedQuestData end
                    local chQuest2, chReady2 = FindIncompleteChallenge()

                    if chReady2 then
                        local cCh2 = ClaimAllCompletedDaily(session, questData)
                        claimedBefore += cCh2
                        dayRec.claimedTotal = (tonumber(dayRec.claimedTotal) or 0) + cCh2
                        dayRec.challengeDone = true
                    elseif chQuest2 and not IsLoadingScreenActive() and not chQuest2.complete and chQuest2.cur < chQuest2.req and not IsQuestClaimableInUI(chQuest2.uuid) then
                        SaveDailyRecord(dayRec)
                        SetStatus(("Xac nhan thieu %s (%d/%d) -> Vao Challenge Solo!"):format(chQuest2.name, chQuest2.cur, chQuest2.req), Theme.Accent)
                        if JoinSoloChallenge() then
                            keepNousigiPaused = true
                        end
                        return
                    end
                end
            end
        end

        -- 4. Claim lan cuoi -> luu file trang thai theo TUNG ACC + TUNG NGAY -> bat lai Nousigi & thu gon
        local cLast = ClaimAllCompletedDaily(session, questData)
        local c = claimedBefore + cLast
        dayRec.claimedTotal = (tonumber(dayRec.claimedTotal) or 0) + cLast

        local remaining = GetDailyQuests(session, questData)
        local remNames = {}
        local stillHasChallenge, stillHasSummon = false, false
        for _, q in ipairs(remaining) do
            table.insert(remNames, ("%s(%d/%d)"):format(q.name, q.cur, q.req))
            if q.class == "finish_any_challenge" and not q.complete and q.cur < q.req then
                stillHasChallenge = true
            end
            if q.class == "summon_unit" and not q.complete and q.cur < q.req then
                stillHasSummon = true
            end
        end
        dayRec.remaining = remNames
        if not stillHasChallenge then dayRec.challengeDone = true end
        if not stillHasSummon then dayRec.summonDone = true end
        dayRec.allDailyDone = (#remaining == 0)
        SaveDailyRecord(dayRec)

        local codeSuffix = (codesOk > 0) and (" | Code +" .. codesOk) or ""
        if #remaining == 0 then
            SetStatus(("Daily %s XONG (+%d)%s! Da luu file -> bat lai Nousigi."):format(dayRec.date, c, codeSuffix), Theme.Green)
        else
            SetStatus(("Luu ngay %s (+%d%s). Con: %s -> Bat lai Nousigi."):format(dayRec.date, c, codeSuffix, table.concat(remNames, ", ")), Theme.Green)
        end
        task.delay(1.2, function()
            if Gui.Parent and not running then
                SetMinimized(true)
            end
        end)
    end)

    if not ok then
        SetStatus("Loi: " .. tostring(err), Theme.Gold)
        ReleaseNousigiPause()
    elseif keepNousigiPaused then
        -- Phong ho: neu sau 90s van chua TP khoi sanh (Matchmaking bi huy) -> tu bat lai Nousigi!
        local holdTok = nousigiPauseToken
        task.delay(90, function()
            if Gui.Parent and nousigiPauseHeld and nousigiPauseToken == holdTok and IsLobby() then
                SetStatus("Cho TP qua lau -> tu dong bat lai Nousigi Auto Joiner.", Theme.Gold)
                ReleaseNousigiPause()
            end
        end)
    else
        ReleaseNousigiPause()
    end
    running = false
end

RunBtn.MouseButton1Click:Connect(function()
    task.spawn(function()
        RunDailyCheck(true)
    end)
end)

-- Auto-run khi vao sanh:
-- 1. Neu hom nay da luu xong het Daily + het Code -> KHONG pause Nousigi, nhuong luon trong 0s!
-- 2. Neu chua xong -> tam khoa Nousigi, cho GAME LOAD XONG HOAN TOAN roi moi kiem tra & xu ly!
task.spawn(function()
    local inLobby = WaitDetectLobby(15)
    if not inLobby then
        -- Vua TP vao man choi -> neu truoc do minh da bat Disable Auto Joiners o sanh thi tat tra lai ngay cho Nousigi!
        if Config.NousigiPausedByUs then
            ReleaseNousigiPause()
        end
        SetStatus("Dang trong man choi -> cho ve sanh (Nousigi dang chay).", Theme.Green)
        SetMinimized(true)
        return
    end

    if not Config.Enabled then
        if HasAnyLocalPendingCode() then
            AcquireNousigiPause()
            local loadedOk, s = WaitForGameFullyLoaded(45, function(msg)
                SetStatus(msg, Theme.Accent)
            end)
            if loadedOk and s then
                local got, _, needMisty = RedeemPendingCodes(s)
                if needMisty and Config.AutoMistyDayForCode and JoinMistyVillageDayMatchmaking() then
                    local holdTok = nousigiPauseToken
                    task.delay(90, function()
                        if Gui.Parent and nousigiPauseHeld and nousigiPauseToken == holdTok and IsLobby() then
                            ReleaseNousigiPause()
                        end
                    end)
                    return
                end
                ReleaseNousigiPause()
                if got > 0 then
                    SetStatus(("Acc [%s] TAT Daily, da tu nhap +%d code -> Da bat lai Nousigi."):format(LocalPlayer.Name, got), Theme.Green)
                else
                    SetStatus(("Acc [%s] dang TAT Auto Daily -> chi chay Nousigi."):format(LocalPlayer.Name), Theme.Muted)
                end
            else
                ReleaseNousigiPause()
                SetStatus(("Acc [%s] game chua load xong -> tra lai Nousigi."):format(LocalPlayer.Name), Theme.Gold)
            end
        else
            if Config.NousigiPausedByUs then
                ReleaseNousigiPause()
            end
            SetStatus(("Acc [%s] dang TAT Auto Daily -> chi chay Nousigi."):format(LocalPlayer.Name), Theme.Muted)
        end
        SetMinimized(true)
        return
    end

    -- Kiem tra nhanh file ngay hom nay TRUOC KHI pause Nousigi!
    local savedDay = LoadTodayDailyRecord()
    if IsDayRecordActiveForCycle(savedDay, nil) and savedDay.allDailyDone == true and not HasAnyLocalPendingCode() then
        if Config.NousigiPausedByUs then
            ReleaseNousigiPause()
        end
        SetStatus(("Hom nay (%s) acc [%s] da luu xong Daily -> nhuong Nousigi!"):format(savedDay.date, LocalPlayer.Name), Theme.Green)
        SetMinimized(true)
        return
    end

    AcquireNousigiPause()
    SetStatus("Vao sanh -> da tam khoa Nousigi, dang cho game load xong hoan toan...", Theme.Accent)
    RunDailyCheck(false)
end)

--// Qua ngay moi (Daily Reset 24h) khi dang dung o sanh:
--// 1. Bat su kien daily_quests_refreshed + quest_added tu server -> mo khoa ngay moi va tu chay lai!
pcall(function()
    local stc = ReplicatedStorage:WaitForChild("endpoints"):WaitForChild("server_to_client")
    local evRef = stc:FindFirstChild("daily_quests_refreshed")
    if evRef and evRef:IsA("RemoteEvent") then
        evRef.OnClientEvent:Connect(function(newCycleTime)
            if not Gui.Parent or not Config.Enabled or not IsLobby() then return end
            local fresh = MakeFreshDayRecord(GetVNDateStr(), tonumber(newCycleTime) or os.time())
            SaveDailyRecord(fresh)
            task.wait(2.0)
            RunDailyCheck(false)
        end)
    end
    local ev = stc:FindFirstChild("quest_added")
    if ev and ev:IsA("RemoteEvent") then
        ev.OnClientEvent:Connect(function(q)
            if not Gui.Parent or not Config.Enabled or not IsLobby() then return end
            if type(q) == "table" and q.quest_type == "daily" then
                task.wait(2.0)
                RunDailyCheck(false)
            end
        end)
    end
end)

--// 2. Vong lap nhe moi 60s khi dang o sanh (phong truong hop bo lo event reset 24h)
task.spawn(function()
    while Gui.Parent do
        task.wait(60)
        if Config.Enabled and IsLobby() and not running then
            local ready = IsGameFullyLoadedInLobby()
            if ready then
                local s, qd = FindQuestSources(2)
                local liveCycle = qd and tonumber(qd.last_daily_quest_time) or 0
                local savedDay = LoadTodayDailyRecord()
                local cycleExpired = not IsDayRecordActiveForCycle(savedDay, liveCycle)

                local list, okRead = GetDailyQuests(s, qd)
                if okRead then
                    local hasPending = false
                    for _, q in ipairs(list) do
                        if (Config.AutoClaimDaily and q.complete and not q.blockClaim)
                            or (Config.AutoSummonDaily and q.class == "summon_unit" and not q.complete and q.cur < q.req and (cycleExpired or not savedDay.summonDone))
                            or (Config.AutoChallengeSolo and q.class == "finish_any_challenge" and not q.complete and q.cur < q.req and (cycleExpired or not savedDay.challengeDone))
                        then
                            hasPending = true
                            break
                        end
                    end
                    if hasPending then
                        RunDailyCheck(false)
                    end
                end
            end
        end
    end
end)
