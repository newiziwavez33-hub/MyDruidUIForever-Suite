local _, MDQ = ...

local Theme = MDQ.Theme
local trackerFrame, scrollFrame, scrollChild, scrollBar
local rowPool = {}
local activeRows = {}

local function AcquireRow(parent)
    local row = table.remove(rowPool)
    if not row then
        row = CreateFrame("Button", nil, parent, Theme.BACKDROP_TEMPLATE)
        row:RegisterForClicks("LeftButtonUp", "RightButtonUp")

        local hl = row:CreateTexture(nil, "HIGHLIGHT")
        hl:SetAllPoints(row)
        hl:SetTexture(Theme.TEX_WHITE)
        hl:SetVertexColor(1, 1, 1, 0.06)

        local accentBar = row:CreateTexture(nil, "OVERLAY")
        accentBar:SetWidth(3)
        accentBar:SetPoint("TOPLEFT", 1, -1)
        accentBar:SetPoint("BOTTOMLEFT", 1, 1)
        accentBar:SetTexture(Theme.TEX_WHITE)
        accentBar:Hide()
        row.accentBar = accentBar

        local chev = row:CreateTexture(nil, "ARTWORK")
        chev:SetSize(10, 10)
        chev:SetTexture(MDQ.MEDIA.chevron or Theme.TEX_WHITE)
        chev:Hide()
        row.chev = chev

        local title = row:CreateFontString(nil, "OVERLAY")
        Theme.ApplyFont(title, "bold", 11.5)
        title:SetJustifyH("LEFT")
        if title.SetWordWrap then title:SetWordWrap(true) end
        row.title = title

        local badge = row:CreateFontString(nil, "OVERLAY")
        Theme.ApplyFont(badge, "bold", 10)
        badge:SetJustifyH("RIGHT")
        row.badge = badge

        local itemBtn = CreateFrame("Button", nil, row, Theme.BACKDROP_TEMPLATE)
        itemBtn:SetSize(22, 22)
        Theme.ApplyBackdrop(itemBtn, 0.04, 0.05, 0.08, 0.9, 0.86, 0.65, 0.50, 0.65, 1)
        local itemIcon = itemBtn:CreateTexture(nil, "ARTWORK")
        itemIcon:SetPoint("TOPLEFT", 2, -2)
        itemIcon:SetPoint("BOTTOMRIGHT", -2, 2)
        if itemIcon.SetTexCoord then itemIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92) end
        itemBtn:Hide()
        row.itemBtn = itemBtn
        row.itemIcon = itemIcon

        row.objLines = {}
    else
        row:SetParent(parent)
    end
    row:Show()
    return row
end

local function ReleaseAllRows()
    for i = #activeRows, 1, -1 do
        local r = table.remove(activeRows, i)
        r._quest = nil
        r._zone = nil
        if r.accentBar then r.accentBar:Hide() end
        if r.chev then r.chev:Hide() end
        if r.itemBtn then
            r.itemBtn:SetScript("OnClick", nil)
            r.itemBtn:SetScript("OnEnter", nil)
            r.itemBtn:SetScript("OnLeave", nil)
            r.itemBtn:Hide()
        end
        for _, ol in ipairs(r.objLines or {}) do
            if ol.dot then ol.dot:Hide() end
            ol.txt:Hide()
            if ol.barBg then ol.barBg:Hide() end
            if ol.barFill then ol.barFill:Hide() end
        end
        r:SetScript("OnClick", nil)
        r:SetScript("OnEnter", nil)
        r:SetScript("OnLeave", nil)
        r:Hide()
        r:ClearAllPoints()
        table.insert(rowPool, r)
    end
end

local function EnsureObjectiveLine(row, idx)
    local ol = row.objLines[idx]
    if not ol then
        local dot = row:CreateTexture(nil, "ARTWORK")
        dot:SetSize(5, 5)
        dot:SetTexture(Theme.TEX_WHITE)

        local txt = row:CreateFontString(nil, "OVERLAY")
        Theme.ApplyFont(txt, "regular", 10.5)
        txt:SetJustifyH("LEFT")
        if txt.SetWordWrap then txt:SetWordWrap(true) end

        local barBg = row:CreateTexture(nil, "BACKGROUND")
        barBg:SetTexture(Theme.TEX_WHITE)
        barBg:SetVertexColor(0.02, 0.03, 0.05, 0.85)
        barBg:SetHeight(3)

        local barFill = row:CreateTexture(nil, "ARTWORK")
        barFill:SetTexture(Theme.TEX_WHITE)
        barFill:SetHeight(3)

        ol = { dot = dot, txt = txt, barBg = barBg, barFill = barFill }
        row.objLines[idx] = ol
    end
    return ol
