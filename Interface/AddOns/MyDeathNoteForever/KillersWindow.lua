local _, NS = ...

local TEX = NS.TEX
local BACKDROP_TEMPLATE = NS.BACKDROP_TEMPLATE
local CLASS_HEX = NS.CLASS_HEX
local Theme = NS.Theme
local P = Theme.PALETTE
local State = NS.State

local SafeNum = NS.SafeNum
local SetSolidColor = NS.SetSolidColor
local NormalizeName = NS.NormalizeName
local PrintMsg = NS.PrintMsg
local FormatAgo = NS.FormatAgo
local InitDB = NS.InitDB
local L = NS.L
local FindEntry = NS.FindEntry
local UpsertTarget = NS.UpsertTarget
local NotifyDataChanged = NS.NotifyDataChanged

local IsGuildTracked = NS.IsGuildTracked
local ToggleGuildTrack = NS.ToggleGuildTrack
local ComputeThreatRating = NS.ComputeThreatRating
local AnnounceEnemyToChat = NS.AnnounceEnemyToChat
local ManualInspectKey = NS.ManualInspectKey
local QueryWhoForKey = NS.QueryWhoForKey

-- ============================================================================
-- Last 20 Killers History Window (MyDeathNoteForeverKillersFrame)
-- ============================================================================

