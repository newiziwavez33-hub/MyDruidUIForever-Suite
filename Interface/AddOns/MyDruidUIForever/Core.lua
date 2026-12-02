local addonName, MDU = ...

MDU.version = "1.0.0"
MDU.needsReload = false

MDU.DEFAULTS = {
    minimap = {
        hide = false,
        angle = 195,
    },
    settingsPoint = nil,
    settingsSize = nil,
    suiteTheme = "feral_cat",
    hideSuiteMinimapBtns = true,
}

MDU.MANAGED_ADDONS = {
    {
        id = "MyDruidMacroForever",
        title = "My Druid Macro Forever",
        desc = "Боевая макро-панель друида, книга сборок, портреты, кастбары и неймплейты с DoT.",
        openSettings = function()
            if _G.SlashCmdList and _G.SlashCmdList["LOOKDRUWAR"] then
                _G.SlashCmdList["LOOKDRUWAR"]("settings")
                return true
            end
            return false
        end,
        openExtra = function()
            if _G.SlashCmdList and _G.SlashCmdList["LOOKDRUWAR"] then
                _G.SlashCmdList["LOOKDRUWAR"]("book")
                return true
            end
            return false
        end,
        extraLabel = "Книга",
        openPanel = function()
            if _G.SlashCmdList and _G.SlashCmdList["LOOKDRUWAR"] then
                _G.SlashCmdList["LOOKDRUWAR"]("uf")
                return true
            end
            return false
        end,
        panelLabel = "Фреймы",
    },
    {
        id = "MyBuffsForever",
        title = "My Buffs Forever",
        desc = "Трекер баффов и дебаффов, ядов, болезней и ДоТов + сумки, системное меню и полоса опыта.",
        openSettings = function()
            if _G.MyBuffsForeverAPI and _G.MyBuffsForeverAPI.ToggleSettings then
                _G.MyBuffsForeverAPI.ToggleSettings()
                return true
            end
            return false
        end,
        openExtra = function()
            if _G.MyBuffsForeverAPI and _G.MyBuffsForeverAPI.TogglePreview then
                _G.MyBuffsForeverAPI.TogglePreview()
                return true
            end
            return false
        end,
        extraLabel = "Превью",
        openPanel = function()
            if _G.MyBuffsForeverAPI and _G.MyBuffsForeverAPI.SetUnlocked then
                local cur = _G.MyBuffsForeverDB and _G.MyBuffsForeverDB.general and _G.MyBuffsForeverDB.general.unlocked
                _G.MyBuffsForeverAPI.SetUnlocked(not cur)
                return true
            end
            return false
        end,
        panelLabel = "Двигать",
    },
    {
        id = "MyDeathNoteForever",
        title = "My Death Note Forever",
        desc = "PvP/KOS-радар врагов, заметки, учёт убийств/смертей и боевые алерты.",
        openSettings = function()
            if _G.MyDeathNoteForeverAPI and _G.MyDeathNoteForeverAPI.ToggleMain then
                _G.MyDeathNoteForeverAPI.ToggleMain()
                return true
            elseif _G.MyDeathNoteForeverAPI and _G.MyDeathNoteForeverAPI.ToggleUI then
                _G.MyDeathNoteForeverAPI.ToggleUI()
                return true
            elseif _G.SlashCmdList and _G.SlashCmdList["MYDEATHNOTEFOREVER"] then
                _G.SlashCmdList["MYDEATHNOTEFOREVER"]("")
                return true
            end
            return false
        end,
        openExtra = function()
            if _G.MyDeathNoteForeverAPI and _G.MyDeathNoteForeverAPI.ShowTestAlert then
                _G.MyDeathNoteForeverAPI.ShowTestAlert()
                return true
            end
            return false
        end,
        extraLabel = "Тест",
        openPanel = function()
            if _G.MyDeathNoteForeverAPI and _G.MyDeathNoteForeverAPI.ToggleRadar then
                _G.MyDeathNoteForeverAPI.ToggleRadar()
                return true
            elseif _G.SlashCmdList and _G.SlashCmdList["MYDEATHNOTEFOREVER"] then
                _G.SlashCmdList["MYDEATHNOTEFOREVER"]("radar")
                return true
            end
            return false
        end,
        panelLabel = "Радар",
    },
    {
        id = "MyDruidQuestForever",
        title = "My Druid Quest Forever",
        desc = "Подробный стилизованный трекер списка заданий по зонам с прогрессом целей.",
        openSettings = function()
            if _G.MyDruidQuestForeverAPI and _G.MyDruidQuestForeverAPI.ToggleSettings then
                _G.MyDruidQuestForeverAPI.ToggleSettings()
                return true
            end
            return false
        end,
        openExtra = function()
            if _G.SlashCmdList and _G.SlashCmdList["MYDRUIDQUESTFOREVER"] then
                _G.SlashCmdList["MYDRUIDQUESTFOREVER"]("lock")
                return true
            end
            return false
        end,
        extraLabel = "Закрепить",
        openPanel = function()
            if _G.MyDruidQuestForeverDB and _G.MyDruidQuestForeverAPI and _G.MyDruidQuestForeverAPI.Refresh then
                _G.MyDruidQuestForeverDB.enabled = not (_G.MyDruidQuestForeverDB.enabled ~= false)
                _G.MyDruidQuestForeverAPI.Refresh()
                return true
            end
            return false
        end,
        panelLabel = "Показать",
    },
    {
        id = "MyDruidBattleTextForever",
        title = "My Druid Battle Text Forever",
        desc = "Стильный русифицированный боевой текст: получаемый урон слева от цели, наносимый справа.",
        openSettings = function()
            if _G.MyDruidBattleTextForeverAPI and _G.MyDruidBattleTextForeverAPI.ToggleSettings then
                _G.MyDruidBattleTextForeverAPI.ToggleSettings()
                return true
            end
            return false
        end,
        openExtra = function()
            if _G.MyDruidBattleTextForeverAPI and _G.MyDruidBattleTextForeverAPI.RunTest then
                _G.MyDruidBattleTextForeverAPI.RunTest()
                return true
            end
            return false
        end,
        extraLabel = "Тест",
        openPanel = function()
            if _G.MyDruidBattleTextForeverAPI and _G.MyDruidBattleTextForeverAPI.SetLocked then
                local locked = _G.MyDruidBattleTextForeverDB and _G.MyDruidBattleTextForeverDB.locked == true
                _G.MyDruidBattleTextForeverAPI.SetLocked(not locked)
                return true
            end
            return false
        end,
        panelLabel = "Зоны",
    },
    {
        id = "MyDruidMapForever",
        title = "My Druid Map Forever",
        desc = "Квадратная миникарта в стиле MY Forever с веточками, когтями, координатами и зумом.",
        openSettings = function()
            if _G.MyDruidMapForeverAPI and _G.MyDruidMapForeverAPI.ToggleSettings then
                _G.MyDruidMapForeverAPI.ToggleSettings()
                return true
            end
            return false
        end,
        openExtra = function()
            if _G.SlashCmdList and _G.SlashCmdList["MYDRUIDMAPFOREVER"] then
                _G.SlashCmdList["MYDRUIDMAPFOREVER"]("lock")
                return true
            end
            return false
        end,
        extraLabel = "Закрепить",
        openPanel = function()
            if _G.ToggleWorldMap then
                pcall(_G.ToggleWorldMap)
                return true
            end
            return false
        end,
        panelLabel = "Карта",
    },
    {
        id = "MyDruidChatForever",
        title = "My Druid Chat Forever",
        desc = "Стильный чат с веточками и когтями друида, копированием, ссылками и короткими каналами.",
        openSettings = function()
            if _G.MyDruidChatForeverAPI and _G.MyDruidChatForeverAPI.ToggleSettings then
                _G.MyDruidChatForeverAPI.ToggleSettings()
                return true
            end
            return false
        end,
        openExtra = function()
            if _G.MyDruidChatForeverAPI and _G.MyDruidChatForeverAPI.OpenCopy then
                _G.MyDruidChatForeverAPI.OpenCopy()
                return true
            end
            return false
        end,
        extraLabel = "Копир.",
        openPanel = function()
            if _G.MyDruidChatForeverAPI and _G.MyDruidChatForeverAPI.Refresh then
                _G.MyDruidChatForeverAPI.Refresh()
                return true
            end
            return false
        end,
        panelLabel = "Обновить",
    },
    {
        id = "lookHerbal",
        title = "LookHerbal",
        desc = "Вспомогательный трекер сбора трав и маршрутов (если установлен в сборке).",
        optional = true,
        openSettings = function()
            if _G.SlashCmdList and _G.SlashCmdList["LOOKHERBAL"] then
                _G.SlashCmdList["LOOKHERBAL"]("")
                return true
            end
            return false
        end,
    },
}

