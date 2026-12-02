local _, MBF = ...

local Utils = MBF.Utils
local L = MBF.L
local Theme = MBF.Theme
local Settings = {}
MBF.Settings = Settings

local mainFrame = nil
local currentTab = "GENERAL"
local tabButtons = {}
local tabPages = {}

local function CreateLabel(parent, text, size, color, weight)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    Theme.ApplyFont(fs, weight or "regular", size or 11.5)
    if color then
        fs:SetTextColor(color.r or color[1] or 1, color.g or color[2] or 1, color.b or color[3] or 1, color.a or color[4] or 1)
    else
        fs:SetTextColor(0.95, 0.96, 0.99, 1)
    end
    fs:SetText(text or "")
    return fs
end

local function CreateButton(parent, width, height, text, onClick, variant)
    return Theme.CreatePillBtn(parent, {
        width = width,
        height = height,
        text = text,
        variant = variant or "slate",
        fontSize = 11,
    }, onClick)
end

local function CreateCheckbox(parent, labelText, getVal, setVal)
    local row = CreateFrame("Frame", nil, parent)
    row:SetSize(420, 22)

    local btn = CreateFrame("Button", nil, row, Theme.BACKDROP_TEMPLATE)
    btn:SetSize(18, 18)
    btn:SetPoint("LEFT", 0, 0)

    local check = btn:CreateTexture(nil, "ARTWORK")
    check:SetTexture(Theme.TEX_WHITE)
    check:SetPoint("TOPLEFT", 3, -3)
    check:SetPoint("BOTTOMRIGHT", -3, 3)
    check:SetVertexColor(0.863, 0.655, 0.498, 1)
    btn.check = check

    local text = CreateLabel(row, labelText, 11.5)
    text:SetPoint("LEFT", btn, "RIGHT", 10, 0)

    local function PaintBox(hovered)
        local val = getVal()
        local bdr = hovered and { 0.863, 0.655, 0.498, 0.9 } or (val and { 0.863, 0.655, 0.498, 0.72 } or { 0.72, 0.78, 0.92, 0.25 })
        Theme.ApplyBackdrop(btn, 0.04, 0.05, 0.08, 0.96, bdr[1], bdr[2], bdr[3], bdr[4], 1)
    end

    function row:RefreshValue()
        if getVal() then
            btn.check:Show()
        else
            btn.check:Hide()
        end
        PaintBox(btn._hovered)
    end

    btn:SetScript("OnEnter", function(self) self._hovered = true; PaintBox(true) end)
    btn:SetScript("OnLeave", function(self) self._hovered = false; PaintBox(false) end)
    btn:SetScript("OnClick", function()
        setVal(not getVal())
        row:RefreshValue()
        MBF:Fire("REFRESH_ALL")
    end)

    row:RefreshValue()
    return row
end

