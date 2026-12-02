local _, MBF = ...

local Utils = MBF.Utils
local Filters = {}
MBF.Filters = Filters

local ipairs = ipairs
local table_insert = table.insert
local string_lower = string.lower
local string_find = string.find
local wipeTable = wipe or function(t)
    for k in pairs(t) do
        t[k] = nil
    end
end

local filteredBuffer = {}

--- Applies source filtering, whitelist, blacklist, and optional name search to an aura list.
function Filters:Apply(auras, panelCfg)
    local db = MBF.db
    if not db or not auras then
        return auras or {}
    end

    local fcfg = db.filters
    local filterMode = (panelCfg and panelCfg.filterMode) or "ALL"
    local useWhitelist = fcfg.useWhitelist
    local whitelist = fcfg.whitelist or {}
    local blacklist = fcfg.blacklist or {}
    local search = fcfg.searchQuery and fcfg.searchQuery ~= "" and string_lower(fcfg.searchQuery) or ""

    -- Fast path: no filtering active at all
    if filterMode == "ALL" and not useWhitelist and search == "" and not next(blacklist) then
        return auras
    end

    wipeTable(filteredBuffer)
    for _, entry in ipairs(auras) do
        local keep = true

        -- 1. Source filter (ALL / PLAYER / OTHERS)
        if filterMode == "PLAYER" then
            if entry.isFromPlayer == false then
                keep = false
            end
        elseif filterMode == "OTHERS" then
            if entry.isFromPlayer == true then
                keep = false
            end
        end

        -- 2. Name-based filters (only when name is not a Secret Value)
        if keep and entry.name ~= nil and not Utils.IsSecret(entry.name) then
            local auraName = entry.name

            if blacklist[auraName] then
                keep = false
            end

            if keep and useWhitelist and not whitelist[auraName] then
                keep = false
            end

            if keep and search ~= "" then
                if not string_find(string_lower(auraName), search, 1, true) then
                    keep = false
                end
            end
        end

        if keep then
            table_insert(filteredBuffer, entry)
        end
    end

    return filteredBuffer
end

function Filters:AddToList(listKey, auraName)
    if not MBF.db or not auraName or auraName == "" then
        return false
    end
    local list = MBF.db.filters[listKey]
    if not list then
        return false
    end
    list[auraName] = true
    MBF:Fire("REFRESH_ALL")
    return true
end

function Filters:RemoveFromList(listKey, auraName)
    if not MBF.db or not auraName then
        return false
    end
    local list = MBF.db.filters[listKey]
    if not list then
        return false
    end
    list[auraName] = nil
    MBF:Fire("REFRESH_ALL")
    return true
end
