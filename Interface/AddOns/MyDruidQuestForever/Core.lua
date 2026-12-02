local addonName, MDQ = ...

MDQ.version = "1.0.0"

MDQ.DEFAULTS = {
    enabled = true,
    locked = false,
    collapsed = false,
    hideBlizzardTracker = true,
    showOnlyWatched = false,
    onlyCurrentZone = false,
    showCompleted = true,
    showZoneHeaders = true,
    showProgressBars = true,
    showLevel = true,
    width = 316,
    height = 460,
    scale = 1.0,
    bgAlpha = 0.88,
    themePreset = "obsidian",
    point = { "TOPRIGHT", "Minimap", "BOTTOMRIGHT", 0, -28 },
    settingsPoint = nil,
    minimap = { hide = false, angle = 210 },
    collapsedZones = {},
}

function MDQ.PrintMsg(msg)
    if DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.AddMessage then
        DEFAULT_CHAT_FRAME:AddMessage("|cffdca77f[MyDruidQuestForever]|r " .. tostring(msg or ""))
    end
end

function MDQ.InitDB()
    -- Миграции один раз: InitDB зовётся из Refresh/OnUpdate десятки раз.
    local cached = MDQ.db
    if cached and _G.MyDruidQuestForeverDB == cached then return cached end
    if type(_G.MyDruidQuestForeverDB) ~= "table" then
        _G.MyDruidQuestForeverDB = {}
    end
    local db = _G.MyDruidQuestForeverDB
    for k, v in pairs(MDQ.DEFAULTS) do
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
    if type(db.minimap) ~= "table" then db.minimap = { hide = false, angle = 210 } end
    if type(db.collapsedZones) ~= "table" then db.collapsedZones = {} end
    if type(db.point) ~= "table" or type(db.point[1]) ~= "string" then
        db.point = { "TOPRIGHT", "Minimap", "BOTTOMRIGHT", 0, -28 }
    elseif not db._userMoved and db.point[2] == "UIParent" and db.point[1] == "TOPRIGHT" then
        db.point = { "TOPRIGHT", "Minimap", "BOTTOMRIGHT", 0, -28 }
    end
    if db.width == 304 then db.width = 316 end
    MDQ.db = db
    return db
end

local function SafeNum(v)
    if v == nil or (issecretvalue and issecretvalue(v)) or type(v) ~= "number" then return nil end
    return v
end

local function SafeStr(v)
    if v == nil or (issecretvalue and issecretvalue(v)) or type(v) ~= "string" then return nil end
    return v
end

local function ParseObjectiveProgress(text)
    if type(text) ~= "string" then return nil, nil end
    local cur, tot = text:match("(%d+)%s*/%s*(%d+)")
    if cur and tot then
        return tonumber(cur), tonumber(tot)
    end
    return nil, nil
end

local function GetQuestTagText(tagName, isDaily, frequency)
    if isDaily or (Enum and Enum.QuestFrequency and frequency == Enum.QuestFrequency.Daily) then
        return "Ежедн."
    end
    if type(tagName) == "string" and tagName ~= "" then
        if tagName:find("Group") or tagName:find("Груп") then return "Груп." end
        if tagName:find("Dungeon") or tagName:find("Подзем") then return "Подз." end
        if tagName:find("Raid") or tagName:find("Рейд") then return "Рейд" end
        return tagName
    end
    return nil
end

