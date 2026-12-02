local _, MBF = ...

local Utils = MBF.Utils
local AuraScanner = {}
MBF.AuraScanner = AuraScanner

local pairs = pairs
local ipairs = ipairs
local pcall = pcall
local type = type
local table_insert = table.insert
local UnitExists = UnitExists
local wipeTable = wipe or function(t)
    for k in pairs(t) do
        t[k] = nil
    end
end

-- Per-unit aura cache: cache[unit][auraInstanceID] = normalizedAura
local cache = {
    player = {},
    target = {},
}

local unitRestricted = {
    player = false,
    target = false,
}

-- Reusable output arrays to avoid table allocations on every aura update
local outputCache = {
    player = { HELPFUL = {}, HARMFUL = {} },
    target = { HELPFUL = {}, HARMFUL = {} },
}

local function IsGloballyRestricted()
    if canaccesssecrets then
        local okA, canAcc = pcall(canaccesssecrets)
        if okA and canAcc == false then
            return true
        end
    end
    if C_Secrets and C_Secrets.ShouldAurasBeSecret then
        local ok, sec = pcall(C_Secrets.ShouldAurasBeSecret)
        if ok and sec == true then
            return true
        end
    end
    return false
end

local function IsTableAccessible(tbl)
    if type(tbl) ~= "table" then
        return false
    end
    if Utils.IsSecret(tbl) or Utils.IsSecretTable(tbl) then
        return false
    end
    if canaccesstable and not canaccesstable(tbl) then
        return false
    end
    return true
end

function AuraScanner:IsRestricted(unit)
    if IsGloballyRestricted() then
        return true
    end
    if unit and C_Secrets and C_Secrets.ShouldUnitAurasBeSecret then
        local okU, secU = pcall(C_Secrets.ShouldUnitAurasBeSecret, unit)
        if okU and secU == true then
            return true
        end
    end
    if unit and unitRestricted[unit] == true then
        return true
    end
    return false
end

-- Прямое чтение полей вместо pcall+замыкания: эта функция вызывается на
-- КАЖДУЮ ауру юнита, то есть десятки раз на событие UNIT_AURA. В обычном
-- клиенте поля таблицы читаются безопасно; исключение возможно только для
-- «secret»-аур, поэтому входящая таблица проверяется снаружи
-- (IsTableAccessible в NormalizeAura) и покрывается общим pcall вызывающего.
local function SafeExtractAuraFields(auraData)
    if type(auraData) ~= "table" then
        return false
    end
    return true, auraData.auraInstanceID, auraData.name, auraData.icon, auraData.applications,
           auraData.duration, auraData.expirationTime, auraData.dispelName, auraData.spellId,
           auraData.sourceUnit, auraData.isHelpful, auraData.isHarmful, auraData.isFromPlayerOrPlayerPet
end

local function DetermineIsFromPlayer(unit, auraInstanceID, filter, isFromPl)
    if MBF.apiCaps.hasIsAuraFilteredOut and auraInstanceID and not Utils.IsSecret(auraInstanceID) then
        local playerFilter = filter .. "|PLAYER"
        local okF, filteredOut = pcall(C_UnitAuras.IsAuraFilteredOutByInstanceID, unit, auraInstanceID, playerFilter)
        if okF and not Utils.IsSecret(filteredOut) then
            return not filteredOut
        end
    end

    if isFromPl ~= nil and not Utils.IsSecret(isFromPl) then
        return isFromPl == true
    end

    return nil
end

local function DetermineFilterFromAuraData(unit, id, isHelpful, isHarmful)
    if isHelpful ~= nil and not Utils.IsSecret(isHelpful) and isHelpful then
        return "HELPFUL"
    end
    if isHarmful ~= nil and not Utils.IsSecret(isHarmful) and isHarmful then
        return "HARMFUL"
    end
    if MBF.apiCaps.hasIsAuraFilteredOut and id and not Utils.IsSecret(id) then
        local okD, notHarmful = pcall(C_UnitAuras.IsAuraFilteredOutByInstanceID, unit, id, "HARMFUL")
        if okD and not Utils.IsSecret(notHarmful) and notHarmful == false then
            return "HARMFUL"
        end
        local okH, notHelpful = pcall(C_UnitAuras.IsAuraFilteredOutByInstanceID, unit, id, "HELPFUL")
        if okH and not Utils.IsSecret(notHelpful) then
            return notHelpful and "HARMFUL" or "HELPFUL"
        end
    end
    return nil
end

