local _, MDU = ...

local Theme = MDU.Theme
local currentTab = "ADDONS"
local tabButtons = {}
local tabPages = {}
local addonRows = {}

local function CreateLabel(parent, text, size, color, weight)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    Theme.ApplyFont(fs, weight or "regular", size or 11.5)
    if color then
        fs:SetTextColor(color[1] or color.r or 1, color[2] or color.g or 1, color[3] or color.b or 1, color[4] or color.a or 1)
    else
        fs:SetTextColor(0.95, 0.96, 0.99, 1)
    end
    fs:SetText(text or "")
    return fs
end

local function CreateScrollArea(page)
    if page.SetClipsChildren then pcall(page.SetClipsChildren, page, true) end

    local sf = CreateFrame("ScrollFrame", nil, page)
    sf:SetPoint("TOPLEFT", 2, -2)
    sf:SetPoint("BOTTOMRIGHT", -16, 2)
    sf:EnableMouseWheel(true)

    local child = CreateFrame("Frame", nil, sf)
    child:SetSize(440, 400)
    sf:SetScrollChild(child)

    local sb = CreateFrame("Slider", nil, page, Theme.BACKDROP_TEMPLATE)
    sb:SetWidth(8)
    sb:SetPoint("TOPRIGHT", page, "TOPRIGHT", -5, -8)
    sb:SetPoint("BOTTOMRIGHT", page, "BOTTOMRIGHT", -5, 8)
    sb:SetOrientation("VERTICAL")
    sb:SetMinMaxValues(0, 0)
    sb:SetValueStep(18)
    sb:SetValue(0)
    Theme.ApplyBackdrop(sb, 0.04, 0.05, 0.08, 0.85, 0.72, 0.78, 0.92, 0.16, 1)

    local thumb = sb:CreateTexture(nil, "OVERLAY")
    thumb:SetSize(6, 36)
    thumb:SetTexture(Theme.TEX_WHITE)
    thumb:SetVertexColor(0.863, 0.655, 0.498, 0.78)
    sb:SetThumbTexture(thumb)

    sb:SetScript("OnValueChanged", function(_, val)
        if sf.SetVerticalScroll then sf:SetVerticalScroll(val) end
    end)

    sf:SetScript("OnMouseWheel", function(_, delta)
        local minV, maxV = sb:GetMinMaxValues()
        minV = minV or 0
        maxV = maxV or 0
        if maxV <= 0 then return end
        local cur = sb:GetValue() or 0
        local step = 36
        local nxt = math.max(minV, math.min(maxV, cur - delta * step))
        sb:SetValue(nxt)
    end)

    page._scrollFrame = sf
    page._scrollChild = child
    page._scrollBar = sb
    page.SyncScroll = function()
        local ch = (child.GetHeight and child:GetHeight()) or 0
        local vh = (sf.GetHeight and sf:GetHeight()) or 0
        local maxS = math.max(0, ch - vh)
        sb:SetMinMaxValues(0, maxS)
        local cur = sb:GetValue() or 0
        if cur > maxS then sb:SetValue(maxS) end
        if maxS > 2 then
            sb:Show()
            sf:SetPoint("BOTTOMRIGHT", -16, 2)
        else
            sb:Hide()
            sf:SetPoint("BOTTOMRIGHT", -2, 2)
        end
    end
    return child
end

