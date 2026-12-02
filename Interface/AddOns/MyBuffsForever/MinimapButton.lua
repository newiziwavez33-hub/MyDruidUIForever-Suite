local _, MBF = ...

-- Lua 5.1 в WoW не содержит math.atan2 (удалён) — совместимый шим
local function __atan2(y, x)
    if x == nil then x = 0 end
    if x > 0 then return math.atan(y / x) end
    if x < 0 and y >= 0 then return math.atan(y / x) + math.pi end
    if x < 0 and y < 0 then return math.atan(y / x) - math.pi end
    if x == 0 and y > 0 then return math.pi / 2 end
    if x == 0 and y < 0 then return -math.pi / 2 end
    return 0
end
if not math.atan2 then math.atan2 = __atan2 end

local MinimapButton = {}
MBF.MinimapButton = MinimapButton

local button = nil
local math_cos = math.cos
local math_sin = math.sin
local math_rad = math.rad
local math_deg = math.deg
local math_atan2 = math.atan2
local math_max = math.max

local BUTTON_SIZE = 31

local function UpdatePosition()
    if not button or not Minimap or not MBF.db then
        return
    end
    local cfg = MBF.db.minimap
    local angle = math_rad(cfg and cfg.angle or 225)
    -- Place strictly outside the minimap frame so it never overlaps the map
    local mapHalf = math_max(Minimap:GetWidth() or 140, Minimap:GetHeight() or 140) * 0.5
    local radius = mapHalf + (BUTTON_SIZE * 0.5) + 4

    local x = math_cos(angle) * radius
    local y = math_sin(angle) * radius
    button:ClearAllPoints()
    button:SetPoint("CENTER", Minimap, "CENTER", x, y)
end

local function OnDragUpdate()
    if not Minimap or not MBF.db then
        return
    end
    local mx, my = Minimap:GetCenter()
    local cx, cy = GetCursorPosition()
    local scale = Minimap:GetEffectiveScale()
    cx, cy = cx / scale, cy / scale

    local angle = math_deg(math_atan2(cy - my, cx - mx))
    MBF.db.minimap.angle = angle
    UpdatePosition()
end

local function CreateButton()
    if not Minimap then
        return nil
    end

    local btn = CreateFrame("Button", "MyBuffsForeverMinimapButton", Minimap)
    btn:SetSize(BUTTON_SIZE, BUTTON_SIZE)
    btn:SetFrameStrata("MEDIUM")
    btn:SetFrameLevel(8)

    local bg = btn:CreateTexture(nil, "BACKGROUND")
    bg:SetSize(20, 20)
    bg:SetPoint("TOPLEFT", 6, -5)
    bg:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
    bg:SetVertexColor(0.05, 0.06, 0.08, 0.95)

    local icon = btn:CreateTexture(nil, "ARTWORK")
    icon:SetSize(18, 18)
    icon:SetPoint("TOPLEFT", 7, -5)
    icon:SetTexture((MBF.MEDIA and MBF.MEDIA.icon) or "Interface\\AddOns\\MyBuffsForever\\Media\\icon")
    icon:SetTexCoord(0.06, 0.94, 0.06, 0.94)
    if icon.SetMask then
        icon:SetMask((MBF.MEDIA and MBF.MEDIA.circleMask) or "Interface\\CharacterFrame\\TempPortraitAlphaMask")
    end
    btn.icon = icon

    local border = btn:CreateTexture(nil, "OVERLAY")
    border:SetSize(53, 53)
    border:SetPoint("TOPLEFT", 0, 0)
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    btn.border = border

    btn:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight", "ADD")

    btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    btn:RegisterForDrag("LeftButton")

    btn:SetScript("OnDragStart", function(self)
        self.isDragging = true
        self:SetScript("OnUpdate", OnDragUpdate)
    end)

    btn:SetScript("OnDragStop", function(self)
        self:SetScript("OnUpdate", nil)
        self.isDragging = false
        self._lastDragStopAt = GetTime and GetTime() or 0
    end)

    btn:SetScript("OnClick", function(self, mouseButton)
        if self.isDragging or (self._lastDragStopAt and GetTime and (GetTime() - self._lastDragStopAt) < 0.08) then
            return
        end
        if mouseButton == "LeftButton" then
            if IsShiftKeyDown() then
                if MBF.Commands then
                    MBF.Commands:TogglePreview()
                end
            else
                if MBF.Settings then
                    MBF.Settings:Toggle()
                end
            end
        elseif mouseButton == "RightButton" then
            if MBF.Commands then
                MBF.Commands:SetUnlocked(not MBF.isUnlocked)
            end
        end
    end)

    btn:SetScript("OnEnter", function(self)
        local L = MBF.L
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:AddLine(L.ADDON_NAME, 0.863, 0.655, 0.498)
        GameTooltip:AddLine(L.MINIMAP_LCLICK, 0.9, 0.9, 0.9)
        GameTooltip:AddLine(L.MINIMAP_RCLICK, 0.9, 0.9, 0.9)
        GameTooltip:AddLine(L.MINIMAP_SCLICK, 0.9, 0.9, 0.9)
        GameTooltip:AddLine(L.MINIMAP_DRAG, 0.7, 0.7, 0.7)
        GameTooltip:Show()
    end)

    btn:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)

    return btn
end

function MinimapButton:Refresh()
    if not MBF.db then
        return
    end
    if not button then
        button = CreateButton()
    end
    if not button then
        return
    end
    if MBF.db.minimap and MBF.db.minimap.hide then
        button:Hide()
    else
        UpdatePosition()
        button:Show()
    end
end

MBF:RegisterCallback("ADDON_READY", MinimapButton, function(self)
    self:Refresh()
end)

MBF:RegisterCallback("REFRESH_ALL", MinimapButton, function(self)
    self:Refresh()
end)
