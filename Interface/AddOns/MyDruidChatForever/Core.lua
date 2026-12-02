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

function MDC.ApplyThemePreset(presetId)
    local db = MDC.InitDB()
    if MDC.Theme and MDC.Theme.PRESETS and MDC.Theme.PRESETS[presetId] then
        db.themePreset = presetId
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