local function LayoutAddonsPage(page, availW)
    if not page or not page._scrollChild then return end
    local child = page._scrollChild
    local cw = math.max(300, (availW or 480) - 20)
    child:SetWidth(cw)

    local y = -12
    local compactBtns = (cw < 460)
    local btnW = compactBtns and 76 or 88
    local btnRightPad = compactBtns and -172 or -196
    for _, row in ipairs(addonRows) do
        local card = row.card
        card:ClearAllPoints()
        card:SetPoint("TOPLEFT", 12, y)
        card:SetPoint("TOPRIGHT", -12, y)

        if row.toggleBtn then row.toggleBtn:SetWidth(btnW) end
        if row.cfgBtn then
            row.cfgBtn:SetWidth(btnW)
            row.cfgBtn:ClearAllPoints()
            row.cfgBtn:SetPoint("TOPRIGHT", -(btnW + 18), -13)
        end
        if row.extraBtn then
            row.extraBtn:SetWidth(btnW)
            row.extraBtn:ClearAllPoints()
            row.extraBtn:SetPoint("BOTTOMRIGHT", -(btnW + 18), 10)
        end
        if row.panelBtn then row.panelBtn:SetWidth(btnW) end

        if row.statusLbl and row.titleLbl and row.cfgBtn then
            row.statusLbl:ClearAllPoints()
            if compactBtns then
                row.statusLbl:SetPoint("TOPLEFT", row.titleLbl, "BOTTOMLEFT", 0, -2)
                row.statusLbl:SetPoint("RIGHT", row.cfgBtn, "LEFT", -6, 0)
                row.descLbl:ClearAllPoints()
                row.descLbl:SetPoint("TOPLEFT", row.statusLbl, "BOTTOMLEFT", 0, -3)
                row.descLbl:SetPoint("RIGHT", card, "RIGHT", btnRightPad, 0)
            else
                row.statusLbl:SetPoint("LEFT", row.titleLbl, "RIGHT", 8, 0)
                row.statusLbl:SetPoint("RIGHT", row.cfgBtn, "LEFT", -8, 0)
                row.descLbl:ClearAllPoints()
                row.descLbl:SetPoint("TOPLEFT", row.titleLbl, "BOTTOMLEFT", 0, -4)
                row.descLbl:SetPoint("RIGHT", card, "RIGHT", btnRightPad, 0)
            end
        end

        row.descLbl:SetWidth(math.max(120, cw + btnRightPad - 18))
        local descH = (row.descLbl.GetStringHeight and row.descLbl:GetStringHeight()) or 26
        local baseH = compactBtns and 58 or 44
        local cardH = math.max(76, baseH + descH)
        card:SetHeight(cardH)
        y = y - (cardH + 8)
    end

    if page._hintBox then
        page._hintBox:ClearAllPoints()
        page._hintBox:SetPoint("TOPLEFT", 12, y - 2)
        page._hintBox:SetPoint("TOPRIGHT", -12, y - 2)
        if page._hintLbl then
            page._hintLbl:SetWidth(math.max(160, cw - 48))
        end
        local hh = (page._hintLbl and page._hintLbl.GetStringHeight and page._hintLbl:GetStringHeight()) or 36
        local boxH = math.max(52, hh + 20)
        page._hintBox:SetHeight(boxH)
        y = y - (boxH + 14)
    end

    child:SetHeight(math.max(200, -y))
    if page.SyncScroll then page.SyncScroll() end
end

