local _, MDMAP = ...

local Theme = MDMAP.Theme
local mapFrame, zoneBtn, infoBar, coordTxt, clockTxt, zoneTxt
local coordTimer = 0

local STOCK_HIDE = {
    "MinimapBorder",
    "MinimapBorderTop",
    "MinimapBackdrop",
    "MinimapCompassTexture",
    "MinimapNorthTag",
    "MinimapZoomIn",
    "MinimapZoomOut",
    "MinimapToggleButton",
    "MiniMapWorldMapButton",
    "TimeManagerClockButton",
    "MinimapZoneTextButton",
    "EUIMinimapBorder",
    "EllesmereMinimapBorder",
}

local function HideObj(obj, hide)
    if not obj then return end
    if hide then
        if obj.SetAlpha then pcall(obj.SetAlpha, obj, 0) end
        if obj.Hide then pcall(obj.Hide, obj) end
        if not obj._mdmapHooked and hooksecurefunc and obj.Show then
            obj._mdmapHooked = true
            hooksecurefunc(obj, "Show", function(self)
                if MDMAP.InitDB().hideStockClutter ~= false and MDMAP.InitDB().enabled ~= false and not self._mdmapInHide then
                    self._mdmapInHide = true
                    pcall(self.Hide, self)
                    self._mdmapInHide = nil
                end
            end)
        end
    else
        if obj.SetAlpha then pcall(obj.SetAlpha, obj, 1) end
    end
end

local function SuppressStockClutter(hide)
    for _, name in ipairs(STOCK_HIDE) do
        HideObj(_G[name], hide)
    end
    if _G.MinimapCluster then
        HideObj(_G.MinimapCluster.BorderTop, hide)
        HideObj(_G.MinimapCluster.ZoneTextButton, hide)
        HideObj(_G.MinimapCluster.Tracking, hide)
    end
    if hide then
        if C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.DisableAddOn then
            local ok, loaded = pcall(C_AddOns.IsAddOnLoaded, "EllesmereUIMinimap")
            if ok and loaded then
                pcall(C_AddOns.DisableAddOn, "EllesmereUIMinimap")
                pcall(C_AddOns.SaveAddOns)
            end
        end
    end
end

local function GetZoneColor()
    local pvp = GetZonePVPInfo and GetZonePVPInfo() or nil
    if pvp == "sanctuary" then
        return 0.42, 0.80, 1.00
    elseif pvp == "friendly" then
        return 0.28, 0.90, 0.52
    elseif pvp == "hostile" then
        return 0.96, 0.32, 0.34
    elseif pvp == "contested" then
        return 1.00, 0.72, 0.24
    elseif pvp == "arena" or pvp == "combat" then
        return 0.96, 0.32, 0.34
    end
    return 0.96, 0.86, 0.72
end

local function UpdateCoordsAndClock()
    local db = MDMAP.InitDB()
    if coordTxt then
        if db.showCoords ~= false then
            local cx, cy
            if C_Map and C_Map.GetBestMapForUnit and C_Map.GetPlayerMapPosition then
                local okM, mapId = pcall(C_Map.GetBestMapForUnit, "player")
                if okM and mapId then
                    local okP, pos = pcall(C_Map.GetPlayerMapPosition, mapId, "player")
                    if okP and pos and pos.GetXY then
                        cx, cy = pos:GetXY()
                    end
                end
            elseif GetPlayerMapPosition then
                local okP, x, y = pcall(GetPlayerMapPosition, "player")
                if okP then cx, cy = x, y end
            end
            if type(cx) == "number" and type(cy) == "number" and (cx > 0 or cy > 0) then
                coordTxt:SetText(string.format("%.1f, %.1f", cx * 100, cy * 100))
            else
                coordTxt:SetText("--, --")
            end
            coordTxt:Show()
        else
            coordTxt:Hide()
        end
    end

    if clockTxt then
        if db.showClock ~= false then
            local tStr
            if GameTime_GetTime then
                local okT, s = pcall(GameTime_GetTime, false)
                if okT and type(s) == "string" and s ~= "" then tStr = s end
            end
            if not tStr and date then
                tStr = date("%H:%M")
            end
            clockTxt:SetText(tStr or "")
            clockTxt:Show()
        else
            clockTxt:Hide()
        end
    end
end