function MDU.PrintMsg(msg)
    if DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.AddMessage then
        DEFAULT_CHAT_FRAME:AddMessage("|cffdca77f[MyDruidUIForever]|r " .. tostring(msg or ""))
    end
end

function MDU.InitDB()
    if type(_G.MyDruidUIForeverDB) ~= "table" then
        _G.MyDruidUIForeverDB = {}
    end
    local db = _G.MyDruidUIForeverDB
    if type(db.minimap) ~= "table" then
        db.minimap = { hide = false, angle = 195 }
    end
    if db.minimap.hide == nil then db.minimap.hide = false end
    if type(db.minimap.angle) ~= "number" then db.minimap.angle = 195 end
    if type(db.suiteTheme) ~= "string" then db.suiteTheme = "feral_cat" end
    MDU.db = db
    return db
end

function MDU.IsAddOnInstalled(name)
    if C_AddOns and C_AddOns.DoesAddOnExist then
        local ok, exists = pcall(C_AddOns.DoesAddOnExist, name)
        if ok then return exists == true end
    end
    if C_AddOns and C_AddOns.GetAddOnInfo then
        local ok, nm = pcall(C_AddOns.GetAddOnInfo, name)
        if ok and nm ~= nil then return true end
    elseif GetAddOnInfo then
        local ok, nm = pcall(GetAddOnInfo, name)
        if ok and nm ~= nil then return true end
    end
    return false
