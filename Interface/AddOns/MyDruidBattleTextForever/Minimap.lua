local _, MDBT = ...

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


local Theme = MDBT.Theme
local mmBtn

local function UpdatePos()
    if not mmBtn or not Minimap then return end
    local db = MDBT.InitDB()
    if db.minimap and db.minimap.hide then mmBtn:Hide(); return end
    local angle = math.rad((db.minimap and db.minimap.angle) or 225)
    local r = ((Minimap.GetWidth and Minimap:GetWidth()) or 140) / 2 + 6
    mmBtn:ClearAllPoints()
    mmBtn:SetPoint("CENTER", Minimap, "CENTER", math.cos(angle) * r, math.sin(angle) * r)
    mmBtn:Show()
end

function MDBT.EnsureMinimapButton()
    if mmBtn or not Minimap then return end
    local b = CreateFrame("Button", "MyDruidBattleTextForeverMinimapBtn", Minimap, Theme.BACKDROP_TEMPLATE)
    b:SetSize(28, 28)
    b:SetFrameStrata("MEDIUM")
    Theme.ApplyBackdrop(b, 0.055, 0.071, 0.102, 0.95, 0.863, 0.655, 0.498, 0.78, 1)

    local icon = b:CreateTexture(nil, "ARTWORK")
    icon:SetSize(20, 20)
    icon:SetPoint("CENTER", 0, 0)
    icon:SetTexture("Interface\\Icons\\Ability_Druid_FerociousBite")
    if icon.SetTexCoord then icon:SetTexCoord(0.08, 0.92, 0.08, 0.92) end

    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b:RegisterForDrag("LeftButton")
    b:SetScript("OnDragStart", function(self) self._dragging = true end)
    b:SetScript("OnDragStop", function(self)
        self._dragging = false
        self._suppressClick = true
    end)
    b:SetScript("OnUpdate", function(self)
        if not self._dragging or not Minimap or not GetCursorPosition then return end
        local mx, my = Minimap:GetCenter()
        local cx, cy = GetCursorPosition()
        local s = (Minimap.GetEffectiveScale and Minimap:GetEffectiveScale()) or 1
        if mx and my and cx and cy then
            local deg = math.deg(math.atan2((cy / s) - my, (cx / s) - mx))
            MDBT.InitDB().minimap.angle = deg
            UpdatePos()
        end
    end)
    b:SetScript("OnClick", function(self, btn)
        if self._suppressClick then self._suppressClick = false; return end
        if btn == "RightButton" then
            if MDBT.RunTest then MDBT.RunTest() end
        else
            if MDBT.ToggleSettings then MDBT.ToggleSettings() end
        end
    end)
    b:SetScript("OnEnter", function(self)
        if not GameTooltip then return end
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:AddLine("My Druid Battle Text Forever", 0.86, 0.65, 0.50)
        GameTooltip:AddLine("ЛКМ: Настройки (/mdbt) | ПКМ: Тест боя", 0.85, 0.90, 0.96)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)

    mmBtn = b
    MDBT.minimapBtn = b
    UpdatePos()
end
