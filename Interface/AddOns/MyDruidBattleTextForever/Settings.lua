local _, MDBT = ...

local Theme = MDBT.Theme
local settingsFrame
local refreshCallbacks = {}

local function CreateCheckbox(parent, label, getFn, setFn)
    local row = CreateFrame("Button", nil, parent)
    row:SetSize(250, 24)
    local box = CreateFrame("Frame", nil, row, Theme.BACKDROP_TEMPLATE)
    box:SetSize(16, 16)
    box:SetPoint("LEFT", 0, 0)
    local fill = box:CreateTexture(nil, "ARTWORK")
    fill:SetPoint("TOPLEFT", 3, -3)
    fill:SetPoint("BOTTOMRIGHT", -3, 3)
    fill:SetTexture(Theme.TEX_WHITE)
    fill:SetVertexColor(0.863, 0.655, 0.498, 1)

    local lbl = row:CreateFontString(nil, "OVERLAY")
    Theme.ApplyFont(lbl, "regular", 11.5)
    lbl:SetPoint("LEFT", box, "RIGHT", 8, 0)
    lbl:SetText(label)
    lbl:SetTextColor(0.95, 0.96, 0.99, 1)

    local function Sync()
        local val = getFn()
        Theme.ApplyBackdrop(box, 0.05, 0.07, 0.10, 0.95, 0.863, 0.655, 0.498, val and 0.85 or 0.30, 1)
        if val then fill:Show() else fill:Hide() end
    end
    row:SetScript("OnClick", function()
        setFn(not getFn())
        Sync()
    end)
    table.insert(refreshCallbacks, Sync)
    Sync()
    return row
end

local function CreateStepper(parent, label, minV, maxV, step, fmt, getFn, setFn)
    local row = CreateFrame("Frame", nil, parent)
    row:SetSize(250, 26)
    local lbl = row:CreateFontString(nil, "OVERLAY")
    Theme.ApplyFont(lbl, "regular", 11)
    lbl:SetPoint("LEFT", 0, 0)
    lbl:SetText(label)
    lbl:SetTextColor(0.86, 0.90, 0.96, 0.90)

    local plus = Theme.CreatePillBtn(row, { width = 22, height = 20, text = "+", variant = "slate", fontSize = 11 }, function()
        setFn(math.min(maxV, getFn() + step))
        MDBT.RefreshSettings()
    end)
    plus:SetPoint("RIGHT", 0, 0)

    local valLbl = row:CreateFontString(nil, "OVERLAY")
    Theme.ApplyFont(valLbl, "bold", 11)
    valLbl:SetPoint("RIGHT", plus, "LEFT", -6, 0)
    valLbl:SetWidth(42)
    valLbl:SetJustifyH("CENTER")
    valLbl:SetTextColor(0.863, 0.655, 0.498, 1)

    local minus = Theme.CreatePillBtn(row, { width = 22, height = 20, text = "-", variant = "slate", fontSize = 11 }, function()
        setFn(math.max(minV, getFn() - step))
        MDBT.RefreshSettings()
    end)
    minus:SetPoint("RIGHT", valLbl, "LEFT", -6, 0)
    lbl:SetPoint("RIGHT", minus, "LEFT", -6, 0)
    lbl:SetJustifyH("LEFT")
    if lbl.SetWordWrap then lbl:SetWordWrap(false) end

    local function Sync()
        valLbl:SetText(string.format(fmt, getFn()))
    end
    table.insert(refreshCallbacks, Sync)
    Sync()
    return row
end

function MDBT.RefreshSettings()
    for _, fn in ipairs(refreshCallbacks) do fn() end
    if MDBT._themeBtn and MDBT._themeBtn.RefreshValue then MDBT._themeBtn:RefreshValue() end
end