-- Разбор одной ауры. Поля читаются напрямую (SafeExtractAuraFields), но сам
-- разбор обёрнут в pcall: одно защищённое чтение таблицы дешевле, чем
-- замыкание+pcall на каждое из 12 полей, а ошибка доступа к «secret»-полю
-- по-прежнему не вырвется наружу.
local function NormalizeAura(unit, filter, auraData)
    if not IsTableAccessible(auraData) then
        return nil, true
    end

    -- pcall возвращает первым значением флаг «поля прочитаны» от самой функции
    local readOk, okF, id, nm, ic, apps, dur, expT, dName, sid, srcU, isHelpful, isHarmful, isFromPl =
        pcall(SafeExtractAuraFields, auraData)
    if not readOk or not okF then
        return nil, true
    end

    if id == nil or Utils.IsSecret(id) then
        return nil, true
    end

    local resolvedFilter = filter or DetermineFilterFromAuraData(unit, id, isHelpful, isHarmful)
    if not resolvedFilter then
        -- Unreadable filter classification on Forever/Midnight secret auras -> hand off to native engine container
        return nil, true
    end

    local durationObj = nil
    if MBF.apiCaps.hasGetAuraDuration and C_UnitAuras and C_UnitAuras.GetAuraDuration then
        local okD, dObj = pcall(C_UnitAuras.GetAuraDuration, unit, id)
        if okD and dObj ~= nil then
            durationObj = dObj
        end
    end

    return {
        auraInstanceID = id,
        unit = unit,
        filter = resolvedFilter,
        isHelpful = (resolvedFilter == "HELPFUL"),
        isHarmful = (resolvedFilter == "HARMFUL"),
        name = nm,
        icon = ic,
        applications = apps,
        duration = dur,
        expirationTime = expT,
        durationObject = durationObj,
        dispelName = dName,
        spellId = sid,
        sourceUnit = srcU,
        isFromPlayer = DetermineIsFromPlayer(unit, id, resolvedFilter, isFromPl),
    }, false
end

local function ScanUnitByFilter(unit, filter, unitCache)
    local hitRestricted = false

    if C_UnitAuras and C_UnitAuras.GetUnitAuras then
        local okU, arr = pcall(C_UnitAuras.GetUnitAuras, unit, filter)
        if not okU then
            hitRestricted = true
        elseif arr ~= nil then
            if not IsTableAccessible(arr) then
                hitRestricted = true
            else
                local addedAny = false
                for i = 1, #arr do
                    local entry, entrySec = NormalizeAura(unit, filter, arr[i])
                    if entrySec then
                        hitRestricted = true
                    elseif entry then
                        unitCache[entry.auraInstanceID] = entry
                        addedAny = true
                    end
                end
                if addedAny or hitRestricted then
                    return hitRestricted
                end
            end
        end
    end

    local addedAny = false
    if MBF.apiCaps.hasGetAuraDataByIndex and C_UnitAuras and C_UnitAuras.GetAuraDataByIndex then
        local index = 1
        while index <= 80 do
            local okIdx, auraData = pcall(C_UnitAuras.GetAuraDataByIndex, unit, index, filter)
            if not okIdx then
                hitRestricted = true
                break
            end
            if not auraData then
                break
            end
            local entry, entrySec = NormalizeAura(unit, filter, auraData)
            if entrySec then
                hitRestricted = true
            elseif entry then
                unitCache[entry.auraInstanceID] = entry
                addedAny = true
            end
            index = index + 1
        end
    end

    if not addedAny and not hitRestricted and C_UnitAuras and C_UnitAuras.GetAuraSlots and C_UnitAuras.GetAuraDataBySlot then
        local okS, slots = pcall(function()
            local res = { C_UnitAuras.GetAuraSlots(unit, filter) }
            return res
        end)
        if not okS then
            hitRestricted = true
        elseif type(slots) == "table" then
            for i = 2, #slots do
                local slot = slots[i]
                if slot ~= nil and not Utils.IsSecret(slot) then
                    local okAD, auraData = pcall(C_UnitAuras.GetAuraDataBySlot, unit, slot)
                    if not okAD then
                        hitRestricted = true
                        break
                    elseif auraData then
                        local entry, entrySec = NormalizeAura(unit, filter, auraData)
                        if entrySec then
                            hitRestricted = true
                        elseif entry then
                            unitCache[entry.auraInstanceID] = entry
                        end
                    end
                end
            end
        end
    end

    return hitRestricted
end

function AuraScanner:ClearUnit(unit)
    if cache[unit] then
        wipeTable(cache[unit])
    end
end

