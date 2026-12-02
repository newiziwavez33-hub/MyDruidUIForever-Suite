local addonName, MDMAP = ...

MDMAP.version = "1.0.0"

MDMAP.DEFAULTS = {
    enabled = true,
    locked = true,
    themePreset = "feral_cat",
    size = 196,
    scale = 1.0,
    showCoords = true,
    showClock = true,
    showZone = true,
    hideStockClutter = true,
    point = { "TOPRIGHT", "UIParent", "TOPRIGHT", -16, -24 },
    settingsPoint = nil,
}

function MDMAP.PrintMsg(msg)
    if DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.AddMessage then
        DEFAULT_CHAT_FRAME:AddMessage("|cffdca77f[MyDruidMapForever]|r " .. tostring(msg or ""))
    end
end

function MDMAP.InitDB()
    if type(_G.MyDruidMapForeverDB) ~= "table" then
        _G.MyDruidMapForeverDB = {}
    end
    local db = _G.MyDruidMapForeverDB
    for k, v in pairs(MDMAP.DEFAULTS) do
        if db[k] == nil then
            if type(v) == "table" then
                local copy = {}
                for tk, tv in pairs(v) do copy[tk] = tv end
                db[k] = copy
            else
                db[k] = v
            end
        end
    end
    if type(db.point) ~= "table" or type(db.point[1]) ~= "string" then
        db.point = { "TOPRIGHT", "UIParent", "TOPRIGHT", -16, -24 }
    end
    MDMAP.db = db
    return db
end

function MDMAP.ApplyThemePreset(presetId)
    local db = MDMAP.InitDB()
    if MDMAP.Theme and MDMAP.Theme.PRESETS and MDMAP.Theme.PRESETS[presetId] then
        db.themePreset = presetId
    end
    if MDMAP.RefreshMap then MDMAP.RefreshMap() end
    if MDMAP.RefreshSettings then MDMAP.RefreshSettings() end
end

function MDMAP.SetLocked(locked)
    local db = MDMAP.InitDB()
    db.locked = (locked == true)
    if MDMAP.RefreshMap then MDMAP.RefreshMap() end
    if MDMAP.RefreshSettings then MDMAP.RefreshSettings() end
end

function MDMAP.ResetPosition()
    if InCombatLockdown and InCombatLockdown() then
        MDMAP.PrintMsg("Нельзя сбрасывать позицию карты в бою.")
        return false
    end
    local db = MDMAP.InitDB()
    db.point = { "TOPRIGHT", "UIParent", "TOPRIGHT", -16, -24 }
    db.size = 196
    db.scale = 1.0
    db.settingsPoint = nil
    if MDMAP.RefreshMap then MDMAP.RefreshMap() end
    MDMAP.PrintMsg("Позиция миникарты сброшена.")
    return true
end

local evFrame = CreateFrame("Frame", "MyDruidMapForeverEventFrame")
MDMAP.eventFrame = evFrame
evFrame:RegisterEvent("ADDON_LOADED")
evFrame:RegisterEvent("PLAYER_LOGIN")
evFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
evFrame:RegisterEvent("ZONE_CHANGED")
evFrame:RegisterEvent("ZONE_CHANGED_INDOORS")
evFrame:RegisterEvent("ZONE_CHANGED_NEW_AREA")

evFrame:SetScript("OnEvent", function(_, event, arg1)
    if event == "ADDON_LOADED" and arg1 == addonName then
        MDMAP.InitDB()
    elseif event == "PLAYER_LOGIN" then
        MDMAP.InitDB()
        if MDMAP.InitMinimapSkin then MDMAP.InitMinimapSkin() end
        if C_Timer and C_Timer.After then
            C_Timer.After(1.0, function()
                if MDMAP.RefreshMap then MDMAP.RefreshMap() end
            end)
        end
        MDMAP.PrintMsg("Квадратная карта загружена. Настройки: /mdm")
    else
        if MDMAP.RefreshMap then MDMAP.RefreshMap() end
    end
end)

SLASH_MYDRUIDMAPFOREVER1 = "/mdm"
SLASH_MYDRUIDMAPFOREVER2 = "/druidmap"
SlashCmdList["MYDRUIDMAPFOREVER"] = function(msg)
    local cmd = (msg or ""):match("^%s*(%S*)%s*$") or ""
    cmd = string.lower(cmd)
    if cmd == "lock" then
        local db = MDMAP.InitDB()
        MDMAP.SetLocked(not (db.locked == true))
        MDMAP.PrintMsg(db.locked and "Миникарта закреплена." or "Миникарта разблокирована для перетаскивания.")
    elseif cmd == "reset" then
        MDMAP.ResetPosition()
    else
        if MDMAP.ToggleSettings then MDMAP.ToggleSettings() end
    end
end

_G.MyDruidMapForeverAPI = {
    ToggleSettings   = function() return MDMAP.ToggleSettings and MDMAP.ToggleSettings() end,
    SetLocked        = function(l) return MDMAP.SetLocked(l) end,
    ResetPosition    = function() return MDMAP.ResetPosition() end,
    ApplyThemePreset = function(id) return MDMAP.ApplyThemePreset(id) end,
}