local function BuildMapChrome()
    if not Minimap or mapFrame then return end
    local db = MDMAP.InitDB()

    _G.GetMinimapShape = function() return "SQUARE" end
    if Minimap.SetMaskTexture then
        pcall(Minimap.SetMaskTexture, Minimap, Theme.TEX_WHITE)
    end
    if Minimap.EnableMouseWheel then
        pcall(Minimap.EnableMouseWheel, Minimap, true)
    end
    if Minimap.HookScript then
        pcall(Minimap.HookScript, Minimap, "OnMouseWheel", function(self, delta)
            if delta > 0 then
                if Minimap_ZoomIn then pcall(Minimap_ZoomIn) elseif self.SetZoom and self.GetZoom then pcall(self.SetZoom, self, math.min(5, (self:GetZoom() or 0) + 1)) end
            elseif delta < 0 then
                if Minimap_ZoomOut then pcall(Minimap_ZoomOut) elseif self.SetZoom and self.GetZoom then pcall(self.SetZoom, self, math.max(0, (self:GetZoom() or 0) - 1)) end
            end
        end)
    end

    local f = CreateFrame("Frame", "MyDruidMapForeverFrame", Minimap, Theme.BACKDROP_TEMPLATE)
    f:SetPoint("TOPLEFT", Minimap, "TOPLEFT", -3, 3)
    f:SetPoint("BOTTOMRIGHT", Minimap, "BOTTOMRIGHT", 3, -3)
    f:SetFrameStrata("LOW")
    if f.SetFrameLevel and Minimap.GetFrameLevel then
        f:SetFrameLevel(math.max(1, (Minimap:GetFrameLevel() or 2) - 1))
    end

    -- 3-slice Druid branches & claws crown along the top edge
    local dLeft = f:CreateTexture(nil, "OVERLAY")
    dLeft:SetPoint("TOPLEFT", f, "TOPLEFT", -20, 12)
    dLeft:SetSize(44, 34)
    dLeft:SetTexture(MDMAP.MEDIA.druidLeft)
    f._druidLeft = dLeft

    local dRight = f:CreateTexture(nil, "OVERLAY")
    dRight:SetPoint("TOPRIGHT", f, "TOPRIGHT", 20, 12)
    dRight:SetSize(44, 34)
    dRight:SetTexture(MDMAP.MEDIA.druidRight)
    f._druidRight = dRight

    local dMid = f:CreateTexture(nil, "OVERLAY")
    dMid:SetPoint("TOPLEFT", dLeft, "TOPRIGHT", 0, 0)
    dMid:SetPoint("TOPRIGHT", dRight, "TOPLEFT", 0, 0)
    dMid:SetHeight(34)
    dMid:SetTexture(MDMAP.MEDIA.druidMid)
    f._druidMid = dMid

    -- Zone header strip inside bottom/top
    zoneBtn = CreateFrame("Button", nil, Minimap, Theme.BACKDROP_TEMPLATE)
    zoneBtn:SetHeight(20)
    zoneBtn:SetPoint("TOPLEFT", Minimap, "TOPLEFT", 0, 0)
    zoneBtn:SetPoint("TOPRIGHT", Minimap, "TOPRIGHT", 0, 0)
    zoneBtn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    zoneBtn:SetScript("OnClick", function(_, btn)
        if btn == "RightButton" then
            if MDMAP.ToggleSettings then MDMAP.ToggleSettings() end
        elseif ToggleWorldMap then
            pcall(ToggleWorldMap)
        end
    end)
    zoneBtn:SetScript("OnEnter", function(self)
        if not GameTooltip then return end
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:AddLine(GetMinimapZoneText and GetMinimapZoneText() or "Карта мира", 0.86, 0.65, 0.50)
        GameTooltip:AddLine("ЛКМ: Карта мира | ПКМ: Настройки (/mdm)", 0.85, 0.90, 0.96)
        GameTooltip:Show()
    end)
    zoneBtn:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)

    zoneTxt = zoneBtn:CreateFontString(nil, "OVERLAY")
    Theme.ApplyFont(zoneTxt, "bold", 10.5, "OUTLINE")
    zoneTxt:SetPoint("LEFT", 6, 0)
    zoneTxt:SetPoint("RIGHT", -6, 0)
    zoneTxt:SetJustifyH("CENTER")
    if zoneTxt.SetWordWrap then zoneTxt:SetWordWrap(false) end

    -- Bottom info bar (Coords + Clock + Settings button)
    infoBar = CreateFrame("Frame", nil, Minimap, Theme.BACKDROP_TEMPLATE)
    infoBar:SetHeight(20)
    infoBar:SetPoint("BOTTOMLEFT", Minimap, "BOTTOMLEFT", 0, 0)
    infoBar:SetPoint("BOTTOMRIGHT", Minimap, "BOTTOMRIGHT", 0, 0)

    coordTxt = infoBar:CreateFontString(nil, "OVERLAY")
    Theme.ApplyFont(coordTxt, "bold", 10, "OUTLINE")
    coordTxt:SetPoint("LEFT", 6, 0)
    coordTxt:SetTextColor(0.92, 0.95, 0.99, 1)

    local cfgBtn = CreateFrame("Button", nil, infoBar)
    cfgBtn:SetSize(14, 14)
    cfgBtn:SetPoint("RIGHT", -4, 0)
    local cfgIc = cfgBtn:CreateTexture(nil, "ARTWORK")
    cfgIc:SetAllPoints()
    cfgIc:SetTexture(MDMAP.MEDIA.settings)
    cfgIc:SetVertexColor(0.863, 0.655, 0.498, 0.92)
    cfgBtn:SetScript("OnClick", function()
        if MDMAP.ToggleSettings then MDMAP.ToggleSettings() end
    end)
    cfgBtn:SetScript("OnEnter", function(self)
        if GameTooltip then
            GameTooltip:SetOwner(self, "ANCHOR_LEFT")
            GameTooltip:AddLine("Настройки карты (/mdm)", 0.86, 0.65, 0.50)
            GameTooltip:Show()
        end
    end)
    cfgBtn:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)

    clockTxt = infoBar:CreateFontString(nil, "OVERLAY")
    Theme.ApplyFont(clockTxt, "bold", 10, "OUTLINE")
    clockTxt:SetPoint("RIGHT", cfgBtn, "LEFT", -5, 0)
    clockTxt:SetTextColor(0.863, 0.655, 0.498, 1)

    if Minimap.SetMovable then Minimap:SetMovable(true) end
    if Minimap.SetClampedToScreen then Minimap:SetClampedToScreen(true) end
    if Minimap.RegisterForDrag then Minimap:RegisterForDrag("LeftButton") end
    if Minimap.HookScript then
        pcall(Minimap.HookScript, Minimap, "OnDragStart", function(self)
            if MDMAP.InitDB().locked == false and not (InCombatLockdown and InCombatLockdown()) then
                self._mdmapDragging = true
                if self.StartMoving then self:StartMoving() end
            end
        end)
        pcall(Minimap.HookScript, Minimap, "OnDragStop", function(self)
            if not self._mdmapDragging then return end
            self._mdmapDragging = false
            if self.StopMovingOrSizing then self:StopMovingOrSizing() end
            local p, _, rp, x, y = self:GetPoint()
            if type(p) == "string" and type(rp) == "string" then
                MDMAP.InitDB().point = { p, "UIParent", rp, math.floor((x or 0) + 0.5), math.floor((y or 0) + 0.5) }
            end
        end)
    end

    -- Координаты по умолчанию выключены, но кадровый тикер всё равно считал
    -- таймер и 4 раза в секунду ходил в C_Map. Выходим сразу, если показывать
    -- нечего: OnUpdate вызывается каждый кадр даже при скрытом фрейме.
    f:SetScript("OnUpdate", function(_, elapsed)
        local db = MDMAP.InitDB()
        if db.showCoords == false then return end
        coordTimer = coordTimer + (elapsed or 0)
        if coordTimer >= 0.25 then
            coordTimer = 0
            UpdateCoordsAndClock()
        end
    end)

    mapFrame = f
    MDMAP.mapFrame = f
