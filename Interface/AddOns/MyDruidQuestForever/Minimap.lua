local _, MDQ = ...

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


local Theme = MDQ.Theme
local minimapBtn = nil

local function UpdateMinimapPosition(btn, angle)
    if not btn or not Minimap then return end
    local rad = math.rad(angle or 210)
    local radius = 80
    if Minimap.GetWidth then
        local mw = Minimap:GetWidth()
        if type(mw) == "number" and mw > 40 then radius = (mw * 0.5) + 10 end
    end
    btn:ClearAllPoints()
    btn:SetPoint("CENTER", Minimap, "CENTER", math.cos(rad) * radius, math.sin(rad) * radius)
end

function MDQ.EnsureMinimapButton()
    local db = MDQ.InitDB()
    if not Minimap then return end
    if not minimapBtn then
        local b = CreateFrame("Button", "MyDruidQuestForeverMinimapBtn", Minimap, Theme.BACKDROP_TEMPLATE)
        b:SetSize(30, 30)
        b:SetFrameStrata("MEDIUM")
        b:SetFrameLevel(8)
        b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        b:RegisterForDrag("LeftButton")
        Theme.ApplyBackdrop(b, 0.055, 0.071, 0.102, 0.96, 0.863, 0.655, 0.498, 0.92, 1)

        local ic = b:CreateTexture(nil, "ARTWORK")
        ic:SetPoint("TOPLEFT", 2, -2)
        ic:SetPoint("BOTTOMRIGHT", -2, 2)
        ic:SetTexture("Interface\\Icons\\INV_Misc_Book_09")
        if b.CreateMaskTexture and ic.AddMaskTexture and MDQ.MEDIA.circleMask then
            local m = b:CreateMaskTexture()
            m:SetTexture(MDQ.MEDIA.circleMask)
            m:SetAllPoints(ic)
            pcall(ic.AddMaskTexture, ic, m)
        end

        b:SetScript("OnDragStart", function(self)
            self:SetScript("OnUpdate", function()
                if not Minimap or not Minimap.GetCenter then return end
                local mx, my = Minimap:GetCenter()
                local cx, cy = GetCursorPosition()
                local sc = Minimap.GetEffectiveScale and Minimap:GetEffectiveScale() or 1
                cx, cy = cx / sc, cy / sc
                local ang = math.deg(math.atan2(cy - my, cx - mx))
                MDQ.InitDB().minimap.angle = ang
                UpdateMinimapPosition(self, ang)
            end)
        end)
        b:SetScript("OnDragStop", function(self)
            self:SetScript("OnUpdate", nil)
            self._ignoreNextClick = true
        end)
        b:SetScript("OnClick", function(self, btn)
            if self._ignoreNextClick then self._ignoreNextClick = nil; return end
            if btn == "RightButton" then
                SlashCmdList["MYDRUIDQUESTFOREVER"]("lock")
            else
                MDQ.ToggleSettings()
            end
        end)
        b:SetScript("OnEnter", function(self)
            if not GameTooltip then return end
            GameTooltip:SetOwner(self, "ANCHOR_LEFT")
            GameTooltip:AddLine("My Druid Quest Forever", 0.863, 0.655, 0.498)
            GameTooltip:AddLine("ЛКМ: Открыть настройки трекера", 0.95, 0.96, 0.99)
            GameTooltip:AddLine("ПКМ: Закрепить / открепить трекер", 0.36, 0.90, 0.62)
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)

        minimapBtn = b
        MDQ.minimapBtn = b
    end

    UpdateMinimapPosition(minimapBtn, db.minimap.angle)
    if db.minimap.hide then minimapBtn:Hide() else minimapBtn:Show() end
end