end

function MDU.IsAddOnLoadedSafe(name)
    if C_AddOns and C_AddOns.IsAddOnLoaded then
        local ok, loaded = pcall(C_AddOns.IsAddOnLoaded, name)
        if ok then return loaded == true end
    elseif IsAddOnLoaded then
        local ok, loaded = pcall(IsAddOnLoaded, name)
        if ok then return loaded == true end
    end
    return false
end

function MDU.IsAddOnEnabledSafe(name)
    local charName = UnitName and UnitName("player") or nil
    if C_AddOns and C_AddOns.GetAddOnEnableState then
        local ok, state = pcall(C_AddOns.GetAddOnEnableState, name, charName)
        if not ok or type(state) ~= "number" then
            ok, state = pcall(C_AddOns.GetAddOnEnableState, name)
        end
        if ok and type(state) == "number" then
            return state > 0
        end
    elseif GetAddOnEnableState then
        local ok, state = pcall(GetAddOnEnableState, charName, name)
        if not ok or type(state) ~= "number" then
            ok, state = pcall(GetAddOnEnableState, nil, name)
        end
        if ok and type(state) == "number" then
            return state > 0
        end
    end
    return MDU.IsAddOnLoadedSafe(name)
end

function MDU.SetAddOnEnabledSafe(name, enabled)
    local charName = UnitName and UnitName("player") or nil
    local ok = false
    if enabled then
        if C_AddOns and C_AddOns.EnableAddOn then
            ok = pcall(C_AddOns.EnableAddOn, name, charName)
            if not ok or not MDU.IsAddOnEnabledSafe(name) then
                local ok2 = pcall(C_AddOns.EnableAddOn, name)
                ok = ok or ok2
            end
        elseif EnableAddOn then
            ok = pcall(EnableAddOn, name, charName)
            if not ok or not MDU.IsAddOnEnabledSafe(name) then
                local ok2 = pcall(EnableAddOn, name)
                ok = ok or ok2
            end
        end
    else
        if C_AddOns and C_AddOns.DisableAddOn then
            ok = pcall(C_AddOns.DisableAddOn, name, charName)
            if not ok or MDU.IsAddOnEnabledSafe(name) then
                local ok2 = pcall(C_AddOns.DisableAddOn, name)
                ok = ok or ok2
            end
        elseif DisableAddOn then
            ok = pcall(DisableAddOn, name, charName)
            if not ok or MDU.IsAddOnEnabledSafe(name) then
                local ok2 = pcall(DisableAddOn, name)
                ok = ok or ok2
            end
        end
    end
    if C_AddOns and C_AddOns.SaveAddOns then
        pcall(C_AddOns.SaveAddOns)
    elseif SaveAddOns then
        pcall(SaveAddOns)
    end
    if ok then
        MDU.needsReload = true
        if MDU.RefreshUI then MDU.RefreshUI() end
    end
    return ok
