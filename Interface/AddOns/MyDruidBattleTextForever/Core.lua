local addonName, MDBT = ...

MDBT.version = "1.0.0"

MDBT.DEFAULTS = {
    enabled = true,
    locked = true,
    themePreset = "feral_cat",
    fontSize = 18,
    critScale = 1.35,
    scrollSpeed = 1.0,
    duration = 1.65,
    alpha = 0.96,
    showIcons = true,
    showSpellName = false,
    showHealing = true,
    showMisses = true,
    showDots = true,
    suppressBlizzardFCT = true,
    inPoint = { "CENTER", "UIParent", "CENTER", -250, 20 },
    outPoint = { "CENTER", "UIParent", "CENTER", 250, 20 },
    settingsPoint = nil,
    minimap = { hide = false, angle = 225 },
}

function MDBT.PrintMsg(msg)
    if DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.AddMessage then
        DEFAULT_CHAT_FRAME:AddMessage("|cffdca77f[MyDruidBattleTextForever]|r " .. tostring(msg or ""))
    end
end

function MDBT.InitDB()
    -- Миграции один раз: InitDB зовётся из Refresh/OnUpdate десятки раз.
    local cached = MDBT.db
    if cached and _G.MyDruidBattleTextForeverDB == cached then return cached end
    if type(_G.MyDruidBattleTextForeverDB) ~= "table" then
        _G.MyDruidBattleTextForeverDB = {}
    end
    local db = _G.MyDruidBattleTextForeverDB
    for k, v in pairs(MDBT.DEFAULTS) do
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
    if type(db.inPoint) ~= "table" or type(db.inPoint[1]) ~= "string" then
        db.inPoint = { "CENTER", "UIParent", "CENTER", -250, 20 }
    end
    if type(db.outPoint) ~= "table" or type(db.outPoint[1]) ~= "string" then
        db.outPoint = { "CENTER", "UIParent", "CENTER", 250, 20 }
    end
    if type(db.minimap) ~= "table" then
        db.minimap = { hide = false, angle = 225 }
    end
    MDBT.db = db
    return db
end

function MDBT.SuppressBlizzardFCT()
    local db = MDBT.InitDB()
    local suppress = (db.enabled ~= false) and (db.suppressBlizzardFCT ~= false)
    local val = suppress and "0" or "1"
    if SetCVar then
        for _, cvar in ipairs({
            "floatingCombatTextCombatDamage",
            "floatingCombatTextCombatHealing",
            "floatingCombatTextCombatLogPeriodicSpells",
            "floatingCombatTextPetMeleeDamage",
            "floatingCombatTextPetSpellDamage",
        }) do
            pcall(SetCVar, cvar, val)
        end
    end
end