local function BuildSettingsFrame()
    local db = MDBT.InitDB()
    local f = CreateFrame("Frame", "MyDruidBattleTextForeverSettingsFrame", UIParent, Theme.BACKDROP_TEMPLATE)
    f:SetSize(560, 420)
    if type(db.settingsPoint) == "table" and type(db.settingsPoint[1]) == "string" then
        f:SetPoint(db.settingsPoint[1], _G[db.settingsPoint[2]] or UIParent, db.settingsPoint[3] or db.settingsPoint[1], db.settingsPoint[4] or 0, db.settingsPoint[5] or 0)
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
            MDBT.InitDB().settingsPoint = { p, "UIParent", rp, math.floor((x or 0) + 0.5), math.floor((y or 0) + 0.5) }
        end
    end)
    Theme.ApplyGlassSkin(f)
    if type(_G.UISpecialFrames) == "table" then
        table.insert(_G.UISpecialFrames, "MyDruidBattleTextForeverSettingsFrame")
    end

    local title = f:CreateFontString(nil, "OVERLAY")
    Theme.ApplyFont(title, "bold", 15)
    title:SetPoint("TOPLEFT", 18, -14)
    title:SetText("MY DRUID BATTLE TEXT FOREVER")
    title:SetTextColor(0.863, 0.655, 0.498, 1)

    local sub = f:CreateFontString(nil, "OVERLAY")
    Theme.ApplyFont(sub, "regular", 10.5)
    sub:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -2)
    sub:SetText("Получаемый урон слева от цели | Наносимый урон справа от цели")
    sub:SetTextColor(0.82, 0.86, 0.92, 0.72)

    local closeBtn = Theme.CreateCloseBtn(f, 24, function() f:Hide() end)
    closeBtn:SetPoint("TOPRIGHT", -12, -12)

    local well = CreateFrame("Frame", nil, f, Theme.BACKDROP_TEMPLATE)
    well:SetPoint("TOPLEFT", 14, -52)
    well:SetPoint("BOTTOMRIGHT", -14, 52)
    Theme.ApplyWellSkin(well)

    local yLeft, yRight = -14, -14
    local function AddLeft(w) w:SetPoint("TOPLEFT", well, "TOPLEFT", 14, yLeft); yLeft = yLeft - 28 end
    local function AddRight(w) w:SetPoint("TOPLEFT", well, "TOPLEFT", 280, yRight); yRight = yRight - 30 end

    AddLeft(CreateCheckbox(well, "Включить боевой текст", function() return MDBT.InitDB().enabled ~= false end, function(v)
        MDBT.InitDB().enabled = v; MDBT.SuppressBlizzardFCT()
    end))
    AddLeft(CreateCheckbox(well, "Скрыть стандартный Combat Text", function() return MDBT.InitDB().suppressBlizzardFCT ~= false end, function(v)
        MDBT.InitDB().suppressBlizzardFCT = v; MDBT.SuppressBlizzardFCT()
    end))
    AddLeft(CreateCheckbox(well, "Закрепить зоны текста", function() return MDBT.InitDB().locked == true end, function(v)
        MDBT.SetLocked(v)
    end))
    AddLeft(CreateCheckbox(well, "Иконки заклинаний", function() return MDBT.InitDB().showIcons ~= false end, function(v)
        MDBT.InitDB().showIcons = v
    end))
    AddLeft(CreateCheckbox(well, "Названия заклинаний", function() return MDBT.InitDB().showSpellName == true end, function(v)
        MDBT.InitDB().showSpellName = v
    end))
    AddLeft(CreateCheckbox(well, "Показывать исцеление", function() return MDBT.InitDB().showHealing ~= false end, function(v)
        MDBT.InitDB().showHealing = v
    end))
    AddLeft(CreateCheckbox(well, "Показывать промахи/уклонения", function() return MDBT.InitDB().showMisses ~= false end, function(v)
        MDBT.InitDB().showMisses = v
    end))
    AddLeft(CreateCheckbox(well, "Показывать периодический урон (DoT)", function() return MDBT.InitDB().showDots ~= false end, function(v)
        MDBT.InitDB().showDots = v
    end))

    AddRight(CreateStepper(well, "Размер шрифта", 12, 32, 1, "%d", function() return MDBT.InitDB().fontSize or 18 end, function(v)
        MDBT.InitDB().fontSize = v
    end))
    AddRight(CreateStepper(well, "Множитель крита", 1.0, 2.0, 0.05, "%.2f", function() return MDBT.InitDB().critScale or 1.35 end, function(v)
        MDBT.InitDB().critScale = v
    end))
    AddRight(CreateStepper(well, "Скорость прокрутки", 0.5, 2.5, 0.1, "%.1f", function() return MDBT.InitDB().scrollSpeed or 1.0 end, function(v)
        MDBT.InitDB().scrollSpeed = v
    end))
    AddRight(CreateStepper(well, "Время жизни (сек)", 0.8, 3.0, 0.1, "%.1f", function() return MDBT.InitDB().duration or 1.65 end, function(v)
        MDBT.InitDB().duration = v
    end))
    AddRight(CreateStepper(well, "Прозрачность", 0.3, 1.0, 0.05, "%.2f", function() return MDBT.InitDB().alpha or 0.96 end, function(v)
        MDBT.InitDB().alpha = v
    end))

    local themeBtn = Theme.CreatePillBtn(well, { width = 220, height = 24, text = "Тема", variant = "bronze", fontSize = 10.5 }, function(self)
        if MDBT.CycleTheme then MDBT.CycleTheme() end
    end)
    themeBtn:SetPoint("TOPLEFT", well, "TOPLEFT", 280, yRight)
    yRight = yRight - 30
    function themeBtn:RefreshValue()
        local p = (Theme.PRESETS and Theme.PRESETS[MDBT.InitDB().themePreset or "feral_cat"]) or Theme.PRESETS.feral_cat
        if p then self:SetPillText("Тема: " .. p.name) end
    end
    themeBtn:RefreshValue()
    MDBT._themeBtn = themeBtn

    local testBtn = Theme.CreatePillBtn(f, { width = 128, height = 28, text = "Тест боя", variant = "emerald", fontSize = 11 }, function()
        if MDBT.RunTest then MDBT.RunTest() end
    end)
    testBtn:SetPoint("BOTTOMLEFT", 14, 14)

    local unlockBtn = Theme.CreatePillBtn(f, { width = 160, height = 28, text = "Двигать зоны", variant = "bronze", fontSize = 11 }, function()
        local d = MDBT.InitDB()
        MDBT.SetLocked(not (d.locked == true))
    end)
    unlockBtn:SetPoint("LEFT", testBtn, "RIGHT", 8, 0)

    local resetBtn = Theme.CreatePillBtn(f, { width = 136, height = 28, text = "Сброс позиций", variant = "crimson", fontSize = 11 }, function()
        MDBT.ResetPositions()
    end)
    resetBtn:SetPoint("BOTTOMRIGHT", -14, 14)

    settingsFrame = f
    MDBT.settingsFrame = f
    f:Hide()
    return f
end

function MDBT.ToggleSettings()
    if not settingsFrame then BuildSettingsFrame() end
    if settingsFrame:IsShown() then
        settingsFrame:Hide()
    else
        MDBT.RefreshSettings()
        settingsFrame:Show()
        if settingsFrame.Raise then pcall(settingsFrame.Raise, settingsFrame) end
    end
end
