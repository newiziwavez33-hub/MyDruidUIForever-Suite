local _, MDMAP = ...

local Theme = MDMAP.Theme
local settingsFrame
local refreshCallbacks = {}

local function CreateCheckbox(parent, label, getFn, setFn)
    local row = CreateFrame("Button", nil, parent)
    row:SetSize(240, 24)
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
        MDMAP.RefreshMap()
    end)
    table.insert(refreshCallbacks, Sync)
    Sync()
    return row
end

local function CreateStepper(parent, label, minV, maxV, step, fmt, getFn, setFn)
    local row = CreateFrame("Frame", nil, parent)
    row:SetSize(240, 26)
    local lbl = row:CreateFontString(nil, "OVERLAY")
    Theme.ApplyFont(lbl, "regular", 11)
    lbl:SetPoint("LEFT", 0, 0)
    lbl:SetText(label)
    lbl:SetTextColor(0.86, 0.90, 0.96, 0.90)

    local plus = Theme.CreatePillBtn(row, { width = 22, height = 20, text = "+", variant = "slate", fontSize = 11 }, function()
        setFn(math.min(maxV, getFn() + step))
        MDMAP.RefreshSettings()
        MDMAP.RefreshMap()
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
        MDMAP.RefreshSettings()
        MDMAP.RefreshMap()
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

function MDMAP.RefreshSettings()
    for _, fn in ipairs(refreshCallbacks) do fn() end
    if MDMAP._themeBtn and MDMAP._themeBtn.RefreshValue then MDMAP._themeBtn:RefreshValue() end
end

local function BuildSettingsFrame()
    local db = MDMAP.InitDB()
    local f = CreateFrame("Frame", "MyDruidMapForeverSettingsFrame", UIParent, Theme.BACKDROP_TEMPLATE)
    f:SetSize(520, 340)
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
            MDMAP.InitDB().settingsPoint = { p, "UIParent", rp, math.floor((x or 0) + 0.5), math.floor((y or 0) + 0.5) }
        end
    end)
    Theme.ApplyGlassSkin(f)
    if type(_G.UISpecialFrames) == "table" then
        table.insert(_G.UISpecialFrames, "MyDruidMapForeverSettingsFrame")
    end

    local title = f:CreateFontString(nil, "OVERLAY")
    Theme.ApplyFont(title, "bold", 15)
    title:SetPoint("TOPLEFT", 18, -14)
    title:SetText("MY DRUID MAP FOREVER")
    title:SetTextColor(0.863, 0.655, 0.498, 1)

    local sub = f:CreateFontString(nil, "OVERLAY")
    Theme.ApplyFont(sub, "regular", 10.5)
    sub:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -2)
    sub:SetText("Квадратная карта в стиле MY Forever с веточками и когтями друида")
    sub:SetTextColor(0.82, 0.86, 0.92, 0.72)

    local closeBtn = Theme.CreateCloseBtn(f, 24, function() f:Hide() end)
    closeBtn:SetPoint("TOPRIGHT", -12, -12)

    local well = CreateFrame("Frame", nil, f, Theme.BACKDROP_TEMPLATE)
    well:SetPoint("TOPLEFT", 14, -52)
    well:SetPoint("BOTTOMRIGHT", -14, 52)
    Theme.ApplyWellSkin(well)

    local yLeft, yRight = -14, -14
    local function AddLeft(w) w:SetPoint("TOPLEFT", well, "TOPLEFT", 14, yLeft); yLeft = yLeft - 28 end
    local function AddRight(w) w:SetPoint("TOPLEFT", well, "TOPLEFT", 254, yRight); yRight = yRight - 30 end

    AddLeft(CreateCheckbox(well, "Включить оформление карты", function() return MDMAP.InitDB().enabled ~= false end, function(v)
        MDMAP.InitDB().enabled = v
    end))
    AddLeft(CreateCheckbox(well, "Закрепить миникарту", function() return MDMAP.InitDB().locked == true end, function(v)
        MDMAP.SetLocked(v)
    end))
    AddLeft(CreateCheckbox(well, "Показывать название зоны", function() return MDMAP.InitDB().showZone ~= false end, function(v)
        MDMAP.InitDB().showZone = v
    end))
    AddLeft(CreateCheckbox(well, "Показывать координаты (X, Y)", function() return MDMAP.InitDB().showCoords ~= false end, function(v)
        MDMAP.InitDB().showCoords = v
    end))
    AddLeft(CreateCheckbox(well, "Показывать часы", function() return MDMAP.InitDB().showClock ~= false end, function(v)
        MDMAP.InitDB().showClock = v
    end))
    AddLeft(CreateCheckbox(well, "Скрыть лишние рамки Blizzard", function() return MDMAP.InitDB().hideStockClutter ~= false end, function(v)
        MDMAP.InitDB().hideStockClutter = v
    end))

    AddRight(CreateStepper(well, "Размер карты", 140, 320, 8, "%d", function() return MDMAP.InitDB().size or 196 end, function(v)
        MDMAP.InitDB().size = v
    end))
    AddRight(CreateStepper(well, "Масштаб", 0.7, 1.5, 0.05, "%.2f", function() return MDMAP.InitDB().scale or 1.0 end, function(v)
        MDMAP.InitDB().scale = v
    end))

    local themeBtn = Theme.CreatePillBtn(well, { width = 220, height = 24, text = "Тема", variant = "bronze", fontSize = 10.5 }, function(self)
        if MDMAP.CycleTheme then MDMAP.CycleTheme() end
    end)
    themeBtn:SetPoint("TOPLEFT", well, "TOPLEFT", 254, yRight)
    yRight = yRight - 30
    function themeBtn:RefreshValue()
        local p = (Theme.PRESETS and Theme.PRESETS[MDMAP.InitDB().themePreset or "feral_cat"]) or Theme.PRESETS.feral_cat
        if p then self:SetPillText("Тема: " .. p.name) end
    end
    themeBtn:RefreshValue()
    MDMAP._themeBtn = themeBtn

    local resetBtn = Theme.CreatePillBtn(f, { width = 150, height = 28, text = "Сбросить позицию", variant = "crimson", fontSize = 11 }, function()
        MDMAP.ResetPosition()
    end)
    resetBtn:SetPoint("BOTTOMRIGHT", -14, 14)

    settingsFrame = f
    MDMAP.settingsFrame = f
    f:Hide()
    return f
end

function MDMAP.ToggleSettings()
    if not settingsFrame then BuildSettingsFrame() end
    if settingsFrame:IsShown() then
        settingsFrame:Hide()
    else
        MDMAP.RefreshSettings()
        settingsFrame:Show()
        if settingsFrame.Raise then pcall(settingsFrame.Raise, settingsFrame) end
    end
end
