local _, MBF = ...

local Utils = MBF.Utils
local Profiles = {}
MBF.Profiles = Profiles

local PROFILE_KEYS = { "general", "panels", "appearance", "timers", "filters", "extraBars" }

function Profiles:GetNames()
    local names = {}
    if MBF.db and MBF.db.profiles then
        for name in pairs(MBF.db.profiles) do
            table.insert(names, name)
        end
        table.sort(names)
    end
    return names
end

function Profiles:Save(name)
    if not MBF.db or not name or name == "" then
        return false
    end
    local snapshot = {}
    for _, key in ipairs(PROFILE_KEYS) do
        snapshot[key] = Utils.DeepCopy(MBF.db[key])
    end
    MBF.db.profiles[name] = snapshot
    MBF.db.activeProfile = name
    Utils.Print(string.format(MBF.L.PROFILE_SAVED, name))
    return true
end

function Profiles:Load(name)
    if not MBF.db or not MBF.db.profiles or not MBF.db.profiles[name] then
        return false
    end
    local snapshot = MBF.db.profiles[name]
    for _, key in ipairs(PROFILE_KEYS) do
        if snapshot[key] then
            MBF.db[key] = Utils.MergeDefaults(Utils.DeepCopy(snapshot[key]), MBF.DEFAULTS[key])
        end
    end
    MBF.db.activeProfile = name
    if MBF.UpdateBlizzardBuffFrames then MBF:UpdateBlizzardBuffFrames() end
    MBF:Fire("REFRESH_ALL")
    Utils.Print(string.format(MBF.L.PROFILE_LOADED, name))
    return true
end

function Profiles:Delete(name)
    if not MBF.db or not MBF.db.profiles or not MBF.db.profiles[name] then
        return false
    end
    MBF.db.profiles[name] = nil
    if MBF.db.activeProfile == name then
        MBF.db.activeProfile = "Default"
    end
    Utils.Print(string.format(MBF.L.PROFILE_DELETED, name))
    return true
end

function Profiles:ResetDefaults()
    if not MBF.db then
        return
    end
    for _, key in ipairs(PROFILE_KEYS) do
        MBF.db[key] = Utils.DeepCopy(MBF.DEFAULTS[key])
    end
    MBF.db.activeProfile = "Default"
    if MBF.UpdateBlizzardBuffFrames then MBF:UpdateBlizzardBuffFrames() end
    MBF:Fire("REFRESH_ALL")
    Utils.Print(MBF.L.RESET_DEFAULTS_MSG)
end

function Profiles:ResetPositions()
    if not MBF.db or not MBF.DEFAULTS.panels then
        return
    end
    for panelKey, def in pairs(MBF.DEFAULTS.panels) do
        local p = MBF.db.panels[panelKey]
        if p then
            p.point = def.point
            p.relativePoint = def.relativePoint
            p.x = def.x
            p.y = def.y
            -- Сброс должен возвращать и геометрию, иначе панель остаётся
            -- уменьшенной/прозрачной/закреплённой после «Сбросить позиции».
            p.scale = def.scale or 1.0
            p.alpha = def.alpha or 1.0
            p.locked = def.locked
        end
    end
    MBF.db.settingsPoint = nil
    MBF.db.settingsSize = nil
    if MBF.ExtraBars and MBF.ExtraBars.ResetPositions then
        MBF.ExtraBars:ResetPositions()
    end
    MBF:Fire("REFRESH_ALL")
    Utils.Print(MBF.L.RESET_POS_MSG)
end
