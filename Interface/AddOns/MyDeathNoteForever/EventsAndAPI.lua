local _, NS = ...

local State = NS.State

local SafeStr = NS.SafeStr
local SafeNum = NS.SafeNum
local SafeBool = NS.SafeBool
local IsSecret = NS.IsSecret
local WipeTable = NS.WipeTable
local SafeRegisterEvent = NS.SafeRegisterEvent
local Trim = NS.Trim
local LowerUTF8 = NS.LowerUTF8
local IsForeverClient = NS.IsForeverClient
local NormalizeName = NS.NormalizeName
local GetUnitFullName = NS.GetUnitFullName
local PrintMsg = NS.PrintMsg
local InitDB = NS.InitDB
local FindEntry = NS.FindEntry
local FindEntryByGUID = NS.FindEntryByGUID
local UpsertTarget = NS.UpsertTarget
local NotifyDataChanged = NS.NotifyDataChanged

local RecordEnemyLocation = NS.RecordEnemyLocation
local GetUnitGuildSafe = NS.GetUnitGuildSafe
local ExtractUnitSpec = NS.ExtractUnitSpec
local ComputeThreatRating = NS.ComputeThreatRating
local IsInSanctuary = NS.IsInSanctuary
local IsOnBattleground = NS.IsOnBattleground
local AnnounceEnemyToChat = NS.AnnounceEnemyToChat
local ToggleGuildTrack = NS.ToggleGuildTrack
local IsGuildTracked = NS.IsGuildTracked
local ExportTargetsString = NS.ExportTargetsString
local ImportTargetsString = NS.ImportTargetsString
local ResolveUnitByGUID = NS.ResolveUnitByGUID
local GetLFF = NS.GetLFF
local IsInspectFrameOpenSafe = NS.IsInspectFrameOpenSafe
local CanInspectUnitSafe = NS.CanInspectUnitSafe
local ApplyGearScoreToTarget = NS.ApplyGearScoreToTarget
local CalcGearScoreFromSnapshot = NS.CalcGearScoreFromSnapshot
local SnapshotInspectItems = NS.SnapshotInspectItems
local CalcUnitGearScore = NS.CalcUnitGearScore
local RequestUnitInspect = NS.RequestUnitInspect
local ManualInspectKey = NS.ManualInspectKey
local TryAutoInspectNearby = NS.TryAutoInspectNearby
local UnhushWhoUI = NS.UnhushWhoUI
local QueryWhoForKey = NS.QueryWhoForKey
local QueryNextWho = NS.QueryNextWho
local ProcessWhoResult = NS.ProcessWhoResult

-- ============================================================================
-- Nameplate Range Boost & Self GearScore Cache
-- ============================================================================

local function BoostDetectionRange(enable)
    InitDB()
    if not MyDeathNoteForeverDB or not MyDeathNoteForeverDB.settings then return end
    if InCombatLockdown and InCombatLockdown() then
        if enable ~= nil then
            State.runtimeCache.pendingRangeBoost = (enable == true)
        else
            State.runtimeCache.pendingRangeBoost = (MyDeathNoteForeverDB.settings.enabled and MyDeathNoteForeverDB.settings.boostNameplateRange ~= false)
        end
        return
    end
    State.runtimeCache.pendingRangeBoost = nil

    local getFn = (C_CVar and C_CVar.GetCVar) or GetCVar
    local setFn = (C_CVar and C_CVar.SetCVar) or SetCVar
    if not (getFn and setFn) then return end

    local shouldEnable = (enable ~= nil) and (enable == true)
        or (enable == nil and MyDeathNoteForeverDB.settings.enabled and MyDeathNoteForeverDB.settings.boostNameplateRange ~= false)

    if shouldEnable then
        local ok, curStr = pcall(getFn, "nameplateMaxDistance")
        local cur = ok and tonumber(SafeStr(curStr) or "")
        if MyDeathNoteForeverDB.settings._origNameplateMaxDist == nil and cur and cur > 0 and cur < 240 then
            MyDeathNoteForeverDB.settings._origNameplateMaxDist = tostring(cur)
        end
        local baseCur = tonumber(MyDeathNoteForeverDB.settings._origNameplateMaxDist or "") or cur
        local targetDist = math.min(360, math.max(240, (baseCur and baseCur > 0 and math.floor(baseCur * 6)) or 300))
        if not cur or cur < targetDist then
            pcall(setFn, "nameplateMaxDistance", tostring(targetDist))
        end
    else
        local orig = MyDeathNoteForeverDB.settings._origNameplateMaxDist or State.runtimeCache.origNameplateMaxDistance
        if orig then
            pcall(setFn, "nameplateMaxDistance", tostring(orig))
            MyDeathNoteForeverDB.settings._origNameplateMaxDist = nil
            State.runtimeCache.origNameplateMaxDistance = nil
        end
    end
end
NS.BoostDetectionRange = BoostDetectionRange

local function RefreshSelfGearScore()
    local now = GetTime and SafeNum(GetTime()) or 0
    if (now - (State.cachedSelfGSAt or 0)) < 10 and State.cachedSelfGS then return end
    State.cachedSelfGSAt = now
    local gs, ail = CalcUnitGearScore("player", nil, function(_, cbGs, cbAil)
        if cbGs and cbGs > 0 then State.cachedSelfGS = cbGs end
        if cbAil and cbAil > 0 then State.cachedSelfILvl = cbAil end
    end)
    if gs and gs > 0 then State.cachedSelfGS = gs end
    if ail and ail > 0 then State.cachedSelfILvl = ail end
end
NS.RefreshSelfGearScore = RefreshSelfGearScore

-- ============================================================================
-- Event Frame & Scheduler
-- ============================================================================