function AuraScanner:ScanUnit(unit)
    if unit ~= "player" and unit ~= "target" then
        return
    end

    local okEx, exists = pcall(UnitExists, unit)
    if not okEx or Utils.IsSecret(exists) or not exists then
        unitRestricted[unit] = false
        self:ClearUnit(unit)
        MBF:Fire("AURAS_UPDATED", unit)
        return
    end

    local unitSec = IsGloballyRestricted()
    if not unitSec and C_Secrets and C_Secrets.ShouldUnitAurasBeSecret then
        local okU, secU = pcall(C_Secrets.ShouldUnitAurasBeSecret, unit)
        if okU and secU == true then
            unitSec = true
        end
    end
    if unitSec then
        unitRestricted[unit] = true
        self:ClearUnit(unit)
        MBF:Fire("AURAS_UPDATED", unit)
        return
    end

    local unitCache = cache[unit]
    wipeTable(unitCache)
    local secH = ScanUnitByFilter(unit, "HELPFUL", unitCache)
    local secD = ScanUnitByFilter(unit, "HARMFUL", unitCache)
    unitRestricted[unit] = (secH or secD) and true or false

    MBF:Fire("AURAS_UPDATED", unit)
end

function AuraScanner:HandleUnitAura(unit, updateInfo)
    if unit ~= "player" and unit ~= "target" then
        return
    end

    local okEx, exists = pcall(UnitExists, unit)
    if not okEx or Utils.IsSecret(exists) or not exists then
        unitRestricted[unit] = false
        self:ClearUnit(unit)
        MBF:Fire("AURAS_UPDATED", unit)
        return
    end

    if IsGloballyRestricted() or not IsTableAccessible(updateInfo) then
        if IsGloballyRestricted() or (updateInfo ~= nil and not IsTableAccessible(updateInfo)) then
            unitRestricted[unit] = true
            self:ClearUnit(unit)
            MBF:Fire("AURAS_UPDATED", unit)
            return
        end
        self:ScanUnit(unit)
        return
    end

    local okFull, isFull = pcall(function() return updateInfo.isFullUpdate end)
    if not okFull or Utils.IsSecret(isFull) or isFull then
        self:ScanUnit(unit)
        return
    end

    local unitCache = cache[unit]
    local changed = false

    local okRem, removed = pcall(function() return updateInfo.removedAuraInstanceIDs end)
    if not okRem then
        self:ScanUnit(unit)
        return
    end
    if removed ~= nil then
        if not IsTableAccessible(removed) then
            self:ScanUnit(unit)
            return
        end
        for _, id in ipairs(removed) do
            if not Utils.IsSecret(id) and unitCache[id] then
                unitCache[id] = nil
                changed = true
            end
        end
    end

    local okAdd, added = pcall(function() return updateInfo.addedAuras end)
    if not okAdd then
        self:ScanUnit(unit)
        return
    end
    if added ~= nil then
        if not IsTableAccessible(added) then
            self:ScanUnit(unit)
            return
        end
        for _, auraData in ipairs(added) do
            local entry, entrySec = NormalizeAura(unit, nil, auraData)
            if entrySec then
                unitRestricted[unit] = true
                self:ClearUnit(unit)
                MBF:Fire("AURAS_UPDATED", unit)
                return
            elseif entry then
                unitCache[entry.auraInstanceID] = entry
                changed = true
            end
        end
    end

    local okUpd, updated = pcall(function() return updateInfo.updatedAuraInstanceIDs end)
    if not okUpd then
        self:ScanUnit(unit)
        return
    end
    if updated ~= nil then
        if not IsTableAccessible(updated) then
            self:ScanUnit(unit)
            return
        end
        if MBF.apiCaps.hasGetAuraDataByInstanceID and C_UnitAuras and C_UnitAuras.GetAuraDataByAuraInstanceID then
            for _, id in ipairs(updated) do
                if not Utils.IsSecret(id) then
                    local okUp, auraData = pcall(C_UnitAuras.GetAuraDataByAuraInstanceID, unit, id)
                    if not okUp then
                        unitRestricted[unit] = true
                        self:ClearUnit(unit)
                        MBF:Fire("AURAS_UPDATED", unit)
                        return
                    elseif auraData then
                        local prev = unitCache[id]
                        local entry, entrySec = NormalizeAura(unit, prev and prev.filter or nil, auraData)
                        if entrySec then
                            unitRestricted[unit] = true
                            self:ClearUnit(unit)
                            MBF:Fire("AURAS_UPDATED", unit)
                            return
                        elseif entry then
                            unitCache[id] = entry
                            changed = true
                        end
                    elseif unitCache[id] then
                        unitCache[id] = nil
                        changed = true
                    end
                end
            end
        else
            self:ScanUnit(unit)
            return
        end
    end

    unitRestricted[unit] = false
    if changed then
        MBF:Fire("AURAS_UPDATED", unit)
    end
end

--- Returns a reusable flat array of cached auras for (unit, filter), where filter is "HELPFUL" or "HARMFUL".
function AuraScanner:GetAuras(unit, filter)
    local outUnit = outputCache[unit]
    local result = outUnit and outUnit[filter]
    if not result then
        return {}
    end
    wipeTable(result)
    local unitCache = cache[unit]
    if not unitCache then
        return result
    end
    for _, entry in pairs(unitCache) do
        if entry.filter == filter then
            table_insert(result, entry)
        end
    end
    return result
end