end

function MDU.SafeReloadUI()
    if InCombatLockdown and InCombatLockdown() then
        MDU.PrintMsg("Нельзя перезагружать интерфейс в бою! Выйдите из боя и нажмите снова.")
        return false
    end
    if C_UI and C_UI.Reload then
        C_UI.Reload()
        return true
    elseif ReloadUI then
        ReloadUI()
        return true
    end
    return false
end

function MDU.ApplySuiteTheme(themeId)
    -- Эта функция — диспетчер: она сама зовёт SetPanelSkin/ApplyThemePreset
    -- других аддонов, а те могут вернуться сюда же (MDM.SetPanelSkin ->
    -- MDU.ApplyTheme). Флаг обрывает повторный вход и двойную перерисовку.
    if MDU._dispatchingTheme then return end
    MDU._dispatchingTheme = true
    -- Страховка: если внутри диспетчера что-то бросит ошибку, флаг не должен
    -- залипнуть навсегда и заблокировать смену темы до /reload.
    if C_Timer and C_Timer.After then
        C_Timer.After(0, function() MDU._dispatchingTheme = nil end)
    end
    local db = MDU.InitDB()
    themeId = themeId or db.suiteTheme or "feral_cat"
    db.suiteTheme = themeId
    -- запоминаем выбор в БД каждого аддона (иначе /reload вернёт старую тему)
    for _, g in ipairs({ "_G.MyBuffsForeverDB", "_G.MyDruidQuestForeverDB", "_G.MyDruidBattleTextForeverDB",
                         "_G.MyDruidMapForeverDB", "_G.MyDruidChatForeverDB" }) do
        local d = _G[g]
        if type(d) == "table" then d.suiteTheme = themeId end
    end
    if _G.MyDeathNoteForeverDB then _G.MyDeathNoteForeverDB.suiteTheme = themeId end
    if _G.MyDruidMacroForeverAPI and _G.MyDruidMacroForeverAPI.SetPanelSkin then
        pcall(_G.MyDruidMacroForeverAPI.SetPanelSkin, themeId)
    end
    if _G.MyBuffsForeverAPI and _G.MyBuffsForeverAPI.ApplyThemePreset then
        pcall(_G.MyBuffsForeverAPI.ApplyThemePreset, themeId)
    end
    if _G.MyDruidQuestForeverAPI and _G.MyDruidQuestForeverAPI.ApplyThemePreset then
        pcall(_G.MyDruidQuestForeverAPI.ApplyThemePreset, themeId)
    end
    if _G.MyDruidBattleTextForeverAPI and _G.MyDruidBattleTextForeverAPI.ApplyThemePreset then
        pcall(_G.MyDruidBattleTextForeverAPI.ApplyThemePreset, themeId)
    end
    if _G.MyDruidMapForeverAPI and _G.MyDruidMapForeverAPI.ApplyThemePreset then
        pcall(_G.MyDruidMapForeverAPI.ApplyThemePreset, themeId)
    end
    if _G.MyDruidChatForeverAPI and _G.MyDruidChatForeverAPI.ApplyThemePreset then
        pcall(_G.MyDruidChatForeverAPI.ApplyThemePreset, themeId)
    end
    if _G.MyDeathNoteForeverAPI and _G.MyDeathNoteForeverAPI.ApplyThemePreset then
        pcall(_G.MyDeathNoteForeverAPI.ApplyThemePreset, themeId)
    end
    MDU.PrintMsg("Единая тема сборки обновлена.")
    if MDU.Theme and MDU.Theme.ApplySuiteTheme then pcall(MDU.Theme.ApplySuiteTheme, themeId) end
    if MDU.Theme and MDU.Theme.RepaintAll then pcall(MDU.Theme.RepaintAll) end
    if MDU.Layout and MDU.Layout.frame and MDU.Layout.active then
        pcall(MDU.Layout.Relayout)
    end
    if MDU.RefreshUI then MDU.RefreshUI() end
    if MDU.SyncThemeFromDB then MDU.SyncThemeFromDB() end
    MDU._dispatchingTheme = nil