do
    local buildToc = GetBuildInfo and SafeNum(select(4, GetBuildInfo())) or 0
    local evState = {
        isRetail12 = (buildToc >= 120000) or (C_Secrets ~= nil) or IsForeverClient(),
        lastPlayerHP = nil,
        sessionPinsCleaned = false,
        radarElapsed = 0,
        attackerPruneElapsed = 0,
        sweepElapsed = 0,
        raidSweepElapsed = 0,
        lastSweepAt = {},
        sweepUnits = { "target", "focus", "mouseover", "targettarget", "focustarget", "pettarget", "party1target", "party2target", "party3target", "party4target" },
        raidUnits = {},
        npUnits = {},
    }
    for idx = 1, 40 do
        evState.raidUnits[idx] = "raid" .. idx .. "target"
        evState.npUnits[idx] = "nameplate" .. idx
    end

    local evFrame = CreateFrame("Frame", "MyDeathNoteForeverEventFrame")
    NS.evFrame = evFrame

    SafeRegisterEvent(evFrame, "ADDON_LOADED")
    SafeRegisterEvent(evFrame, "PLAYER_ENTERING_WORLD")
    SafeRegisterEvent(evFrame, "PLAYER_LOGOUT")
    if not evState.isRetail12 then
        SafeRegisterEvent(evFrame, "COMBAT_LOG_EVENT_UNFILTERED")
    end
    SafeRegisterEvent(evFrame, "PARTY_KILL")
    SafeRegisterEvent(evFrame, "UNIT_DIED")
    SafeRegisterEvent(evFrame, "PLAYER_DEAD")
    SafeRegisterEvent(evFrame, "PLAYER_REGEN_DISABLED")
    SafeRegisterEvent(evFrame, "PLAYER_REGEN_ENABLED")
    SafeRegisterEvent(evFrame, "UNIT_COMBAT", "player")
    SafeRegisterEvent(evFrame, "UNIT_HEALTH", "player")
    SafeRegisterEvent(evFrame, "UNIT_TARGET")
    SafeRegisterEvent(evFrame, "UNIT_FACTION")
    SafeRegisterEvent(evFrame, "UNIT_SPELLCAST_START")
    SafeRegisterEvent(evFrame, "UNIT_SPELLCAST_CHANNEL_START")
    SafeRegisterEvent(evFrame, "UNIT_SPELLCAST_SUCCEEDED")
    SafeRegisterEvent(evFrame, "UNIT_AURA")
    SafeRegisterEvent(evFrame, "UNIT_NAME_UPDATE")
    SafeRegisterEvent(evFrame, "ZONE_CHANGED_NEW_AREA")
    SafeRegisterEvent(evFrame, "DUEL_REQUESTED")
    SafeRegisterEvent(evFrame, "DUEL_INBOUNDS")
    SafeRegisterEvent(evFrame, "DUEL_FINISHED")
    SafeRegisterEvent(evFrame, "PLAYER_TARGET_CHANGED")
    SafeRegisterEvent(evFrame, "PLAYER_FOCUS_CHANGED")
    SafeRegisterEvent(evFrame, "UPDATE_MOUSEOVER_UNIT")
    SafeRegisterEvent(evFrame, "NAME_PLATE_UNIT_ADDED")
    SafeRegisterEvent(evFrame, "NAME_PLATE_UNIT_REMOVED")
    SafeRegisterEvent(evFrame, "WHO_LIST_UPDATE")
    SafeRegisterEvent(evFrame, "INSPECT_READY")
    SafeRegisterEvent(evFrame, "GET_ITEM_INFO_RECEIVED")
    SafeRegisterEvent(evFrame, "PLAYER_EQUIPMENT_CHANGED")

    local function SweepHostileUnitToken(u, isPlate, now)
        if not u or not UnitExists or SafeBool(UnitExists(u)) ~= true then return end
        if UnitIsUnit and SafeBool(UnitIsUnit(u, "player")) == true then return end
        if not UnitIsPlayer or SafeBool(UnitIsPlayer(u)) ~= true then return end
        if UnitIsDeadOrGhost and SafeBool(UnitIsDeadOrGhost(u)) == true then return end

        local guid = UnitGUID and SafeStr(UnitGUID(u))
        if guid then
            local prevAt = evState.lastSweepAt[guid]
            if prevAt and (now - prevAt) < 1.5 then return end
        end

        local isOpp = NS.IsOppositeFactionPlayer and NS.IsOppositeFactionPlayer(u)
        local k, _, fn = GetUnitFullName(u)
        local entry = k and select(1, FindEntry(k, fn))
        if not isOpp and (not entry or not entry.tracked) then return end

        local uniq = guid or k or u
        local prevAt = evState.lastSweepAt[uniq]
        if not prevAt or (now - prevAt) >= 1.5 then
            evState.lastSweepAt[uniq] = now
            if NS.ObserveUnit then NS.ObserveUnit(u, isPlate) end
        end
    end

    local function FastHostileSweep(now, includeRaid)
        if IsOnBattleground() or IsInSanctuary() then return end
        local fixed = evState.sweepUnits
        for i = 1, #fixed do
            SweepHostileUnitToken(fixed[i], false, now)
        end
        if includeRaid and IsInRaid and IsInRaid() and UnitExists then
            local count = (GetNumGroupMembers and SafeNum(GetNumGroupMembers())) or 40
            if count > 40 then count = 40 elseif count < 1 then count = 40 end
            local rUnits = evState.raidUnits
            for i = 1, count do
                SweepHostileUnitToken(rUnits[i], false, now)
            end
        end
        if C_NamePlate and C_NamePlate.GetNamePlates then
            local ok, plates = pcall(C_NamePlate.GetNamePlates)
            if ok and type(plates) == "table" then
                for i = 1, #plates do
                    local u = NS.GetPlateUnit(plates[i])
                    if u then SweepHostileUnitToken(u, true, now) end
                end
            end
        elseif UnitExists then
            local npUnits = evState.npUnits
            for i = 1, 40 do
                SweepHostileUnitToken(npUnits[i], true, now)
            end
        end
    end

    local function HandleItemInfoReceived(itemID, success)
        itemID = SafeNum(itemID)
        if not itemID then return end
        local waiters = State.uncachedItemWaiters[itemID]
        if not waiters then return end
        State.uncachedItemWaiters[itemID] = nil
        if not success then return end

        for guid, info in pairs(waiters) do
            local gs, ail, miss = nil, nil, 0
            local snap = State.cachedInspectSnapshots[guid]
            if snap then
                gs, ail, miss = CalcGearScoreFromSnapshot(snap)
            end
            if not gs then
                local liveUnit = ResolveUnitByGUID(guid)
                if liveUnit then
                    gs, ail, miss = CalcUnitGearScore(liveUnit, info.key)
                end
            end
            if (gs and gs > 0) or (ail and ail > 0) then
                ApplyGearScoreToTarget(guid, info.key, gs, ail, nil, nil, miss)
            end
        end
    end

    local function ResolveSpellNameSafe(spellId)
        if not spellId then return nil end
        if C_Spell and C_Spell.GetSpellName then
            local ok, n = pcall(C_Spell.GetSpellName, spellId)
            if ok then return SafeStr(n) end
        elseif GetSpellInfo then
            local ok, n = pcall(GetSpellInfo, spellId)
            if ok then return SafeStr(n) end
        end
        return nil
    end

    local function TriggerUnitSpellAlert(u, alertKind, spellId, spellName, now)
        local fas = NS.factionAlertState
        if not fas then return end
        local guid = UnitGUID and SafeStr(UnitGUID(u))
        local k, disp, fn = GetUnitFullName(u)
        local actorId = guid or k or u
        if alertKind == "stealth" then
            if fas.stealthAt[actorId] and (now - fas.stealthAt[actorId]) < 4.0 then return end
            fas.stealthAt[actorId] = now
        elseif alertKind == "burst" then
            if fas.burstAt[actorId] and (now - fas.burstAt[actorId]) < 4.0 then return end
            fas.burstAt[actorId] = now
        elseif alertKind == "cast" then
            if fas.castAt[actorId] and (now - fas.castAt[actorId]) < 3.0 then return end
            fas.castAt[actorId] = now
        end

        local fac = nil
        if UnitFactionGroup then
            local okF, fStr = pcall(UnitFactionGroup, u)
            if okF then fac = SafeStr(fStr) end
        end
        local entry = k and select(1, FindEntry(k, fn))
        local cls = (entry and entry.classFile)
        if not cls and UnitClass then
            local okC, _, cFile = pcall(UnitClass, u)
            if okC then cls = SafeStr(cFile) end
        end
        if entry and (not entry.specName or entry.specName == "") and NS.InferSpecFromSpell then
            local guessed = NS.InferSpecFromSpell(spellId, spellName)
            if guessed then entry.specName = guessed end
        end
        local lvl = (entry and entry.level) or (UnitLevel and SafeNum(UnitLevel(u)))
        local distLbl = nil
        if NS.alertFrame and NS.alertFrame.GetUnitDistanceBand then
            distLbl = NS.alertFrame.GetUnitDistanceBand(u)
        end
        -- Suppress plain scan banner before urgent PvP banner so 300s scan cooldown does not block stealth/burst/cast
        if NS.CheckHostileFactionAlert then
            NS.CheckHostileFactionAlert(u, true)
        end
        -- Also emit explicit urgent banner through fas / CLEU equivalent if needed
        local subEv = (alertKind == "cast") and "SPELL_CAST_START" or "SPELL_AURA_APPLIED"
        local flags = (COMBATLOG_OBJECT_TYPE_PLAYER or 0x0400) + (COMBATLOG_OBJECT_REACTION_HOSTILE or 0x0040)
        if fas.HandleCombatPvPCLEU then
            fas.HandleCombatPvPCLEU(subEv, guid or actorId, (entry and entry.name) or disp or "Враг", flags, State.playerGUID, spellId, spellName, now)
        end
    end

    local function ScanHostileUnitAuras(u, now)
        if not u or u == "player" or not UnitExists or SafeBool(UnitExists(u)) ~= true then return end
        if IsOnBattleground() or IsInSanctuary() then return end
        if not NS.IsOppositeFactionPlayer or not NS.IsOppositeFactionPlayer(u) then return end
        local fas = NS.factionAlertState
        if not fas then return end
        local prevScan = State.runtimeCache.auraScanAt[u]
        if prevScan and (now - prevScan) < 0.4 then return end
        State.runtimeCache.auraScanAt[u] = now

        for idx = 1, 40 do
            local sId, sName = nil, nil
            if C_UnitAuras and C_UnitAuras.GetAuraDataByIndex then
                local okA, aura = pcall(C_UnitAuras.GetAuraDataByIndex, u, idx, "HELPFUL")
                if not okA or not aura or IsSecret(aura) or type(aura) ~= "table" then
                    break
                end
                sId = SafeNum(aura.spellId)
                sName = SafeStr(aura.name)
            elseif UnitBuff then
                local okB, bName, _, _, _, _, _, _, _, _, bSpellId = pcall(UnitBuff, u, idx)
                if not okB or not bName then
                    break
                end
                sName = SafeStr(bName)
                sId = SafeNum(bSpellId)
            else
                break
            end

            if fas.IsStealthSpell(sId, sName) then
                TriggerUnitSpellAlert(u, "stealth", sId, sName or ResolveSpellNameSafe(sId) or "Незаметность", now)
                return
            elseif fas.IsBurstSpell(sId, sName) then
                TriggerUnitSpellAlert(u, "burst", sId, sName or ResolveSpellNameSafe(sId) or "Бурст", now)
                return
            end
        end
    end

    local function HasFreshHostileAttacker(now)
        for _, atk in pairs(State.recentAttackers) do
            if type(atk) == "table" and (now - (atk.at or 0)) <= 4.0 then
                return true
            end
        end
        return false
    end

    evFrame:SetScript("OnEvent", function(_, event, arg1, arg2, arg3, ...)
        if event == "ADDON_LOADED" then
            if arg1 == NS.ADDON_NAME or arg1 == "EyeOfGod" then
                InitDB()
                if not evState.sessionPinsCleaned and MyDeathNoteForeverDB.settings.clearMapPinsPerSession ~= false and NS.ClearMapMarkers then
                    evState.sessionPinsCleaned = true
                    NS.ClearMapMarkers(true)
                end
                if NS.CreateMinimapButton then NS.CreateMinimapButton() end
                if NS.InitWorldMapPins then NS.InitWorldMapPins() end
                NotifyDataChanged("all")
            elseif arg1 == "Blizzard_WorldMap" then
                if NS.InitWorldMapPins then NS.InitWorldMapPins() end
            end
            return
        elseif event == "PLAYER_LOGOUT" then
            if MyDeathNoteForeverDB and MyDeathNoteForeverDB.settings and MyDeathNoteForeverDB.settings.clearMapPinsPerSession ~= false and NS.ClearMapMarkers then
                NS.ClearMapMarkers(true)
            end
            return
        elseif event == "PLAYER_ENTERING_WORLD" then
            State.playerGUID = UnitGUID and SafeStr(UnitGUID("player"))
            evState.lastPlayerHP = UnitHealth and SafeNum(UnitHealth("player"))
            if NS.CreateMinimapButton then NS.CreateMinimapButton() end
            if NS.UpdateMinimapPos then NS.UpdateMinimapPos() end
            if NS.alertFrame and MyDeathNoteForeverDB and MyDeathNoteForeverDB.settings and MyDeathNoteForeverDB.settings.alertPoint then
                local ap = MyDeathNoteForeverDB.settings.alertPoint
                NS.alertFrame:ClearAllPoints()
                NS.alertFrame:SetPoint(ap[1], _G[ap[2]] or UIParent, ap[3], ap[4], ap[5])
            end
            if NS.InitWorldMapPins then NS.InitWorldMapPins() end
            BoostDetectionRange()
            RefreshSelfGearScore()
            if NS.RefreshAllPlateMarkers then NS.RefreshAllPlateMarkers() end
            NotifyDataChanged("all")
            return
        elseif event == "PLAYER_EQUIPMENT_CHANGED" then
            State.cachedSelfGSAt = 0
            RefreshSelfGearScore()
            return
        elseif event == "PLAYER_REGEN_DISABLED" then
            if NS.alertTargetBtn and NS.alertTargetBtn.EnableMouse then
                pcall(NS.alertTargetBtn.EnableMouse, NS.alertTargetBtn, false)
            end
            if NS.SnapshotNearbyHostilePlayers then NS.SnapshotNearbyHostilePlayers(true) end
            NotifyDataChanged("list")
            return
        elseif event == "PLAYER_REGEN_ENABLED" then
            if NS.alertTargetBtn and NS.alertTargetBtn.EnableMouse then
                pcall(NS.alertTargetBtn.EnableMouse, NS.alertTargetBtn, true)
            end
            if State.runtimeCache.pendingUnhushWho then
                State.runtimeCache.pendingUnhushWho = nil
                UnhushWhoUI()
            end
            if State.runtimeCache.pendingRangeBoost ~= nil then
                local val = State.runtimeCache.pendingRangeBoost
                State.runtimeCache.pendingRangeBoost = nil
                BoostDetectionRange(val)
            end
            if State.pendingSecureButtons then
                State.pendingSecureButtons = nil
                if NS.RenderVisibleRows then NS.RenderVisibleRows() end
            end
            NotifyDataChanged("list")
            return
        elseif event == "ZONE_CHANGED_NEW_AREA" then
            State.runtimeCache.sanctuaryAt = -1
            State.runtimeCache.bgAt = -1
            if NS.RefreshAllPlateMarkers then NS.RefreshAllPlateMarkers() end
            NotifyDataChanged("pins")
            NotifyDataChanged("radar")
            return
        elseif event == "DUEL_REQUESTED" then
            local dName = SafeStr(arg1)
            if dName then
                State.runtimeCache.lastDuelOpponentKey = select(1, NormalizeName(dName))
            end
            return
        elseif event == "DUEL_INBOUNDS" then
            State.runtimeCache.duelActive = true
            if UnitExists and SafeBool(UnitExists("target")) == true and NS.IsOppositeFactionPlayer and NS.IsOppositeFactionPlayer("target") then
                local tk = select(1, GetUnitFullName("target"))
                if tk then State.runtimeCache.lastDuelOpponentKey = tk end
                local tg = UnitGUID and SafeStr(UnitGUID("target"))
                if tg then State.runtimeCache.lastDuelOpponentGUID = tg end
            end
            return
        elseif event == "DUEL_FINISHED" then
            State.runtimeCache.duelActive = false
            State.runtimeCache.lastDuelAt = GetTime and SafeNum(GetTime()) or 0
            return
        elseif event == "UNIT_COMBAT" then
            if SafeStr(arg1) == "player" then
                if NS.SnapshotNearbyHostilePlayers then NS.SnapshotNearbyHostilePlayers(false) end
                local now = GetTime and SafeNum(GetTime()) or 0
                if HasFreshHostileAttacker(now) then
                    State.runtimeCache.lastHostileDamageAt = now
                end
            end
            return
        elseif event == "UNIT_HEALTH" then
            if SafeStr(arg1) == "player" and UnitHealth then
                local hp = SafeNum(UnitHealth("player"))
                if hp and evState.lastPlayerHP and hp < evState.lastPlayerHP then
                    if NS.SnapshotNearbyHostilePlayers then NS.SnapshotNearbyHostilePlayers(false) end
                    local now = GetTime and SafeNum(GetTime()) or 0
                    if HasFreshHostileAttacker(now) then
                        State.runtimeCache.lastHostileDamageAt = now
                    end
                end
                if hp then evState.lastPlayerHP = hp end
            end
            return
        elseif event == "UNIT_TARGET" then
            local u = SafeStr(arg1)
            if u and u ~= "player" then
                if NS.SnapshotUnitAsAttacker then NS.SnapshotUnitAsAttacker(u, GetTime and SafeNum(GetTime()) or 0) end
                if NS.ObserveUnit then NS.ObserveUnit(u .. "target", false) end
            end
            return
        elseif event == "UNIT_FACTION" or event == "UNIT_NAME_UPDATE" then
            local u = SafeStr(arg1)
            if u and u ~= "player" and NS.ObserveUnit then
                NS.ObserveUnit(u, u:find("^nameplate") ~= nil)
            end
            return
        elseif event == "UNIT_SPELLCAST_START" or event == "UNIT_SPELLCAST_CHANNEL_START" then
            local u = SafeStr(arg1)
            if u and u ~= "player" and NS.IsOppositeFactionPlayer and NS.IsOppositeFactionPlayer(u) then
                local isPlate = u:find("^nameplate") ~= nil
                if NS.ObserveUnit then NS.ObserveUnit(u, isPlate) end
                if not IsOnBattleground() and not IsInSanctuary() then
                    local sId = SafeNum(arg3)
                    local sName = nil
                    local infoFn = (event == "UNIT_SPELLCAST_CHANNEL_START") and UnitChannelInfo or UnitCastingInfo
                    if infoFn then
                        local okI, cName, _, _, _, _, _, _, _, cSpellId = pcall(infoFn, u)
                        if okI then
                            sName = SafeStr(cName) or sName
                            sId = SafeNum(cSpellId) or sId
                        end
                    end
                    sName = sName or ResolveSpellNameSafe(sId)
                    local fas = NS.factionAlertState
                    if fas and fas.IsDangerCastSpell(sId, sName) then
                        local tgtPlayer = false
                        local uTgt = u .. "target"
                        if UnitExists then
                            local okE, ex = pcall(UnitExists, uTgt)
                            if okE and IsSecret(ex) then
                                tgtPlayer = true
                            elseif okE and SafeBool(ex) == true and UnitIsUnit then
                                local okU, isP = pcall(UnitIsUnit, uTgt, "player")
                                tgtPlayer = (not okU) or IsSecret(isP) or (SafeBool(isP) == true)
                            elseif okE and SafeBool(ex) == false then
                                tgtPlayer = true
                            end
                        else
                            tgtPlayer = true
                        end
                        if tgtPlayer then
                            local now = GetTime and SafeNum(GetTime()) or 0
                            TriggerUnitSpellAlert(u, "cast", sId, sName or "Заклинание", now)
                        end
                    end
                end
            end
            return
        elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
            local u = SafeStr(arg1)
            if u and u ~= "player" and not IsOnBattleground() and not IsInSanctuary() and NS.IsOppositeFactionPlayer and NS.IsOppositeFactionPlayer(u) then
                local sId = SafeNum(arg3)
                local sName = ResolveSpellNameSafe(sId)
                local now = GetTime and SafeNum(GetTime()) or 0
                local fas = NS.factionAlertState
                if fas and fas.IsStealthSpell(sId, sName) then
                    TriggerUnitSpellAlert(u, "stealth", sId, sName or "Незаметность", now)
                elseif fas and fas.IsBurstSpell(sId, sName) then
                    TriggerUnitSpellAlert(u, "burst", sId, sName or "Бурст", now)
                end
            end
            return
        elseif event == "UNIT_AURA" then
            local u = SafeStr(arg1)
            if u and u ~= "player" then
                ScanHostileUnitAuras(u, GetTime and SafeNum(GetTime()) or 0)
            end
            return
        elseif event == "COMBAT_LOG_EVENT_UNFILTERED" then
            -- Горячий путь: в рейде этот обработчик вызывается десятки раз в
            -- секунду. pcall вокруг CombatLogGetCurrentEventInfo — это создание
            -- замыкания и защищённого вызова на КАЖДОЕ событие лога. Берём
            -- значения напрямую: в актуальном клиенте функция есть всегда.
            local subEvent, srcGUID, srcName, srcFlags, dstGUID, dstName, dstFlags, a12, a13, a16
            if CombatLogGetCurrentEventInfo then
                local sEv, sG, sN, sFl, _, dG, dN, dFl, _, p12, p13, _, _, p16 = CombatLogGetCurrentEventInfo()
                subEvent, srcGUID, srcName, srcFlags, dstGUID, dstName, dstFlags, a12, a13, a16 = sEv, sG, sN, sFl, dG, dN, dFl, p12, p13, p16
            else
                local e4, e5, e6, e7, e8, e9, e10, e11, e12, e13, _, _, e16 = ...
                subEvent = arg2
                srcGUID, srcName, srcFlags = e4, e5, e6
                if type(e7) == "number" or e7 == nil then
                    dstGUID, dstName, dstFlags, a12, a13, a16 = e8, e9, e10, e12, e13, e16
                else
                    dstGUID, dstName, dstFlags = e7, e8, e9
                    a12, a13, a16 = e11, e12, e16
                end
            end
            if type(subEvent) ~= "string" then return end
            -- SafeStr/SafeNum остаются: в 11.x строки могут быть «secret», и
            -- любая операция с ними (включая :find) валит обработчик. Цена
            -- шести вызовов на событие несопоставима с риском.
            subEvent = SafeStr(subEvent)
            srcGUID  = SafeStr(srcGUID)
            srcName  = SafeStr(srcName)
            srcFlags = SafeNum(srcFlags)
            dstGUID  = SafeStr(dstGUID)
            dstName  = SafeStr(dstName)
            dstFlags = SafeNum(dstFlags)
            local overkill = (subEvent == "SWING_DAMAGE") and a13 or a16
            local isCombatSubEvent = (subEvent == "UNIT_DIED" or subEvent == "PARTY_KILL"
                or subEvent == "SWING_DAMAGE" or subEvent == "RANGE_DAMAGE"
                or subEvent == "SPELL_DAMAGE" or subEvent == "SPELL_PERIODIC_DAMAGE"
                or subEvent == "DAMAGE_SHIELD" or subEvent == "SPELL_AURA_APPLIED"
                or subEvent == "SPELL_CAST_START" or subEvent == "SPELL_CAST_SUCCESS")
            if NS.RecordKillerFromCombatLog then
                NS.RecordKillerFromCombatLog(subEvent, srcGUID, srcName, srcFlags, dstGUID, dstName, dstFlags, overkill, isCombatSubEvent, SafeNum(a12), SafeStr(a13))
            end
            return
        elseif event == "PARTY_KILL" then
            local atkGUID = SafeStr(arg1)
            local tgtGUID = SafeStr(arg2)
            if not State.playerGUID and UnitGUID then State.playerGUID = SafeStr(UnitGUID("player")) end
            if tgtGUID == State.playerGUID and atkGUID and atkGUID ~= State.playerGUID then
                if NS.CommitKiller then NS.CommitKiller(atkGUID, nil) end
            elseif atkGUID == State.playerGUID and tgtGUID and tgtGUID ~= State.playerGUID then
                if NS.RecordOurKill then NS.RecordOurKill(tgtGUID, nil) end
            end
            return
        elseif event == "UNIT_DIED" then
            local deadGUID = SafeStr(arg1)
            if not State.playerGUID and UnitGUID then State.playerGUID = SafeStr(UnitGUID("player")) end
            if deadGUID and deadGUID == State.playerGUID and NS.ResolveKillerFromState then
                NS.ResolveKillerFromState()
            end
            return
        elseif event == "PLAYER_DEAD" then
            if not State.playerGUID and UnitGUID then State.playerGUID = SafeStr(UnitGUID("player")) end
            local resolved = NS.ResolveKillerFromState and NS.ResolveKillerFromState()
            if not resolved and C_Timer and C_Timer.After and not State.delayedDeathCheckPending then
                State.delayedDeathCheckPending = true
                C_Timer.After(0.18, function()
                    State.delayedDeathCheckPending = false
                    if NS.ResolveKillerFromState then NS.ResolveKillerFromState() end
                end)
            end
            return
        elseif event == "PLAYER_TARGET_CHANGED" then
            if NS.ObserveUnit then NS.ObserveUnit("target", false) end
            if (not InCombatLockdown or not InCombatLockdown()) and TryAutoInspectNearby then TryAutoInspectNearby("target") end
        elseif event == "PLAYER_FOCUS_CHANGED" then
            if NS.ObserveUnit then NS.ObserveUnit("focus", false) end
            if (not InCombatLockdown or not InCombatLockdown()) and TryAutoInspectNearby then TryAutoInspectNearby("focus") end
        elseif event == "UPDATE_MOUSEOVER_UNIT" then
            if NS.ObserveUnit then NS.ObserveUnit("mouseover", false) end
            if (not InCombatLockdown or not InCombatLockdown()) and TryAutoInspectNearby then TryAutoInspectNearby("mouseover") end
        elseif event == "NAME_PLATE_UNIT_ADDED" then
            local u = SafeStr(arg1)
            if u then
                if C_NamePlate and C_NamePlate.GetNamePlateForUnit then
                    local ok, plate = pcall(C_NamePlate.GetNamePlateForUnit, u)
                    if ok and plate and not NS.IsPlateForbidden(plate) and State.plateUnits then
                        State.plateUnits[plate] = u
                    end
                end
                if NS.ObserveUnit then NS.ObserveUnit(u, true) end
                if (not InCombatLockdown or not InCombatLockdown()) and TryAutoInspectNearby then TryAutoInspectNearby(u) end
            end
        elseif event == "NAME_PLATE_UNIT_REMOVED" then
            local u = SafeStr(arg1)
            if u and C_NamePlate and C_NamePlate.GetNamePlateForUnit then
                local ok, plate = pcall(C_NamePlate.GetNamePlateForUnit, u)
                if ok and plate and not NS.IsPlateForbidden(plate) then
                    if State.plateUnits then State.plateUnits[plate] = nil end
                    if State.plateMarkers[plate] then
                        State.plateMarkers[plate].host:Hide()
                    end
                end
            end
        elseif event == "WHO_LIST_UPDATE" then
            ProcessWhoResult()
        elseif event == "INSPECT_READY" then
            local readyGUID = SafeStr(arg1)
            if not readyGUID or IsSecret(readyGUID) then return end

            local wasOurInspect = State.pendingInspect and (State.pendingInspect.guid == readyGUID)
            local pendingKey = wasOurInspect and State.pendingInspect.key or nil
            local wasOwnNotify = wasOurInspect and State.pendingInspect.ownNotify or false
            if wasOurInspect then
                State.pendingInspect = nil
            end

            local matchEntry, matchKey = FindEntryByGUID(readyGUID)
            local liveUnit = ResolveUnitByGUID(readyGUID)
            if not matchEntry and liveUnit then
                local uKey, _, uFirst = GetUnitFullName(liveUnit)
                matchEntry, matchKey = FindEntry(uKey, uFirst)
                if matchEntry and not matchEntry.guid then
                    matchEntry.guid = readyGUID
                end
            end

            local targetKey = (matchEntry and matchEntry.key) or matchKey or pendingKey
            if targetKey then
                if liveUnit then
                    if matchEntry then
                        RecordEnemyLocation(matchEntry, liveUnit)
                    end
                    local snap = SnapshotInspectItems(readyGUID, liveUnit, targetKey)
                    local specName = ExtractUnitSpec(liveUnit)
                    local appliedViaLFF = false
                    local LFF = GetLFF()
                    if LFF and type(LFF.GetAverageItemLevel) == "function" then
                        local cb = function(asyncRes)
                            if type(asyncRes) ~= "table" then return end
                            local aGs  = SafeNum(asyncRes.TacoTipGearScore) or SafeNum(asyncRes.TipTacGearScore)
                            local aAil = SafeNum(asyncRes.value)
                            if (aGs and aGs > 0) or (aAil and aAil > 0) then
                                ApplyGearScoreToTarget(readyGUID, targetKey, aGs and aGs > 0 and math.floor(aGs) or nil, aAil and aAil > 0 and math.floor(aAil) or nil, nil, specName, 0)
                            end
                        end
                        local okL, resL = pcall(LFF.GetAverageItemLevel, LFF, liveUnit, cb)
                        if okL and type(resL) == "table" then
                            local lGs  = SafeNum(resL.TacoTipGearScore) or SafeNum(resL.TipTacGearScore)
                            local lAil = SafeNum(resL.value)
                            if (lGs and lGs > 0) or (lAil and lAil > 0) then
                                appliedViaLFF = true
                                ApplyGearScoreToTarget(readyGUID, targetKey, lGs and lGs > 0 and math.floor(lGs) or nil, lAil and lAil > 0 and math.floor(lAil) or nil, nil, specName, 0)
                            end
                        end
                    end
                    if not appliedViaLFF then
                        if snap then
                            local sGs, sAil, sMissing = CalcGearScoreFromSnapshot(snap)
                            if (sGs and sGs > 0) or (sAil and sAil > 0) then
                                ApplyGearScoreToTarget(readyGUID, targetKey, sGs, sAil, nil, specName, sMissing)
                            elseif specName then
                                ApplyGearScoreToTarget(readyGUID, targetKey, nil, nil, nil, specName, 0)
                            end
                        elseif specName then
                            ApplyGearScoreToTarget(readyGUID, targetKey, nil, nil, nil, specName, 0)
                        end
                    end
                elseif State.cachedInspectSnapshots[readyGUID] then
                    local sGs, sAil, sMissing = CalcGearScoreFromSnapshot(State.cachedInspectSnapshots[readyGUID])
                    if (sGs and sGs > 0) or (sAil and sAil > 0) then
                        ApplyGearScoreToTarget(readyGUID, targetKey, sGs, sAil, nil, nil, sMissing)
                    end
                end
            end

            if wasOwnNotify and ClearInspectPlayer and not IsInspectFrameOpenSafe() then
                if C_Timer and C_Timer.After then
                    C_Timer.After(0.08, function()
                        if not State.pendingInspect and not IsInspectFrameOpenSafe() then
                            pcall(ClearInspectPlayer)
                        end
                    end)
                end
            end
        elseif event == "GET_ITEM_INFO_RECEIVED" then
            HandleItemInfoReceived(arg1, arg2)
        end
    end)

    evFrame:SetScript("OnUpdate", function(_, elapsed)
        local dt = elapsed or 0
        local s = MyDeathNoteForeverDB and MyDeathNoteForeverDB.settings
        local canAutoWho = s and s.autoWho and (not evState.isRetail12)
        local needSweep = s and s.enabled and (s.hostileFactionAlert or s.alertBanner or s.worldMarker)
        if not State.whoPendingKey and not State.pendingInspect and (not s or not s.enabled or (not needSweep and not s.showRadar and not s.autoInspect and not canAutoWho)) then
            return
        end

        local now = GetTime and SafeNum(GetTime()) or 0

        if State.whoPendingKey and (now - (State.whoPendingAt or 0)) > 5.0 then
            State.whoPendingKey = nil
            UnhushWhoUI()
        end
        if State.pendingInspect and (now - (State.pendingInspect.requestedAt or 0)) > 3.5 then
            local pKey = State.pendingInspect.key
            local pEntry = pKey and MyDeathNoteForeverDB and MyDeathNoteForeverDB.targets and MyDeathNoteForeverDB.targets[pKey]
            if pEntry and not pEntry.gearScore and pEntry.inspectStatus == "Осмотр..." then
                pEntry.inspectStatus = "Нет ответа"
                NotifyDataChanged("list")
            end
            State.pendingInspect = nil
        end

        -- Periodic GC cleanup
        evState.attackerPruneElapsed = evState.attackerPruneElapsed + dt
        if evState.attackerPruneElapsed >= 5.0 then
            evState.attackerPruneElapsed = 0
            for rk, rv in pairs(State.recentAttackers) do
                if rv and (now - (rv.at or 0)) > 30 then
                    State.recentAttackers[rk] = nil
                end
            end
            for sk, sat in pairs(evState.lastSweepAt) do
                if (now - sat) > 15 then evState.lastSweepAt[sk] = nil end
            end
            for ck, cat in pairs(State.runtimeCache.cleuActorAt) do
                if (now - cat) > 15 then State.runtimeCache.cleuActorAt[ck] = nil end
            end
            for gk, gat in pairs(State.runtimeCache.gsCalcAt) do
                if (now - gat) > 120 then State.runtimeCache.gsCalcAt[gk] = nil end
            end
            local fas = NS.factionAlertState
            if fas then
                for k, t in pairs(fas.stealthAt) do if (now - t) > 30 then fas.stealthAt[k] = nil end end
                for k, t in pairs(fas.burstAt) do if (now - t) > 30 then fas.burstAt[k] = nil end end
                for k, t in pairs(fas.castAt) do if (now - t) > 30 then fas.castAt[k] = nil end end
                for k, t in pairs(fas.byActor) do if (now - t) > 360 then fas.byActor[k] = nil end end
                local bCd = fas.BANNER_COOLDOWN or 300
                for k, t in pairs(fas.bannerShownAt) do if (now - t) > bCd then fas.bannerShownAt[k] = nil end end
                if type(fas.seenActors) == "table" then
                    for k, rec in pairs(fas.seenActors) do
                        if type(rec) == "table" and (now - (rec.at or 0)) > 3600 then
                            fas.seenActors[k] = nil
                        end
                    end
                end
            end
            -- Fix GC check: snap.capturedAt (not nil snap.at!)
            for guid, snap in pairs(State.cachedInspectSnapshots) do
                if type(snap) == "table" and (now - (snap.capturedAt or snap.at or 0)) > 300 then
                    State.cachedInspectSnapshots[guid] = nil
                end
            end
            for itemID, waiters in pairs(State.uncachedItemWaiters) do
                if type(waiters) == "table" then
                    local hasAny = false
                    for g, info in pairs(waiters) do
                        if type(info) == "table" and (now - (info.at or 0)) <= 30 then
                            hasAny = true
                        else
                            waiters[g] = nil
                        end
                    end
                    if not hasAny then State.uncachedItemWaiters[itemID] = nil end
                else
                    State.uncachedItemWaiters[itemID] = nil
                end
            end
            for lk, lat in pairs(State.lastInspectRequestAt) do
                if (now - lat) > 120 then State.lastInspectRequestAt[lk] = nil end
            end
            for ak, aat in pairs(State.lastAlertAt) do
                if (now - aat) > 360 then State.lastAlertAt[ak] = nil end
            end
            for uk, uat in pairs(State.runtimeCache.cleuUpsertAt) do
                if (now - uat) > 30 then State.runtimeCache.cleuUpsertAt[uk] = nil end
            end
            for ak, aat in pairs(State.runtimeCache.auraScanAt) do
                if (now - aat) > 30 then State.runtimeCache.auraScanAt[ak] = nil end
            end
        end

        if not s or not s.enabled then return end

        if needSweep then
            evState.sweepElapsed = evState.sweepElapsed + dt
            evState.raidSweepElapsed = evState.raidSweepElapsed + dt
            if evState.sweepElapsed >= 0.22 then
                evState.sweepElapsed = 0
                local doRaid = evState.raidSweepElapsed >= 0.60
                if doRaid then evState.raidSweepElapsed = 0 end
                FastHostileSweep(now, doRaid)
            end
        end

        if s.showRadar then
            evState.radarElapsed = evState.radarElapsed + dt
            if evState.radarElapsed >= 0.35 then
                evState.radarElapsed = 0
                if NS.RefreshRadarUI then NS.RefreshRadarUI() end
            end
        end

        if s.autoInspect then
            State.autoInspectElapsed = (State.autoInspectElapsed or 0) + dt
            if State.autoInspectElapsed >= 0.45 then
                State.autoInspectElapsed = 0
                TryAutoInspectNearby()
            end
        end

        if not canAutoWho then return end
        State.whoElapsed = (State.whoElapsed or 0) + dt
        if State.whoElapsed >= (s.whoInterval or 12) then
            State.whoElapsed = 0
            QueryNextWho(false)
        end
    end)