end

local function PositionMailAndIndicators()
    local mail = _G.MiniMapMailFrame or (_G.MinimapCluster and _G.MinimapCluster.IndicatorFrame and _G.MinimapCluster.IndicatorFrame.MailFrame)
    if mail and Minimap and mail.ClearAllPoints and mail.SetPoint and not (InCombatLockdown and InCombatLockdown()) then
        if not mail._mdmapPtHooked and hooksecurefunc then
            mail._mdmapPtHooked = true
            hooksecurefunc(mail, "SetPoint", function(self)
                if self._mdmapSettingPt or (InCombatLockdown and InCombatLockdown()) then return end
                if MDMAP.InitDB().enabled ~= false then
                    self._mdmapSettingPt = true
                    self:ClearAllPoints()
                    self:SetPoint("TOPLEFT", Minimap, "TOPLEFT", 4, -24)
                    self._mdmapSettingPt = nil
                end
            end)
        end
        mail._mdmapSettingPt = true
        mail:ClearAllPoints()
        mail:SetPoint("TOPLEFT", Minimap, "TOPLEFT", 4, -24)
        mail._mdmapSettingPt = nil
    end

    local sun = _G.GameTimeFrame or (_G.MinimapCluster and _G.MinimapCluster.GameTimeFrame)
    if sun and sun.ClearAllPoints and sun.SetPoint and not (InCombatLockdown and InCombatLockdown()) then
        local function PlaceSun(self)
            if self._mdmapSettingPt or (InCombatLockdown and InCombatLockdown()) then return end
            if MDMAP.InitDB().enabled ~= false then
                self._mdmapSettingPt = true
                if _G.MyDruidUIForeverMinimapBtn then
                    if self.SetParent then pcall(self.SetParent, self, _G.MyDruidUIForeverMinimapBtn) end
                    self:ClearAllPoints()
                    self:SetPoint("BOTTOM", _G.MyDruidUIForeverMinimapBtn, "TOP", 0, 6)
                elseif Minimap then
                    self:ClearAllPoints()
                    self:SetPoint("TOPRIGHT", Minimap, "TOPRIGHT", -4, -24)
                end
                if self.SetSize then pcall(self.SetSize, self, 26, 26) end
                if self.SetAlpha then pcall(self.SetAlpha, self, 1) end
                if self.Show then pcall(self.Show, self) end
                self._mdmapSettingPt = nil
            end
        end
        if not sun._mdmapPtHooked and hooksecurefunc then
            sun._mdmapPtHooked = true
            hooksecurefunc(sun, "SetPoint", PlaceSun)
        end
        PlaceSun(sun)
    end
