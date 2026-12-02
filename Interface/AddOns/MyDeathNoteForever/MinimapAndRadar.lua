local _, NS = ...

local TEX = NS.TEX
local BACKDROP_TEMPLATE = NS.BACKDROP_TEMPLATE
local CLASS_HEX = NS.CLASS_HEX
local Theme = NS.Theme
local P = Theme.PALETTE
local State = NS.State

local SafeStr = NS.SafeStr
local SafeNum = NS.SafeNum
local SafeBool = NS.SafeBool
local WipeTable = NS.WipeTable
local PlaySoundSafe = NS.PlaySoundSafe
local GetPlateUnit = NS.GetPlateUnit
local SetSolidColor = NS.SetSolidColor
local NormalizeName = NS.NormalizeName
local GetUnitFullName = NS.GetUnitFullName
local PrintMsg = NS.PrintMsg
local GetZoneDisplay = NS.GetZoneDisplay
local InitDB = NS.InitDB
local L = NS.L
local FindEntry = NS.FindEntry
local UpsertTarget = NS.UpsertTarget
local NotifyDataChanged = NS.NotifyDataChanged

local GetUnitGuildSafe = NS.GetUnitGuildSafe
local ComputeThreatRating = NS.ComputeThreatRating
local IsInSanctuary = NS.IsInSanctuary
local IsOnBattleground = NS.IsOnBattleground
local AnnounceEnemyToChat = NS.AnnounceEnemyToChat
local QueryNextWho = NS.QueryNextWho

-- ============================================================================
-- Minimap Button (Compatible with Minimap & EllesmereUIMinimap)
-- ============================================================================