end

-- ============================================================================
-- Public API (_G.MyDeathNoteForeverAPI & Backward-Compat _G.EyeOfGodAPI Alias)
-- ============================================================================

local PublicAPI = {
    Add = function(name, opts)
        local e, isNew = UpsertTarget(name, opts or { source = "manual" })
        if NS.RefreshAllPlateMarkers then NS.RefreshAllPlateMarkers() end
        NotifyDataChanged("pins")
        NotifyDataChanged("list")
        return e, isNew
    end,
    Remove = function(name)
        InitDB()
        local k, _, fn = NormalizeName(name)
        local entry, foundKey = FindEntry(k, fn)
        if entry and foundKey then
            MyDeathNoteForeverDB.targets[foundKey] = nil
            if State.highlightedTargetKey == foundKey then State.highlightedTargetKey = nil end
            if State.whoPendingKey == foundKey then State.whoPendingKey = nil end
            if NS.RefreshAllPlateMarkers then NS.RefreshAllPlateMarkers() end
            NotifyDataChanged("all")
            return true
        end
        return false
    end,
    ClearAll = function()
        InitDB()
        WipeTable(MyDeathNoteForeverDB.targets)
        WipeTable(MyDeathNoteForeverDB.recentKillers)
        if type(MyDeathNoteForeverDB.guilds) == "table" then WipeTable(MyDeathNoteForeverDB.guilds) end
        WipeTable(State.recentAttackers)
        WipeTable(State.lastAlertAt)
        WipeTable(State.lastInspectRequestAt)
        WipeTable(State.cachedInspectSnapshots)
        WipeTable(State.whoQueue)
        State.whoPendingKey = nil
        State.highlightedTargetKey = nil
        if NS.RefreshAllPlateMarkers then NS.RefreshAllPlateMarkers() end
        NotifyDataChanged("all")
    end,
    ClearMapMarkers = function(silent)
        if NS.ClearMapMarkers then return NS.ClearMapMarkers(silent) end
        return 0
    end,
    SetNote = function(name, note)
        InitDB()
        local k, _, fn = NormalizeName(name)
        local entry = FindEntry(k, fn)
        if entry then
            local clean = Trim(note)
            entry.note = (clean ~= "") and clean or nil
            NotifyDataChanged("list")
            NotifyDataChanged("killers")
            return true
        end
        return false
    end,
    ScanTarget = function(name)
        InitDB()
        local k, _, fn = NormalizeName(name)
        local _, foundKey = FindEntry(k, fn)
        if foundKey then
            return QueryWhoForKey(foundKey, true)
        end
        return false
    end,
    QueryNextWho = QueryNextWho,
    Open = function(tab)
        if NS.OpenUI then NS.OpenUI(tab) end
    end,
    OpenKillers = function(sel)
        if NS.OpenKillersUI then return NS.OpenKillersUI(sel) end
    end,
    RefreshKillers = function()
        if NS.RefreshKillersUI then NS.RefreshKillersUI() end
    end,
    SelectKiller = function(indexOrKey)
        if NS.SelectKillerByIndexOrKey then return NS.SelectKillerByIndexOrKey(indexOrKey) end
    end,
    GetRecentKillers = function()
        InitDB()
        return MyDeathNoteForeverDB.recentKillers
    end,
    SetHighlightedTarget = function(nameOrKey)
        InitDB()
        if nameOrKey == nil then
            State.highlightedTargetKey = nil
        elseif MyDeathNoteForeverDB.targets[nameOrKey] then
            State.highlightedTargetKey = nameOrKey
        else
            local k, _, fn = NormalizeName(nameOrKey)
            local _, foundKey = FindEntry(k, fn)
            State.highlightedTargetKey = foundKey or k
        end
        NotifyDataChanged("selection")
        return State.highlightedTargetKey
    end,
    GetHighlightedTarget = function()
        return State.highlightedTargetKey
    end,
    GetEnemySnapshot = function(unitOrKey)
        InitDB()
        if not unitOrKey or IsSecret(unitOrKey) then return nil end
        local u = SafeStr(unitOrKey)
        if not u then return nil end
        local entry = MyDeathNoteForeverDB.targets[u]
        if not entry and UnitExists and SafeBool(UnitExists(u)) == true then
            local guid = UnitGUID and SafeStr(UnitGUID(u))
            if guid then entry = select(1, NS.FindEntryByGUID(guid)) end
            if not entry then
                local k, _, fn = GetUnitFullName(u)
                if k then entry = select(1, FindEntry(k, fn)) end
            end
        end
        if not entry then
            local k, _, fn = NormalizeName(u)
            if k then entry = select(1, FindEntry(k, fn)) end
        end
        if type(entry) ~= "table" then return nil end
        return {
            key       = entry.key,
            name      = entry.name,
            tracked   = entry.tracked == true,
            killsOnMe = entry.killsOnMe or 0,
            myKills   = entry.myKills or 0,
            guild     = entry.guild,
            gearScore = entry.gearScore,
            avgILvl   = entry.avgILvl,
            specName  = entry.specName,
            note      = entry.note,
            lastSeen  = entry.lastSeen,
        }
    end,
    SetExternalPlateRenderer = function(active)
        State.externalPlateRenderer = active and true or false
        if NS.RefreshAllPlateMarkers then NS.RefreshAllPlateMarkers() end
        return State.externalPlateRenderer
    end,
    ApplyDarkGlassSkin = NS.Theme and NS.Theme.ApplyGlassSkin,
    Refresh = function()
        if NS.RefreshUI then NS.RefreshUI() end
    end,
    RefreshPlates = function()
        if NS.RefreshAllPlateMarkers then NS.RefreshAllPlateMarkers() end
    end,
    RefreshWorldMapPins = function()
        if NS.RefreshWorldMapPins then NS.RefreshWorldMapPins() end
    end,
    InitWorldMapPins = function()
        if NS.InitWorldMapPins then NS.InitWorldMapPins() end
    end,
    OpenEnemyOnMap = function(nameOrKey, setWaypoint, preferKillMeta)
        InitDB()
        if NS.OpenEnemyOnMap then
            if MyDeathNoteForeverDB.targets[nameOrKey] then
                return NS.OpenEnemyOnMap(nameOrKey, setWaypoint, preferKillMeta)
            end
            local k, _, fn = NormalizeName(nameOrKey)
            local _, foundKey = FindEntry(k, fn)
            if foundKey then
                return NS.OpenEnemyOnMap(foundKey, setWaypoint, preferKillMeta)
            end
            return NS.OpenEnemyOnMap(k or nameOrKey, setWaypoint, preferKillMeta)
        end
        return false
    end,
    ManualInspect = function(nameOrKey)
        InitDB()
        if MyDeathNoteForeverDB.targets[nameOrKey] then
            return ManualInspectKey(nameOrKey)
        end
        local k, _, fn = NormalizeName(nameOrKey)
        local _, foundKey = FindEntry(k, fn)
        if foundKey then
            return ManualInspectKey(foundKey)
        end
        return false
    end,
    TryAutoInspectNearby = TryAutoInspectNearby,
    CanInspectUnitSafe = CanInspectUnitSafe,
    RequestUnitInspect = RequestUnitInspect,
    CaptureMapCoords = NS.CaptureMapCoords,
    RecordEnemyLocation = RecordEnemyLocation,
    GetCachedInspectSnapshot = function(guid) return State.cachedInspectSnapshots[guid] end,
    GetDB = function()
        return InitDB()
    end,
    NormalizeName = NormalizeName,
    LowerUTF8 = LowerUTF8,
    CalcUnitGearScore = CalcUnitGearScore,
    CalcGearScoreFromSnapshot = CalcGearScoreFromSnapshot,
    RecordKiller = function(...)
        if NS.RecordKillerFromCombatLog then return NS.RecordKillerFromCombatLog(...) end
    end,
    RecordOurKill = function(...)
        if NS.RecordOurKill then return NS.RecordOurKill(...) end
    end,
    ResolveKillerFromState = function()
        if NS.ResolveKillerFromState then return NS.ResolveKillerFromState() end
    end,
    ObserveUnit = function(...)
        if NS.ObserveUnit then return NS.ObserveUnit(...) end
    end,
    ProcessWhoResult = ProcessWhoResult,
    ToggleRadar = function()
        if NS.ToggleRadarUI then return NS.ToggleRadarUI() end
    end,
    RefreshRadar = function()
        if NS.RefreshRadarUI then return NS.RefreshRadarUI() end
    end,
    ToggleGuildTrack = ToggleGuildTrack,
    IsGuildTracked = IsGuildTracked,
    OpenGuilds = function()
        if NS.OpenGuildsModal then NS.OpenGuildsModal() end
    end,
    ResetPositions = function()
        InitDB()
        local s = MyDeathNoteForeverDB.settings
        s.point = { "CENTER", "UIParent", "CENTER", 0, 20 }
        s.killersPoint = { "CENTER", "UIParent", "CENTER", 110, 10 }
        s.radarPoint = { "CENTER", "UIParent", "CENTER", -320, 120 }
        s.alertPoint = { "TOP", "UIParent", "TOP", 0, -98 }
        s.soloArrowPoint = { "TOP", "UIParent", "TOP", 0, -120 }
        s.mainSize = { 880, 560 }
        s.killersSize = { 620, 560 }
        s.radarWidth = 340
        if NS.mainFrame then
            NS.mainFrame:ClearAllPoints()
            NS.mainFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 20)
            NS.mainFrame:SetSize(880, 560)
            if NS.LayoutMainFrame then NS.LayoutMainFrame() end
        end
        if NS.killersFrame then
            NS.killersFrame:ClearAllPoints()
            NS.killersFrame:SetPoint("CENTER", UIParent, "CENTER", 110, 10)
            NS.killersFrame:SetSize(620, 560)
            if NS.RenderKillerRows then NS.RenderKillerRows() end
        end
        if _G.MyDeathNoteForeverRadarFrame then
            _G.MyDeathNoteForeverRadarFrame:ClearAllPoints()
            _G.MyDeathNoteForeverRadarFrame:SetPoint("CENTER", UIParent, "CENTER", -320, 120)
            _G.MyDeathNoteForeverRadarFrame:SetWidth(340)
            if NS.RefreshRadarUI then NS.RefreshRadarUI() end
        end
        if NS.alertFrame then
            NS.alertFrame:ClearAllPoints()
            NS.alertFrame:SetPoint("TOP", UIParent, "TOP", 0, -98)
            if NS.alertFrame._soloArrow then
                NS.alertFrame._soloArrow:ClearAllPoints()
                NS.alertFrame._soloArrow:SetPoint("TOP", UIParent, "TOP", 0, -120)
            end
        end
    end,
    ShowTestAlert = function(forceKindOrFaction)
        if NS.ShowTestAlert then NS.ShowTestAlert(forceKindOrFaction) end
    end,
    AnnounceEnemyToChat = AnnounceEnemyToChat,
    ExportTargets = ExportTargetsString,
    ImportTargets = ImportTargetsString,
    ComputeThreatRating = ComputeThreatRating,
    BoostDetectionRange = BoostDetectionRange,
}