end

-- Подтягивает тему из БД (когда её сменили в настройках другого аддона)
function MDU.SyncThemeFromDB()
    local db = MDU.InitDB()
    local id = db.suiteTheme
    if not id then return end
    if MDU.Theme and MDU.Theme.ApplySuiteTheme and MDU.Theme.activeThemeId ~= id then
        pcall(MDU.Theme.ApplySuiteTheme, id)
        if MDU.Theme.RepaintAll then pcall(MDU.Theme.RepaintAll) end
    end
end

function MDU.SetAllUnlocked(unlocked)
    -- Боевая панель MDM живёт на db.locked, рамки портретов — на db.ufLocked.
    -- Раньше снимался только ufLocked, и «Разблокировать всё» не отпирал
    -- саму панель макросов.
    if _G.MyDruidMacroForeverDB then
        _G.MyDruidMacroForeverDB.locked = not unlocked
    end
    if _G.MyDruidMacroForeverAPI and _G.MyDruidMacroForeverAPI.SetUFLocked then
        pcall(_G.MyDruidMacroForeverAPI.SetUFLocked, not unlocked)
    end
    if _G.MyBuffsForeverAPI and _G.MyBuffsForeverAPI.SetUnlocked then
        pcall(_G.MyBuffsForeverAPI.SetUnlocked, unlocked)
    end
    if _G.MyBuffsForeverAPI and _G.MyBuffsForeverAPI.SetExtraBarsLocked then
        pcall(_G.MyBuffsForeverAPI.SetExtraBarsLocked, not unlocked)
    end
    if _G.MyDruidBattleTextForeverAPI and _G.MyDruidBattleTextForeverAPI.SetLocked then
        pcall(_G.MyDruidBattleTextForeverAPI.SetLocked, not unlocked)
    end
    if _G.MyDruidMapForeverAPI and _G.MyDruidMapForeverAPI.SetLocked then
        pcall(_G.MyDruidMapForeverAPI.SetLocked, not unlocked)
    end
    if _G.MyDruidChatForeverDB then
        _G.MyDruidChatForeverDB.locked = not unlocked
        if _G.MyDruidChatForeverAPI and _G.MyDruidChatForeverAPI.Refresh then
            pcall(_G.MyDruidChatForeverAPI.Refresh)
        end
    end
    MDU.PrintMsg(unlocked and "Панели разблокированы для перетаскивания." or "Позиции панелей закреплены.")
end

