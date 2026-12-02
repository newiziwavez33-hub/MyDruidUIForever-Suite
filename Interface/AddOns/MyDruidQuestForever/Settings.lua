local _, MDQ = ...

local Theme = MDQ.Theme
local settingsFrame = nil
local controls = {}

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

    local function Paint(hovered)
        local v = getVal()
        local bdr = hovered and { 0.863, 0.655, 0.498, 0.92 } or (v and { 0.863, 0.655, 0.498, 0.72 } or { 0.72, 0.78, 0.92, 0.25 })
        Theme.ApplyBackdrop(btn, 0.04, 0.05, 0.08, 0.96, bdr[1], bdr[2], bdr[3], bdr[4], 1)
    end

    function row:RefreshValue()
        if getVal() then btn.check:Show() else btn.check:Hide() end
        Paint(btn._hovered)
    end

    btn:SetScript("OnEnter", function(self) self._hovered = true; Paint(true) end)
    btn:SetScript("OnLeave", function(self) self._hovered = false; Paint(false) end)
    btn:SetScript("OnClick", function()
        setVal(not getVal())
        row:RefreshValue()
        MDQ.RefreshTracker()
    end)

    row:RefreshValue()
    return row
end

local function CreateStepper(parent, labelText, minVal, maxVal, step, isFloat, getVal, setVal)
    local row = CreateFrame("Frame", nil, parent)
    row:SetSize(420, 24)
    local lbl = CreateLabel(row, labelText, 11.5)
    lbl:SetPoint("LEFT", 0, 0)

    local plus = Theme.CreatePillBtn(row, { width = 26, height = 22, text = "+", variant = "amber", fontSize = 11 }, nil)
    plus:SetPoint("RIGHT", 0, 0)

    local valLbl = CreateLabel(row, "", 11.5, Theme.PALETTE.amber, "bold")
    valLbl:SetPoint("RIGHT", plus, "LEFT", -8, 0)
    valLbl:SetWidth(52)
    valLbl:SetJustifyH("CENTER")

    local minus = Theme.CreatePillBtn(row, { width = 26, height = 22, text = "-", variant = "slate", fontSize = 11 }, nil)
    minus:SetPoint("RIGHT", valLbl, "LEFT", -8, 0)

    function row:RefreshValue()
        local v = getVal()
        valLbl:SetText(isFloat and string.format("%.2f", v) or tostring(math.floor(v + 0.5)))
    end

    minus:SetScript("OnClick", function()
        local v = math.max(minVal, math.min(maxVal, getVal() - step))
        setVal(v)
        row:RefreshValue()
        MDQ.RefreshTracker()
    end)
    plus:SetScript("OnClick", function()
        local v = math.max(minVal, math.min(maxVal, getVal() + step))
        setVal(v)
        row:RefreshValue()
        MDQ.RefreshTracker()
    end)

    row:RefreshValue()
    return row
end

function MDQ.RefreshSettings()
    for _, c in ipairs(controls) do
        if c.RefreshValue then c:RefreshValue() end
    end
end