PublicAPI.ToggleUI = function() if NS.OpenUI then return NS.OpenUI() end end
-- историческое имя, используется центром управления MDU
PublicAPI.ToggleMain = function(tab) if NS.OpenUI then return NS.OpenUI(tab) end end
PublicAPI.ApplyThemePreset = function(id)
    if NS.ApplySuiteThemeAndRefresh then return NS.ApplySuiteThemeAndRefresh(id) end
    if NS.Theme and NS.Theme.ApplySuiteTheme then return NS.Theme.ApplySuiteTheme(id) end
end
PublicAPI.GetSuiteThemes = function() return NS.SuiteThemes and NS.SuiteThemes.List and NS.SuiteThemes.List() or {} end
PublicAPI.RefreshUI = function()
    if NS.RefreshUI then pcall(NS.RefreshUI) end
    if NS.RefreshRadarUI then pcall(NS.RefreshRadarUI) end
    if NS.RefreshKillersUI then pcall(NS.RefreshKillersUI) end
end
PublicAPI.GetMainFrame = function() return NS.mainFrame end
PublicAPI.IsMainShown = function() return (NS.mainFrame and NS.mainFrame.IsShown and NS.mainFrame:IsShown()) and true or false end
PublicAPI.OpenMain = function(tab) if NS.OpenUI then return NS.OpenUI(tab) end end
PublicAPI.CloseMain = function() if NS.mainFrame and NS.mainFrame.Hide then NS.mainFrame:Hide() end end
PublicAPI.GetRadarFrame = function() return _G.MyDeathNoteForeverRadarFrame end
PublicAPI.GetKillersFrame = function() return NS.killersFrame end

