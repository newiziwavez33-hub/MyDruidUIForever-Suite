local _, NS = ...

local TEX = NS.TEX
local CLASS_HEX = NS.CLASS_HEX
local State = NS.State

local SafeStr = NS.SafeStr
local SafeNum = NS.SafeNum
local SafeBool = NS.SafeBool
local WipeTable = NS.WipeTable
local SetSolidColor = NS.SetSolidColor
local LowerUTF8 = NS.LowerUTF8
local PrintMsg = NS.PrintMsg
local FormatAgo = NS.FormatAgo
local InitDB = NS.InitDB
local L = NS.L
local NotifyDataChanged = NS.NotifyDataChanged
local ExtractVectorXY = NS.ExtractVectorXY

-- ============================================================================
-- WorldMapFrame Enemy Pins & Waypoints
-- ============================================================================

do
    local mapPinLayer = nil
    local mapPins = {}
    local mapHooksInstalled = false
    local openMapHooksInstalled = false
    local activePinCount = 0
    local matchScratch = {}

    local function CanMutateFrameLevel()
        return not InCombatLockdown or not InCombatLockdown()
    end

    local function ClassRGB(classFile)
        local hex = CLASS_HEX[classFile or ""]
        if hex and #hex == 8 then
            local r = tonumber(hex:sub(3, 4), 16)
            local g = tonumber(hex:sub(5, 6), 16)
            local b = tonumber(hex:sub(7, 8), 16)
            if r and g and b then
                return r / 255, g / 255, b / 255
            end
        end
        return 0.95, 0.22, 0.26
    end

    local function FindRecentKillerByKey(k)
        if not k or not MyDeathNoteForeverDB or type(MyDeathNoteForeverDB.recentKillers) ~= "table" then return nil end
        for i = 1, #MyDeathNoteForeverDB.recentKillers do
            local rec = MyDeathNoteForeverDB.recentKillers[i]
            if type(rec) == "table" and rec.key == k then
                return rec
            end
        end
        return nil
    end
    NS.FindRecentKillerByKey = FindRecentKillerByKey

    local function SetEnemyWaypoint(srcMapID, srcX, srcY, enemyName, zoneLabel)
        if not srcMapID or srcMapID <= 0 or not srcX or not srcY then return false end
        local pctX, pctY = srcX * 100, srcY * 100
        local coordsStr = string.format("(%.1f, %.1f)", pctX, pctY)
        if C_Map and C_Map.SetUserWaypoint and UiMapPoint and UiMapPoint.CreateFromCoordinates
            and (not C_Map.CanSetUserWaypointOnMap or C_Map.CanSetUserWaypointOnMap(srcMapID)) then
            if CanMutateFrameLevel() then
                local ok = pcall(function()
                    C_Map.SetUserWaypoint(UiMapPoint.CreateFromCoordinates(srcMapID, srcX, srcY))
                end)
                if ok then
                    State.runtimeCache.eyeWaypoint = { mapID = srcMapID, x = srcX, y = srcY }
                    if C_SuperTrack and C_SuperTrack.SetSuperTrackedUserWaypoint then
                        pcall(C_SuperTrack.SetSuperTrackedUserWaypoint, true)
                    end
                    PrintMsg(string.format(L("Метка пути установлена: |cffdca77f%s|r — %s %s", "Waypoint set: |cffdca77f%s|r — %s %s"), enemyName or "?", zoneLabel or L("Карта", "Map"), coordsStr))
                    return true
                end
            end
        end
        PrintMsg(string.format(L("Координаты врага |cffdca77f%s|r: %s %s", "Enemy coords |cffdca77f%s|r: %s %s"), enemyName or "?", zoneLabel or L("Карта", "Map"), coordsStr))
        return false
    end
    NS.SetEnemyWaypoint = SetEnemyWaypoint

    local function IsMapAncestor(childMapID, potentialParentID)
        if not C_Map or not C_Map.GetMapInfo then return false end
        local cur = childMapID
        for _ = 1, 8 do
            local okI, info = pcall(C_Map.GetMapInfo, cur)
            local pID = okI and type(info) == "table" and SafeNum(info.parentMapID)
            if not pID or pID <= 0 or pID == cur then
                return false
            end
            if pID == potentialParentID then
                return true
            end
            cur = pID
        end
        return false
    end

    local function ResolveTopMapLayerLevel(canvas)
        local best = ((canvas and canvas.GetFrameLevel and SafeNum(canvas:GetFrameLevel())) or 10) + 40
        if WorldMapFrame and WorldMapFrame.GetPinFrameLevelsManager then
            local okL, mgr = pcall(WorldMapFrame.GetPinFrameLevelsManager, WorldMapFrame)
            if okL and mgr and mgr.GetValidFrameLevel then
                local candidates = {
                    "PIN_FRAME_LEVEL_SUPER_TRACKED_QUEST",
                    "PIN_FRAME_LEVEL_OPENMAP_ICONS",
                    "PIN_FRAME_LEVEL_AREA_POI",
                    "PIN_FRAME_LEVEL_GROUP_MEMBER",
                    "PIN_FRAME_LEVEL_MAP_LINK",
                }
                for i = 1, #candidates do
                    local okV, v = pcall(mgr.GetValidFrameLevel, mgr, candidates[i])
                    local nv = okV and SafeNum(v)
                    if nv and (nv + 12) > best then
                        best = nv + 12
                    end
                end
            end
        end
        if _G.OpenMapAPI and _G.OpenMapAPI.ArtTopLevel then
            local okA, omTop = pcall(_G.OpenMapAPI.ArtTopLevel)
            local topN = okA and SafeNum(omTop)
            if topN and (topN + 25) > best then
                best = topN + 25
            end
        end
        return best
    end

    local function GetMapPinProjection(srcMapID, srcX, srcY, viewMapID)
        srcMapID = SafeNum(srcMapID)
        viewMapID = SafeNum(viewMapID)
        srcX = SafeNum(srcX)
        srcY = SafeNum(srcY)
        if not srcMapID or not viewMapID or not srcX or not srcY then return nil, nil end
        if srcMapID <= 0 or viewMapID <= 0 or srcX < 0 or srcX > 1 or srcY < 0 or srcY > 1 then
            return nil, nil
        end
        if srcMapID == viewMapID then
            return srcX, srcY
        end
        if not C_Map then return nil, nil end

        local api = _G.OpenMapAPI
        local isStitched = api and api.IsStitched and SafeBool(select(2, pcall(api.IsStitched))) == true
        if isStitched and api.WorldFromMap and api.MapFromWorld then
            local okU, u, v = pcall(api.WorldFromMap, srcMapID, srcX, srcY)
            u = okU and SafeNum(u)
            v = okU and SafeNum(v)
            if u and v then
                local okM, mx, my = pcall(api.MapFromWorld, viewMapID, u, v)
                mx = okM and SafeNum(mx)
                my = okM and SafeNum(my)
                if mx and my and mx >= -2.0 and mx <= 3.0 and my >= -2.0 and my <= 3.0 then
                    return mx, my
                end
            end
        end

        if C_Map.GetMapInfo then
            local okV, vInfo = pcall(C_Map.GetMapInfo, viewMapID)
            if okV and type(vInfo) == "table" then
                local cosmicType = Enum and Enum.UIMapType and Enum.UIMapType.Cosmic or 0
                if vInfo.mapType == cosmicType then
                    return nil, nil
                end
            end
        end

        local ancestor = IsMapAncestor(srcMapID, viewMapID) or IsMapAncestor(viewMapID, srcMapID)
        if C_Map.GetMapRectOnMap then
            local okR, l, r, t, b = pcall(C_Map.GetMapRectOnMap, srcMapID, viewMapID)
            l, r, t, b = okR and SafeNum(l), okR and SafeNum(r), okR and SafeNum(t), okR and SafeNum(b)
            if l and r and t and b and r > l and b > t and not (l == 0 and r == 0) then
                if ancestor or (r - l) < 0.999 or (b - t) < 0.999 then
                    local px = l + srcX * (r - l)
                    local py = t + srcY * (b - t)
                    if px >= 0 and px <= 1 and py >= 0 and py <= 1 then
                        return px, py
                    end
                end
            end
        end

        if C_Map.GetWorldPosFromMapPos and C_Map.GetMapPosFromWorldPos then
            local vec = CreateVector2D and CreateVector2D(srcX, srcY) or { x = srcX, y = srcY }
            local okW, contID, wPos = pcall(C_Map.GetWorldPosFromMapPos, srcMapID, vec)
            if okW and contID and wPos then
                local okM, mappedID, mPos = pcall(C_Map.GetMapPosFromWorldPos, contID, wPos, viewMapID)
                if okM and mPos and (not mappedID or SafeNum(mappedID) == viewMapID) then
                    local mx, my = ExtractVectorXY(mPos)
                    if mx and my and mx >= 0 and mx <= 1 and my >= 0 and my <= 1 then
                        return mx, my
                    end
                end
            end
        end

        return nil, nil
    end

    local function AnchorWorldMapPin(p)
        if not p or not mapPinLayer then return end
        local canvas = mapPinLayer.GetParent and mapPinLayer:GetParent()
        if not canvas or not canvas.GetSize then return end
        local okSz, w, h = pcall(canvas.GetSize, canvas)
        if not okSz then return end
        local cs = (canvas.GetScale and SafeNum(canvas:GetScale())) or 1
        w, h = SafeNum(w), SafeNum(h)
        if not w or w <= 0 or not h or h <= 0 or not cs or cs <= 0 then return end
        if p._lastCS == cs and p._lastW == w and p._lastH == h and p._lastPx == p.px and p._lastPy == p.py then
            return
        end
        p._lastCS, p._lastW, p._lastH, p._lastPx, p._lastPy = cs, w, h, p.px, p.py
        if p.SetScale then p:SetScale(1 / cs) end
        p:ClearAllPoints()
        p:SetPoint("CENTER", canvas, "TOPLEFT", p.px * w * cs, -p.py * h * cs)
    end

    local function AcquireWorldMapPin(idx)
        local p = mapPins[idx]
        if p then return p end

        p = CreateFrame("Frame", nil, mapPinLayer)
        p:SetSize(22, 22)
        if p.EnableMouse then p:EnableMouse(true) end
        if p.SetMouseMotionEnabled then p:SetMouseMotionEnabled(true) end
        if p.SetMouseClickEnabled then p:SetMouseClickEnabled(true) end
        if CanMutateFrameLevel() then
            p:SetFrameLevel((mapPinLayer.GetFrameLevel and mapPinLayer:GetFrameLevel() or 20) + 2)
        end

        local ring = p:CreateTexture(nil, "BACKGROUND")
        ring:SetPoint("TOPLEFT", -3, 3)
        ring:SetPoint("BOTTOMRIGHT", 3, -3)
        SetSolidColor(ring, 1.0, 0.78, 0.20, 0.90)
        p.ring = ring

        local bdr = p:CreateTexture(nil, "BORDER")
        bdr:SetPoint("TOPLEFT", -1, 1)
        bdr:SetPoint("BOTTOMRIGHT", 1, -1)
        SetSolidColor(bdr, 0.95, 0.25, 0.25, 1.0)
        p.bdr = bdr

        local bg = p:CreateTexture(nil, "ARTWORK", nil, 0)
        bg:SetAllPoints()
        SetSolidColor(bg, 0.08, 0.04, 0.07, 0.95)
        p.bg = bg

        local icon = p:CreateTexture(nil, "ARTWORK", nil, 1)
        icon:SetPoint("TOPLEFT", 2, -2)
        icon:SetPoint("BOTTOMRIGHT", -2, 2)
        icon:SetTexture(TEX.EYE)
        icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        p.icon = icon

        local lblBg = p:CreateTexture(nil, "OVERLAY", nil, 0)
        lblBg:SetPoint("TOP", p, "BOTTOM", 0, -1)
        lblBg:SetSize(110, 14)
        SetSolidColor(lblBg, 0.05, 0.03, 0.06, 0.82)
        p.lblBg = lblBg

        local lbl = p:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        lbl:SetPoint("CENTER", lblBg, "CENTER", 0, 0)
        lbl:SetJustifyH("CENTER")
        if lbl.SetWordWrap then lbl:SetWordWrap(false) end
        p.lbl = lbl

        p:SetScript("OnEnter", function(self)
            local base = self._pinLvl or (mapPinLayer and mapPinLayer.GetFrameLevel and SafeNum(mapPinLayer:GetFrameLevel()) or 20)
            if self.SetFrameLevel and CanMutateFrameLevel() then
                self:SetFrameLevel(base + 30)
            end
            local e = self.entryKey and MyDeathNoteForeverDB and MyDeathNoteForeverDB.targets and MyDeathNoteForeverDB.targets[self.entryKey]
            local kr = self.entryKey and FindRecentKillerByKey(self.entryKey)
            local src = e or kr
            if not src or not GameTooltip then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            local hex = CLASS_HEX[src.classFile or ""] or "ffff4444"
            local lvlPart = src.level and ("[" .. src.level .. "] ") or ""
            local titleSuffix = self.isKillSpot and " |cffff5566(Место убийства)|r" or ""
            GameTooltip:AddLine("|c" .. hex .. lvlPart .. (src.fullName or src.name) .. "|r" .. titleSuffix)
            if src.guild and src.guild ~= "" then
                GameTooltip:AddLine("Гильдия: <" .. src.guild .. ">", 0.72, 0.66, 0.90)
            end
            if src.specName and src.specName ~= "" then
                GameTooltip:AddLine("Спек: " .. src.specName, 0.53, 0.87, 1.0)
            end
            if e and e.online == true then
                GameTooltip:AddLine("Статус: В сети", 0.3, 1, 0.45)
            elseif e and e.online == false then
                GameTooltip:AddLine("Статус: Оффлайн", 0.65, 0.65, 0.7)
            end
            if src.gearScore or src.avgILvl then
                local gsLine = src.gearScore and ("GearScore: " .. src.gearScore) or ""
                if src.avgILvl then
                    gsLine = (gsLine ~= "" and (gsLine .. "  |  ") or "") .. "iLvl: " .. src.avgILvl
                end
                GameTooltip:AddLine(gsLine, 1, 0.82, 0.25)
            end
            if e and e.mapID and e.mapX and e.mapY then
                local cZone = e.coordZone or e.zone or "Неизвестно"
                GameTooltip:AddLine(string.format("Контакт: %s (%.1f, %.1f) — %s", cZone, e.mapX * 100, e.mapY * 100, FormatAgo(e.coordUpdatedAt or e.lastSeen)), 0.95, 0.95, 0.95)
            else
                local locZone = self.zoneLabel or "Неизвестно"
                GameTooltip:AddLine(string.format("Позиция: %s (%.1f, %.1f)", locZone, (self.srcX or 0) * 100, (self.srcY or 0) * 100), 0.95, 0.95, 0.95)
            end
            if kr and kr.killMapID and kr.killMapX and kr.killMapY then
                GameTooltip:AddLine(string.format("Место убийства: %s (%.1f, %.1f) — %s", kr.killZone or "?", kr.killMapX * 100, kr.killMapY * 100, FormatAgo(kr.killedAt)), 1, 0.55, 0.62)
            end
            if e and e.zone and e.coordZone and not LowerUTF8(e.zone):find(LowerUTF8(e.coordZone), 1, true) then
                GameTooltip:AddLine("Текущая зона /who: " .. e.zone, 1, 0.72, 0.3)
            end
            if e then
                GameTooltip:AddLine("Убил нас: " .. tostring(e.killsOnMe or 0) .. " / Повержен: " .. tostring(e.myKills or 0), 0.78, 0.78, 0.82)
                if e.note and e.note ~= "" then
                    GameTooltip:AddLine("Заметка: " .. e.note, 0.95, 0.82, 0.4)
                end
            end
            GameTooltip:AddLine("ЛКМ: поставить метку пути (Waypoint)", 0.45, 0.92, 0.6)
            GameTooltip:AddLine("ПКМ: открыть окно My Death Note Forever", 0.65, 0.82, 1.0)
            GameTooltip:Show()
        end)

        p:SetScript("OnLeave", function(self)
            if self._pinLvl and self.SetFrameLevel and CanMutateFrameLevel() then
                self:SetFrameLevel(self._pinLvl)
            end
            if GameTooltip then GameTooltip:Hide() end
        end)

        p:SetScript("OnMouseUp", function(self, button)
            if button == "LeftButton" then
                SetEnemyWaypoint(self.srcMapID, self.srcX, self.srcY, self.enemyName, self.zoneLabel)
            elseif button == "RightButton" then
                if NS.OpenUI then NS.OpenUI("list") end
            end
        end)

        mapPins[idx] = p
        return p
    end

    local function RescaleWorldMapPins()
        if not mapPinLayer or not WorldMapFrame or (WorldMapFrame.IsShown and not WorldMapFrame:IsShown()) then
            return
        end
        for i = 1, activePinCount do
            AnchorWorldMapPin(mapPins[i])
        end
    end

    local function RefreshWorldMapPins()
        for i = 1, activePinCount do
            if mapPins[i] then mapPins[i]:Hide() end
        end
        activePinCount = 0

        if not MyDeathNoteForeverDB or not MyDeathNoteForeverDB.settings or not MyDeathNoteForeverDB.targets then return end
        local s = MyDeathNoteForeverDB.settings
        if not s.enabled or not s.showWorldMapPins then return end
        if not WorldMapFrame or not mapPinLayer then return end
        if WorldMapFrame.IsShown and not WorldMapFrame:IsShown() then return end

        local viewMapID = WorldMapFrame.GetMapID and SafeNum(WorldMapFrame:GetMapID())
        if not viewMapID or viewMapID <= 0 then return end

        local now = time and SafeNum(time()) or 0
        local matches = matchScratch
        WipeTable(matches)
        local seenTargetSpot = false
        local hlKey = State.highlightedTargetKey
        for k, e in pairs(MyDeathNoteForeverDB.targets) do
            local isHighlighted = (hlKey and k == hlKey)
            if (e.tracked or isHighlighted) and e.mapID and e.mapX and e.mapY then
                local px, py = GetMapPinProjection(e.mapID, e.mapX, e.mapY, viewMapID)
                if px and py then
                    if isHighlighted then seenTargetSpot = true end
                    matches[#matches + 1] = {
                        key = k,
                        entry = e,
                        px = px,
                        py = py,
                        mapID = e.mapID,
                        srcX = e.mapX,
                        srcY = e.mapY,
                        zoneLabel = e.coordZone or e.zone,
                        direct = (e.mapID == viewMapID),
                        highlighted = isHighlighted,
                        isKillSpot = false,
                    }
                end
            end
        end

        if hlKey then
            local kr = FindRecentKillerByKey(hlKey)
            if kr and kr.killMapID and kr.killMapX and kr.killMapY then
                local e = MyDeathNoteForeverDB.targets[hlKey]
                local distinctSpot = (not e) or (not e.mapID) or (e.mapID ~= kr.killMapID)
                    or (math.abs((e.mapX or 0) - kr.killMapX) > 0.015)
                    or (math.abs((e.mapY or 0) - kr.killMapY) > 0.015)
                if (not seenTargetSpot) or distinctSpot then
                    local px, py = GetMapPinProjection(kr.killMapID, kr.killMapX, kr.killMapY, viewMapID)
                    if px and py then
                        matches[#matches + 1] = {
                            key = hlKey,
                            entry = e or kr,
                            px = px,
                            py = py,
                            mapID = kr.killMapID,
                            srcX = kr.killMapX,
                            srcY = kr.killMapY,
                            zoneLabel = kr.killZone,
                            direct = (kr.killMapID == viewMapID),
                            highlighted = true,
                            isKillSpot = true,
                        }
                    end
                end
            end
        end

        local showLabels = true
        if #matches > 12 then
            local hasDirect = false
            for i = 1, #matches do
                if matches[i].direct or matches[i].highlighted then hasDirect = true; break end
            end
            showLabels = hasDirect
        end

        local canvas = mapPinLayer.GetParent and mapPinLayer:GetParent()
        local baseLvl = ResolveTopMapLayerLevel(canvas)
        if mapPinLayer.SetFrameLevel and CanMutateFrameLevel() then
            mapPinLayer:SetFrameLevel(baseLvl)
        end

        -- Micro-spiral separation for overlapping pins (keeping highlighted pin exact)
        for i = 1, #matches do
            local m = matches[i]
            if not m.highlighted then
                local dupIdx = 0
                for j = 1, #matches do
                    if j ~= i then
                        local other = matches[j]
                        if j < i or other.highlighted then
                            local dx = m.px - other.px
                            local dy = m.py - other.py
                            if (dx * dx + dy * dy) < 0.000025 then
                                dupIdx = dupIdx + 1
                            end
                        end
                    end
                end
                if dupIdx > 0 then
                    local ang = dupIdx * 1.2566
                    m.px = math.max(0.01, math.min(0.99, m.px + math.cos(ang) * 0.009))
                    m.py = math.max(0.01, math.min(0.99, m.py + math.sin(ang) * 0.009))
                end
            end
        end

        local af = NS.alertFrame
        for i = 1, #matches do
            local m = matches[i]
            local e = m.entry
            local p = AcquireWorldMapPin(i)
            activePinCount = i

            local size = m.highlighted and (m.direct and 30 or 22) or (m.direct and 24 or 18)
            p:SetSize(size, size)
            local pinLvl = baseLvl + (m.highlighted and 12 or 2)
            p._pinLvl = pinLvl
            if p.SetFrameLevel and CanMutateFrameLevel() then
                p:SetFrameLevel(pinLvl)
            end
            p.px = m.px
            p.py = m.py
            p.entryKey = m.key
            p.srcMapID = m.mapID
            p.srcX = m.srcX
            p.srcY = m.srcY
            p.enemyName = e.name
            p.zoneLabel = m.zoneLabel
            p.highlighted = m.highlighted
            p.isKillSpot = m.isKillSpot

            if m.highlighted then
                SetSolidColor(p.bdr, 1.0, 0.84, 0.22, 1.0)
                p.ring:Show()
                SetSolidColor(p.ring, 1.0, 0.82, 0.16, 1.0)
            else
                local r, g, b = ClassRGB(e.classFile)
                SetSolidColor(p.bdr, r, g, b, 1.0)
                local isRecent = e.coordUpdatedAt and now > 0 and (now - e.coordUpdatedAt) <= 600
                if e.online == true or isRecent then
                    p.ring:Show()
                    SetSolidColor(p.ring, 1.0, 0.78, 0.22, e.online == true and 0.95 or 0.55)
                else
                    p.ring:Hide()
                end
            end

            if (s.markerStyle or "skull") == "skull" and ((e.killsOnMe or 0) > 0 or m.isKillSpot or not e.classFile) then
                p.icon:SetTexture(TEX.SKULL)
                p.icon:SetTexCoord(0, 1, 0, 1)
            elseif e.classFile and af and af.ApplyClassIcon then
                af.ApplyClassIcon(p.icon, e.classFile)
            elseif (s.markerStyle or "skull") == "skull" or (e.killsOnMe or 0) > 0 or m.isKillSpot then
                p.icon:SetTexture(TEX.SKULL)
                p.icon:SetTexCoord(0, 1, 0, 1)
            else
                p.icon:SetTexture(TEX.EYE)
                p.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            end

            if m.highlighted or (showLabels and (m.direct or #matches <= 8)) then
                local hex = m.highlighted and "ffffd24d" or (CLASS_HEX[e.classFile or ""] or "ffff4444")
                p.lbl:SetText("|c" .. hex .. (e.name or "?") .. "|r")
                local w = math.max(58, (p.lbl.GetStringWidth and SafeNum(p.lbl:GetStringWidth()) or 76) + 10)
                p.lblBg:SetWidth(w)
                p.lblBg:Show()
                p.lbl:Show()
            else
                p.lblBg:Hide()
                p.lbl:Hide()
            end

            AnchorWorldMapPin(p)
            p:Show()
        end

        -- Render up to 5 recent breadcrumb trail points for the highlighted enemy
        local hlEntry = hlKey and MyDeathNoteForeverDB.targets[hlKey]
        if hlEntry and type(hlEntry.trail) == "table" and #hlEntry.trail > 1 then
            for ti = 1, #hlEntry.trail - 1 do
                local pt = hlEntry.trail[ti]
                local tpx, tpy = GetMapPinProjection(pt.mapID, pt.mapX, pt.mapY, viewMapID)
                if tpx and tpy then
                    local idx = activePinCount + 1
                    local tp = AcquireWorldMapPin(idx)
                    activePinCount = idx
                    tp:SetSize(10, 10)
                    tp._pinLvl = baseLvl + 5
                    if tp.SetFrameLevel and CanMutateFrameLevel() then
                        tp:SetFrameLevel(tp._pinLvl)
                    end
                    tp.px, tp.py = tpx, tpy
                    tp.entryKey = hlKey
                    tp.srcMapID, tp.srcX, tp.srcY = pt.mapID, pt.mapX, pt.mapY
                    tp.enemyName = hlEntry.name
                    tp.zoneLabel = string.format("Маршрут #%d (%s)", ti, FormatAgo(pt.at))
                    tp.highlighted = false
                    tp.isKillSpot = false
                    SetSolidColor(tp.bdr, 1.0, 0.72, 0.20, 0.85)
                    tp.ring:Hide()
                    tp.icon:SetTexture(TEX.EYE)
                    tp.icon:SetTexCoord(0.15, 0.85, 0.15, 0.85)
                    tp.lblBg:Hide()
                    tp.lbl:Hide()
                    AnchorWorldMapPin(tp)
                    tp:Show()
                end
            end
        end
    end
    NS.RefreshWorldMapPins = RefreshWorldMapPins

    local function InitWorldMapPins()
        if not WorldMapFrame then return end
        local canvas = (WorldMapFrame.ScrollContainer and WorldMapFrame.ScrollContainer.Child)
            or (WorldMapFrame.GetCanvas and WorldMapFrame:GetCanvas())
            or _G.WorldMapDetailFrame
            or WorldMapFrame
        if not canvas then return end

        if not mapPinLayer then
            mapPinLayer = CreateFrame("Frame", "MyDeathNoteForeverWorldMapLayer", canvas)
            mapPinLayer:SetAllPoints()
            if CanMutateFrameLevel() then
                mapPinLayer:SetFrameLevel(ResolveTopMapLayerLevel(canvas))
            end
        elseif CanMutateFrameLevel() then
            mapPinLayer:SetFrameLevel(ResolveTopMapLayerLevel(canvas))
        end

        if not mapHooksInstalled then
            mapHooksInstalled = true
            if WorldMapFrame.HookScript then
                pcall(WorldMapFrame.HookScript, WorldMapFrame, "OnShow", RefreshWorldMapPins)
            end
            if canvas.HookScript then
                pcall(canvas.HookScript, canvas, "OnSizeChanged", RescaleWorldMapPins)
            end
            if hooksecurefunc then
                if WorldMapFrame.OnMapChanged then
                    pcall(hooksecurefunc, WorldMapFrame, "OnMapChanged", RefreshWorldMapPins)
                end
                if WorldMapFrame.SetMapID then
                    pcall(hooksecurefunc, WorldMapFrame, "SetMapID", RefreshWorldMapPins)
                end
                if WorldMapFrame.OnCanvasScaleChanged then
                    pcall(hooksecurefunc, WorldMapFrame, "OnCanvasScaleChanged", RescaleWorldMapPins)
                end
            end
        end

        if not openMapHooksInstalled then
            local omApi = _G.OpenMapAPI
            if omApi then
                openMapHooksInstalled = true
                if omApi.RegisterCallback then
                    local omOwner = {}
                    pcall(omApi.RegisterCallback, omOwner, "OpenMap_StitchedChanged", function()
                        if mapPinLayer and CanMutateFrameLevel() then
                            mapPinLayer:SetFrameLevel(ResolveTopMapLayerLevel(mapPinLayer.GetParent and mapPinLayer:GetParent()))
                        end
                        RefreshWorldMapPins()
                    end)
                    pcall(omApi.RegisterCallback, omOwner, "OpenMap_ViewChanged", RescaleWorldMapPins)
                end
                if omApi.RegisterMenuToggle then
                    pcall(omApi.RegisterMenuToggle, "MyDeathNoteForever", {
                        id = "enemy_pins",
                        label = "My Death Note Forever: Враги",
                        icon = TEX.EYE,
                        tab = "show",
                        section = "My Death Note Forever",
                        get = function()
                            InitDB()
                            return MyDeathNoteForeverDB.settings.showWorldMapPins ~= false
                        end,
                        set = function(v)
                            InitDB()
                            MyDeathNoteForeverDB.settings.showWorldMapPins = v
                            RefreshWorldMapPins()
                            NotifyDataChanged("settings")
                        end,
                        onRightClick = function()
                            if NS.OpenUI then NS.OpenUI("list") end
                        end,
                        rightClickTip = "ПКМ: открыть список врагов My Death Note Forever",
                    })
                end
            end
        end

        if WorldMapFrame.IsShown and WorldMapFrame:IsShown() then
            RefreshWorldMapPins()
        end
    end
    NS.InitWorldMapPins = InitWorldMapPins

    local function OpenEnemyOnMap(entryKey, setWaypointAlso, preferKillMeta)
        InitDB()
        local entry = entryKey and MyDeathNoteForeverDB.targets[entryKey]
        local killRec = entryKey and FindRecentKillerByKey(entryKey)
        if not entry and not killRec then return false end

        local mID, mX, mY, zLabel
        if preferKillMeta and killRec and killRec.killMapID and killRec.killMapX and killRec.killMapY then
            mID, mX, mY, zLabel = killRec.killMapID, killRec.killMapX, killRec.killMapY, killRec.killZone
        elseif entry and entry.mapID and entry.mapX and entry.mapY then
            mID, mX, mY, zLabel = entry.mapID, entry.mapX, entry.mapY, entry.coordZone or entry.zone
        elseif killRec and killRec.killMapID and killRec.killMapX and killRec.killMapY then
            mID, mX, mY, zLabel = killRec.killMapID, killRec.killMapX, killRec.killMapY, killRec.killZone
        end

        local dispName = (entry and entry.name) or (killRec and killRec.name) or "?"
        if not mID or not mX or not mY then
            PrintMsg(L("Координаты врага ", "Coordinates for ") .. dispName .. L(" ещё не записаны (он должен появиться рядом или в бою).", " are not recorded yet (must appear nearby or in combat)."))
            return false
        end

        State.highlightedTargetKey = entryKey
        if setWaypointAlso then
            SetEnemyWaypoint(mID, mX, mY, dispName, zLabel)
        end

        if not CanMutateFrameLevel() then
            PrintMsg(L("Нельзя открыть карту мира в бою — цель подсвечена в списке.", "Cannot open World Map in combat — enemy highlighted in list."))
            NotifyDataChanged("pins")
            NotifyDataChanged("list")
            NotifyDataChanged("killers")
            return false
        end

        if C_Map and C_Map.OpenWorldMap then
            pcall(C_Map.OpenWorldMap, mID)
            if WorldMapFrame and WorldMapFrame.SetMapID then
                pcall(WorldMapFrame.SetMapID, WorldMapFrame, mID)
            end
        elseif OpenWorldMap then
            pcall(OpenWorldMap, mID)
        elseif WorldMapFrame then
            if WorldMapFrame.Show and not (WorldMapFrame.IsShown and WorldMapFrame:IsShown()) then
                pcall(WorldMapFrame.Show, WorldMapFrame)
            end
            if WorldMapFrame.SetMapID then
                pcall(WorldMapFrame.SetMapID, WorldMapFrame, mID)
            end
        end

        InitWorldMapPins()
        local omApi = _G.OpenMapAPI
        if omApi and omApi.IsStitched and SafeBool(select(2, pcall(omApi.IsStitched))) == true
            and omApi.WorldFromMap and omApi.ShowWorld then
            local okW, wu, wv = pcall(omApi.WorldFromMap, mID, mX, mY)
            if okW and wu and wv then
                if C_Timer and C_Timer.After then
                    C_Timer.After(0, function()
                        pcall(omApi.ShowWorld, wu, wv, 4)
                        RefreshWorldMapPins()
                    end)
                else
                    pcall(omApi.ShowWorld, wu, wv, 4)
                end
            end
        end
        RefreshWorldMapPins()
        NotifyDataChanged("list")
        NotifyDataChanged("killers")
        return true
    end
    NS.OpenEnemyOnMap = OpenEnemyOnMap

    local function ClearMapMarkers(silent)
        InitDB()
        local cleared = 0
        for _, e in pairs(MyDeathNoteForeverDB.targets) do
            if type(e) == "table" and (e.mapID or e.mapX or e.mapY or e.coordZone or e.coordUpdatedAt or e.trail) then
                cleared = cleared + 1
                e.mapID = nil
                e.mapX = nil
                e.mapY = nil
                e.coordZone = nil
                e.coordUpdatedAt = nil
                e.trail = nil
            end
        end
        if not silent and type(MyDeathNoteForeverDB.recentKillers) == "table" then
            for i = 1, #MyDeathNoteForeverDB.recentKillers do
                local rk = MyDeathNoteForeverDB.recentKillers[i]
                if type(rk) == "table" and (rk.killMapID or rk.killMapX or rk.killMapY or rk.killZone) then
                    cleared = cleared + 1
                    rk.killMapID = nil
                    rk.killMapX = nil
                    rk.killMapY = nil
                    rk.killZone = nil
                end
            end
        end
        State.highlightedTargetKey = nil
        local ew = State.runtimeCache.eyeWaypoint
        if ew and C_Map and C_Map.GetUserWaypoint and C_Map.ClearUserWaypoint and CanMutateFrameLevel() then
            local okW, curWp = pcall(C_Map.GetUserWaypoint)
            local curMapID = okW and type(curWp) == "table" and SafeNum(curWp.uiMapID or curWp.mapID)
            if curMapID and curMapID == ew.mapID and curWp.position then
                local wx, wy = ExtractVectorXY(curWp.position)
                if wx and wy and math.abs(wx - ew.x) < 0.002 and math.abs(wy - ew.y) < 0.002 then
                    pcall(C_Map.ClearUserWaypoint)
                end
            end
        end
        State.runtimeCache.eyeWaypoint = nil
        RefreshWorldMapPins()
        NotifyDataChanged("killers")
        NotifyDataChanged("list")
        if not silent then
            PrintMsg(string.format(L("Метки врагов на карте очищены (%d).", "Enemy map markers cleared (%d)."), cleared))
        end
        return cleared
    end
    NS.ClearMapMarkers = ClearMapMarkers
end