local function CreateSettingsWindow()
    local db = MDQ.InitDB()
    local f = CreateFrame("Frame", "MyDruidQuestForeverSettingsFrame", UIParent, Theme.BACKDROP_TEMPLATE)
    f:SetSize(470, 540)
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
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local p, _, rp, x, y = self:GetPoint()
        if type(p) == "string" and type(rp) == "string" then
            MDQ.InitDB().settingsPoint = { p, "UIParent", rp, math.floor((x or 0) + 0.5), math.floor((y or 0) + 0.5) }
        end
    end)
    Theme.ApplyGlassSkin(f, true)

    if type(_G.UISpecialFrames) == "table" then
        table.insert(_G.UISpecialFrames, "MyDruidQuestForeverSettingsFrame")
    end

    local title = CreateLabel(f, "|cffffffffMy Druid Quest Forever|r", 15, nil, "bold")
    title:SetPoint("TOPLEFT", 18, -14)
    local sub = CreateLabel(f, "Подробный список заданий, прогресс целей и оформление", 10.5, Theme.PALETTE.textDim)
    sub:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -2)

    local closeBtn = Theme.CreateCloseBtn(f, 24, function() f:Hide() end)
    closeBtn:SetPoint("TOPRIGHT", -12, -12)

    local well = CreateFrame("Frame", nil, f, Theme.BACKDROP_TEMPLATE)
    well:SetPoint("TOPLEFT", 16, -54)
    well:SetPoint("BOTTOMRIGHT", -16, 48)
    Theme.ApplyBackdrop(well, Theme.PALETTE.bgWell[1], Theme.PALETTE.bgWell[2], Theme.PALETTE.bgWell[3], 0.96, Theme.PALETTE.border[1], Theme.PALETTE.border[2], Theme.PALETTE.border[3], 0.18, 1)

    local y = -14
    local function Add(ctrl, step)
        ctrl:SetPoint("TOPLEFT", well, "TOPLEFT", 14, y)
        y = y - (step or 28)
        table.insert(controls, ctrl)
    end

    Add(CreateCheckbox(well, "Включить стилизованный трекер заданий", function() return MDQ.InitDB().enabled ~= false end, function(v)
        MDQ.InitDB().enabled = v
        MDQ.SuppressBlizzardTracker()
    end), 28)

    Add(CreateCheckbox(well, "Скрывать стандартный трекер Blizzard", function() return MDQ.InitDB().hideBlizzardTracker ~= false end, function(v)
        MDQ.InitDB().hideBlizzardTracker = v
        MDQ.SuppressBlizzardTracker()
    end), 28)

    Add(CreateCheckbox(well, "Закрепить позицию окна трекера", function() return MDQ.InitDB().locked == true end, function(v)
        MDQ.InitDB().locked = v
    end), 28)

    Add(CreateCheckbox(well, "Показывать только отслеживаемые задания", function() return MDQ.InitDB().showOnlyWatched == true end, function(v)
        MDQ.InitDB().showOnlyWatched = v
    end), 28)

    Add(CreateCheckbox(well, "Фильтр: только текущая зона", function() return MDQ.InitDB().onlyCurrentZone == true end, function(v)
        MDQ.InitDB().onlyCurrentZone = v
    end), 28)

    Add(CreateCheckbox(well, "Группировать задания по зонам", function() return MDQ.InitDB().showZoneHeaders ~= false end, function(v)
        MDQ.InitDB().showZoneHeaders = v
    end), 28)

    Add(CreateCheckbox(well, "Показывать мини-полосы прогресса целей", function() return MDQ.InitDB().showProgressBars ~= false end, function(v)
        MDQ.InitDB().showProgressBars = v
    end), 28)

    Add(CreateCheckbox(well, "Показывать уровень [XX] перед названием", function() return MDQ.InitDB().showLevel ~= false end, function(v)
        MDQ.InitDB().showLevel = v
    end), 32)

    local widthRow = CreateStepper(well, "Ширина трекера (px)", 240, 520, 10, false, function() return MDQ.InitDB().width or 316 end, function(v) MDQ.InitDB().width = v end)
    widthRow:SetScript("OnHide", nil)
    Add(widthRow, 28)
    local heightRow = CreateStepper(well, "Макс. высота трекера (px)", 180, 820, 20, false, function() return MDQ.InitDB().height or 460 end, function(v) MDQ.InitDB().height = v end)
    Add(heightRow, 28)
    Add(CreateStepper(well, "Масштаб окна", 0.70, 1.40, 0.05, true, function() return MDQ.InitDB().scale or 1.0 end, function(v) MDQ.InitDB().scale = v end), 28)
    Add(CreateStepper(well, "Непрозрачность фона", 0.30, 1.00, 0.05, true, function() return MDQ.InitDB().bgAlpha or 0.88 end, function(v) MDQ.InitDB().bgAlpha = v end), 34)

    -- Theme selector row
    local thCycle = Theme.CreatePillBtn(well, { width = 220, height = 24, text = "Тема оформления", variant = "bronze", fontSize = 10.5 }, function()
        local d = MDQ.InitDB()
        local order = Theme.PRESET_ORDER
        local nextIdx = 1
        for i, id in ipairs(order) do
            if id == d.themePreset then nextIdx = (i % #order) + 1; break end
        end
        MDQ.ApplyThemePreset(order[nextIdx])
        if thCycle and thCycle.RefreshValue then thCycle:RefreshValue() end
    end)
    thCycle:SetPoint("TOPLEFT", well, "TOPLEFT", 14, y)
    function thCycle:RefreshValue()
        local p = Theme.PRESETS[MDQ.InitDB().themePreset or "obsidian"] or Theme.PRESETS.obsidian
        self:SetPillText("Тема: " .. p.name)
    end
    thCycle:RefreshValue()
    table.insert(controls, thCycle)

    local resetBtn = Theme.CreatePillBtn(f, { width = 160, height = 26, text = "Сбросить позицию", variant = "crimson", fontSize = 10.5 }, function()
        SlashCmdList["MYDRUIDQUESTFOREVER"]("reset")
    end)
    resetBtn:SetPoint("BOTTOMLEFT", 16, 12)

    local closeFoot = Theme.CreatePillBtn(f, { width = 110, height = 26, text = "Закрыть", variant = "slate", fontSize = 10.5 }, function() f:Hide() end)
    closeFoot:SetPoint("BOTTOMRIGHT", -16, 12)

    settingsFrame = f
    f:Hide()
    return f
end

function MDQ.ToggleSettings()
    if not settingsFrame then
        CreateSettingsWindow()
    end
    if settingsFrame:IsShown() then
        settingsFrame:Hide()
    else
        MDQ.RefreshSettings()
        settingsFrame:Show()
        if settingsFrame.Raise then pcall(settingsFrame.Raise, settingsFrame) end
    end
end