_G.MyDeathNoteForeverAPI = PublicAPI
_G.EyeOfGodAPI = PublicAPI

-- ============================================================================
-- Slash Commands (/mdn, /mdnf, /deathnote, /mydeathnote, /eog, /eyeofgod)
-- ============================================================================

SLASH_MYDEATHNOTEFOREVER1 = "/mdn"
SLASH_MYDEATHNOTEFOREVER2 = "/mdnf"
SLASH_MYDEATHNOTEFOREVER3 = "/deathnote"
SLASH_MYDEATHNOTEFOREVER4 = "/mydeathnote"
SLASH_MYDEATHNOTEFOREVER5 = "/eog"
SLASH_MYDEATHNOTEFOREVER6 = "/eyeofgod"
SlashCmdList["MYDEATHNOTEFOREVER"] = function(msg)
    InitDB()
    local cmd, arg = (msg or ""):match("^%s*(%S*)%s*(.-)%s*$")
    cmd = string.lower(cmd or "")
    arg = Trim(arg or "")

    if cmd == "" or cmd == "list" or cmd == "ui" then
        if NS.OpenUI then NS.OpenUI("list") end
    elseif cmd == "settings" or cmd == "config" or cmd == "options" then
        if NS.OpenUI then NS.OpenUI("settings") end
    elseif cmd == "add" then
        if arg == "" and UnitExists and SafeBool(UnitExists("target")) == true and UnitIsPlayer and SafeBool(UnitIsPlayer("target")) == true then
            local _, display = GetUnitFullName("target")
            arg = display or ""
        end
        if arg ~= "" then
            local e, isNew = UpsertTarget(arg, { source = "manual" })
            if e then
                PrintMsg((isNew and "Добавлен в список: " or "Обновлён в списке: ") .. e.name)
                if NS.RefreshAllPlateMarkers then NS.RefreshAllPlateMarkers() end
                NotifyDataChanged("pins")
                NotifyDataChanged("list")
            end
        else
            PrintMsg("Укажите ник или выберите игрока в цель: /mdn add Имя Фамилия")
        end
    elseif (cmd == "del" or cmd == "remove") and arg ~= "" then
        if PublicAPI.Remove(arg) then
            PrintMsg("Удалён: " .. arg)
        else
            PrintMsg("Цель не найдена: " .. arg)
        end
    elseif cmd == "scan" or cmd == "who" then
        if arg ~= "" then
            local k, _, fn = NormalizeName(arg)
            local _, foundKey = FindEntry(k, fn)
            if foundKey then
                QueryWhoForKey(foundKey, true)
            else
                PrintMsg("Игрок не найден в списке: " .. arg)
            end
        else
            QueryNextWho(true)
        end
    elseif cmd == "inspect" or cmd == "insp" or cmd == "gs" then
        if arg ~= "" then
            PublicAPI.ManualInspect(arg)
        elseif UnitExists and SafeBool(UnitExists("target")) == true then
            local tKey, _, tFirst = GetUnitFullName("target")
            local e = tKey and select(1, FindEntry(tKey, tFirst))
            if e then
                ManualInspectKey(e.key)
            else
                TryAutoInspectNearby()
            end
        else
            TryAutoInspectNearby()
        end
    elseif cmd == "map" and arg ~= "" then
        PublicAPI.OpenEnemyOnMap(arg, false)
    elseif cmd == "killers" or cmd == "20" or cmd == "history" then
        if NS.OpenKillersUI then NS.OpenKillersUI(arg ~= "" and arg or nil) end
    elseif cmd == "radar" then
        if NS.ToggleRadarUI then NS.ToggleRadarUI() end
    elseif cmd == "guild" and arg ~= "" then
        local on, clean = ToggleGuildTrack(arg)
        PrintMsg((on and "Гильдия добавлена: <" or "Гильдия удалена: <") .. clean .. ">")
        if NS.UpdateGuildsBadge then NS.UpdateGuildsBadge() end
        NotifyDataChanged("list")
    elseif cmd == "guilddel" and arg ~= "" then
        local gKey = LowerUTF8(Trim(arg))
        if MyDeathNoteForeverDB.guilds and MyDeathNoteForeverDB.guilds[gKey] then
            MyDeathNoteForeverDB.guilds[gKey] = nil
            PrintMsg("Гильдия удалена: <" .. arg .. ">")
            if NS.UpdateGuildsBadge then NS.UpdateGuildsBadge() end
            NotifyDataChanged("list")
        end
    elseif (cmd == "share" or cmd == "general" or cmd == "1") and arg ~= "" then
        local k, _, fn = NormalizeName(arg)
        local e = k and select(1, FindEntry(k, fn))
        if e then
            AnnounceEnemyToChat(e, (cmd == "general" or cmd == "1") and "GENERAL" or nil)
        else
            PrintMsg("Цель не найдена: " .. arg)
        end
    elseif cmd == "test" or cmd == "testalert" then
        local fArg = LowerUTF8(arg)
        local kindOrFac = nil
        if fArg == "stealth" or fArg == "инвиз" then
            kindOrFac = "stealth"
        elseif fArg == "burst" or fArg == "бурст" then
            kindOrFac = "burst"
        elseif fArg == "cast" or fArg == "каст" then
            kindOrFac = "cast"
        end
        PublicAPI.ShowTestAlert(kindOrFac)
    elseif cmd == "export" then
        if NS.OpenImportExportModal then NS.OpenImportExportModal("export") end
    elseif cmd == "import" then
        if NS.OpenImportExportModal then NS.OpenImportExportModal("import") end
    elseif cmd == "reset" or cmd == "resetpos" then
        PublicAPI.ResetPositions()
        PrintMsg("Позиции и размеры всех окон сброшены.")
    elseif cmd == "clearpins" or cmd == "clearmap" then
        if NS.ClearMapMarkers then NS.ClearMapMarkers(false) end
    elseif cmd == "clear" then
        if arg == "confirm" then
            PublicAPI.ClearAll()
            PrintMsg("Список врагов очищен.")
        elseif NS.OpenClearConfirmModal then
            NS.OpenClearConfirmModal()
        end
    else
        PrintMsg("/mdn | /mdn20 | /mdn radar | /mdn clearpins | /mdn test | /mdn guild <гильдия> | /mdn share <ник> | /mdn 1 <ник> | /mdn reset | /mdn settings | /mdn add/del/scan/inspect/map (также /eog)")
    end
end

SLASH_MYDEATHNOTEFOREVERKILLERS1 = "/mdn20"
SLASH_MYDEATHNOTEFOREVERKILLERS2 = "/eog20"
SlashCmdList["MYDEATHNOTEFOREVERKILLERS"] = function(msg)
    InitDB()
    local arg = Trim(msg or "")
    if NS.OpenKillersUI then NS.OpenKillersUI(arg ~= "" and arg or nil) end
end
