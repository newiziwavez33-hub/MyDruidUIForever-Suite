local _, MBF = ...

local Utils = MBF.Utils
local Bars = {}
MBF.Bars = Bars

local pool = {}
local table_insert = table.insert
local table_remove = table.remove

local FALLBACK_ICON = "Interface\\Icons\\INV_Misc_QuestionMark"
local BACKDROP_SOLID = {
    bgFile = "Interface\\Buttons\\WHITE8x8",
    edgeFile = "Interface\\Buttons\\WHITE8x8",
    edgeSize = 1,
    insets = { left = 1, right = 1, top = 1, bottom = 1 },
}

local function CreateBarWidget(parent)
    local f = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    f:SetBackdrop(BACKDROP_SOLID)

    local iconFrame = CreateFrame("Frame", nil, f, "BackdropTemplate")
    iconFrame:SetBackdrop(BACKDROP_SOLID)
    iconFrame:SetPoint("LEFT", f, "LEFT", 0, 0)
    f.iconFrame = iconFrame

    local tex = iconFrame:CreateTexture(nil, "ARTWORK")
    tex:SetPoint("TOPLEFT", 1, -1)
    tex:SetPoint("BOTTOMRIGHT", -1, 1)
    tex:SetTexCoord(0.06, 0.94, 0.06, 0.94)
    f.icon = tex

    local bar = CreateFrame("StatusBar", nil, f)
    bar:SetStatusBarTexture("Interface\\Buttons\\WHITE8x8")
    bar:SetPoint("TOPLEFT", iconFrame, "TOPRIGHT", 2, -1)
    bar:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -1, 1)
    if bar.SetFrameLevel and f.GetFrameLevel then
        bar:SetFrameLevel((f:GetFrameLevel() or 1) + 1)
    end
    bar:SetMinMaxValues(0, 1)
    bar:SetValue(1)
    f.bar = bar

    local gloss = bar:CreateTexture(nil, "ARTWORK")
    gloss:SetPoint("TOPLEFT", bar, "TOPLEFT", 0, 0)
    gloss:SetPoint("TOPRIGHT", bar, "TOPRIGHT", 0, 0)
    gloss:SetHeight(1)
    gloss:SetTexture("Interface\\Buttons\\WHITE8x8")
    gloss:SetVertexColor(1, 1, 1, 0.14)

    local hover = f:CreateTexture(nil, "OVERLAY")
    hover:SetAllPoints(f)
    hover:SetTexture("Interface\\Buttons\\WHITE8x8")
    hover:SetVertexColor(1, 1, 1, 0.10)
    hover:Hide()
    f.hover = hover

    local nameText = bar:CreateFontString(nil, "OVERLAY")
    nameText:SetPoint("LEFT", bar, "LEFT", 4, 0)
    nameText:SetPoint("RIGHT", bar, "RIGHT", -44, 0)
    nameText:SetJustifyH("LEFT")
    nameText:SetWordWrap(false)
    f.nameText = nameText

    local timerText = bar:CreateFontString(nil, "OVERLAY")
    timerText:SetPoint("RIGHT", bar, "RIGHT", -4, 0)
    timerText:SetJustifyH("RIGHT")
    f.timerText = timerText

    local stacksText = iconFrame:CreateFontString(nil, "OVERLAY")
    stacksText:SetPoint("BOTTOMRIGHT", iconFrame, "BOTTOMRIGHT", -1, 1)
    stacksText:SetJustifyH("RIGHT")
    f.stacksText = stacksText

    function f:UpdateThresholdColor(remaining, warnColor)
        local c = warnColor or self.baseBarColor
        if c then
            self.bar:SetStatusBarColor(c.r, c.g, c.b, c.a or 0.9)
        end
    end

    f:SetScript("OnEnter", function(self)
        self.hover:Show()
        if not self.auraEntry or self.auraEntry.isPreview then
            return
        end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        local unit = self.auraEntry.unit
        local id = self.auraEntry.auraInstanceID
        if unit and id and GameTooltip.SetUnitAuraByAuraInstanceID then
            pcall(GameTooltip.SetUnitAuraByAuraInstanceID, GameTooltip, unit, id)
        elseif self.auraEntry.name and not Utils.IsSecret(self.auraEntry.name) then
            GameTooltip:SetText(self.auraEntry.name)
        end
        GameTooltip:Show()
    end)

    f:SetScript("OnLeave", function(self)
        self.hover:Hide()
        GameTooltip:Hide()
    end)

    if f.RegisterForDrag then f:RegisterForDrag("LeftButton") end
    f:SetScript("OnDragStart", function(self)
        if self._panelRef and self._panelRef._startDrag then
            self._panelRef._startDrag()
        end
    end)
    f:SetScript("OnDragStop", function(self)
        if self._panelRef and self._panelRef._stopDrag then
            self._panelRef._stopDrag()
        end
    end)

    return f