local function CreateCycleControl(parent, labelText, options, getVal, setVal, onAfter)
    local container = CreateFrame("Frame", nil, parent)
    container:SetSize(440, 24)

    local lbl = CreateLabel(container, labelText, 11.5)
    lbl:SetPoint("LEFT", 0, 0)

    local btn = CreateButton(container, 178, 22, "", nil, "bronze")
    btn:SetPoint("RIGHT", 0, 0)

    function container:RefreshValue()
        local cur = getVal()
        for _, opt in ipairs(options) do
            if opt.value == cur then
                btn:SetPillText(opt.label)
                return
            end
        end
        btn:SetPillText(tostring(cur))
    end

    btn:SetScript("OnClick", function()
        local cur = getVal()
        local nextIdx = 1
        for i, opt in ipairs(options) do
            if opt.value == cur then
                nextIdx = (i % #options) + 1
                break
            end
        end
        setVal(options[nextIdx].value)
        container:RefreshValue()
        if onAfter then onAfter() end
        MBF:Fire("REFRESH_ALL")
    end)

    container:RefreshValue()
    return container
end

local function CreateStepper(parent, labelText, minVal, maxVal, step, isFloat, getVal, setVal)
    local container = CreateFrame("Frame", nil, parent)
    container:SetSize(440, 24)

    local lbl = CreateLabel(container, labelText, 11.5)
    lbl:SetPoint("LEFT", 0, 0)

    local plusBtn = CreateButton(container, 26, 22, "+", nil, "amber")
    plusBtn:SetPoint("RIGHT", 0, 0)

    local valLabel = CreateLabel(container, "", 11.5, Theme.PALETTE.amber, "bold")
    valLabel:SetPoint("RIGHT", plusBtn, "LEFT", -8, 0)
    valLabel:SetWidth(52)
    valLabel:SetJustifyH("CENTER")

    local minusBtn = CreateButton(container, 26, 22, "-", nil, "slate")
    minusBtn:SetPoint("RIGHT", valLabel, "LEFT", -8, 0)

    function container:RefreshValue()
        local v = getVal()
        if isFloat then
            valLabel:SetText(string.format("%.2f", v))
        else
            valLabel:SetText(tostring(math.floor(v + 0.5)))
        end
    end

    minusBtn:SetScript("OnClick", function()
        local v = Utils.Clamp(getVal() - step, minVal, maxVal)
        setVal(v)
        container:RefreshValue()
        MBF:Fire("REFRESH_ALL")
    end)

    plusBtn:SetScript("OnClick", function()
        local v = Utils.Clamp(getVal() + step, minVal, maxVal)
        setVal(v)
        container:RefreshValue()
        MBF:Fire("REFRESH_ALL")
    end)

    container:RefreshValue()
    return container
end

local function CreateEditBox(parent, width, height)
    local eb = CreateFrame("EditBox", nil, parent, Theme.BACKDROP_TEMPLATE)
    eb:SetSize(width, height)
    eb:SetAutoFocus(false)
    Theme.ApplyFont(eb, "regular", 11.5)
    eb:SetTextColor(0.96, 0.97, 0.99, 1)
    eb:SetTextInsets(8, 8, 0, 0)
    local p = Theme.PALETTE
    Theme.ApplyBackdrop(eb, p.bgTile[1], p.bgTile[2], p.bgTile[3], 0.98, p.border[1], p.border[2], p.border[3], 0.28, 1)
    eb:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    eb:SetScript("OnEditFocusGained", function(self)
        if self.SetBackdropBorderColor then self:SetBackdropBorderColor(0.863, 0.655, 0.498, 0.85) end
    end)
    eb:SetScript("OnEditFocusLost", function(self)
        if self.SetBackdropBorderColor then self:SetBackdropBorderColor(p.border[1], p.border[2], p.border[3], 0.28) end
    end)
    return eb
end

local function OpenColorPicker(colorTable, onChanged)
    local function apply(r, g, b, a)
        colorTable.r = r
        colorTable.g = g
        colorTable.b = b
        if a ~= nil then
            colorTable.a = a
        end
        if onChanged then
            onChanged()
        end
        MBF:Fire("REFRESH_ALL")
    end

    if ColorPickerFrame and ColorPickerFrame.SetupColorPickerAndShow then
        local info = {
            r = colorTable.r,
            g = colorTable.g,
            b = colorTable.b,
            opacity = colorTable.a or 1,
            hasOpacity = (colorTable.a ~= nil),
            swatchFunc = function()
                local r, g, b = ColorPickerFrame:GetColorRGB()
                local a = ColorPickerFrame.GetColorAlpha and ColorPickerFrame:GetColorAlpha() or colorTable.a
                apply(r, g, b, a)
            end,
            opacityFunc = function()
                local r, g, b = ColorPickerFrame:GetColorRGB()
                local a = ColorPickerFrame.GetColorAlpha and ColorPickerFrame:GetColorAlpha() or colorTable.a
                apply(r, g, b, a)
            end,
            cancelFunc = function(prev)
                apply(prev.r, prev.g, prev.b, prev.a)
            end,
        }
        ColorPickerFrame:SetupColorPickerAndShow(info)
    end
end

local function CreateColorSwatch(parent, labelText, getColor)
    local container = CreateFrame("Frame", nil, parent)
    container:SetSize(240, 22)

    local swatch = CreateFrame("Button", nil, container, Theme.BACKDROP_TEMPLATE)
    swatch:SetSize(26, 16)
    swatch:SetPoint("LEFT", 0, 0)

    local lbl = CreateLabel(container, labelText, 11)
    lbl:SetPoint("LEFT", swatch, "RIGHT", 10, 0)

    function container:RefreshValue()
        local c = getColor()
        Theme.ApplyBackdrop(swatch, c.r, c.g, c.b, c.a or 1, 0.863, 0.655, 0.498, 0.72, 1)
    end

    swatch:SetScript("OnClick", function()
        OpenColorPicker(getColor(), function()
            container:RefreshValue()
        end)
    end)

    container:RefreshValue()
    return container
end

local MODE_OPTIONS = {
    { value = "icon", label = L.MODE_ICON },
    { value = "bar", label = L.MODE_BAR },
    { value = "compact", label = L.MODE_COMPACT },
}

local DIR_OPTIONS = {
    { value = "RIGHT", label = L.DIR_RIGHT },
    { value = "LEFT", label = L.DIR_LEFT },
    { value = "DOWN", label = L.DIR_DOWN },
    { value = "UP", label = L.DIR_UP },
}

local FILTER_MODE_OPTIONS = {
    { value = "ALL", label = L.FILTER_ALL },
    { value = "PLAYER", label = L.FILTER_PLAYER },
    { value = "OTHERS", label = L.FILTER_OTHERS },
}

local FONT_OPTIONS = {
    { value = (MBF.MEDIA and MBF.MEDIA.fontBold) or MBF.DEFAULT_FONT, label = "FiraSans Bold (Forever)" },
    { value = (MBF.MEDIA and MBF.MEDIA.fontMed) or MBF.DEFAULT_FONT, label = "FiraSans Medium" },
    { value = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", label = "Default (System)" },
    { value = "Fonts\\ARIALN.TTF", label = "Arial Narrow" },
}

local PRESET_OPTIONS = {}
for _, pid in ipairs(Theme.PRESET_ORDER) do
    local p = Theme.PRESETS[pid]
    if p then table.insert(PRESET_OPTIONS, { value = p.id, label = p.name }) end
end

local function AddRow(page, widget, yOffset, stepY)
    widget:SetPoint("TOPLEFT", page, "TOPLEFT", 16, yOffset)
    table.insert(page.controls, widget)
    return yOffset - (stepY or 28)
end

local function BuildGeneralPage(page)
    local y = -16
    y = AddRow(page, CreateCheckbox(page, L.OPT_ENABLE_ADDON,
        function() return MBF.db.general.enabled end,
        function(v)
            MBF.db.general.enabled = v
            if MBF.UpdateBlizzardBuffFrames then MBF:UpdateBlizzardBuffFrames() end
        end), y, 30)

    y = AddRow(page, CreateCheckbox(page, L.OPT_HIDE_BLIZZARD,
        function() return MBF.db.general.hideBlizzardBuffs end,
        function(v)
            MBF.db.general.hideBlizzardBuffs = v
            if MBF.UpdateBlizzardBuffFrames then MBF:UpdateBlizzardBuffFrames() end
        end), y, 32)

    y = AddRow(page, CreateCycleControl(page, L.OPT_DEFAULT_MODE, MODE_OPTIONS,
        function() return MBF.db.general.displayMode end,
        function(v)
            MBF.db.general.displayMode = v
            for _, p in pairs(MBF.db.panels) do p.displayMode = v end
        end), y, 32)

    y = AddRow(page, CreateStepper(page, L.OPT_GLOBAL_SCALE, 0.5, 2.0, 0.05, true,
        function() return MBF.db.general.scale end,
        function(v) MBF.db.general.scale = v end), y, 32)

    AddRow(page, CreateCheckbox(page, L.OPT_SHOW_MINIMAP,
        function() return not MBF.db.minimap.hide end,
        function(v) MBF.db.minimap.hide = not v end), y, 30)
end

local function BuildPanelPage(page, panelKey, isTarget)
    local function cfg() return MBF.db.panels[panelKey] end
    local y = -14

    y = AddRow(page, CreateCheckbox(page, L.OPT_ENABLE_PANEL,
        function() return cfg().enabled end,
        function(v) cfg().enabled = v end), y, 27)

    y = AddRow(page, CreateCheckbox(page, L.OPT_LOCK_PANEL,
        function() return cfg().locked end,
        function(v) cfg().locked = v end), y, 27)

    y = AddRow(page, CreateCycleControl(page, L.OPT_DISPLAY_MODE, MODE_OPTIONS,
        function() return cfg().displayMode end,
        function(v) cfg().displayMode = v end), y, 28)

    y = AddRow(page, CreateCycleControl(page, L.OPT_GROW_DIR, DIR_OPTIONS,
        function() return cfg().growDirection end,
        function(v) cfg().growDirection = v end), y, 28)

    y = AddRow(page, CreateCycleControl(page, L.OPT_SOURCE_FILTER, FILTER_MODE_OPTIONS,
        function() return cfg().filterMode end,
        function(v) cfg().filterMode = v end), y, 28)

    y = AddRow(page, CreateStepper(page, L.OPT_ICON_SIZE, 16, 64, 2, false,
        function() return cfg().iconSize end,
        function(v) cfg().iconSize = v end), y, 27)

    y = AddRow(page, CreateStepper(page, L.OPT_BAR_WIDTH, 100, 360, 10, false,
        function() return cfg().barWidth end,
        function(v) cfg().barWidth = v end), y, 27)

    y = AddRow(page, CreateStepper(page, L.OPT_BAR_HEIGHT, 14, 40, 2, false,
        function() return cfg().barHeight end,
        function(v) cfg().barHeight = v end), y, 27)

    y = AddRow(page, CreateStepper(page, L.OPT_SPACING, 0, 20, 1, false,
        function() return cfg().spacing end,
        function(v) cfg().spacing = v end), y, 27)

    y = AddRow(page, CreateStepper(page, L.OPT_MAX_AURAS, 1, 40, 1, false,
        function() return cfg().maxAuras end,
        function(v) cfg().maxAuras = v end), y, 26)

    y = AddRow(page, CreateStepper(page, L.OPT_PER_ROW, 3, 16, 1, false,
        function() return cfg().perRow or 8 end,
        function(v) cfg().perRow = v end), y, 26)

    y = AddRow(page, CreateStepper(page, L.OPT_PANEL_ALPHA, 0.2, 1.0, 0.05, true,
        function() return cfg().alpha end,
        function(v) cfg().alpha = v end), y, 26)

    y = AddRow(page, CreateCheckbox(page, L.OPT_SORT_REMAINING,
        function() return cfg().sortByRemaining end,
        function(v) cfg().sortByRemaining = v end), y, 27)

    y = AddRow(page, CreateCheckbox(page, L.OPT_HIGHLIGHT_OWN,
        function() return cfg().highlightOwn end,
        function(v) cfg().highlightOwn = v end), y, 27)

    if isTarget then
        AddRow(page, CreateCheckbox(page, L.OPT_SHOW_EMPTY,
            function() return cfg().showEmptyState end,
            function(v) cfg().showEmptyState = v end), y, 27)
    end
end

local function BuildAppearancePage(page)
    local y = -14
    local function RefreshAllControls()
        for _, ctrl in ipairs(page.controls) do
            if ctrl.RefreshValue then ctrl:RefreshValue() end
        end
    end

    y = AddRow(page, CreateCycleControl(page, L.OPT_THEME_PRESET, PRESET_OPTIONS,
        function() return MBF.db.appearance.themePreset or "obsidian" end,
        function(v) Theme.ApplyPreset(v) end,
        RefreshAllControls), y, 30)

    y = AddRow(page, CreateCycleControl(page, L.OPT_FONT_FAMILY, FONT_OPTIONS,
        function() return MBF.db.appearance.font end,
        function(v) MBF.db.appearance.font = v end), y, 30)

    y = AddRow(page, CreateStepper(page, L.OPT_FONT_SIZE, 8, 22, 1, false,
        function() return MBF.db.appearance.fontSize end,
        function(v) MBF.db.appearance.fontSize = v end), y, 28)

    y = AddRow(page, CreateStepper(page, L.OPT_WARN_LONG, 15, 60, 5, false,
        function() return MBF.db.timers.thresholdLong end,
        function(v) MBF.db.timers.thresholdLong = v end), y, 28)

    y = AddRow(page, CreateStepper(page, L.OPT_WARN_MED, 5, 30, 1, false,
        function() return MBF.db.timers.thresholdMedium end,
        function(v) MBF.db.timers.thresholdMedium = v end), y, 28)

    y = AddRow(page, CreateStepper(page, L.OPT_WARN_SHORT, 1, 15, 1, false,
        function() return MBF.db.timers.thresholdShort end,
        function(v) MBF.db.timers.thresholdShort = v end), y, 32)

    local swY = y
    local sw1 = CreateColorSwatch(page, L.CLR_BG, function() return MBF.db.appearance.bgColor end)
    sw1:SetPoint("TOPLEFT", page, "TOPLEFT", 16, swY)
    table.insert(page.controls, sw1)
    local sw2 = CreateColorSwatch(page, L.CLR_BORDER, function() return MBF.db.appearance.borderColor end)
    sw2:SetPoint("TOPLEFT", page, "TOPLEFT", 268, swY)
    table.insert(page.controls, sw2)

    swY = swY - 28
    local sw3 = CreateColorSwatch(page, L.CLR_BUFF, function() return MBF.db.appearance.buffColor end)
    sw3:SetPoint("TOPLEFT", page, "TOPLEFT", 16, swY)
    table.insert(page.controls, sw3)
    local sw4 = CreateColorSwatch(page, L.CLR_DEBUFF, function() return MBF.db.appearance.debuffColor end)
    sw4:SetPoint("TOPLEFT", page, "TOPLEFT", 268, swY)
    table.insert(page.controls, sw4)

    swY = swY - 28
    local sw5 = CreateColorSwatch(page, L.CLR_OWN, function() return MBF.db.appearance.ownColor end)
    sw5:SetPoint("TOPLEFT", page, "TOPLEFT", 16, swY)
    table.insert(page.controls, sw5)
    local sw6 = CreateColorSwatch(page, L.CLR_IMPORTANT, function() return MBF.db.appearance.importantColor end)
    sw6:SetPoint("TOPLEFT", page, "TOPLEFT", 268, swY)
    table.insert(page.controls, sw6)

    swY = swY - 28
    local sw7 = CreateColorSwatch(page, L.CLR_DANGEROUS, function() return MBF.db.appearance.dangerousColor end)
    sw7:SetPoint("TOPLEFT", page, "TOPLEFT", 16, swY)
    table.insert(page.controls, sw7)
    local sw8 = CreateColorSwatch(page, L.CLR_URGENT, function() return MBF.db.appearance.urgentColor end)
    sw8:SetPoint("TOPLEFT", page, "TOPLEFT", 268, swY)
    table.insert(page.controls, sw8)
end

local LIST_OPTIONS = {
    { value = "whitelist", label = L.LIST_WHITELIST },
    { value = "blacklist", label = L.LIST_BLACKLIST },
    { value = "important", label = L.LIST_IMPORTANT },
    { value = "dangerous", label = L.LIST_DANGEROUS },
}

local function BuildFiltersPage(page)
    local activeListKey = "blacklist"
    local y = -16

    y = AddRow(page, CreateCheckbox(page, L.OPT_USE_WHITELIST,
        function() return MBF.db.filters.useWhitelist end,
        function(v) MBF.db.filters.useWhitelist = v end), y, 30)

    local searchLbl = CreateLabel(page, L.OPT_FILTER_NAME, 11.5)
    searchLbl:SetPoint("TOPLEFT", page, "TOPLEFT", 16, y - 4)

    local searchBox = CreateEditBox(page, 210, 24)
    searchBox:SetPoint("LEFT", searchLbl, "RIGHT", 10, 0)
    searchBox:SetText(MBF.db.filters.searchQuery or "")
    searchBox:SetScript("OnTextChanged", function(self)
        MBF.db.filters.searchQuery = self:GetText() or ""
        MBF:Fire("REFRESH_ALL")
    end)

    local clearSearchBtn = CreateButton(page, 84, 24, L.BTN_CLEAR, function()
        searchBox:SetText("")
        searchBox:ClearFocus()
    end, "slate")
    clearSearchBtn:SetPoint("LEFT", searchBox, "RIGHT", 8, 0)
    y = y - 34

    y = AddRow(page, CreateCycleControl(page, L.OPT_TARGET_LIST, LIST_OPTIONS,
        function() return activeListKey end,
        function(v)
            activeListKey = v
            if page.RefreshList then page:RefreshList() end
        end), y, 34)

    local inputBox = CreateEditBox(page, 250, 26)
    inputBox:SetPoint("TOPLEFT", page, "TOPLEFT", 16, y)

    local addBtn = CreateButton(page, 88, 26, L.BTN_ADD, function()
        local txt = inputBox:GetText()
        if txt and txt ~= "" then
            MBF.Filters:AddToList(activeListKey, txt)
            inputBox:SetText("")
            inputBox:ClearFocus()
            page:RefreshList()
        end
    end, "amber")
    addBtn:SetPoint("LEFT", inputBox, "RIGHT", 8, 0)

    local remBtn = CreateButton(page, 88, 26, L.BTN_REMOVE, function()
        local txt = inputBox:GetText()
        if txt and txt ~= "" then
            MBF.Filters:RemoveFromList(activeListKey, txt)
            inputBox:SetText("")
            inputBox:ClearFocus()
            page:RefreshList()
        end
    end, "crimson")
    remBtn:SetPoint("LEFT", addBtn, "RIGHT", 8, 0)

    local listBox = CreateFrame("Frame", nil, page, Theme.BACKDROP_TEMPLATE)
    listBox:SetPoint("TOPLEFT", inputBox, "BOTTOMLEFT", 0, -12)
    listBox:SetPoint("BOTTOMRIGHT", page, "BOTTOMRIGHT", -16, 16)
    Theme.ApplyWellSkin(listBox)

    local listText = CreateLabel(listBox, "", 11.5)
    listText:SetPoint("TOPLEFT", 12, -12)
    listText:SetPoint("BOTTOMRIGHT", -12, 12)
    listText:SetJustifyH("LEFT")
    listText:SetJustifyV("TOP")

    function page:RefreshList()
        local tbl = MBF.db.filters[activeListKey] or {}
        local names = {}
        for name in pairs(tbl) do table.insert(names, name) end
        table.sort(names)
        listText:SetText(#names == 0 and L.EMPTY_LIST or table.concat(names, "\n"))
    end

    table.insert(page.controls, { RefreshValue = function() page:RefreshList() end })
    page:RefreshList()
end

local function BuildProfilesPage(page)
    local y = -16
    local activeLbl = CreateLabel(page, string.format(L.ACTIVE_PROFILE, "Default"), 13, Theme.PALETTE.amber, "bold")
    activeLbl:SetPoint("TOPLEFT", 16, y)
    y = y - 30

    local nameBox = CreateEditBox(page, 210, 26)
    nameBox:SetPoint("TOPLEFT", page, "TOPLEFT", 16, y)

    local saveBtn = CreateButton(page, 86, 26, L.BTN_SAVE, function()
        local name = nameBox:GetText()
        if MBF.Profiles:Save(name) then
            nameBox:ClearFocus()
            page:RefreshProfiles()
        end
    end, "amber")
    saveBtn:SetPoint("LEFT", nameBox, "RIGHT", 8, 0)

    local loadBtn = CreateButton(page, 86, 26, L.BTN_LOAD, function()
        local name = nameBox:GetText()
        if MBF.Profiles:Load(name) then
            nameBox:ClearFocus()
            page:RefreshProfiles()
        end
    end, "bronze")
    loadBtn:SetPoint("LEFT", saveBtn, "RIGHT", 8, 0)

    local delBtn = CreateButton(page, 82, 26, L.BTN_DELETE, function()
        local name = nameBox:GetText()
        if MBF.Profiles:Delete(name) then
            nameBox:ClearFocus()
            page:RefreshProfiles()
        end
    end, "crimson")
    delBtn:SetPoint("LEFT", loadBtn, "RIGHT", 8, 0)

    y = y - 38
    local resetBtn = CreateButton(page, 210, 26, L.BTN_RESET_ALL, function()
        MBF.Profiles:ResetDefaults()
        page:RefreshProfiles()
    end, "crimson")
    resetBtn:SetPoint("TOPLEFT", page, "TOPLEFT", 16, y)

    y = y - 36
    local savedLbl = CreateLabel(page, L.SAVED_PROFILES, 11.5, Theme.PALETTE.textDim, "semibold")
    savedLbl:SetPoint("TOPLEFT", 16, y)

    local listBox = CreateFrame("Frame", nil, page, Theme.BACKDROP_TEMPLATE)
    listBox:SetPoint("TOPLEFT", 16, y - 22)
    listBox:SetPoint("BOTTOMRIGHT", page, "BOTTOMRIGHT", -16, 16)
    Theme.ApplyWellSkin(listBox)

    local listText = CreateLabel(listBox, "", 11.5)
    listText:SetPoint("TOPLEFT", 12, -12)
    listText:SetPoint("BOTTOMRIGHT", -12, 12)
    listText:SetJustifyH("LEFT")
    listText:SetJustifyV("TOP")

    function page:RefreshProfiles()
        activeLbl:SetText(string.format(L.ACTIVE_PROFILE, tostring(MBF.db.activeProfile or "Default")))
        local names = MBF.Profiles:GetNames()
        listText:SetText(#names > 0 and table.concat(names, "\n") or L.NO_PROFILES)
    end

    table.insert(page.controls, { RefreshValue = function() page:RefreshProfiles() end })
    page:RefreshProfiles()
end

local function BuildExtraBarsPage(page)
    local function EnsureExtra()
        if type(MBF.db.extraBars) ~= "table" then
            MBF.db.extraBars = Utils.DeepCopy(MBF.DEFAULTS.extraBars)
        end
        return MBF.db.extraBars
    end

    local y = -16
    local function Add(ctrl, h)
        ctrl:SetPoint("TOPLEFT", 16, y)
        y = y - (h or 30)
        table.insert(page.controls, ctrl)
        return ctrl
    end

    Add(CreateCheckbox(page, L.OPT_EXTRABARS_ENABLE, function() return EnsureExtra().enabled ~= false end, function(v)
        if MBF.ExtraBars and MBF.ExtraBars.SetEnabled then
            MBF.ExtraBars:SetEnabled(v)
        else
            EnsureExtra().enabled = v
        end
    end), 28)

    Add(CreateCheckbox(page, L.OPT_EXTRABARS_LOCK, function() return EnsureExtra().locked == true end, function(v)
        if MBF.ExtraBars and MBF.ExtraBars.SetLocked then
            MBF.ExtraBars:SetLocked(v)
        else
            EnsureExtra().locked = v
        end
    end), 34)

    Add(CreateCheckbox(page, L.OPT_EXTRABARS_BAGS, function() return EnsureExtra().showBags ~= false end, function(v)
        EnsureExtra().showBags = v
    end), 28)

    Add(CreateCheckbox(page, L.OPT_EXTRABARS_HIDE_REAGENT, function() return EnsureExtra().hideEmptyReagent ~= false end, function(v)
        EnsureExtra().hideEmptyReagent = v
    end), 28)

    Add(CreateCheckbox(page, L.OPT_EXTRABARS_MICRO, function() return EnsureExtra().showMicro ~= false end, function(v)
        EnsureExtra().showMicro = v
    end), 28)

    Add(CreateCheckbox(page, L.OPT_EXTRABARS_XP, function() return EnsureExtra().showXP ~= false end, function(v)
        EnsureExtra().showXP = v
    end), 40)

    local resetExtraBtn = CreateButton(page, 280, 26, L.BTN_EXTRABARS_RESET, function()
        if MBF.ExtraBars and MBF.ExtraBars.ResetPositions then
            MBF.ExtraBars:ResetPositions()
        end
    end, "bronze")
    resetExtraBtn:SetPoint("TOPLEFT", page, "TOPLEFT", 16, y)

    y = y - 42
    local infoBox = CreateFrame("Frame", nil, page, Theme.BACKDROP_TEMPLATE)
    infoBox:SetPoint("TOPLEFT", 16, y)
    infoBox:SetPoint("BOTTOMRIGHT", page, "BOTTOMRIGHT", -16, 16)
    Theme.ApplyWellSkin(infoBox)
    local infoLbl = CreateLabel(infoBox, "Сумки, Микроменю и полоса Опыта синхронизируются с выбранной темой во вкладке «Внешний вид».\nКогда закрепление снято, панели свободно перетаскиваются за ярлыки «:: Сумки», «:: Меню» и «:: Опыт».\nКоманды: /mybuffs extrabars | /mybuffs barslock | /mybuffs barsreset", 11, Theme.PALETTE.textDim)
    infoLbl:SetPoint("TOPLEFT", 14, -14)
    infoLbl:SetPoint("BOTTOMRIGHT", -14, 14)
    infoLbl:SetJustifyH("LEFT")
    infoLbl:SetJustifyV("TOP")
end

local TABS = {
    { key = "GENERAL",       label = L.TAB_GENERAL,        sub = "Основные параметры трекера, Blizzard-панели и масштаб", builder = BuildGeneralPage },
    { key = "PLAYER_BUFFS",  label = L.TAB_PLAYER_BUFFS,   sub = "Позиция, иконки/полосы и сортировка баффов игрока",   builder = function(p) BuildPanelPage(p, "playerBuffs", false) end },
    { key = "PLAYER_DEBUFFS",label = L.TAB_PLAYER_DEBUFFS, sub = "Негативные эффекты, яды, болезни и дебаффы на игроке", builder = function(p) BuildPanelPage(p, "playerDebuffs", false) end },
    { key = "TARGET_BUFFS",  label = L.TAB_TARGET_BUFFS,   sub = "Баффы текущей цели (рядом с рамкой цели)",             builder = function(p) BuildPanelPage(p, "targetBuffs", true) end },
    { key = "TARGET_DEBUFFS",label = L.TAB_TARGET_DEBUFFS, sub = "ДоТы, яды, болезни, кровотечения и дебаффы цели",      builder = function(p) BuildPanelPage(p, "targetDebuffs", true) end },
    { key = "EXTRA_BARS",    label = L.TAB_EXTRA_BARS,     sub = "Оформление и позиции сумок, микроменю и полосы опыта", builder = BuildExtraBarsPage },
    { key = "APPEARANCE",    label = L.TAB_APPEARANCE,     sub = "Единый стиль темы, шрифты, пороги и цветовая палитра", builder = BuildAppearancePage },
    { key = "FILTERS",       label = L.TAB_FILTERS,        sub = "Белый/чёрный списки, поиск и важные эффекты",         builder = BuildFiltersPage },
    { key = "PROFILES",      label = L.TAB_PROFILES,       sub = "Сохранение, загрузка и сброс конфигураций",           builder = BuildProfilesPage },
}

local function SelectTab(tabKey)
    currentTab = tabKey
    for _, t in ipairs(TABS) do
        local btn = tabButtons[t.key]
        local page = tabPages[t.key]
        if t.key == tabKey then
            if btn.SetVariant then btn:SetVariant("amber") end
            if btn._indBar then btn._indBar:Show() end
            if mainFrame and mainFrame._hdrTitle then mainFrame._hdrTitle:SetText(t.label) end
            if mainFrame and mainFrame._hdrSub then mainFrame._hdrSub:SetText(t.sub or "") end
            page:Show()
            for _, ctrl in ipairs(page.controls) do
                if ctrl.RefreshValue then ctrl:RefreshValue() end
            end
        else
            if btn.SetVariant then btn:SetVariant("slate") end
            if btn._indBar then btn._indBar:Hide() end
            page:Hide()
        end
    end
end

local function LayoutSettingsWindow(f)
    if not f or not f._sb or not f._content then return end
    local w = (f.GetWidth and f:GetWidth()) or 740
    local sbW = math.floor(w * 0.2291 + 0.5)
    sbW = math.max(152, math.min(220, sbW))
    f._sb:SetWidth(sbW)
    for _, t in ipairs(TABS) do
        local b = tabButtons[t.key]
        if b and b.SetWidth then b:SetWidth(sbW - 24) end
    end
    for _, fb in ipairs(f._sbFooterBtns or {}) do
        if fb and fb.SetWidth then fb:SetWidth(sbW - 24) end
    end
end

local function CreateSettingsWindow()
    local f = CreateFrame("Frame", "MyBuffsForeverSettingsFrame", UIParent, Theme.BACKDROP_TEMPLATE)
    local sSz = MBF.db and MBF.db.settingsSize
    local w = (type(sSz) == "table" and tonumber(sSz[1])) or 740
    local h = (type(sSz) == "table" and tonumber(sSz[2])) or 568
    f:SetSize(math.max(680, math.min(1080, w)), math.max(528, math.min(820, h)))
    local sPt = MBF.db and MBF.db.settingsPoint
    if type(sPt) == "table" and type(sPt[1]) == "string" then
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
        pcall(f.SetResizeBounds, f, 680, 528, 1080, 820)
    elseif f.SetMinResize and f.SetMaxResize then
        pcall(f.SetMinResize, f, 680, 528)
        pcall(f.SetMaxResize, f, 1080, 820)
    end
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        if MBF.db then
            local p, _, rp, x, y = self:GetPoint()
            if type(p) == "string" and type(rp) == "string" then
                MBF.db.settingsPoint = { p, "UIParent", rp, math.floor((x or 0) + 0.5), math.floor((y or 0) + 0.5) }
            end
        end
    end)
    f:SetScript("OnSizeChanged", function(self) LayoutSettingsWindow(self) end)
    Theme.ApplyGlassSkin(f, false)

    if type(_G.UISpecialFrames) == "table" then
        table.insert(_G.UISpecialFrames, "MyBuffsForeverSettingsFrame")
    end

    -- Left Sidebar aligned with mdnf-bg-forever.png divider at 22.91%
    local sb = CreateFrame("Frame", nil, f)
    sb:SetPoint("TOPLEFT", 0, 0)
    sb:SetPoint("BOTTOMLEFT", 0, 0)
    sb:SetWidth(170)
    f._sb = sb

    local crestFrame = CreateFrame("Frame", nil, sb)
    crestFrame:SetSize(40, 40)
    crestFrame:SetPoint("TOPLEFT", 12, -12)
    local crest = crestFrame:CreateTexture(nil, "ARTWORK")
    crest:SetAllPoints()
    crest:SetTexture((MBF.MEDIA and MBF.MEDIA.icon) or "Interface\\AddOns\\MyBuffsForever\\Media\\icon")
    if crest.SetTexCoord then crest:SetTexCoord(0.06, 0.94, 0.06, 0.94) end
    if crestFrame.CreateMaskTexture and crest.AddMaskTexture and MBF.MEDIA and MBF.MEDIA.circleMask then
        local cMask = crestFrame:CreateMaskTexture()
        cMask:SetTexture(MBF.MEDIA.circleMask)
        cMask:SetAllPoints(crest)
        crest:AddMaskTexture(cMask)
    end

    local sbTitle1 = CreateLabel(sb, "|cffffffffMY BUFFS|r", 12, nil, "bold")
    sbTitle1:SetPoint("TOPLEFT", crestFrame, "TOPRIGHT", 8, -3)

    local sbTitle2 = CreateLabel(sb, "FOREVER", 11, Theme.PALETTE.amber, "bold")
    sbTitle2:SetPoint("TOPLEFT", sbTitle1, "BOTTOMLEFT", 0, -2)

    local verLbl = CreateLabel(sb, "v" .. tostring(MBF.version), 9.5, Theme.PALETTE.textDim)
    verLbl:SetPoint("TOPLEFT", sbTitle2, "BOTTOMLEFT", 0, -1)

    for i, t in ipairs(TABS) do
        local btn = Theme.CreatePillBtn(sb, {
            width = 146,
            height = 25,
            text = t.label,
            variant = "slate",
            fontSize = 10,
        }, function()
            SelectTab(t.key)
        end)
        btn:SetPoint("TOPLEFT", 12, -64 - (i - 1) * 30)
        local ind = btn:CreateTexture(nil, "OVERLAY")
        ind:SetSize(3, 18)
        ind:SetPoint("LEFT", btn, "LEFT", 2, 0)
        ind:SetTexture(Theme.TEX_WHITE)
        ind:SetVertexColor(0.055, 0.071, 0.102, 0.95)
        ind:Hide()
        btn._indBar = ind
        tabButtons[t.key] = btn
    end

    local previewBtn = CreateButton(sb, 146, 26, L.BTN_PREVIEW, function()
        MBF.Commands:TogglePreview()
    end, "bronze")
    previewBtn:SetPoint("BOTTOMLEFT", 12, 76)

    local lockBtn = CreateButton(sb, 146, 26, L.BTN_UNLOCK, function()
        MBF.Commands:SetUnlocked(not MBF.isUnlocked)
    end, "slate")
    lockBtn:SetPoint("BOTTOMLEFT", 12, 44)

    local resetPosBtn = CreateButton(sb, 146, 26, L.BTN_RESET_POS, function()
        MBF.Profiles:ResetPositions()
    end, "crimson")
    resetPosBtn:SetPoint("BOTTOMLEFT", 12, 12)

    f._sbFooterBtns = { previewBtn, lockBtn, resetPosBtn }

    local function SyncHeaderButtons()
        previewBtn:SetPillText(MBF.isPreview and L.BTN_PREVIEW_ON or L.BTN_PREVIEW)
        previewBtn:SetVariant(MBF.isPreview and "emerald" or "bronze")
        lockBtn:SetPillText(MBF.isUnlocked and L.BTN_LOCK or L.BTN_UNLOCK)
        lockBtn:SetVariant(MBF.isUnlocked and "amber" or "slate")
        local activePage = tabPages[currentTab]
        if activePage and activePage.controls then
            for _, ctrl in ipairs(activePage.controls) do
                if ctrl.RefreshValue then ctrl:RefreshValue() end
            end
        end
    end
    MBF:RegisterCallback("REFRESH_ALL", Settings, SyncHeaderButtons)

    -- Right Header & Content Area
    local hdrTitle = CreateLabel(f, "", 17, nil, "bold")
    hdrTitle:SetPoint("TOPLEFT", sb, "TOPRIGHT", 18, -14)
    f._hdrTitle = hdrTitle

    local hdrSub = CreateLabel(f, "", 11, Theme.PALETTE.textDim)
    hdrSub:SetPoint("TOPLEFT", hdrTitle, "BOTTOMLEFT", 0, -2)
    f._hdrSub = hdrSub

    local closeBtn = Theme.CreateCloseBtn(f, 24, function() f:Hide() end)
    closeBtn:SetPoint("TOPRIGHT", -12, -12)

    local content = CreateFrame("Frame", nil, f, Theme.BACKDROP_TEMPLATE)
    content:SetPoint("TOPLEFT", sb, "TOPRIGHT", 16, -60)
    content:SetPoint("BOTTOMRIGHT", -16, 16)
    Theme.ApplyWellSkin(content)
    f._content = content

    for _, t in ipairs(TABS) do
        local page = CreateFrame("Frame", nil, content)
        page:SetAllPoints(content)
        page.controls = {}
        t.builder(page)
        page:Hide()
        tabPages[t.key] = page
    end

    -- Resize Grip
    local grip = CreateFrame("Button", nil, f)
    grip:SetSize(16, 16)
    grip:SetPoint("BOTTOMRIGHT", -4, 4)
    local gTex = grip:CreateTexture(nil, "OVERLAY")
    gTex:SetAllPoints()
    gTex:SetTexture((MBF.MEDIA and MBF.MEDIA.resize) or Theme.TEX_WHITE)
    gTex:SetVertexColor(0.863, 0.655, 0.498, 0.65)
    grip:SetScript("OnMouseDown", function() if f.StartSizing then f:StartSizing("BOTTOMRIGHT") end end)
    grip:SetScript("OnMouseUp", function()
        if f.StopMovingOrSizing then f:StopMovingOrSizing() end
        if MBF.db and f.GetWidth and f.GetHeight then
            MBF.db.settingsSize = { math.floor((f:GetWidth() or 740) + 0.5), math.floor((f:GetHeight() or 568) + 0.5) }
        end
        LayoutSettingsWindow(f)
    end)

    LayoutSettingsWindow(f)
    SelectTab(currentTab)
    SyncHeaderButtons()
    f:Hide()
    return f
end

function Settings:Toggle()
    if not mainFrame then
        mainFrame = CreateSettingsWindow()
    end
    if mainFrame:IsShown() then
        mainFrame:Hide()
    else
        mainFrame:Show()
        if mainFrame.Raise then pcall(mainFrame.Raise, mainFrame) end
        SelectTab(currentTab)
    end
end