function MDU.SuppressSuiteMinimapButtons()
    local db = MDU.InitDB()
    local shouldHide = (db.hideSuiteMinimapBtns ~= false)
    for _, btnName in ipairs({
        "LookDruWarMinimapBtn",
        "MyBuffsForeverMinimapButton",
        "MyDeathNoteForeverMinimapButton",
        "MyDruidQuestForeverMinimapBtn",
        "MyDruidQuestForeverMinimapButton",
        "MyDruidBattleTextForeverMinimapBtn",
    }) do
        local btn = _G[btnName]
        if btn then
            if shouldHide then
                if not btn._mduMinimapHooked and hooksecurefunc and btn.Show then
                    btn._mduMinimapHooked = true
                    hooksecurefunc(btn, "Show", function(self)
                        local d = MDU.InitDB()
                        if d.hideSuiteMinimapBtns ~= false and not self._mduInHide then
                            self._mduInHide = true
                            pcall(self.Hide, self)
                            if self.SetAlpha then pcall(self.SetAlpha, self, 0) end
                            self._mduInHide = nil
                        end
                    end)
                end
                if btn.SetAlpha then pcall(btn.SetAlpha, btn, 0) end
                if btn.Hide then pcall(btn.Hide, btn) end
            else
                if btn.SetAlpha then pcall(btn.SetAlpha, btn, 1) end
                if btn.Show then pcall(btn.Show, btn) end
            end
        end
    end
    if MDU.CollectMinimapButtons then
        MDU.CollectMinimapButtons()
    end
end

function MDU.ToggleSuiteMinimapButtons()
    local db = MDU.InitDB()
    db.hideSuiteMinimapBtns = not (db.hideSuiteMinimapBtns ~= false)
    MDU.SuppressSuiteMinimapButtons()
    MDU.PrintMsg(db.hideSuiteMinimapBtns and "Кнопки аддонов у миникарты скрыты (управление через My Druid UI Forever)." or "Кнопки аддонов у миникарты снова отображаются.")
    if MDU.RefreshUI then MDU.RefreshUI() end
end

function MDU.ResetAllPositions()
    if InCombatLockdown and InCombatLockdown() then
        MDU.PrintMsg("Нельзя сбрасывать позиции панелей в бою.")
        return false
    end
    local db = MDU.InitDB()
    db.settingsPoint = nil
    db.settingsSize = nil
    if MDU.mainFrame then
        MDU.mainFrame:ClearAllPoints()
        MDU.mainFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 10)
        MDU.mainFrame:SetSize(720, 520)
        if MDU.LayoutMainWindow then MDU.LayoutMainWindow(MDU.mainFrame) end
    end
    if _G.MyBuffsForeverAPI and _G.MyBuffsForeverAPI.ResetPositions then
        pcall(_G.MyBuffsForeverAPI.ResetPositions)
    end
    if _G.MyDeathNoteForeverAPI and _G.MyDeathNoteForeverAPI.ResetPositions then
        pcall(_G.MyDeathNoteForeverAPI.ResetPositions)
    end
    if _G.SlashCmdList and _G.SlashCmdList["LOOKDRUWAR"] then
        pcall(_G.SlashCmdList["LOOKDRUWAR"], "reset")
    end
    MDU.PrintMsg("Позиции всех окон и панелей сброшены.")
    return true
end

