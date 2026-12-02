local _, MBF = ...

local Utils = MBF.Utils
local Icons = {}
MBF.Icons = Icons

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

local function ApplyBorderColor(widget, color)
    if color then
        widget:SetBackdropBorderColor(color.r, color.g, color.b, color.a or 1)
        if widget.staticBar then
            widget.staticBar:SetVertexColor(color.r, color.g, color.b, 0.9)
        end
    end
end

local function CreateIconWidget(parent)
    local f = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    f:SetBackdrop(BACKDROP_SOLID)

    local tex = f:CreateTexture(nil, "ARTWORK")
    tex:SetPoint("TOPLEFT", 1, -1)
    tex:SetPoint("BOTTOMRIGHT", -1, 1)
    tex:SetTexCoord(0.06, 0.94, 0.06, 0.94)
    f.icon = tex

    local cd = CreateFrame("Cooldown", nil, f, "CooldownFrameTemplate")
    cd:SetAllPoints(tex)
    cd:SetDrawEdge(false)
    cd:SetHideCountdownNumbers(true)
    if cd.SetSwipeColor then cd:SetSwipeColor(0, 0, 0, 0.58) end
    f.cooldown = cd

    local overlayHost = CreateFrame("Frame", nil, f)
    overlayHost:SetAllPoints(f)
    if overlayHost.EnableMouse then overlayHost:EnableMouse(false) end
    if overlayHost.SetFrameLevel and cd.GetFrameLevel then
        overlayHost:SetFrameLevel((cd:GetFrameLevel() or 2) + 2)
    end
    f.overlayHost = overlayHost

    -- Subtle top edge bevel highlight
    local gloss = overlayHost:CreateTexture(nil, "OVERLAY")
    gloss:SetPoint("TOPLEFT", tex, "TOPLEFT", 0, 0)
    gloss:SetPoint("TOPRIGHT", tex, "TOPRIGHT", 0, 0)
    gloss:SetHeight(1)
    gloss:SetTexture("Interface\\Buttons\\WHITE8x8")
    gloss:SetVertexColor(1, 1, 1, 0.18)
    f.gloss = gloss

    -- Static indicator bar for permanent / unknown-duration auras
    local staticBar = overlayHost:CreateTexture(nil, "OVERLAY")
    staticBar:SetPoint("BOTTOMLEFT", tex, "BOTTOMLEFT", 0, 0)
    staticBar:SetPoint("BOTTOMRIGHT", tex, "BOTTOMRIGHT", 0, 0)
    staticBar:SetHeight(2)
    staticBar:SetTexture("Interface\\Buttons\\WHITE8x8")
    staticBar:Hide()
    f.staticBar = staticBar

    -- Hover highlight
    local hover = overlayHost:CreateTexture(nil, "OVERLAY")
    hover:SetAllPoints(tex)
    hover:SetTexture("Interface\\Buttons\\WHITE8x8")
    hover:SetVertexColor(1, 1, 1, 0.14)
    hover:Hide()
    f.hover = hover

    local stacks = overlayHost:CreateFontString(nil, "OVERLAY")
    stacks:SetPoint("BOTTOMRIGHT", tex, "BOTTOMRIGHT", -1, 1)
    stacks:SetJustifyH("RIGHT")
    stacks:SetShadowOffset(1, -1)
    stacks:SetShadowColor(0, 0, 0, 0.95)
    f.stacksText = stacks

    local timer = overlayHost:CreateFontString(nil, "OVERLAY")
    timer:SetPoint("BOTTOM", f, "TOP", 0, 2)
    timer:SetJustifyH("CENTER")
    timer:SetShadowOffset(1, -1)
    timer:SetShadowColor(0, 0, 0, 0.95)
    f.timerText = timer

    function f:UpdateThresholdColor(remaining, warnColor)
        if warnColor then
            ApplyBorderColor(self, warnColor)
        elseif self.baseBorderColor then
            ApplyBorderColor(self, self.baseBorderColor)
        end
    end

    f:SetScript("OnEnter", function(self)
        self.hover:Show()
        if not self.auraEntry or self.auraEntry.isPreview then
            return
        end
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOMRIGHT")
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

function Icons:Acquire(parent)
    local widget = table_remove(pool)
    if not widget then
        widget = CreateIconWidget(parent)
    else
        widget:SetParent(parent)
    end
    widget:Show()
    return widget
end

function Icons:Release(widget)
    if not widget then
        return
    end
    if MBF.Timers then
        MBF.Timers:Unregister(widget)
    end
    widget.auraEntry = nil
    widget.baseBorderColor = nil
    widget.hover:Hide()
    widget.staticBar:Hide()
    widget:Hide()
    widget:ClearAllPoints()
    table_insert(pool, widget)
end

function Icons:Bind(widget, entry, panelCfg, isCompact, baseColor)
    local app = MBF.db.appearance
    local baseSize = panelCfg.iconSize or 32
    local size = isCompact and math.max(18, math.floor(baseSize * 0.72 + 0.5)) or baseSize

    widget:SetSize(size, size)
    widget:SetBackdropColor(app.bgColor.r, app.bgColor.g, app.bgColor.b, app.bgColor.a)
    widget.baseBorderColor = baseColor or app.borderColor
    ApplyBorderColor(widget, widget.baseBorderColor)

    local fontSize = isCompact and math.max(9, (app.fontSize or 11) - 1) or (app.fontSize or 11)
    if not pcall(widget.timerText.SetFont, widget.timerText, app.font, fontSize, "OUTLINE") then
        if MBF.Theme then MBF.Theme.ApplyFont(widget.timerText, "bold", fontSize, "OUTLINE") end
    end
    if not pcall(widget.stacksText.SetFont, widget.stacksText, app.font, math.max(9, fontSize - 1), "OUTLINE") then
        if MBF.Theme then MBF.Theme.ApplyFont(widget.stacksText, "bold", math.max(9, fontSize - 1), "OUTLINE") end
    end

    if isCompact then
        widget.timerText:ClearAllPoints()
        widget.timerText:SetPoint("CENTER", widget, "CENTER", 0, 0)
    else
        widget.timerText:ClearAllPoints()
        widget.timerText:SetPoint("BOTTOM", widget, "TOP", 0, 3)
    end

    widget.auraEntry = entry
    if widget.icon.SetTexCoord then widget.icon:SetTexCoord(0.06, 0.94, 0.06, 0.94) end
    widget.icon:SetTexture(entry.icon or FALLBACK_ICON)

    -- Stacks (secret-safe)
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

    -- Cooldown / Duration (secret-safe for Forever 16001 / Midnight 12.1)
    local isSecretTime = Utils.IsSecret(entry.duration) or Utils.IsSecret(entry.expirationTime)
    local hasDuration = false
    if entry.durationObject and widget.cooldown.SetCooldownFromDurationObject then
        pcall(widget.cooldown.SetCooldownFromDurationObject, widget.cooldown, entry.durationObject)
        if widget.cooldown.SetHideCountdownNumbers then
            widget.cooldown:SetHideCountdownNumbers(not isSecretTime)
        end
        widget.cooldown:Show()
        hasDuration = true
    elseif not isSecretTime and entry.duration and entry.duration > 0 and entry.expirationTime and entry.expirationTime > 0 then
        widget.cooldown:SetCooldown(entry.expirationTime - entry.duration, entry.duration)
        if widget.cooldown.SetHideCountdownNumbers then
            widget.cooldown:SetHideCountdownNumbers(true)
        end
        widget.cooldown:Show()
        hasDuration = true
    else
        widget.cooldown:Clear()
        widget.cooldown:Hide()
    end

    if not hasDuration then
        widget.staticBar:Show()
    else
        widget.staticBar:Hide()
    end

    if MBF.Timers then
        MBF.Timers:Register(widget, entry)
    end
end