do
    local mmBtn
    local minimapHooked = false

    local function IsMinimapSquare()
        return type(GetMinimapShape) == "function" and SafeStr(GetMinimapShape()) == "SQUARE"
    end

    local function UpdateMinimapPos()
        if not mmBtn or not Minimap then return end
        local s = MyDeathNoteForeverDB and MyDeathNoteForeverDB.settings
        if s and s.showMinimap == false then
            mmBtn:Hide()
            return
        end
        if mmBtn._euiManaged or (mmBtn.GetParent and mmBtn:GetParent() ~= Minimap) then
            return
        end
        mmBtn:Show()
        local angleDeg = (s and SafeNum(s.minimapAngle)) or 250
        local angle = math.rad(angleDeg)
        local halfW = (Minimap.GetWidth and SafeNum(Minimap:GetWidth()) or 140) / 2 + 5
        local halfH = (Minimap.GetHeight and SafeNum(Minimap:GetHeight()) or 140) / 2 + 5
        local cx, cy = math.cos(angle), math.sin(angle)
        local x, y
        if IsMinimapSquare() then
            local reachX = math.sqrt(2 * halfW * halfW) - 10
            local reachY = math.sqrt(2 * halfH * halfH) - 10
            x = math.max(-halfW, math.min(cx * reachX, halfW))
            y = math.max(-halfH, math.min(cy * reachY, halfH))
        else
            x, y = cx * halfW, cy * halfH
        end
        mmBtn:ClearAllPoints()
        mmBtn:SetPoint("CENTER", Minimap, "CENTER", x, y)
    end
    NS.UpdateMinimapPos = UpdateMinimapPos

    local function CreateMinimapButton()
        if mmBtn or not Minimap then return end
        if not minimapHooked and Minimap.HookScript then
            pcall(Minimap.HookScript, Minimap, "OnSizeChanged", UpdateMinimapPos)
            minimapHooked = true
        end
        mmBtn = CreateFrame("Button", "MyDeathNoteForeverMinimapButton", Minimap)
        mmBtn:SetSize(31, 31)
        mmBtn:SetFrameStrata("MEDIUM")
        mmBtn:SetFrameLevel(8)
        mmBtn:RegisterForClicks("LeftButtonUp", "RightButtonUp", "MiddleButtonUp")
        mmBtn:RegisterForDrag("LeftButton")

        local background = mmBtn:CreateTexture(nil, "BACKGROUND")
        background:SetSize(24, 24)
        background:SetPoint("CENTER", 0, 0)
        background:SetTexture(TEX.MINIMAP_BG)

        local icon = mmBtn:CreateTexture(nil, "ARTWORK")
        icon:SetSize(22, 22)
        icon:SetPoint("CENTER", 0, 0)
        icon:SetTexture(TEX.UI.brandIcon or TEX.EYE)
        icon:SetTexCoord(0, 1, 0, 1)
        mmBtn.icon = icon

        local border = mmBtn:CreateTexture(nil, "OVERLAY")
        border:SetSize(50, 50)
        border:SetPoint("TOPLEFT", 0, 0)
        border:SetTexture(TEX.MINIMAP_BORDER)

        local hl = mmBtn:CreateTexture(nil, "HIGHLIGHT")
        hl:SetAllPoints()
        hl:SetTexture(TEX.MINIMAP_HL)
        hl:SetBlendMode("ADD")

        local pressDown = false
        local function SetPressed(down)
            if down == pressDown then return end
            pressDown = down
            icon:ClearAllPoints()
            icon:SetPoint("CENTER", down and 1 or 0, down and -1 or 0)
        end
        mmBtn:SetScript("OnMouseDown", function() SetPressed(true) end)
        mmBtn:SetScript("OnMouseUp", function() SetPressed(false) end)
        mmBtn:SetScript("OnHide", function() SetPressed(false) end)

        mmBtn:SetScript("OnClick", function(self, button)
            if self._justDragged then
                self._justDragged = nil
                return
            end
            if button == "RightButton" then
                if NS.OpenUI then NS.OpenUI("settings") end
            elseif button == "MiddleButton" then
                if NS.OpenKillersUI then NS.OpenKillersUI() end
            elseif IsShiftKeyDown and IsShiftKeyDown() then
                QueryNextWho(true)
            else
                if NS.OpenUI then NS.OpenUI("list") end
            end
        end)

        mmBtn:SetScript("OnDragStart", function(self)
            if self._euiManaged or (self.GetParent and self:GetParent() ~= Minimap) then
                return
            end
            self._dragging = true
            self._justDragged = true
            if GameTooltip then GameTooltip:Hide() end
            self:SetScript("OnUpdate", function()
                if not Minimap or not Minimap.GetCenter or not GetCursorPosition then return end
                local okM, mx, my = pcall(Minimap.GetCenter, Minimap)
                local okC, cx, cy = pcall(GetCursorPosition)
                local okS, sc = false, 1
                if Minimap.GetEffectiveScale then
                    okS, sc = pcall(Minimap.GetEffectiveScale, Minimap)
                end
                mx = okM and SafeNum(mx)
                my = okM and SafeNum(my)
                cx = okC and SafeNum(cx)
                cy = okC and SafeNum(cy)
                sc = (okS and SafeNum(sc)) or 1
                if mx and my and cx and cy and sc and sc > 0 then
                    MyDeathNoteForeverDB.settings.minimapAngle = math.deg(math.atan2(cy / sc - my, cx / sc - mx)) % 360
                    UpdateMinimapPos()
                end
            end)
        end)

        mmBtn:SetScript("OnDragStop", function(self)
            self:SetScript("OnUpdate", nil)
            self._dragging = false
            if C_Timer and C_Timer.After then
                C_Timer.After(0, function() self._justDragged = nil end)
            else
                self._justDragged = nil
            end
        end)

        mmBtn:SetScript("OnEnter", function(self)
            if self._dragging or not GameTooltip then return end
            InitDB()
            local total, tracked, online = 0, 0, 0
            local onlineList = {}
            for _, e in pairs(MyDeathNoteForeverDB.targets) do
                if type(e) == "table" then
                    total = total + 1
                    if e.tracked then tracked = tracked + 1 end
                    if e.online then
                        online = online + 1
                        if #onlineList < 5 then
                            onlineList[#onlineList + 1] = e
                        end
                    end
                end
            end
            local L = NS.L
            GameTooltip:SetOwner(self, "ANCHOR_LEFT")
            GameTooltip:AddLine("|cffffd24dMy Death Note Forever|r")
            local kHist = type(MyDeathNoteForeverDB.recentKillers) == "table" and #MyDeathNoteForeverDB.recentKillers or 0
            GameTooltip:AddLine(string.format(
                L("Целей: %d | Отсл.: %d | В сети: |cff44ff66%d|r | 20 убийц: %d",
                  "Targets: %d | Tracked: %d | Online: |cff44ff66%d|r | 20 killers: %d"),
                total, tracked, online, kHist), 0.9, 0.9, 0.9)
            if #onlineList > 0 then
                GameTooltip:AddLine(" ")
                GameTooltip:AddLine(L("Сейчас в сети:", "Currently online:"), 1, 0.82, 0.25)
                for i = 1, #onlineList do
                    local e = onlineList[i]
                    local hex = CLASS_HEX[e.classFile or ""] or "ffffffff"
                    GameTooltip:AddLine("  |c" .. hex .. e.name .. "|r — " .. (e.zone or "?"), 0.85, 0.85, 0.85)
                end
            end
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine(L("ЛКМ: Список врагов", "Left-click: Enemy List"), 1, 1, 1)
            GameTooltip:AddLine(L("ПКМ: Настройки", "Right-click: Settings"), 1, 1, 1)
            GameTooltip:AddLine(L("СКМ: Последние 20 убийц", "Middle-click: Last 20 Killers"), 1, 0.85, 0.35)
            GameTooltip:AddLine(L("Shift+ЛКМ: Проверка /who", "Shift+Click: /who Scan"), 0.7, 0.9, 1)
            GameTooltip:AddLine(L("Перетаскивание: Позиция у карты", "Drag: Move around minimap"), 0.65, 0.65, 0.65)
            GameTooltip:Show()
        end)

        mmBtn:SetScript("OnLeave", function()
            if GameTooltip then GameTooltip:Hide() end
        end)

        UpdateMinimapPos()
    end
    NS.CreateMinimapButton = CreateMinimapButton
end

-- ============================================================================
-- Mini-Radar HUD (MyDeathNoteForeverRadarFrame)
-- ============================================================================

do
    local R = {
        frame = nil,
        rows = {},
        visible = false,
        dismissedUntilClear = false,
        MAX_ROWS = 8,
        FIXED_UNITS = { "target", "focus", "mouseover", "targettarget", "focustarget", "party1target", "party2target", "party3target", "party4target" },
        RAID_UNITS = {},
        NP_UNITS = {},
        units = {},
        list = {},
        seen = {},
        fallback = {},
        pool = {},
        sigParts = {},
        lastRenderSig = nil,
        lastGankWarnAt = 0,
    }
    for i = 1, 40 do
        R.RAID_UNITS[i] = "raid" .. i .. "target"
        R.NP_UNITS[i] = "nameplate" .. i
    end

    local function AcquireRadarItem(idx)
        local item = R.pool[idx]
        if not item then
            item = {}
            R.pool[idx] = item
        else
            WipeTable(item)
        end
        return item
    end

    local function CompareRadarItems(a, b)
        if (a.isTracked == true) ~= (b.isTracked == true) then
            return a.isTracked == true
        end
        if (a.recentAttack == true) ~= (b.recentAttack == true) then
            return a.recentAttack == true
        end
        local aGS = a.gearScore or 0
        local bGS = b.gearScore or 0
        if aGS ~= bGS then return aGS > bGS end
        return (a.level or 0) > (b.level or 0)
    end

    local function CompareFallbackTargets(a, b)
        if (a.online == true) ~= (b.online == true) then return a.online == true end
        return (a.lastSeen or 0) > (b.lastSeen or 0)
    end

    local function OnRadarRowEnter(self)
        SetSolidColor(self.bg, 0.22, 0.30, 0.48, 0.45)
        self.bg:Show()
        local item = self._item
        if item and GameTooltip then
            local hex = CLASS_HEX[item.classFile or ""] or "ffff6666"
            local thrLbl, thrHex = ComputeThreatRating(item)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:AddLine("|c" .. hex .. (item.level and ("[" .. item.level .. "] ") or "") .. item.name .. "|r")
            if thrLbl then GameTooltip:AddLine("Угроза: |c" .. thrHex .. thrLbl .. "|r", 1, 1, 1) end
            if item.guild and item.guild ~= "" then GameTooltip:AddLine("Гильдия: <" .. item.guild .. ">", 0.72, 0.66, 0.90) end
            if item.specName and item.specName ~= "" then GameTooltip:AddLine("Спек: " .. item.specName, 0.53, 0.87, 1.0) end
            if item.gearScore then GameTooltip:AddLine("GearScore: " .. item.gearScore .. (item.avgILvl and (" (" .. item.avgILvl .. " iLvl)") or ""), 1, 0.82, 0.25) end
            if item.distLbl then GameTooltip:AddLine("Дистанция: " .. item.distLbl, 1, 0.85, 0.4) end
            if item.zone then GameTooltip:AddLine("Локация: " .. item.zone, 0.85, 0.85, 0.90) end
            GameTooltip:AddLine("ЛКМ: список | ПКМ: добавить | Shift+ЛКМ: в чат", 0.55, 0.92, 0.65)
            GameTooltip:Show()
        end
    end

    local function OnRadarRowClick(self, btn)
        local item = self._item
        if not item then return end
        local k, _, fn = NormalizeName(item.name)
        local existing, fk = nil, nil
        if k then
            existing, fk = FindEntry(k, fn)
        end
        if btn == "RightButton" then
            if not item.canAdd and not existing then
                PrintMsg("Имя цели скрыто защитой — добавьте её вручную после выхода из боя.")
                return
            end
            local e = UpsertTarget(item.name, {
                guid = item.guid,
                classFile = item.classFile,
                level = item.level,
                guild = item.guild,
                specName = item.specName,
                zone = GetZoneDisplay(),
                online = true,
                tracked = true,
                source = "radar",
            })
            if e then
                e.tracked = true
                PrintMsg("Добавлен в отслеживание: " .. e.name)
                if NS.RefreshAllPlateMarkers then NS.RefreshAllPlateMarkers() end
                R.lastRenderSig = nil
                NotifyDataChanged("pins")
                NotifyDataChanged("radar")
                NotifyDataChanged("list")
            end
        elseif IsShiftKeyDown and IsShiftKeyDown() then
            AnnounceEnemyToChat(item)
        else
            if fk then
                State.highlightedTargetKey = fk
                if NS.OpenUI then NS.OpenUI("list") end
            else
                PrintMsg("Враг рядом: " .. item.name .. " (ПКМ — добавить в список)")
            end
        end
    end

    local function LayoutRadarRows()
        if not R.frame then return end
        local w = SafeNum(R.frame:GetWidth()) or 340
        local rowW = math.max(200, w - 20)
        for i = 1, R.MAX_ROWS do
            local r = R.rows[i]
            if r then
                r:SetWidth(rowW)
            end
        end
    end

    local function BuildRadarFrame()
        if R.frame then return R.frame end
        local s = MyDeathNoteForeverDB and MyDeathNoteForeverDB.settings or {}
        local startW = SafeNum(s.radarWidth) or 340
        startW = math.max(290, math.min(520, startW))

        local f = CreateFrame("Frame", "MyDeathNoteForeverRadarFrame", UIParent, BACKDROP_TEMPLATE)
        f:SetSize(startW, 200)
        local pt = s.radarPoint or { "CENTER", "UIParent", "CENTER", -320, 120 }
        f:SetPoint(pt[1], _G[pt[2]] or UIParent, pt[3], pt[4], pt[5])
        f:SetMovable(true)
        f:EnableMouse(true)
        f:SetClampedToScreen(true)
        if f.SetResizable then f:SetResizable(true) end
        if f.SetResizeBounds then
            pcall(f.SetResizeBounds, f, 290, 96, 520, 320)
        elseif f.SetMinResize then
            pcall(f.SetMinResize, f, 290, 96)
            if f.SetMaxResize then pcall(f.SetMaxResize, f, 520, 320) end
        end
        f:SetFrameStrata("MEDIUM")
        Theme.ApplyGlassSkin(f, { bgAlpha = 0.96, borderAlpha = 0.92 })

        f:RegisterForDrag("LeftButton")
        f:SetScript("OnDragStart", f.StartMoving)
        f:SetScript("OnDragStop", function(self)
            self:StopMovingOrSizing()
            local p, _, rp, x, y = self:GetPoint()
            local sx, sy = SafeNum(x), SafeNum(y)
            if type(p) == "string" and type(rp) == "string" and sx and sy then
                MyDeathNoteForeverDB.settings.radarPoint = { p, "UIParent", rp, sx, sy }
            end
        end)

        local hdr = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        hdr:SetPoint("TOPLEFT", 12, -10)
        hdr:SetJustifyH("LEFT")
        if hdr.SetWordWrap then hdr:SetWordWrap(false) end
        Theme.ApplyFont(hdr, "bold", 12)
        hdr:SetText("|cffffd85c" .. L("Радар угроз: 0", "Threat Radar: 0") .. "|r")
        f.hdr = hdr

        local closeBtn = Theme.CreateCloseBtn(f, 20, function()
            R.visible = false
            R.dismissedUntilClear = true
            f:Hide()
        end, L("Скрыть радар", "Hide Radar"))
        closeBtn:SetPoint("TOPRIGHT", -8, -8)

        local listShortcutBtn = Theme.CreatePillBtn(f, {
            width = 62, height = 20, variant = "slate", text = L("Список", "List"), fontSize = 10.5
        }, function()
            if NS.OpenUI then NS.OpenUI("list") end
        end, L("Открыть основное окно My Death Note Forever", "Open My Death Note Forever main window"))
        listShortcutBtn:SetPoint("RIGHT", closeBtn, "LEFT", -6, 0)
        f.listShortcutBtn = listShortcutBtn
        hdr:SetPoint("RIGHT", listShortcutBtn, "LEFT", -8, 0)

        local div = Theme.CreateDivider(f, 0.75)
        div:SetPoint("TOPLEFT", 10, -32)
        div:SetPoint("TOPRIGHT", -10, -32)

        local emptyTxt = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        emptyTxt:SetPoint("TOPLEFT", 12, -44)
        emptyTxt:SetPoint("RIGHT", -12, 0)
        emptyTxt:SetJustifyH("CENTER")
        Theme.ApplyFont(emptyTxt, "regular", 11)
        emptyTxt:SetText(L("|cff8b95abВрагов рядом не обнаружено\n(Включите неймплейты врагов: V)|r", "|cff8b95abNo nearby enemies detected\n(Enable enemy nameplates: V)|r"))
        emptyTxt:Hide()
        f.emptyTxt = emptyTxt

        for i = 1, R.MAX_ROWS do
            local r = CreateFrame("Button", "MyDeathNoteForeverRadarRow" .. i, f)
            r:SetSize(startW - 20, 24)
            r:SetPoint("TOPLEFT", 10, -36 - (i - 1) * 26)
            r:RegisterForClicks("LeftButtonUp", "RightButtonUp")

            local bg = r:CreateTexture(nil, "BACKGROUND")
            bg:SetAllPoints()
            SetSolidColor(bg, P.bgWindowBot[1], P.bgWindowBot[2], P.bgWindowBot[3], 0.55)
            bg:Hide()
            r.bg = bg

            local accent = r:CreateTexture(nil, "BORDER")
            accent:SetPoint("TOPLEFT", 0, -2)
            accent:SetPoint("BOTTOMLEFT", 0, 2)
            accent:SetWidth(2.5)
            SetSolidColor(accent, 0.95, 0.25, 0.35, 0.95)
            accent:Hide()
            r.accent = accent

            local classIcon = r:CreateTexture(nil, "ARTWORK")
            classIcon:SetSize(18, 18)
            classIcon:SetPoint("LEFT", 6, 0)
            classIcon:SetTexture(TEX.EYE)
            classIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            r.classIcon = classIcon

            local metaTxt = r:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
            metaTxt:SetPoint("RIGHT", -6, 0)
            metaTxt:SetWidth(94)
            metaTxt:SetJustifyH("RIGHT")
            if metaTxt.SetWordWrap then metaTxt:SetWordWrap(false) end
            Theme.ApplyFont(metaTxt, "semibold", 10.5)
            r.metaTxt = metaTxt

            local dirArrow = r:CreateTexture(nil, "ARTWORK")
            dirArrow:SetSize(13, 13)
            dirArrow:SetPoint("RIGHT", metaTxt, "LEFT", -4, 0)
            dirArrow:SetTexture("Interface\\Minimap\\MinimapArrow")
            dirArrow:Hide()
            r.dirArrow = dirArrow

            local nameTxt = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            nameTxt:SetPoint("LEFT", classIcon, "RIGHT", 6, 0)
            nameTxt:SetPoint("RIGHT", dirArrow, "LEFT", -4, 0)
            nameTxt:SetJustifyH("LEFT")
            if nameTxt.SetWordWrap then nameTxt:SetWordWrap(false) end
            Theme.ApplyFont(nameTxt, "semibold", 11.5)
            r.nameTxt = nameTxt

            r:SetScript("OnEnter", OnRadarRowEnter)
            r:SetScript("OnClick", OnRadarRowClick)
            r:SetScript("OnLeave", function(self)
                if not self._trackedRow then
                    self.bg:Hide()
                else
                    SetSolidColor(self.bg, 0.36, 0.12, 0.18, 0.32)
                end
                if GameTooltip then GameTooltip:Hide() end
            end)
            r:Hide()
            R.rows[i] = r
        end

        if Theme.CreateResizeGrip then
            local grip = Theme.CreateResizeGrip(f, function()
                local curW = SafeNum(f:GetWidth())
                if curW and MyDeathNoteForeverDB and MyDeathNoteForeverDB.settings then
                    MyDeathNoteForeverDB.settings.radarWidth = math.floor(math.max(290, math.min(520, curW)) + 0.5)
                end
                LayoutRadarRows()
            end)
            grip:SetSize(12, 12)
            grip:ClearAllPoints()
            grip:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -3, 3)
        end

        f:SetScript("OnSizeChanged", function()
            LayoutRadarRows()
        end)

        f:Hide()
        R.frame = f
        return f
    end

    local function RefreshRadarUI()
        InitDB()
        local s = MyDeathNoteForeverDB.settings
        local onBG = IsOnBattleground()
        local inSanctuary = IsInSanctuary()
        if not s.enabled or not s.showRadar or (not R.visible and R.dismissedUntilClear) or onBG or inSanctuary then
            if R.frame then R.frame:Hide() end
            return
        end

        local IsOppositeFactionPlayer = NS.IsOppositeFactionPlayer
        local IsSameFactionUnit = NS.IsSameFactionUnit
        local ComputeRelativeArrowAngle = NS.ComputeRelativeArrowAngle
        local alertFrame = NS.alertFrame

        local list = R.list
        local seenKeys = R.seen
        local units = R.units
        WipeTable(list)
        WipeTable(seenKeys)
        WipeTable(units)
        local fixedUnits = R.FIXED_UNITS
        for i = 1, #fixedUnits do
            units[i] = fixedUnits[i]
        end
        if IsInRaid and IsInRaid() and UnitExists then
            local raidCount = (GetNumGroupMembers and SafeNum(GetNumGroupMembers())) or 40
            if raidCount > 40 then raidCount = 40 elseif raidCount < 1 then raidCount = 40 end
            local raidUnits = R.RAID_UNITS
            for ri = 1, raidCount do
                local rt = raidUnits[ri]
                if SafeBool(UnitExists(rt)) == true then
                    units[#units + 1] = rt
                end
            end
        end
        if C_NamePlate and C_NamePlate.GetNamePlates then
            local ok, plates = pcall(C_NamePlate.GetNamePlates)
            if ok and type(plates) == "table" then
                for i = 1, #plates do
                    local plate = plates[i]
                    local u = GetPlateUnit(plate)
                    if u then units[#units + 1] = u end
                end
            end
        elseif UnitExists then
            local npUnits = R.NP_UNITS
            for np = 1, 40 do
                local npu = npUnits[np]
                if SafeBool(UnitExists(npu)) == true then
                    units[#units + 1] = npu
                end
            end
        end

        local liveCount = 0
        local poolIdx = 0
        local curZone = GetZoneDisplay()
        local runtimeCache = State.runtimeCache
        for i = 1, #units do
            local u = units[i]
            if u and UnitExists and SafeBool(UnitExists(u)) == true and UnitIsPlayer and SafeBool(UnitIsPlayer(u)) == true
                and not (UnitIsUnit and SafeBool(UnitIsUnit(u, "player")) == true)
                and not (UnitIsDeadOrGhost and SafeBool(UnitIsDeadOrGhost(u)) == true) then
                local isOpp = IsOppositeFactionPlayer and IsOppositeFactionPlayer(u)
                local isSameFac = IsSameFactionUnit and IsSameFactionUnit(u)
                local isHostileFallback = false
                if not isOpp and not isSameFac and UnitCanAttack then
                    local okA, canAtk = pcall(UnitCanAttack, "player", u)
                    if okA and SafeBool(canAtk) == true then
                        local isFr = UnitIsFriend and SafeBool(UnitIsFriend("player", u)) == true
                        local isDuelTarget = false
                        if runtimeCache.duelActive then
                            local uKey = select(1, GetUnitFullName(u))
                            local uGuid = UnitGUID and SafeStr(UnitGUID(u))
                            if (uKey and uKey == runtimeCache.lastDuelOpponentKey) or (uGuid and uGuid == runtimeCache.lastDuelOpponentGUID) then
                                isDuelTarget = true
                            end
                        end
                        if not isFr and not isDuelTarget then
                            isHostileFallback = true
                        end
                    end
                end
                local isFriendUnit = (not isOpp and not isHostileFallback) and (isSameFac or (UnitIsFriend and SafeBool(UnitIsFriend("player", u)) == true))
                local k, disp, fn, entry = nil, nil, nil, nil
                if not isFriendUnit then
                    k, disp, fn = GetUnitFullName(u)
                    entry = k and select(1, FindEntry(k, fn))
                end
                if (entry and entry.tracked) or isOpp or isHostileFallback then
                    local guid = UnitGUID and SafeStr(UnitGUID(u))
                    local uniq = guid or k or u
                    if not seenKeys[uniq] then
                        seenKeys[uniq] = true
                        liveCount = liveCount + 1
                        local cls = nil
                        if UnitClass then
                            local okC, _, cFile = pcall(UnitClass, u)
                            if okC then cls = SafeStr(cFile) end
                        end
                        local lvl = UnitLevel and SafeNum(UnitLevel(u))
                        local rel = ComputeRelativeArrowAngle and ComputeRelativeArrowAngle(u)
                        local distLbl, distHex = nil, nil
                        if alertFrame and alertFrame.GetUnitDistanceBand then
                            distLbl, distHex = alertFrame.GetUnitDistanceBand(u)
                        end
                        poolIdx = poolIdx + 1
                        local item = AcquireRadarItem(poolIdx)
                        item.name = (entry and entry.name) or disp or ("Враг (" .. u .. ")")
                        item.canAdd = (disp ~= nil or entry ~= nil)
                        item.guid = guid or (entry and entry.guid)
                        item.classFile = (entry and entry.classFile) or cls
                        item.level = (entry and entry.level) or lvl
                        item.gearScore = entry and entry.gearScore
                        item.avgILvl = entry and entry.avgILvl
                        item.specName = entry and entry.specName
                        item.guild = (entry and entry.guild) or GetUnitGuildSafe(u)
                        item.zone = curZone
                        item.isTracked = (entry ~= nil and entry.tracked == true)
                        item.isLive = true
                        item.rel = rel
                        item.distLbl = distLbl
                        item.distHex = distHex
                        item.killsOnMe = (entry and entry.killsOnMe) or 0
                        list[#list + 1] = item
                    end
                end
            end
        end

        local nowG = GetTime and SafeNum(GetTime()) or 0
        for _, atk in pairs(State.recentAttackers) do
            if type(atk) == "table" and atk.name and (nowG - (atk.at or 0)) <= 12 then
                local ak, adisp, afn = NormalizeName(atk.name)
                local uniq = atk.guid or ak or atk.name
                if uniq and not seenKeys[uniq] then
                    seenKeys[uniq] = true
                    liveCount = liveCount + 1
                    local entry = ak and select(1, FindEntry(ak, afn))
                    poolIdx = poolIdx + 1
                    local item = AcquireRadarItem(poolIdx)
                    item.name = (entry and entry.name) or adisp or atk.name
                    item.canAdd = (adisp ~= nil or entry ~= nil)
                    item.guid = atk.guid or (entry and entry.guid)
                    item.classFile = (entry and entry.classFile) or atk.classFile
                    item.level = (entry and entry.level) or atk.level
                    item.gearScore = entry and entry.gearScore
                    item.avgILvl = entry and entry.avgILvl
                    item.specName = entry and entry.specName
                    item.guild = entry and entry.guild
                    item.zone = curZone
                    item.isTracked = (entry ~= nil and entry.tracked == true)
                    item.isLive = true
                    item.recentAttack = true
                    item.killsOnMe = (entry and entry.killsOnMe) or 0
                    list[#list + 1] = item
                end
            end
        end

        if #list > 1 then
            table.sort(list, CompareRadarItems)
        end

        if #list == 0 then
            R.dismissedUntilClear = false
        end

        if (not R.visible and R.dismissedUntilClear) or (#list == 0 and not R.visible) then
            if R.frame then R.frame:Hide() end
            R.lastRenderSig = nil
            return
        end

        if #list == 0 and R.visible and MyDeathNoteForeverDB.targets then
            local nowTs = time and SafeNum(time()) or 0
            local fallback = R.fallback
            WipeTable(fallback)
            for _, e in pairs(MyDeathNoteForeverDB.targets) do
                if type(e) == "table" and e.tracked and (e.online == true or (e.lastSeen and nowTs > 0 and (nowTs - e.lastSeen) <= 900)) then
                    fallback[#fallback + 1] = e
                end
            end
            table.sort(fallback, CompareFallbackTargets)
            for i = 1, math.min(#fallback, R.MAX_ROWS) do
                local e = fallback[i]
                poolIdx = poolIdx + 1
                local item = AcquireRadarItem(poolIdx)
                item.name = e.name
                item.canAdd = true
                item.guid = e.guid
                item.classFile = e.classFile
                item.level = e.level
                item.gearScore = e.gearScore
                item.avgILvl = e.avgILvl
                item.specName = e.specName
                item.guild = e.guild
                item.isTracked = true
                item.isLive = false
                item.online = e.online
                item.zone = e.zone
                item.killsOnMe = e.killsOnMe or 0
                list[#list + 1] = item
            end
        end

        local f = BuildRadarFrame()

        if liveCount >= 3 then
            local noun = (liveCount >= 5) and "врагов" or "врага"
            local nowR = GetTime and SafeNum(GetTime()) or 0
            if (nowR - (R.lastGankWarnAt or 0)) >= 12.0 then
                R.lastGankWarnAt = nowR
                if s.alertSound then
                    PlaySoundSafe((SOUNDKIT and SOUNDKIT.RAID_WARNING) or 8959, "Master")
                end
                PrintMsg(string.format("|cffff3848ОПАСНО! Вокруг %d %s!|r", liveCount, noun))
            end
        end

        -- Build render signature to avoid redundant redraws when idle
        local sp = R.sigParts
        WipeTable(sp)
        sp[1] = tostring(liveCount)
        sp[2] = tostring(#list)
        local nRows = math.min(#list, R.MAX_ROWS)
        for i = 1, nRows do
            local it = list[i]
            sp[#sp + 1] = string.format("%s:%s:%s:%s:%s:%s",
                tostring(it.name or ""),
                tostring(it.isTracked),
                tostring(it.isLive),
                tostring(it.distLbl or ""),
                tostring(it.gearScore or ""),
                it.rel and string.format("%.1f", it.rel) or ""
            )
        end
        local sig = table.concat(sp, "|")
        if R.lastRenderSig == sig and f:IsShown() then
            return
        end
        R.lastRenderSig = sig

        if f.listShortcutBtn and f.listShortcutBtn.SetPillText then
            f.listShortcutBtn:SetPillText(L("Список", "List"), true)
        end
        if f.emptyTxt then
            f.emptyTxt:SetText(L("|cff8b95abВрагов рядом не обнаружено\n(Включите неймплейты врагов: V)|r", "|cff8b95abNo nearby enemies detected\n(Enable enemy nameplates: V)|r"))
        end
        if liveCount >= 2 then
            local noun = (liveCount >= 5) and "врагов" or "врага"
            f.hdr:SetText(L(
                string.format("|cffff3848ОПАСНО: %d %s рядом!|r", liveCount, noun),
                string.format("|cffff3848DANGER: %d enemies nearby!|r", liveCount)
            ))
            if f.SetBackdropBorderColor then
                f:SetBackdropBorderColor(0.95, 0.25, 0.32, 0.96)
            end
        elseif liveCount > 0 then
            f.hdr:SetText(string.format("|cffffd24d" .. L("Радар угроз: %d", "Threat Radar: %d") .. "|r", liveCount))
            if f.SetBackdropBorderColor then
                f:SetBackdropBorderColor(P.border[1], P.border[2], P.border[3], 0.94)
            end
        elseif #list > 0 then
            f.hdr:SetText(string.format("|cffffd24d" .. L("Радар (в сети/рядом): %d", "Radar (Online/Nearby): %d") .. "|r", #list))
            if f.SetBackdropBorderColor then
                f:SetBackdropBorderColor(P.border[1], P.border[2], P.border[3], 0.94)
            end
        else
            f.hdr:SetText("|cffffd24d" .. L("Радар угроз: 0", "Threat Radar: 0") .. "|r")
            if f.SetBackdropBorderColor then
                f:SetBackdropBorderColor(P.border[1], P.border[2], P.border[3], 0.94)
            end
        end

        if #list == 0 then
            f.emptyTxt:Show()
        else
            f.emptyTxt:Hide()
        end

        for i = 1, R.MAX_ROWS do
            local r = R.rows[i]
            local item = list[i]
            if item then
                r._item = item
                local hex = CLASS_HEX[item.classFile or ""] or "ffff6666"
                local lvlTxt = (item.level and item.level > 0) and (item.level .. " ") or ""
                r._trackedRow = item.isTracked and item.isLive
                if r.accent then
                    if item.isTracked then r.accent:Show() else r.accent:Hide() end
                end
                if not (r.IsMouseOver and r:IsMouseOver()) then
                    if r._trackedRow then
                        SetSolidColor(r.bg, 0.36, 0.12, 0.18, 0.32)
                        r.bg:Show()
                    else
                        SetSolidColor(r.bg, P.bgWindowBot[1], P.bgWindowBot[2], P.bgWindowBot[3], 0.55)
                        r.bg:Hide()
                    end
                end
                if r.classIcon and alertFrame and alertFrame.ApplyClassIcon then
                    alertFrame.ApplyClassIcon(r.classIcon, item.classFile)
                end
                if item.rel and r.dirArrow then
                    if r.dirArrow.SetRotation then r.dirArrow:SetRotation(item.rel) end
                    r.dirArrow:Show()
                elseif r.dirArrow then
                    r.dirArrow:Hide()
                end
                r.nameTxt:SetText("|c" .. hex .. lvlTxt .. item.name .. "|r")
                local thrLbl, thrHex = ComputeThreatRating(item)
                local thrDisp = thrLbl and ((thrLbl == "Опасен" and L("Опасен", "Danger")) or (thrLbl == "Равный" and L("Равный", "Even")) or (thrLbl == "Легко" and L("Легко", "Easy")) or thrLbl) or nil
                if not item.isLive then
                    r.metaTxt:SetText(item.online and ("|cff44ff66" .. L("В сети", "Online") .. "|r") or ("|cff8b95ab" .. L("Недавно", "Recent") .. "|r"))
                elseif item.distLbl and thrDisp then
                    r.metaTxt:SetText("|c" .. thrHex .. thrDisp .. "|r |c" .. item.distHex .. item.distLbl .. "|r")
                elseif thrDisp then
                    r.metaTxt:SetText("|c" .. thrHex .. thrDisp .. "|r")
                elseif item.distLbl then
                    r.metaTxt:SetText((item.isTracked and ("|cffff5566" .. L("Цель", "Target") .. "|r ") or ("|cffff9933" .. L("Враг", "Enemy") .. "|r ")) .. "|c" .. item.distHex .. item.distLbl .. "|r")
                elseif item.gearScore then
                    r.metaTxt:SetText("|cffffd24dGS " .. item.gearScore .. "|r")
                elseif item.recentAttack then
                    r.metaTxt:SetText("|cffff4455" .. L("Атаковал!", "Attacked!") .. "|r")
                else
                    r.metaTxt:SetText(item.isTracked and ("|cffff5566" .. L("Цель", "Target") .. "|r") or ("|cffff9933" .. L("Враг", "Enemy") .. "|r"))
                end
                r:Show()
            else
                r._item = nil
                r:Hide()
            end
        end

        f:SetHeight(#list == 0 and 96 or math.max(96, 46 + math.min(#list, R.MAX_ROWS) * 26))
        LayoutRadarRows()
        f:Show()
    end
    NS.RefreshRadarUI = RefreshRadarUI

    local function ToggleRadarUI()
        InitDB()
        local s = MyDeathNoteForeverDB.settings
        if not s.enabled then
            PrintMsg(L("Аддон отключён — включите его в настройках.", "Addon is disabled — enable it in Settings."))
            return false
        end
        if not s.showRadar then
            if R.frame and R.frame:IsShown() then R.frame:Hide() end
            PrintMsg(L("Радар отключён.", "Radar is disabled."))
            return false
        end
        if IsOnBattleground() or IsInSanctuary() then
            PrintMsg("Радар отключён на полях боя и в святилищах.")
            return false
        end
        local f = BuildRadarFrame()
        if f:IsShown() then
            R.visible = false
            R.dismissedUntilClear = true
            f:Hide()
        else
            R.visible = true
            R.dismissedUntilClear = false
            R.lastRenderSig = nil
            RefreshRadarUI()
            f:Show()
        end
        return true
    end
    NS.ToggleRadarUI = ToggleRadarUI
end
