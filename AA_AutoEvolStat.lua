-- ============================================================================
-- AA_AutoEvolStat.lua (v1.0.0) — Anime Adventures Auto Farm 7500 Takedowns
-- & Auto Roll Stat Cube + Evolve + Discord Webhook + Re-Equip (Slots 4, 5, 6)
--
-- Chuc nang:
--   1. Whitelist theo ten tai khoan (khong nam trong list -> thoat ngay, 0 RAM).
--   2. Chi chay o Sanh (Lobby PlaceId 8304191830), cho game load du du lieu.
--   3. Tu dong bat "Disable Auto Joiners" cua Nousigi (crash-safe) truoc khi lam.
--   4. Kiem tra 3 loai unit: Fishi (ishmael), Water Goddess (aqua), Armored Crusader (darkness):
--      - Neu du >= 7,500 takedowns:
--        + Kiem tra Stat Cube (reroll_stat_all >= 1). Het Cube -> BO QUA, KHONG evol!
--        + Chua co do evol -> tu mua o Summer Market (5,000 Pearls/mon):
--            Fishi -> Captain's Hat (ishmael_hat)
--            Water Goddess -> Lotus Scepter (aqua_staff)
--            Armored Crusader -> Crusader Sword (darkness_sword)
--        + Roll All 1 lan (reroll_base_stats_all) truoc khi Evol.
--        + Evol unit (evolve_unit) -> doc 3 chi so + % sau Evol -> gui Discord Webhook
--          (ping <@UserId> neu co it nhat 1 dong tu S+ tro len: S+ / SS / SSS).
--   5. Auto Equip lai dung 3 slot cuoi (Slot 4, 5, 6 — giu nguyen Slot 1, 2, 3),
--      moi loai toi da 1 con chua evol; khong du 3 loai thi co loai nao gan loai do.
--   6. Tat "Disable Auto Joiners" tra quyen cho Nousigi join man tiep.
--
-- Cach dung (khuyen dung truyen Webhook qua getgenv() de khong lo link tren GitHub public):
--   getgenv().AA_EVOL_WEBHOOK      = "https://discord.com/api/webhooks/..."
--   getgenv().AA_EVOL_PING_USER_ID = "452715592558968842"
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
}

local DEFAULT_WEBHOOK_URL  = "" -- Nen truyen qua getgenv().AA_EVOL_WEBHOOK de giu bi mat!
local DEFAULT_PING_USER_ID = "452715592558968842"
local MIN_TAKEDOWNS        = 7500
local SKIP_LOCKED_UNITS    = true -- Khong dung vao unit da khoa PIN / auto-lock Unique
local DRY_RUN              = false -- Dat true (hoac getgenv().AA_EVOL_DRY_RUN = true) de test khong ton tai nguyen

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

-- ===== GENERATION GUARD (AN TOAN KHI RE-EXECUTE) =====
_G.__AA_AUTOEVOL_GEN = (_G.__AA_AUTOEVOL_GEN or 0) + 1
local MY_GEN = _G.__AA_AUTOEVOL_GEN

local function isAlive()
    return _G.__AA_AUTOEVOL_GEN == MY_GEN
end

local function log(msg)
    print("[AA-AutoEvol] " .. tostring(msg))
end

local function getEnvTable()
    if type(getgenv) == "function" then
        local ok, g = pcall(getgenv)
        if ok and type(g) == "table" then return g end
    end
    return {}
end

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

local function getWebhookUrl()
    local env = getEnvTable()
    local u = tostring(env.AA_EVOL_WEBHOOK or DEFAULT_WEBHOOK_URL or ""):gsub("^%s+", ""):gsub("%s+$", "")
    return u
end

local function getPingUserId()
    local env = getEnvTable()
    return tostring(env.AA_EVOL_PING_USER_ID or DEFAULT_PING_USER_ID or ""):gsub("%s+", "")
end