end

local function GetQuestDiffColor(level)
    if GetQuestDifficultyColor and level and level > 0 then
        local ok, col = pcall(GetQuestDifficultyColor, level)
        if ok and type(col) == "table" and col.r then
            return col.r, col.g, col.b
        end
    end
    return 1.0, 0.82, 0.20
end

local function OpenQuestInLog(q)
    if not q then return end
    if QuestMapFrame_OpenToQuestDetails and q.questID then
        pcall(QuestMapFrame_OpenToQuestDetails, q.questID)
    elseif QuestLogPopupDetailFrame_Show and q.logIndex then
        pcall(QuestLogPopupDetailFrame_Show, q.logIndex)
    elseif SelectQuestLogEntry and q.logIndex then
        pcall(SelectQuestLogEntry, q.logIndex)
        if ShowUIPanel and _G.QuestLogFrame then
            pcall(ShowUIPanel, _G.QuestLogFrame)
        end
    end
end

local function SyncScrollBarRange(totalContentH, visibleH)
    if not scrollFrame or not scrollBar then return end
    local maxRange = math.max(0, totalContentH - visibleH)
    if scrollBar.SetMinMaxValues then
        scrollBar:SetMinMaxValues(0, maxRange)
    end
    local cur = (scrollFrame.GetVerticalScroll and scrollFrame:GetVerticalScroll()) or 0
    if cur > maxRange then cur = maxRange end
    if scrollFrame.SetVerticalScroll then scrollFrame:SetVerticalScroll(cur) end
    if scrollBar.SetValue then scrollBar:SetValue(cur) end
    if maxRange > 2 then
        scrollBar:Show()
    else
        scrollBar:Hide()
    end
end

