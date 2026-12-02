local _, MDC = ...

local Theme = MDC.Theme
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
        MDC.RefreshChat()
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
        MDC.RefreshSettings()
        MDC.RefreshChat()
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
        MDC.RefreshSettings()
        MDC.RefreshChat()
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

function MDC.RefreshSettings()
    for _, fn in ipairs(refreshCallbacks) do fn() end
    if MDC._themeBtn and MDC._themeBtn.RefreshValue then MDC._themeBtn:RefreshValue() end
end

local function BuildSettingsFrame()
    local db = MDC.InitDB()
    local f = CreateFrame("Frame", "MyDruidChatForeverSettingsFrame", UIParent, Theme.BACKDROP_TEMPLATE)
    f:SetSize(520, 350)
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
            MDC.InitDB().settingsPoint = { p, "UIParent", rp, math.floor((x or 0) + 0.5), math.floor((y or 0) + 0.5) }
        end
    end)
    Theme.ApplyGlassSkin(f)
    if type(_G.UISpecialFrames) == "table" then
        table.insert(_G.UISpecialFrames, "MyDruidChatForeverSettingsFrame")
    end

    local title = f:CreateFontString(nil, "OVERLAY")
    Theme.ApplyFont(title, "bold", 15)
    title:SetPoint("TOPLEFT", 18, -14)
    title:SetText("MY DRUID CHAT FOREVER")
    title:SetTextColor(0.863, 0.655, 0.498, 1)

    local sub = f:CreateFontString(nil, "OVERLAY")
    Theme.ApplyFont(sub, "regular", 10.5)
    sub:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -2)
    sub:SetText("Оформление чата с веточками и когтями, копированием и ссылками")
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

    AddLeft(CreateCheckbox(well, "Включить оформление чата", function() return MDC.InitDB().enabled ~= false end, function(v)
        MDC.InitDB().enabled = v
    end))
    AddLeft(CreateCheckbox(well, "Закрепить окно чата", function() return MDC.InitDB().locked == true end, function(v)
        MDC.InitDB().locked = v
    end))
    AddLeft(CreateCheckbox(well, "Показывать время [ЧЧ:ММ]", function() return MDC.InitDB().showTimestamps ~= false end, function(v)
        MDC.InitDB().showTimestamps = v
    end))
    AddLeft(CreateCheckbox(well, "Короткие названия каналов", function() return MDC.InitDB().shortChannels ~= false end, function(v)
        MDC.InitDB().shortChannels = v
    end))
    AddLeft(CreateCheckbox(well, "Кликабельные ссылки (URL)", function() return MDC.InitDB().detectUrls ~= false end, function(v)
        MDC.InitDB().detectUrls = v
    end))
    AddLeft(CreateCheckbox(well, "Контур шрифта (OUTLINE)", function() return MDC.InitDB().fontOutline == true end, function(v)
        MDC.InitDB().fontOutline = v
    end))
    AddLeft(CreateCheckbox(well, "Звук при личном сообщении", function() return MDC.InitDB().whisperSound ~= false end, function(v)
        MDC.InitDB().whisperSound = v
    end))
    AddLeft(CreateCheckbox(well, "Скрыть лишние кнопки Blizzard", function() return MDC.InitDB().hideBlizzardButtons ~= false end, function(v)
        MDC.InitDB().hideBlizzardButtons = v
    end))

    AddRight(CreateStepper(well, "Размер шрифта", 10, 22, 1, "%d", function() return MDC.InitDB().fontSize or 13 end, function(v)
        MDC.InitDB().fontSize = v
    end))
    AddRight(CreateStepper(well, "Прозрачность фона", 0.2, 1.0, 0.05, "%.2f", function() return MDC.InitDB().bgAlpha or 0.76 end, function(v)
        MDC.InitDB().bgAlpha = v
    end))

    local themeBtn = Theme.CreatePillBtn(well, { width = 220, height = 24, text = "Тема", variant = "bronze", fontSize = 10.5 }, function(self)
        if MDC.CycleTheme then MDC.CycleTheme() end
    end)
    themeBtn:SetPoint("TOPLEFT", well, "TOPLEFT", 254, yRight)
    yRight = yRight - 30
    function themeBtn:RefreshValue()
        local p = (Theme.PRESETS and Theme.PRESETS[MDC.InitDB().themePreset or "obsidian"]) or Theme.PRESETS.obsidian
        if p then self:SetPillText("Тема: " .. p.name) end
    end
    themeBtn:RefreshValue()
    MDC._themeBtn = themeBtn

    local copyBtn = Theme.CreatePillBtn(f, { width = 160, height = 28, text = "Копировать чат", variant = "bronze", fontSize = 11 }, function()
        if MDC.OpenCopyWindow then MDC.OpenCopyWindow() end
    end)
    copyBtn:SetPoint("BOTTOMLEFT", 14, 14)

    local resetBtn = Theme.CreatePillBtn(f, { width = 150, height = 28, text = "Сбросить позицию", variant = "crimson", fontSize = 11 }, function()
        if MDC.ResetPosition then MDC.ResetPosition() end
    end)
    resetBtn:SetPoint("BOTTOMRIGHT", -14, 14)

    settingsFrame = f
    MDC.settingsFrame = f
    f:Hide()
    return f
end

function MDC.ToggleSettings()
    if not settingsFrame then BuildSettingsFrame() end
    if settingsFrame:IsShown() then
        settingsFrame:Hide()
    else
        MDC.RefreshSettings()
        settingsFrame:Show()
        if settingsFrame.Raise then pcall(settingsFrame.Raise, settingsFrame) end
    end
end