local evFrame = CreateFrame("Frame", "MyDruidUIForeverEventFrame")
MDU.eventFrame = evFrame
evFrame:RegisterEvent("ADDON_LOADED")
evFrame:RegisterEvent("PLAYER_LOGIN")
evFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
evFrame:SetScript("OnEvent", function(_, event, arg1)
    if event == "ADDON_LOADED" and arg1 == addonName then
        MDU.InitDB()
    elseif event == "PLAYER_LOGIN" then
        local db = MDU.InitDB()
        if db.suiteTheme then
            if MDU.Theme and MDU.Theme.ApplySuiteTheme then pcall(MDU.Theme.ApplySuiteTheme, db.suiteTheme) end
            if MDU.ApplySuiteTheme then pcall(MDU.ApplySuiteTheme, db.suiteTheme) end
        end
        if MDU.EnsureMinimapButton then MDU.EnsureMinimapButton() end
        MDU.SuppressSuiteMinimapButtons()
        if C_Timer and C_Timer.After then
            for _, delay in ipairs({ 0.5, 1.5, 3.5 }) do
                C_Timer.After(delay, MDU.SuppressSuiteMinimapButtons)
            end
        end
        MDU.PrintMsg("Центр управления загружен. Команда: /mdu")
    elseif event == "PLAYER_ENTERING_WORLD" then
        if MDU.db and MDU.db.suiteTheme then
            if _G.MyBuffsForeverAPI and _G.MyBuffsForeverAPI.ApplyThemePreset then
                pcall(_G.MyBuffsForeverAPI.ApplyThemePreset, MDU.db.suiteTheme)
            end
            if _G.MyDruidQuestForeverAPI and _G.MyDruidQuestForeverAPI.ApplyThemePreset then
                pcall(_G.MyDruidQuestForeverAPI.ApplyThemePreset, MDU.db.suiteTheme)
            end
            if _G.MyDruidBattleTextForeverAPI and _G.MyDruidBattleTextForeverAPI.ApplyThemePreset then
                pcall(_G.MyDruidBattleTextForeverAPI.ApplyThemePreset, MDU.db.suiteTheme)
            end
            if _G.MyDruidMapForeverAPI and _G.MyDruidMapForeverAPI.ApplyThemePreset then
                pcall(_G.MyDruidMapForeverAPI.ApplyThemePreset, MDU.db.suiteTheme)
            end
            if _G.MyDruidChatForeverAPI and _G.MyDruidChatForeverAPI.ApplyThemePreset then
                pcall(_G.MyDruidChatForeverAPI.ApplyThemePreset, MDU.db.suiteTheme)
            end
            if _G.MyDeathNoteForeverAPI and _G.MyDeathNoteForeverAPI.ApplyThemePreset then
                pcall(_G.MyDeathNoteForeverAPI.ApplyThemePreset, MDU.db.suiteTheme)
            end
        end
        MDU.SuppressSuiteMinimapButtons()
    end
end)

--===========================================================================
-- Замер производительности: /mdu fps
--===========================================================================
-- Считает, какая доля кадров уходит в наши аддоны. Использует только
-- GetFramerate/GetTime и debugprofilestop, не требует сторонних библиотек.
function MDU.RunFPSReport(duration)
    duration = duration or 5
    if MDU._fpsRunning then
        MDU.PrintMsg("Замер уже идёт, подождите.")
        return
    end
    MDU._fpsRunning = true

    local samples, sampleSum, minFps = 0, 0, 999
    MDU.PrintMsg(string.format("Замер FPS: %.0f c. Не сворачивайте игру и держите обычный темп боя.", duration))

    if C_Timer and C_Timer.NewTicker then
        local ticks = math.floor(duration / 0.25)
        local ticker
        ticker = C_Timer.NewTicker(0.25, function()
            local fps = GetFramerate and (GetFramerate() or 0) or 0
            samples = samples + 1
            sampleSum = sampleSum + fps
            if fps > 0 and fps < minFps then minFps = fps end
            -- «провал» — кадр длиннее 14.3 мс (ниже 70 FPS)
            if fps > 0 and fps < 70 and not MDU._fpsDropAt then
                MDU._fpsDropAt = fps
            end
            if samples >= ticks and ticker then
                ticker:Cancel()
                local avg = samples > 0 and (sampleSum / samples) or 0
                -- GetAddOnMemoryUsage возвращает ОДНО значение (в килобайтах)
                local mem = (GetAddOnMemoryUsage and GetAddOnMemoryUsage("MyDruidMacroForever")) or 0
                MDU._fpsRunning = nil
                MDU.PrintMsg(string.format("Средний FPS: |cffdca77f%.0f|r  ·  минимум: %s  ·  замеров: %d",
                    avg, (minFps < 900 and string.format("|cffff6b6b%.0f|r", minFps) or "—"), samples))
                if MDU._fpsDropAt then
                    MDU.PrintMsg(string.format("|cffff6b6bПросадка ниже 70 FPS зафиксирована (минимум %.0f).|r "
                        .. "Проверьте: /mdu layout — оверлеи, и настройки имяплейтов в /mdmf np.", MDU._fpsDropAt))
                    MDU._fpsDropAt = nil
                elseif avg >= 70 then
                    MDU.PrintMsg("|cff38c77aЦель 70+ FPS выполнена на этом отрезке.|r")
                end
                if mem and mem > 0 then
                    MDU.PrintMsg(string.format("Память аддона макросов: %.1f МБ", mem / 1024))
                end
            end
        end)
    else
        MDU._fpsRunning = nil
        MDU.PrintMsg("Клиент не поддерживает C_Timer.NewTicker — замер недоступен.")
    end