local function CreateTrackerWindow()
    local db = MDQ.InitDB()
    local f = CreateFrame("Frame", "MyDruidQuestForeverTracker", UIParent, Theme.BACKDROP_TEMPLATE)
    f:SetSize(db.width or 304, db.height or 460)
    f:SetPoint(db.point[1], _G[db.point[2]] or UIParent, db.point[3], db.point[4] or 0, db.point[5] or 0)
    f:SetScale(db.scale or 1.0)
    f:SetFrameStrata("LOW")
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    if f.SetResizable then pcall(f.SetResizable, f, true) end
    if f.SetResizeBounds then
        pcall(f.SetResizeBounds, f, 240, 180, 520, 820)
    elseif f.SetMinResize and f.SetMaxResize then
        pcall(f.SetMinResize, f, 240, 180)
        pcall(f.SetMaxResize, f, 520, 820)
    end
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", function(self)
        local d = MDQ.InitDB()
        if not d.locked and not (InCombatLockdown and InCombatLockdown()) then
            self._dragging = true
            self:StartMoving()
        end
    end)
    f:SetScript("OnDragStop", function(self)
        if not self._dragging then return end
        self._dragging = false
        self:StopMovingOrSizing()
        -- сохраняем в якорях UIParent относительно текущего центра (точка отсчёта
        -- не зависит от миникарты и не «съезжает» при её перемещении)
        local cx, cy = self:GetCenter()
        local ux, uy = UIParent:GetCenter()
        local d = MDQ.InitDB()
        if cx and cy and ux and uy then
            d.point = { "CENTER", "UIParent", "CENTER", math.floor(cx - ux + 0.5), math.floor(cy - uy + 0.5) }
        else
            local p, _, rp, x, y = self:GetPoint()
            if type(p) == "string" and type(rp) == "string" then
                d.point = { p, "UIParent", rp, math.floor((x or 0) + 0.5), math.floor((y or 0) + 0.5) }
            end
        end
        d._userMoved = true
        self:ClearAllPoints()
        self:SetPoint(d.point[1], UIParent, d.point[3], d.point[4], d.point[5])
    end)

    -- Header bar
    local hdr = CreateFrame("Frame", nil, f, Theme.BACKDROP_TEMPLATE)
    hdr:SetHeight(30)
    hdr:SetPoint("TOPLEFT", 1, -1)
    hdr:SetPoint("TOPRIGHT", -1, -1)

    local dLeft = hdr:CreateTexture(nil, "BORDER")
    dLeft:SetPoint("TOPLEFT", hdr, "TOPLEFT", -18, 9)
    dLeft:SetPoint("BOTTOMLEFT", hdr, "BOTTOMLEFT", -18, -9)
    dLeft:SetWidth(42)
    dLeft:SetTexture(MDQ.MEDIA.druidLeft)
    f._druidLeft = dLeft

    local dRight = hdr:CreateTexture(nil, "BORDER")
    dRight:SetPoint("TOPRIGHT", hdr, "TOPRIGHT", 18, 9)
    dRight:SetPoint("BOTTOMRIGHT", hdr, "BOTTOMRIGHT", 18, -9)
    dRight:SetWidth(42)
    dRight:SetTexture(MDQ.MEDIA.druidRight)
    f._druidRight = dRight

    local dMid = hdr:CreateTexture(nil, "BORDER")
    dMid:SetPoint("TOPLEFT", dLeft, "TOPRIGHT", 0, 0)
    dMid:SetPoint("BOTTOMRIGHT", dRight, "BOTTOMLEFT", 0, 0)
    dMid:SetTexture(MDQ.MEDIA.druidMid)
    f._druidMid = dMid
    hdr:EnableMouse(true)
    hdr:RegisterForDrag("LeftButton")
    hdr:SetScript("OnDragStart", function()
        local d = MDQ.InitDB()
        if not d.locked and not (InCombatLockdown and InCombatLockdown()) then
            f._dragging = true
            f:StartMoving()
        end
    end)
    hdr:SetScript("OnDragStop", function()
        local fn = f:GetScript("OnDragStop")
        if fn then fn(f) end
    end)
    f.hdr = hdr

    local hIcon = hdr:CreateTexture(nil, "ARTWORK")
    hIcon:SetSize(16, 16)
    hIcon:SetPoint("LEFT", 8, 0)
    hIcon:SetTexture("Interface\\Icons\\INV_Misc_Book_09")
    if hIcon.SetTexCoord then hIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92) end

    local hTitle = hdr:CreateFontString(nil, "OVERLAY")
    Theme.ApplyFont(hTitle, "bold", 11.5)
    hTitle:SetPoint("LEFT", hIcon, "RIGHT", 6, 0)
    hTitle:SetText("Задания")
    f.hTitle = hTitle

    local function AttachTip(btn, title, line)
        if not btn or not btn.HookScript then return end
        btn:HookScript("OnEnter", function(self)
            if not GameTooltip then return end
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:AddLine(title, 0.86, 0.65, 0.50)
            if line then GameTooltip:AddLine(line, 0.88, 0.90, 0.95) end
            GameTooltip:Show()
        end)
        btn:HookScript("OnLeave", function()
            if GameTooltip then GameTooltip:Hide() end
        end)
    end

    local collapseBtn = Theme.CreatePillBtn(hdr, { width = 20, height = 18, text = "-", variant = "slate", fontSize = 11 }, function()
        local d = MDQ.InitDB()
        d.collapsed = not (d.collapsed == true)
        MDQ.RefreshTracker()
    end)
    collapseBtn:SetPoint("RIGHT", -5, 0)
    AttachTip(collapseBtn, "Свернуть / развернуть список")
    f.collapseBtn = collapseBtn

    local cfgBtn = Theme.CreatePillBtn(hdr, { width = 22, height = 18, text = "", variant = "bronze", fontSize = 10 }, function()
        if MDQ.ToggleSettings then MDQ.ToggleSettings() end
    end)
    cfgBtn:SetPoint("RIGHT", collapseBtn, "LEFT", -3, 0)
    local cfgIcon = cfgBtn:CreateTexture(nil, "ARTWORK")
    cfgIcon:SetSize(12, 12)
    cfgIcon:SetPoint("CENTER", 0, 0)
    cfgIcon:SetTexture(MDQ.MEDIA.settings or Theme.TEX_WHITE)
    cfgIcon:SetVertexColor(0.96, 0.86, 0.72, 1)
    AttachTip(cfgBtn, "Настройки трекера (/mdq)")
    f.cfgBtn = cfgBtn

    local filterBtn = Theme.CreatePillBtn(hdr, { width = 42, height = 18, text = "Все", variant = "slate", fontSize = 9.5 }, function()
        local d = MDQ.InitDB()
        d.showOnlyWatched = not (d.showOnlyWatched == true)
        MDQ.RefreshTracker()
    end)
    filterBtn:SetPoint("RIGHT", cfgBtn, "LEFT", -3, 0)
    AttachTip(filterBtn, "Фильтр отслеживания", "Переключение: Все задания / Только отслеживаемые")
    f.filterBtn = filterBtn

    local zoneBtn = Theme.CreatePillBtn(hdr, { width = 42, height = 18, text = "Зона", variant = "slate", fontSize = 9.5 }, function()
        local d = MDQ.InitDB()
        d.onlyCurrentZone = not (d.onlyCurrentZone == true)
        MDQ.RefreshTracker()
    end)
    zoneBtn:SetPoint("RIGHT", filterBtn, "LEFT", -3, 0)
    AttachTip(zoneBtn, "Фильтр по локации", "Показывать только задания текущей зоны")
    f.zoneBtn = zoneBtn

    hTitle:SetPoint("RIGHT", zoneBtn, "LEFT", -6, 0)
    hTitle:SetJustifyH("LEFT")
    if hTitle.SetWordWrap then hTitle:SetWordWrap(false) end

    -- Scroll body + vertical scrollbar
    scrollFrame = CreateFrame("ScrollFrame", "MyDruidQuestForeverScroll", f)
    if scrollFrame.SetClipsChildren then pcall(scrollFrame.SetClipsChildren, scrollFrame, true) end
    scrollFrame:SetPoint("TOPLEFT", hdr, "BOTTOMLEFT", 6, -5)
    scrollFrame:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -18, 14)
    scrollFrame:EnableMouseWheel(true)
    f.scrollFrame = scrollFrame

    scrollChild = CreateFrame("Frame", nil, scrollFrame)
    scrollChild:SetSize(280, 200)
    scrollFrame:SetScrollChild(scrollChild)
    f.scrollChild = scrollChild

    scrollBar = CreateFrame("Slider", "MyDruidQuestForeverScrollBar", f, Theme.BACKDROP_TEMPLATE)
    scrollBar:SetWidth(6)
    scrollBar:SetPoint("TOPRIGHT", hdr, "BOTTOMRIGHT", -5, -6)
    scrollBar:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -5, 16)
    if scrollBar.SetOrientation then scrollBar:SetOrientation("VERTICAL") end
    if scrollBar.SetMinMaxValues then scrollBar:SetMinMaxValues(0, 0) end
    if scrollBar.SetValueStep then scrollBar:SetValueStep(1) end
    if scrollBar.SetValue then scrollBar:SetValue(0) end
    Theme.ApplyBackdrop(scrollBar, 0.03, 0.04, 0.06, 0.85, 0.72, 0.78, 0.92, 0.16, 1)
    local thumb = scrollBar:CreateTexture(nil, "ARTWORK")
    thumb:SetSize(6, 36)
    thumb:SetTexture(Theme.TEX_WHITE)
    thumb:SetVertexColor(0.863, 0.655, 0.498, 0.85)
    if scrollBar.SetThumbTexture then scrollBar:SetThumbTexture(thumb) end
    scrollBar._thumb = thumb
    scrollBar:SetScript("OnValueChanged", function(_, val)
        if scrollFrame.SetVerticalScroll then
            scrollFrame:SetVerticalScroll(val or 0)
        end
    end)
    scrollFrame:SetScript("OnMouseWheel", function(self, delta)
        local cur = self:GetVerticalScroll() or 0
        local _, maxS = scrollBar:GetMinMaxValues()
        maxS = maxS or 0
        local nextS = math.max(0, math.min(maxS, cur - delta * 28))
        self:SetVerticalScroll(nextS)
        scrollBar:SetValue(nextS)
    end)
    f.scrollBar = scrollBar

    -- Resize grip
    local grip = CreateFrame("Button", nil, f)
    grip:SetSize(14, 14)
    grip:SetPoint("BOTTOMRIGHT", -3, 3)
    local gTex = grip:CreateTexture(nil, "OVERLAY")
    gTex:SetAllPoints()
    gTex:SetTexture(MDQ.MEDIA.resize or Theme.TEX_WHITE)
    gTex:SetVertexColor(0.863, 0.655, 0.498, 0.70)
    grip:SetScript("OnMouseDown", function()
        if MDQ.InitDB().locked ~= true and f.StartSizing then
            f:StartSizing("BOTTOMRIGHT")
        end
    end)
    grip:SetScript("OnMouseUp", function()
        if f.StopMovingOrSizing then f:StopMovingOrSizing() end
        local d = MDQ.InitDB()
        if f.GetWidth and f.GetHeight then
            d.width = math.floor(math.max(240, math.min(520, f:GetWidth() or 304)) + 0.5)
            d.height = math.floor(math.max(180, math.min(820, f:GetHeight() or 460)) + 0.5)
        end
        -- сохраняем и позицию: после StartSizing окно могло прилипнуть к новому якорю
        local cx, cy = f:GetCenter()
        local ux, uy = UIParent:GetCenter()
        if cx and cy and ux and uy then
            d.point = { "CENTER", "UIParent", "CENTER", math.floor(cx - ux + 0.5), math.floor(cy - uy + 0.5) }
            d._userMoved = true
        end
        MDQ.RefreshTracker()
    end)
    f.grip = grip

    trackerFrame = f
    MDQ.trackerFrame = f
    return f
