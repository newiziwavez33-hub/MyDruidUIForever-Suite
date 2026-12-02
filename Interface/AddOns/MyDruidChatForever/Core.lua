local addonName, MDC = ...

MDC.version = "1.0.0"

MDC.DEFAULTS = {
    enabled = true,
    locked = false,
    themePreset = "feral_cat",
    fontSize = 13,
    fontOutline = false,
    bgAlpha = 0.76,
    showTimestamps = true,
    shortChannels = true,
    detectUrls = true,
    hideBlizzardButtons = true,
    whisperSound = true,
    chatPoint = nil,
    chatSize = nil,
    settingsPoint = nil,
}

function MDC.PrintMsg(msg)
    if DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.AddMessage then
        DEFAULT_CHAT_FRAME:AddMessage("|cffdca77f[MyDruidChatForever]|r " .. tostring(msg or ""))
    end
end

function MDC.InitDB()
    -- Миграции один раз: InitDB зовётся из Refresh/OnUpdate десятки раз.
    local cached = MDC.db
    if cached and _G.MyDruidChatForeverDB == cached then return cached end
    if type(_G.MyDruidChatForeverDB) ~= "table" then
        _G.MyDruidChatForeverDB = {}
    end
    local db = _G.MyDruidChatForeverDB
    for k, v in pairs(MDC.DEFAULTS) do
        if db[k] == nil then
            db[k] = v
        end
    end
    MDC.db = db
    return db
end


-- Циклическое переключение 9 тем сборки из панели настроек аддона
function MDC.CycleTheme()
    local T = MDC.Theme
    local order = (T and T.PRESET_ORDER) or {}
    if #order == 0 then return end
    local db = MDC.InitDB()
    local cur = db.themePreset
    local nextIdx = 1
    for i, tid in ipairs(order) do
        if tid == cur then nextIdx = (i % #order) + 1; break end
    end
    local nid = order[nextIdx]
    if MDC.ApplyThemePreset then MDC.ApplyThemePreset(nid) end
    if MDC.RefreshSettings then MDC.RefreshSettings() end
    if MDC._themeBtn and MDC._themeBtn.RefreshValue then MDC._themeBtn:RefreshValue() end
    if MDC.PrintMsg then MDC.PrintMsg("Тема: " .. tostring(nid)) end
end

function MDC.ApplyThemePreset(presetId)
    local db = MDC.InitDB()
    local T = MDC.Theme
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
    if MDC.RefreshChat then MDC.RefreshChat() end
    if MDC.RefreshSettings then MDC.RefreshSettings() end
end

local evFrame = CreateFrame("Frame", "MyDruidChatForeverEventFrame")
MDC.eventFrame = evFrame
evFrame:RegisterEvent("ADDON_LOADED")
evFrame:RegisterEvent("PLAYER_LOGIN")
evFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
evFrame:RegisterEvent("CHAT_MSG_WHISPER")

evFrame:SetScript("OnEvent", function(_, event, arg1)
    if event == "ADDON_LOADED" and arg1 == addonName then
        MDC.InitDB()
    elseif event == "PLAYER_LOGIN" then
        local db = MDC.InitDB()
        if _G.MyDruidUIForeverDB and type(_G.MyDruidUIForeverDB.suiteTheme) == "string" then
            if MDC.Theme and MDC.Theme.PRESETS and MDC.Theme.PRESETS[_G.MyDruidUIForeverDB.suiteTheme] then
                db.themePreset = _G.MyDruidUIForeverDB.suiteTheme
            end
        end
        if MDC.InitChatSkin then MDC.InitChatSkin() end
        MDC.PrintMsg("Чат загружен. Настройки: /mdc")
    elseif event == "PLAYER_ENTERING_WORLD" then
        if MDC.RefreshChat then MDC.RefreshChat() end
    elseif event == "CHAT_MSG_WHISPER" then
        local db = MDC.InitDB()
        if db.enabled ~= false and db.whisperSound ~= false and PlaySound then
            pcall(PlaySound, 3081)
        end
    end
end)

function MDC.ResetPosition()
    local db = MDC.InitDB()
    db.chatPoint = { "BOTTOMLEFT", "UIParent", "BOTTOMLEFT", 18, 28 }
    db.chatSize = { 420, 190 }
    db.settingsPoint = nil
    if MDC.RefreshChat then MDC.RefreshChat() end
    MDC.PrintMsg("Позиция и размер чата сброшены.")
end

SLASH_MYDRUIDCHATFOREVER1 = "/mdc"
SLASH_MYDRUIDCHATFOREVER2 = "/druidchat"
SlashCmdList["MYDRUIDCHATFOREVER"] = function(msg)
    local cmd = (msg or ""):match("^%s*(%S*)%s*$") or ""
    cmd = string.lower(cmd)
    if cmd == "copy" then
        if MDC.OpenCopyWindow then MDC.OpenCopyWindow() end
    elseif cmd == "lock" then
        local db = MDC.InitDB()
        db.locked = not (db.locked == true)
        if MDC.RefreshChat then MDC.RefreshChat() end
        if MDC.RefreshSettings then MDC.RefreshSettings() end
        MDC.PrintMsg(db.locked and "Чат закреплён." or "Чат разблокирован для перетаскивания и изменения размера.")
    elseif cmd == "reset" then
        MDC.ResetPosition()
    else
        if MDC.ToggleSettings then MDC.ToggleSettings() end
    end
end

_G.MyDruidChatForeverAPI = {
    ToggleSettings   = function() return MDC.ToggleSettings and MDC.ToggleSettings() end,
    OpenCopy         = function() return MDC.OpenCopyWindow and MDC.OpenCopyWindow() end,
    ApplyThemePreset = function(id) return MDC.ApplyThemePreset(id) end,
    Refresh          = function() return MDC.RefreshChat and MDC.RefreshChat() end,
}