function MDQ.CollectQuests()
    local db = MDQ.InitDB()
    local playerZone = (GetRealZoneText and SafeStr(GetRealZoneText())) or (GetZoneText and SafeStr(GetZoneText())) or ""
    local groupsMap = {}
    local zonesOrder = {}
    local totalActive = 0
    local maxQuests = (C_QuestLog and C_QuestLog.GetMaxNumQuestsCanAccept and SafeNum(C_QuestLog.GetMaxNumQuestsCanAccept())) or 40

    if C_QuestLog and C_QuestLog.GetNumQuestLogEntries and C_QuestLog.GetInfo then
        local okN, numEntries = pcall(C_QuestLog.GetNumQuestLogEntries)
        numEntries = okN and SafeNum(numEntries) or 0
        local currentHeader = playerZone ~= "" and playerZone or "Задания"
        for i = 1, numEntries do
            local okI, info = pcall(C_QuestLog.GetInfo, i)
            if okI and type(info) == "table" then
                if info.isHeader then
                    local hTitle = SafeStr(info.title)
                    if hTitle and hTitle ~= "" then
                        currentHeader = hTitle
                    end
                elseif not info.isHidden then
                    totalActive = totalActive + 1
                    local qID = SafeNum(info.questID)
                    local watched = true
                    if db.showOnlyWatched and C_QuestLog.GetQuestWatchType and qID then
                        local okW, wType = pcall(C_QuestLog.GetQuestWatchType, qID)
                        watched = okW and (wType ~= nil)
                    end
                    local isComplete = qID and C_QuestLog.IsComplete and (pcall(C_QuestLog.IsComplete, qID) and C_QuestLog.IsComplete(qID)) or false
                    local zoneName = currentHeader
                    local zoneMatch = (not db.onlyCurrentZone) or (playerZone == "" or zoneName == playerZone)
                    local completeMatch = db.showCompleted or (not isComplete)

                    if watched and zoneMatch and completeMatch and qID then
                        local objs = {}
                        if C_QuestLog.GetQuestObjectives then
                            local okO, rawObjs = pcall(C_QuestLog.GetQuestObjectives, qID)
                            if okO and type(rawObjs) == "table" then
                                for _, o in ipairs(rawObjs) do
                                    local oTxt = SafeStr(o.text)
                                    if oTxt and oTxt ~= "" then
                                        local cur, tot = ParseObjectiveProgress(oTxt)
                                        local nReq = SafeNum(o.numRequired)
                                        local nFul = SafeNum(o.numFulfilled)
                                        if nReq and nReq > 0 and nFul then
                                            cur, tot = nFul, nReq
                                        end
                                        table.insert(objs, {
                                            text = oTxt,
                                            finished = (o.finished == true),
                                            cur = cur,
                                            tot = tot,
                                        })
                                    end
                                end
                            end
                        end
                        if isComplete and #objs == 0 then
                            table.insert(objs, { text = "Задание выполнено!", finished = true, cur = 1, tot = 1 })
                        end

                        local itemIcon, itemLink
                        if GetQuestLogSpecialItemInfo then
                            local okSp, spLink, spIcon = pcall(GetQuestLogSpecialItemInfo, i)
                            if okSp and spLink then
                                itemLink = spLink
                                itemIcon = spIcon
                            end
                        end

                        local tag = GetQuestTagText(info.suggestedGroup and info.suggestedGroup > 0 and ("Груп." .. tostring(info.suggestedGroup)) or nil, info.frequency == 1, info.frequency)
                        if not groupsMap[zoneName] then
                            groupsMap[zoneName] = { zone = zoneName, isCurrent = (zoneName == playerZone), quests = {} }
                            table.insert(zonesOrder, groupsMap[zoneName])
                        end
                        table.insert(groupsMap[zoneName].quests, {
                            questID = qID,
                            logIndex = i,
                            title = SafeStr(info.title) or ("Quest #" .. tostring(qID)),
                            level = SafeNum(info.level) or 0,
                            isComplete = isComplete,
                            isFailed = (C_QuestLog.IsFailed and C_QuestLog.IsFailed(qID)) or false,
                            tag = tag,
                            objectives = objs,
                            itemIcon = itemIcon,
                            itemLink = itemLink,
                        })
                    end
                end
            end
        end
    elseif GetNumQuestLogEntries and GetQuestLogTitle then
        local okN, numEntries, numQuests = pcall(GetNumQuestLogEntries)
        numEntries = okN and SafeNum(numEntries) or 0
        totalActive = SafeNum(numQuests) or 0
        local currentHeader = playerZone ~= "" and playerZone or "Задания"
        for i = 1, numEntries do
            local title, level, questTag, isHeader, _, isComplete, frequency, questID = GetQuestLogTitle(i)
            if isHeader then
                local hTitle = SafeStr(title)
                if hTitle and hTitle ~= "" then currentHeader = hTitle end
            else
                local qID = SafeNum(questID) or i
                local watched = true
                if db.showOnlyWatched and IsQuestWatched then
                    watched = IsQuestWatched(i) == true
                end
                local comp = (isComplete == 1 or isComplete == true)
                local zoneMatch = (not db.onlyCurrentZone) or (playerZone == "" or currentHeader == playerZone)
                local completeMatch = db.showCompleted or (not comp)
                if watched and zoneMatch and completeMatch then
                    local objs = {}
                    local nObj = GetNumQuestLeaderBoards and SafeNum(GetNumQuestLeaderBoards(i)) or 0
                    for j = 1, nObj do
                        local desc, _, done = GetQuestLogLeaderBoard(j, i)
                        local dTxt = SafeStr(desc)
                        if dTxt and dTxt ~= "" then
                            local cur, tot = ParseObjectiveProgress(dTxt)
                            table.insert(objs, { text = dTxt, finished = (done == true or done == 1), cur = cur, tot = tot })
                        end
                    end
                    if comp and #objs == 0 then
                        table.insert(objs, { text = "Задание выполнено!", finished = true, cur = 1, tot = 1 })
                    end
                    if not groupsMap[currentHeader] then
                        groupsMap[currentHeader] = { zone = currentHeader, isCurrent = (currentHeader == playerZone), quests = {} }
                        table.insert(zonesOrder, groupsMap[currentHeader])
                    end
                    table.insert(groupsMap[currentHeader].quests, {
                        questID = qID,
                        logIndex = i,
                        title = SafeStr(title) or ("Quest #" .. tostring(qID)),
                        level = SafeNum(level) or 0,
                        isComplete = comp,
                        isFailed = (isComplete == -1),
                        tag = GetQuestTagText(SafeStr(questTag), frequency == 2, frequency),
                        objectives = objs,
                    })
                end
            end
        end
    end

    table.sort(zonesOrder, function(a, b)
        if a.isCurrent ~= b.isCurrent then return a.isCurrent end
        return tostring(a.zone) < tostring(b.zone)
    end)

    return zonesOrder, totalActive, maxQuests