end

function MDQ.RefreshTracker()
    local db = MDQ.InitDB()
    if not trackerFrame then
        CreateTrackerWindow()
    end

    if db.enabled == false then
        trackerFrame:Hide()
        return
    end

    local preset = (Theme.PRESETS and Theme.PRESETS[db.themePreset or "obsidian"]) or Theme.PRESETS.obsidian
    local bg = preset.bg
    local edge = preset.edge
    local acc = preset.accent
    local alpha = db.bgAlpha or 0.88

    Theme.ApplyBackdrop(trackerFrame, bg[1], bg[2], bg[3], alpha, edge[1], edge[2], edge[3], 0.85, 1)
    Theme.ApplyBackdrop(trackerFrame.hdr, bg[1] * 1.2, bg[2] * 1.2, bg[3] * 1.2, math.min(0.98, alpha + 0.08), edge[1], edge[2], edge[3], 0.55, 1)
    if trackerFrame._druidLeft and trackerFrame._druidMid and trackerFrame._druidRight then
        local r, g, b = 0.72 + edge[1] * 0.28, 0.72 + edge[2] * 0.28, 0.72 + edge[3] * 0.28
        trackerFrame._druidLeft:SetVertexColor(r, g, b, 0.98)
        trackerFrame._druidMid:SetVertexColor(r, g, b, 0.98)
        trackerFrame._druidRight:SetVertexColor(r, g, b, 0.98)
    end
    trackerFrame.hTitle:SetTextColor(acc[1], acc[2], acc[3], 1)
    if scrollBar and scrollBar._thumb then
        scrollBar._thumb:SetVertexColor(edge[1], edge[2], edge[3], 0.88)
    end

    -- SetScale пересчитывает всё поддерево окна; при неизменном масштабе
    -- повторный вызов — чистая потеря кадров.
    local sc = db.scale or 1.0
    if trackerFrame._scale ~= sc then
        trackerFrame._scale = sc
        trackerFrame:SetScale(sc)
    end
    local pt = db.point
    if type(pt) ~= "table" or type(pt[1]) ~= "string" then
        pt = { "TOPRIGHT", "Minimap", "BOTTOMRIGHT", 0, -28 }
        db.point = pt
    end
    -- RefreshTracker вызывается на каждое QUEST_LOG_UPDATE (а в бою их много).
    -- Перестановка якоря — сброс/пересчёт всего окна, поэтому применяем её
    -- только когда точка действительно изменилась.
    local ptKey = table.concat({ tostring(pt[1]), tostring(pt[2]), tostring(pt[3]),
                                 tostring(pt[4] or 0), tostring(pt[5] or 0) }, "|")
    if trackerFrame._ptKey ~= ptKey then
        trackerFrame._ptKey = ptKey
        trackerFrame:ClearAllPoints()
        trackerFrame:SetPoint(pt[1], _G[pt[2]] or UIParent, pt[3] or pt[1], pt[4] or 0, pt[5] or 0)
    end

    if db.locked then
        trackerFrame.grip:Hide()
    else
        trackerFrame.grip:Show()
    end

    trackerFrame.filterBtn:SetPillText(db.showOnlyWatched and "Отсл." or "Все")
    trackerFrame.filterBtn:SetVariant(db.showOnlyWatched and "amber" or "slate")
    if trackerFrame.zoneBtn then
        trackerFrame.zoneBtn:SetVariant(db.onlyCurrentZone and "emerald" or "slate")
    end

    local zones, totalActive, maxQuests = MDQ.CollectQuests()
    local readyCount = 0
    for _, zg in ipairs(zones) do
        for _, q in ipairs(zg.quests) do
            if q.isComplete then readyCount = readyCount + 1 end
        end
    end
    local readySuffix = (readyCount > 0) and string.format(" |cff38c77a(%d гтв)|r", readyCount) or ""
    trackerFrame.hTitle:SetText(string.format("Задания: %d/%d%s", totalActive or 0, maxQuests or 40, readySuffix))

    if db.collapsed then
        trackerFrame.collapseBtn:SetPillText("+")
        scrollFrame:Hide()
        if scrollBar then scrollBar:Hide() end
        trackerFrame:SetSize(db.width or 316, 30)
        trackerFrame.grip:Hide()
        trackerFrame:Show()
        return
    end

    trackerFrame.collapseBtn:SetPillText("-")
    scrollFrame:Show()

    local tw = math.max(260, db.width or 316)
    local maxH = math.max(180, db.height or 460)
    local contentW = tw - 26
    scrollChild:SetWidth(contentW)

    ReleaseAllRows()
    local y = -2

    if #zones == 0 then
        local emptyRow = AcquireRow(scrollChild)
        emptyRow:SetSize(contentW, 48)
        emptyRow:SetPoint("TOPLEFT", 0, y)
        Theme.ApplyBackdrop(emptyRow, 0.04, 0.05, 0.08, 0.65, edge[1], edge[2], edge[3], 0.25, 1)
        emptyRow.title:ClearAllPoints()
        emptyRow.title:SetPoint("CENTER", 0, 6)
        local hasFilter = db.showOnlyWatched or db.onlyCurrentZone
        emptyRow.title:SetText(db.onlyCurrentZone and "Нет заданий в текущей зоне" or (db.showOnlyWatched and "Нет отслеживаемых заданий" or "Журнал заданий пуст"))
        emptyRow.title:SetTextColor(0.84, 0.88, 0.96, 0.90)
        emptyRow.badge:ClearAllPoints()
        emptyRow.badge:SetPoint("CENTER", 0, -10)
        emptyRow.badge:SetText(hasFilter and "|cffdca77fНажмите, чтобы показать все задания|r" or "")
        if hasFilter then
            emptyRow:SetScript("OnClick", function()
                db.showOnlyWatched = false
                db.onlyCurrentZone = false
                MDQ.RefreshTracker()
            end)
        end
        table.insert(activeRows, emptyRow)
        y = y - 52
    else
        for _, zg in ipairs(zones) do
            local zCollapsed = (db.collapsedZones[zg.zone] == true)
            if db.showZoneHeaders ~= false then
                local zRow = AcquireRow(scrollChild)
                zRow:SetSize(contentW, 22)
                zRow:SetPoint("TOPLEFT", 0, y)
                Theme.ApplyBackdrop(zRow, bg[1] * 1.4, bg[2] * 1.4, bg[3] * 1.4, 0.85, edge[1], edge[2], edge[3], zg.isCurrent and 0.65 or 0.25, 1)
                if zRow.accentBar then
                    if zg.isCurrent then
                        zRow.accentBar:SetVertexColor(acc[1], acc[2], acc[3], 0.95)
                        zRow.accentBar:Show()
                    else
                        zRow.accentBar:Hide()
                    end
                end

                zRow.chev:ClearAllPoints()
                zRow.chev:SetPoint("LEFT", 7, 0)
                if zRow.chev.SetRotation then
                    zRow.chev:SetRotation(zCollapsed and (-math.pi / 2) or 0)
                end
                zRow.chev:SetVertexColor(edge[1], edge[2], edge[3], 0.95)
                zRow.chev:Show()

                zRow.title:ClearAllPoints()
                zRow.title:SetPoint("LEFT", zRow.chev, "RIGHT", 6, 0)
                zRow.title:SetPoint("RIGHT", -38, 0)
                Theme.ApplyFont(zRow.title, "bold", 10.5)
                zRow.title:SetText(zg.zone)
                if zg.isCurrent then
                    zRow.title:SetTextColor(acc[1], acc[2], acc[3], 1)
                else
                    zRow.title:SetTextColor(0.84, 0.88, 0.96, 0.95)
                end
                zRow.badge:ClearAllPoints()
                zRow.badge:SetPoint("RIGHT", -8, 0)
                zRow.badge:SetText(tostring(#zg.quests))
                zRow.badge:SetTextColor(edge[1], edge[2], edge[3], 0.90)
                zRow._zone = zg.zone
                zRow:SetScript("OnClick", function(self, btn)
                    if btn == "RightButton" then
                        local targetState = not (db.collapsedZones[self._zone] == true)
                        for _, zgrp in ipairs(zones) do
                            db.collapsedZones[zgrp.zone] = targetState
                        end
                    else
                        db.collapsedZones[self._zone] = not (db.collapsedZones[self._zone] == true)
                    end
                    MDQ.RefreshTracker()
                end)
                zRow:SetScript("OnEnter", function(self)
                    if not GameTooltip then return end
                    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
                    GameTooltip:AddLine(self._zone or "", acc[1], acc[2], acc[3])
                    GameTooltip:AddLine("ЛКМ: Свернуть/развернуть зону | ПКМ: Все зоны", 0.65, 0.72, 0.82)
                    GameTooltip:Show()
                end)
                zRow:SetScript("OnLeave", function()
                    if GameTooltip then GameTooltip:Hide() end
                end)
                table.insert(activeRows, zRow)
                y = y - 25
            end

            if not zCollapsed or db.showZoneHeaders == false then
                for _, q in ipairs(zg.quests) do
                    local qRow = AcquireRow(scrollChild)
                    qRow._quest = q
                    local dr, dg, dbb = GetQuestDiffColor(q.level)
                    local bCol = q.isComplete and Theme.PALETTE.emerald or (q.isFailed and Theme.PALETTE.crimson or edge)
                    Theme.ApplyBackdrop(qRow, 0.04, 0.05, 0.085, 0.78, bCol[1], bCol[2], bCol[3], q.isComplete and 0.65 or 0.24, 1)
                    if qRow.accentBar then
                        if q.isComplete then
                            qRow.accentBar:SetVertexColor(0.22, 0.86, 0.48, 0.95)
                            qRow.accentBar:Show()
                        elseif q.isFailed then
                            qRow.accentBar:SetVertexColor(0.92, 0.30, 0.34, 0.95)
                            qRow.accentBar:Show()
                        else
                            qRow.accentBar:Hide()
                        end
                    end

                    local leftPad = 8
                    if q.itemIcon and qRow.itemBtn then
                        qRow.itemBtn:ClearAllPoints()
                        qRow.itemBtn:SetPoint("TOPLEFT", 7, -6)
                        qRow.itemIcon:SetTexture(q.itemIcon)
                        qRow.itemBtn:Show()
                        qRow.itemBtn:SetScript("OnClick", function()
                            if q.itemLink and UseItemByName and not (InCombatLockdown and InCombatLockdown()) then
                                pcall(UseItemByName, q.itemLink)
                            end
                        end)
                        qRow.itemBtn:SetScript("OnEnter", function(self)
                            if GameTooltip and q.itemLink and GameTooltip.SetHyperlink then
                                GameTooltip:SetOwner(self, "ANCHOR_LEFT")
                                pcall(GameTooltip.SetHyperlink, GameTooltip, q.itemLink)
                                GameTooltip:AddLine("ЛКМ: Использовать предмет задания", 0.32, 0.92, 0.56)
                                GameTooltip:Show()
                            end
                        end)
                        qRow.itemBtn:SetScript("OnLeave", function()
                            if GameTooltip then GameTooltip:Hide() end
                        end)
                        leftPad = 34
                    elseif qRow.itemBtn then
                        qRow.itemBtn:Hide()
                    end

                    local rightBadgePad = (q.isComplete or q.isFailed) and 58 or 10
                    local titleW = math.max(80, contentW - leftPad - rightBadgePad)
                    local lvlPrefix = (db.showLevel ~= false and q.level and q.level > 0) and string.format("[%d] ", q.level) or ""
                    local tagPrefix = q.tag and ("[" .. q.tag .. "] ") or ""
                    qRow.title:ClearAllPoints()
                    qRow.title:SetPoint("TOPLEFT", leftPad, -6)
                    qRow.title:SetWidth(titleW)
                    Theme.ApplyFont(qRow.title, "bold", 11)
                    qRow.title:SetText(lvlPrefix .. tagPrefix .. q.title)
                    if q.isComplete then
                        qRow.title:SetTextColor(0.32, 0.94, 0.56, 1)
                    elseif q.isFailed then
                        qRow.title:SetTextColor(0.96, 0.34, 0.36, 1)
                    else
                        qRow.title:SetTextColor(dr, dg, dbb, 1)
                    end

                    local titleH = (qRow.title.GetStringHeight and qRow.title:GetStringHeight()) or 14
                    if titleH < 14 then titleH = 14 end

                    qRow.badge:ClearAllPoints()
                    qRow.badge:SetPoint("TOPRIGHT", -8, -7)
                    if q.isComplete then
                        qRow.badge:SetText("Готово!")
                        qRow.badge:SetTextColor(0.28, 0.90, 0.52, 1)
                    elseif q.isFailed then
                        qRow.badge:SetText("Провал")
                        qRow.badge:SetTextColor(0.96, 0.34, 0.36, 1)
                    else
                        qRow.badge:SetText("")
                    end

                    local oy = -(6 + titleH + 5)
                    local objW = math.max(80, contentW - leftPad - 18)
                    for idx, o in ipairs(q.objectives or {}) do
                        local ol = EnsureObjectiveLine(qRow, idx)
                        ol.dot:ClearAllPoints()
                        ol.dot:SetPoint("TOPLEFT", leftPad + 2, oy - 4)
                        if o.finished then
                            ol.dot:SetVertexColor(0.24, 0.88, 0.50, 1)
                        else
                            ol.dot:SetVertexColor(edge[1], edge[2], edge[3], 0.95)
                        end
                        ol.dot:Show()

                        ol.txt:ClearAllPoints()
                        ol.txt:SetPoint("TOPLEFT", leftPad + 11, oy)
                        ol.txt:SetWidth(objW)
                        ol.txt:SetText(o.text)
                        if o.finished then
                            ol.txt:SetTextColor(0.54, 0.92, 0.66, 0.95)
                        else
                            ol.txt:SetTextColor(0.90, 0.93, 0.98, 0.95)
                        end
                        ol.txt:Show()

                        local objH = (ol.txt.GetStringHeight and ol.txt:GetStringHeight()) or 13
                        if objH < 13 then objH = 13 end
                        oy = oy - objH - 3

                        if db.showProgressBars ~= false and o.tot and o.tot > 0 and o.cur then
                            local pct = math.max(0, math.min(1, o.cur / o.tot))
                            local barW = math.max(40, contentW - leftPad - 20)
                            ol.barBg:ClearAllPoints()
                            ol.barBg:SetPoint("TOPLEFT", leftPad + 11, oy)
                            ol.barBg:SetSize(barW, 3)
                            ol.barBg:Show()

                            ol.barFill:ClearAllPoints()
                            ol.barFill:SetPoint("TOPLEFT", ol.barBg, "TOPLEFT", 0, 0)
                            ol.barFill:SetSize(math.max(2, barW * pct), 3)
                            if o.finished or pct >= 1 then
                                ol.barFill:SetVertexColor(0.24, 0.84, 0.50, 0.95)
                            else
                                ol.barFill:SetVertexColor(edge[1], edge[2], edge[3], 0.92)
                            end
                            ol.barFill:Show()
                            oy = oy - 6
                        else
                            ol.barBg:Hide()
                            ol.barFill:Hide()
                        end
                    end

                    local cardH = math.max(30, -oy + 6)
                    qRow:SetSize(contentW, cardH)
                    qRow:SetPoint("TOPLEFT", 0, y)

                    qRow:SetScript("OnClick", function(self, btn)
                        local qq = self._quest
                        if not qq then return end
                        if btn == "RightButton" or (IsShiftKeyDown and IsShiftKeyDown()) then
                            if C_QuestLog and C_QuestLog.AddQuestWatch and C_QuestLog.RemoveQuestWatch and C_QuestLog.GetQuestWatchType then
                                local watched = C_QuestLog.GetQuestWatchType(qq.questID)
                                if watched then C_QuestLog.RemoveQuestWatch(qq.questID) else C_QuestLog.AddQuestWatch(qq.questID) end
                            elseif IsQuestWatched and AddQuestWatch and RemoveQuestWatch and qq.logIndex then
                                if IsQuestWatched(qq.logIndex) then RemoveQuestWatch(qq.logIndex) else AddQuestWatch(qq.logIndex) end
                            end
                            MDQ.RefreshTracker()
                        else
                            OpenQuestInLog(qq)
                        end
                    end)
                    qRow:SetScript("OnEnter", function(self)
                        local qq = self._quest
                        if not qq or not GameTooltip then return end
                        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
                        GameTooltip:AddLine(qq.title, acc[1], acc[2], acc[3])
                        for _, oo in ipairs(qq.objectives or {}) do
                            if oo.finished then
                                GameTooltip:AddLine("[Готово] " .. oo.text, 0.32, 0.92, 0.56)
                            else
                                GameTooltip:AddLine("- " .. oo.text, 0.92, 0.94, 0.98)
                            end
                        end
                        GameTooltip:AddLine("ЛКМ: Открыть в журнале | ПКМ / Shift+ЛКМ: Отслеживание", 0.65, 0.72, 0.82)
                        GameTooltip:Show()
                    end)
                    qRow:SetScript("OnLeave", function()
                        if GameTooltip then GameTooltip:Hide() end
                    end)

                    table.insert(activeRows, qRow)
                    y = y - (cardH + 4)
                end
            end
        end
    end

    local totalContentH = math.max(40, -y + 4)
    scrollChild:SetHeight(totalContentH)
    local finalH = math.min(maxH, math.max(120, totalContentH + 46))
    trackerFrame:SetSize(tw, finalH)
    SyncScrollBarRange(totalContentH, math.max(40, finalH - 46))
    trackerFrame:Show()
end

function MDQ.InitTracker()
    if not trackerFrame then
        CreateTrackerWindow()
    end
    MDQ.RefreshTracker()
end
