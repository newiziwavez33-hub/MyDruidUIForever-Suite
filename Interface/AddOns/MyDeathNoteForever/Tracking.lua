local _, NS = ...

-- ============================================================================
-- Coordinates, Guilds, Enemy Spec Heuristic, Threat, Chat, GearScore, Inspect & /who
-- ============================================================================

local IsSecret          = NS.IsSecret
local SafeStr           = NS.SafeStr
local NonEmptyStr       = NS.NonEmptyStr
local SafeNum           = NS.SafeNum
local SafeBool          = NS.SafeBool
local WipeTable         = NS.WipeTable
local Trim              = NS.Trim
local LowerUTF8         = NS.LowerUTF8
local NormalizeName     = NS.NormalizeName
local GetUnitFullName   = NS.GetUnitFullName
local PrintMsg          = NS.PrintMsg
local GetZoneDisplay    = NS.GetZoneDisplay
local IsForeverClient   = NS.IsForeverClient
local IsPlateForbidden  = NS.IsPlateForbidden
local GetPlateUnit      = NS.GetPlateUnit
local InitDB            = NS.InitDB
local L                 = NS.L
local FindEntry         = NS.FindEntry
local FindEntryByGUID   = NS.FindEntryByGUID
local UpsertTarget      = NS.UpsertTarget
local S                 = NS.State

local function ExtractVectorXY(pos)
    if not pos or IsSecret(pos) then return nil, nil end
    local tp = type(pos)
    if tp ~= "table" and tp ~= "userdata" then return nil, nil end
    if pos.GetXY then
        local okXY, px, py = pcall(pos.GetXY, pos)
        if okXY then return SafeNum(px), SafeNum(py) end
    end
    return SafeNum(pos.x), SafeNum(pos.y)
end
NS.ExtractVectorXY = ExtractVectorXY

local function CaptureMapCoords(unit)
    if not C_Map or not C_Map.GetBestMapForUnit or not C_Map.GetPlayerMapPosition then
        return nil, nil, nil, nil
    end
    local mapID = nil
    if unit and UnitExists and SafeBool(UnitExists(unit)) == true then
        local okU, uMap = pcall(C_Map.GetBestMapForUnit, unit)
        if okU then mapID = SafeNum(uMap) end
    end
    if not mapID or mapID <= 0 then
        local okP, pMap = pcall(C_Map.GetBestMapForUnit, "player")
        if okP then mapID = SafeNum(pMap) end
    end
    if not mapID or mapID <= 0 then return nil, nil, nil, nil end

    local x, y = nil, nil
    if unit and UnitExists and SafeBool(UnitExists(unit)) == true then
        local okPos, pos = pcall(C_Map.GetPlayerMapPosition, mapID, unit)
        if okPos then
            local px, py = ExtractVectorXY(pos)
            if px and py and (px > 0 or py > 0) and px >= 0 and px <= 1 and py >= 0 and py <= 1 then
                x, y = px, py
            end
        end
    end
    if not x or not y then
        local okPos, pos = pcall(C_Map.GetPlayerMapPosition, mapID, "player")
        if okPos then
            local px, py = ExtractVectorXY(pos)
            if px and py and (px > 0 or py > 0) and px >= 0 and px <= 1 and py >= 0 and py <= 1 then
                x, y = px, py
            end
        end
    end
    if not x or not y then return nil, nil, nil, nil end

    local mapName = nil
    if C_Map.GetMapInfo then
        local okI, info = pcall(C_Map.GetMapInfo, mapID)
        if okI and type(info) == "table" then
            mapName = SafeStr(info.name)
        end
    end
    return mapID, x, y, mapName
end
NS.CaptureMapCoords = CaptureMapCoords