end

function Bars:Acquire(parent)
    local widget = table_remove(pool)
    if not widget then
        widget = CreateBarWidget(parent)
    else
        widget:SetParent(parent)
    end
    widget:Show()
    return widget
end

function Bars:Release(widget)
    if not widget then
        return
    end
    if MBF.Timers then
        MBF.Timers:Unregister(widget)
    end
    widget.auraEntry = nil
    widget.baseBarColor = nil
    widget.hover:Hide()
    widget:Hide()
    widget:ClearAllPoints()
    table_insert(pool, widget)
end

function Bars:Bind(widget, entry, panelCfg, baseColor)
    local app = MBF.db.appearance
    local width = panelCfg.barWidth or 180
    local height = panelCfg.barHeight or 20

    widget:SetSize(width, height)
    widget.iconFrame:SetSize(height, height)

    widget:SetBackdropColor(app.bgColor.r, app.bgColor.g, app.bgColor.b, app.bgColor.a)
    widget:SetBackdropBorderColor(app.borderColor.r, app.borderColor.g, app.borderColor.b, app.borderColor.a)
    widget.iconFrame:SetBackdropColor(app.bgColor.r, app.bgColor.g, app.bgColor.b, app.bgColor.a)
    widget.iconFrame:SetBackdropBorderColor(app.borderColor.r, app.borderColor.g, app.borderColor.b, app.borderColor.a)

    widget.baseBarColor = baseColor or app.buffColor
    widget.bar:SetStatusBarColor(widget.baseBarColor.r, widget.baseBarColor.g, widget.baseBarColor.b, 0.85)

    if not pcall(widget.nameText.SetFont, widget.nameText, app.font, app.fontSize, "OUTLINE") then
        if MBF.Theme then MBF.Theme.ApplyFont(widget.nameText, "semibold", app.fontSize, "OUTLINE") end
    end
    if not pcall(widget.timerText.SetFont, widget.timerText, app.font, app.fontSize, "OUTLINE") then
        if MBF.Theme then MBF.Theme.ApplyFont(widget.timerText, "bold", app.fontSize, "OUTLINE") end
    end
    if not pcall(widget.stacksText.SetFont, widget.stacksText, app.font, math.max(9, app.fontSize - 1), "OUTLINE") then
        if MBF.Theme then MBF.Theme.ApplyFont(widget.stacksText, "bold", math.max(9, app.fontSize - 1), "OUTLINE") end
    end

    widget.auraEntry = entry
    widget.icon:SetTexture(entry.icon or FALLBACK_ICON)

    -- Name (FontString:SetText accepts secret strings natively)
    if entry.name ~= nil then
        widget.nameText:SetText(entry.name)
    else
        widget.nameText:SetText("")
    end

    -- Stacks
    local apps = entry.applications
    if apps == nil then
        widget.stacksText:SetText("")
    elseif Utils.IsSecret(apps) then
        widget.stacksText:SetText(apps)
    elseif apps > 1 then
        widget.stacksText:SetText(apps)
    else
        widget.stacksText:SetText("")
    end

    -- Smooth C++ timer bar when DurationObject is available
    if entry.durationObject and widget.bar.SetTimerDuration then
        local dir = Enum and Enum.StatusBarTimerDirection and Enum.StatusBarTimerDirection.RemainingTime
        if dir ~= nil then
            pcall(widget.bar.SetTimerDuration, widget.bar, entry.durationObject, nil, dir)
        else
            pcall(widget.bar.SetTimerDuration, widget.bar, entry.durationObject)
        end
    elseif Utils.IsSecret(entry.duration) or not entry.duration or entry.duration <= 0 then
        widget.bar:SetMinMaxValues(0, 1)
        widget.bar:SetValue(1)
    end

    if MBF.Timers then
        MBF.Timers:Register(widget, entry)
    end
end
