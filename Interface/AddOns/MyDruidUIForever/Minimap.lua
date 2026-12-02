local _, MDU = ...

local Theme = MDU.Theme
local minimapBtn = nil

local function UpdateMinimapPosition(btn, angle)
    if not btn or not Minimap then return end
    local rad = math.rad(angle or 195)
    local radius = 80
    if Minimap.GetWidth then
        local mw = Minimap:GetWidth()
        if type(mw) == "number" and mw > 40 then
            radius = (mw * 0.5) + 10
        end
    end
    btn:ClearAllPoints()
    btn:SetPoint("CENTER", Minimap, "CENTER", math.cos(rad) * radius, math.sin(rad) * radius)
end

function MDU.EnsureMinimapButton()
    local db = MDU.InitDB()
    if not Minimap then return end
    if not minimapBtn then
        local b = CreateFrame("Button", "MyDruidUIForeverMinimapBtn", Minimap, Theme.BACKDROP_TEMPLATE)
        b:SetSize(31, 31)
        b:SetFrameStrata("MEDIUM")
        b:SetFrameLevel(8)
        b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        b:RegisterForDrag("LeftButton")

        Theme.ApplyBackdrop(b, 0.055, 0.071, 0.102, 0.96, 0.863, 0.655, 0.498, 0.92, 1)

        local ic = b:CreateTexture(nil, "ARTWORK")
        ic:SetPoint("TOPLEFT", 2, -2)
        ic:SetPoint("BOTTOMRIGHT", -2, 2)
        ic:SetTexture(MDU.MEDIA.catDruid)
        if b.CreateMaskTexture and ic.AddMaskTexture and MDU.MEDIA.circleMask then
            local m = b:CreateMaskTexture()
            m:SetTexture(MDU.MEDIA.circleMask)
            m:SetAllPoints(ic)
            pcall(ic.AddMaskTexture, ic, m)
        end

        b:SetScript("OnDragStart", function(self)
            self._dragging = true
            self:SetScript("OnUpdate", function()
                if not Minimap or not Minimap.GetCenter then return end
                local mx, my = Minimap:GetCenter()
                local cx, cy = GetCursorPosition()
                local sc = Minimap.GetEffectiveScale and Minimap:GetEffectiveScale() or 1
                cx, cy = cx / sc, cy / sc
                local ang = math.deg(math.atan2(cy - my, cx - mx))
                MDU.InitDB().minimap.angle = ang
                UpdateMinimapPosition(self, ang)
            end)
        end)

        b:SetScript("OnDragStop", function(self)
            self:SetScript("OnUpdate", nil)
            self._ignoreNextClick = true
            self._dragging = false
        end)

        b:SetScript("OnClick", function(self, button)
            if self._ignoreNextClick then
                self._ignoreNextClick = nil
                return
            end
            if button == "RightButton" then
                MDU.SafeReloadUI()
            else
                MDU.ToggleUI()
            end
        end)

        b:SetScript("OnEnter", function(self)
            if not GameTooltip then return end
            GameTooltip:SetOwner(self, "ANCHOR_LEFT")
            GameTooltip:AddLine("My Druid UI Forever", 0.863, 0.655, 0.498)
            GameTooltip:AddLine("ЛКМ: Открыть центр управления", 0.95, 0.96, 0.99)
            GameTooltip:AddLine("ПКМ: Перезагрузить интерфейс (/reload)", 0.36, 0.90, 0.62)
            GameTooltip:AddLine("Перетащите: переместить вокруг миникарты", 0.65, 0.72, 0.82)
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function()
            if GameTooltip then GameTooltip:Hide() end
        end)

        minimapBtn = b
        MDU.minimapBtn = b
    end

    UpdateMinimapPosition(minimapBtn, db.minimap.angle)
    if db.minimap.hide then
        minimapBtn:Hide()
    else
        minimapBtn:Show()
    end
end