local function isDryRun()
    local env = getEnvTable()
    if env.AA_EVOL_DRY_RUN ~= nil then return env.AA_EVOL_DRY_RUN == true end
    return DRY_RUN == true
end

local function round1(n)
    return math.floor((tonumber(n) or 0) * 10 + 0.5) / 10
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

    local httpReq = request or http_request or (syn and syn.request) or (fluxus and fluxus.request) or (http and http.request)
    local STATE_FILE = "AA_AutoEvol_" .. userName:gsub("[^%w_%-]", "_") .. ".json"

    -- ===== PER-ACCOUNT CRASH-SAFE STATE (NOUSIGI PAUSE FLAG) =====
    local function readState()
        if type(isfile) == "function" and type(readfile) == "function" then
            local okEx, ex = pcall(isfile, STATE_FILE)
            if okEx and ex then
                local okR, raw = pcall(readfile, STATE_FILE)
                if okR and type(raw) == "string" and #raw > 1 then
                    local okD, tbl = pcall(function() return HttpService:JSONDecode(raw) end)
                    if okD and type(tbl) == "table" then return tbl end
                end
            end
        end
        return {}
    end

    local function writeState(tbl)
        if type(writefile) ~= "function" then return end
        local okE, raw = pcall(function() return HttpService:JSONEncode(tbl) end)
        if okE and type(raw) == "string" then
            pcall(writefile, STATE_FILE, raw)
        end
    end

    -- ===== NOUSIGI "Disable Auto Joiners" PAUSE / RESUME (CRASH-SAFE) =====
    local nousigiSettingsTbl = nil

    local function findNousigiSettingsTable()
        if type(nousigiSettingsTbl) == "table" and rawget(nousigiSettingsTbl, "Disable Auto Joiners") ~= nil then
            return nousigiSettingsTbl
        end
        local okG, env = pcall(getgenv)
        if okG and type(env) == "table" then
            local cfgObj = env.Config or env.Configuration or env.NousigiConfig
            if type(cfgObj) == "table" then
                local ajs = cfgObj["Auto Join Setting"]
                if type(ajs) == "table" and rawget(ajs, "Disable Auto Joiners") ~= nil then
                    nousigiSettingsTbl = ajs
                    return ajs
                end
            end
        end
        if type(getgc) == "function" then
            for _, t in ipairs(getgc(true)) do
                if type(t) == "table" and rawget(t, "Disable Auto Joiners") ~= nil and rawget(t, "Joiner Priority") ~= nil then
                    nousigiSettingsTbl = t
                    return t
                end
            end
        end
        return nil
    end

    local function findNousigiDisableCheckbox()
        local ng = CoreGui:FindFirstChild("Nousigi Hub GUI")
        if not ng then return nil end
        return ng:FindFirstChild("input-checkbox-Disable Auto Joiners", true)
    end

    local function getNousigiDisableState()
        local tbl = findNousigiSettingsTable()
        if tbl then
            return tbl["Disable Auto Joiners"] == true, true
        end
        local cb = findNousigiDisableCheckbox()
        if cb then
            local check = cb:FindFirstChild("check", true)
            if check and check:IsA("GuiObject") then
                return check.Visible == true, true
            end
        end
        return false, false
    end

    local function setNousigiDisableJoiners(targetBool)
        local cur, found = getNousigiDisableState()
        if not found then return false end
        if cur == targetBool then return true end

        local cb = findNousigiDisableCheckbox()
        if cb then
            local fired = false
            if type(firesignal) == "function" then
                pcall(function() firesignal(cb.Activated); fired = true end)
                if not fired then pcall(function() firesignal(cb.MouseButton1Click); fired = true end) end
            elseif type(getconnections) == "function" then
                for _, sig in ipairs({ cb.Activated, cb.MouseButton1Click }) do
                    local okC, conns = pcall(getconnections, sig)
                    if okC and type(conns) == "table" and #conns > 0 then
                        for _, c in ipairs(conns) do pcall(function() c:Fire() end); fired = true end
                        if fired then break end
                    end
                end
            end
            if fired then task.wait(0.2) end
        end

        local tbl = findNousigiSettingsTable()
        if tbl then tbl["Disable Auto Joiners"] = targetBool end
        local after = getNousigiDisableState()
        return after == targetBool
    end

    local function patchNousigiConfigFileFalse()
        if type(isfile) ~= "function" or type(readfile) ~= "function" or type(writefile) ~= "function" then return end
        local p = "Nousigi Hub/" .. userName .. "_AnimeAdventures.json"
        local okEx, ex = pcall(isfile, p)
        if not (okEx and ex) then return end
        local okR, raw = pcall(readfile, p)
        if okR and type(raw) == "string" and raw:find('"Disable Auto Joiners"%s*:%s*true') then
            local fixed = raw:gsub('("Disable Auto Joiners"%s*:%s*)true', '%1false', 1)
            pcall(writefile, p, fixed)
        end
    end

    local activeGuard = false
    local function pauseNousigi()
        local st = readState()
        local cur, found = getNousigiDisableState()
        if found and cur == true and st.NousigiPausedByUs ~= true then
            log("Nousigi Disable Auto Joiners da bat san boi nguoi dung -> giu nguyen.")
            return
        end
        st.NousigiPausedByUs = true
        writeState(st)
        activeGuard = true
        setNousigiDisableJoiners(true)

        -- Canh giu nhe phong truong hop Nousigi load cham hon script 1-6s
        task.spawn(function()
            local deadline = os.clock() + 20
            while activeGuard and isAlive() and os.clock() < deadline do
                local c, f = getNousigiDisableState()
                if f and not c then
                    setNousigiDisableJoiners(true)
                end
                task.wait(0.4)
            end
        end)
    end

    local function resumeNousigi()
        activeGuard = false
        local st = readState()
        if st.NousigiPausedByUs ~= true then return end
        local deadline = os.clock() + 12
        while isAlive() and os.clock() < deadline do
            local cur, found = getNousigiDisableState()
            if found then
                if cur then setNousigiDisableJoiners(false) end
                break
            end
            task.wait(0.5)
        end
        patchNousigiConfigFileFalse()
        st.NousigiPausedByUs = false
        writeState(st)
        log("Da tat Disable Auto Joiners -> tra quyen lai cho Nousigi!")
    end

    -- Neu vua vao man choi (khong phai Sanh): dam bao khoi phuc Nousigi neu lan truoc crash o Sanh, roi dung.
    if game.PlaceId ~= LOBBY_PLACE_ID then
        local st = readState()
        if st.NousigiPausedByUs == true then
            resumeNousigi()
        end
        return
    end

    log("Bat dau chay tren acc '" .. userName .. "'" .. (isDryRun() and " [DRY-RUN]" or "") .. "...")

    -- ===== HELPERS DOC DU LIEU GAME & GOI REMOTE =====
    local endpoints = ReplicatedStorage:WaitForChild("endpoints", 25)
    local c2s = endpoints and endpoints:WaitForChild("client_to_server", 15)
    if not c2s then
        log("Khong tim thay endpoints.client_to_server -> dung.")
        return
    end

    local Loader = nil
    local traitCore = nil
    pcall(function()
        Loader = require(ReplicatedStorage:WaitForChild("src", 15):WaitForChild("Loader", 10))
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

    local function calcUnitStatRank(unitId, statKey, rawVal)
        if type(rawVal) ~= "number" or rawVal ~= rawVal then return "?", 0 end
        local pct = round1((rawVal - 1) * 100)
        if traitCore and type(traitCore.calculate_stat_rank) == "function" and unitId then
            local okR, r = pcall(traitCore.calculate_stat_rank, unitId, nil, statKey, rawVal)
            if okR and type(r) == "string" and r ~= "" then
                return r, pct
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

    local function fmtPct(p)
        local n = tonumber(p) or 0
        return string.format("%s%.1f%%", n >= 0 and "+" or "", n)
    end

    local function sendEvolWebhook(targetInfo, unitObj, cubesLeft, pearlsLeft)
        local url = getWebhookUrl()
        if url == "" or not httpReq then
            log("Bo qua Webhook (chua cau hinh AA_EVOL_WEBHOOK hoac thieu http request).")
            return
        end

        local ts = type(unitObj.trait_stats) == "table" and unitObj.trait_stats or {}
        local uid = tostring(unitObj.unit_id or targetInfo.evolvedId)
        local gD, pD = calcUnitStatRank(uid, "potency_stat", ts.potency_stat)
        local gS, pS = calcUnitStatRank(uid, "speed_stat",   ts.speed_stat)
        local gR, pR = calcUnitStatRank(uid, "range_stat",   ts.range_stat)

        local oD = GRADE_ORDER[gD] or 0
        local oS = GRADE_ORDER[gS] or 0
        local oR = GRADE_ORDER[gR] or 0
        local bestOrd = math.max(oD, oS, oR)
        local isHigh = bestOrd >= 12 -- S+ (12), SS (13), SSS (14)

        local color = 0x64748B
        local titleTag = ""
        if bestOrd >= 14 then
            color = 0xFACC15
            titleTag = " [SSS!]"
        elseif bestOrd >= 13 then
            color = 0x22D3EE
            titleTag = " [SS!]"
        elseif bestOrd >= 12 then
            color = 0x818CF8
            titleTag = " [S+!]"
        end

        local pingId = getPingUserId()
        local contentStr = (isHigh and pingId ~= "") and ("<@" .. pingId .. "> Ra stat cao tu **S+** tro len!") or ""
        local shinyTag = (unitObj.shiny == true) and " ✨ [Shiny]" or ""
        local td = tonumber(unitObj.total_takedowns) or 0

        local payload = {
            username = "AA Auto Evol Stat",
            content  = contentStr,
            embeds   = {{
                title = (isHigh and "🔥 " or "✅ ") .. targetInfo.evolvedName .. shinyTag .. titleTag,
                color = color,
                fields = {
                    { name = "Tai khoan",  value = "**" .. userName .. "**", inline = true },
                    { name = "Takedowns",  value = tostring(td),             inline = true },
                    { name = "Stat Cubes", value = tostring(cubesLeft),      inline = true },
                    { name = "⚔️ DMG",     value = string.format("**%s** (`%s`)", gD, fmtPct(pD)), inline = true },
                    { name = "⏱️ SPA",     value = string.format("**%s** (`%s`)", gS, fmtPct(pS)), inline = true },
                    { name = "🎯 RNG",     value = string.format("**%s** (`%s`)", gR, fmtPct(pR)), inline = true },
                },
                footer = { text = string.format("Summer Pearls con lai: %d", pearlsLeft) },
                timestamp = os.date("!%Y-%m-%dT%H:%M:%SZ"),
            }},
        }

        local okEnc, body = pcall(function() return HttpService:JSONEncode(payload) end)
        if not okEnc or not body then return end

        local okH, resp = pcall(function()
            return httpReq({
                Url     = url,
                Method  = "POST",
                Headers = { ["Content-Type"] = "application/json" },
                Body    = body,
            })
        end)
        if okH and type(resp) == "table" and tonumber(resp.StatusCode) and tonumber(resp.StatusCode) < 300 then
            log(string.format("Da gui Webhook (%s | DMG %s %s | SPA %s %s | RNG %s %s | Ping=%s)",
                targetInfo.evolvedName, gD, fmtPct(pD), gS, fmtPct(pS), gR, fmtPct(pR), tostring(isHigh)))
        else
            log("Gui Webhook that bai: " .. tostring(type(resp) == "table" and resp.StatusCode or resp))
        end
    end

    -- ===== CHO LOAD DU DU LIEU COLLECTION + INVENTORY =====
    local session, col = nil, nil
    local loadDeadline = os.clock() + 45
    while isAlive() and os.clock() < loadDeadline do
        session, col = findSessionAndCollection()
        if session and col and type(col.owned_units) == "table" and next(col.owned_units) ~= nil and type(col.equipped_units) == "table" then
            break
        end
        task.wait(0.5)
    end
    if not (session and col and type(col.owned_units) == "table" and type(col.equipped_units) == "table") then
        log("Het thoi gian cho load Collection/Inventory -> dung.")
        return
    end

    -- Cho them 1.5s de Nousigi / UI on dinh
    task.wait(1.5)
    if not isAlive() then return end

    local dry = isDryRun()

    -- LUON doc bang live (AA thay the reference moi cho equipped_units / owned_units sau moi thao tac!)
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

    -- Tap UUID dang nam o Slot 1, 2, 3 -> TUYET DOI KHONG DUNG VAO!
    local protectedUuids = {}
    do
        local eq0 = getEquipped()
        for _, s in ipairs({ "1", "2", "3" }) do
            local u = eq0[s]
            if type(u) == "string" and u ~= "" then
                protectedUuids[u] = true
            end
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
        if not okR or type(resR) ~= "table" then
            return true, "fallback" -- neu remote loi tam thoi thi khong chan oan
        end
        for _, id in pairs(resR) do
            if tostring(id) == tostring(targetUuid) then
                return true, "verified"
            end
        end
        return false, "not_ready"
    end

    local function collectReadyQueue()
        local owned = getOwned()
        local equipped = getEquipped()
        local q = {}
        local seen = {}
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

        local toEquip = {}
        local usedPick = {}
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
            log(string.format("Dang thao Slot %s (%s)%s...", slotLabel, targetUuid, attempt > 1 and (" [thu lai #" .. attempt .. "]") or ""))
            local okU, resU = invokeRemote("unequip_unit", targetUuid)
            if not okU then
                log("Loi thao Slot " .. slotLabel .. ": " .. tostring(resU))
            end
            local dead = os.clock() + 2.5
            while os.clock() < dead do
                if not findEquippedSlotOf(targetUuid) then
                    task.wait(0.65) -- cooldown server de tranh bi bo qua o lenh tiep theo
                    return true
                end
                task.wait(0.15)
            end
            task.wait(0.75)
        end
        log("Khong the thao Slot " .. slotLabel .. " sau 3 lan thu.")
        return false
    end

    local function equipVerified(item)
        for attempt = 1, 3 do
            if findEquippedSlotOf(item.uuid) then return true end
            log(string.format("Dang trang bi %s (%d/%d takedowns)%s...",
                item.meta.name, item.td, MIN_TAKEDOWNS, attempt > 1 and (" [thu lai #" .. attempt .. "]") or ""))
            local okE, resE = invokeRemote("equip_unit", item.uuid)
            if not okE then
                log("Loi trang bi " .. item.meta.name .. ": " .. tostring(resE))
            end
            local dead = os.clock() + 2.5
            while os.clock() < dead do
                local placedSlot = findEquippedSlotOf(item.uuid)
                if placedSlot then
                    log(string.format("Da trang bi %s vao Slot %s!", item.meta.name, placedSlot))
                    task.wait(0.65) -- cooldown server de tranh bi bo qua o lenh tiep theo
                    return true
                end
                task.wait(0.15)
            end
            task.wait(0.75)
        end
        log("Khong the trang bi " .. item.meta.name .. " sau 3 lan thu.")
        return false
    end

    -- Quet nhanh truoc de biet co viec thuc su can lam khong -> tranh khoa/mo Nousigi vo ich!
    local preReady = collectReadyQueue()
    local _, preEquip = planSlotEquips()
    local preCubes = getItemCount(session, STAT_CUBE_ITEM_ID)
    local prePearls = getSummerPearls()
    local actionableReady = 0
    if preCubes >= 1 then
        for _, entry in ipairs(preReady) do
            if getItemCount(session, entry.meta.itemId) >= 1 or prePearls >= entry.meta.itemCost then
                actionableReady += 1
            end
        end
    end

    if actionableReady == 0 and #preEquip == 0 then
        log(string.format("Khong co unit can evol (%d du td | Cubes: %d | Pearls: %d) va Slot 4-6 da toi uu -> giu nguyen Nousigi.",
            #preReady, preCubes, prePearls))
        if not dry and readState().NousigiPausedByUs == true then
            resumeNousigi()
        end
        return
    end

    -- ===== CHI KHOA NOUSIGI KHI CO VIEC CAN LAM -> LUON MO KHOA LAI =====
    if not dry then
        pauseNousigi()
        task.wait(0.35)
    end

    local function runPipeline()
        -- --------------------------------------------------------------------
        -- BUOC 1: QUET & EVOL CAC UNIT MUC TIEU DA DU >= 7,500 TAKEDOWNS
        -- --------------------------------------------------------------------
        local readyQueue = collectReadyQueue()
        log(string.format("Tim thay %d unit chua evol da du >= %d takedowns | Stat Cubes: %d | Pearls: %d",
            #readyQueue, MIN_TAKEDOWNS, getItemCount(session, STAT_CUBE_ITEM_ID), getSummerPearls()))

        for _, entry in ipairs(readyQueue) do
            if not isAlive() then break end
            local uuid = entry.uuid
            local meta = entry.meta
            local uObj = getOwned()[uuid]
            if type(uObj) == "table" and uObj.unit_id == meta.unitId then
                local cubes = getItemCount(session, STAT_CUBE_ITEM_ID)
                if cubes < 1 then
                    log(string.format("[BO QUA] %s (%s) du %d takedowns nhung HET Stat Cube (0) -> KHONG evol!",
                        meta.name, uuid, entry.td))
                else
                    -- Kiem tra / mua do evol neu chua co
                    local hasItem = getItemCount(session, meta.itemId) >= 1
                    if not hasItem then
                        local pearls = getSummerPearls()
                        if pearls < meta.itemCost then
                            log(string.format("[BO QUA] %s thieu %s & khong du Summer Pearls (%d/%d).",
                                meta.name, meta.itemName, pearls, meta.itemCost))
                        elseif dry then
                            log(string.format("[DRY-RUN] Se mua 1x %s (%s) gia %d Pearls.", meta.itemName, meta.itemId, meta.itemCost))
                            hasItem = true
                        else
                            log(string.format("Dang mua 1x %s (%s)...", meta.itemName, meta.itemId))
                            local okBuy, resBuy = invokeRemote("buy_item_generic", meta.itemId, "event", "event_shop", "1")
                            if not okBuy then
                                log("Loi mua " .. meta.itemName .. ": " .. tostring(resBuy))
                            else
                                local wDead = os.clock() + 5
                                while os.clock() < wDead do
                                    if getItemCount(session, meta.itemId) >= 1 then hasItem = true; break end
                                    task.wait(0.25)
                                end
                            end
                        end
                    end

                    if hasItem then
                        if dry then
                            log(string.format("[DRY-RUN] Se Roll All (1 Stat Cube) + Evol %s (%s) -> gui Webhook.", meta.name, uuid))
                        else
                            -- Xac nhan voi server unit da san sang evol truoc khi ton Stat Cube!
                            local srvReady = isServerEvolveReady(uuid)
                            if not srvReady then
                                task.wait(0.5)
                                srvReady = isServerEvolveReady(uuid)
                            end
                            if not srvReady then
                                log(string.format("[BO QUA] Server bao %s (%s) chua san sang evol -> KHONG ton Stat Cube!", meta.name, uuid))
                            else
                                -- 1. Roll All 1 lan truoc khi Evol
                                log(string.format("Dang Roll All 1 lan cho %s...", meta.name))
                                local okRoll, resRoll = invokeRemote("reroll_base_stats_all", uuid)
                                if not okRoll then
                                    log("Loi Roll All cho " .. meta.name .. ": " .. tostring(resRoll) .. " -> bo qua Evol de an toan!")
                                else
                                    task.wait(0.75)
                                    -- 2. Evol unit
                                    log(string.format("Dang Evol %s -> %s...", meta.name, meta.evolvedName))
                                    local okEv, resEv = invokeRemote("evolve_unit", uuid)
                                    if not okEv then
                                        log("Loi Evol " .. meta.name .. ": " .. tostring(resEv))
                                    else
                                        -- Cho server cap nhat unit_id thanh evolvedId (doc live tu getOwned())
                                        local evolvedOk = false
                                        local eDead = os.clock() + 6
                                        while os.clock() < eDead do
                                            local curU = getOwned()[uuid]
                                            if type(curU) == "table" and curU.unit_id == meta.evolvedId then
                                                evolvedOk = true
                                                uObj = curU
                                                break
                                            end
                                            task.wait(0.25)
                                        end
                                        if evolvedOk then
                                            log("Evol thanh cong " .. meta.evolvedName .. "!")
                                            sendEvolWebhook(meta, uObj, getItemCount(session, STAT_CUBE_ITEM_ID), getSummerPearls())
                                            task.wait(0.65)
                                        else
                                            log("Khong thay xac nhan unit_id sau Evol cho " .. meta.name .. " (" .. uuid .. ").")
                                        end
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end

        -- --------------------------------------------------------------------
        -- BUOC 2: AUTO EQUIP 3 SLOT CUOI (4, 5, 6) — MOI LOAI 1 CON CHUA EVOL
        -- Giu nguyen Slot 1, 2, 3. Khong du 3 loai -> co loai nao gan loai do.
        -- --------------------------------------------------------------------
        local keepByType, toEquip = planSlotEquips()
        for _, meta in ipairs(TARGETS) do
            if keepByType[meta.unitId] then
                log(string.format("Giu nguyen %s (Slot %s | %d/%d takedowns).",
                    meta.name, keepByType[meta.unitId].slot, keepByType[meta.unitId].td, MIN_TAKEDOWNS))
            else
                local hasCand = false
                for _, item in ipairs(toEquip) do
                    if item.meta.unitId == meta.unitId then hasCand = true; break end
                end
                if not hasCand then
                    log("Khong con con " .. meta.name .. " chua evol (< " .. MIN_TAKEDOWNS .. " takedowns) trong tui.")
                end
            end
        end

        if #toEquip > 0 then
            -- Thao cac con o Slot 4, 5, 6 KHONG nam trong keepByType (chi thao dung so luong slot can cho toEquip!)
            local eqNow = getEquipped()
            local freeSlots = 0
            local removable = {}
            for _, s in ipairs({ "4", "5", "6" }) do
                local uuid = eqNow[s]
                if not uuid or uuid == "" then
                    freeSlots += 1
                else
                    local isKept = false
                    for _, kInfo in pairs(keepByType) do
                        if kInfo.uuid == uuid then isKept = true; break end
                    end
                    if not isKept then
                        table.insert(removable, { slot = s, uuid = uuid })
                    end
                end
            end

            local needFree = math.max(0, #toEquip - freeSlots)
            for i = 1, math.min(needFree, #removable) do
                local rem = removable[i]
                if dry then
                    log(string.format("[DRY-RUN] Se thao Slot %s (%s).", rem.slot, rem.uuid))
                else
                    unequipVerified(rem.slot, rem.uuid)
                end
            end

            for _, item in ipairs(toEquip) do
                if dry then
                    log(string.format("[DRY-RUN] Se trang bi %s (%s | %d/%d takedowns).", item.meta.name, item.uuid, item.td, MIN_TAKEDOWNS))
                else
                    equipVerified(item)
                end
            end
        end
    end

    local okRun, errRun = xpcall(runPipeline, debug.traceback)
    if not okRun then
        log("LOI trong luc chay: " .. tostring(errRun))
    end

    if not dry then
        resumeNousigi()
    end
    log("Hoan tat luot kiem tra tai Sanh!")
end)