end

function MDQ.SuppressBlizzardTracker()
    if InCombatLockdown and InCombatLockdown() then
        MDQ._pendingBlizzSync = true
        return
    end
    local db = MDQ.InitDB()
    local shouldHide = (db.enabled ~= false) and (db.hideBlizzardTracker ~= false)
    for _, name in ipairs({
        "ObjectiveTrackerFrame",
        "QuestObjectiveTracker",
        "QuestWatchFrame",
        "WatchFrame",
        "Questie_BaseFrame",
        "Questie_HeaderFrame",
        "TrackedQuests",
    }) do
        local bf = _G[name]
        if bf then
            if shouldHide then
                if not bf._mdqHooked then
                    bf._mdqHooked = true
                    local function ReHide(self)
                        local d = MDQ.InitDB()
                        if d.enabled ~= false and d.hideBlizzardTracker ~= false and not self._mdqInHide and not (InCombatLockdown and InCombatLockdown()) then
                            self._mdqInHide = true
                            pcall(self.Hide, self)
                            if self.SetAlpha then pcall(self.SetAlpha, self, 0) end
                            self._mdqInHide = nil
                        end
                    end
                    if hooksecurefunc and bf.Show then
                        hooksecurefunc(bf, "Show", ReHide)
                    end
                    if hooksecurefunc and bf.SetShown then
                        hooksecurefunc(bf, "SetShown", function(self, shown)
                            if shown then ReHide(self) end
                        end)
                    end
                    if bf.HookScript then
                        pcall(bf.HookScript, bf, "OnShow", ReHide)
                    end
                end
                if bf.SetAlpha then pcall(bf.SetAlpha, bf, 0) end
                if bf.Hide then pcall(bf.Hide, bf) end
            else
                if bf.SetAlpha then pcall(bf.SetAlpha, bf, 1) end
                if bf.Show then pcall(bf.Show, bf) end
            end
        end
    end
    if shouldHide and _G.Questie and _G.Questie.db and _G.Questie.db.profile then
        _G.Questie.db.profile.trackerEnabled = false
    end
    if shouldHide and _G.QuestieLoader and _G.QuestieLoader.ImportModule then
        local okQ, qTracker = pcall(_G.QuestieLoader.ImportModule, _G.QuestieLoader, "QuestieTracker")
        if okQ and type(qTracker) == "table" then
            if qTracker.Hide then pcall(qTracker.Hide, qTracker) end
            if not qTracker._mdqHooked and hooksecurefunc then
                qTracker._mdqHooked = true
                if qTracker.Initialize then
                    hooksecurefunc(qTracker, "Initialize", function()
                        local d = MDQ.InitDB()
                        if d.enabled ~= false and d.hideBlizzardTracker ~= false then
                            MDQ.SuppressBlizzardTracker()
                        end
                    end)
                end
                if qTracker.Show then
                    hooksecurefunc(qTracker, "Show", function(self)
                        local d = MDQ.InitDB()
                        if d.enabled ~= false and d.hideBlizzardTracker ~= false and not (InCombatLockdown and InCombatLockdown()) then
                            if self.Hide then pcall(self.Hide, self) end
                            if _G.Questie_BaseFrame and _G.Questie_BaseFrame.Hide then pcall(_G.Questie_BaseFrame.Hide, _G.Questie_BaseFrame) end
                        end
                    end)
                end
                if qTracker.Update then
                    hooksecurefunc(qTracker, "Update", function()
                        local d = MDQ.InitDB()
                        if d.enabled ~= false and d.hideBlizzardTracker ~= false and not (InCombatLockdown and InCombatLockdown()) then
                            MDQ.SuppressBlizzardTracker()
                        end
                    end)
                end
            end
        end
        local okTB, tBase = pcall(_G.QuestieLoader.ImportModule, _G.QuestieLoader, "TrackerBaseFrame")
        if okTB and type(tBase) == "table" and not tBase._mdqHooked and hooksecurefunc and tBase.Initialize then
            tBase._mdqHooked = true
            hooksecurefunc(tBase, "Initialize", function()
                local d = MDQ.InitDB()
                if d.enabled ~= false and d.hideBlizzardTracker ~= false then
                    MDQ.SuppressBlizzardTracker()
                end
            end)
        end
    end