do
    local KILLER_ROW_HEIGHT = 24
    local MAX_KILLER_ROWS   = 20
    local DETAIL_CARD_H     = 198

    local killersFrame = nil
    local killerRows = {}
    local killerScrollSlider = nil
    local killerScrollOffset = 0
    local suppressKillerScroll = false
    local selectedKillerKey = nil
    local killersFooterTxt = nil
    local visibleKillerRows = 9
    local headerCols = {}

    local function FindKillerIndexByKey(k)
        if not k or not MyDeathNoteForeverDB or type(MyDeathNoteForeverDB.recentKillers) ~= "table" then return nil end
        for i = 1, #MyDeathNoteForeverDB.recentKillers do
            if MyDeathNoteForeverDB.recentKillers[i] and MyDeathNoteForeverDB.recentKillers[i].key == k then
                return i
            end
        end
        return nil
    end

    local function FormatKillTimestamp(ts)
        ts = SafeNum(ts)
        if not ts or ts <= 0 then return "—" end
        local ago = FormatAgo(ts)
        if date then
            local ok, dt = pcall(date, "%d.%m %H:%M", ts)
            if ok and type(dt) == "string" and dt ~= "" then
                return dt .. " (" .. ago .. ")"
            end
        end
        return ago
    end

    local function LayoutKillerColumns()
        if not killersFrame or not killersFrame.tableWell then return end
        local fw = SafeNum(killersFrame:GetWidth()) or 640
        local fh = SafeNum(killersFrame:GetHeight()) or 560
        local hdrH = math.max(58, math.floor(fh * 0.1353))
        local botY = math.floor(fh * 0.9133)
        local footH = math.max(40, fh - botY)

        if killersFrame.titleIcon then
            killersFrame.titleIcon:ClearAllPoints()
            killersFrame.titleIcon:SetPoint("TOPLEFT", killersFrame, "TOPLEFT", 16, -math.floor(hdrH * 0.24))
        end
        if killersFrame.closeBtn then
            killersFrame.closeBtn:ClearAllPoints()
            killersFrame.closeBtn:SetPoint("TOPRIGHT", killersFrame, "TOPRIGHT", -14, -math.floor(hdrH * 0.24))
        end
        if killersFrame.closeFooterBtn then
            killersFrame.closeFooterBtn:ClearAllPoints()
            killersFrame.closeFooterBtn:SetPoint("BOTTOMRIGHT", killersFrame, "BOTTOMRIGHT", -14, math.max(8, math.floor((footH - 28) * 0.5)))
        end
        if killersFooterTxt then
            killersFooterTxt:ClearAllPoints()
            killersFooterTxt:SetPoint("BOTTOMLEFT", killersFrame, "BOTTOMLEFT", 16, math.max(12, math.floor((footH - 12) * 0.5)))
            killersFooterTxt:SetPoint("BOTTOMRIGHT", killersFrame, "BOTTOMRIGHT", -140, math.max(12, math.floor((footH - 12) * 0.5)))
        end
        if killersFrame.detailCard then
            killersFrame.detailCard:ClearAllPoints()
            killersFrame.detailCard:SetPoint("BOTTOMLEFT", killersFrame, "BOTTOMLEFT", 14, footH + 8)
            killersFrame.detailCard:SetPoint("BOTTOMRIGHT", killersFrame, "BOTTOMRIGHT", -14, footH + 8)
            killersFrame.detailCard:SetHeight(DETAIL_CARD_H)
        end

        local well = killersFrame.tableWell
        well:ClearAllPoints()
        well:SetPoint("TOPLEFT", killersFrame, "TOPLEFT", 14, -(hdrH + 10))
        well:SetPoint("BOTTOMRIGHT", killersFrame, "BOTTOMRIGHT", -14, footH + DETAIL_CARD_H + 16)

        local w = SafeNum(well:GetWidth()) or (fw - 28)
        local h = SafeNum(well:GetHeight()) or 220
        local rightPad = 18
        local innerW = math.max(360, w - 16 - rightPad)

        visibleKillerRows = math.max(4, math.min(MAX_KILLER_ROWS, math.floor(math.max(96, h - 28) / KILLER_ROW_HEIGHT)))

        local colIdxW  = 28
        local colLvlW  = 34
        local colGsW   = 56
        local fixedW   = 18 + colIdxW + colLvlW + colGsW
        local flexW    = math.max(180, innerW - fixedW - 12)
        local colNameW = math.floor(flexW * 0.45)
        local colLocW  = math.max(90, flexW - colNameW)

        local xIdx  = 16
        local xLvl  = xIdx + colIdxW + 4
        local xGs   = xLvl + colLvlW + 4
        local xName = xGs + colGsW + 6
        local xLoc  = xName + colNameW + 8

        if headerCols.idx  then headerCols.idx:ClearAllPoints();  headerCols.idx:SetPoint("LEFT", well, "TOPLEFT", xIdx, -11) end
        if headerCols.lvl  then headerCols.lvl:ClearAllPoints();  headerCols.lvl:SetPoint("LEFT", well, "TOPLEFT", xLvl, -11) end
        if headerCols.gs   then headerCols.gs:ClearAllPoints();   headerCols.gs:SetPoint("LEFT", well, "TOPLEFT", xGs, -11) end
        if headerCols.name then headerCols.name:ClearAllPoints(); headerCols.name:SetPoint("LEFT", well, "TOPLEFT", xName, -11) end
        if headerCols.loc  then headerCols.loc:ClearAllPoints();  headerCols.loc:SetPoint("LEFT", well, "TOPLEFT", xLoc, -11) end

        for i = 1, MAX_KILLER_ROWS do
            local r = killerRows[i]
            if r then
                r:SetWidth(innerW)
                r.idxTxt:ClearAllPoints();  r.idxTxt:SetPoint("LEFT", r, "LEFT", xIdx - 2, 0);   r.idxTxt:SetWidth(colIdxW)
                r.lvlTxt:ClearAllPoints();  r.lvlTxt:SetPoint("LEFT", r, "LEFT", xLvl - 2, 0);   r.lvlTxt:SetWidth(colLvlW)
                r.gsTxt:ClearAllPoints();   r.gsTxt:SetPoint("LEFT", r, "LEFT", xGs - 2, 0);     r.gsTxt:SetWidth(colGsW)
                r.nameTxt:ClearAllPoints(); r.nameTxt:SetPoint("LEFT", r, "LEFT", xName - 2, 0); r.nameTxt:SetWidth(colNameW)
                r.locTxt:ClearAllPoints();  r.locTxt:SetPoint("LEFT", r, "LEFT", xLoc - 2, 0);   r.locTxt:SetWidth(colLocW)
            end
        end

        if killersFrame.detailCard then
            local cw = math.max(360, (SafeNum(killersFrame.detailCard:GetWidth()) or 590) - 184)
            killersFrame.detailCard.cardName:SetWidth(cw)
            killersFrame.detailCard.cardStats:SetWidth(cw)
            killersFrame.detailCard.cardKill:SetWidth(cw)
            killersFrame.detailCard.cardCurrent:SetWidth(cw)
        end
    end

    local function UpdateDetailCard(rec, entry)
        if not killersFrame or not killersFrame.detailCard then return end
        local card = killersFrame.detailCard
        if not rec then
            card.emptyPrompt:Show()
            card.contentGroup:Hide()
            return
        end

        card.emptyPrompt:Hide()
        card.contentGroup:Show()

        local src = entry or rec
        local hex = CLASS_HEX[src.classFile or ""] or "ffff4455"
        local lvlVal = (entry and entry.level) or rec.level
        local lvlPart = lvlVal and ("|cffffd24d[" .. lvlVal .. "]|r ") or ""
        local statusStr
        if entry and entry.online == true then
            statusStr = "|cff44ff66" .. L("В сети", "Online") .. "|r"
        elseif entry and entry.online == false then
            statusStr = "|cff8b95ab" .. L("Оффлайн", "Offline") .. "|r"
        else
            statusStr = "|cffe2b74c" .. L("? не сканировался", "? not scanned") .. "|r"
        end
        local trackStr = (entry and entry.tracked) and ("|cff5aa8ff[" .. L("Отсл.", "Tracked") .. "]|r") or ("|cff8b95ab[" .. L("Не отсл.", "Untracked") .. "]|r")
        local threatLbl, threatHex = ComputeThreatRating(src)
        local thrDisp = threatLbl and ((threatLbl == "Опасен" and L("Опасен", "Dangerous")) or (threatLbl == "Равный" and L("Равный", "Even")) or (threatLbl == "Легко" and L("Легко", "Easy")) or threatLbl) or nil
        local threatStr = thrDisp and ("  |c" .. threatHex .. "[" .. thrDisp .. "]|r") or ""
        card.cardName:SetText(lvlPart .. "|c" .. hex .. (src.name or "?") .. "|r   " .. statusStr .. "  " .. trackStr .. threatStr)

        local gsVal = (entry and entry.gearScore) or rec.gearScore
        local ailVal = (entry and entry.avgILvl) or rec.avgILvl
        local gsText = gsVal and ("|cffffd24d" .. gsVal .. "|r") or ((entry and entry.inspectStatus) and ("|cff8b95ab" .. entry.inspectStatus .. "|r") or "|cff8b95ab—|r")
        local ailText = ailVal and ("|cff7cb6ff" .. ailVal .. "|r") or "|cff8b95ab—|r"
        local specStr = (src.specName and src.specName ~= "") and ("|cff9eb2d4" .. L("Спек:", "Spec:") .. "|r |cffeaeef8" .. src.specName .. "|r") or ""
        local guildVal = (entry and entry.guild) or rec.guild
        local guildStr = (guildVal and guildVal ~= "") and ("|cff9eb2d4" .. L("Гильдия:", "Guild:") .. "|r |cffb6a4e8<" .. guildVal .. ">|r") or ""
        local line2 = ""
        if specStr ~= "" and guildStr ~= "" then
            line2 = "\n" .. specStr .. "   " .. guildStr
        elseif specStr ~= "" or guildStr ~= "" then
            line2 = "\n" .. specStr .. guildStr
        end
        local kOnMe = (entry and entry.killsOnMe) or rec.killsOnMe or 1
        local kByMe = (entry and entry.myKills) or 0
        card.cardStats:SetText(string.format("|cff9eb2d4GS:|r %s   |cff9eb2d4iLvl:|r %s   |cff9eb2d4" .. L("Счёт:", "Score:") .. "|r |cffff5566-%d|r / |cff4ade80+%d|r%s",
            gsText, ailText, kOnMe, kByMe, line2))

        local kz = rec.killZone or (entry and (entry.coordZone or entry.zone)) or L("Неизвестно", "Unknown")
        local kmX = rec.killMapX or (entry and entry.mapX)
        local kmY = rec.killMapY or (entry and entry.mapY)
        local kmID = rec.killMapID or (entry and entry.mapID)
        local coordTxt = (kmX and kmY) and string.format("|cffffd24d(%.1f, %.1f)|r", kmX * 100, kmY * 100) or ("|cff8b95ab" .. L("коорд. нет", "no coords") .. "|r")
        card.cardKill:SetText(string.format("|cff9eb2d4" .. L("Убийство:", "Killed:") .. "|r |cffeaeef8%s|r %s\n|cff8b95ab" .. L("Время: %s", "Time: %s") .. "|r",
            kz, coordTxt, FormatKillTimestamp(rec.killedAt)))

        local curZone = (entry and entry.zone) or rec.killZone or L("Неизвестно", "Unknown")
        local whoAgo = (entry and entry.lastWhoAt and entry.lastWhoAt > 0) and FormatAgo(entry.lastWhoAt) or ((entry and entry.whoStatus) or "—")
        local notePart = (entry and entry.note and entry.note ~= "") and ("\n|cff9eb2d4" .. L("Заметка:", "Note:") .. "|r |cfff5e2b0" .. entry.note .. "|r") or ""
        card.cardCurrent:SetText("|cff9eb2d4" .. L("Сейчас (/who):", "Current (/who):") .. "|r |cffeaeef8" .. curZone .. "|r |cff8b95ab(" .. whoAgo .. ")|r" .. notePart)

        local mini = killersFrame.cardMiniMap
        local dot = killersFrame.cardMiniDot
        local halo = killersFrame.cardMiniHalo
        local core = killersFrame.cardMiniCore
        mini.mapID = kmID
        mini.mapX = kmX
        mini.mapY = kmY
        mini.zoneName = kz
        mini.enemyName = src.name
        mini.titleTxt:SetText("|cffe2b74c" .. kz .. "|r")

        if kmID and kmX and kmY then
            local mw = (mini.GetWidth and SafeNum(mini:GetWidth())) or 156
            local mh = (mini.GetHeight and SafeNum(mini:GetHeight())) or 122
            local px = math.max(8, math.min(mw - 8, kmX * mw))
            local py = math.max(18, math.min(mh - 18, kmY * mh))
            dot:ClearAllPoints()
            dot:SetPoint("CENTER", mini, "TOPLEFT", px, -py)
            dot:Show()
            halo:Show()
            core:Show()
            mini.coordTxt:SetText(string.format("|cffffd24d%.1f, %.1f|r", kmX * 100, kmY * 100))
            card.mapBtn:SetAlpha(1.0)
            card.wpBtn:SetAlpha(1.0)
        else
            dot:Hide()
            halo:Hide()
            core:Hide()
            mini.coordTxt:SetText("|cff8b95ab" .. L("Нет координат", "No coords") .. "|r")
            card.mapBtn:SetAlpha(0.50)
            card.wpBtn:SetAlpha(0.50)
        end

        if card.mapBtn then card.mapBtn:SetPillText(L("Точка на карте", "Show on Map"), true) end
        if card.wpBtn then card.wpBtn:SetPillText(L("Метка", "Pin"), true) end
        if card.inspBtn then card.inspBtn:SetPillText(L("Осм (GS)", "Insp (GS)"), true) end
        if card.listBtn then card.listBtn:SetPillText(L("В списке", "In List"), true) end
        if card.noteBtn then card.noteBtn:SetPillText(L("Заметка", "Note"), true) end

        if card.trackBtn then
            if entry and entry.tracked then
                card.trackBtn:SetPillText(L("Отсл: ВКЛ", "Track: ON"), true)
                card.trackBtn:SetVariant("bronze")
            else
                card.trackBtn:SetPillText(L("Отсл: ВЫКЛ", "Track: OFF"), true)
                card.trackBtn:SetVariant("slate")
            end
        end

        if card.guildBtn then
            if guildVal and guildVal ~= "" then
                local isTrackedGuild = IsGuildTracked(guildVal)
                card.guildBtn:SetAlpha(1.0)
                if isTrackedGuild then
                    card.guildBtn:SetPillText(L("-Гильдия", "-Guild"), true)
                    card.guildBtn:SetVariant("bronze")
                else
                    card.guildBtn:SetPillText(L("+Гильдия", "+Guild"), true)
                    card.guildBtn:SetVariant("slate")
                end
            else
                card.guildBtn:SetAlpha(0.55)
                card.guildBtn:SetPillText(L("+Гильдия", "+Guild"), true)
                card.guildBtn:SetVariant("slate")
            end
        end
    end

    local function RenderKillerRows()
        if not killersFrame or not killersFrame:IsShown() then return end
        InitDB()
        LayoutKillerColumns()

        local list = MyDeathNoteForeverDB.recentKillers or {}
        local total = #list
        local maxOff = math.max(0, total - visibleKillerRows)
        if killerScrollOffset > maxOff then killerScrollOffset = maxOff end
        if killerScrollOffset < 0 then killerScrollOffset = 0 end

        if killerScrollSlider and killerScrollSlider.UpdateBounds then
            suppressKillerScroll = true
            killerScrollSlider:UpdateBounds(maxOff, killerScrollOffset, visibleKillerRows, total)
            suppressKillerScroll = false
        end

        for i = 1, MAX_KILLER_ROWS do
            local row = killerRows[i]
            local listIdx = killerScrollOffset + i
            local rec = (i <= visibleKillerRows) and list[listIdx] or nil
            if row and rec then
                local entry = MyDeathNoteForeverDB.targets and MyDeathNoteForeverDB.targets[rec.key]
                local src = entry or rec
                row.killerIdx = listIdx
                row.killerKey = rec.key
                row:Show()

                local isSel = (selectedKillerKey ~= nil and selectedKillerKey == rec.key)
                row._selected = isSel
                row.UpdateVisual()

                if entry and entry.online == true then
                    SetSolidColor(row.statusDot, 0.25, 0.90, 0.45, 1)
                elseif entry and entry.online == false then
                    SetSolidColor(row.statusDot, 0.45, 0.48, 0.56, 0.9)
                else
                    SetSolidColor(row.statusDot, 0.90, 0.68, 0.24, 0.9)
                end

                row.idxTxt:SetText(string.format("|cffc8d2e6%d|r", listIdx))
                local lvl = (entry and entry.level) or rec.level
                row.lvlTxt:SetText(lvl and ("|cffffd24d" .. lvl .. "|r") or "|cff8b95ab—|r")
                local gs = (entry and entry.gearScore) or rec.gearScore
                local ail = (entry and entry.avgILvl) or rec.avgILvl
                row.gsTxt:SetText(gs and ("|cffffd24d" .. gs .. "|r") or (ail and ("|cff7cb6ff" .. ail .. "i|r") or "|cff8b95ab—|r"))

                local hex = CLASS_HEX[src.classFile or ""] or "ffffffff"
                local kCnt = (entry and entry.killsOnMe) or rec.killsOnMe or 1
                local cntBadge = (kCnt > 1) and (" |cffff5566x" .. kCnt .. "|r") or ""
                row.nameTxt:SetText("|c" .. hex .. (src.name or "?") .. "|r" .. cntBadge)

                local locStr = rec.killZone or (entry and entry.zone) or "?"
                local whenStr = FormatAgo(rec.killedAt)
                row.locTxt:SetText("|cffeaeef8" .. locStr .. "|r  |cff8b95ab| " .. whenStr .. "|r")
            elseif row then
                row.killerIdx = nil
                row.killerKey = nil
                row:Hide()
            end
        end

        if killersFrame.titleFS then
            killersFrame.titleFS:SetText("|cffffffff" .. L("Последние 20 убийц", "Last 20 Killers") .. "|r")
        end
        if killersFrame.subTitleFS then
            killersFrame.subTitleFS:SetText(L("Досье убийц, уровень угроз GS/iLvl и координаты смерти", "Killer dossier, GS/iLvl threat & death coordinates"))
        end
        if killersFrame.closeFooterBtn then
            killersFrame.closeFooterBtn:SetPillText(L("Закрыть", "Close"), false)
        end
        if headerCols.lvl  then headerCols.lvl:SetText(L("Ур.", "Lvl")) end
        if headerCols.name then headerCols.name:SetText(L("Ник убийцы", "Killer Name")) end
        if headerCols.loc  then headerCols.loc:SetText(L("Локация / когда", "Zone / When")) end
        if killersFrame.detailCard and killersFrame.detailCard.emptyPrompt then
            killersFrame.detailCard.emptyPrompt:SetText(L("Выберите убийцу в таблице выше, чтобы открыть досье и координаты", "Select a killer above to inspect dossier & coords"))
        end

        if killersFooterTxt then
            killersFooterTxt:SetText(string.format("|cff999999" .. L("Убийц в истории:", "Killers recorded:") .. "|r |cffdca77f%d / 20|r   |cff888888" .. L("ЛКМ — досье | ПКМ — заметка", "Click: dossier | Right-Click: note") .. "|r", total))
        end

        local selIdx = selectedKillerKey and FindKillerIndexByKey(selectedKillerKey) or nil
        if not selIdx and list[1] then
            selIdx = 1
            selectedKillerKey = list[1].key
        end
        local selRec = selIdx and list[selIdx] or nil
        local selEntry = selRec and MyDeathNoteForeverDB.targets and MyDeathNoteForeverDB.targets[selRec.key] or nil
        UpdateDetailCard(selRec, selEntry)
    end

    local function SelectKillerByIndexOrKey(indexOrKey)
        InitDB()
        local list = MyDeathNoteForeverDB.recentKillers or {}
        local rec = nil
        if type(indexOrKey) == "number" then
            rec = list[indexOrKey]
        elseif type(indexOrKey) == "string" then
            local idx = FindKillerIndexByKey(indexOrKey)
            if idx then
                rec = list[idx]
            else
                local nk, _, fn = NormalizeName(indexOrKey)
                local foundE = nk and select(1, FindEntry(nk, fn))
                local lookupKey = (foundE and foundE.key) or nk
                local idx2 = lookupKey and FindKillerIndexByKey(lookupKey)
                rec = idx2 and list[idx2] or nil
            end
        end
        if not rec then return nil end

        selectedKillerKey = rec.key
        State.highlightedTargetKey = rec.key
        if killersFrame then
            RenderKillerRows()
        end
        NotifyDataChanged("pins")
        NotifyDataChanged("list")
        return rec
    end
    NS.SelectKillerByIndexOrKey = SelectKillerByIndexOrKey

    local function RefreshKillersUI()
        if killersFrame and killersFrame:IsShown() then
            RenderKillerRows()
        end
    end
    NS.RefreshKillersUI = RefreshKillersUI

    local function EnsureKillersFrame()
        if killersFrame then return killersFrame end
        InitDB()
        local s = MyDeathNoteForeverDB.settings
        local ks = type(s.killersSize) == "table" and s.killersSize or { 620, 560 }
        local w0 = math.max(560, math.min(1100, SafeNum(ks[1]) or 620))
        local h0 = math.max(420, math.min(860, SafeNum(ks[2]) or 560))

        local f = CreateFrame("Frame", "MyDeathNoteForeverKillersFrame", UIParent, BACKDROP_TEMPLATE)
        f:SetSize(w0, h0)
        local pt = s.killersPoint or { "CENTER", "UIParent", "CENTER", 110, 10 }
        f:SetPoint(pt[1], _G[pt[2]] or UIParent, pt[3], pt[4], pt[5])
        f:SetMovable(true)
        f:EnableMouse(true)
        f:SetClampedToScreen(true)
        if f.SetResizable then f:SetResizable(true) end
        if f.SetResizeBounds then
            pcall(f.SetResizeBounds, f, 560, 420, 1100, 860)
        elseif f.SetMinResize then
            pcall(f.SetMinResize, f, 560, 420)
            if f.SetMaxResize then pcall(f.SetMaxResize, f, 1100, 860) end
        end
        f:SetFrameStrata("DIALOG")
        Theme.ApplyGlassSkin(f, { bgAlpha = 1.00, noHeaderBar = true })
        if type(_G.UISpecialFrames) == "table" then
            table.insert(_G.UISpecialFrames, "MyDeathNoteForeverKillersFrame")
        end

        if TEX.UI.foreverBg then
            local euiBg = f:CreateTexture(nil, "BACKGROUND", nil, 0)
            euiBg:SetAllPoints(f)
            euiBg:SetTexture(TEX.UI.foreverBg)
            euiBg:SetTexCoord(0.2291, 1.0, 0.0, 1.0)
            f._euiBg = euiBg
        end

        f:RegisterForDrag("LeftButton")
        f:SetScript("OnDragStart", f.StartMoving)
        f:SetScript("OnDragStop", function(self)
            self:StopMovingOrSizing()
            local p, _, rp, x, y = self:GetPoint()
            local sx, sy = SafeNum(x), SafeNum(y)
            if type(p) == "string" and type(rp) == "string" and sx and sy then
                MyDeathNoteForeverDB.settings.killersPoint = { p, "UIParent", rp, sx, sy }
            end
        end)

        -- Header
        local titleIcon = f:CreateTexture(nil, "ARTWORK")
        titleIcon:SetSize(34, 34)
        titleIcon:SetPoint("TOPLEFT", 14, -13)
        titleIcon:SetTexture(TEX.UI.brandIcon or TEX.UI.clock)
        titleIcon:SetTexCoord(0, 1, 0, 1)
        f.titleIcon = titleIcon

        local title = f:CreateFontString(nil, "OVERLAY")
        title:SetPoint("TOPLEFT", titleIcon, "TOPRIGHT", 10, 2)
        title:SetJustifyH("LEFT")
        Theme.ApplyFont(title, "bold", 18)
        title:SetText("|cffffffff" .. L("Последние 20 убийц", "Last 20 Killers") .. "|r")
        f.titleFS = title

        local subTitle = f:CreateFontString(nil, "OVERLAY")
        subTitle:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -3)
        subTitle:SetJustifyH("LEFT")
        Theme.ApplyFont(subTitle, "regular", 11)
        subTitle:SetTextColor(1, 1, 1, 0.53)
        subTitle:SetText(L("Досье убийц, уровень угроз GS/iLvl и координаты смерти", "Killer dossier, GS/iLvl threat & death coordinates"))
        f.subTitleFS = subTitle

        local closeBtn = Theme.CreateCloseBtn(f, 26, function() f:Hide() end, L("Закрыть окно", "Close window"))
        closeBtn:SetPoint("TOPRIGHT", -14, -14)
        f.closeBtn = closeBtn

        -- Table Well
        local tableWell = CreateFrame("Frame", nil, f, BACKDROP_TEMPLATE)
        tableWell:SetPoint("TOPLEFT", 14, -84)
        tableWell:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -14, DETAIL_CARD_H + 62)
        Theme.ApplyWellSkin(tableWell)
        f.tableWell = tableWell

        local function AddKCol(text)
            local fs = tableWell:CreateFontString(nil, "OVERLAY")
            Theme.ApplyFont(fs, "semibold", 11)
            fs:SetTextColor(1, 1, 1, 0.53)
            fs:SetText(text)
            return fs
        end
        headerCols.idx  = AddKCol("#")
        headerCols.lvl  = AddKCol(L("Ур.", "Lvl"))
        headerCols.gs   = AddKCol("GS")
        headerCols.name = AddKCol(L("Ник убийцы", "Killer Name"))
        headerCols.loc  = AddKCol(L("Локация / когда", "Zone / When"))

        local topRule = Theme.CreateDivider(tableWell, 0.85)
        topRule:SetPoint("TOPLEFT", 8, -24)
        topRule:SetPoint("TOPRIGHT", -8, -24)

        local tableArea = CreateFrame("Frame", nil, tableWell)
        tableArea:SetPoint("TOPLEFT", 2, -26)
        tableArea:SetPoint("BOTTOMRIGHT", -16, 4)
        if tableArea.SetClipsChildren then tableArea:SetClipsChildren(true) end
        tableArea:EnableMouseWheel(true)
        tableArea:SetScript("OnMouseWheel", function(_, delta)
            killerScrollOffset = killerScrollOffset - delta
            RenderKillerRows()
        end)

        killerScrollSlider = Theme.CreateCustomScrollbar(tableWell, function(val)
            if suppressKillerScroll then return end
            killerScrollOffset = math.floor(val + 0.5)
            RenderKillerRows()
        end)
        killerScrollSlider:ClearAllPoints()
        killerScrollSlider:SetPoint("TOPRIGHT", tableWell, "TOPRIGHT", -4, -26)
        killerScrollSlider:SetPoint("BOTTOMRIGHT", tableWell, "BOTTOMRIGHT", -4, 6)

        for i = 1, MAX_KILLER_ROWS do
            local row = CreateFrame("Button", nil, tableArea)
            row:SetSize(498, KILLER_ROW_HEIGHT)
            row:SetPoint("TOPLEFT", tableArea, "TOPLEFT", 0, -(i - 1) * KILLER_ROW_HEIGHT)
            row:RegisterForClicks("LeftButtonUp", "RightButtonUp")

            local bg = row:CreateTexture(nil, "BACKGROUND")
            bg:SetAllPoints()
            SetSolidColor(bg, 0, 0, 0, (i % 2 == 0) and 0.22 or 0.10)
            row.bg = bg

            local selBar = row:CreateTexture(nil, "ARTWORK")
            selBar:SetPoint("TOPLEFT", 2, -2)
            selBar:SetPoint("BOTTOMLEFT", 2, 2)
            selBar:SetWidth(2.5)
            SetSolidColor(selBar, P.amberAccent[1], P.amberAccent[2], P.amberAccent[3], 1.0)
            selBar:Hide()
            row.selBar = selBar

            row._hovered = false
            row._selected = false
            row.UpdateVisual = function()
                if row._selected then
                    SetSolidColor(bg, P.bgRowSel[1], P.bgRowSel[2], P.bgRowSel[3], P.bgRowSel[4])
                    selBar:Show()
                elseif row._hovered then
                    SetSolidColor(bg, 1.0, 1.0, 1.0, 0.07)
                    selBar:Hide()
                else
                    SetSolidColor(bg, 0, 0, 0, (i % 2 == 0) and 0.22 or 0.10)
                    selBar:Hide()
                end
            end

            local dot = row:CreateTexture(nil, "ARTWORK")
            dot:SetSize(7, 7)
            dot:SetPoint("LEFT", 6, 0)
            dot:SetTexture(TEX.UI.dotGlow)
            row.statusDot = dot

            local idxTxt = row:CreateFontString(nil, "OVERLAY")
            idxTxt:SetJustifyH("LEFT")
            Theme.ApplyFont(idxTxt, "semibold", 11)
            row.idxTxt = idxTxt

            local lvlTxt = row:CreateFontString(nil, "OVERLAY")
            lvlTxt:SetJustifyH("LEFT")
            Theme.ApplyFont(lvlTxt, "semibold", 11)
            row.lvlTxt = lvlTxt

            local gsTxt = row:CreateFontString(nil, "OVERLAY")
            gsTxt:SetJustifyH("LEFT")
            Theme.ApplyFont(gsTxt, "semibold", 11)
            row.gsTxt = gsTxt

            local nameTxt = row:CreateFontString(nil, "OVERLAY")
            nameTxt:SetJustifyH("LEFT")
            if nameTxt.SetWordWrap then nameTxt:SetWordWrap(false) end
            Theme.ApplyFont(nameTxt, "semibold", 11.5)
            row.nameTxt = nameTxt

            local locTxt = row:CreateFontString(nil, "OVERLAY")
            locTxt:SetJustifyH("LEFT")
            if locTxt.SetWordWrap then locTxt:SetWordWrap(false) end
            Theme.ApplyFont(locTxt, "regular", 11)
            row.locTxt = locTxt

            row:SetScript("OnEnter", function(self)
                self._hovered = true
                self.UpdateVisual()
            end)
            row:SetScript("OnLeave", function(self)
                self._hovered = false
                self.UpdateVisual()
            end)
            row:SetScript("OnClick", function(self, btn)
                if not self.killerKey then return end
                if btn == "RightButton" then
                    if not MyDeathNoteForeverDB.targets[self.killerKey] then
                        local idx = FindKillerIndexByKey(self.killerKey)
                        local rec = idx and MyDeathNoteForeverDB.recentKillers[idx]
                        if rec then
                            UpsertTarget(rec.name, { classFile = rec.classFile, level = rec.level, zone = rec.killZone, source = "kill" })
                        end
                    end
                    if NS.OpenNoteModal then NS.OpenNoteModal(self.killerKey) end
                else
                    SelectKillerByIndexOrKey(self.killerKey)
                end
            end)

            killerRows[i] = row
        end
        f.rows = killerRows

        killersFooterTxt = f:CreateFontString(nil, "OVERLAY")
        killersFooterTxt:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 16, 16)
        killersFooterTxt:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -140, 16)
        killersFooterTxt:SetJustifyH("LEFT")
        Theme.ApplyFont(killersFooterTxt, "regular", 10.5)

        local closeFooterBtn = Theme.CreatePillBtn(f, {
            width = 110, height = 28, variant = "slate", text = L("Закрыть", "Close"), fontSize = 11.5
        }, function() f:Hide() end)
        closeFooterBtn:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -14, 10)
        f.closeFooterBtn = closeFooterBtn

        -- Docked Detail Card + Interactive Mini-Map Preview (fixed height bottom dock, no window jump)
        local card = CreateFrame("Frame", nil, f, BACKDROP_TEMPLATE)
        card:SetPoint("BOTTOMLEFT", 14, 54)
        card:SetPoint("BOTTOMRIGHT", -14, 54)
        card:SetHeight(DETAIL_CARD_H)
        Theme.ApplyWellSkin(card)
        f.detailCard = card

        local emptyPrompt = card:CreateFontString(nil, "OVERLAY")
        emptyPrompt:SetPoint("CENTER", 0, 0)
        Theme.ApplyFont(emptyPrompt, "regular", 12)
        emptyPrompt:SetTextColor(1, 1, 1, 0.53)
        emptyPrompt:SetText(L("Выберите убийцу в таблице выше, чтобы открыть досье и координаты", "Select a killer above to inspect dossier & coords"))
        card.emptyPrompt = emptyPrompt

        local contentGroup = CreateFrame("Frame", nil, card)
        contentGroup:SetAllPoints()
        contentGroup:Hide()
        card.contentGroup = contentGroup

        local cName = contentGroup:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        cName:SetPoint("TOPLEFT", 12, -10)
        cName:SetJustifyH("LEFT")
        if cName.SetWordWrap then cName:SetWordWrap(false) end
        Theme.ApplyFont(cName, "bold", 13)
        card.cardName = cName

        local cStats = contentGroup:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        cStats:SetPoint("TOPLEFT", 12, -32)
        cStats:SetJustifyH("LEFT")
        Theme.ApplyFont(cStats, "regular", 11)
        card.cardStats = cStats

        local cKill = contentGroup:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        cKill:SetPoint("TOPLEFT", 12, -64)
        cKill:SetJustifyH("LEFT")
        Theme.ApplyFont(cKill, "regular", 11)
        card.cardKill = cKill

        local cCurrent = contentGroup:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        cCurrent:SetPoint("TOPLEFT", cKill, "BOTTOMLEFT", 0, -4)
        cCurrent:SetJustifyH("LEFT")
        if cCurrent.SetMaxLines then pcall(cCurrent.SetMaxLines, cCurrent, 3) end
        Theme.ApplyFont(cCurrent, "regular", 11)
        card.cardCurrent = cCurrent

        -- Interactive Mini-Map Preview Box
        local mini = CreateFrame("Button", nil, contentGroup, BACKDROP_TEMPLATE)
        mini:SetSize(156, 122)
        mini:SetPoint("TOPRIGHT", -10, -10)
        Theme.ApplyWellSkin(mini)
        f.cardMiniMap = mini

        local gridH = mini:CreateTexture(nil, "BORDER")
        gridH:SetPoint("LEFT", 4, 0)
        gridH:SetPoint("RIGHT", -4, 0)
        gridH:SetHeight(1)
        SetSolidColor(gridH, P.border[1], P.border[2], P.border[3], 0.45)

        local gridV = mini:CreateTexture(nil, "BORDER")
        gridV:SetPoint("TOP", 0, -4)
        gridV:SetPoint("BOTTOM", 0, 4)
        gridV:SetWidth(1)
        SetSolidColor(gridV, P.border[1], P.border[2], P.border[3], 0.45)

        local mTitle = mini:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        mTitle:SetPoint("TOPLEFT", 6, -5)
        mTitle:SetPoint("TOPRIGHT", -6, -5)
        mTitle:SetJustifyH("CENTER")
        if mTitle.SetWordWrap then mTitle:SetWordWrap(false) end
        Theme.ApplyFont(mTitle, "semibold", 10.5)
        mini.titleTxt = mTitle

        local mCoord = mini:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        mCoord:SetPoint("BOTTOMLEFT", 6, 5)
        mCoord:SetPoint("BOTTOMRIGHT", -6, 5)
        mCoord:SetJustifyH("CENTER")
        Theme.ApplyFont(mCoord, "semibold", 10.5)
        mini.coordTxt = mCoord

        local mDot = mini:CreateTexture(nil, "OVERLAY", nil, 2)
        mDot:SetSize(8, 8)
        SetSolidColor(mDot, 1.0, 0.16, 0.24, 1.0)
        mDot:Hide()
        f.cardMiniDot = mDot

        local mHalo = mini:CreateTexture(nil, "OVERLAY", nil, 1)
        mHalo:SetSize(18, 18)
        mHalo:SetPoint("CENTER", mDot, "CENTER", 0, 0)
        SetSolidColor(mHalo, 1.0, 0.35, 0.22, 0.45)
        mHalo:Hide()
        f.cardMiniHalo = mHalo

        local mCore = mini:CreateTexture(nil, "OVERLAY", nil, 3)
        mCore:SetSize(3, 3)
        mCore:SetPoint("CENTER", mDot, "CENTER", 0, 0)
        SetSolidColor(mCore, 1.0, 0.92, 0.72, 1.0)
        mCore:Hide()
        f.cardMiniCore = mCore

        local pulseElapsed = 0
        mini:SetScript("OnUpdate", function(_, el)
            if not mHalo:IsShown() then return end
            pulseElapsed = pulseElapsed + (el or 0)
            local a = 0.30 + 0.40 * (0.5 + 0.5 * math.sin(pulseElapsed * 5.0))
            if mHalo.SetAlpha then mHalo:SetAlpha(a) end
        end)

        mini:SetScript("OnEnter", function(self)
            if GameTooltip then
                GameTooltip:SetOwner(self, "ANCHOR_TOP")
                GameTooltip:AddLine("|cffdca77f" .. L("Точка на карте зоны", "Zone Map Pin") .. "|r")
                if self.mapID and self.mapX and self.mapY then
                    GameTooltip:AddLine(string.format("%s (%.1f, %.1f)", self.zoneName or "?", self.mapX * 100, self.mapY * 100), 1, 1, 1)
                    GameTooltip:AddLine(L("ЛКМ: открыть карту мира и выделить врага", "Click: open World Map and highlight enemy"), 0.55, 0.95, 0.65)
                    GameTooltip:AddLine(L("Shift+ЛКМ: также поставить метку (Waypoint)", "Shift+Click: also set Waypoint"), 0.65, 0.85, 1.0)
                else
                    GameTooltip:AddLine(L("Координаты убийства не зафиксированы.", "Death coordinates not recorded."), 0.75, 0.75, 0.8)
                end
                GameTooltip:Show()
            end
        end)
        mini:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
        mini:SetScript("OnClick", function()
            if selectedKillerKey and NS.OpenEnemyOnMap then
                NS.OpenEnemyOnMap(selectedKillerKey, IsShiftKeyDown and IsShiftKeyDown(), true)
            end
        end)

        -- Card Action Pills Bar (2 clean rows, Midnight Slate UI palette)
        local mapBtn = Theme.CreatePillBtn(contentGroup, {
            width = 114, height = 22, variant = "bronze", text = L("Точка на карте", "Show on Map"), fontSize = 10.5
        }, function()
            if selectedKillerKey and NS.OpenEnemyOnMap then
                NS.OpenEnemyOnMap(selectedKillerKey, IsShiftKeyDown and IsShiftKeyDown(), true)
            end
        end, L("Открыть карту мира и подсветить врага (+Shift: метка)", "Open World Map and highlight enemy (+Shift: pin)"))
        mapBtn:SetPoint("BOTTOMLEFT", 12, 10)
        card.mapBtn = mapBtn

        local wpBtn = Theme.CreatePillBtn(contentGroup, {
            width = 64, height = 22, variant = "slate", text = L("Метка", "Pin"), fontSize = 10.5
        }, function()
            if not selectedKillerKey then return end
            local idx = FindKillerIndexByKey(selectedKillerKey)
            local rec = idx and MyDeathNoteForeverDB.recentKillers[idx]
            local e = MyDeathNoteForeverDB.targets[selectedKillerKey]
            local mID = (rec and rec.killMapID) or (e and e.mapID)
            local mX = (rec and rec.killMapX) or (e and e.mapX)
            local mY = (rec and rec.killMapY) or (e and e.mapY)
            local zn = (rec and rec.killZone) or (e and (e.coordZone or e.zone))
            local nm = (e and e.name) or (rec and rec.name)
            if not mID or not mX or not mY then
                PrintMsg(L("Нет координат для установки метки пути: ", "No coordinates for waypoint: ") .. tostring(nm or "?"))
                return
            end
            if NS.SetEnemyWaypoint then
                NS.SetEnemyWaypoint(mID, mX, mY, nm, zn)
            end
        end, L("Поставить путевую точку Blizzard (User Waypoint)", "Set Blizzard User Waypoint"))
        wpBtn:SetPoint("LEFT", mapBtn, "RIGHT", 6, 0)
        card.wpBtn = wpBtn

        local whoBtn = Theme.CreatePillBtn(contentGroup, {
            width = 50, height = 22, variant = "slate", text = "/who", fontSize = 10.5
        }, function()
            if not selectedKillerKey then return end
            if not MyDeathNoteForeverDB.targets[selectedKillerKey] then
                local idx = FindKillerIndexByKey(selectedKillerKey)
                local rec = idx and MyDeathNoteForeverDB.recentKillers[idx]
                if rec then
                    UpsertTarget(rec.name, {
                        classFile = rec.classFile,
                        level = rec.level,
                        zone = rec.killZone,
                        source = "kill",
                    })
                end
            end
            QueryWhoForKey(selectedKillerKey, true)
        end, L("Проверить онлайн и локацию через /who", "Check online status and zone via /who"))
        whoBtn:SetPoint("LEFT", wpBtn, "RIGHT", 6, 0)
        card.whoBtn = whoBtn

        local inspBtn = Theme.CreatePillBtn(contentGroup, {
            width = 74, height = 22, variant = "slate", text = L("Осм (GS)", "Insp (GS)"), fontSize = 10.5
        }, function()
            if not selectedKillerKey then return end
            if not MyDeathNoteForeverDB.targets[selectedKillerKey] then
                local idx = FindKillerIndexByKey(selectedKillerKey)
                local rec = idx and MyDeathNoteForeverDB.recentKillers[idx]
                if rec then
                    UpsertTarget(rec.name, { classFile = rec.classFile, level = rec.level, source = "kill" })
                end
            end
            ManualInspectKey(selectedKillerKey)
        end, L("Ручной осмотр GS / iLvl, если враг рядом", "Inspect GS / iLvl manually when nearby"))
        inspBtn:SetPoint("LEFT", whoBtn, "RIGHT", 6, 0)
        card.inspBtn = inspBtn

        local listBtn = Theme.CreatePillBtn(contentGroup, {
            width = 74, height = 22, variant = "slate", text = L("В списке", "In List"), fontSize = 10.5
        }, function()
            if selectedKillerKey then
                State.highlightedTargetKey = selectedKillerKey
                if NS.OpenUI then NS.OpenUI("list") end
                if NS.ScrollToHighlightedTarget then NS.ScrollToHighlightedTarget() end
            end
        end, L("Перейти к врагу в основном окне My Death Note Forever", "Jump to enemy in main window"))
        listBtn:SetPoint("BOTTOMLEFT", mapBtn, "TOPLEFT", 0, 5)
        card.listBtn = listBtn

        local trackBtn = Theme.CreatePillBtn(contentGroup, {
            width = 92, height = 22, variant = "bronze", text = L("Отсл: ВКЛ", "Track: ON"), fontSize = 10.5
        }, function()
            if not selectedKillerKey then return end
            local e = MyDeathNoteForeverDB.targets[selectedKillerKey]
            if not e then
                local idx = FindKillerIndexByKey(selectedKillerKey)
                local rec = idx and MyDeathNoteForeverDB.recentKillers[idx]
                if rec then
                    e = UpsertTarget(rec.name, {
                        classFile = rec.classFile,
                        level = rec.level,
                        gearScore = rec.gearScore,
                        avgILvl = rec.avgILvl,
                        zone = rec.killZone,
                        mapID = rec.killMapID,
                        mapX = rec.killMapX,
                        mapY = rec.killMapY,
                        source = "kill",
                    })
                end
            end
            if e then
                e.tracked = not e.tracked
                if NS.RefreshAllPlateMarkers then NS.RefreshAllPlateMarkers() end
                NotifyDataChanged("pins")
                NotifyDataChanged("killers")
                NotifyDataChanged("list")
            end
        end, L("Включить / выключить отслеживание этого врага", "Toggle tracking for this enemy"))
        trackBtn:SetPoint("LEFT", listBtn, "RIGHT", 6, 0)
        card.trackBtn = trackBtn

        local noteBtn = Theme.CreatePillBtn(contentGroup, {
            width = 72, height = 22, variant = "slate", text = L("Заметка", "Note"), fontSize = 10.5
        }, function()
            if not selectedKillerKey then return end
            if not MyDeathNoteForeverDB.targets[selectedKillerKey] then
                local idx = FindKillerIndexByKey(selectedKillerKey)
                local rec = idx and MyDeathNoteForeverDB.recentKillers[idx]
                if rec then
                    UpsertTarget(rec.name, { classFile = rec.classFile, level = rec.level, zone = rec.killZone, source = "kill" })
                end
            end
            if NS.OpenNoteModal then NS.OpenNoteModal(selectedKillerKey) end
        end, L("Добавить или изменить заметку", "Add or edit note"))
        noteBtn:SetPoint("LEFT", trackBtn, "RIGHT", 6, 0)
        card.noteBtn = noteBtn

        local guildBtn = Theme.CreatePillBtn(contentGroup, {
            width = 86, height = 22, variant = "slate", text = L("+Гильдия", "+Guild"), fontSize = 10.5
        }, function()
            if not selectedKillerKey then return end
            local e = MyDeathNoteForeverDB.targets[selectedKillerKey]
            local idx = FindKillerIndexByKey(selectedKillerKey)
            local rec = idx and MyDeathNoteForeverDB.recentKillers[idx]
            local gName = (e and e.guild) or (rec and rec.guild)
            if gName and gName ~= "" then
                local on, clean = ToggleGuildTrack(gName)
                PrintMsg((on and L("Гильдия добавлена в отслеживание: <", "Guild added to tracking: <") or L("Гильдия убрана: <", "Guild removed: <")) .. clean .. ">")
                NotifyDataChanged("killers")
                NotifyDataChanged("list")
            else
                PrintMsg(L("Гильдия врага ещё не определена (должен появиться рядом).", "Enemy guild not known yet (must appear nearby)."))
            end
        end, L("Отслеживать всю гильдию этого врага", "Track this enemy's entire guild"))
        guildBtn:SetPoint("LEFT", noteBtn, "RIGHT", 6, 0)
        card.guildBtn = guildBtn

        Theme.CreateResizeGrip(f, function()
            local curW = SafeNum(f:GetWidth()) or 620
            local curH = SafeNum(f:GetHeight()) or 560
            MyDeathNoteForeverDB.settings.killersSize = {
                math.floor(math.max(560, math.min(1100, curW)) + 0.5),
                math.floor(math.max(420, math.min(860, curH)) + 0.5),
            }
            RenderKillerRows()
        end)

        f:SetScript("OnSizeChanged", function()
            RenderKillerRows()
        end)
        f:SetScript("OnShow", function()
            RenderKillerRows()
        end)

        f:Hide()
        killersFrame = f
        NS.killersFrame = f
        return f
    end

    local function OpenKillersUI(selectKeyOrToggle)
        InitDB()
        local f = EnsureKillersFrame()
        local wasShown = f:IsShown()
        if selectKeyOrToggle then
            if not wasShown then f:Show() end
            if f.Raise then pcall(f.Raise, f) end
            local rec = SelectKillerByIndexOrKey(selectKeyOrToggle)
            if not rec and wasShown then
                RenderKillerRows()
            end
            return f
        end
        if wasShown then
            f:Hide()
        else
            f:Show()
            if f.Raise then pcall(f.Raise, f) end
        end
        return f
    end
    NS.RefreshKillersWindow = RenderKillerRows
    NS.RenderKillerRows = RenderKillerRows
    NS.OpenKillersUI = OpenKillersUI
end