local function LayoutSuitePage(page, availW)
    if not page or not page._scrollChild then return end
    local child = page._scrollChild
    local cw = math.max(300, (availW or 480) - 20)
    child:SetWidth(cw)

    local innerW = cw - 32
    local tCols = (innerW >= 430) and 3 or ((innerW >= 280) and 2 or 1)
    local aCols = (innerW >= 410) and 2 or 1
    local gap = 8
    local tColW = (tCols > 1) and math.floor((innerW - gap * (tCols - 1)) / tCols) or innerW
    local aColW = (aCols > 1) and math.floor((innerW - gap * (aCols - 1)) / aCols) or innerW

    local y = -16
    if page._sec1 then
        page._sec1:ClearAllPoints()
        page._sec1:SetPoint("TOPLEFT", 16, y)
        page._sec1:SetWidth(innerW)
        y = y - 26
    end

    if page._themeBtns then
        for i, btn in ipairs(page._themeBtns) do
            local col = (tCols > 1) and ((i - 1) % tCols) or 0
            local row = (tCols > 1) and math.floor((i - 1) / tCols) or (i - 1)
            btn:SetWidth(tColW)
            btn:ClearAllPoints()
            btn:SetPoint("TOPLEFT", 16 + col * (tColW + gap), y - row * 34)
        end
        local totalRows = math.ceil(#page._themeBtns / tCols)
        y = y - totalRows * 34 - 14
    end

    if page._sec2 then
        page._sec2:ClearAllPoints()
        page._sec2:SetPoint("TOPLEFT", 16, y)
        page._sec2:SetWidth(innerW)
        y = y - 26
    end

    if page._actionBtns then
        for i, btn in ipairs(page._actionBtns) do
            local col = (aCols > 1) and ((i - 1) % aCols) or 0
            local row = (aCols > 1) and math.floor((i - 1) / aCols) or (i - 1)
            btn:SetWidth(aColW)
            btn:ClearAllPoints()
            btn:SetPoint("TOPLEFT", 16 + col * (aColW + gap), y - row * 34)
        end
        local totalRows = math.ceil(#page._actionBtns / aCols)
        y = y - totalRows * 34 - 16
    end

    child:SetHeight(math.max(200, -y))
    if page.SyncScroll then page.SyncScroll() end
end

local function UpdateFooterReloadLabel(f)
    if not f or not f._reloadFooterBtn then return end
    if MDU.needsReload then
        f._reloadFooterBtn:SetVariant("amber")
        f._reloadFooterBtn:SetAdaptiveText("Перезагрузить (/reload)!", "Reload (/reload)!", 168)
    else
        f._reloadFooterBtn:SetVariant("emerald")
        f._reloadFooterBtn:SetAdaptiveText("Перезагрузить (/reload)", "Reload UI", 168)
    end
end

local function LayoutMainWindow(f)
    if not f or not f._sb then return end
    local w = (f.GetWidth and f:GetWidth()) or 720
    local h = (f.GetHeight and f:GetHeight()) or 520

    local sbW = math.floor(w * 0.2291 + 0.5)
    sbW = math.max(154, math.min(220, sbW))
    f._sb:SetWidth(sbW)

    if f._catArt then
        local artSz = math.max(64, math.min(124, sbW - 28, math.floor(h * 0.22)))
        f._catArt:SetSize(artSz, artSz)
    end

    local compact = (h < 500)
    local btnH = compact and 24 or 28
    local btnGap = compact and 4 or 6
    local prevAnchor = f._sbTitle2
    for i, t in ipairs(MDU._TABS or {}) do
        local b = tabButtons[t.key]
        if b then
            b:SetWidth(sbW - 24)
            b:SetHeight(btnH)
            b:ClearAllPoints()
            if i == 1 and prevAnchor then
                b:SetPoint("TOPLEFT", f._sb, "TOPLEFT", 12, -((f._catArt and f._catArt:GetHeight() or 100) + (compact and 44 or 52)))
            elseif prevAnchor then
                b:SetPoint("TOPLEFT", prevAnchor, "BOTTOMLEFT", 0, -btnGap)
            end
            prevAnchor = b
        end
    end

    if f._reloadFooterBtn then
        f._reloadFooterBtn:SetWidth(sbW - 24)
        f._reloadFooterBtn:SetHeight(btnH)
        UpdateFooterReloadLabel(f)
    end

    if f._content then
        local subH = (f._hdrSub and f._hdrSub.GetStringHeight and f._hdrSub:GetStringHeight()) or 14
        local topOff = math.max(58, 42 + subH)
        f._content:ClearAllPoints()
        f._content:SetPoint("TOPLEFT", f._sb, "TOPRIGHT", 16, -topOff)
        f._content:SetPoint("BOTTOMRIGHT", -16, 16)

        local availW = math.max(300, w - sbW - 32)
        if tabPages["ADDONS"] then LayoutAddonsPage(tabPages["ADDONS"], availW) end
        if tabPages["SUITE"] then LayoutSuitePage(tabPages["SUITE"], availW) end
    end
end
MDU.LayoutMainWindow = LayoutMainWindow

local function BuildAddonsPage(page)
    local child = CreateScrollArea(page)
    for _, info in ipairs(MDU.MANAGED_ADDONS) do
        if not info.optional or MDU.IsAddOnInstalled(info.id) then
            local card = CreateFrame("Frame", nil, child, Theme.BACKDROP_TEMPLATE)
            card:SetHeight(74)
            Theme.ApplyTileSkin(card)

            local toggleBtn = Theme.CreatePillBtn(card, {
                width = 88, height = 26, text = "Вкл", variant = "emerald", fontSize = 10.5,
            }, function()
                local cur = MDU.IsAddOnEnabledSafe(info.id)
                MDU.SetAddOnEnabledSafe(info.id, not cur)
            end)
            toggleBtn:SetPoint("TOPRIGHT", -12, -12)

            local cfgBtn = Theme.CreatePillBtn(card, {
                width = 88, height = 24, text = "Настройки", variant = "bronze", fontSize = 10,
            }, function()
                if not info.openSettings or not info.openSettings() then
                    MDU.PrintMsg("Аддон «" .. info.title .. "» не загружен. Включите его и перезагрузите интерфейс.")
                end
            end)
            cfgBtn:SetPoint("TOPRIGHT", -106, -13)

            local extraBtn
            if info.openExtra then
                extraBtn = Theme.CreatePillBtn(card, {
                    width = 88, height = 22, text = info.extraLabel or "Открыть", variant = "slate", fontSize = 9.5,
                }, function()
                    if not info.openExtra() then
                        MDU.PrintMsg("Аддон «" .. info.title .. "» не загружен.")
                    end
                end)
                extraBtn:SetPoint("BOTTOMRIGHT", -106, 10)
            end

            local panelBtn
            if info.openPanel then
                panelBtn = Theme.CreatePillBtn(card, {
                    width = 88, height = 22, text = info.panelLabel or "Панель", variant = "bronze", fontSize = 9.5,
                }, function()
                    if not info.openPanel() then
                        MDU.PrintMsg("Аддон «" .. info.title .. "» не загружен.")
                    end
                end)
                panelBtn:SetPoint("BOTTOMRIGHT", -12, 10)
            end

            local titleLbl = CreateLabel(card, info.title, 13, Theme.PALETTE.amber, "bold")
            titleLbl:SetPoint("TOPLEFT", 12, -10)

            local statusLbl = CreateLabel(card, "", 10.5, Theme.PALETTE.textDim, "semibold")
            statusLbl:SetPoint("LEFT", titleLbl, "RIGHT", 8, 0)
            statusLbl:SetPoint("RIGHT", cfgBtn, "LEFT", -8, 0)
            statusLbl:SetJustifyH("LEFT")
            if statusLbl.SetWordWrap then statusLbl:SetWordWrap(false) end

            local descLbl = CreateLabel(card, info.desc, 10.5, Theme.PALETTE.textDim)
            descLbl:SetPoint("TOPLEFT", titleLbl, "BOTTOMLEFT", 0, -4)
            descLbl:SetPoint("RIGHT", card, "RIGHT", -202, 0)
            descLbl:SetJustifyH("LEFT")
            if descLbl.SetWordWrap then descLbl:SetWordWrap(true) end

            table.insert(addonRows, {
                info = info,
                card = card,
                titleLbl = titleLbl,
                statusLbl = statusLbl,
                descLbl = descLbl,
                toggleBtn = toggleBtn,
                cfgBtn = cfgBtn,
                extraBtn = extraBtn,
                panelBtn = panelBtn,
            })
        end
    end

    local hintBox = CreateFrame("Frame", nil, child, Theme.BACKDROP_TEMPLATE)
    hintBox:SetHeight(56)
    Theme.ApplyWellSkin(hintBox)
    page._hintBox = hintBox

    local hintLbl = CreateLabel(hintBox, "Изменение состояния Вкл/Выкл любого аддона вступает в силу после перезагрузки интерфейса (/reload).\nНажмите кнопку «Перезагрузить (/reload)» внизу левой панели или в шапке справа.", 10.5, Theme.PALETTE.textDim)
    hintLbl:SetPoint("TOPLEFT", 12, -10)
    hintLbl:SetPoint("BOTTOMRIGHT", -12, 10)
    hintLbl:SetJustifyH("LEFT")
    hintLbl:SetJustifyV("TOP")
    if hintLbl.SetWordWrap then hintLbl:SetWordWrap(true) end
    page._hintLbl = hintLbl
end

local function BuildSuitePage(page)
    local child = CreateScrollArea(page)

    local sec1 = CreateLabel(child, "Единая тема оформления всех аддонов сборки", 12.5, Theme.PALETTE.amber, "bold")
    sec1:SetJustifyH("LEFT")
    page._sec1 = sec1

    local themes = {
        { id = "feral_cat",       label = "Когтистый Хищник",  swatch = { 0.86, 0.65, 0.50 } },
        { id = "obsidian",        label = "Obsidian Amber",    swatch = { 0.96, 0.82, 0.56 } },
        { id = "emerald_dream",   label = "Изумрудный Сон",    swatch = { 0.24, 0.82, 0.54 } },
        { id = "moon_guardian",   label = "Страж Луны",        swatch = { 0.46, 0.68, 0.98 } },
        { id = "nordrassil_bark", label = "Древо Нордрассил",  swatch = { 0.88, 0.62, 0.18 } },
        { id = "sunwalker_grove", label = "Солнечная Роща",    swatch = { 0.98, 0.76, 0.24 } },
        { id = "frostmourne_ice", label = "Ледяная Корона",    swatch = { 0.28, 0.76, 0.98 } },
        { id = "blood_elf_ruby",  label = "Кровь Син'дорай",   swatch = { 0.86, 0.14, 0.24 } },
        { id = "fel_legion",      label = "Скверна Легиона",   swatch = { 0.36, 0.96, 0.18 } },
    }
    page._themeBtns = {}
    for _, th in ipairs(themes) do
        local btn = Theme.CreatePillBtn(child, {
            width = 150, height = 28, text = th.label, variant = "slate", fontSize = 10,
        }, function()
            MDU.ApplySuiteTheme(th.id)
        end)
        local sw = btn:CreateTexture(nil, "OVERLAY")
        sw:SetSize(4, 18)
        sw:SetPoint("LEFT", btn, "LEFT", 4, 0)
        sw:SetTexture(Theme.TEX_WHITE)
        sw:SetVertexColor(th.swatch[1], th.swatch[2], th.swatch[3], 1)
        if btn.label then
            btn.label:ClearAllPoints()
            btn.label:SetPoint("LEFT", 12, 0)
            btn.label:SetPoint("RIGHT", -6, 0)
        end
        btn._themeId = th.id
        table.insert(page._themeBtns, btn)
    end

    local sec2 = CreateLabel(child, "Общее управление панелями, миникартой и интерфейсом", 12.5, Theme.PALETTE.amber, "bold")
    sec2:SetJustifyH("LEFT")
    page._sec2 = sec2

    local unlockBtn = Theme.CreatePillBtn(child, {
        width = 220, height = 28, text = "Разблокировать все панели", variant = "bronze", fontSize = 10.5,
    }, function() MDU.SetAllUnlocked(true) end)

    local lockBtn = Theme.CreatePillBtn(child, {
        width = 220, height = 28, text = "Закрепить все панели", variant = "slate", fontSize = 10.5,
    }, function() MDU.SetAllUnlocked(false) end)

    local minimapToggleBtn = Theme.CreatePillBtn(child, {
        width = 220, height = 28, text = "Кнопки у миникарты: Скрыты", variant = "emerald", fontSize = 10.5,
    }, function() MDU.ToggleSuiteMinimapButtons() end)
    page._minimapToggleBtn = minimapToggleBtn

    local resetBtn = Theme.CreatePillBtn(child, {
        width = 220, height = 28, text = "Сбросить позиции окон", variant = "crimson", fontSize = 10.5,
    }, function() MDU.ResetAllPositions() end)

    page._actionBtns = { unlockBtn, lockBtn, minimapToggleBtn, resetBtn }
end

local TABS = {
    { key = "ADDONS", label = "АДДОНЫ СБОРКИ",  sub = "Включение/выключение аддонов MY Forever и быстрый доступ к настройкам", builder = BuildAddonsPage },
    { key = "SUITE",  label = "ТЕМА И ПАНЕЛИ",  sub = "Единая цветовая тема, фиксация панелей, миникарта и перезагрузка UI",   builder = BuildSuitePage },
}
MDU._TABS = TABS

local function SelectTab(key)
    currentTab = key
    for _, t in ipairs(TABS) do
        local btn = tabButtons[t.key]
        local page = tabPages[t.key]
        if t.key == key then
            if btn then btn:SetVariant("amber") end
            if btn and btn._indBar then btn._indBar:Show() end
            if MDU.mainFrame and MDU.mainFrame._hdrTitle then MDU.mainFrame._hdrTitle:SetText(t.label) end
            if MDU.mainFrame and MDU.mainFrame._hdrSub then MDU.mainFrame._hdrSub:SetText(t.sub) end
            if page then page:Show() end
        else
            if btn then btn:SetVariant("slate") end
            if btn and btn._indBar then btn._indBar:Hide() end
            if page then page:Hide() end
        end
    end
    if MDU.mainFrame then LayoutMainWindow(MDU.mainFrame) end
    if MDU.RefreshUI then MDU.RefreshUI() end
end

function MDU.RefreshUI()
    for _, row in ipairs(addonRows) do
        local installed = MDU.IsAddOnInstalled(row.info.id)
        local enabled = installed and MDU.IsAddOnEnabledSafe(row.info.id)
        local loaded = installed and MDU.IsAddOnLoadedSafe(row.info.id)
        if not installed then
            row.statusLbl:SetText("|cff9ca3af[Не установлен]|r")
            row.toggleBtn:SetPillText("Нет")
            row.toggleBtn:SetVariant("slate")
        elseif enabled and loaded then
            row.statusLbl:SetText("|cff38c77a[Включён | Загружен]|r")
            row.toggleBtn:SetPillText("Выключить")
            row.toggleBtn:SetVariant("crimson")
        elseif enabled then
            row.statusLbl:SetText("|cffdca77f[Включён | Нужен /reload]|r")
            row.toggleBtn:SetPillText("Выключить")
            row.toggleBtn:SetVariant("crimson")
        else
            row.statusLbl:SetText(loaded and "|cffdca77f[Отключён | Нужен /reload]|r" or "|cffef4444[Отключён]|r")
            row.toggleBtn:SetPillText("Включить")
            row.toggleBtn:SetVariant("emerald")
        end
    end
    local suitePage = tabPages["SUITE"]
    if suitePage and suitePage._themeBtns and MDU.db then
        for _, b in ipairs(suitePage._themeBtns) do
            b:SetVariant((b._themeId == MDU.db.suiteTheme) and "amber" or "slate")
        end
    end
    if suitePage and suitePage._minimapToggleBtn then
        local hidden = (MDU.InitDB().hideSuiteMinimapBtns ~= false)
        suitePage._minimapToggleBtn:SetPillText(hidden and "Кнопки у миникарты: Скрыты" or "Кнопки у миникарты: Показаны")
        suitePage._minimapToggleBtn:SetVariant(hidden and "emerald" or "slate")
    end
    local f = MDU.mainFrame
    UpdateFooterReloadLabel(f)
    if f and f._hdrReloadBtn then
        if MDU.needsReload then
            f._hdrReloadBtn:SetVariant("amber")
            f._hdrReloadBtn:SetPillText("Применить (/reload)")
        else
            f._hdrReloadBtn:SetVariant("bronze")
            f._hdrReloadBtn:SetPillText("Перезагрузить UI")
        end
    end
end

local function CreateMainWindow()
    local db = MDU.InitDB()
    local f = CreateFrame("Frame", "MyDruidUIForeverFrame", UIParent, Theme.BACKDROP_TEMPLATE)
    local sSz = type(db.settingsSize) == "table" and db.settingsSize or nil
    local w = (sSz and tonumber(sSz[1])) or 720
    local h = (sSz and tonumber(sSz[2])) or 520
    f:SetSize(math.max(600, math.min(1040, w)), math.max(420, math.min(780, h)))

    local sPt = type(db.settingsPoint) == "table" and type(db.settingsPoint[1]) == "string" and db.settingsPoint or nil
    if sPt then
        f:SetPoint(sPt[1], _G[sPt[2]] or UIParent, sPt[3] or sPt[1], tonumber(sPt[4]) or 0, tonumber(sPt[5]) or 0)
    else
        f:SetPoint("CENTER", UIParent, "CENTER", 0, 10)
    end

    f:SetFrameStrata("DIALOG")
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    if f.SetResizable then pcall(f.SetResizable, f, true) end
    if f.SetResizeBounds then
        pcall(f.SetResizeBounds, f, 600, 420, 1040, 780)
    elseif f.SetMinResize and f.SetMaxResize then
        pcall(f.SetMinResize, f, 600, 420)
        pcall(f.SetMaxResize, f, 1040, 780)
    end
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local p, _, rp, x, y = self:GetPoint()
        if type(p) == "string" and type(rp) == "string" then
            MDU.InitDB().settingsPoint = { p, "UIParent", rp, math.floor((x or 0) + 0.5), math.floor((y or 0) + 0.5) }
        end
    end)
    f:SetScript("OnSizeChanged", function(self) LayoutMainWindow(self) end)
    Theme.ApplyGlassSkin(f, false)

    if type(_G.UISpecialFrames) == "table" then
        table.insert(_G.UISpecialFrames, "MyDruidUIForeverFrame")
    end

    local sb = CreateFrame("Frame", nil, f)
    sb:SetPoint("TOPLEFT", 0, 0)
    sb:SetPoint("BOTTOMLEFT", 0, 0)
    sb:SetWidth(165)
    f._sb = sb

    local catArt = sb:CreateTexture(nil, "ARTWORK")
    catArt:SetSize(120, 120)
    catArt:SetPoint("TOP", sb, "TOP", 0, -10)
    catArt:SetTexture(MDU.MEDIA.catDruid)
    f._catArt = catArt

    local sbTitle1 = CreateLabel(sb, "|cffffffffMY DRUID UI|r", 12, nil, "bold")
    sbTitle1:SetPoint("TOP", catArt, "BOTTOM", 0, -4)
    f._sbTitle1 = sbTitle1

    local sbTitle2 = CreateLabel(sb, "FOREVER | v" .. tostring(MDU.version), 9.5, Theme.PALETTE.amber, "bold")
    sbTitle2:SetPoint("TOP", sbTitle1, "BOTTOM", 0, -2)
    f._sbTitle2 = sbTitle2

    for _, t in ipairs(TABS) do
        local btn = Theme.CreatePillBtn(sb, {
            width = 141, height = 28, text = t.label, variant = "slate", fontSize = 10.5,
        }, function() SelectTab(t.key) end)
        local ind = btn:CreateTexture(nil, "OVERLAY")
        ind:SetSize(3, 18)
        ind:SetPoint("LEFT", btn, "LEFT", 2, 0)
        ind:SetTexture(Theme.TEX_WHITE)
        ind:SetVertexColor(0.055, 0.071, 0.102, 0.95)
        ind:Hide()
        btn._indBar = ind
        tabButtons[t.key] = btn
    end

    local reloadFooterBtn = Theme.CreatePillBtn(sb, {
        width = 141, height = 28, text = "Перезагрузить (/reload)", variant = "emerald", fontSize = 10,
    }, function() MDU.SafeReloadUI() end)
    reloadFooterBtn:SetPoint("BOTTOMLEFT", 12, 12)
    f._reloadFooterBtn = reloadFooterBtn

    local closeBtn = Theme.CreateCloseBtn(f, 24, function() f:Hide() end)
    closeBtn:SetPoint("TOPRIGHT", -12, -12)

    local hdrReloadBtn = Theme.CreatePillBtn(f, {
        width = 136, height = 24, text = "Перезагрузить UI", variant = "bronze", fontSize = 10.5,
    }, function() MDU.SafeReloadUI() end)
    hdrReloadBtn:SetPoint("RIGHT", closeBtn, "LEFT", -8, 0)
    f._hdrReloadBtn = hdrReloadBtn

    local hdrTitle = CreateLabel(f, "", 16.5, nil, "bold")
    hdrTitle:SetPoint("TOPLEFT", sb, "TOPRIGHT", 18, -14)
    hdrTitle:SetPoint("RIGHT", hdrReloadBtn, "LEFT", -12, 0)
    hdrTitle:SetJustifyH("LEFT")
    f._hdrTitle = hdrTitle

    local hdrSub = CreateLabel(f, "", 10.5, Theme.PALETTE.textDim)
    hdrSub:SetPoint("TOPLEFT", hdrTitle, "BOTTOMLEFT", 0, -2)
    hdrSub:SetPoint("RIGHT", hdrReloadBtn, "LEFT", -12, 0)
    hdrSub:SetJustifyH("LEFT")
    if hdrSub.SetWordWrap then hdrSub:SetWordWrap(true) end
    f._hdrSub = hdrSub

    local content = CreateFrame("Frame", nil, f, Theme.BACKDROP_TEMPLATE)
    content:SetPoint("TOPLEFT", sb, "TOPRIGHT", 16, -58)
    content:SetPoint("BOTTOMRIGHT", -16, 16)
    Theme.ApplyWellSkin(content)
    f._content = content

    for _, t in ipairs(TABS) do
        local page = CreateFrame("Frame", nil, content)
        page:SetAllPoints(content)
        t.builder(page)
        page:Hide()
        tabPages[t.key] = page
    end

    local grip = CreateFrame("Button", nil, f)
    grip:SetSize(16, 16)
    grip:SetPoint("BOTTOMRIGHT", -4, 4)
    local gTex = grip:CreateTexture(nil, "OVERLAY")
    gTex:SetAllPoints()
    gTex:SetTexture(MDU.MEDIA.resize or Theme.TEX_WHITE)
    gTex:SetVertexColor(0.863, 0.655, 0.498, 0.65)
    grip:SetScript("OnMouseDown", function() if f.StartSizing then f:StartSizing("BOTTOMRIGHT") end end)
    grip:SetScript("OnMouseUp", function()
        if f.StopMovingOrSizing then f:StopMovingOrSizing() end
        if f.GetWidth and f.GetHeight then
            MDU.InitDB().settingsSize = { math.floor((f:GetWidth() or 720) + 0.5), math.floor((f:GetHeight() or 520) + 0.5) }
        end
        LayoutMainWindow(f)
    end)

    MDU.mainFrame = f
    LayoutMainWindow(f)
    SelectTab(currentTab)
    f:Hide()
    return f
end

function MDU.ToggleUI()
    if not MDU.mainFrame then
        CreateMainWindow()
    end
    if MDU.mainFrame:IsShown() then
        MDU.mainFrame:Hide()
    else
        MDU.RefreshUI()
        MDU.mainFrame:Show()
        LayoutMainWindow(MDU.mainFrame)
        if MDU.mainFrame.Raise then pcall(MDU.mainFrame.Raise, MDU.mainFrame) end
    end
end