-- Циклическое переключение 9 тем сборки из панели настроек аддона
function MDBT.CycleTheme()
    local T = MDBT.Theme
    local order = (T and T.PRESET_ORDER) or {}
    if #order == 0 then return end
    local db = MDBT.InitDB()
    local cur = db.themePreset
    local nextIdx = 1
    for i, tid in ipairs(order) do
        if tid == cur then nextIdx = (i % #order) + 1; break end
    end
    local nid = order[nextIdx]
    if MDBT.ApplyThemePreset then MDBT.ApplyThemePreset(nid) end
    if MDBT.RefreshSettings then MDBT.RefreshSettings() end
    if MDBT._themeBtn and MDBT._themeBtn.RefreshValue then MDBT._themeBtn:RefreshValue() end
    if MDBT.PrintMsg then MDBT.PrintMsg("Тема: " .. tostring(nid)) end
end

function MDBT.ApplyThemePreset(presetId)
    local db = MDBT.InitDB()
    local T = MDBT.Theme
    if T and T.PRESETS and T.PRESETS[presetId] then
        db.themePreset = presetId
    end
    -- перекрашиваем палитру/варианты виджетов, иначе меняется только фон окна
    -- общая тема сборки: меняя тему здесь, обновляем и центр управления
    db.suiteTheme = db.themePreset or db.suiteTheme
    if _G.MyDruidUIForeverDB and type(db.suiteTheme) == "string" then
        _G.MyDruidUIForeverDB.suiteTheme = db.suiteTheme
    end
    if T and T.ApplySuiteTheme then
        local ok, t = pcall(T.ApplySuiteTheme, db.themePreset or "obsidian")
        if ok and t then
            db.themePreset = t.id
            db.suiteTheme = t.id
            if _G.MyDruidUIForeverDB then _G.MyDruidUIForeverDB.suiteTheme = t.id end
        end
    end
    if MDBT.RefreshLanes then MDBT.RefreshLanes() end
    if MDBT.RefreshSettings then MDBT.RefreshSettings() end
end

function MDBT.SetLocked(locked)
    local db = MDBT.InitDB()
    db.locked = (locked == true)
    if MDBT.RefreshLanes then MDBT.RefreshLanes() end
    if MDBT.RefreshSettings then MDBT.RefreshSettings() end
end

function MDBT.ResetPositions()
    if InCombatLockdown and InCombatLockdown() then
        MDBT.PrintMsg("Нельзя сбрасывать позиции в бою.")
        return false
    end
    local db = MDBT.InitDB()
    db.inPoint = { "CENTER", "UIParent", "CENTER", -250, 20 }
    db.outPoint = { "CENTER", "UIParent", "CENTER", 250, 20 }
    db.settingsPoint = nil
    if MDBT.RefreshLanes then MDBT.RefreshLanes() end
    MDBT.PrintMsg("Позиции левой и правой зон боевого текста сброшены.")
    return true
end

local evFrame = CreateFrame("Frame", "MyDruidBattleTextForeverEventFrame")
MDBT.eventFrame = evFrame
evFrame:RegisterEvent("ADDON_LOADED")
evFrame:RegisterEvent("PLAYER_LOGIN")
evFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
pcall(evFrame.RegisterEvent, evFrame, "UNIT_COMBAT")
pcall(evFrame.RegisterEvent, evFrame, "UNIT_SPELLCAST_SUCCEEDED")

evFrame:SetScript("OnEvent", function(_, event, arg1, arg2, arg3, arg4, arg5)
    if event == "ADDON_LOADED" and arg1 == addonName then
        MDBT.InitDB()
    elseif event == "PLAYER_LOGIN" then
        MDBT.InitDB()
        MDBT.SuppressBlizzardFCT()
        if MDBT.EnsureMinimapButton then MDBT.EnsureMinimapButton() end
        if MDBT.InitCombatText then MDBT.InitCombatText() end
        MDBT.PrintMsg("Боевой текст загружен. Настройки: /mdbt")
    elseif event == "PLAYER_ENTERING_WORLD" then
        MDBT.SuppressBlizzardFCT()
    elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
        if MDBT.OnSpellcastSucceeded then
            MDBT.OnSpellcastSucceeded(arg1, arg2, arg3)
        end
    elseif event == "UNIT_COMBAT" then
        if MDBT.OnUnitCombat then
            MDBT.OnUnitCombat(arg1, arg2, arg3, arg4, arg5)
        end
    end
end)

SLASH_MYDRUIDBATTLETEXTFOREVER1 = "/mdbt"
SLASH_MYDRUIDBATTLETEXTFOREVER2 = "/battletext"
SlashCmdList["MYDRUIDBATTLETEXTFOREVER"] = function(msg)
    local cmd = (msg or ""):match("^%s*(%S*)%s*$") or ""
    cmd = string.lower(cmd)
    if cmd == "test" then
        if MDBT.RunTest then MDBT.RunTest() end
    elseif cmd == "lock" then
        local db = MDBT.InitDB()
        MDBT.SetLocked(not (db.locked == true))
        MDBT.PrintMsg(db.locked and "Зоны боевого текста закреплены." or "Зоны боевого текста разблокированы.")
    elseif cmd == "reset" then
        MDBT.ResetPositions()
    else
        if MDBT.ToggleSettings then MDBT.ToggleSettings() end
    end
end

_G.MyDruidBattleTextForeverAPI = {
    ToggleSettings   = function() return MDBT.ToggleSettings and MDBT.ToggleSettings() end,
    RunTest          = function() return MDBT.RunTest and MDBT.RunTest() end,
    SetLocked        = function(l) return MDBT.SetLocked(l) end,
    ResetPositions   = function() return MDBT.ResetPositions() end,
    ApplyThemePreset = function(id) return MDBT.ApplyThemePreset(id) end,
    RefreshLanes     = function() return MDBT.RefreshLanes and MDBT.RefreshLanes() end,
    GetLanes         = function() return MDBT.inLane, MDBT.outLane end,
}