end

SLASH_MYDRUIDUIFOREVER1 = "/mdu"
SLASH_MYDRUIDUIFOREVER2 = "/druidui"
SLASH_MYDRUIDUIFOREVER3 = "/myui"
SlashCmdList["MYDRUIDUIFOREVER"] = function(msg)
    local cmd = (msg or ""):match("^%s*(%S*)%s*$") or ""
    cmd = string.lower(cmd)
    if cmd == "reload" or cmd == "rl" then
        MDU.SafeReloadUI()
    elseif cmd == "reset" then
        MDU.ResetAllPositions()
    elseif cmd == "layout" or cmd == "move" or cmd == "mover" or cmd == "раскладка" then
        if MDU.LayoutAPI and MDU.LayoutAPI.Toggle then
            MDU.LayoutAPI.Toggle()
        else
            MDU.PrintMsg("Модуль раскладки ещё не загружен.")
        end
    elseif cmd == "lock" then
        if MDU.LayoutAPI then MDU.LayoutAPI.LockAll() end
    elseif cmd == "unlock" then
        if MDU.LayoutAPI then MDU.LayoutAPI.UnlockAll() end
    elseif cmd == "theme" or cmd == "тема" then
        -- /mdu theme [id|next]: список тем или переключение по кругу
        local db = MDU.InitDB()
        local arg = (msg or ""):match("^%s*%S+%s+(%S+)")
        if arg and arg ~= "" then
            arg = string.lower(arg)
            if arg == "next" or arg == "след" or arg == "далее" then
                local order = (MDU.SuiteThemes and MDU.SuiteThemes.ORDER) or {}
                if #order > 0 then
                    local nid = order[1]
                    for i, tid in ipairs(order) do
                        if tid == db.suiteTheme then nid = order[(i % #order) + 1]; break end
                    end
                    MDU.ApplySuiteTheme(nid)
                end
            else
                MDU.ApplySuiteTheme(arg)
            end
        else
            local list = {}
            for _, th in ipairs(MDU.SuiteThemes and MDU.SuiteThemes.List() or {}) do
                list[#list + 1] = string.format("%s%s", (db.suiteTheme == th.id) and "*" or "", th.id)
            end
            MDU.PrintMsg("Темы: " .. table.concat(list, ", "))
            MDU.PrintMsg("Сменить: /mdu theme <id>  |  следующая: /mdu theme next")
        end
    elseif cmd == "fps" or cmd == "проф" or cmd == "profile" then
        MDU.RunFPSReport()
    elseif cmd == "panel" or cmd == "панель" then
        -- быстрый доступ к режиму раскладки с фильтром закреплённых
        if MDU.LayoutAPI then
            MDU.LayoutAPI.Show()
            if MDU.Layout then MDU.Layout.filter = "locked"; MDU.Layout.RefreshRows() end
        end
    else
        if MDU.ToggleUI then MDU.ToggleUI() end
    end
end

_G.MyDruidUIForeverAPI = {
    Toggle         = function() return MDU.ToggleUI and MDU.ToggleUI() end,
    ReloadUI       = function() return MDU.SafeReloadUI() end,
    SetAddOnEnabled = function(n, e) return MDU.SetAddOnEnabledSafe(n, e) end,
    ApplyTheme     = function(id) return MDU.ApplySuiteTheme(id) end,
    ResetPositions = function() return MDU.ResetAllPositions() end,
    OpenLayout     = function() if MDU.LayoutAPI then return MDU.LayoutAPI.Toggle() end end,
    LockAllPanels  = function() if MDU.LayoutAPI then return MDU.LayoutAPI.LockAll() end end,
    UnlockAllPanels = function() if MDU.LayoutAPI then return MDU.LayoutAPI.UnlockAll() end end,
}