local function RecordEnemyLocation(entry, unit, fallbackCoords)
    if not entry then return false end
    local mapID, x, y, mapName = CaptureMapCoords(unit)
    if (not mapID or not x or not y) and type(fallbackCoords) == "table" then
        mapID = SafeNum(fallbackCoords.mapID)
        x = SafeNum(fallbackCoords.mapX)
        y = SafeNum(fallbackCoords.mapY)
        mapName = SafeStr(fallbackCoords.coordZone)
    end
    if mapID and mapID > 0 and x and y then
        local tsNow = time and SafeNum(time()) or 0
        entry.mapID = mapID
        entry.mapX = x
        entry.mapY = y
        entry.coordUpdatedAt = tsNow
        if mapName and mapName ~= "" then
            entry.coordZone = mapName
            if not entry.zone or entry.zone == "" or entry.zone == "Неизвестно" then
                entry.zone = mapName
            end
        end
        if type(entry.trail) ~= "table" then entry.trail = {} end
        local lastPt = entry.trail[#entry.trail]
        local movedFar = true
        if lastPt and lastPt.mapID == mapID then
            local d2 = (lastPt.mapX - x) ^ 2 + (lastPt.mapY - y) ^ 2
            movedFar = (d2 > 0.000225) or ((tsNow - (lastPt.at or 0)) >= 60)
        end
        if movedFar then
            entry.trail[#entry.trail + 1] = {
                mapID = mapID, mapX = x, mapY = y,
                zone = mapName or entry.zone, at = tsNow,
            }
            while #entry.trail > 5 do table.remove(entry.trail, 1) end
        end
        return true
    end
    return false
end
NS.RecordEnemyLocation = RecordEnemyLocation

local function GetUnitGuildSafe(unit)
    if not unit or not GetGuildInfo or not UnitExists or SafeBool(UnitExists(unit)) ~= true then
        return nil
    end
    local ok, gName = pcall(GetGuildInfo, unit)
    gName = ok and SafeStr(gName)
    if gName and gName ~= "" then return gName end
    return nil
end
NS.GetUnitGuildSafe = GetUnitGuildSafe

local function IsGuildTracked(guildName)
    local db = _G.MyDeathNoteForeverDB
    if not guildName or guildName == "" or not db or type(db.guilds) ~= "table" then
        return false
    end
    local gKey = LowerUTF8(Trim(guildName))
    local g = gKey ~= "" and db.guilds[gKey]
    return g ~= nil and g.tracked ~= false
end
NS.IsGuildTracked = IsGuildTracked

local function ToggleGuildTrack(guildName)
    local db = InitDB()
    local clean = Trim(guildName or "")
    if clean == "" then return false end
    local gKey = LowerUTF8(clean)
    local cur = db.guilds[gKey]
    local isNowTracked
    if cur and cur.tracked ~= false then
        db.guilds[gKey] = nil
        isNowTracked = false
    else
        db.guilds[gKey] = {
            key = gKey, name = clean, tracked = true,
            addedAt = time and SafeNum(time()) or 0,
        }
        isNowTracked = true
    end
    NS.NotifyDataChanged("list")
    return isNowTracked, clean
end
NS.ToggleGuildTrack = ToggleGuildTrack

-- Forever 1.60.1 signature spell -> archetype/spec inference (works even when CanInspect is blocked on enemies)
local SPEC_BY_SPELL_ID = {
    [12294] = "Оружие",   [46924] = "Оружие",   [23881] = "Неистовство", [12867] = "Неистовство", [20243] = "Защита", [871] = "Защита",
    [31884] = "Воздаяние", [35395] = "Воздаяние", [53385] = "Воздаяние", [20473] = "Свет", [53563] = "Свет", [31935] = "Защита",
    [53209] = "Стрельба", [19506] = "Стрельба", [19574] = "Повелитель зверей", [53301] = "Выживание", [3674] = "Выживание",
    [1329]  = "Ликвидация", [51713] = "Скрытность", [14185] = "Скрытность", [36554] = "Скрытность", [13877] = "Бой", [51690] = "Бой",
    [15473] = "Тьма",     [34914] = "Тьма",     [47585] = "Тьма",     [47540] = "Послушание", [33206] = "Послушание", [34861] = "Свет",
    [49203] = "Лёд",      [49206] = "Нечестивость", [55050] = "Кровь", [55233] = "Кровь",
    [51490] = "Стихии",   [51533] = "Совершенствование", [17364] = "Совершенствование", [974] = "Исцеление", [61295] = "Исцеление",
    [12042] = "Тайная магия", [44425] = "Тайная магия", [44457] = "Огонь", [11129] = "Огонь", [44572] = "Лёд", [31687] = "Лёд",
    [30108] = "Колдовство", [48181] = "Колдовство", [47241] = "Демонология", [17962] = "Разрушение", [50796] = "Разрушение",
    [24858] = "Баланс",   [48505] = "Баланс",   [33891] = "Исцеление", [48438] = "Исцеление", [33917] = "Сила зверя", [50334] = "Сила зверя",
}

local SPEC_BY_SPELL_NAME = {
    ["смертельный удар"] = "Оружие", ["вихрь клинков"] = "Оружие", ["mortal strike"] = "Оружие", ["bladestorm"] = "Оружие",
    ["жажда крови"] = "Неистовство", ["bloodthirst"] = "Неистовство",
    ["гнев карателя"] = "Воздаяние", ["удар воина света"] = "Воздаяние", ["божественная буря"] = "Воздаяние", ["частица света"] = "Свет",
    ["расправа"] = "Ликвидация", ["танец теней"] = "Скрытность", ["шаг сквозь тень"] = "Скрытность", ["череда убийств"] = "Бой",
    ["облик тьмы"] = "Тьма", ["сближение с тьмой"] = "Тьма", ["shadowform"] = "Тьма", ["исповедь"] = "Послушание", ["подавление боли"] = "Послушание",
    ["облик лунного совуха"] = "Баланс", ["звездопад"] = "Баланс", ["moonkin form"] = "Баланс", ["древо жизни"] = "Исцеление", ["берсерк"] = "Сила зверя",
    ["метаморфоза"] = "Демонология", ["стрела хаоса"] = "Разрушение", ["блуждающий дух"] = "Колдовство",
    ["мощь тайной магии"] = "Тайная магия", ["живая бомба"] = "Огонь", ["глубокая заморозка"] = "Лёд",
    ["гром и молния"] = "Стихии", ["удар бури"] = "Совершенствование", ["быстрина"] = "Исцеление",
}

local function InferSpecFromSpell(spellId, spellName)
    local id = SafeNum(spellId)
    if id and SPEC_BY_SPELL_ID[id] then
        return SPEC_BY_SPELL_ID[id]
    end
    local nm = SafeStr(spellName)
    if nm and nm ~= "" then
        local low = LowerUTF8(nm)
        if SPEC_BY_SPELL_NAME[low] then
            return SPEC_BY_SPELL_NAME[low]
        end
    end
    return nil
end
NS.InferSpecFromSpell = InferSpecFromSpell

local function ExtractUnitSpec(unit, lffRecord)
    if type(lffRecord) == "table" and type(lffRecord.talents) == "table" and SafeStr(lffRecord.talents.name) then
        return SafeStr(lffRecord.talents.name)
    end
    if LibStub then
        local LFF = LibStub("LibFroznFunctions-1.0", true)
        if LFF and type(LFF.GetTalents) == "function" and unit then
            local ok, t = pcall(LFF.GetTalents, LFF, unit)
            if ok and type(t) == "table" and SafeStr(t.name) then
                return SafeStr(t.name)
            end
        end
    end
    if unit and GetInspectSpecialization and GetSpecializationInfoByID then
        local okS, specID = pcall(GetInspectSpecialization, unit)
        specID = okS and SafeNum(specID)
        if specID and specID > 0 and specID < 1400 then -- Forever returns generic class spec IDs >= 1400
            local okI, _, specName = pcall(GetSpecializationInfoByID, specID)
            specName = okI and SafeStr(specName)
            if specName and specName ~= "" then
                return specName
            end
        end
    end
    return nil
end
NS.ExtractUnitSpec = ExtractUnitSpec

local function ComputeThreatRating(entry)
    if not entry then return nil, nil end
    local pLvl = UnitLevel and SafeNum(UnitLevel("player")) or 60
    local eLvl = SafeNum(entry.level)
    local eGS  = SafeNum(entry.gearScore)
    local eIL  = SafeNum(entry.avgILvl)

    if eLvl and pLvl and eLvl > 0 and pLvl > 0 then
        if (eLvl - pLvl) >= 4 then
            return "Опасен", "ffff4455"
        elseif (pLvl - eLvl) >= 5 then
            return "Легко", "ff4ade80"
        end
    end
    if eGS and eGS > 0 and S.cachedSelfGS and S.cachedSelfGS > 0 then
        local ratio = eGS / S.cachedSelfGS
        if ratio >= 1.15 then
            return "Опасен", "ffff4455"
        elseif ratio <= 0.85 then
            return "Легко", "ff4ade80"
        else
            return "Равный", "fff5b841"
        end
    end
    if eIL and eIL > 0 and S.cachedSelfILvl and S.cachedSelfILvl > 0 then
        local diff = eIL - S.cachedSelfILvl
        if diff >= 15 then
            return "Опасен", "ffff4455"
        elseif diff <= -15 then
            return "Легко", "ff4ade80"
        else
            return "Равный", "fff5b841"
        end
    end
    if (SafeNum(entry.killsOnMe) or 0) > (SafeNum(entry.myKills) or 0) then
        return "Опасен", "ffff4455"
    elseif eLvl and pLvl and eLvl > 0 and pLvl > 0 and math.abs(eLvl - pLvl) <= 3 then
        return "Равный", "fff5b841"
    end
    return nil, nil
end
NS.ComputeThreatRating = ComputeThreatRating

local function IsInSanctuary()
    local rc = S.runtimeCache
    local now = GetTime and SafeNum(GetTime()) or 0
    if rc.sanctuaryAt >= 0 and (now - rc.sanctuaryAt) < 0.5 then
        return rc.sanctuaryVal
    end
    local res = false
    local pvpFn = (C_PvP and C_PvP.GetZonePVPInfo) or GetZonePVPInfo
    if pvpFn then
        local okZ, pvpType = pcall(pvpFn)
        if okZ and SafeStr(pvpType) == "sanctuary" then res = true end
    end
    rc.sanctuaryAt = now
    rc.sanctuaryVal = res
    return res
end
NS.IsInSanctuary = IsInSanctuary

local function IsOnBattleground()
    local rc = S.runtimeCache
    local now = GetTime and SafeNum(GetTime()) or 0
    if rc.bgAt >= 0 and (now - rc.bgAt) < 0.5 then
        return rc.bgVal
    end
    local res = false
    if IsInInstance then
        local ok, inInst, instType = pcall(IsInInstance)
        if ok and SafeBool(inInst) == true then
            local it = SafeStr(instType)
            if it == "pvp" or it == "arena" then res = true end
        end
    end
    if not res and C_PvP then
        local checks = { C_PvP.IsBattleground, C_PvP.IsArena, C_PvP.IsRatedBattleground, C_PvP.IsActiveBattlefieldArena }
        for i = 1, #checks do
            if checks[i] then
                local okB, isBG = pcall(checks[i])
                if okB and SafeBool(isBG) == true then res = true; break end
            end
        end
    end
    if not res and IsActiveBattlefieldArena then
        local okA, isAr = pcall(IsActiveBattlefieldArena)
        if okA and SafeBool(isAr) == true then res = true end
    end
    if not res and UnitInBattleground then
        local okU, idx = pcall(UnitInBattleground, "player")
        if okU and (SafeNum(idx) or SafeBool(idx) == true) then res = true end
    end
    rc.bgAt = now
    rc.bgVal = res
    return res
end
NS.IsOnBattleground = IsOnBattleground

-- ============================================================================
-- Chat Announce & Import/Export
-- ============================================================================

do
    local lastAutoChatAt = {}

    local function SendChatSafe(text, chatType, targetOrChannel)
        local sendFn = (C_ChatInfo and C_ChatInfo.SendChatMessage) or SendChatMessage
        if not sendFn then return false end
        local ok, res = pcall(sendFn, text, chatType, nil, targetOrChannel)
        if not ok then return false end
        if res == false then return false end
        return true
    end

    local function FindChannelInList(targetName, ...)
        local n = select("#", ...)
        if n <= 0 then return nil end
        local step = (type(select(3, ...)) == "string") and 2 or 3
        local lowTarget = targetName and LowerUTF8(targetName) or nil
        for i = 1, n, step do
            local id = SafeNum(select(i, ...))
            local name = SafeStr(select(i + 1, ...))
            local disabled = (step == 3) and SafeBool(select(i + 2, ...)) or false
            if id and id > 0 and name and not disabled and lowTarget then
                local lowName = LowerUTF8(name)
                if lowName == lowTarget or lowName:find(lowTarget, 1, true) == 1 then
                    return id
                end
            end
        end
        return nil
    end

    local function GetGeneralChannelID()
        if GetChannelName then
            local candidates = { "Общий", "General", "общий", "general" }
            for i = 1, #candidates do
                local cId = SafeNum(GetChannelName(candidates[i]))
                if cId and cId > 0 then return cId end
            end
        end
        if EnumerateServerChannels and GetChannelList then
            local general = SafeStr(EnumerateServerChannels())
            if general then
                local found = FindChannelInList(general, GetChannelList())
                if found then return found end
            end
        end
        if GetChannelName then
            local id = SafeNum(GetChannelName(1))
            if id and id > 0 then return id end
        end
        return nil
    end

    local function BuildMapPinChatLink(mID, mX, mY)
        mID, mX, mY = SafeNum(mID), SafeNum(mX), SafeNum(mY)
        if not mID or mID <= 0 or not mX or not mY or mX < 0 or mX > 1 or mY < 0 or mY > 1 then
            return nil
        end
        if C_Map and C_Map.GetUserWaypointHyperlink and C_Map.SetUserWaypoint
            and UiMapPoint and UiMapPoint.CreateFromCoordinates
            and (not InCombatLockdown or not InCombatLockdown())
            and (not C_Map.CanSetUserWaypointOnMap or C_Map.CanSetUserWaypointOnMap(mID)) then
            local before = C_Map.GetUserWaypoint and C_Map.GetUserWaypoint()
            local wasSuper = C_SuperTrack and C_SuperTrack.IsSuperTrackingUserWaypoint and SafeBool(select(2, pcall(C_SuperTrack.IsSuperTrackingUserWaypoint))) == true
            local link = nil
            if pcall(C_Map.SetUserWaypoint, UiMapPoint.CreateFromCoordinates(mID, mX, mY)) then
                local okL, raw = pcall(C_Map.GetUserWaypointHyperlink)
                if okL and type(raw) == "string" and raw ~= "" then link = raw end
            end
            if before then
                pcall(C_Map.SetUserWaypoint, before)
                if wasSuper and C_SuperTrack and C_SuperTrack.SetSuperTrackedUserWaypoint then
                    pcall(C_SuperTrack.SetSuperTrackedUserWaypoint, true)
                end
            elseif C_Map.ClearUserWaypoint then
                pcall(C_Map.ClearUserWaypoint)
            end
            if link then return link end
        end
        return nil
    end

    local function FormatAnnounceMessage(entry, includePinLink)
        local parts = {}
        if entry.level and entry.level > 0 then parts[#parts + 1] = entry.level .. " ур." end
        if entry.specName and entry.specName ~= "" then parts[#parts + 1] = entry.specName end
        if entry.gearScore and entry.gearScore > 0 then parts[#parts + 1] = "GS " .. entry.gearScore end
        if entry.guild and entry.guild ~= "" then parts[#parts + 1] = "<" .. entry.guild .. ">" end
        local meta = (#parts > 0) and (" (" .. table.concat(parts, ", ") .. ")") or ""

        local mID, mX, mY, mapZone = entry.mapID, entry.mapX, entry.mapY, entry.coordZone or entry.zone
        if (not mID or not mX or not mY) and CaptureMapCoords then
            local cID, cX, cY, cName = CaptureMapCoords("player")
            if cID and cX and cY then
                mID, mX, mY = cID, cX, cY
                if cName and cName ~= "" and not mapZone then mapZone = cName end
            end
        end
        local loc = mapZone or GetZoneDisplay()
        local coordTxt = (mX and mY) and string.format(" (%.1f, %.1f)", mX * 100, mY * 100) or ""
        local pinLink = (includePinLink and mID and mX and mY) and BuildMapPinChatLink(mID, mX, mY) or nil
        local linkPart = pinLink and (" " .. pinLink) or ""
        return string.format("[%s] Враг %s%s замечен: %s%s%s!", NS.BRAND_NAME, entry.name or "?", meta, loc, coordTxt, linkPart)
    end

    local function ResolveWhisperRecipient(s)
        local tgt = Trim((s and s.whisperTarget) or "")
        if tgt ~= "" then return tgt end
        local _, fullSelf = GetUnitFullName("player")
        if fullSelf and fullSelf ~= "" then return fullSelf end
        if UnitName then
            local ok, pn = pcall(UnitName, "player")
            pn = ok and SafeStr(pn)
            if pn and pn ~= "" then return pn end
        end
        return nil
    end

    NS.AnnounceEnemyToChat = function(entry, explicitChannel)
        if not entry then return false end
        local db = InitDB()
        local s = db.settings

        if explicitChannel == "AUTO" then
            if IsOnBattleground() or IsInSanctuary() then return false end
            if not s.announceGuild and not s.announceWhisper then return false end
            local now = GetTime and SafeNum(GetTime()) or 0
            local tKey = LowerUTF8(entry.key or entry.name or "enemy")
            if lastAutoChatAt[tKey] and (now - lastAutoChatAt[tKey]) < 30 then return false end
            lastAutoChatAt[tKey] = now
            local msg = FormatAnnounceMessage(entry, false)
            local anySent = false
            if s.announceGuild == true and IsInGuild and IsInGuild() then
                if SendChatSafe(msg, "GUILD") then anySent = true end
            end
            if s.announceWhisper == true then
                local wTgt = ResolveWhisperRecipient(s)
                if wTgt and SendChatSafe(msg, "WHISPER", wTgt) then anySent = true end
            end
            return anySent
        end

        local msg = FormatAnnounceMessage(entry, true)

        if explicitChannel == "GENERAL" or explicitChannel == "CHANNEL1" then
            local gID = GetGeneralChannelID()
            if gID and SendChatSafe(msg, "CHANNEL", gID) then
                PrintMsg("Отправлено в [1. Общий]: " .. (entry.name or "?"))
                return true
            end
            local openChat = (ChatFrameUtil and ChatFrameUtil.OpenChat) or ChatFrame_OpenChat
            if openChat then
                pcall(openChat, "/1 " .. msg)
                PrintMsg("Канал /1 защищён или не найден — сообщение подставлено в строку чата.")
                return true
            end
            PrintMsg("Канал локации (/1 Общий) недоступен: " .. msg)
            return false
        end

        if explicitChannel == "WHISPER" then
            local wTgt = ResolveWhisperRecipient(s)
            if wTgt and SendChatSafe(msg, "WHISPER", wTgt) then
                PrintMsg("Отправлено в ЛС [" .. wTgt .. "]: " .. (entry.name or "?"))
                return true
            end
            PrintMsg("Не удалось отправить в ЛС (проверьте ник получателя).")
            return false
        end

        if explicitChannel then
            if SendChatSafe(msg, explicitChannel) then
                PrintMsg("Отправлено в [" .. explicitChannel .. "]: " .. (entry.name or "?"))
                return true
            end
            PrintMsg(msg)
            return false
        end

        if IsInRaid and IsInRaid() then
            if SendChatSafe(msg, "RAID") then
                PrintMsg("Отправлено в [RAID]: " .. (entry.name or "?"))
                return true
            end
        elseif LE_PARTY_CATEGORY_INSTANCE and IsInGroup and IsInGroup(LE_PARTY_CATEGORY_INSTANCE) then
            if SendChatSafe(msg, "INSTANCE_CHAT") then
                PrintMsg("Отправлено в [INSTANCE_CHAT]: " .. (entry.name or "?"))
                return true
            end
        elseif IsInGroup and IsInGroup() then
            if SendChatSafe(msg, "PARTY") then
                PrintMsg("Отправлено в [PARTY]: " .. (entry.name or "?"))
                return true
            end
        else
            local anySent = false
            if s.announceGeneral == true then
                local gID = GetGeneralChannelID()
                if gID and SendChatSafe(msg, "CHANNEL", gID) then
                    PrintMsg("Отправлено в [1. Общий]: " .. (entry.name or "?"))
                    anySent = true
                end
            end
            if s.announceGuild == true and IsInGuild and IsInGuild() then
                if SendChatSafe(msg, "GUILD") then
                    PrintMsg("Отправлено в [GUILD]: " .. (entry.name or "?"))
                    anySent = true
                end
            end
            if s.announceWhisper == true then
                local wTgt = ResolveWhisperRecipient(s)
                if wTgt and SendChatSafe(msg, "WHISPER", wTgt) then
                    PrintMsg("Отправлено в ЛС [" .. wTgt .. "]: " .. (entry.name or "?"))
                    anySent = true
                end
            end
            if anySent then return true end
            PrintMsg(msg .. " |cff8f9bb3(ПКМ по «Чат» — в /1 локации; Гильдия/ЛС вкл. в Настройках)|r")
            return false
        end
        PrintMsg(msg)
        return false
    end
end

do
    local function EscapeField(v)
        local s = tostring(v or "")
        s = s:gsub("%%", "%%25"):gsub("|", "%%7C"):gsub("\n", " "):gsub("\r", " ")
        return s
    end

    local function UnescapeField(s)
        s = tostring(s or "")
        s = s:gsub("%%7C", "|"):gsub("%%25", "%%")
        return s
    end

    NS.ExportTargetsString = function()
        local db = InitDB()
        local lines = { "MDN1" }
        for _, e in pairs(db.targets) do
            if type(e) == "table" then
                lines[#lines + 1] = table.concat({
                    "T",
                    EscapeField(e.name),
                    EscapeField(e.classFile or ""),
                    tostring(e.level or 0),
                    tostring(e.gearScore or 0),
                    tostring(e.avgILvl or 0),
                    EscapeField(e.specName or ""),
                    EscapeField(e.guild or ""),
                    tostring(e.killsOnMe or 0),
                    e.tracked and "1" or "0",
                    tostring(e.mapID or 0),
                    e.mapX and string.format("%.4f", e.mapX) or "0",
                    e.mapY and string.format("%.4f", e.mapY) or "0",
                    EscapeField(e.note or ""),
                }, "|")
            end
        end
        for _, g in pairs(db.guilds or {}) do
            if type(g) == "table" and g.tracked ~= false then
                lines[#lines + 1] = "G|" .. EscapeField(g.name)
            end
        end
        return table.concat(lines, "\n")
    end

    NS.ImportTargetsString = function(rawText)
        local db = InitDB()
        local text = (type(rawText) == "string" and not IsSecret(rawText)) and (rawText:match("^%s*(.-)%s*$") or "") or ""
        if text == "" then return 0, 0 end
        local addedTargets, addedGuilds = 0, 0
        for line in text:gmatch("[^\r\n]+") do
            local parts = {}
            local startIdx = 1
            while true do
                local sep = line:find("|", startIdx, true)
                if not sep then
                    parts[#parts + 1] = line:sub(startIdx)
                    break
                end
                parts[#parts + 1] = line:sub(startIdx, sep - 1)
                startIdx = sep + 1
            end
            if parts[1] == "T" and parts[2] and parts[2] ~= "" then
                local nm = UnescapeField(parts[2])
                local rawCls = (parts[3] and parts[3] ~= "" and UnescapeField(parts[3])) or nil
                local mID = tonumber(parts[11]) or 0
                local mX = tonumber(parts[12]) or 0
                local mY = tonumber(parts[13]) or 0
                local validCoords = (mID > 0 and mX >= 0 and mX <= 1 and mY >= 0 and mY <= 1 and (mX > 0 or mY > 0))
                local noteStr = UnescapeField(parts[14] or "")
                local e, isNew = UpsertTarget(nm, {
                    classFile = rawCls,
                    level     = (tonumber(parts[4]) or 0) > 0 and tonumber(parts[4]) or nil,
                    gearScore = (tonumber(parts[5]) or 0) > 0 and tonumber(parts[5]) or nil,
                    avgILvl   = (tonumber(parts[6]) or 0) > 0 and tonumber(parts[6]) or nil,
                    specName  = (parts[7] and parts[7] ~= "" and UnescapeField(parts[7])) or nil,
                    guild     = (parts[8] and parts[8] ~= "" and UnescapeField(parts[8])) or nil,
                    mapID     = validCoords and mID or nil,
                    mapX      = validCoords and mX or nil,
                    mapY      = validCoords and mY or nil,
                    note      = (noteStr ~= "") and noteStr or nil,
                    source    = "import",
                })
                if e then
                    if parts[10] == "0" then e.tracked = false end
                    local kCnt = tonumber(parts[9]) or 0
                    if kCnt > (e.killsOnMe or 0) then e.killsOnMe = kCnt end
                    if isNew then addedTargets = addedTargets + 1 end
                end
            elseif parts[1] == "G" and parts[2] and parts[2] ~= "" then
                local gName = Trim(UnescapeField(parts[2]))
                local gKey = LowerUTF8(gName)
                if gKey ~= "" and not db.guilds[gKey] then
                    db.guilds[gKey] = {
                        key = gKey, name = gName, tracked = true,
                        addedAt = time and SafeNum(time()) or 0,
                    }
                    addedGuilds = addedGuilds + 1
                end
            end
        end
        NS.NotifyDataChanged("all")
        return addedTargets, addedGuilds
    end
end

-- ============================================================================
-- GearScore (TacoTip Exact Formulas), Inspect Engine & Range Detection
-- ============================================================================

local FIXED_SCAN_UNITS = { "target", "focus", "mouseover", "targettarget", "focustarget" }
NS.FIXED_SCAN_UNITS = FIXED_SCAN_UNITS

local NP_UNIT_TOKENS = {}
for i = 1, 40 do NP_UNIT_TOKENS[i] = "nameplate" .. i end

local function ResolveUnitByGUID(guid)
    if not guid or IsSecret(guid) then return nil end
    for i = 1, #FIXED_SCAN_UNITS do
        local u = FIXED_SCAN_UNITS[i]
        if UnitExists and SafeBool(UnitExists(u)) == true and UnitGUID and SafeStr(UnitGUID(u)) == guid then
            return u
        end
    end
    if UnitTokenFromGUID then
        local ok, token = pcall(UnitTokenFromGUID, guid)
        token = ok and SafeStr(token)
        if token and UnitExists and SafeBool(UnitExists(token)) == true then
            return token
        end
    end
    if C_NamePlate and C_NamePlate.GetNamePlates then
        local ok, plates = pcall(C_NamePlate.GetNamePlates)
        if ok and type(plates) == "table" then
            for i = 1, #plates do
                local u = GetPlateUnit(plates[i])
                if u and UnitExists and SafeBool(UnitExists(u)) == true and UnitGUID and SafeStr(UnitGUID(u)) == guid then
                    return u
                end
            end
        end
    elseif UnitExists then
        for i = 1, 40 do
            local u = NP_UNIT_TOKENS[i]
            if SafeBool(UnitExists(u)) == true and UnitGUID and SafeStr(UnitGUID(u)) == guid then
                return u
            end
        end
    end
    return nil
end
NS.ResolveUnitByGUID = ResolveUnitByGUID

local function GetLFF()
    if LibStub then return LibStub("LibFroznFunctions-1.0", true) end
    return nil
end
NS.GetLFF = GetLFF

local function IsInspectFrameOpenSafe()
    if _G.InspectFrame and _G.InspectFrame.IsShown and SafeBool(_G.InspectFrame:IsShown()) == true then return true end
    if _G.Examiner and _G.Examiner.IsShown and SafeBool(_G.Examiner:IsShown()) == true then return true end
    local LFF = GetLFF()
    if LFF and type(LFF.IsInspectFrameOpen) == "function" then
        local ok, open = pcall(LFF.IsInspectFrameOpen, LFF)
        if ok and SafeBool(open) == true then return true end
    end
    return false
end
NS.IsInspectFrameOpenSafe = IsInspectFrameOpenSafe

local function IsUnitHostilePlayer(unit)
    if not unit then return false end
    if UnitIsEnemy and SafeBool(UnitIsEnemy("player", unit)) == true then return true end
    if UnitIsFriend and SafeBool(UnitIsFriend("player", unit)) == false then
        if UnitCanAttack and SafeBool(UnitCanAttack("player", unit)) == true then return true end
        if UnitFactionGroup then
            local okP, pf = pcall(UnitFactionGroup, "player")
            local okU, uf = pcall(UnitFactionGroup, unit)
            pf = okP and SafeStr(pf)
            uf = okU and SafeStr(uf)
            if pf and uf and pf ~= uf then return true end
        end
    end
    return false
end

local function CanInspectUnitSafe(unit)
    if not unit or IsSecret(unit) then return false, "Недоступен" end
    if not UnitExists or SafeBool(UnitExists(unit)) ~= true then return false, "Не рядом" end
    if UnitIsUnit and SafeBool(UnitIsUnit(unit, "player")) == true then return false, "Свой персонаж" end
    local okP, isPlayer = pcall(UnitIsPlayer, unit)
    if not okP or SafeBool(isPlayer) ~= true then return false, "Не игрок" end
    if UnitIsConnected and SafeBool(UnitIsConnected(unit)) == false then return false, "Оффлайн" end
    if IsInspectFrameOpenSafe() then return false, "Открыт осмотр" end

    local LFF = GetLFF()
    local can = nil
    if LFF and type(LFF.CanInspect) == "function" then
        local okC, res = pcall(LFF.CanInspect, LFF, unit)
        if okC then can = SafeBool(res) end
    elseif CanInspect then
        local okC, res = pcall(CanInspect, unit)
        if okC then can = SafeBool(res) end
    end

    if can == true then return true, nil end

    if CheckInteractDistance and (not InCombatLockdown or not InCombatLockdown()) then
        local okD, inRange = pcall(CheckInteractDistance, unit, 1)
        if okD and SafeBool(inRange) == false then
            return false, ">28м"
        end
    end
    if IsUnitHostilePlayer(unit) then
        return false, "Враг (осм. запр.)"
    end
    return false, "Недоступен"
end
NS.CanInspectUnitSafe = CanInspectUnitSafe

local scanTooltip = nil
local itemLevelPattern = nil
if _G.ITEM_LEVEL and type(_G.ITEM_LEVEL) == "string" then
    local esc = _G.ITEM_LEVEL:gsub("([%(%)%.%%%+%-%*%?%[%]%^%$])", "%%%1")
    itemLevelPattern = esc:gsub("%%%%d", "(%%d+)")
end

local function MatchItemLevelLine(text)
    text = SafeStr(text)
    if not text then return nil end
    if itemLevelPattern then
        local val = text:match(itemLevelPattern)
        if val then return SafeNum(tonumber(val)) end
    end
    local val = text:match("Item Level (%d+)") or text:match("Уровень предмета (%d+)")
    return val and SafeNum(tonumber(val)) or nil
end

local function GetSlotTooltipItemLevel(unit, slot)
    local LFF = GetLFF()
    if LFF and type(LFF.GetItemLevelByUnitAndInventorySlot) == "function" then
        local ok, il = pcall(LFF.GetItemLevelByUnitAndInventorySlot, LFF, unit, slot)
        il = ok and SafeNum(il)
        if il and il > 0 then return il end
    end
    if C_TooltipInfo and C_TooltipInfo.GetInventoryItem then
        local ok, data = pcall(C_TooltipInfo.GetInventoryItem, unit, slot)
        if ok and type(data) == "table" and type(data.lines) == "table" then
            for i = 2, math.min(#data.lines, 5) do
                local line = data.lines[i]
                local il = line and MatchItemLevelLine(line.leftText)
                if il and il > 0 then return il end
            end
        end
    end
    if not scanTooltip and CreateFrame and UIParent then
        local okT, tt = pcall(CreateFrame, "GameTooltip", "MyDeathNoteForeverScanTooltip", UIParent, "GameTooltipTemplate")
        if okT and tt then scanTooltip = tt end
    end
    if scanTooltip and scanTooltip.SetOwner and scanTooltip.SetInventoryItem then
        pcall(scanTooltip.ClearLines, scanTooltip)
        pcall(scanTooltip.SetOwner, scanTooltip, UIParent, "ANCHOR_NONE")
        local okS, hasItem = pcall(scanTooltip.SetInventoryItem, scanTooltip, unit, slot)
        if okS and hasItem ~= false then
            for i = 2, 5 do
                local fs = _G["MyDeathNoteForeverScanTooltipTextLeft" .. i]
                if fs and fs.GetText then
                    local il = MatchItemLevelLine(fs:GetText())
                    if il and il > 0 then
                        pcall(scanTooltip.Hide, scanTooltip)
                        return il
                    end
                end
            end
        end
        pcall(scanTooltip.Hide, scanTooltip)
    end
    return nil
end

local GS_FORMULA_A = { [4] = { A = 91.4500, B = 0.6500 }, [3] = { A = 81.3750, B = 0.8125 }, [2] = { A = 73.0000, B = 1.0000 } }
local GS_FORMULA_B = { [4] = { A = 26.0000, B = 1.2000 }, [3] = { A = 0.7500, B = 1.8000 }, [2] = { A = 8.0000, B = 2.0000 }, [1] = { A = 0.0000, B = 2.2500 } }
local GS_FORMULA_C = { [4] = { A = 0.2500, B = 1.6275 } }

local function ComputeItemSlotScore(iLvl, quality, mod)
    if not iLvl or iLvl <= 0 or not mod or mod <= 0 then return 0 end
    local qScale = 1.0
    local q = quality or 2
    if q == 5 or q == 6 then
        qScale = 1.3; q = 4
    elseif q == 1 or q == 0 then
        qScale = 0.005; q = 2
    elseif q == 7 then
        q = 3; iLvl = 187.05
    end
    local tbl
    if iLvl < 100 and q == 4 then
        tbl = GS_FORMULA_C
    elseif (iLvl < 168 and q == 4) or (iLvl < 148 and q == 3) or (iLvl < 138 and q == 2) or iLvl <= 120 then
        tbl = GS_FORMULA_B
    else
        tbl = GS_FORMULA_A
    end
    local row = tbl[q] or tbl[2]
    if not row then return 0 end
    local score = math.floor(((iLvl - row.A) / row.B) * mod * 1.8618 * qScale)
    return math.max(0, score)
end

local function ComputeScoreFromArrays(cls, links, iLvls, qualities, equipLocs, paperDollILvl, missingCount)
    local hasDualWield = (links[16] ~= nil and links[17] ~= nil)
    local titanGrip = (hasDualWield and (equipLocs[16] == "INVTYPE_2HWEAPON" or equipLocs[17] == "INVTYPE_2HWEAPON"))
    local totalScore, totalILvl, itemCount = 0, 0, 0

    for slot, _ in pairs(links) do
        local iLvl = iLvls[slot]
        if iLvl and iLvl > 0 then
            local equipLoc = equipLocs[slot] or ""
            local quality = qualities[slot] or 2
            local mod = NS.SLOT_MOD_GS[equipLoc] or 1.0

            if slot == 16 or slot == 17 then
                if titanGrip and equipLoc == "INVTYPE_2HWEAPON" then
                    mod = mod * 0.5
                elseif slot == 16 and (not hasDualWield) and equipLoc == "INVTYPE_2HWEAPON" then
                    mod = 2.0
                end
            end

            if cls == "HUNTER" then
                if slot == 16 or slot == 17 then mod = mod * 0.3164
                elseif slot == 18 then mod = mod * 5.3224 end
            end

            totalScore = totalScore + ComputeItemSlotScore(iLvl, quality, mod)
            totalILvl  = totalILvl + iLvl
            itemCount  = itemCount + 1
        end
    end

    local pdILvl = (paperDollILvl and paperDollILvl > 0) and math.floor(paperDollILvl + 0.5) or nil
    if itemCount == 0 then return nil, pdILvl, missingCount or 0 end
    local finalILvl = pdILvl or math.floor(totalILvl / itemCount)
    return math.floor(totalScore), finalILvl, missingCount or 0
end

local function ApplyGearScoreToTarget(guid, entryKey, gs, ail, statusNote, specName, missingCount)
    local db = _G.MyDeathNoteForeverDB
    if not db or not db.targets then return end
    local entry = entryKey and db.targets[entryKey]
    if not entry and guid then
        entry = select(1, FindEntryByGUID(guid))
    end
    if not entry then return end

    local isPartial = (missingCount and missingCount > 0) and true or false
    local updated = false
    if gs and gs > 0 then
        entry.gearScore = gs
        entry.gsPartial = isPartial or nil
        if not isPartial then entry.lastInspectAt = time and SafeNum(time()) or 0 end
        entry.inspectStatus = nil
        updated = true
    end
    if ail and ail > 0 then
        entry.avgILvl = ail
        if not isPartial and not entry.lastInspectAt then
            entry.lastInspectAt = time and SafeNum(time()) or 0
        end
        entry.inspectStatus = nil
        updated = true
    end
    if specName and specName ~= "" then
        entry.specName = specName
        updated = true
    end
    if not updated and type(statusNote) == "string" and statusNote ~= "" and not entry.gearScore and not entry.avgILvl then
        entry.inspectStatus = statusNote
    end
    NS.NotifyDataChanged("list")
end
NS.ApplyGearScoreToTarget = ApplyGearScoreToTarget

local function CalcGearScoreFromSnapshot(snap)
    if type(snap) ~= "table" then return nil, nil, 0 end
    local getItemInfo = (C_Item and C_Item.GetItemInfo) or GetItemInfo
    if not getItemInfo then
        local pd = (snap.paperDollILvl and snap.paperDollILvl > 0) and math.floor(snap.paperDollILvl + 0.5) or nil
        return nil, pd, 0
    end

    local links, equipLocs, qualities, iLvls = {}, {}, {}, {}
    local missingCount = 0
    local snapLinks = type(snap.links) == "table" and snap.links or {}
    local snapItemIDs = type(snap.itemIDs) == "table" and snap.itemIDs or {}
    local snapTooltipILvls = type(snap.tooltipILvls) == "table" and snap.tooltipILvls or {}
    local snapQualities = type(snap.qualities) == "table" and snap.qualities or {}
    local snapEquipLocs = type(snap.equipLocs) == "table" and snap.equipLocs or {}

    for slot = 1, 18 do
        if slot ~= 4 then
            local linkOrId = snapLinks[slot] or snapItemIDs[slot]
            if linkOrId then
                local okI, _, retLink, quality, baseILvl, _, _, _, _, equipLoc = pcall(getItemInfo, linkOrId)
                local effILvl = snapTooltipILvls[slot]
                if (not effILvl or effILvl <= 0) and C_Item and C_Item.GetDetailedItemLevelInfo and snapLinks[slot] then
                    local okD, dIL = pcall(C_Item.GetDetailedItemLevelInfo, snapLinks[slot])
                    if okD then effILvl = SafeNum(dIL) end
                elseif (not effILvl or effILvl <= 0) and GetDetailedItemLevelInfo and snapLinks[slot] then
                    local okD, dIL = pcall(GetDetailedItemLevelInfo, snapLinks[slot])
                    if okD then effILvl = SafeNum(dIL) end
                end
                if (not effILvl or effILvl <= 0) and okI then
                    effILvl = SafeNum(baseILvl)
                end

                if effILvl and effILvl > 0 then
                    links[slot] = snapLinks[slot] or SafeStr(retLink) or tostring(linkOrId)
                    iLvls[slot] = effILvl
                    qualities[slot] = snapQualities[slot] or (okI and SafeNum(quality)) or 2
                    equipLocs[slot] = snapEquipLocs[slot] or (okI and SafeStr(equipLoc)) or ""
                else
                    missingCount = missingCount + 1
                end
            end
        end
    end

    return ComputeScoreFromArrays(snap.cls, links, iLvls, qualities, equipLocs, snap.paperDollILvl, missingCount)
end
NS.CalcGearScoreFromSnapshot = CalcGearScoreFromSnapshot

local function SnapshotInspectItems(guid, liveUnit, entryKey)
    if not guid or not liveUnit or not UnitExists or SafeBool(UnitExists(liveUnit)) ~= true then
        return nil
    end
    local cls = nil
    if UnitClass then
        local okC, _, cFile = pcall(UnitClass, liveUnit)
        if okC then cls = SafeStr(cFile) end
    end
    local pdILvl = nil
    if C_PaperDollInfo and C_PaperDollInfo.GetInspectItemLevel then
        local okIL, val = pcall(C_PaperDollInfo.GetInspectItemLevel, liveUnit)
        if okIL then
            pdILvl = SafeNum(val)
            if pdILvl and pdILvl <= 0 then pdILvl = nil end
        end
    end

    local now = GetTime and SafeNum(GetTime()) or 0
    local snap = {
        key = entryKey, cls = cls,
        links = {}, itemIDs = {}, tooltipILvls = {},
        paperDollILvl = pdILvl, capturedAt = now,
    }
    S.cachedInspectSnapshots[guid] = snap
    local getItemInfo = (C_Item and C_Item.GetItemInfo) or GetItemInfo

    for slot = 1, 18 do
        if slot ~= 4 then
            local link = nil
            if GetInventoryItemLink then
                local okL, rawL = pcall(GetInventoryItemLink, liveUnit, slot)
                if okL then link = SafeStr(rawL) end
            end
            local itemID = nil
            if GetInventoryItemID then
                local okID, rawID = pcall(GetInventoryItemID, liveUnit, slot)
                if okID then itemID = SafeNum(rawID) end
            end
            if not itemID and link then
                local idStr = link:match("item:(%d+)")
                itemID = idStr and tonumber(idStr)
            end
            if link or (itemID and itemID > 0) then
                snap.links[slot] = link
                snap.itemIDs[slot] = itemID
                local ttIL = GetSlotTooltipItemLevel(liveUnit, slot)
                if ttIL and ttIL > 0 then snap.tooltipILvls[slot] = ttIL end

                local needAsync = false
                if getItemInfo then
                    local okI, _, _, _, iLvl = pcall(getItemInfo, link or itemID)
                    if not okI or not SafeNum(iLvl) or SafeNum(iLvl) <= 0 then needAsync = true end
                end
                if needAsync and itemID and itemID > 0 then
                    if C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, itemID) end
                    if entryKey then
                        S.uncachedItemWaiters[itemID] = S.uncachedItemWaiters[itemID] or {}
                        S.uncachedItemWaiters[itemID][guid] = { key = entryKey, at = now }
                    end
                    if _G.Item and (Item.CreateFromItemLink or Item.CreateFromItemID) then
                        local okItem, itemObj = false, nil
                        if link and Item.CreateFromItemLink then
                            okItem, itemObj = pcall(Item.CreateFromItemLink, Item, link)
                        elseif Item.CreateFromItemID then
                            okItem, itemObj = pcall(Item.CreateFromItemID, Item, itemID)
                        end
                        if okItem and itemObj and itemObj.ContinueOnItemLoad and not (itemObj.IsItemEmpty and itemObj:IsItemEmpty()) then
                            pcall(itemObj.ContinueOnItemLoad, itemObj, function()
                                local curSnap = S.cachedInspectSnapshots[guid]
                                if curSnap then
                                    local sGs, sAil, sMissing = CalcGearScoreFromSnapshot(curSnap)
                                    if (sGs and sGs > 0) or (sAil and sAil > 0) then
                                        ApplyGearScoreToTarget(guid, curSnap.key or entryKey, sGs, sAil, nil, nil, sMissing)
                                    end
                                end
                            end)
                        end
                    end
                end
            end
        end
    end
    return snap
end
NS.SnapshotInspectItems = SnapshotInspectItems

local function CalcFallbackGearScore(unit, entryKey, guid)
    if not GetInventoryItemLink and not (C_PaperDollInfo and C_PaperDollInfo.GetInspectItemLevel) then
        return nil, nil, 0
    end
    local getItemInfo = (C_Item and C_Item.GetItemInfo) or GetItemInfo
    local cls = nil
    if UnitClass then
        local okC, _, cFile = pcall(UnitClass, unit)
        if okC then cls = SafeStr(cFile) end
    end
    local pdILvl = nil
    if C_PaperDollInfo and C_PaperDollInfo.GetInspectItemLevel then
        local okIL, val = pcall(C_PaperDollInfo.GetInspectItemLevel, unit)
        if okIL then
            pdILvl = SafeNum(val)
            if pdILvl and pdILvl <= 0 then pdILvl = nil end
        end
    end

    local links, equipLocs, qualities, iLvls = {}, {}, {}, {}
    local missingCount = 0
    local now = GetTime and SafeNum(GetTime()) or 0

    if GetInventoryItemLink and getItemInfo then
        for slot = 1, 18 do
            if slot ~= 4 then
                local okL, rawL = pcall(GetInventoryItemLink, unit, slot)
                local link = okL and SafeStr(rawL) or nil
                local itemID = nil
                if GetInventoryItemID then
                    local okID, rawID = pcall(GetInventoryItemID, unit, slot)
                    if okID then itemID = SafeNum(rawID) end
                end
                if not itemID and link then
                    local idStr = link:match("item:(%d+)")
                    itemID = idStr and tonumber(idStr)
                end
                if link or (itemID and itemID > 0) then
                    local okI, _, retLink, quality, iLvl, _, _, _, _, equipLoc = pcall(getItemInfo, link or itemID)
                    local ttIL = GetSlotTooltipItemLevel(unit, slot)
                    local detIL = nil
                    if (not ttIL or ttIL <= 0) and link then
                        if C_Item and C_Item.GetDetailedItemLevelInfo then
                            local okD, dVal = pcall(C_Item.GetDetailedItemLevelInfo, link)
                            if okD then detIL = SafeNum(dVal) end
                        elseif GetDetailedItemLevelInfo then
                            local okD, dVal = pcall(GetDetailedItemLevelInfo, link)
                            if okD then detIL = SafeNum(dVal) end
                        end
                    end
                    local effILvl = (ttIL and ttIL > 0) and ttIL or ((detIL and detIL > 0) and detIL or (okI and SafeNum(iLvl)))
                    if effILvl and effILvl > 0 then
                        links[slot] = link or SafeStr(retLink) or tostring(itemID)
                        iLvls[slot] = effILvl
                        qualities[slot] = (okI and SafeNum(quality)) or 2
                        equipLocs[slot] = (okI and SafeStr(equipLoc)) or ""
                    else
                        missingCount = missingCount + 1
                        if itemID and itemID > 0 then
                            if C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, itemID) end
                            if guid and entryKey then
                                S.uncachedItemWaiters[itemID] = S.uncachedItemWaiters[itemID] or {}
                                S.uncachedItemWaiters[itemID][guid] = { key = entryKey, at = now }
                            end
                        end
                    end
                end
            end
        end
    end
    return ComputeScoreFromArrays(cls, links, iLvls, qualities, equipLocs, pdILvl, missingCount)
end

local function CalcUnitGearScore(unit, entryKey, onAsyncReady)
    if not unit or not UnitIsPlayer then return nil, nil, 0 end
    local okP, isPlayer = pcall(UnitIsPlayer, unit)
    if not okP or SafeBool(isPlayer) ~= true then return nil, nil, 0 end
    local guid = UnitGUID and SafeStr(UnitGUID(unit))

    local LFF = GetLFF()
    if LFF and type(LFF.GetAverageItemLevel) == "function" then
        local cb = nil
        if onAsyncReady and guid then
            cb = function(asyncRes)
                if type(asyncRes) ~= "table" then return end
                local gs  = SafeNum(asyncRes.TacoTipGearScore) or SafeNum(asyncRes.TipTacGearScore)
                local ail = SafeNum(asyncRes.value)
                if (gs and gs > 0) or (ail and ail > 0) then
                    onAsyncReady(guid, gs and gs > 0 and math.floor(gs) or nil, ail and ail > 0 and math.floor(ail) or nil)
                end
            end
        end
        local ok, res = pcall(LFF.GetAverageItemLevel, LFF, unit, cb)
        if ok and type(res) == "table" then
            local gs  = SafeNum(res.TacoTipGearScore) or SafeNum(res.TipTacGearScore)
            local ail = SafeNum(res.value)
            if (gs and gs > 0) or (ail and ail > 0) then
                return gs and gs > 0 and math.floor(gs) or nil, ail and ail > 0 and math.floor(ail) or nil, 0
            end
        end
    end
    return CalcFallbackGearScore(unit, entryKey, guid)
end
NS.CalcUnitGearScore = CalcUnitGearScore

local function RequestUnitInspect(unit, entry, forceManual)
    if not unit or not entry then return false end
    local guid = UnitGUID and SafeStr(UnitGUID(unit))
    if not guid or IsSecret(guid) then return false end
    if not entry.guid then entry.guid = guid end

    local now = GetTime and SafeNum(GetTime()) or 0

    if not forceManual and S.lastInspectRequestAt[entry.key] and (now - S.lastInspectRequestAt[entry.key]) < 15 then
        return false
    end

    -- First try zero-cost synchronous item/cache read even out-of-combat before issuing NotifyInspect
    if not forceManual then
        local cGs, cAil, cMiss = CalcUnitGearScore(unit, entry.key, function(cbGuid, cbGs, cbAil)
            ApplyGearScoreToTarget(cbGuid, entry.key, cbGs, cbAil)
        end)
        if cGs and cGs > 0 and (cMiss or 0) == 0 then
            ApplyGearScoreToTarget(guid, entry.key, cGs, cAil, nil, ExtractUnitSpec(unit), 0)
            S.lastInspectRequestAt[entry.key] = now
            return true
        end
    end

    local can, reason = CanInspectUnitSafe(unit)
    if not can then
        if not forceManual then
            -- If only out of 28m range, retry quickly in ~2.5s instead of waiting 20s
            S.lastInspectRequestAt[entry.key] = (reason == ">28м") and (now - 12.5) or (now - 5)
        end
        if not entry.gearScore and not entry.avgILvl and reason and entry.inspectStatus ~= reason then
            entry.inspectStatus = reason
            NS.NotifyDataChanged("list")
        end
        return false
    end

    local globalGap = forceManual and 0.6 or 1.0
    if (now - S.lastGlobalInspectAt) < globalGap
        or (S.pendingInspect and (now - (S.pendingInspect.requestedAt or 0)) < 3.0) then
        if forceManual then
            PrintMsg(NS.L("Осмотр занят — подождите 1–2 сек.", "Inspect busy — wait 1–2 sec."))
        end
        return false
    end

    local LFF = GetLFF()
    if LFF and type(LFF.InspectUnit) == "function" then
        local gotImmediate = false
        local lffCb = function(unitCacheRecord)
            if type(unitCacheRecord) ~= "table" then return end
            local ailData = unitCacheRecord.averageItemLevel
            if type(ailData) == "table" then
                local gs  = SafeNum(ailData.TacoTipGearScore) or SafeNum(ailData.TipTacGearScore)
                local ail = SafeNum(ailData.value)
                if (gs and gs > 0) or (ail and ail > 0) then
                    gotImmediate = true
                    ApplyGearScoreToTarget(unitCacheRecord.guid or guid, entry.key,
                        gs and gs > 0 and math.floor(gs) or nil,
                        ail and ail > 0 and math.floor(ail) or nil,
                        nil, ExtractUnitSpec(nil, unitCacheRecord), 0)
                end
            end
        end
        pcall(LFF.InspectUnit, LFF, unit, lffCb, false, forceManual and true or false)
        if gotImmediate then
            S.lastInspectRequestAt[entry.key] = now
            return true
        end
        S.lastInspectRequestAt[entry.key] = now
        S.lastGlobalInspectAt = now
        S.pendingInspect = { guid = guid, key = entry.key, requestedAt = now, ownNotify = false }
        if not entry.gearScore and not entry.avgILvl then entry.inspectStatus = "Осмотр..." end
        return true
    elseif NotifyInspect then
        S.lastInspectRequestAt[entry.key] = now
        S.lastGlobalInspectAt = now
        S.pendingInspect = { guid = guid, key = entry.key, requestedAt = now, ownNotify = true }
        if not entry.gearScore and not entry.avgILvl then entry.inspectStatus = "Осмотр..." end
        pcall(NotifyInspect, unit)
        return true
    end
    return false
end
NS.RequestUnitInspect = RequestUnitInspect

local function FindBestLiveUnitForEntry(entry)
    if not entry then return nil end
    if entry.guid then
        local byGuid = ResolveUnitByGUID(entry.guid)
        if byGuid then return byGuid end
    end
    for i = 1, #FIXED_SCAN_UNITS do
        local u = FIXED_SCAN_UNITS[i]
        if UnitExists and SafeBool(UnitExists(u)) == true and UnitIsPlayer and SafeBool(UnitIsPlayer(u)) == true then
            local uKey, _, uFirst = GetUnitFullName(u)
            local found = uKey and select(1, FindEntry(uKey, uFirst))
            if found == entry then return u end
        end
    end
    if C_NamePlate and C_NamePlate.GetNamePlates then
        local ok, plates = pcall(C_NamePlate.GetNamePlates)
        if ok and type(plates) == "table" then
            for i = 1, #plates do
                local u = GetPlateUnit(plates[i])
                if u and UnitExists and SafeBool(UnitExists(u)) == true and UnitIsPlayer and SafeBool(UnitIsPlayer(u)) == true then
                    local uKey, _, uFirst = GetUnitFullName(u)
                    local found = uKey and select(1, FindEntry(uKey, uFirst))
                    if found == entry then return u end
                end
            end
        end
    elseif UnitExists then
        for i = 1, 40 do
            local u = NP_UNIT_TOKENS[i]
            if SafeBool(UnitExists(u)) == true and UnitIsPlayer and SafeBool(UnitIsPlayer(u)) == true then
                local uKey, _, uFirst = GetUnitFullName(u)
                local found = uKey and select(1, FindEntry(uKey, uFirst))
                if found == entry then return u end
            end
        end
    end
    return nil
end
NS.FindBestLiveUnitForEntry = FindBestLiveUnitForEntry

NS.ManualInspectKey = function(entryKey)
    local db = InitDB()
    local entry = entryKey and db.targets[entryKey]
    if not entry then return false end
    local unit = FindBestLiveUnitForEntry(entry)
    if not unit then
        entry.inspectStatus = "Не рядом"
        PrintMsg(L("Враг ", "Enemy ") .. entry.name .. L(" не найден рядом (выберите его в цель или подойдите ближе).", " is not nearby (target them or move closer)."))
        NS.NotifyDataChanged("list")
        return false
    end
    RecordEnemyLocation(entry, unit)
    local can, reason = CanInspectUnitSafe(unit)
    if not can then
        entry.inspectStatus = reason or "Недоступен"
        local trReason = (NS.TranslateStatusText and NS.TranslateStatusText(entry.inspectStatus)) or entry.inspectStatus
        PrintMsg(L("Осмотр невозможен (", "Inspect unavailable (") .. entry.name .. "): " .. trReason)
        NS.NotifyDataChanged("list")
        return false
    end
    local sent = RequestUnitInspect(unit, entry, true)
    if sent then
        PrintMsg(L("Осмотр: ", "Inspecting: ") .. entry.name .. "...")
        NS.NotifyDataChanged("list")
    end
    return sent
end

do
    local inspectFixedUnits = { "target", "focus", "mouseover", "targettarget", "focustarget", "party1target", "party2target", "party3target", "party4target" }
    local inspectSeenUnits = {}
    local inspectQueue = {}

    NS.TryAutoInspectNearby = function(priorityUnit)
        local db = _G.MyDeathNoteForeverDB
        local s = db and db.settings
        if not s or not s.enabled or not s.autoInspect then return end
        if IsOnBattleground() or IsInspectFrameOpenSafe() then return end

        local now = GetTime and SafeNum(GetTime()) or 0
        if (now - S.lastGlobalInspectAt) < 1.0 then return end
        if S.pendingInspect and (now - (S.pendingInspect.requestedAt or 0)) < 3.0 then return end

        WipeTable(inspectSeenUnits)
        WipeTable(inspectQueue)
        if priorityUnit and type(priorityUnit) == "string" then
            inspectQueue[#inspectQueue + 1] = priorityUnit
        end
        for i = 1, #inspectFixedUnits do inspectQueue[#inspectQueue + 1] = inspectFixedUnits[i] end
        if C_NamePlate and C_NamePlate.GetNamePlates then
            local ok, plates = pcall(C_NamePlate.GetNamePlates)
            if ok and type(plates) == "table" then
                for i = 1, #plates do
                    local u = GetPlateUnit(plates[i])
                    if u then inspectQueue[#inspectQueue + 1] = u end
                end
            end
        end

        local tsNow = time and SafeNum(time()) or 0
        for i = 1, #inspectQueue do
            local u = inspectQueue[i]
            if u and not inspectSeenUnits[u] and UnitExists and SafeBool(UnitExists(u)) == true then
                inspectSeenUnits[u] = true
                if UnitIsPlayer and SafeBool(UnitIsPlayer(u)) == true and not (UnitIsUnit and SafeBool(UnitIsUnit(u, "player")) == true) then
                    local uKey, _, uFirst = GetUnitFullName(u)
                    local entry = uKey and select(1, FindEntry(uKey, uFirst))
                    if entry then
                        local guid = UnitGUID and SafeStr(UnitGUID(u))
                        if guid and not entry.guid then entry.guid = guid end
                        RecordEnemyLocation(entry, u)
                        if not entry.gearScore or entry.gsPartial or not entry.lastInspectAt or (tsNow - entry.lastInspectAt) > 90 then
                            -- Inspect all nearby enemies (both same-faction and opposite-faction) out-of-combat too
                            if RequestUnitInspect(u, entry, false) then return end
                        end
                    end
                end
            end
        end
    end
end

-- ============================================================================
-- Background & Manual /who Tracker (WoW Forever 1.60.1 Compliant)
-- ============================================================================

do
    local whoHushedFrames = {}

    local function IsWhoFrameVisible()
        local candidates = { _G.WhoFrame, _G.FriendsFrame }
        for i = 1, #candidates do
            local f = candidates[i]
            if f and f.IsVisible then
                local okV, vis = pcall(f.IsVisible, f)
                if okV and SafeBool(vis) == true then return true end
            end
        end
        return false
    end

    local function HushWhoUI()
        WipeTable(whoHushedFrames)
        if InCombatLockdown and InCombatLockdown() then return end
        local f = _G.WhoFrame
        if f and f.IsVisible and f.IsEventRegistered and f.UnregisterEvent then
            local okV, vis = pcall(f.IsVisible, f)
            local okR, reg = pcall(f.IsEventRegistered, f, "WHO_LIST_UPDATE")
            if okV and okR and SafeBool(vis) == false and SafeBool(reg) == true then
                pcall(f.UnregisterEvent, f, "WHO_LIST_UPDATE")
                whoHushedFrames[#whoHushedFrames + 1] = f
            end
        end
    end

    NS.UnhushWhoUI = function()
        if InCombatLockdown and InCombatLockdown() then
            S.runtimeCache.pendingUnhushWho = true
            return
        end
        S.runtimeCache.pendingUnhushWho = nil
        for i = 1, #whoHushedFrames do
            local f = whoHushedFrames[i]
            if f and f.RegisterEvent then pcall(f.RegisterEvent, f, "WHO_LIST_UPDATE") end
        end
        WipeTable(whoHushedFrames)

        if not IsWhoFrameVisible() then
            if C_FriendList and C_FriendList.SetWhoToUi then
                pcall(C_FriendList.SetWhoToUi, false)
            elseif SetWhoToUi then
                pcall(SetWhoToUi, false)
            end
        end
    end

    local function RebuildWhoQueue()
        WipeTable(S.whoQueue)
        local db = _G.MyDeathNoteForeverDB
        if not db or not db.targets then return end
        local pFac = UnitFactionGroup and SafeStr(select(2, pcall(UnitFactionGroup, "player")))
        local fallbackOpp = {}
        for key, entry in pairs(db.targets) do
            if type(entry) == "table" and entry.tracked then
                if pFac and entry.faction and entry.faction ~= pFac then
                    fallbackOpp[#fallbackOpp + 1] = key
                else
                    S.whoQueue[#S.whoQueue + 1] = key
                end
            end
        end
        if #S.whoQueue == 0 and #fallbackOpp > 0 then
            for i = 1, #fallbackOpp do
                S.whoQueue[i] = fallbackOpp[i]
            end
        end
        table.sort(S.whoQueue)
        if S.whoIndex > #S.whoQueue then S.whoIndex = 1 end
    end

    local function IsWhoUIBlocked(isManual)
        if C_GameRules and C_GameRules.IsGameRuleActive and Enum and Enum.GameRule and Enum.GameRule.IngameWhoListDisabled then
            local ok, disabled = pcall(C_GameRules.IsGameRuleActive, Enum.GameRule.IngameWhoListDisabled)
            if ok and SafeBool(disabled) == true then return true end
        end
        if not isManual then
            return IsWhoFrameVisible()
        end
        return false
    end

    local whoSysFilterUntil = 0
    local whoSysFilterInstalled = false
    local function InstallWhoChatFilter()
        if whoSysFilterInstalled or not ChatFrame_AddMessageEventFilter then return end
        whoSysFilterInstalled = true
        pcall(ChatFrame_AddMessageEventFilter, "CHAT_MSG_SYSTEM", function(_, _, msg)
            local now = GetTime and SafeNum(GetTime()) or 0
            if now <= whoSysFilterUntil and type(msg) == "string" then
                if msg:find("player total", 1, true)
                    or msg:find("players total", 1, true)
                    or msg:find("Всего игроков:", 1, true)
                    or msg:find("Игроков:", 1, true)
                    or msg:find("|Hplayer:", 1, true) then
                    return true
                end
            end
            return false
        end)
    end

    local function SendWhoSafe(query)
        if InCombatLockdown and InCombatLockdown() then return false end
        InstallWhoChatFilter()
        whoSysFilterUntil = (GetTime and SafeNum(GetTime()) or 0) + 3.5
        HushWhoUI()
        -- SetWhoToUi(false) ensures WoW NEVER pops open FriendsFrame/WhoFrame for small exact queries
        if C_FriendList and C_FriendList.SendWho then
            if C_FriendList.SetWhoToUi then pcall(C_FriendList.SetWhoToUi, false) end
            local ok = pcall(C_FriendList.SendWho, query)
            if not ok then
                local origin = Enum and Enum.SocialWhoOrigin and Enum.SocialWhoOrigin.Social
                if origin ~= nil then
                    ok = pcall(C_FriendList.SendWho, query, origin)
                end
            end
            if not ok then
                whoSysFilterUntil = 0
                NS.UnhushWhoUI()
            end
            return ok
        elseif SendWho then
            if SetWhoToUi then pcall(SetWhoToUi, false) end
            local ok = pcall(SendWho, query)
            if not ok then
                whoSysFilterUntil = 0
                NS.UnhushWhoUI()
            end
            return ok
        end
        whoSysFilterUntil = 0
        NS.UnhushWhoUI()
        return false
    end

    local function BuildWhoSearchQuery(entry)
        if not entry then return "" end
        local fullNoRealm = Trim((SafeStr(entry.name) or ""):gsub("%-.*$", ""))
        local raw = fullNoRealm
        if raw == "" then
            raw = Trim(SafeStr(entry.firstName) or "")
        end
        if raw == "" then return "" end
        if raw:find(" ", 1, true) then
            return 'n-"' .. raw .. '"'
        end
        return 'n-' .. raw
    end

    NS.QueryWhoForKey = function(targetKey, forceManual)
        local db = InitDB()
        local s = db.settings
        if not s.enabled then return false end
        if InCombatLockdown and InCombatLockdown() then
            if forceManual then PrintMsg(L("Недоступно в бою: запрос /who заблокирован Blizzard.", "Unavailable in combat: /who is locked by Blizzard.")) end
            return false
        end
        if not forceManual and not s.autoWho then return false end
        if not forceManual and ((C_Secrets ~= nil) or IsForeverClient()
            or (GetBuildInfo and (SafeNum(select(4, GetBuildInfo())) or 0) >= 120000)) then
            return false
        end
        if IsWhoUIBlocked(forceManual) then
            if forceManual then PrintMsg(L("Список /who отключён правилами сервера.", "/who list is disabled by game rules.")) end
            return false
        end

        local now = GetTime and SafeNum(GetTime()) or 0
        local throttleWin = forceManual and 2.5 or 5.0
        if S.whoPendingKey and (now - S.whoPendingAt) <= throttleWin then
            if forceManual then PrintMsg(L("Предыдущий запрос /who ещё выполняется, подождите пару секунд.", "Previous /who request is still pending, wait a moment.")) end
            return false
        end

        local entry = targetKey and db.targets[targetKey]
        if not entry then return false end

        local qPrimary = BuildWhoSearchQuery(entry)
        local qFallback = (entry.firstName and entry.firstName ~= "" and entry.firstName) or (entry.name and entry.name:gsub("%-.*$", "")) or entry.name
        if qPrimary == "" then return false end

        S.whoPendingKey = targetKey
        S.whoPendingAt = now
        S.whoPendingManual = forceManual and true or false
        local ok = SendWhoSafe(qPrimary)
        if not ok and qFallback and qFallback ~= "" and qFallback ~= qPrimary then
            ok = SendWhoSafe(qFallback)
        end
        if not ok then
            S.whoPendingKey = nil
            S.whoPendingManual = false
            return false
        end
        if forceManual then PrintMsg(L("Проверка /who: ", "Scanning /who: ") .. (entry.name or "?") .. "...") end
        return true
    end

    NS.QueryNextWho = function(forceManual)
        local db = InitDB()
        local s = db.settings
        if not s.enabled then return false end
        if InCombatLockdown and InCombatLockdown() then
            if forceManual then PrintMsg(L("Недоступно в бою: запрос /who заблокирован Blizzard.", "Unavailable in combat: /who is locked by Blizzard.")) end
            return false
        end
        if not forceManual and not s.autoWho then return false end
        if not forceManual and ((C_Secrets ~= nil) or IsForeverClient()
            or (GetBuildInfo and (SafeNum(select(4, GetBuildInfo())) or 0) >= 120000)) then
            return false
        end
        if IsWhoUIBlocked(forceManual) then
            if forceManual then PrintMsg(L("Список /who отключён правилами сервера.", "/who list is disabled by game rules.")) end
            return false
        end
        RebuildWhoQueue()
        if #S.whoQueue == 0 then
            if forceManual then PrintMsg(L("Нет отслеживаемых целей для проверки /who.", "No tracked targets to scan via /who.")) end
            return false
        end
        local key = S.whoQueue[S.whoIndex]
        local sent = NS.QueryWhoForKey(key, forceManual)
        if sent then S.whoIndex = (S.whoIndex % #S.whoQueue) + 1 end
        return sent
    end

    NS.ProcessWhoResult = function()
        if not S.whoPendingKey then return end
        local now = GetTime and SafeNum(GetTime()) or 0
        local targetKey = S.whoPendingKey
        local wasManual = S.whoPendingManual
        S.whoPendingKey = nil
        S.whoPendingManual = false

        if (now - S.whoPendingAt) > 6.0 then
            whoSysFilterUntil = 0
            NS.UnhushWhoUI()
            return
        end

        local db = _G.MyDeathNoteForeverDB
        local entry = db and db.targets and db.targets[targetKey]
        if not entry then
            whoSysFilterUntil = 0
            NS.UnhushWhoUI()
            return
        end

        local num = 0
        if C_FriendList and C_FriendList.GetNumWhoResults then
            local ok, n = pcall(C_FriendList.GetNumWhoResults)
            if ok and SafeNum(n) then num = n end
        elseif GetNumWhoResults then
            local ok, n = pcall(GetNumWhoResults)
            if ok and SafeNum(n) then num = n end
        end

        local targetFirstLow = entry.firstName and LowerUTF8(entry.firstName) or LowerUTF8((entry.name or ""):gsub("%-.*$", ""))
        local allowFirstFallback = (targetFirstLow ~= nil and targetFirstLow ~= "")
        local exactMatch = nil
        local firstMatches = {}

        for i = 1, math.min(num, 50) do
            local infoName, infoLvl, infoArea, infoClass
            if C_FriendList and C_FriendList.GetWhoInfo then
                local ok, info = pcall(C_FriendList.GetWhoInfo, i)
                if ok and type(info) == "table" then
                    infoName  = SafeStr(info.fullName) or SafeStr(info.name)
                    infoLvl   = SafeNum(info.level)
                    infoArea  = SafeStr(info.area)
                    infoClass = SafeStr(info.filename)
                end
            elseif GetWhoInfo then
                local ok, n, _, l, _, _, z, _, cls = pcall(GetWhoInfo, i)
                if ok then
                    infoName  = SafeStr(n); infoLvl = SafeNum(l); infoArea = SafeStr(z); infoClass = SafeStr(cls)
                end
            end
            if infoName then
                local rKey, _, rFirst = NormalizeName(infoName)
                if rKey == targetKey then
                    exactMatch = { name = infoName, level = infoLvl, zone = infoArea, classFile = infoClass }
                    break
                elseif allowFirstFallback and rFirst and LowerUTF8(rFirst) == targetFirstLow then
                    firstMatches[#firstMatches + 1] = { name = infoName, level = infoLvl, zone = infoArea, classFile = infoClass }
                end
            end
        end

        local chosen = exactMatch
        if not chosen and #firstMatches == 1 then chosen = firstMatches[1] end

        if chosen then
            UpsertTarget(chosen.name, {
                level = chosen.level, zone = chosen.zone, classFile = chosen.classFile,
                online = true, whoStatus = "В сети (/who)", seen = true, whoChecked = true,
            })
            if wasManual then
                PrintMsg(string.format("/who: |cff22c55e%s " .. L("в сети", "online") .. "|r — %s", chosen.name, chosen.zone or L("Неизвестно", "Unknown")))
            end
        else
            local tsNow = time and SafeNum(time()) or 0
            local pFac = UnitFactionGroup and SafeStr(select(2, pcall(UnitFactionGroup, "player")))
            local knownOpp = entry.faction and pFac and entry.faction ~= pFac
            local recentlySeen = entry.lastSeen and tsNow > 0 and (tsNow - entry.lastSeen) <= 180
            local statusStr = (#firstMatches > 1) and L("Неоднозначный /who", "Ambiguous /who")
                or (knownOpp and L("Скрыт сервером (др. фр.)", "Hidden (opp. faction)") or L("Нет в /who (оффлайн/др. фр.)", "Not in /who (off/opp.)"))
            -- Never falsely mark opposite-faction targets Offline when Blizzard /who hides enemy faction!
            local newOnline
            if recentlySeen then
                newOnline = true
            elseif knownOpp then
                newOnline = nil -- preserve previous online state
            else
                newOnline = (entry.online == true and #firstMatches > 1) and true or false
            end
            UpsertTarget(entry.name, {
                online = newOnline,
                whoStatus = statusStr,
                whoChecked = true,
            })
            if wasManual then
                if knownOpp then
                    PrintMsg(string.format("/who: %s — %s", entry.name, L("сервер скрывает вражескую фракцию в /who (статус сохранён).", "server hides opposite faction in /who (status kept).")))
                else
                    PrintMsg(string.format("/who: %s — %s", entry.name, statusStr))
                end
            end
        end

        whoSysFilterUntil = 0
        if C_Timer and C_Timer.After then C_Timer.After(0, NS.UnhushWhoUI) else NS.UnhushWhoUI() end
        NS.NotifyDataChanged("all")
    end
end