end

function MDMAP.RefreshMap()
    if not Minimap then return end
    if not mapFrame then BuildMapChrome() end
    local db = MDMAP.InitDB()

    if db.enabled == false then
        if mapFrame then mapFrame:Hide() end
        if zoneBtn then zoneBtn:Hide() end
        if infoBar then infoBar:Hide() end
        SuppressStockClutter(false)
        return
    end

    SuppressStockClutter(db.hideStockClutter ~= false)
    if mapFrame then mapFrame:Show() end

    local sz = math.max(140, math.min(320, db.size or 196))
    if Minimap.SetSize then Minimap:SetSize(sz, sz) end
    if Minimap.SetScale then Minimap:SetScale(db.scale or 1.0) end
    if Minimap.ClearAllPoints and Minimap.SetPoint and not (InCombatLockdown and InCombatLockdown()) then
        Minimap:ClearAllPoints()
        Minimap:SetPoint(db.point[1], _G[db.point[2]] or UIParent, db.point[3], db.point[4] or 0, db.point[5] or 0)
    end
    if Minimap.SetMaskTexture then
        pcall(Minimap.SetMaskTexture, Minimap, Theme.TEX_WHITE)
    end

    local preset = (Theme.PRESETS and Theme.PRESETS[db.themePreset or "feral_cat"]) or Theme.PRESETS.feral_cat
    local bg, edge, acc = preset.bg, preset.edge, preset.accent

    Theme.ApplyBackdrop(mapFrame, bg[1], bg[2], bg[3], 0.92, edge[1], edge[2], edge[3], 0.90, 2)
    if mapFrame._druidLeft and mapFrame._druidMid and mapFrame._druidRight then
        local r, g, b = 0.72 + edge[1] * 0.28, 0.72 + edge[2] * 0.28, 0.72 + edge[3] * 0.28
        mapFrame._druidLeft:SetVertexColor(r, g, b, 0.98)
        mapFrame._druidMid:SetVertexColor(r, g, b, 0.98)
        mapFrame._druidRight:SetVertexColor(r, g, b, 0.98)
    end

    if zoneBtn then
        if db.showZone ~= false then
            Theme.ApplyBackdrop(zoneBtn, bg[1], bg[2], bg[3], 0.72, edge[1], edge[2], edge[3], 0.30, 1)
            local zName = (GetMinimapZoneText and GetMinimapZoneText()) or ""
            zoneTxt:SetText(zName)
            local zr, zg, zb = GetZoneColor()
            zoneTxt:SetTextColor(zr, zg, zb, 1)
            zoneBtn:Show()
        else
            zoneBtn:Hide()
        end
    end

    if infoBar then
        Theme.ApplyBackdrop(infoBar, bg[1], bg[2], bg[3], 0.72, edge[1], edge[2], edge[3], 0.30, 1)
        clockTxt:SetTextColor(acc[1], acc[2], acc[3], 1)
        infoBar:Show()
    end

    UpdateCoordsAndClock()
    PositionMailAndIndicators()
end

function MDMAP.InitMinimapSkin()
    BuildMapChrome()
    MDMAP.RefreshMap()
end