end

function MDQ.ApplyThemePreset(presetId)
    local db = MDQ.InitDB()
    local T = MDQ.Theme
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
    if MDQ.RefreshTracker then MDQ.RefreshTracker() end
    if MDQ.RefreshSettings then MDQ.RefreshSettings() end
end

local evFrame = CreateFrame("Frame", "MyDruidQuestForeverEventFrame")
MDQ.eventFrame = evFrame
for _, ev in ipairs({
    "ADDON_LOADED",
    "PLAYER_LOGIN",
    "PLAYER_ENTERING_WORLD",
    "QUEST_LOG_UPDATE",
    "QUEST_WATCH_LIST_CHANGED",
    "ZONE_CHANGED_NEW_AREA",
    "ZONE_CHANGED",
    "PLAYER_REGEN_ENABLED",
}) do
    pcall(evFrame.RegisterEvent, evFrame, ev)
end

evFrame:SetScript("OnEvent", function(_, event, arg1)
    if event == "ADDON_LOADED" and arg1 == addonName then
        MDQ.InitDB()
    elseif event == "PLAYER_LOGIN" then
        MDQ.InitDB()
        MDQ.SuppressBlizzardTracker()
        if MDQ.EnsureMinimapButton then MDQ.EnsureMinimapButton() end
        if MDQ.InitTracker then MDQ.InitTracker() end
        if C_Timer and C_Timer.After then
            for _, delay in ipairs({ 0.5, 1.5, 3.5 }) do
                C_Timer.After(delay, function()
                    if not (InCombatLockdown and InCombatLockdown()) then
                        MDQ.SuppressBlizzardTracker()
                    end
                end)
            end
        end
        MDQ.PrintMsg("Трекер заданий загружен. Настройки: /mdq")
    elseif event == "PLAYER_REGEN_ENABLED" then
        if MDQ._pendingBlizzSync then
            MDQ._pendingBlizzSync = false
            MDQ.SuppressBlizzardTracker()
        end
        if MDQ.RefreshTracker then MDQ.RefreshTracker() end
    else
        if event == "PLAYER_ENTERING_WORLD" or event == "QUEST_LOG_UPDATE" then
            MDQ.SuppressBlizzardTracker()
        end
        if MDQ.RefreshTracker then MDQ.RefreshTracker() end
    end
end)

SLASH_MYDRUIDQUESTFOREVER1 = "/mdq"
SLASH_MYDRUIDQUESTFOREVER2 = "/druidquest"
SlashCmdList["MYDRUIDQUESTFOREVER"] = function(msg)
    local cmd = (msg or ""):match("^%s*(%S*)%s*$") or ""
    cmd = string.lower(cmd)
    if cmd == "lock" then
        local db = MDQ.InitDB()
        db.locked = not (db.locked == true)
        if MDQ.RefreshTracker then MDQ.RefreshTracker() end
        MDQ.PrintMsg(db.locked and "Трекер заданий закреплён." or "Трекер заданий разблокирован.")
    elseif cmd == "reset" then
        local db = MDQ.InitDB()
        db._userMoved = nil
        db.point = { "TOPRIGHT", "Minimap", "BOTTOMRIGHT", 0, -28 }
        db.width, db.height = 316, 460
        db.settingsPoint = nil
        if MDQ.RefreshTracker then MDQ.RefreshTracker() end
        MDQ.PrintMsg("Позиция трекера заданий сброшена.")
    else
        if MDQ.ToggleSettings then MDQ.ToggleSettings() end
    end
end

_G.MyDruidQuestForeverAPI = {
    ToggleSettings   = function() return MDQ.ToggleSettings and MDQ.ToggleSettings() end,
    Refresh          = function() return MDQ.RefreshTracker and MDQ.RefreshTracker() end,
    ApplyThemePreset = function(id) return MDQ.ApplyThemePreset(id) end,
}
