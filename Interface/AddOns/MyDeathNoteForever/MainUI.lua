local _, NS = ...

local TEX = NS.TEX
local BACKDROP_TEMPLATE = NS.BACKDROP_TEMPLATE
local CLASS_HEX = NS.CLASS_HEX
local CLASS_NAMES_RU = NS.CLASS_NAMES_RU
local Theme = NS.Theme
local P = Theme.PALETTE
local State = NS.State

local SafeStr = NS.SafeStr
local SafeNum = NS.SafeNum
local SafeBool = NS.SafeBool
local WipeTable = NS.WipeTable
local PlaySoundSafe = NS.PlaySoundSafe
local SetSolidColor = NS.SetSolidColor
local Trim = NS.Trim
local LowerUTF8 = NS.LowerUTF8
local GetUnitFullName = NS.GetUnitFullName
local PrintMsg = NS.PrintMsg
local FormatAgo = NS.FormatAgo
local InitDB = NS.InitDB
local L = NS.L
local UpsertTarget = NS.UpsertTarget
local NotifyDataChanged = NS.NotifyDataChanged

local IsGuildTracked = NS.IsGuildTracked
local ToggleGuildTrack = NS.ToggleGuildTrack
local ComputeThreatRating = NS.ComputeThreatRating
local AnnounceEnemyToChat = NS.AnnounceEnemyToChat
local ExportTargetsString = NS.ExportTargetsString
local ImportTargetsString = NS.ImportTargetsString
local ManualInspectKey = NS.ManualInspectKey
local QueryWhoForKey = NS.QueryWhoForKey
local QueryNextWho = NS.QueryNextWho

-- ============================================================================
-- Modals: Note Editor, Clear Confirm, Import/Export & Tracked Guilds
-- ============================================================================

do
    local notePopup, confirmPopup, iePopup, guildsPopup

    local function OpenNoteModal(entryKey)
        InitDB()
        local entry = entryKey and MyDeathNoteForeverDB.targets[entryKey]
        if not entry then return end

        if not notePopup then
            notePopup = CreateFrame("Frame", "MyDeathNoteForeverNotePopup", UIParent, BACKDROP_TEMPLATE)
            notePopup:SetSize(368, 154)
            notePopup:SetPoint("CENTER", UIParent, "CENTER", 0, 40)
            notePopup:SetFrameStrata("FULLSCREEN_DIALOG")
            notePopup:EnableMouse(true)
            notePopup:SetClampedToScreen(true)
            Theme.ApplyGlassSkin(notePopup, { bgAlpha = 0.98, noHeaderBar = true })
            if TEX.UI.foreverBg then
                local bg = notePopup:CreateTexture(nil, "BACKGROUND", nil, 0)
                bg:SetAllPoints(notePopup); bg:SetTexture(TEX.UI.foreverBg); bg:SetTexCoord(0.2291, 1.0, 0.0, 1.0)
            end
            if type(_G.UISpecialFrames) == "table" then
                table.insert(_G.UISpecialFrames, "MyDeathNoteForeverNotePopup")
            end

            local title = notePopup:CreateFontString(nil, "OVERLAY", "GameFontNormal")
            title:SetPoint("TOPLEFT", 14, -12)
            title:SetPoint("TOPRIGHT", -36, -12)
            title:SetJustifyH("LEFT")
            Theme.ApplyFont(title, "bold", 13)
            notePopup.title = title

            local closeBtn = Theme.CreateCloseBtn(notePopup, 20, function() notePopup:Hide() end)
            closeBtn:SetPoint("TOPRIGHT", -8, -8)

            local div = Theme.CreateDivider(notePopup, 0.75)
            div:SetPoint("TOPLEFT", 12, -36)
            div:SetPoint("TOPRIGHT", -12, -36)

            local box = Theme.CreateIconInput(notePopup, {
                height = 28,
                placeholder = L("Введите заметку о цели...", "Enter target note..."),
                maxLetters = 180,
                hasClear = true,
            })
            box:SetPoint("TOPLEFT", 14, -48)
            box:SetPoint("TOPRIGHT", -14, -48)
            notePopup.box = box

            local function saveNote()
                local k = notePopup.entryKey
                local e = k and MyDeathNoteForeverDB.targets[k]
                if e then
                    local txt = Trim(box:GetText())
                    e.note = (txt ~= "") and txt or nil
                    PrintMsg(L("Заметка обновлена для ", "Note updated for ") .. e.name)
                    NotifyDataChanged("list")
                    NotifyDataChanged("killers")
                end
                notePopup:Hide()
            end

            box:SetScript("OnEnterPressed", saveNote)
            box:SetScript("OnEscapePressed", function() notePopup:Hide() end)

            local saveBtn = Theme.CreatePillBtn(notePopup, {
                width = 104, height = 26, variant = "emerald", text = L("Сохранить", "Save"), fontSize = 11.5
            }, saveNote)
            saveBtn:SetPoint("BOTTOMLEFT", 14, 14)

            local clrBtn = Theme.CreatePillBtn(notePopup, {
                width = 92, height = 26, variant = "amber", text = L("Очистить", "Clear"), fontSize = 11.5
            }, function()
                box:SetText("")
                saveNote()
            end)
            clrBtn:SetPoint("LEFT", saveBtn, "RIGHT", 8, 0)

            local cancelBtn = Theme.CreatePillBtn(notePopup, {
                width = 90, height = 26, variant = "slate", text = L("Отмена", "Cancel"), fontSize = 11.5
            }, function() notePopup:Hide() end)
            cancelBtn:SetPoint("BOTTOMRIGHT", -14, 14)
            notePopup.saveBtn = saveBtn
            notePopup.clrBtn = clrBtn
            notePopup.cancelBtn = cancelBtn
        end

        local hex = CLASS_HEX[entry.classFile or ""] or "ffffffff"
        notePopup.entryKey = entry.key
        notePopup.title:SetText("|cffe2b74c" .. L("Заметка:", "Note:") .. "|r |c" .. hex .. entry.name .. "|r")
        if notePopup.box and notePopup.box._hint then notePopup.box._hint:SetText(L("Введите заметку о цели...", "Enter target note...")) end
        if notePopup.saveBtn then notePopup.saveBtn:SetPillText(L("Сохранить", "Save"), false) end
        if notePopup.clrBtn then notePopup.clrBtn:SetPillText(L("Очистить", "Clear"), false) end
        if notePopup.cancelBtn then notePopup.cancelBtn:SetPillText(L("Отмена", "Cancel"), false) end
        notePopup.box:SetText(entry.note or "")
        notePopup:Show()
        notePopup.box:SetFocus()
    end
    NS.OpenNoteModal = OpenNoteModal

    local function OpenClearConfirmModal()
        InitDB()
        local cnt, kCnt, gCnt = 0, 0, 0
        for _ in pairs(MyDeathNoteForeverDB.targets) do cnt = cnt + 1 end
        if type(MyDeathNoteForeverDB.recentKillers) == "table" then kCnt = #MyDeathNoteForeverDB.recentKillers end
        if type(MyDeathNoteForeverDB.guilds) == "table" then
            for _ in pairs(MyDeathNoteForeverDB.guilds) do gCnt = gCnt + 1 end
        end
        if cnt == 0 and kCnt == 0 and gCnt == 0 then
            PrintMsg(L("Список врагов уже пуст.", "Enemy list is already empty."))
            return
        end

        if not confirmPopup then
            confirmPopup = CreateFrame("Frame", "MyDeathNoteForeverConfirmPopup", UIParent, BACKDROP_TEMPLATE)
            confirmPopup:SetSize(360, 134)
            confirmPopup:SetPoint("CENTER", UIParent, "CENTER", 0, 40)
            confirmPopup:SetFrameStrata("FULLSCREEN_DIALOG")
            confirmPopup:EnableMouse(true)
            confirmPopup:SetClampedToScreen(true)
            Theme.ApplyGlassSkin(confirmPopup, { bgAlpha = 0.98, noHeaderBar = true })
            if TEX.UI.foreverBg then
                local bg = confirmPopup:CreateTexture(nil, "BACKGROUND", nil, 0)
                bg:SetAllPoints(confirmPopup); bg:SetTexture(TEX.UI.foreverBg); bg:SetTexCoord(0.2291, 1.0, 0.0, 1.0)
            end
            if type(_G.UISpecialFrames) == "table" then
                table.insert(_G.UISpecialFrames, "MyDeathNoteForeverConfirmPopup")
            end

            local msg = confirmPopup:CreateFontString(nil, "OVERLAY", "GameFontNormal")
            msg:SetPoint("TOP", 0, -18)
            msg:SetWidth(328)
            msg:SetJustifyH("CENTER")
            Theme.ApplyFont(msg, "semibold", 12)
            confirmPopup.msg = msg

            local div = Theme.CreateDivider(confirmPopup, 0.75)
            div:SetPoint("TOPLEFT", 16, -72)
            div:SetPoint("TOPRIGHT", -16, -72)

            local yesBtn = Theme.CreatePillBtn(confirmPopup, {
                width = 142, height = 26, variant = "crimson", text = L("Да, очистить", "Yes, Clear All"), fontSize = 11.5
            }, function()
                WipeTable(MyDeathNoteForeverDB.targets)
                WipeTable(MyDeathNoteForeverDB.recentKillers)
                if type(MyDeathNoteForeverDB.guilds) == "table" then WipeTable(MyDeathNoteForeverDB.guilds) end
                WipeTable(State.recentAttackers)
                WipeTable(State.lastAlertAt)
                WipeTable(State.lastInspectRequestAt)
                WipeTable(State.cachedInspectSnapshots)
                WipeTable(State.whoQueue)
                State.whoPendingKey = nil
                State.highlightedTargetKey = nil
                confirmPopup:Hide()
                if NS.RefreshAllPlateMarkers then NS.RefreshAllPlateMarkers() end
                NotifyDataChanged("all")
                PrintMsg(L("Список врагов, убийц и гильдий полностью очищен.", "Enemies, killers and guilds cleared."))
            end)
            yesBtn:SetPoint("BOTTOMLEFT", 20, 14)

            local noBtn = Theme.CreatePillBtn(confirmPopup, {
                width = 120, height = 26, variant = "slate", text = L("Отмена", "Cancel"), fontSize = 11.5
            }, function() confirmPopup:Hide() end)
            noBtn:SetPoint("BOTTOMRIGHT", -20, 14)
            confirmPopup.yesBtn = yesBtn
            confirmPopup.noBtn = noBtn
        end

        if confirmPopup.yesBtn then confirmPopup.yesBtn:SetPillText(L("Да, очистить", "Yes, Clear All"), false) end
        if confirmPopup.noBtn then confirmPopup.noBtn:SetPillText(L("Отмена", "Cancel"), false) end
        confirmPopup.msg:SetText(string.format(L("|cffff6b6bОчистить все списки?|r\n|cff8f9bb3Целей:|r |cffffffff%d|r  |  |cff8f9bb3Убийц:|r |cffffffff%d|r  |  |cff8f9bb3Гильдий:|r |cffffffff%d|r", "|cffff6b6bClear all lists?|r\n|cff8f9bb3Targets:|r |cffffffff%d|r  |  |cff8f9bb3Killers:|r |cffffffff%d|r  |  |cff8f9bb3Guilds:|r |cffffffff%d|r"), cnt, kCnt, gCnt))
        confirmPopup:Show()
    end
    NS.OpenClearConfirmModal = OpenClearConfirmModal

    local function OpenImportExportModal(mode)
        InitDB()
        if not iePopup then
            local p = CreateFrame("Frame", "MyDeathNoteForeverImportExportPopup", UIParent, BACKDROP_TEMPLATE)
            p:SetSize(480, 304)
            p:SetPoint("CENTER", 0, 40)
            p:SetFrameStrata("FULLSCREEN_DIALOG")
            p:EnableMouse(true)
            p:SetClampedToScreen(true)
            Theme.ApplyGlassSkin(p, { bgAlpha = 0.98, noHeaderBar = true })
            if TEX.UI.foreverBg then
                local bg = p:CreateTexture(nil, "BACKGROUND", nil, 0)
                bg:SetAllPoints(p); bg:SetTexture(TEX.UI.foreverBg); bg:SetTexCoord(0.2291, 1.0, 0.0, 1.0)
            end
            if type(_G.UISpecialFrames) == "table" then
                table.insert(_G.UISpecialFrames, "MyDeathNoteForeverImportExportPopup")
            end

            local hdrIcon = p:CreateTexture(nil, "ARTWORK")
            hdrIcon:SetSize(16, 16)
            hdrIcon:SetPoint("TOPLEFT", 14, -12)
            hdrIcon:SetTexture(TEX.UI.book)

            local title = p:CreateFontString(nil, "OVERLAY", "GameFontNormal")
            title:SetPoint("LEFT", hdrIcon, "RIGHT", 8, 0)
            Theme.ApplyFont(title, "bold", 13)
            title:SetText("|cffeaeef8" .. L("Экспорт / Импорт списка (MDN1 / EOG1)", "Export / Import List (MDN1 / EOG1)") .. "|r")
            p.titleFS = title

            local closeTopBtn = Theme.CreateCloseBtn(p, 20, function() p:Hide() end)
            closeTopBtn:SetPoint("TOPRIGHT", -8, -8)

            local boxBg = CreateFrame("Frame", nil, p, BACKDROP_TEMPLATE)
            boxBg:SetPoint("TOPLEFT", 14, -40)
            boxBg:SetPoint("BOTTOMRIGHT", -14, 50)
            Theme.ApplyWellSkin(boxBg)
            boxBg:EnableMouse(true)

            local scroll = CreateFrame("ScrollFrame", "MyDeathNoteForeverIEScrollFrame", boxBg)
            scroll:SetPoint("TOPLEFT", 8, -8)
            scroll:SetPoint("BOTTOMRIGHT", -20, 8)
            if scroll.SetClipsChildren then scroll:SetClipsChildren(true) end

            local slider = Theme.CreateCustomScrollbar(boxBg, function(val)
                if scroll.SetVerticalScroll then
                    scroll:SetVerticalScroll(val)
                end
            end)
            slider:ClearAllPoints()
            slider:SetPoint("TOPRIGHT", boxBg, "TOPRIGHT", -4, -6)
            slider:SetPoint("BOTTOMRIGHT", boxBg, "BOTTOMRIGHT", -4, 6)

            local eb = CreateFrame("EditBox", "MyDeathNoteForeverIEEditBox", scroll)
            eb:SetWidth(420)
            eb:SetHeight(196)
            eb:SetMultiLine(true)
            eb:SetAutoFocus(false)
            eb:SetMaxLetters(0)
            eb:SetFontObject(GameFontHighlightSmall)
            Theme.ApplyFont(eb, "regular", 11)
            eb:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
            if scroll.SetScrollChild then
                pcall(scroll.SetScrollChild, scroll, eb)
            else
                eb:SetPoint("TOPLEFT", scroll, "TOPLEFT", 0, 0)
                eb:SetPoint("TOPRIGHT", scroll, "TOPRIGHT", 0, 0)
            end
            p.eb = eb

            local function SyncIEScrollBounds()
                local range = (scroll.GetVerticalScrollRange and SafeNum(scroll:GetVerticalScrollRange())) or 0
                local cur = (scroll.GetVerticalScroll and SafeNum(scroll:GetVerticalScroll())) or 0
                local vis = SafeNum(scroll:GetHeight()) or 180
                if slider and slider.UpdateBounds then
                    slider:UpdateBounds(range, cur, vis, vis + range)
                end
            end
            if scroll.SetScript then
                scroll:SetScript("OnScrollRangeChanged", function() SyncIEScrollBounds() end)
                scroll:SetScript("OnVerticalScroll", function(_, offset)
                    if slider and not slider:IsDragging() then
                        local range = (scroll.GetVerticalScrollRange and SafeNum(scroll:GetVerticalScrollRange())) or 0
                        local vis = SafeNum(scroll:GetHeight()) or 180
                        slider:UpdateBounds(range, offset, vis, vis + range)
                    end
                end)
                scroll:EnableMouseWheel(true)
                scroll:SetScript("OnMouseWheel", function(_, delta)
                    local cur = (scroll.GetVerticalScroll and SafeNum(scroll:GetVerticalScroll())) or 0
                    local range = (scroll.GetVerticalScrollRange and SafeNum(scroll:GetVerticalScrollRange())) or 0
                    local nxt = math.max(0, math.min(range, cur - delta * 24))
                    if scroll.SetVerticalScroll then scroll:SetVerticalScroll(nxt) end
                end)
            end
            boxBg:SetScript("OnMouseDown", function() eb:SetFocus() end)

            local exportBtn = Theme.CreatePillBtn(p, {
                width = 116, height = 26, variant = "amber", text = L("Экспорт", "Export"), fontSize = 11.5
            }, function()
                eb:SetText(ExportTargetsString())
                eb:HighlightText()
                eb:SetFocus()
                SyncIEScrollBounds()
            end)
            exportBtn:SetPoint("BOTTOMLEFT", 14, 14)

            local importBtn = Theme.CreatePillBtn(p, {
                width = 116, height = 26, variant = "emerald", text = L("Импорт", "Import"), fontSize = 11.5
            }, function()
                local nt, ng = ImportTargetsString(eb:GetText())
                PrintMsg(string.format(L("Импорт завершён: добавлено врагов — %d, гильдий — %d.", "Import complete: added %d enemies, %d guilds."), nt, ng))
                NotifyDataChanged("all")
                p:Hide()
            end)
            importBtn:SetPoint("LEFT", exportBtn, "RIGHT", 8, 0)

            local closeBtn = Theme.CreatePillBtn(p, {
                width = 96, height = 26, variant = "slate", text = L("Закрыть", "Close"), fontSize = 11.5
            }, function() p:Hide() end)
            closeBtn:SetPoint("BOTTOMRIGHT", -14, 14)
            p.exportBtn = exportBtn
            p.importBtn = importBtn
            p.closeBtn = closeBtn

            iePopup = p
        end
        if iePopup.titleFS then iePopup.titleFS:SetText("|cffeaeef8" .. L("Экспорт / Импорт списка (MDN1 / EOG1)", "Export / Import List (MDN1 / EOG1)") .. "|r") end
        if iePopup.exportBtn then iePopup.exportBtn:SetPillText(L("Экспорт", "Export"), false) end
        if iePopup.importBtn then iePopup.importBtn:SetPillText(L("Импорт", "Import"), false) end
        if iePopup.closeBtn then iePopup.closeBtn:SetPillText(L("Закрыть", "Close"), false) end
        if mode == "export" then
            iePopup.eb:SetText(ExportTargetsString())
            iePopup.eb:HighlightText()
            iePopup.eb:SetFocus()
        else
            iePopup.eb:SetText("")
            iePopup.eb:SetFocus()
        end
        iePopup:Show()
    end
    NS.OpenImportExportModal = OpenImportExportModal

    local guildRows = {}
    local guildScrollOffset = 0
    local guildSlider = nil
    local suppressGuildScroll = false

    local function RenderGuildsModal()
        if not guildsPopup or not guildsPopup:IsShown() then return end
        InitDB()
        local list = {}
        for _, g in pairs(MyDeathNoteForeverDB.guilds or {}) do
            if type(g) == "table" and g.tracked ~= false and g.name then
                list[#list + 1] = g
            end
        end
        table.sort(list, function(a, b) return LowerUTF8(a.name) < LowerUTF8(b.name) end)
        local VISIBLE_G = 8
        local maxOff = math.max(0, #list - VISIBLE_G)
        if guildScrollOffset > maxOff then guildScrollOffset = maxOff end
        if guildScrollOffset < 0 then guildScrollOffset = 0 end
        if guildSlider and guildSlider.UpdateBounds then
            suppressGuildScroll = true
            guildSlider:UpdateBounds(maxOff, guildScrollOffset, VISIBLE_G, #list)
            suppressGuildScroll = false
        end
        if #list == 0 then
            guildsPopup.emptyTxt:Show()
        else
            guildsPopup.emptyTxt:Hide()
        end
        for i = 1, VISIBLE_G do
            local r = guildRows[i]
            local g = list[guildScrollOffset + i]
            if r and g then
                r.gKey = g.key
                r.gName = g.name
                r.nameTxt:SetText(string.format("|cffffffff<%s>|r  |cff8c96a8(" .. L("добавлена %s", "added %s") .. ")|r", g.name, FormatAgo(g.addedAt)))
                r:Show()
            elseif r then
                r.gKey = nil
                r:Hide()
            end
        end
        if guildsPopup.subTxt then
            guildsPopup.subTxt:SetText(string.format(L("Отслеживается: |cffdca77f%d|r  |  авто-метка всех участников гильдии", "Tracked: |cffdca77f%d|r  |  auto-marks all guild members"), #list))
        end
        if guildsPopup.footerHint then
            guildsPopup.footerHint:SetText(L("Добавляйте враждебные гильдии для мгновенного оповещения", "Add hostile guilds for instant proximity alerts"))
        end
        if NS.UpdateGuildsBadge then NS.UpdateGuildsBadge() end
    end

    local function OpenGuildsModal()
        InitDB()
        if not guildsPopup then
            local p = CreateFrame("Frame", "MyDeathNoteForeverGuildsPopup", UIParent, BACKDROP_TEMPLATE)
            p:SetSize(486, 412)
            local gPt = _G.MyDeathNoteForeverDB and _G.MyDeathNoteForeverDB.settings and _G.MyDeathNoteForeverDB.settings.guildsPopupPoint
            if type(gPt) == "table" and type(gPt[1]) == "string" then
                p:SetPoint(gPt[1], _G[gPt[2]] or UIParent, gPt[3] or gPt[1], tonumber(gPt[4]) or 0, tonumber(gPt[5]) or 0)
            else
                p:SetPoint("CENTER", 0, 30)
            end
            p:SetFrameStrata("FULLSCREEN_DIALOG")
            p:EnableMouse(true)
            p:SetClampedToScreen(true)
            Theme.ApplyGlassSkin(p, { bgAlpha = 0.98, noHeaderBar = true })
            if TEX.UI.foreverBg then
                local euiBg = p:CreateTexture(nil, "BACKGROUND", nil, 0)
                euiBg:SetAllPoints(p)
                euiBg:SetTexture(TEX.UI.foreverBg)
                euiBg:SetTexCoord(0.2291, 1.0, 0.0, 1.0)
                p._euiBg = euiBg
            end
            if type(_G.UISpecialFrames) == "table" then
                table.insert(_G.UISpecialFrames, "MyDeathNoteForeverGuildsPopup")
            end
            p:SetMovable(true)
            p:RegisterForDrag("LeftButton")
            p:SetScript("OnDragStart", p.StartMoving)
            p:SetScript("OnDragStop", function(self)
                self:StopMovingOrSizing()
                local pt, _, rp, x, y = self:GetPoint()
                if type(pt) == "string" and type(rp) == "string" and _G.MyDeathNoteForeverDB and _G.MyDeathNoteForeverDB.settings then
                    _G.MyDeathNoteForeverDB.settings.guildsPopupPoint = { pt, "UIParent", rp, math.floor((x or 0) + 0.5), math.floor((y or 0) + 0.5) }
                end
            end)

            local hdrIcon = p:CreateTexture(nil, "ARTWORK")
            hdrIcon:SetSize(24, 24)
            hdrIcon:SetPoint("TOPLEFT", 16, -15)
            hdrIcon:SetTexture(TEX.UI.guilds)
            if hdrIcon.SetVertexColor then hdrIcon:SetVertexColor(P.amberAccent[1], P.amberAccent[2], P.amberAccent[3], 1) end

            local title = p:CreateFontString(nil, "OVERLAY")
            title:SetPoint("TOPLEFT", hdrIcon, "TOPRIGHT", 10, 2)
            Theme.ApplyFont(title, "bold", 17)
            title:SetText("|cffffffff" .. L("Враждебные гильдии", "Enemy Guilds") .. "|r")
            p.titleFS = title

            local subTxt = p:CreateFontString(nil, "OVERLAY")
            subTxt:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -2)
            subTxt:SetPoint("RIGHT", p, "RIGHT", -52, 0)
            subTxt:SetJustifyH("LEFT")
            Theme.ApplyFont(subTxt, "regular", 11)
            subTxt:SetTextColor(1, 1, 1, 0.53)
            p.subTxt = subTxt

            local closeTopBtn = Theme.CreateCloseBtn(p, 24, function() p:Hide() end, L("Закрыть окно", "Close window"))
            closeTopBtn:SetPoint("TOPRIGHT", -12, -12)

            local addBox = Theme.CreateIconInput(p, {
                name = "MyDeathNoteForeverGuildAddBox",
                icon = TEX.UI.search,
                height = 28,
                placeholder = L("Точное название гильдии...", "Exact guild name..."),
                maxLetters = 48,
            })
            addBox:SetPoint("TOPLEFT", 14, -68)
            addBox:SetPoint("TOPRIGHT", -132, -68)
            p.addBox = addBox

            local function AddGuildFromBox()
                local txt = Trim(addBox:GetText())
                if txt == "" then return end
                if IsGuildTracked(txt) then
                    addBox:SetText("")
                    addBox:ClearFocus()
                    PrintMsg(L("Гильдия уже отслеживается: <", "Guild already tracked: <") .. txt .. ">")
                    RenderGuildsModal()
                    return
                end
                local _, clean = ToggleGuildTrack(txt)
                addBox:SetText("")
                addBox:ClearFocus()
                PrintMsg(L("Гильдия добавлена в отслеживание: <", "Guild added to watch list: <") .. clean .. ">")
                RenderGuildsModal()
                NotifyDataChanged("list")
            end
            addBox:SetScript("OnEnterPressed", AddGuildFromBox)
            addBox:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)

            local addGBtn = Theme.CreatePillBtn(p, {
                width = 112, height = 28, variant = "amber", text = L("+ Гильдия", "+ Guild"), fontSize = 11.5
            }, AddGuildFromBox)
            addGBtn:SetPoint("LEFT", addBox, "RIGHT", 6, 0)
            p.addGBtn = addGBtn

            local well = CreateFrame("Frame", nil, p, BACKDROP_TEMPLATE)
            well:SetPoint("TOPLEFT", 14, -104)
            well:SetPoint("BOTTOMRIGHT", -14, 48)
            Theme.ApplyWellSkin(well)

            local viewport = CreateFrame("Frame", nil, well)
            viewport:SetPoint("TOPLEFT", 4, -4)
            viewport:SetPoint("BOTTOMRIGHT", -18, 4)
            if viewport.SetClipsChildren then viewport:SetClipsChildren(true) end
            viewport:EnableMouseWheel(true)
            viewport:SetScript("OnMouseWheel", function(_, delta)
                guildScrollOffset = guildScrollOffset - (delta or 0)
                RenderGuildsModal()
            end)

            local emptyTxt = viewport:CreateFontString(nil, "OVERLAY")
            emptyTxt:SetPoint("CENTER", 0, 0)
            Theme.ApplyFont(emptyTxt, "regular", 12)
            emptyTxt:SetTextColor(1, 1, 1, 0.53)
            emptyTxt:SetText(L("Пока нет отслеживаемых гильдий.\nВведите название выше, чтобы добавить.", "No tracked guilds yet.\nEnter a guild name above to add it."))
            emptyTxt:Hide()
            p.emptyTxt = emptyTxt

            guildSlider = Theme.CreateCustomScrollbar(well, function(v)
                if suppressGuildScroll then return end
                guildScrollOffset = math.floor((SafeNum(v) or 0) + 0.5)
                RenderGuildsModal()
            end)
            guildSlider:ClearAllPoints()
            guildSlider:SetPoint("TOPRIGHT", well, "TOPRIGHT", -4, -6)
            guildSlider:SetPoint("BOTTOMRIGHT", well, "BOTTOMRIGHT", -4, 6)

            for i = 1, 8 do
                local r = CreateFrame("Button", nil, viewport)
                r:SetSize(434, 28)
                r:SetPoint("TOPLEFT", 0, -(i - 1) * 30)
                local bg = r:CreateTexture(nil, "BACKGROUND")
                bg:SetAllPoints()
                SetSolidColor(bg, 0, 0, 0, (i % 2 == 0) and 0.22 or 0.10)
                r:SetScript("OnEnter", function() SetSolidColor(bg, 1, 1, 1, 0.07) end)
                r:SetScript("OnLeave", function() SetSolidColor(bg, 0, 0, 0, (i % 2 == 0) and 0.22 or 0.10) end)

                local nameTxt = r:CreateFontString(nil, "OVERLAY")
                nameTxt:SetPoint("LEFT", 10, 0)
                nameTxt:SetPoint("RIGHT", -34, 0)
                nameTxt:SetJustifyH("LEFT")
                if nameTxt.SetWordWrap then nameTxt:SetWordWrap(false) end
                Theme.ApplyFont(nameTxt, "semibold", 12)
                r.nameTxt = nameTxt
                local delBtn = Theme.CreatePillBtn(r, {
                    width = 22, height = 20, variant = "crimson", icon = TEX.UI.delete, iconSize = 10, padX = 0, text = ""
                }, function()
                    if r.gKey and MyDeathNoteForeverDB.guilds and MyDeathNoteForeverDB.guilds[r.gKey] then
                        local nm = r.gName or r.gKey
                        MyDeathNoteForeverDB.guilds[r.gKey] = nil
                        PrintMsg(L("Гильдия убрана: <", "Guild removed: <") .. nm .. ">")
                        RenderGuildsModal()
                        NotifyDataChanged("list")
                    end
                end, function() return L("Удалить гильдию из отслеживания", "Remove guild from tracking") end)
                delBtn:SetPoint("RIGHT", -4, 0)
                r:Hide()
                guildRows[i] = r
            end

            local fHint = p:CreateFontString(nil, "OVERLAY")
            fHint:SetPoint("BOTTOMLEFT", 16, 15)
            fHint:SetPoint("BOTTOMRIGHT", -126, 15)
            fHint:SetJustifyH("LEFT")
            if fHint.SetWordWrap then fHint:SetWordWrap(false) end
            Theme.ApplyFont(fHint, "regular", 10.5)
            fHint:SetTextColor(1, 1, 1, 0.50)
            p.footerHint = fHint

            local closeBtn = Theme.CreatePillBtn(p, {
                width = 104, height = 26, variant = "slate", text = L("Закрыть", "Close"), fontSize = 11.5
            }, function() p:Hide() end)
            closeBtn:SetPoint("BOTTOMRIGHT", -14, 9)
            p.closeBtn = closeBtn
            p:SetScript("OnShow", RenderGuildsModal)
            guildsPopup = p
        end
        if guildsPopup.titleFS then guildsPopup.titleFS:SetText("|cffffffff" .. L("Враждебные гильдии", "Enemy Guilds") .. "|r") end
        if guildsPopup.addBox and guildsPopup.addBox._hint then guildsPopup.addBox._hint:SetText(L("Точное название гильдии...", "Exact guild name...")) end
        if guildsPopup.addGBtn then guildsPopup.addGBtn:SetPillText(L("+ Гильдия", "+ Guild"), false) end
        if guildsPopup.emptyTxt then guildsPopup.emptyTxt:SetText(L("Пока нет отслеживаемых гильдий.\nВведите название выше, чтобы добавить.", "No tracked guilds yet.\nEnter a guild name above to add it.")) end
        if guildsPopup.closeBtn then guildsPopup.closeBtn:SetPillText(L("Закрыть", "Close"), false) end
        guildsPopup:Show()
        RenderGuildsModal()
    end
    NS.OpenGuildsModal = OpenGuildsModal
end

-- ============================================================================
-- Main Responsive UI (EllesmereUI Forever Concept: Sidebar, EUI BG, Flat Tabs)
-- ============================================================================

do
    local ROW_HEIGHT   = 40
    local MAX_ROW_POOL = 24

    local mainFrame, listPane, settingsPane, closeBtn
    local activeTab = "list"
    local filterMode = "all"
    local settingsSubTab = "all"
    local sortMode = "smart"
    local searchQuery = ""
    local scrollOffset = 0
    local visibleRowCount = 10
    local suppressScrollSync = false
    local applyingLoc = false

    local filteredKeys = {}
    local rows = {}
    local colHeaderFS = {}
    local settingsDynamicItems = {}
    local settingsRefreshers = {}
    local UI = {}
    local colGeom = {
        xChk = 6, wChk = 34, xStat = 42, wStat = 76,
        xName = 122, wName = 200, xGS = 328, wGS = 100,
        xZone = 434, wZone = 160, xScore = 600, wScore = 64,
        xAct = 674, actW = 236, compactAct = false,
    }

    local FILTER_ORDER = { "all", "online", "tracked", "killers" }
    local SORT_ORDER   = { "smart", "kills", "level", "gs", "name" }
    local MARKER_STYLE_ORDER = { "skull", "eye", "compact" }
    local LANG_ORDER   = { "auto", "ru", "en" }

    local function GetSortLabel(mode)
        if mode == "kills" then return L("Сорт.: Убийства", "Sort: Kills on Me")
        elseif mode == "level" then return L("Сорт.: Уровень", "Sort: Level")
        elseif mode == "gs" then return L("Сорт.: GearScore", "Sort: GearScore")
        elseif mode == "name" then return L("Сорт.: Имя (А-Я)", "Sort: Name (A-Z)") end
        return L("Сорт.: Актуальные", "Sort: Relevant")
    end

    local function GetMarkerStyleLabel(style)
        if style == "eye" then return L("Знак + Ник", "Crest + Name")
        elseif style == "compact" then return L("Компактно (GS)", "Compact (GS)") end
        return L("Череп + Ник", "Skull + Name")
    end

    local function GetLangBtnLabel(pref)
        if pref == "ru" then return L("Русский", "Russian")
        elseif pref == "en" then return "English" end
        return L("Авто (", "Auto (") .. string.upper(NS.GetLang()) .. ")"
    end

    local function UpdateGuildsBadge()
        local gCnt = 0
        for _, g in pairs((MyDeathNoteForeverDB and MyDeathNoteForeverDB.guilds) or {}) do
            if type(g) == "table" and g.tracked ~= false then
                gCnt = gCnt + 1
            end
        end
        if UI.navGuilds and UI.navGuilds.label then
            UI.navGuilds.label:SetText(string.format(L("Гильдии (%d)", "Guilds (%d)"), gCnt))
        end
        if UI.sbStatGuilds then
            if UI.sbStatGuilds.lbl then
                UI.sbStatGuilds.lbl:SetText(L("Гильдии", "Guilds"))
                UI.sbStatGuilds.val:SetText(string.format("|cffdca77f%d|r", gCnt))
            else
                UI.sbStatGuilds:SetText(string.format("%s: |cffdca77f%d|r", L("Гильдии", "Guilds"), gCnt))
            end
        end
    end
    NS.UpdateGuildsBadge = UpdateGuildsBadge

    local function UpdateHeaderMetrics()
        InitDB()
        local totalCnt, trackedCnt, onlineCnt, deathsTotal = 0, 0, 0, 0
        for _, e in pairs(MyDeathNoteForeverDB.targets or {}) do
            if type(e) == "table" then
                totalCnt = totalCnt + 1
                if e.tracked then trackedCnt = trackedCnt + 1 end
                if e.online == true then onlineCnt = onlineCnt + 1 end
                deathsTotal = deathsTotal + (e.killsOnMe or 0)
            end
        end
        local function SetStatRow(r, labelTxt, valFmt, val)
            if not r then return end
            if r.lbl and r.val then
                r.lbl:SetText(labelTxt)
                r.val:SetText(string.format(valFmt, val))
            elseif r.SetText then
                r:SetText(string.format("%s: " .. valFmt, labelTxt, val))
            end
        end
        SetStatRow(UI.sbStatTargets, L("Целей", "Targets"), "|cffffffff%d|r", totalCnt)
        SetStatRow(UI.sbStatTracked, L("Отсл.", "Tracked"), "|cffdca77f%d|r", trackedCnt)
        SetStatRow(UI.sbStatOnline,  L("В сети", "Online"), "|cff4ade80%d|r", onlineCnt)
        SetStatRow(UI.sbStatDeaths,  L("Убито нас", "Deaths"), "|cffff6b6b%d|r", deathsTotal)
    end
    NS.UpdateHeaderMetrics = UpdateHeaderMetrics

    local function RefreshSettingsControls()
        for i = 1, #settingsRefreshers do
            settingsRefreshers[i]()
        end
    end
    NS.RefreshSettingsControls = RefreshSettingsControls

    local function EntryMatchesFilter(e)
        if filterMode == "online" then
            return e.online == true
        elseif filterMode == "tracked" then
            return e.tracked == true
        elseif filterMode == "killers" then
            return (e.killsOnMe or 0) > 0
        end
        return true
    end

    local function EntryMatchesQuery(e, q)
        if q == "" then return true end
        local clsRu = CLASS_NAMES_RU[e.classFile or ""] or ""
        local clsEn = (NS.CLASS_NAMES_EN and NS.CLASS_NAMES_EN[e.classFile or ""]) or ""
        local hay = LowerUTF8((e.name or "") .. " " .. (e.zone or "") .. " " .. (e.note or "") .. " " .. (e.guild or "") .. " " .. (e.specName or "") .. " " .. clsRu .. " " .. clsEn)
        return hay:find(q, 1, true) ~= nil
    end

    local function CompareEntries(ka, kb)
        local targets = MyDeathNoteForeverDB.targets
        local ea, eb = targets[ka], targets[kb]
        if not ea or not eb then return ka < kb end

        if sortMode == "kills" then
            if (ea.killsOnMe or 0) ~= (eb.killsOnMe or 0) then
                return (ea.killsOnMe or 0) > (eb.killsOnMe or 0)
            end
        elseif sortMode == "level" then
            if (ea.level or 0) ~= (eb.level or 0) then
                return (ea.level or 0) > (eb.level or 0)
            end
        elseif sortMode == "gs" then
            local ga = ea.gearScore or (ea.avgILvl and ea.avgILvl * 10) or 0
            local gb = eb.gearScore or (eb.avgILvl and eb.avgILvl * 10) or 0
            if ga ~= gb then return ga > gb end
        elseif sortMode == "name" then
            return (ea.name or ka) < (eb.name or kb)
        end

        if (ea.online == true) ~= (eb.online == true) then
            return ea.online == true
        end
        if (ea.tracked == true) ~= (eb.tracked == true) then
            return ea.tracked == true
        end
        local ta = math.max(ea.lastSeen or 0, ea.lastKillAt or 0)
        local tb = math.max(eb.lastSeen or 0, eb.lastKillAt or 0)
        if ta ~= tb then return ta > tb end
        if (ea.killsOnMe or 0) ~= (eb.killsOnMe or 0) then
            return (ea.killsOnMe or 0) > (eb.killsOnMe or 0)
        end
        return ka < kb
    end

    local function ApplyColumnGeometry()
        if not UI.listWell or not UI.listViewport then return end
        local wellW = SafeNum(UI.listWell:GetWidth()) or 700
        local vpH   = SafeNum(UI.listViewport:GetHeight()) or 320
        local innerW = math.max(480, wellW - 20)

        visibleRowCount = math.max(4, math.min(MAX_ROW_POOL, math.floor(vpH / ROW_HEIGHT)))

        local compact = (innerW < 640)
        local c1W = 34 -- 26x26 rounded squircle checkbox
        local c2W = compact and 60 or 72
        local c6W = compact and 54 or 62
        local c7W = compact and 214 or 236
        local gaps = 34
        local flexW = math.max(120, innerW - (c1W + c2W + c6W + c7W + gaps))
        local c3W = math.floor(flexW * 0.45)
        local c4W = math.floor(flexW * 0.24)
        local c5W = math.max(54, flexW - c3W - c4W)

        colGeom.xChk   = 6
        colGeom.wChk   = c1W
        colGeom.xStat  = colGeom.xChk + c1W + 4
        colGeom.wStat  = c2W
        colGeom.xName  = colGeom.xStat + c2W + 6
        colGeom.wName  = c3W
        colGeom.xGS    = colGeom.xName + c3W + 6
        colGeom.wGS    = c4W
        colGeom.xZone  = colGeom.xGS + c4W + 6
        colGeom.wZone  = c5W
        colGeom.xScore = colGeom.xZone + c5W + 4
        colGeom.wScore = c6W
        colGeom.xAct   = colGeom.xScore + c6W + 10
        colGeom.actW   = c7W
        colGeom.compactAct = compact

        if colHeaderFS.status then colHeaderFS.status:ClearAllPoints(); colHeaderFS.status:SetPoint("LEFT", UI.colHdrFrame, "LEFT", colGeom.xStat, 0) end
        if colHeaderFS.name   then colHeaderFS.name:ClearAllPoints();   colHeaderFS.name:SetPoint("LEFT", UI.colHdrFrame, "LEFT", colGeom.xName, 0); colHeaderFS.name:SetWidth(colGeom.wName) end
        if colHeaderFS.gs     then colHeaderFS.gs:ClearAllPoints();     colHeaderFS.gs:SetPoint("LEFT", UI.colHdrFrame, "LEFT", colGeom.xGS, 0);     colHeaderFS.gs:SetWidth(colGeom.wGS) end
        if colHeaderFS.zone   then colHeaderFS.zone:ClearAllPoints();   colHeaderFS.zone:SetPoint("LEFT", UI.colHdrFrame, "LEFT", colGeom.xZone, 0);   colHeaderFS.zone:SetWidth(colGeom.wZone) end
        if colHeaderFS.score  then colHeaderFS.score:ClearAllPoints();  colHeaderFS.score:SetPoint("LEFT", UI.colHdrFrame, "LEFT", colGeom.xScore, 0); colHeaderFS.score:SetWidth(colGeom.wScore) end
        if colHeaderFS.act    then colHeaderFS.act:ClearAllPoints();    colHeaderFS.act:SetPoint("LEFT", UI.colHdrFrame, "LEFT", colGeom.xAct, 0) end

        for i = 1, MAX_ROW_POOL do
            local r = rows[i]
            if r then
                r:SetWidth(innerW)
                r.chkBtn:ClearAllPoints();    r.chkBtn:SetPoint("LEFT", r, "LEFT", colGeom.xChk, 0)
                r.statusDot:ClearAllPoints(); r.statusDot:SetPoint("LEFT", r, "LEFT", colGeom.xStat, 0)
                r.statusTxt:ClearAllPoints(); r.statusTxt:SetPoint("LEFT", r.statusDot, "RIGHT", 5, 0); r.statusTxt:SetWidth(colGeom.wStat - 13)
                r.nameBtn:ClearAllPoints()
                r.nameBtn:SetPoint("TOPLEFT", r, "TOPLEFT", colGeom.xName, 0)
                r.nameBtn:SetSize(colGeom.wName, ROW_HEIGHT)
                r.gsTxt:ClearAllPoints();    r.gsTxt:SetPoint("LEFT", r, "LEFT", colGeom.xGS, 0);       r.gsTxt:SetWidth(colGeom.wGS)
                r.zoneTxt:ClearAllPoints();  r.zoneTxt:SetPoint("LEFT", r, "LEFT", colGeom.xZone, 0);   r.zoneTxt:SetWidth(colGeom.wZone)
                r.scoreTxt:ClearAllPoints(); r.scoreTxt:SetPoint("LEFT", r, "LEFT", colGeom.xScore, 0); r.scoreTxt:SetWidth(colGeom.wScore)
                if r.ApplyCompactActions then
                    r.ApplyCompactActions(compact)
                end
            end
        end
    end

    local subPartsScratch = {}

    local function RenderVisibleRows()
        if not mainFrame or not mainFrame:IsShown() then return end
        InitDB()
        ApplyColumnGeometry()

        local total = #filteredKeys
        local maxOff = math.max(0, total - visibleRowCount)
        if scrollOffset > maxOff then scrollOffset = maxOff end
        if scrollOffset < 0 then scrollOffset = 0 end

        if UI.scrollSlider and UI.scrollSlider.UpdateBounds then
            suppressScrollSync = true
            UI.scrollSlider:UpdateBounds(maxOff, scrollOffset, visibleRowCount, total)
            suppressScrollSync = false
        end

        local inCombat = InCombatLockdown and InCombatLockdown()
        local s = MyDeathNoteForeverDB.settings

        for i = 1, MAX_ROW_POOL do
            local row = rows[i]
            local k = (i <= visibleRowCount) and filteredKeys[scrollOffset + i] or nil
            local entry = k and MyDeathNoteForeverDB.targets[k]
            if row and entry then
                row.entryKey = entry.key
                row:Show()
                local isSel = (State.highlightedTargetKey == entry.key)
                row._selected = isSel
                row.UpdateVisualState()

                row.SetCheckedVisual(entry.tracked == true)

                if entry.online == true then
                    if row.statusDot.SetVertexColor then row.statusDot:SetVertexColor(0.20, 0.90, 0.45, 1) end
                    row.statusTxt:SetText(L("|cff4ade80В сети|r", "|cff4ade80Online|r"))
                elseif entry.online == false then
                    if row.statusDot.SetVertexColor then row.statusDot:SetVertexColor(0.55, 0.55, 0.55, 0.7) end
                    row.statusTxt:SetText(L("|cff8c8c8cОффлайн|r", "|cff8c8c8cOffline|r"))
                else
                    if row.statusDot.SetVertexColor then row.statusDot:SetVertexColor(0.863, 0.655, 0.498, 1) end
                    row.statusTxt:SetText(L("|cffdca77f? скан|r", "|cffdca77f? scan|r"))
                end

                local hex = CLASS_HEX[entry.classFile or ""] or "ffffffff"
                local lvlPart = entry.level and ("|cffdca77f[" .. entry.level .. "]|r ") or ""
                row.nameTxt:SetText(lvlPart .. "|c" .. hex .. entry.name .. "|r")

                local thrLbl = ComputeThreatRating(entry)
                if thrLbl == "Опасен" then
                    SetSolidColor(row.threatPill, 0.34, 0.10, 0.12, 0.94)
                    row.threatTxt:SetText("|cffff6b78!|r")
                    row.threatPill:Show()
                    row.nameTxt:ClearAllPoints()
                    row.nameTxt:SetPoint("TOPLEFT", row.nameBtn, "TOPLEFT", 0, -6)
                    local nw = math.min(colGeom.wName - 22, Theme.MeasureTextWidth(row.nameTxt) + 2)
                    row.nameTxt:SetWidth(math.max(40, nw))
                    row.threatPill:ClearAllPoints()
                    row.threatPill:SetPoint("LEFT", row.nameTxt, "RIGHT", 5, 0)
                elseif thrLbl == "Равный" then
                    SetSolidColor(row.threatPill, 0.28, 0.20, 0.12, 0.94)
                    row.threatTxt:SetText("|cffdca77f=|r")
                    row.threatPill:Show()
                    row.nameTxt:ClearAllPoints()
                    row.nameTxt:SetPoint("TOPLEFT", row.nameBtn, "TOPLEFT", 0, -6)
                    local nw = math.min(colGeom.wName - 22, Theme.MeasureTextWidth(row.nameTxt) + 2)
                    row.nameTxt:SetWidth(math.max(40, nw))
                    row.threatPill:ClearAllPoints()
                    row.threatPill:SetPoint("LEFT", row.nameTxt, "RIGHT", 5, 0)
                elseif thrLbl == "Легко" then
                    SetSolidColor(row.threatPill, 0.10, 0.26, 0.16, 0.94)
                    row.threatTxt:SetText("|cff4ade80v|r")
                    row.threatPill:Show()
                    row.nameTxt:ClearAllPoints()
                    row.nameTxt:SetPoint("TOPLEFT", row.nameBtn, "TOPLEFT", 0, -6)
                    local nw = math.min(colGeom.wName - 22, Theme.MeasureTextWidth(row.nameTxt) + 2)
                    row.nameTxt:SetWidth(math.max(40, nw))
                    row.threatPill:ClearAllPoints()
                    row.threatPill:SetPoint("LEFT", row.nameTxt, "RIGHT", 5, 0)
                else
                    row.threatPill:Hide()
                    row.nameTxt:ClearAllPoints()
                    row.nameTxt:SetPoint("TOPLEFT", row.nameBtn, "TOPLEFT", 0, -6)
                    row.nameTxt:SetWidth(colGeom.wName)
                end

                WipeTable(subPartsScratch)
                local subParts = subPartsScratch
                if entry.guild and entry.guild ~= "" then
                    local gCol = IsGuildTracked(entry.guild) and "ffdca77f" or "ff9e968e"
                    subParts[#subParts + 1] = "|c" .. gCol .. "<" .. entry.guild .. ">|r"
                end
                if entry.specName and entry.specName ~= "" then
                    subParts[#subParts + 1] = "|cff7cb6ff" .. entry.specName .. "|r"
                end
                if entry.note and entry.note ~= "" then
                    subParts[#subParts + 1] = "|cffdca77f* " .. entry.note .. "|r"
                elseif #subParts == 0 then
                    if entry.source == "kill" then
                        subParts[1] = L("|cffe06677Убил нас|r", "|cffe06677Killed us|r")
                    elseif entry.source == "guild" then
                        subParts[1] = L("|cffb6a4e8Гильдия|r", "|cffb6a4e8Guild|r")
                    else
                        subParts[1] = L("|cff8c8680Добавлен вручную|r", "|cff8c8680Added manually|r")
                    end
                end
                row.subTxt:SetText(table.concat(subParts, " | "))

                if entry.gearScore then
                    local ilvlPart = entry.avgILvl and ("\n|cff7cb6ff" .. entry.avgILvl .. " iLvl|r") or ""
                    row.gsTxt:SetText("|cffdca77fGS " .. entry.gearScore .. "|r" .. ilvlPart)
                elseif entry.avgILvl then
                    row.gsTxt:SetText("|cff7cb6ff" .. entry.avgILvl .. " iLvl|r")
                elseif entry.inspectStatus and entry.inspectStatus ~= "" then
                    local trSt = NS.TranslateStatusText and NS.TranslateStatusText(entry.inspectStatus) or entry.inspectStatus
                    row.gsTxt:SetText("|cff8c8680" .. trSt .. "|r")
                else
                    row.gsTxt:SetText("|cff66605a—|r")
                end

                local rawZone = entry.zone or (NS.TranslateStatusText and NS.TranslateStatusText(entry.whoStatus) or entry.whoStatus) or L("Неизвестно", "Unknown")
                local coordPart = (entry.mapX and entry.mapY) and string.format("|cffdca77f(%.1f, %.1f)|r ", entry.mapX * 100, entry.mapY * 100) or ""
                local agoLine = entry.lastSeen and FormatAgo(entry.lastSeen) or (NS.TranslateStatusText and NS.TranslateStatusText(entry.whoStatus) or entry.whoStatus) or "—"
                row.zoneTxt:SetText("|cffffffff" .. rawZone .. "|r\n" .. coordPart .. "|cff8c8680" .. agoLine .. "|r")

                local kOnMe = entry.killsOnMe or 0
                local kByMe = entry.myKills or 0
                row.scoreTxt:SetText(string.format("|cffff6b6b-%d|r / |cff4ade80+%d|r", kOnMe, kByMe))

                if row.mapBtn then
                    row.mapBtn:SetAlpha((entry.mapID and entry.mapX and entry.mapY) and 1.0 or 0.45)
                end

                if row.targetBtn then
                    if not inCombat then
                        if not row._secInit then
                            row.targetBtn:SetAttribute("useOnKeyDown", false)
                            row.targetBtn:SetAttribute("type", "macro")
                            row._secInit = true
                        end
                        local safeName = (entry.name or ""):gsub("[\r\n]", " ")
                        local macro = "/targetexact " .. safeName
                        if s.raidSkull then
                            macro = macro .. "\n/stopmacro [noharm][dead]\n/tm 8"
                        end
                        if row._lastMacro ~= macro then
                            row.targetBtn:SetAttribute("macrotext", macro)
                            row._lastMacro = macro
                        end
                        row.targetBtn:SetAlpha(1.0)
                        if row.combatOverlay then row.combatOverlay:Hide() end
                    else
                        row.targetBtn:SetAlpha(0.45)
                        if row.combatOverlay then row.combatOverlay:Show() end
                        if not row._secInit then State.pendingSecureButtons = true end
                    end
                end
            elseif row then
                row.entryKey = nil
                if row.combatOverlay then row.combatOverlay:Hide() end
                row:Hide()
            end
        end
    end
    NS.RenderVisibleRows = RenderVisibleRows

    local function RefreshUI()
        if not mainFrame or not mainFrame:IsShown() then return end
        InitDB()
        UpdateHeaderMetrics()
        UpdateGuildsBadge()

        WipeTable(filteredKeys)
        local q = LowerUTF8(Trim(searchQuery))
        for k, e in pairs(MyDeathNoteForeverDB.targets) do
            if type(e) == "table" and EntryMatchesFilter(e) and EntryMatchesQuery(e, q) then
                filteredKeys[#filteredKeys + 1] = k
            end
        end
        table.sort(filteredKeys, CompareEntries)
        RenderVisibleRows()
    end
    NS.RefreshUI = RefreshUI

    local function ScrollToHighlightedTarget()
        if not State.highlightedTargetKey then return end
        for i = 1, #filteredKeys do
            if filteredKeys[i] == State.highlightedTargetKey then
                if i <= scrollOffset or i > (scrollOffset + visibleRowCount) then
                    scrollOffset = math.max(0, i - math.floor(visibleRowCount / 2))
                end
                RenderVisibleRows()
                return
            end
        end
    end
    NS.ScrollToHighlightedTarget = ScrollToHighlightedTarget
    NS.LayoutMainFrame = LayoutMainFrame

    local function BuildListRow(parentViewport, i)
        local row = CreateFrame("Frame", nil, parentViewport)
        row:SetSize(680, ROW_HEIGHT)
        row:SetPoint("TOPLEFT", parentViewport, "TOPLEFT", 0, -(i - 1) * ROW_HEIGHT)

        local bg = row:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints()
        SetSolidColor(bg, 0, 0, 0, (i % 2 == 0) and 0.20 or 0.08)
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
        row.UpdateVisualState = function()
            if row._selected then
                SetSolidColor(bg, P.bgRowSel[1], P.bgRowSel[2], P.bgRowSel[3], P.bgRowSel[4])
                selBar:Show()
            elseif row._hovered then
                SetSolidColor(bg, P.bgRowHover[1], P.bgRowHover[2], P.bgRowHover[3], P.bgRowHover[4])
                selBar:Hide()
            elseif (i % 2) == 0 then
                SetSolidColor(bg, 0, 0, 0, 0.22)
                selBar:Hide()
            else
                SetSolidColor(bg, 0, 0, 0, 0.10)
                selBar:Hide()
            end
        end

        -- Google/Apple/EUI 26x26 6px-rounded Squircle Track Checkbox (2x size)
        local chkBtn = Theme.CreateRoundedCheckBox(row, 26)
        chkBtn:SetPoint("LEFT", colGeom.xChk, 0)

        row.SetCheckedVisual = function(checked)
            chkBtn:SetCheckedVisual(checked, chkBtn.IsMouseOver and chkBtn:IsMouseOver() or false)
        end
        chkBtn:SetScript("OnClick", function()
            local e = row.entryKey and MyDeathNoteForeverDB.targets[row.entryKey]
            if e then
                e.tracked = not e.tracked
                PlaySoundSafe(e.tracked and (SOUNDKIT and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON or 856)
                                         or (SOUNDKIT and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_OFF or 857))
                if NS.RefreshAllPlateMarkers then NS.RefreshAllPlateMarkers() end
                NotifyDataChanged("pins")
                RefreshUI()
            end
        end)
        chkBtn:SetScript("OnEnter", function(self)
            row._hovered = true; row.UpdateVisualState()
            local e = row.entryKey and MyDeathNoteForeverDB.targets[row.entryKey]
            chkBtn:SetCheckedVisual(e and e.tracked == true or false, true)
            if GameTooltip then
                GameTooltip:SetOwner(self, "ANCHOR_TOP")
                GameTooltip:AddLine(L("Отслеживать врага (баннер, карта, неймплейт)", "Track enemy (banner, map pin, nameplate)"), 1, 1, 1)
                GameTooltip:Show()
            end
        end)
        chkBtn:SetScript("OnLeave", function()
            row._hovered = false; row.UpdateVisualState()
            local e = row.entryKey and MyDeathNoteForeverDB.targets[row.entryKey]
            chkBtn:SetCheckedVisual(e and e.tracked == true or false, false)
            if GameTooltip then GameTooltip:Hide() end
        end)
        row.chkBtn = chkBtn

        local statusDot = row:CreateTexture(nil, "ARTWORK")
        statusDot:SetSize(10, 10)
        statusDot:SetPoint("LEFT", colGeom.xStat, 0)
        statusDot:SetTexture(TEX.UI.circle14 or TEX.UI.dotGlow)
        row.statusDot = statusDot

        local statusTxt = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        statusTxt:SetPoint("LEFT", statusDot, "RIGHT", 5, 0)
        statusTxt:SetWidth(colGeom.wStat - 13)
        statusTxt:SetJustifyH("LEFT")
        if statusTxt.SetWordWrap then statusTxt:SetWordWrap(false) end
        Theme.ApplyFont(statusTxt, "semibold", 11)
        row.statusTxt = statusTxt

        local nameBtn = CreateFrame("Button", nil, row)
        nameBtn:SetPoint("TOPLEFT", row, "TOPLEFT", colGeom.xName, 0)
        nameBtn:SetSize(colGeom.wName, ROW_HEIGHT)
        if nameBtn.RegisterForClicks then nameBtn:RegisterForClicks("LeftButtonUp", "RightButtonUp") end
        if nameBtn.SetClipsChildren then nameBtn:SetClipsChildren(true) end
        row.nameBtn = nameBtn

        local nameTxt = nameBtn:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        nameTxt:SetPoint("TOPLEFT", nameBtn, "TOPLEFT", 0, -4)
        nameTxt:SetJustifyH("LEFT")
        if nameTxt.SetWordWrap then nameTxt:SetWordWrap(false) end
        Theme.ApplyFont(nameTxt, "semibold", 11.5)
        row.nameTxt = nameTxt

        local threatPill = CreateFrame("Frame", nil, nameBtn)
        threatPill:SetSize(16, 16)
        Theme.ApplyBackdrop(threatPill, 0.94, 0.863, 0.655, 0.498, 0.70, 0.25, 0.14, 0.12, 4)
        local tpTxt = threatPill:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        tpTxt:SetPoint("CENTER", 0, 0)
        Theme.ApplyFont(tpTxt, "bold", 9.5)
        threatPill:Hide()
        row.threatPill = {
            Show = function() threatPill:Show() end,
            Hide = function() threatPill:Hide() end,
            ClearAllPoints = function() threatPill:ClearAllPoints() end,
            SetPoint = function(_, ...) threatPill:SetPoint(...) end,
            SetColorTexture = function(_, r, g, b, a)
                Theme.SetRoundedBoxColors(threatPill, r, g, b, a, 1.0, 1.0, 1.0, 0.30)
            end,
            SetTexture = function() end,
            SetVertexColor = function(_, r, g, b, a) Theme.SetRoundedBoxColors(threatPill, r, g, b, a, nil, nil, nil, nil) end,
        }
        row.threatTxt = tpTxt

        local subTxt = nameBtn:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        subTxt:SetPoint("BOTTOMLEFT", nameBtn, "BOTTOMLEFT", 0, 4)
        subTxt:SetPoint("BOTTOMRIGHT", nameBtn, "BOTTOMRIGHT", 0, 4)
        subTxt:SetJustifyH("LEFT")
        if subTxt.SetWordWrap then subTxt:SetWordWrap(false) end
        Theme.ApplyFont(subTxt, "regular", 10)
        row.subTxt = subTxt

        nameBtn:SetScript("OnClick", function(_, button)
            if not row.entryKey then return end
            if button == "RightButton" then
                NS.OpenNoteModal(row.entryKey)
            elseif IsShiftKeyDown and IsShiftKeyDown() then
                local e = MyDeathNoteForeverDB.targets[row.entryKey]
                if e then AnnounceEnemyToChat(e) end
            else
                State.highlightedTargetKey = row.entryKey
                NotifyDataChanged("pins")
                RefreshUI()
            end
        end)
        nameBtn:SetScript("OnEnter", function(self)
            row._hovered = true; row.UpdateVisualState()
            local e = row.entryKey and MyDeathNoteForeverDB.targets[row.entryKey]
            if e and GameTooltip then
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                local hex = CLASS_HEX[e.classFile or ""] or "ffff4444"
                GameTooltip:AddLine("|c" .. hex .. (e.fullName or e.name) .. "|r")
                local thrLbl, thrHex = ComputeThreatRating(e)
                local thrDisp = thrLbl and ((thrLbl == "Опасен" and L("Опасен", "Dangerous")) or (thrLbl == "Равный" and L("Равный", "Even")) or (thrLbl == "Легко" and L("Легко", "Easy")) or thrLbl) or nil
                if thrDisp then GameTooltip:AddLine(L("Угроза: ", "Threat: ") .. "|c" .. thrHex .. thrDisp .. "|r", 1, 1, 1) end
                if e.guild and e.guild ~= "" then GameTooltip:AddLine(L("Гильдия: <", "Guild: <") .. e.guild .. ">", 0.72, 0.66, 0.90) end
                if e.specName and e.specName ~= "" then GameTooltip:AddLine(L("Специализация: ", "Spec: ") .. e.specName, 0.53, 0.87, 1.0) end
                GameTooltip:AddLine(L("Убил вас: ", "Killed you: ") .. tostring(e.killsOnMe or 0) .. " | " .. L("Повержен вами: ", "Killed by you: ") .. tostring(e.myKills or 0), 1, 1, 1)
                if e.gearScore then GameTooltip:AddLine("GearScore: " .. e.gearScore, 0.86, 0.65, 0.50) end
                if e.avgILvl then GameTooltip:AddLine(L("Средний iLvl: ", "Avg iLvl: ") .. e.avgILvl, 0.65, 0.85, 1) end
                if e.inspectStatus and not e.gearScore and not e.avgILvl then
                    local trSt = NS.TranslateStatusText and NS.TranslateStatusText(e.inspectStatus) or e.inspectStatus
                    GameTooltip:AddLine(L("Осмотр: ", "Inspect: ") .. trSt, 0.72, 0.72, 0.82)
                end
                if e.zone then GameTooltip:AddLine(L("Локация: ", "Zone: ") .. e.zone, 0.9, 0.9, 0.9) end
                if e.mapID and e.mapX and e.mapY then
                    local cZone = e.coordZone or e.zone or (L("Карта #", "Map #") .. tostring(e.mapID))
                    GameTooltip:AddLine(string.format(L("Координаты: %s (%.1f, %.1f) — %s", "Coords: %s (%.1f, %.1f) — %s"), cZone, e.mapX * 100, e.mapY * 100, FormatAgo(e.coordUpdatedAt or e.lastSeen)), 0.86, 0.65, 0.50)
                end
                if e.note and e.note ~= "" then GameTooltip:AddLine(L("Заметка: ", "Note: ") .. e.note, 0.95, 0.82, 0.4) end
                GameTooltip:AddLine(L("Источник: ", "Source: ") .. (e.source == "kill" and L("Убийца", "Killer") or (e.source == "guild" and L("Враж. гильдия", "Enemy Guild") or L("Добавлен вручную", "Added manually"))), 0.75, 0.75, 0.75)
                GameTooltip:AddLine(L("Последний контакт: ", "Last seen: ") .. FormatAgo(e.lastSeen), 0.7, 0.7, 0.7)
                GameTooltip:AddLine(L("ЛКМ: выделить | ПКМ: заметка", "Click: select | Right-Click: note"), 0.5, 0.9, 0.6)
                GameTooltip:Show()
            end
        end)
        nameBtn:SetScript("OnLeave", function()
            row._hovered = false; row.UpdateVisualState()
            if GameTooltip then GameTooltip:Hide() end
        end)

        local gsTxt = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        gsTxt:SetPoint("LEFT", colGeom.xGS, 0); gsTxt:SetWidth(colGeom.wGS); gsTxt:SetJustifyH("LEFT")
        if gsTxt.SetWordWrap then gsTxt:SetWordWrap(false) end
        if gsTxt.SetMaxLines then pcall(gsTxt.SetMaxLines, gsTxt, 2) end
        Theme.ApplyFont(gsTxt, "regular", 10.5)
        row.gsTxt = gsTxt

        local zoneTxt = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        zoneTxt:SetPoint("LEFT", colGeom.xZone, 0); zoneTxt:SetWidth(colGeom.wZone); zoneTxt:SetJustifyH("LEFT")
        if zoneTxt.SetWordWrap then zoneTxt:SetWordWrap(false) end
        if zoneTxt.SetMaxLines then pcall(zoneTxt.SetMaxLines, zoneTxt, 2) end
        Theme.ApplyFont(zoneTxt, "regular", 10.5)
        row.zoneTxt = zoneTxt

        local scoreTxt = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        scoreTxt:SetPoint("LEFT", colGeom.xScore, 0); scoreTxt:SetWidth(colGeom.wScore); scoreTxt:SetJustifyH("CENTER")
        if scoreTxt.SetWordWrap then scoreTxt:SetWordWrap(false) end
        Theme.ApplyFont(scoreTxt, "semibold", 11)
        row.scoreTxt = scoreTxt

        -- Strict EllesmereUI charcoal action pills (Chat button removed, Score column clear!)
        local delBtn = Theme.CreatePillBtn(row, {
            width = 22, height = 21, variant = "crimson", icon = TEX.UI.delete, iconSize = 10, padX = 0, text = ""
        }, function()
            if row.entryKey and MyDeathNoteForeverDB.targets[row.entryKey] then
                local rk = row.entryKey
                MyDeathNoteForeverDB.targets[rk] = nil
                if State.highlightedTargetKey == rk then State.highlightedTargetKey = nil end
                if State.whoPendingKey == rk then State.whoPendingKey = nil end
                if NS.RefreshAllPlateMarkers then NS.RefreshAllPlateMarkers() end
                NotifyDataChanged("pins"); NotifyDataChanged("killers"); RefreshUI()
            end
        end, function() return L("Удалить из списка", "Remove from list") end)
        delBtn:SetPoint("RIGHT", row, "RIGHT", -2, 0)

        local rightEdgeAnchor = delBtn
        local okSec, tBtn = pcall(CreateFrame, "Button", nil, row,
            BackdropTemplateMixin and "SecureActionButtonTemplate, BackdropTemplate" or "SecureActionButtonTemplate")
        if okSec and tBtn then
            tBtn:SetSize(44, 21)
            tBtn:SetPoint("RIGHT", delBtn, "LEFT", -3, 0)
            Theme.ApplyBackdrop(tBtn, 0.94, 1.0, 1.0, 1.0, 0.24, 0.089, 0.080, 0.072, 4)
            if tBtn.RegisterForClicks then tBtn:RegisterForClicks("AnyUp") end
            if tBtn.EnableMouseWheel then tBtn:EnableMouseWheel(false) end
            if not InCombatLockdown or not InCombatLockdown() then
                tBtn:SetAttribute("useOnKeyDown", false); tBtn:SetAttribute("type", "macro"); tBtn:SetAttribute("macrotext", "")
            end
            local tIcon = tBtn:CreateTexture(nil, "ARTWORK")
            tIcon:SetSize(11, 11); tIcon:SetPoint("LEFT", 4, 0); tIcon:SetTexture(TEX.UI.target)
            if tIcon.SetVertexColor then tIcon:SetVertexColor(0.863, 0.655, 0.498, 1) end
            local tLbl = tBtn:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
            tLbl:SetPoint("LEFT", tIcon, "RIGHT", 2, 0)
            Theme.ApplyFont(tLbl, "semibold", 10)
            tLbl:SetText("|cffdca77f" .. L("Цель", "Tgt") .. "|r")
            tBtn:SetScript("OnEnter", function(self)
                if GameTooltip then
                    GameTooltip:SetOwner(self, "ANCHOR_TOP")
                    if InCombatLockdown and InCombatLockdown() then
                        GameTooltip:AddLine(L("Недоступно в бою (защита Blizzard)", "Unavailable in combat (Blizzard lockdown)"), 1, 0.35, 0.35)
                    else
                        GameTooltip:AddLine(L("Выбрать цель (/targetexact + Череп)", "Target enemy (/targetexact + Skull)"), 0.86, 0.65, 0.50)
                    end
                    GameTooltip:Show()
                end
            end)
            tBtn:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
            local overlay = CreateFrame("Button", nil, tBtn)
            overlay:SetAllPoints(tBtn)
            overlay:SetFrameLevel((tBtn.GetFrameLevel and tBtn:GetFrameLevel() or 5) + 5)
            overlay:Hide()
            overlay:SetScript("OnClick", function() PrintMsg(L("В бою смена макроса цели заблокирована Blizzard.", "Target macro change blocked in combat by Blizzard.")) end)
            overlay:SetScript("OnEnter", function(self)
                if GameTooltip then
                    GameTooltip:SetOwner(self, "ANCHOR_TOP")
                    GameTooltip:AddLine(L("Недоступно в бою (защита Blizzard)", "Unavailable in combat (Blizzard lockdown)"), 1, 0.35, 0.35)
                    GameTooltip:Show()
                end
            end)
            overlay:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
            row.combatOverlay = overlay
            row.targetBtn = tBtn
            row.targetBtn._lblFS = tLbl
            rightEdgeAnchor = tBtn
        end

        local mapBtn = Theme.CreatePillBtn(row, {
            width = 48, height = 21, variant = "slate", text = L("Карта", "Map"), fontSize = 10
        }, function()
            if row.entryKey and NS.OpenEnemyOnMap then
                NS.OpenEnemyOnMap(row.entryKey, IsShiftKeyDown and IsShiftKeyDown())
            end
        end, function() return L("ЛКМ: показать на карте мира | Shift+ЛКМ: карта + метка", "Click: show on World Map | Shift+Click: map + pin") end)
        mapBtn:SetPoint("RIGHT", rightEdgeAnchor, "LEFT", -3, 0)
        row.mapBtn = mapBtn

        local noteBtn = Theme.CreatePillBtn(row, {
            width = 36, height = 21, variant = "slate", text = L("Зам", "Note"), fontSize = 10
        }, function()
            if row.entryKey then NS.OpenNoteModal(row.entryKey) end
        end, function() return L("Добавить или изменить заметку", "Add or edit note") end)
        noteBtn:SetPoint("RIGHT", mapBtn, "LEFT", -3, 0)

        local whoBtn = Theme.CreatePillBtn(row, {
            width = 34, height = 21, variant = "slate", text = "who", fontSize = 10
        }, function()
            if row.entryKey then QueryWhoForKey(row.entryKey, true) end
        end, function() return L("Мгновенная проверка /who для этой цели", "Instant /who scan for this target") end)
        whoBtn:SetPoint("RIGHT", noteBtn, "LEFT", -3, 0)

        local inspBtn = Theme.CreatePillBtn(row, {
            width = 38, height = 21, variant = "bronze", text = L("Осм", "Insp"), fontSize = 10
        }, function()
            if row.entryKey then ManualInspectKey(row.entryKey) end
        end, function() return L("Осмотреть врага (GS / iLvl), если он рядом", "Inspect enemy (GS / iLvl) when nearby") end)
        inspBtn:SetPoint("RIGHT", whoBtn, "LEFT", -3, 0)

        row.ApplyCompactActions = function(compact)
            local lang = NS.GetLang and NS.GetLang() or "ru"
            local inCombat = InCombatLockdown and InCombatLockdown()
            if row.targetBtn and not inCombat then
                row.targetBtn:SetSize(compact and 40 or 44, 21)
                row._secSizeDirty = nil
            elseif row.targetBtn then
                row._secSizeDirty = true
            end
            if row._lastCompact == compact and row._lastCompactLang == lang then
                return
            end
            row._lastCompact = compact
            row._lastCompactLang = lang
            delBtn:SetSize(22, 21)
            if row.targetBtn and row.targetBtn._lblFS then
                row.targetBtn._lblFS:SetText("|cffdca77f" .. L("Цель", "Tgt") .. "|r")
            end
            mapBtn:SetWidth(compact and 42 or 48);  mapBtn:SetPillText(L("Карта", "Map"), false)
            noteBtn:SetWidth(compact and 32 or 36); noteBtn:SetPillText(L("Зам", "Note"), false)
            whoBtn:SetWidth(compact and 32 or 34);  whoBtn:SetPillText("who", false)
            inspBtn:SetWidth(compact and 34 or 38); inspBtn:SetPillText(L("Осм", "Insp"), false)
        end

        rows[i] = row
    end

    local function BuildFlatSubTab(parent, ruText, enText, onClick)
        local b = CreateFrame("Button", nil, parent)
        b:SetSize(74, 24)
        local fs = b:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        fs:SetPoint("CENTER", 0, 1)
        Theme.ApplyFont(fs, "semibold", 12)
        b.fs = fs
        b.ruText = ruText
        b.enText = enText

        local bar = b:CreateTexture(nil, "ARTWORK")
        bar:SetPoint("BOTTOMLEFT", 4, 0)
        bar:SetPoint("BOTTOMRIGHT", -4, 0)
        bar:SetHeight(2)
        SetSolidColor(bar, P.amberAccent[1], P.amberAccent[2], P.amberAccent[3], 1.0)
        bar:Hide()
        b.bar = bar

        b.SetActive = function(self, on, hovered)
            local lbl = L(self.ruText, self.enText)
            self.fs:SetText(lbl)
            local tw = Theme.MeasureTextWidth(self.fs)
            if tw <= 0 then tw = 40 end
            self:SetWidth(math.ceil(tw + 20))
            if on then
                self.fs:SetTextColor(1, 1, 1, 1)
                self.bar:Show()
            elseif hovered then
                self.fs:SetTextColor(1, 1, 1, 0.85)
                self.bar:Hide()
            else
                self.fs:SetTextColor(1, 1, 1, 0.50)
                self.bar:Hide()
            end
            self._isOn = on
        end
        b:SetScript("OnEnter", function(self) self:SetActive(self._isOn, true) end)
        b:SetScript("OnLeave", function(self) self:SetActive(self._isOn, false) end)
        if onClick then b:SetScript("OnClick", onClick) end
        b:SetActive(false, false)
        return b
    end

    local function BuildSidebarNavItem(parent, iconPath, ruText, enText, onClick)
        local b = CreateFrame("Button", nil, parent)
        b:SetSize(180, 32)
        local hl = b:CreateTexture(nil, "BACKGROUND")
        hl:SetAllPoints()
        hl:SetTexture(TEX.UI.fadeRight or TEX.WHITE)
        if hl.SetVertexColor then hl:SetVertexColor(P.amberAccent[1], P.amberAccent[2], P.amberAccent[3], 0.24) end
        hl:Hide()
        b.hl = hl

        local bar = b:CreateTexture(nil, "ARTWORK")
        bar:SetPoint("TOPLEFT", 0, -4)
        bar:SetPoint("BOTTOMLEFT", 0, 4)
        bar:SetWidth(2.5)
        SetSolidColor(bar, P.amberAccent[1], P.amberAccent[2], P.amberAccent[3], 1)
        bar:Hide()
        b.bar = bar

        local ic = b:CreateTexture(nil, "ARTWORK")
        ic:SetSize(15, 15)
        ic:SetPoint("LEFT", 12, 0)
        ic:SetTexture(iconPath)
        b.ic = ic

        local lbl = b:CreateFontString(nil, "OVERLAY")
        lbl:SetPoint("TOPLEFT", b, "TOPLEFT", 36, 0)
        lbl:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -6, 0)
        lbl:SetJustifyH("LEFT")
        if lbl.SetJustifyV then lbl:SetJustifyV("MIDDLE") end
        if lbl.SetWordWrap then lbl:SetWordWrap(false) end
        Theme.ApplyFont(lbl, "semibold", 12)
        b.label = lbl
        b.ruText = ruText
        b.enText = enText

        b.SetActive = function(self, active, hovered)
            self._active = active
            if self.ruText then self.label:SetText(L(self.ruText, self.enText)) end
            self.label:Show()
            if self.label.SetAlpha then self.label:SetAlpha(1) end
            if active then
                self.hl:Show()
                if self.hl.SetVertexColor then self.hl:SetVertexColor(P.amberAccent[1], P.amberAccent[2], P.amberAccent[3], 0.26) end
                self.bar:Show()
                self.label:SetTextColor(1, 1, 1, 1)
                if self.ic.SetVertexColor then self.ic:SetVertexColor(P.amberAccent[1], P.amberAccent[2], P.amberAccent[3], 1) end
            elseif hovered then
                self.hl:Show()
                if self.hl.SetVertexColor then self.hl:SetVertexColor(1, 1, 1, 0.08) end
                self.bar:Hide()
                self.label:SetTextColor(1, 1, 1, 0.92)
                if self.ic.SetVertexColor then self.ic:SetVertexColor(1, 1, 1, 0.85) end
            else
                self.hl:Hide()
                self.bar:Hide()
                self.label:SetTextColor(1, 1, 1, 0.66)
                if self.ic.SetVertexColor then self.ic:SetVertexColor(1, 1, 1, 0.60) end
            end
        end
        b:SetScript("OnEnter", function(self) self:SetActive(self._active, true) end)
        b:SetScript("OnLeave", function(self) self:SetActive(self._active, false) end)
        if onClick then b:SetScript("OnClick", onClick) end
        b:SetActive(false, false)
        return b
    end

    local function BuildListTab(parent)
        listPane = CreateFrame("Frame", nil, parent)

        -- Sub-tab strip (All | Online | Tracked | Killers) + Right Sort dropdown
        local subBar = CreateFrame("Frame", nil, listPane)
        UI.listSubBar = subBar

        local fBtns = {}
        local filterNames = {
            all     = { "Все", "All" },
            online  = { "В сети", "Online" },
            tracked = { "Отслеживаемые", "Tracked" },
            killers = { "Убийцы", "Killers" },
        }
        for _, fk in ipairs(FILTER_ORDER) do
            local fn = filterNames[fk]
            local fb = BuildFlatSubTab(subBar, fn[1], fn[2], function()
                filterMode = fk
                scrollOffset = 0
                for _, k2 in ipairs(FILTER_ORDER) do fBtns[k2]:SetActive(k2 == filterMode, false) end
                RefreshUI()
            end)
            fBtns[fk] = fb
        end
        UI.filterTabs = fBtns

        UI.sortBtn = Theme.CreatePillBtn(subBar, {
            width = 166, height = 24, variant = "slate", text = GetSortLabel(sortMode), rightIcon = TEX.UI.chevron, fontSize = 11
        }, function(self)
            local nextSort = SORT_ORDER[1]
            for idx = 1, #SORT_ORDER do
                if SORT_ORDER[idx] == sortMode then
                    nextSort = SORT_ORDER[(idx % #SORT_ORDER) + 1]
                    break
                end
            end
            sortMode = nextSort
            self:SetPillText(GetSortLabel(sortMode), false)
            scrollOffset = 0
            RefreshUI()
        end)

        -- Compact Add & Action bar inside work area
        local addBar = CreateFrame("Frame", nil, listPane)
        UI.listAddBar = addBar

        UI.addBox = Theme.CreateIconInput(addBar, {
            name = "MyDeathNoteForeverAddEditBox",
            icon = TEX.UI.search,
            height = 26,
            placeholder = L("Имя Фамилия...", "Player Name..."),
            maxLetters = 48,
        })
        local function DoAddFromBox()
            local txt = UI.addBox:GetText()
            local e, isNew = UpsertTarget(txt, { source = "manual" })
            if e then
                UI.addBox:SetText("")
                UI.addBox:ClearFocus()
                PrintMsg((isNew and L("Добавлен в список: ", "Added to list: ") or L("Обновлён в списке: ", "Updated in list: ")) .. e.name)
                if NS.RefreshAllPlateMarkers then NS.RefreshAllPlateMarkers() end
                NotifyDataChanged("pins")
                RefreshUI()
            end
        end
        UI.addBox:SetScript("OnEnterPressed", DoAddFromBox)
        UI.addBox:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)

        UI.addBtn = Theme.CreatePillBtn(addBar, {
            height = 26, paddingX = 12, variant = "amber", text = L("+ Добавить", "+ Add"), fontSize = 11
        }, DoAddFromBox)

        UI.addTargetBtn = Theme.CreatePillBtn(addBar, {
            height = 26, paddingX = 10, variant = "slate", text = L("<- Цель", "<- Target"), fontSize = 11
        }, function()
            if not UnitExists or SafeBool(UnitExists("target")) ~= true or not UnitIsPlayer or SafeBool(UnitIsPlayer("target")) ~= true then
                PrintMsg(L("Выберите игрока в цель, чтобы добавить его.", "Select a player target first."))
                return
            end
            local _, display = GetUnitFullName("target")
            if display then
                local e, isNew = UpsertTarget(display, { source = "manual" })
                if e then
                    if NS.ObserveUnit then NS.ObserveUnit("target", false) end
                    PrintMsg((isNew and L("Добавлен с цели: ", "Added from target: ") or L("Обновлён с цели: ", "Updated from target: ")) .. e.name)
                    RefreshUI()
                end
            end
        end, function() return L("Добавить текущего игрока в цели", "Add current player target") end)

        UI.scanBtn = Theme.CreatePillBtn(addBar, {
            height = 26, paddingX = 10, variant = "slate", icon = TEX.UI.radarScan, text = L("Проверить (/who)", "Scan (/who)"), fontSize = 11
        }, function()
            QueryNextWho(true)
        end, function() return L("Проверить следующую отслеживаемую цель через /who", "Check next tracked target via /who") end)

        -- Dark EUI Table Well (#0b0907)
        UI.listWell = CreateFrame("Frame", nil, listPane, BACKDROP_TEMPLATE)
        Theme.ApplyWellSkin(UI.listWell)

        UI.colHdrFrame = CreateFrame("Frame", nil, UI.listWell)
        UI.colHdrFrame:SetPoint("TOPLEFT", 0, 0)
        UI.colHdrFrame:SetPoint("TOPRIGHT", -14, 0)
        UI.colHdrFrame:SetHeight(26)

        local function AddCol(text)
            local fs = UI.colHdrFrame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
            Theme.ApplyFont(fs, "semibold", 10.5)
            fs:SetJustifyH("LEFT")
            if fs.SetWordWrap then fs:SetWordWrap(false) end
            fs:SetTextColor(1, 1, 1, 0.50)
            fs:SetText(text)
            return fs
        end
        colHeaderFS.status = AddCol(L("Статус", "Status"))
        colHeaderFS.name   = AddCol(L("Игрок / Гильдия / Заметка", "Player / Guild / Note"))
        colHeaderFS.gs     = AddCol(L("Осм / Дист", "Insp / Dist"))
        colHeaderFS.zone   = AddCol(L("Локация / Коорд.", "Zone / Coords"))
        colHeaderFS.score  = AddCol(L("Счёт", "Score")); colHeaderFS.score:SetJustifyH("CENTER")
        colHeaderFS.act    = AddCol(L("Действия", "Actions"))

        local hdrRule = Theme.CreateDivider(UI.listWell, 0.80)
        hdrRule:SetPoint("TOPLEFT", 1, -26)
        hdrRule:SetPoint("TOPRIGHT", -1, -26)

        UI.listViewport = CreateFrame("Frame", nil, UI.listWell)
        UI.listViewport:SetPoint("TOPLEFT", 0, -27)
        UI.listViewport:SetPoint("BOTTOMRIGHT", -16, 4)
        if UI.listViewport.SetClipsChildren then UI.listViewport:SetClipsChildren(true) end
        UI.listViewport:EnableMouseWheel(true)
        UI.listViewport:SetScript("OnMouseWheel", function(_, delta)
            scrollOffset = scrollOffset - delta
            RenderVisibleRows()
        end)

        UI.scrollSlider = Theme.CreateCustomScrollbar(UI.listWell, function(val)
            if suppressScrollSync then return end
            scrollOffset = math.floor(val + 0.5)
            RenderVisibleRows()
        end)
        UI.scrollSlider:ClearAllPoints()
        UI.scrollSlider:SetPoint("TOPRIGHT", UI.listWell, "TOPRIGHT", -4, -30)
        UI.scrollSlider:SetPoint("BOTTOMRIGHT", UI.listWell, "BOTTOMRIGHT", -4, 6)

        for i = 1, MAX_ROW_POOL do
            BuildListRow(UI.listViewport, i)
        end
    end

    -- ========================================================================
    -- Settings Tab (EllesmereUI Forever Rows: Striped 0.10/0.20 + Pill Toggles!)
    -- ========================================================================

    local function SyncSettingsScroll()
        if not UI.settingsScroll or not UI.settingsChild or not UI.settingsSlider then return end
        local vpH = SafeNum(UI.settingsScroll:GetHeight()) or 320
        local chH = SafeNum(UI.settingsChild:GetHeight()) or 520
        local maxOff = math.max(0, chH - vpH)
        local cur = (UI.settingsScroll.GetVerticalScroll and SafeNum(UI.settingsScroll:GetVerticalScroll())) or 0
        if cur > maxOff then
            cur = maxOff
            if UI.settingsScroll.SetVerticalScroll then UI.settingsScroll:SetVerticalScroll(cur) end
        end
        suppressScrollSync = true
        UI.settingsSlider:UpdateBounds(maxOff, cur, vpH, chH)
        suppressScrollSync = false
    end

    local function AddEUISectionLabel(parent, x, y, ruText, enText)
        local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        fs:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
        Theme.ApplyFont(fs, "bold", 10.5)
        fs:SetTextColor(1, 1, 1, 0.42)
        fs:SetText(string.upper(L(ruText, enText)))
        settingsRefreshers[#settingsRefreshers + 1] = function()
            fs:SetText(string.upper(L(ruText, enText)))
        end
        return fs
    end

    local function AddEUIToggleRow(parent, rowIdx, x, y, ruLabel, enLabel, getFn, setFn)
        local f = CreateFrame("Button", nil, parent)
        f:SetSize(320, 32)
        f:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)

        local bg = f:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints()
        SetSolidColor(bg, 0, 0, 0, (rowIdx % 2 == 0) and 0.20 or 0.10)

        -- 40x20 EllesmereUI Forever Pill Toggle Switch
        local sw = Theme.CreateToggleSwitch(f, 40, 20)
        sw:SetPoint("RIGHT", f, "RIGHT", -8, 0)
        sw:EnableMouse(false)

        local txt = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        txt:SetPoint("LEFT", f, "LEFT", 10, 0)
        txt:SetPoint("RIGHT", sw, "LEFT", -8, 0)
        txt:SetJustifyH("LEFT")
        if txt.SetWordWrap then txt:SetWordWrap(false) end
        Theme.ApplyFont(txt, "regular", 11.5)

        local function refresh(hovered)
            local on = getFn()
            txt:SetText(L(ruLabel, enLabel))
            txt:SetTextColor(1, 1, 1, hovered and 1.0 or (on and 0.96 or 0.72))
            sw:SetCheckedVisual(on, hovered)
            SetSolidColor(bg, hovered and 1 or 0, hovered and 1 or 0, hovered and 1 or 0, hovered and 0.06 or ((rowIdx % 2 == 0) and 0.20 or 0.10))
        end

        f:SetScript("OnEnter", function() refresh(true) end)
        f:SetScript("OnLeave", function() refresh(false) end)
        f:SetScript("OnClick", function()
            local nv = not getFn()
            setFn(nv)
            PlaySoundSafe(nv and (SOUNDKIT and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON or 856)
                              or (SOUNDKIT and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_OFF or 857))
            refresh(f.IsMouseOver and f:IsMouseOver() or false)
            if listPane and listPane:IsShown() then RefreshUI() end
        end)

        settingsRefreshers[#settingsRefreshers + 1] = function() refresh(false) end
        settingsDynamicItems[#settingsDynamicItems + 1] = {
            parent = parent,
            setPos = function(px, py, colW)
                f:ClearAllPoints()
                f:SetPoint("TOPLEFT", parent, "TOPLEFT", px, py)
                f:SetWidth(colW)
            end,
        }
        refresh(false)
        return f
    end

    local function AddEUISliderRow(parent, rowIdx, x, y, ruLabel, enLabel, minV, maxV, stepV, fmtRu, fmtEn, getFn, setFn)
        local f = CreateFrame("Frame", nil, parent)
        f:SetSize(320, 34)
        f:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)

        local bg = f:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints()
        SetSolidColor(bg, 0, 0, 0, (rowIdx % 2 == 0) and 0.20 or 0.10)

        local lbl = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        lbl:SetPoint("LEFT", f, "LEFT", 10, 0)
        lbl:SetWidth(140)
        lbl:SetJustifyH("LEFT")
        if lbl.SetWordWrap then lbl:SetWordWrap(false) end
        Theme.ApplyFont(lbl, "regular", 11)

        local valBox = CreateFrame("Frame", nil, f, BACKDROP_TEMPLATE)
        valBox:SetSize(48, 22)
        valBox:SetPoint("RIGHT", f, "RIGHT", -8, 0)
        Theme.ApplyBackdrop(valBox, 0.90, 1, 1, 1, 0.14, 0.03, 0.023, 0.018, 4)

        local valFS = valBox:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        valFS:SetPoint("CENTER", 0, 0)
        Theme.ApplyFont(valFS, "semibold", 11)
        valFS:SetTextColor(1, 1, 1, 0.92)

        local sl = CreateFrame("Slider", nil, f, BACKDROP_TEMPLATE)
        sl:SetSize(110, 14)
        sl:SetPoint("RIGHT", valBox, "LEFT", -8, 0)
        sl:SetPoint("LEFT", lbl, "RIGHT", 6, 0)
        sl:SetOrientation("HORIZONTAL")
        sl:SetMinMaxValues(minV, maxV)
        sl:SetValueStep(stepV)
        if sl.SetObeyStepOnDrag then sl:SetObeyStepOnDrag(true) end
        Theme.ApplyBackdrop(sl, 0.90, 1, 1, 1, 0.14, 0.04, 0.033, 0.028, 4)

        local thumb = sl:CreateTexture(nil, "OVERLAY")
        thumb:SetSize(14, 14)
        thumb:SetTexture(TEX.UI.circle14 or TEX.WHITE)
        if thumb.SetVertexColor then thumb:SetVertexColor(P.amberAccent[1], P.amberAccent[2], P.amberAccent[3], 1) end
        sl:SetThumbTexture(thumb)

        local suppress = false
        local function fmtVal(v)
            return string.format(L(fmtRu, fmtEn or fmtRu), v)
        end
        sl:SetScript("OnValueChanged", function(_, v)
            if suppress then return end
            local snapped = math.floor((SafeNum(v) or minV) / stepV + 0.5) * stepV
            snapped = math.max(minV, math.min(maxV, snapped))
            setFn(snapped)
            valFS:SetText(fmtVal(snapped))
        end)

        settingsRefreshers[#settingsRefreshers + 1] = function()
            suppress = true
            local v = SafeNum(getFn()) or minV
            sl:SetValue(v)
            lbl:SetText(L(ruLabel, enLabel))
            valFS:SetText(fmtVal(v))
            suppress = false
        end
        settingsDynamicItems[#settingsDynamicItems + 1] = {
            parent = parent,
            setPos = function(px, py, colW)
                f:ClearAllPoints()
                f:SetPoint("TOPLEFT", parent, "TOPLEFT", px, py)
                f:SetWidth(colW)
                lbl:SetWidth(math.max(96, math.floor(colW * 0.44)))
            end,
        }
        return f
    end

    local function BuildSettingsTab(parent)
        settingsPane = CreateFrame("Frame", nil, parent)
        settingsPane:Hide()

        -- Settings Sub-Tabs (All | Tracker | Alerts)
        local subBar = CreateFrame("Frame", nil, settingsPane)
        UI.settingsSubBar = subBar

        local sTabs = {}
        local sDefs = {
            { "all",     "Все настройки",    "All Settings" },
            { "tracker", "Трекер и осмотр",  "Tracker & Inspect" },
            { "alerts",  "Таблички и чат",   "Alerts & Chat" },
        }
        for _, sd in ipairs(sDefs) do
            local sb = BuildFlatSubTab(subBar, sd[2], sd[3], function()
                settingsSubTab = sd[1]
                for _, d2 in ipairs(sDefs) do sTabs[d2[1]]:SetActive(d2[1] == settingsSubTab, false) end
                if UI.LayoutSettingsCards then UI.LayoutSettingsCards() end
            end)
            sTabs[sd[1]] = sb
        end
        UI.settingsTabs = sTabs

        UI.settingsWell = CreateFrame("Frame", nil, settingsPane, BACKDROP_TEMPLATE)
        Theme.ApplyWellSkin(UI.settingsWell)

        UI.settingsScroll = CreateFrame("ScrollFrame", "MyDeathNoteForeverSettingsScroll", UI.settingsWell)
        UI.settingsScroll:SetPoint("TOPLEFT", 6, -6)
        UI.settingsScroll:SetPoint("BOTTOMRIGHT", -16, 6)
        if UI.settingsScroll.SetClipsChildren then UI.settingsScroll:SetClipsChildren(true) end

        UI.settingsChild = CreateFrame("Frame", nil, UI.settingsScroll)
        UI.settingsChild:SetSize(700, 520)
        if UI.settingsScroll.SetScrollChild then
            pcall(UI.settingsScroll.SetScrollChild, UI.settingsScroll, UI.settingsChild)
        end

        UI.settingsSlider = Theme.CreateCustomScrollbar(UI.settingsWell, function(val)
            if suppressScrollSync then return end
            if UI.settingsScroll.SetVerticalScroll then UI.settingsScroll:SetVerticalScroll(val) end
        end)
        UI.settingsSlider:ClearAllPoints()
        UI.settingsSlider:SetPoint("TOPRIGHT", UI.settingsWell, "TOPRIGHT", -4, -6)
        UI.settingsSlider:SetPoint("BOTTOMRIGHT", UI.settingsWell, "BOTTOMRIGHT", -4, 6)

        UI.settingsScroll:EnableMouseWheel(true)
        UI.settingsScroll:SetScript("OnMouseWheel", function(_, delta)
            local vpH = SafeNum(UI.settingsScroll:GetHeight()) or 320
            local chH = SafeNum(UI.settingsChild:GetHeight()) or 520
            local maxOff = math.max(0, chH - vpH)
            local cur = (UI.settingsScroll.GetVerticalScroll and SafeNum(UI.settingsScroll:GetVerticalScroll())) or 0
            local nxt = math.max(0, math.min(maxOff, cur - delta * 34))
            if UI.settingsScroll.SetVerticalScroll then UI.settingsScroll:SetVerticalScroll(nxt) end
            SyncSettingsScroll()
        end)

        local ch = UI.settingsChild
        local leftEntries, rightEntries = {}, {}

        local function AddSec(list, ru, en)
            list[#list + 1] = { kind = "sec", h = 22, obj = AddEUISectionLabel(ch, 0, 0, ru, en) }
        end
        local function AddTog(list, rIdx, ru, en, getFn, setFn)
            list[#list + 1] = { kind = "row", h = 33, obj = AddEUIToggleRow(ch, rIdx, 0, 0, ru, en, getFn, setFn) }
        end
        local function AddSl(list, rIdx, ru, en, minV, maxV, stepV, fRu, fEn, getFn, setFn)
            list[#list + 1] = { kind = "row", h = 35, obj = AddEUISliderRow(ch, rIdx, 0, 0, ru, en, minV, maxV, stepV, fRu, fEn, getFn, setFn) }
        end

        -- Left Group: Tracking, Inspect & Map (Radar removed!)
        AddSec(leftEntries, "Отслеживание и /who", "Tracking & /who")
        AddTog(leftEntries, 1, "Включить аддон My Death Note Forever", "Enable My Death Note Forever",
            function() return MyDeathNoteForeverDB.settings.enabled end,
            function(v) MyDeathNoteForeverDB.settings.enabled = v; if NS.RefreshAllPlateMarkers then NS.RefreshAllPlateMarkers() end; NotifyDataChanged("pins") end)
        AddTog(leftEntries, 2, "Запоминать игроков, убивших нас", "Auto-record players who kill us",
            function() return MyDeathNoteForeverDB.settings.autoAddKillers end,
            function(v) MyDeathNoteForeverDB.settings.autoAddKillers = v end)
        AddTog(leftEntries, 3,
            "Фоновый /who |cff8c8680(откл. на Forever 16001)|r",
            "Background /who scan |cff8c8680(off on Forever 16001)|r",
            function() return MyDeathNoteForeverDB.settings.autoWho end,
            function(v) MyDeathNoteForeverDB.settings.autoWho = v end)
        AddTog(leftEntries, 4, "Локальные уведомления (вход, зона)", "Local notifications (login, zone change)",
            function() return MyDeathNoteForeverDB.settings.notifyOnlineChange end,
            function(v) MyDeathNoteForeverDB.settings.notifyOnlineChange = v end)
        AddSl(leftEntries, 5, "Интервал автопроверки /who", "Auto /who scan interval", 6, 30, 2, "%d сек", "%d sec",
            function() return MyDeathNoteForeverDB.settings.whoInterval end,
            function(v) MyDeathNoteForeverDB.settings.whoInterval = v end)

        AddSec(leftEntries, "Осмотр GS и Карта", "GS Inspect & Map")
        AddTog(leftEntries, 6, "Авто-осмотр врагов рядом (даже вне боя)", "Auto-inspect nearby enemies (even out of combat)",
            function() return MyDeathNoteForeverDB.settings.autoInspect end,
            function(v) MyDeathNoteForeverDB.settings.autoInspect = v end)
        AddTog(leftEntries, 7, "Показывать метки врагов на карте мира", "Show enemy pins on World Map",
            function() return MyDeathNoteForeverDB.settings.showWorldMapPins end,
            function(v) MyDeathNoteForeverDB.settings.showWorldMapPins = v; NotifyDataChanged("pins") end)
        AddTog(leftEntries, 8, "Авто-открытие «20 убийц» при смерти", "Auto-open «Last 20 Killers» on death",
            function() return MyDeathNoteForeverDB.settings.autoOpenKillersOnDeath end,
            function(v) MyDeathNoteForeverDB.settings.autoOpenKillersOnDeath = v end)
        AddTog(leftEntries, 9, "Расширенный круг обнаружения врагов (6x)", "Extended enemy nameplate range (6x)",
            function() return MyDeathNoteForeverDB.settings.boostNameplateRange ~= false end,
            function(v) MyDeathNoteForeverDB.settings.boostNameplateRange = v; if NS.BoostDetectionRange then NS.BoostDetectionRange(v) end end)
        AddTog(leftEntries, 10, "Очищать метки карты после каждой сессии", "Clear map pins after each session",
            function() return MyDeathNoteForeverDB.settings.clearMapPinsPerSession ~= false end,
            function(v) MyDeathNoteForeverDB.settings.clearMapPinsPerSession = v end)

        -- Language Dropdown Row
        local langRow = CreateFrame("Frame", nil, ch)
        langRow:SetSize(320, 34)
        local lBg = langRow:CreateTexture(nil, "BACKGROUND"); lBg:SetAllPoints(); SetSolidColor(lBg, 0, 0, 0, 0.12)
        local lLbl = langRow:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        lLbl:SetPoint("LEFT", langRow, "LEFT", 10, 0); lLbl:SetJustifyH("LEFT"); Theme.ApplyFont(lLbl, "regular", 11.5)
        UI.langBtn = Theme.CreatePillBtn(langRow, {
            width = 148, height = 24, variant = "slate", text = GetLangBtnLabel("auto"), rightIcon = TEX.UI.chevron, fontSize = 11
        }, function(self)
            local cur = MyDeathNoteForeverDB.settings.language or "auto"
            local nxt = LANG_ORDER[1]
            for idx = 1, #LANG_ORDER do
                if LANG_ORDER[idx] == cur then nxt = LANG_ORDER[(idx % #LANG_ORDER) + 1]; break end
            end
            MyDeathNoteForeverDB.settings.language = nxt
            self:SetPillText(GetLangBtnLabel(nxt), false)
            NotifyDataChanged("all")
        end)
        UI.langBtn:SetPoint("RIGHT", langRow, "RIGHT", -8, 0)
        lLbl:SetPoint("RIGHT", UI.langBtn, "LEFT", -8, 0)
        settingsRefreshers[#settingsRefreshers + 1] = function()
            lLbl:SetText(L("Язык интерфейса", "Interface Language"))
            UI.langBtn:SetPillText(GetLangBtnLabel(MyDeathNoteForeverDB.settings.language or "auto"), false)
        end
        leftEntries[#leftEntries + 1] = { kind = "row", h = 36, obj = langRow }

        -- Тема оформления: 9 общих тем сборки (единый движок SuiteThemes)
        local themeRow = CreateFrame("Frame", nil, ch)
        themeRow:SetSize(320, 34)
        local tBg = themeRow:CreateTexture(nil, "BACKGROUND"); tBg:SetAllPoints(); SetSolidColor(tBg, 0, 0, 0, 0.12)
        local tLbl = themeRow:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        tLbl:SetPoint("LEFT", themeRow, "LEFT", 10, 0); tLbl:SetJustifyH("LEFT"); Theme.ApplyFont(tLbl, "regular", 11.5)
        local themeBtn = Theme.CreatePillBtn(themeRow, {
            width = 176, height = 24, variant = "bronze", text = "Obsidian Amber", rightIcon = TEX.UI.chevron, fontSize = 11
        }, function(self)
            local order = Theme.PRESET_ORDER or {}
            if #order == 0 then return end
            local cur = MyDeathNoteForeverDB.settings.themePreset
            local nxt = order[1]
            for idx = 1, #order do
                if order[idx] == cur then nxt = order[(idx % #order) + 1]; break end
            end
            MyDeathNoteForeverDB.settings.themePreset = nxt
            if NS.ApplySuiteThemeAndRefresh then
                NS.ApplySuiteThemeAndRefresh(nxt)
            elseif Theme.ApplySuiteTheme then
                Theme.ApplySuiteTheme(nxt)
            end
            NotifyDataChanged("all")
        end)
        themeBtn:SetPoint("RIGHT", themeRow, "RIGHT", -8, 0)
        tLbl:SetPoint("RIGHT", themeBtn, "LEFT", -8, 0)
        settingsRefreshers[#settingsRefreshers + 1] = function()
            tLbl:SetText(L("Тема оформления", "Interface Theme"))
            local p = Theme.PRESETS and Theme.PRESETS[MyDeathNoteForeverDB.settings.themePreset or "obsidian"]
            themeBtn:SetPillText(p and p.name or "Obsidian Amber", false)
        end
        leftEntries[#leftEntries + 1] = { kind = "row", h = 36, obj = themeRow }

        -- Right Group: Alert Plates, Marks & Chat
        AddSec(rightEntries, "Табличка и Неймплейты", "Alert Plates & Nameplates")
        AddTog(rightEntries, 1, "Табличка предупреждения при встрече", "Encounter raster alert banner",
            function() return MyDeathNoteForeverDB.settings.alertBanner end,
            function(v) MyDeathNoteForeverDB.settings.alertBanner = v end)
        AddTog(rightEntries, 2, "Предупреждать о враждебной фракции", "Hostile faction proximity alerts",
            function() return MyDeathNoteForeverDB.settings.hostileFactionAlert end,
            function(v) MyDeathNoteForeverDB.settings.hostileFactionAlert = v end)
        AddTog(rightEntries, 3, "Инвиз рядом: табличка «ИНВИЗ РЯДОМ!»", "Stealth nearby banner alert",
            function() return MyDeathNoteForeverDB.settings.stealthAlert ~= false end,
            function(v) MyDeathNoteForeverDB.settings.stealthAlert = v end)
        AddTog(rightEntries, 4, "Звуковой сигнал при встрече / в сети", "Play alert sound on encounter / online",
            function() return MyDeathNoteForeverDB.settings.alertSound end,
            function(v) MyDeathNoteForeverDB.settings.alertSound = v end)
        AddTog(rightEntries, 5, "Метка над головой врага (NamePlate)", "Overhead enemy nameplate marker",
            function() return MyDeathNoteForeverDB.settings.worldMarker end,
            function(v) MyDeathNoteForeverDB.settings.worldMarker = v; if NS.RefreshAllPlateMarkers then NS.RefreshAllPlateMarkers() end end)
        AddTog(rightEntries, 6, "Ставить Череп при клике «Цель»", "Set Skull raid mark on Target click",
            function() return MyDeathNoteForeverDB.settings.raidSkull end,
            function(v) MyDeathNoteForeverDB.settings.raidSkull = v; RefreshUI() end)
        AddTog(rightEntries, 7, "Показывать кнопку у миникарты", "Show minimap / compass button",
            function() return MyDeathNoteForeverDB.settings.showMinimap end,
            function(v) MyDeathNoteForeverDB.settings.showMinimap = v; if NS.UpdateMinimapPos then NS.UpdateMinimapPos() end end)
        AddSl(rightEntries, 8, "Масштаб метки", "Nameplate marker scale", 0.8, 1.6, 0.1, "%.1fx", "%.1fx",
            function() return MyDeathNoteForeverDB.settings.markerScale end,
            function(v) MyDeathNoteForeverDB.settings.markerScale = v; if NS.RefreshAllPlateMarkers then NS.RefreshAllPlateMarkers() end end)

        -- Style Dropdown Row
        local styleRow = CreateFrame("Frame", nil, ch)
        styleRow:SetSize(320, 34)
        local sBg = styleRow:CreateTexture(nil, "BACKGROUND"); sBg:SetAllPoints(); SetSolidColor(sBg, 0, 0, 0, 0.20)
        local sLbl = styleRow:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        sLbl:SetPoint("LEFT", styleRow, "LEFT", 10, 0); sLbl:SetJustifyH("LEFT"); Theme.ApplyFont(sLbl, "regular", 11.5)
        UI.styleBtn = Theme.CreatePillBtn(styleRow, {
            width = 148, height = 24, variant = "slate", text = GetMarkerStyleLabel("skull"), rightIcon = TEX.UI.chevron, fontSize = 11
        }, function(self)
            local cur = MyDeathNoteForeverDB.settings.markerStyle or "skull"
            local nxt = MARKER_STYLE_ORDER[1]
            for idx = 1, #MARKER_STYLE_ORDER do
                if MARKER_STYLE_ORDER[idx] == cur then nxt = MARKER_STYLE_ORDER[(idx % #MARKER_STYLE_ORDER) + 1]; break end
            end
            MyDeathNoteForeverDB.settings.markerStyle = nxt
            self:SetPillText(GetMarkerStyleLabel(nxt), false)
            if NS.RefreshAllPlateMarkers then NS.RefreshAllPlateMarkers() end
        end)
        UI.styleBtn:SetPoint("RIGHT", styleRow, "RIGHT", -8, 0)
        sLbl:SetPoint("RIGHT", UI.styleBtn, "LEFT", -8, 0)
        settingsRefreshers[#settingsRefreshers + 1] = function()
            sLbl:SetText(L("Стиль метки", "Plate Style"))
            UI.styleBtn:SetPillText(GetMarkerStyleLabel(MyDeathNoteForeverDB.settings.markerStyle or "skull"), false)
        end
        rightEntries[#rightEntries + 1] = { kind = "row", h = 36, obj = styleRow }

        AddSec(rightEntries, "Каналы чата и звуки", "Chat Channels & Sounds")
        AddTog(rightEntries, 9, "Звук при входе врага в сеть (/who)", "Sound when enemy comes online (/who)",
            function() return MyDeathNoteForeverDB.settings.soundOnline end,
            function(v) MyDeathNoteForeverDB.settings.soundOnline = v end)
        AddTog(rightEntries, 10, "Звук: враг из списка / убийца", "Sound: listed enemy / killer",
            function() return MyDeathNoteForeverDB.settings.soundKiller ~= false end,
            function(v) MyDeathNoteForeverDB.settings.soundKiller = v end)
        AddTog(rightEntries, 11, "Звук: враждебная фракция рядом", "Sound: hostile faction nearby",
            function() return MyDeathNoteForeverDB.settings.soundFaction ~= false end,
            function(v) MyDeathNoteForeverDB.settings.soundFaction = v end)
        AddTog(rightEntries, 12, "Отправлять в чат локации (/1)", "Announce in zone General chat (/1)",
            function() return MyDeathNoteForeverDB.settings.announceGeneral == true end,
            function(v) MyDeathNoteForeverDB.settings.announceGeneral = v end)
        AddTog(rightEntries, 13, "Отправлять в чат гильдии (/g)", "Announce in Guild chat (/g)",
            function() return MyDeathNoteForeverDB.settings.announceGuild == true end,
            function(v) MyDeathNoteForeverDB.settings.announceGuild = v end)

        -- Whisper toggle + adjacent inline EditBox
        local wRow = CreateFrame("Frame", nil, ch)
        wRow:SetSize(320, 34)
        local wBg = wRow:CreateTexture(nil, "BACKGROUND"); wBg:SetAllPoints(); SetSolidColor(wBg, 0, 0, 0, 0.20)
        local wTxt = wRow:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        wTxt:SetPoint("LEFT", wRow, "LEFT", 10, 0); Theme.ApplyFont(wTxt, "regular", 11.5)
        local wSw = Theme.CreateToggleSwitch(wRow, 40, 20)
        wSw:SetPoint("RIGHT", wRow, "RIGHT", -8, 0)
        local wSwBtn = CreateFrame("Button", nil, wRow); wSwBtn:SetSize(44, 24); wSwBtn:SetPoint("CENTER", wSw, "CENTER")
        wSwBtn:SetScript("OnClick", function()
            MyDeathNoteForeverDB.settings.announceWhisper = not (MyDeathNoteForeverDB.settings.announceWhisper == true)
            wSw:SetCheckedVisual(MyDeathNoteForeverDB.settings.announceWhisper == true, true)
        end)
        local wBox = Theme.CreateIconInput(wRow, {
            name = "MyDeathNoteForeverWhisperTargetBox",
            height = 24,
            placeholder = L("Ник в ЛС (пусто = себе)", "Whisper nick (empty = self)"),
            maxLetters = 48,
        })
        wBox:SetPoint("LEFT", wTxt, "RIGHT", 8, 0)
        wBox:SetPoint("RIGHT", wSw, "LEFT", -8, 0)
        wBox:HookScript("OnTextChanged", function(self)
            if MyDeathNoteForeverDB and MyDeathNoteForeverDB.settings then
                MyDeathNoteForeverDB.settings.whisperTarget = Trim(self:GetText() or "")
            end
        end)
        settingsRefreshers[#settingsRefreshers + 1] = function()
            wTxt:SetText(L("В ЛС:", "Whisper:"))
            wBox:SetText((MyDeathNoteForeverDB and MyDeathNoteForeverDB.settings and MyDeathNoteForeverDB.settings.whisperTarget) or "")
            if wBox._hint then wBox._hint:SetText(L("Ник в ЛС (пусто = себе)", "Whisper nick (empty = self)")) end
            wSw:SetCheckedVisual(MyDeathNoteForeverDB and MyDeathNoteForeverDB.settings and MyDeathNoteForeverDB.settings.announceWhisper == true, false)
        end
        rightEntries[#rightEntries + 1] = { kind = "row", h = 36, obj = wRow }

        UI.LayoutSettingsCards = function()
            if not settingsPane or not UI.settingsScroll then return end
            local sw = SafeNum(UI.settingsScroll:GetWidth()) or 660
            local twoCol = (sw >= 620) and (settingsSubTab == "all")
            local showL = (settingsSubTab == "all" or settingsSubTab == "tracker")
            local showR = (settingsSubTab == "all" or settingsSubTab == "alerts")

            local function placeList(list, startX, colW, startY, visible)
                local cy = startY
                for i = 1, #list do
                    local it = list[i]
                    if visible then
                        it.obj:Show()
                        it.obj:ClearAllPoints()
                        it.obj:SetPoint("TOPLEFT", ch, "TOPLEFT", startX, cy)
                        if it.obj.SetWidth then it.obj:SetWidth(colW) end
                        cy = cy - it.h
                    else
                        it.obj:Hide()
                    end
                end
                return -cy
            end

            if twoCol then
                local colW = math.floor((sw - 22) * 0.5)
                local hL = placeList(leftEntries, 4, colW, -6, true)
                local hR = placeList(rightEntries, colW + 16, colW, -6, true)
                ch:SetSize(sw, math.max(hL, hR) + 14)
            else
                local colW = math.max(260, sw - 8)
                local curY = -6
                if showL then
                    local usedL = placeList(leftEntries, 4, colW, curY, true)
                    curY = -usedL - 10
                else
                    placeList(leftEntries, 4, colW, -6, false)
                end
                if showR then
                    local usedR = placeList(rightEntries, 4, colW, curY, true)
                    ch:SetSize(sw, usedR + 14)
                else
                    placeList(rightEntries, 4, colW, -6, false)
                    ch:SetSize(sw, -curY + 14)
                end
            end
            SyncSettingsScroll()
        end
    end

    -- ========================================================================
    -- Main Responsive Layout + Tab Switcher + Localization Sync + OpenUI
    -- ========================================================================

    local function LayoutMainFrame()
        if not mainFrame then return end
        local fw = SafeNum(mainFrame:GetWidth()) or 960
        local fh = SafeNum(mainFrame:GetHeight()) or 640

        -- Exact EllesmereUI Forever zone proportions (mdnf-bg-forever.png 1301x946)
        local sbW  = math.floor(fw * 0.2291 + 0.5)
        local hdrH = math.floor(fh * 0.1353 + 0.5)
        local subH = math.floor(fh * 0.1871 + 0.5)
        local botY = math.floor(fh * 0.9133 + 0.5)

        if UI.sidebar then
            UI.sidebar:ClearAllPoints()
            UI.sidebar:SetPoint("TOPLEFT", mainFrame, "TOPLEFT", 0, 0)
            UI.sidebar:SetPoint("BOTTOMLEFT", mainFrame, "BOTTOMLEFT", 0, 0)
            UI.sidebar:SetWidth(sbW)
        end

        -- Scale sidebar elements smoothly to sbW
        local sbPad = 10
        local navW = math.max(110, sbW - sbPad * 2)
        for _, nb in ipairs(UI.navButtons or {}) do
            nb:SetWidth(navW)
            if nb.label then
                Theme.FitFontToWidth(nb.label, math.max(60, navW - 42), "semibold", 12, 9.5)
            end
        end
        if UI.searchBox then UI.searchBox:SetWidth(navW) end
        if UI.sbBrandLogo then
            local bSz = math.max(30, math.min(44, math.floor(hdrH * 0.56)))
            UI.sbBrandLogo:SetSize(bSz, bSz)
        end

        -- Centered, adaptive, 2x larger Sidebar Stats Card
        if UI.sbStatsCard then
            local topOffset = 0
            if UI.sidebar and UI.searchBox and UI.sidebar.GetTop and UI.searchBox.GetBottom then
                local okT, sTop = pcall(UI.sidebar.GetTop, UI.sidebar)
                local okB, bBot = pcall(UI.searchBox.GetBottom, UI.searchBox)
                if okT and okB and SafeNum(sTop) and SafeNum(bBot) then
                    topOffset = math.max(240, math.floor((sTop - bBot) + 12))
                end
            end
            if topOffset <= 0 then
                topOffset = math.max(250, hdrH + 178)
            end
            local botReserve = 42
            local availH = math.max(150, fh - topOffset - botReserve)
            local cardW = math.max(120, sbW - sbPad * 2)
            local cardH = math.min(availH, math.max(156, math.floor(availH * 0.90)))
            local centerTopGap = topOffset + math.floor((availH - cardH) * 0.5)

            local card = UI.sbStatsCard
            card:ClearAllPoints()
            card:SetPoint("TOP", UI.sidebar, "TOP", 0, -centerTopGap)
            card:SetSize(cardW, cardH)

            local hdrHStats = math.max(26, math.floor(cardH * 0.19))
            local hdrFontSz = math.max(14, math.min(20, math.floor(math.min(cardW * 0.088, hdrHStats * 0.62) + 0.5)))
            if UI.sbStatsTitle then
                UI.sbStatsTitle:ClearAllPoints()
                UI.sbStatsTitle:SetPoint("TOP", card, "TOP", 0, -math.floor(hdrHStats * 0.22))
                UI.sbStatsTitle:SetWidth(cardW - 12)
                Theme.ApplyFont(UI.sbStatsTitle, "bold", hdrFontSz)
            end
            if UI.sbStatsDiv then
                UI.sbStatsDiv:ClearAllPoints()
                UI.sbStatsDiv:SetPoint("TOPLEFT", card, "TOPLEFT", 12, -hdrHStats)
                UI.sbStatsDiv:SetPoint("TOPRIGHT", card, "TOPRIGHT", -12, -hdrHStats)
            end

            local rows = UI.sbStatRows or {}
            local nRows = math.max(1, #rows)
            local innerTop = hdrHStats + 6
            local innerBot = 8
            local rowAreaH = math.max(100, cardH - innerTop - innerBot)
            local rowH = math.floor(rowAreaH / nRows)
            local lblSz = math.max(13, math.min(21, math.floor(math.min(cardW * 0.082, rowH * 0.56) + 0.5)))
            local valSz = math.max(15, math.min(23, math.floor(math.min(cardW * 0.095, rowH * 0.65) + 0.5)))

            for i = 1, nRows do
                local sr = rows[i]
                if sr then
                    sr:ClearAllPoints()
                    sr:SetPoint("TOPLEFT", card, "TOPLEFT", 8, -(innerTop + (i - 1) * rowH))
                    sr:SetPoint("TOPRIGHT", card, "TOPRIGHT", -8, -(innerTop + (i - 1) * rowH))
                    sr:SetHeight(math.max(18, rowH - 2))
                    if sr.lbl then
                        Theme.FitFontToWidth(sr.lbl, math.max(60, cardW * 0.54), "semibold", lblSz, 11)
                    end
                    if sr.val then
                        Theme.ApplyFont(sr.val, "bold", valSz)
                    end
                end
            end
        end

        -- Right Header + Close Box
        if UI.headerBar then
            UI.headerBar:ClearAllPoints()
            UI.headerBar:SetPoint("TOPLEFT", mainFrame, "TOPLEFT", sbW + 2, 0)
            UI.headerBar:SetPoint("TOPRIGHT", mainFrame, "TOPRIGHT", 0, 0)
            UI.headerBar:SetHeight(hdrH)
        end
        if closeBtn then
            local cSz = math.max(20, math.min(28, math.floor(fw * 0.029)))
            closeBtn:SetSize(cSz, cSz)
            closeBtn:ClearAllPoints()
            closeBtn:SetPoint("TOPRIGHT", mainFrame, "TOPRIGHT", -math.floor(fw * 0.011), -math.floor(fh * 0.014))
        end

        -- Content panes right inside mdnf-bg-forever.png work region
        local contentTop = -(hdrH + 2)
        local contentBot = (fh - botY) + 4
        local paneL = sbW + 12
        local paneR = -12
        local subBandH = math.max(28, subH - hdrH)

        if listPane then
            listPane:ClearAllPoints()
            listPane:SetPoint("TOPLEFT", mainFrame, "TOPLEFT", paneL, contentTop)
            listPane:SetPoint("BOTTOMRIGHT", mainFrame, "BOTTOMRIGHT", paneR, contentBot)

            if UI.listSubBar then
                UI.listSubBar:ClearAllPoints()
                UI.listSubBar:SetPoint("TOPLEFT", listPane, "TOPLEFT", 0, 0)
                UI.listSubBar:SetPoint("TOPRIGHT", listPane, "TOPRIGHT", 0, 0)
                UI.listSubBar:SetHeight(subBandH)
                local prevF = nil
                for _, fk in ipairs(FILTER_ORDER) do
                    local fb = UI.filterTabs[fk]
                    fb:ClearAllPoints()
                    if not prevF then
                        fb:SetPoint("LEFT", UI.listSubBar, "LEFT", 0, 0)
                    else
                        fb:SetPoint("LEFT", prevF, "RIGHT", 6, 0)
                    end
                    prevF = fb
                end
                if UI.sortBtn then
                    UI.sortBtn:ClearAllPoints()
                    UI.sortBtn:SetPoint("RIGHT", UI.listSubBar, "RIGHT", 0, 0)
                end
            end

            local workW = math.max(320, fw - sbW - 24)
            if UI.listAddBar then
                UI.listAddBar:ClearAllPoints()
                UI.listAddBar:SetPoint("TOPLEFT", listPane, "TOPLEFT", 0, -(subBandH + 8))
                UI.listAddBar:SetPoint("TOPRIGHT", listPane, "TOPRIGHT", 0, -(subBandH + 8))
                local fixedW = (UI.addBtn:GetWidth() or 86) + (UI.addTargetBtn:GetWidth() or 78) + (UI.scanBtn:GetWidth() or 116) + 20
                local boxW = workW - fixedW
                if boxW >= 110 then
                    UI.listAddBar:SetHeight(28)
                    UI.addBox:ClearAllPoints(); UI.addBox:SetPoint("LEFT", UI.listAddBar, "LEFT", 0, 0); UI.addBox:SetWidth(boxW)
                    UI.addBtn:ClearAllPoints(); UI.addBtn:SetPoint("LEFT", UI.addBox, "RIGHT", 6, 0)
                    UI.addTargetBtn:ClearAllPoints(); UI.addTargetBtn:SetPoint("LEFT", UI.addBtn, "RIGHT", 6, 0)
                    UI.scanBtn:ClearAllPoints(); UI.scanBtn:SetPoint("LEFT", UI.addTargetBtn, "RIGHT", 6, 0)
                    UI.listWell:ClearAllPoints()
                    UI.listWell:SetPoint("TOPLEFT", listPane, "TOPLEFT", 0, -(subBandH + 40))
                    UI.listWell:SetPoint("BOTTOMRIGHT", listPane, "BOTTOMRIGHT", 0, 0)
                else
                    UI.listAddBar:SetHeight(58)
                    local bW1 = math.max(100, workW - (UI.addBtn:GetWidth() or 86) - 6)
                    UI.addBox:ClearAllPoints(); UI.addBox:SetPoint("TOPLEFT", UI.listAddBar, "TOPLEFT", 0, 0); UI.addBox:SetWidth(bW1)
                    UI.addBtn:ClearAllPoints(); UI.addBtn:SetPoint("LEFT", UI.addBox, "RIGHT", 6, 0)
                    UI.addTargetBtn:ClearAllPoints(); UI.addTargetBtn:SetPoint("TOPLEFT", UI.listAddBar, "TOPLEFT", 0, -30)
                    UI.scanBtn:ClearAllPoints(); UI.scanBtn:SetPoint("LEFT", UI.addTargetBtn, "RIGHT", 6, 0)
                    UI.listWell:ClearAllPoints()
                    UI.listWell:SetPoint("TOPLEFT", listPane, "TOPLEFT", 0, -(subBandH + 70))
                    UI.listWell:SetPoint("BOTTOMRIGHT", listPane, "BOTTOMRIGHT", 0, 0)
                end
            end
        end

        if settingsPane then
            settingsPane:ClearAllPoints()
            settingsPane:SetPoint("TOPLEFT", mainFrame, "TOPLEFT", paneL, contentTop)
            settingsPane:SetPoint("BOTTOMRIGHT", mainFrame, "BOTTOMRIGHT", paneR, contentBot)
            if UI.settingsSubBar then
                UI.settingsSubBar:ClearAllPoints()
                UI.settingsSubBar:SetPoint("TOPLEFT", settingsPane, "TOPLEFT", 0, 0)
                UI.settingsSubBar:SetPoint("TOPRIGHT", settingsPane, "TOPRIGHT", 0, 0)
                UI.settingsSubBar:SetHeight(subBandH)
                local prevS = nil
                for _, sk in ipairs({ "all", "tracker", "alerts" }) do
                    local sb = UI.settingsTabs[sk]
                    sb:ClearAllPoints()
                    if not prevS then
                        sb:SetPoint("LEFT", UI.settingsSubBar, "LEFT", 0, 0)
                    else
                        sb:SetPoint("LEFT", prevS, "RIGHT", 10, 0)
                    end
                    prevS = sb
                end
            end
            if UI.settingsWell then
                UI.settingsWell:ClearAllPoints()
                UI.settingsWell:SetPoint("TOPLEFT", settingsPane, "TOPLEFT", 0, -(subBandH + 6))
                UI.settingsWell:SetPoint("BOTTOMRIGHT", settingsPane, "BOTTOMRIGHT", 0, 0)
            end
        end

        if UI.footerBar then
            UI.footerBar:ClearAllPoints()
            UI.footerBar:SetPoint("BOTTOMLEFT", mainFrame, "BOTTOMLEFT", paneL, 4)
            UI.footerBar:SetPoint("BOTTOMRIGHT", mainFrame, "BOTTOMRIGHT", paneR, 4)
            UI.footerBar:SetHeight(math.max(34, (fh - botY) - 6))
            local bClose = UI.footerCloseBtn
            local bTest  = UI.footerTestBtn
            local bClr   = UI.footerClearBtn
            local bPins  = UI.footerClearPinsBtn
            local bReset = UI.footerResetPosBtn
            if bClose then bClose:ClearAllPoints(); bClose:SetPoint("RIGHT", UI.footerBar, "RIGHT", -16, 0) end
            if bTest  then bTest:ClearAllPoints();  bTest:SetPoint("RIGHT", bClose, "LEFT", -6, 0) end
            if activeTab == "settings" then
                if bClr then bClr:Show(); bClr:ClearAllPoints(); bClr:SetPoint("RIGHT", bTest, "LEFT", -6, 0) end
                if bPins then bPins:Show(); bPins:ClearAllPoints(); bPins:SetPoint("RIGHT", bClr, "LEFT", -6, 0) end
                if bReset then bReset:Show(); bReset:ClearAllPoints(); bReset:SetPoint("RIGHT", bPins, "LEFT", -6, 0) end
                if UI.footerHintTxt then UI.footerHintTxt:Hide() end
            else
                if bClr then bClr:Hide() end
                if bPins then bPins:Hide() end
                if bReset then bReset:Hide() end
                if UI.footerHintTxt then UI.footerHintTxt:Show() end
            end
        end

        UpdateHeaderMetrics()
        if activeTab == "settings" and UI.LayoutSettingsCards then
            UI.LayoutSettingsCards()
        elseif mainFrame:IsShown() then
            RenderVisibleRows()
        end
    end

    local function ApplyLocalization()
        if not mainFrame then return end
        local np = _G.MyDeathNoteForeverNotePopup
        if np and np:IsShown() and np.box and np.box._hint then
            np.box._hint:SetText(L("Введите заметку о цели...", "Enter target note..."))
        end
        if NS.killersFrame and NS.killersFrame:IsShown() and NS.RefreshKillersUI then
            NS.RefreshKillersUI()
        end
        if UI.navList then UI.navList:SetActive(activeTab == "list", false) end
        if UI.navSettings then UI.navSettings:SetActive(activeTab == "settings", false) end
        if UI.navKillers then UI.navKillers:SetActive(false, false) end
        if UI.navImpExp then UI.navImpExp:SetActive(false, false) end
        if UI.navGuilds then UI.navGuilds:SetActive(false, false) end

        if UI.sbStatsTitle then UI.sbStatsTitle:SetText(L("СТАТИСТИКА", "STATISTICS")) end
        if UI.sbQuickTitle then UI.sbQuickTitle:SetText(L("БЫСТРЫЕ ДЕЙСТВИЯ", "QUICK ACTIONS")) end
        if UI.sbLangPill then UI.sbLangPill:SetText(string.upper(NS.GetLang())) end

        if UI.headerTitleFS then
            UI.headerTitleFS:SetText(activeTab == "settings" and L("Настройки", "Settings") or L("Список врагов", "Enemy List"))
        end
        if UI.headerSubFS then
            UI.headerSubFS:SetText(activeTab == "settings"
                and L("Настройки трекера, осмотра GS, табличек предупреждения и языка.", "Configure enemy tracking, GS inspect, alert plates and UI language.")
                or L("Личная книга PvP-врагов: авто-осмотр GS, статус, заметки и карта.", "Personal PvP death note: auto GS inspect, online status, notes and map."))
        end
        if closeBtn then closeBtn._tooltipText = L("Закрыть окно", "Close window") end

        if UI.searchBox and UI.searchBox._hint then
            UI.searchBox._hint:SetText(L("Поиск врагов...", "Search enemies..."))
        end
        if UI.addBox and UI.addBox._hint then
            UI.addBox._hint:SetText(L("Имя Фамилия...", "Player Name..."))
        end
        if UI.addBtn then UI.addBtn:SetPillText(L("+ Добавить", "+ Add"), true) end
        if UI.addTargetBtn then UI.addTargetBtn:SetPillText(L("<- Цель", "<- Target"), true) end
        if UI.scanBtn then UI.scanBtn:SetPillText(L("Проверить (/who)", "Scan (/who)"), true) end
        if UI.sortBtn then UI.sortBtn:SetPillText(GetSortLabel(sortMode), false) end
        UpdateGuildsBadge()

        for _, fk in ipairs(FILTER_ORDER) do
            if UI.filterTabs and UI.filterTabs[fk] then
                UI.filterTabs[fk]:SetActive(fk == filterMode, false)
            end
        end
        for _, sk in ipairs({ "all", "tracker", "alerts" }) do
            if UI.settingsTabs and UI.settingsTabs[sk] then
                UI.settingsTabs[sk]:SetActive(sk == settingsSubTab, false)
            end
        end

        if colHeaderFS.status then colHeaderFS.status:SetText(L("Статус", "Status")) end
        if colHeaderFS.name   then colHeaderFS.name:SetText(L("Игрок / Гильдия / Заметка", "Player / Guild / Note")) end
        if colHeaderFS.gs     then colHeaderFS.gs:SetText(L("Осм / Дист", "Insp / Dist")) end
        if colHeaderFS.zone   then colHeaderFS.zone:SetText(L("Локация / Коорд.", "Zone / Coords")) end
        if colHeaderFS.score  then colHeaderFS.score:SetText(L("Счёт", "Score")) end
        if colHeaderFS.act    then colHeaderFS.act:SetText(L("Действия", "Actions")) end

        if UI.footerHintTxt then
            UI.footerHintTxt:SetText(L(
                "Колёсико: прокрутка  |  ЛКМ: выделить  |  ПКМ: заметка  |  Осм: GS  |  Карта (+Shift: точка)",
                "Wheel: scroll  |  Click: select  |  Right-Click: note  |  Insp: GS  |  Map (+Shift: pin)"
            ))
        end
        if UI.footerResetPosBtn then UI.footerResetPosBtn:SetPillText(L("Сбросить", "Reset Pos"), false) end
        if UI.footerClearPinsBtn then UI.footerClearPinsBtn:SetPillText(L("Очист. метки", "Clear Pins"), false) end
        if UI.footerClearBtn then UI.footerClearBtn:SetPillText(L("Очистить...", "Clear All..."), false) end
        if UI.footerTestBtn then UI.footerTestBtn:SetPillText(L("Тест таблички", "Test Alert"), false) end
        if UI.footerCloseBtn then UI.footerCloseBtn:SetPillText(L("Закрыть", "Close"), false) end

        RefreshSettingsControls()
        if not applyingLoc then
            applyingLoc = true
            LayoutMainFrame()
            if mainFrame:IsShown() then
                RenderVisibleRows()
            end
            applyingLoc = false
        end
    end

    local function SelectTab(tabName)
        activeTab = tabName
        if not mainFrame then return end
        if tabName == "settings" then
            listPane:Hide()
            settingsPane:Show()
        else
            settingsPane:Hide()
            listPane:Show()
        end
        ApplyLocalization()
        if tabName ~= "settings" then
            RefreshUI()
        end
    end

    local function OpenUI(tabOverride)
        InitDB()
        if not mainFrame then
            local s = MyDeathNoteForeverDB.settings
            local ms = type(s.mainSize) == "table" and s.mainSize or { 960, 640 }
            local w0 = math.max(660, math.min(1600, SafeNum(ms[1]) or 960))
            local h0 = math.max(460, math.min(1024, SafeNum(ms[2]) or 640))

            mainFrame = CreateFrame("Frame", "MyDeathNoteForeverFrame", UIParent, BACKDROP_TEMPLATE)
            mainFrame:SetSize(w0, h0)
            local pt = s.point or { "CENTER", "UIParent", "CENTER", 0, 20 }
            mainFrame:SetPoint(pt[1], _G[pt[2]] or UIParent, pt[3], pt[4], pt[5])
            mainFrame:SetMovable(true)
            mainFrame:EnableMouse(true)
            mainFrame:SetClampedToScreen(true)
            if mainFrame.SetResizable then mainFrame:SetResizable(true) end
            if mainFrame.SetResizeBounds then
                pcall(mainFrame.SetResizeBounds, mainFrame, 660, 460, 1600, 1024)
            elseif mainFrame.SetMinResize then
                pcall(mainFrame.SetMinResize, mainFrame, 660, 460)
                if mainFrame.SetMaxResize then pcall(mainFrame.SetMaxResize, mainFrame, 1600, 1024) end
            end
            mainFrame:SetFrameStrata("DIALOG")
            -- Keep 4px rounded corners + opaque solid backing + clean EllesmereUI Forever background art
            Theme.ApplyGlassSkin(mainFrame, { bgAlpha = 1.00, noHeaderBar = true })
            if mainFrame.CreateTexture then
                local euiBg = mainFrame:CreateTexture(nil, "BACKGROUND", nil, 0)
                euiBg:SetAllPoints(mainFrame)
                euiBg:SetTexture(TEX.UI.foreverBg)
                UI.euiBgTex = euiBg
            end
            if type(_G.UISpecialFrames) == "table" then
                table.insert(_G.UISpecialFrames, "MyDeathNoteForeverFrame")
            end

            mainFrame:RegisterForDrag("LeftButton")
            mainFrame:SetScript("OnDragStart", mainFrame.StartMoving)
            mainFrame:SetScript("OnDragStop", function(self)
                self:StopMovingOrSizing()
                local p, _, rp, x, y = self:GetPoint()
                local sx, sy = SafeNum(x), SafeNum(y)
                if type(p) == "string" and type(rp) == "string" and sx and sy then
                    MyDeathNoteForeverDB.settings.point = { p, "UIParent", rp, sx, sy }
                end
            end)

            -- Left EllesmereUI Forever Sidebar
            local sb = CreateFrame("Frame", nil, mainFrame)
            UI.sidebar = sb

            local sbLogo = sb:CreateTexture(nil, "ARTWORK")
            sbLogo:SetSize(40, 40)
            sbLogo:SetPoint("TOPLEFT", sb, "TOPLEFT", 12, -12)
            sbLogo:SetTexture(TEX.UI.brandIcon or TEX.UI.logoBadge)
            sbLogo:SetTexCoord(0, 1, 0, 1)
            UI.sbBrandLogo = sbLogo

            local sbTitle1 = sb:CreateFontString(nil, "OVERLAY", "GameFontNormal")
            sbTitle1:SetPoint("TOPLEFT", sbLogo, "TOPRIGHT", 8, -2)
            Theme.ApplyFont(sbTitle1, "bold", 12)
            sbTitle1:SetText("|cffffffffMY DEATH NOTE|r")

            local sbTitle2 = sb:CreateFontString(nil, "OVERLAY", "GameFontNormal")
            sbTitle2:SetPoint("TOPLEFT", sbTitle1, "BOTTOMLEFT", 0, -2)
            Theme.ApplyFont(sbTitle2, "semibold", 11)
            sbTitle2:SetText("|cffdca77fFOREVER|r")

            UI.navList = BuildSidebarNavItem(sb, TEX.UI.list, "Список врагов", "Enemies", function() SelectTab("list") end)
            UI.navList:SetPoint("TOPLEFT", sb, "TOPLEFT", 10, -78)

            UI.navSettings = BuildSidebarNavItem(sb, TEX.UI.gear, "Настройки", "Settings", function() SelectTab("settings") end)
            UI.navSettings:SetPoint("TOPLEFT", UI.navList, "BOTTOMLEFT", 0, -2)

            UI.navKillers = BuildSidebarNavItem(sb, TEX.UI.clock, "20 убийц", "20 Killers", function()
                if NS.OpenKillersUI then NS.OpenKillersUI() end
            end)
            UI.navKillers:SetPoint("TOPLEFT", UI.navSettings, "BOTTOMLEFT", 0, -2)

            UI.navImpExp = BuildSidebarNavItem(sb, TEX.UI.book, "Имп / Эксп", "Imp / Exp", function()
                NS.OpenImportExportModal("export")
            end)
            UI.navImpExp:SetPoint("TOPLEFT", UI.navKillers, "BOTTOMLEFT", 0, -2)

            UI.navGuilds = BuildSidebarNavItem(sb, TEX.UI.guilds, "Гильдии (0)", "Guilds (0)", function()
                NS.OpenGuildsModal()
            end)
            UI.navGuilds:SetPoint("TOPLEFT", UI.navImpExp, "BOTTOMLEFT", 0, -2)
            UI.navButtons = { UI.navList, UI.navSettings, UI.navKillers, UI.navImpExp, UI.navGuilds }

            -- Sidebar Search Box (matching EUI "Search features...")
            UI.searchBox = Theme.CreateIconInput(sb, {
                name = "MyDeathNoteForeverSearchEditBox",
                icon = TEX.UI.filter,
                height = 26,
                placeholder = L("Поиск врагов...", "Search enemies..."),
                maxLetters = 48,
                hasClear = true,
                onClear = function()
                    searchQuery = ""; scrollOffset = 0; RefreshUI()
                end,
            })
            UI.searchBox:SetPoint("TOPLEFT", UI.navGuilds, "BOTTOMLEFT", 0, -10)
            UI.searchBox:HookScript("OnTextChanged", function(self)
                searchQuery = self:GetText() or ""
                scrollOffset = 0
                if searchQuery ~= "" and activeTab ~= "list" then
                    SelectTab("list")
                else
                    RefreshUI()
                end
            end)

            -- Centered Adaptive 2x Large Sidebar Stats Card
            local statsCard = CreateFrame("Frame", nil, sb, BACKDROP_TEMPLATE)
            statsCard:SetSize(198, 220)
            statsCard:SetPoint("TOP", sb, "TOP", 0, -280)
            Theme.ApplyWellSkin(statsCard)
            UI.sbStatsCard = statsCard

            local stHdr = statsCard:CreateFontString(nil, "OVERLAY")
            stHdr:SetPoint("TOP", statsCard, "TOP", 0, -8)
            stHdr:SetJustifyH("CENTER")
            Theme.ApplyFont(stHdr, "bold", 17)
            stHdr:SetTextColor(1, 1, 1, 0.72)
            UI.sbStatsTitle = stHdr

            local stDiv = Theme.CreateDivider(statsCard, 0.85)
            stDiv:SetPoint("TOPLEFT", 12, -32)
            stDiv:SetPoint("TOPRIGHT", -12, -32)
            UI.sbStatsDiv = stDiv

            UI.sbStatRows = {}
            local function AddStatRow(idx)
                local sr = CreateFrame("Frame", nil, statsCard)
                sr:SetHeight(32)
                local bg = sr:CreateTexture(nil, "BACKGROUND")
                bg:SetAllPoints()
                SetSolidColor(bg, 1, 1, 1, (idx % 2 == 0) and 0.035 or 0.0)
                sr._bg = bg

                local lbl = sr:CreateFontString(nil, "OVERLAY")
                lbl:SetPoint("TOPLEFT", sr, "TOPLEFT", 8, 0)
                lbl:SetPoint("BOTTOMLEFT", sr, "BOTTOMLEFT", 8, 0)
                lbl:SetJustifyH("LEFT")
                if lbl.SetJustifyV then lbl:SetJustifyV("MIDDLE") end
                if lbl.SetWordWrap then lbl:SetWordWrap(false) end
                Theme.ApplyFont(lbl, "semibold", 16)
                lbl:SetTextColor(1, 1, 1, 0.78)
                sr.lbl = lbl

                local val = sr:CreateFontString(nil, "OVERLAY")
                val:SetPoint("TOPRIGHT", sr, "TOPRIGHT", -8, 0)
                val:SetPoint("BOTTOMRIGHT", sr, "BOTTOMRIGHT", -8, 0)
                val:SetJustifyH("RIGHT")
                if val.SetJustifyV then val:SetJustifyV("MIDDLE") end
                if val.SetWordWrap then val:SetWordWrap(false) end
                Theme.ApplyFont(val, "bold", 19)
                sr.val = val

                UI.sbStatRows[idx] = sr
                return sr
            end
            UI.sbStatTargets = AddStatRow(1)
            UI.sbStatTracked = AddStatRow(2)
            UI.sbStatOnline  = AddStatRow(3)
            UI.sbStatDeaths  = AddStatRow(4)
            UI.sbStatGuilds  = AddStatRow(5)

            -- Sidebar Bottom Version & Quick Language Badge
            local verFS = sb:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
            verFS:SetPoint("BOTTOMLEFT", sb, "BOTTOMLEFT", 14, 12)
            Theme.ApplyFont(verFS, "regular", 10)
            verFS:SetTextColor(1, 1, 1, 0.42)
            verFS:SetText("v1.0.3 Forever")

            local lQuick = CreateFrame("Button", nil, sb)
            lQuick:SetSize(34, 18)
            lQuick:SetPoint("BOTTOMRIGHT", sb, "BOTTOMRIGHT", -12, 10)
            Theme.ApplyBackdrop(lQuick, 0.90, 1, 1, 1, 0.22, 0.09, 0.08, 0.07, 4)
            local lQuickFS = lQuick:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
            lQuickFS:SetPoint("CENTER", 0, 0)
            Theme.ApplyFont(lQuickFS, "bold", 9.5)
            lQuickFS:SetTextColor(P.amberAccent[1], P.amberAccent[2], P.amberAccent[3], 1)
            UI.sbLangPill = lQuickFS
            lQuick:SetScript("OnClick", function()
                local nextL = (NS.GetLang() == "ru") and "en" or "ru"
                MyDeathNoteForeverDB.settings.language = nextL
                NotifyDataChanged("all")
            end)

            -- Right Header Bar
            local hdrBar = CreateFrame("Frame", nil, mainFrame)
            UI.headerBar = hdrBar

            UI.headerTitleFS = hdrBar:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
            UI.headerTitleFS:SetPoint("TOPLEFT", hdrBar, "TOPLEFT", 14, -14)
            Theme.ApplyFont(UI.headerTitleFS, "regular", 21)
            UI.headerTitleFS:SetTextColor(1, 1, 1, 1)

            UI.headerSubFS = hdrBar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            UI.headerSubFS:SetPoint("TOPLEFT", UI.headerTitleFS, "BOTTOMLEFT", 0, -3)
            UI.headerSubFS:SetPoint("RIGHT", hdrBar, "RIGHT", -56, 0)
            UI.headerSubFS:SetJustifyH("LEFT")
            Theme.ApplyFont(UI.headerSubFS, "regular", 11)
            UI.headerSubFS:SetTextColor(1, 1, 1, 0.53)

            closeBtn = Theme.CreateCloseBtn(mainFrame, 24, function() mainFrame:Hide() end, function() return L("Закрыть окно", "Close window") end)

            -- Bottom Footer Strip
            local fBar = CreateFrame("Frame", nil, mainFrame)
            UI.footerBar = fBar

            local infoIco = fBar:CreateTexture(nil, "ARTWORK")
            infoIco:SetSize(13, 13); infoIco:SetPoint("LEFT", fBar, "LEFT", 0, 0)
            infoIco:SetTexture(TEX.UI.info)
            if infoIco.SetVertexColor then infoIco:SetVertexColor(1, 1, 1, 0.50) end

            UI.footerHintTxt = fBar:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
            UI.footerHintTxt:SetPoint("LEFT", infoIco, "RIGHT", 6, 0)
            UI.footerHintTxt:SetPoint("RIGHT", fBar, "RIGHT", -220, 0)
            UI.footerHintTxt:SetJustifyH("LEFT")
            if UI.footerHintTxt.SetWordWrap then UI.footerHintTxt:SetWordWrap(false) end
            Theme.ApplyFont(UI.footerHintTxt, "regular", 10)
            UI.footerHintTxt:SetTextColor(1, 1, 1, 0.50)

            UI.footerCloseBtn = Theme.CreatePillBtn(fBar, {
                width = 92, height = 24, variant = "slate", text = L("Закрыть", "Close"), fontSize = 11
            }, function() mainFrame:Hide() end)

            UI.footerTestBtn = Theme.CreatePillBtn(fBar, {
                width = 110, height = 24, variant = "bronze", text = L("Тест таблички", "Test Alert"), fontSize = 11
            }, function() if NS.ShowTestAlert then NS.ShowTestAlert("killer") end end)

            UI.footerClearBtn = Theme.CreatePillBtn(fBar, {
                width = 96, height = 24, variant = "crimson", text = L("Очистить...", "Clear All..."), fontSize = 11
            }, function() NS.OpenClearConfirmModal() end)

            UI.footerClearPinsBtn = Theme.CreatePillBtn(fBar, {
                width = 104, height = 24, variant = "slate", text = L("Очист. метки", "Clear Pins"), fontSize = 11
            }, function() if NS.ClearMapMarkers then NS.ClearMapMarkers(false) end end)

            UI.footerResetPosBtn = Theme.CreatePillBtn(fBar, {
                width = 96, height = 24, variant = "slate", text = L("Сбросить", "Reset Pos"), fontSize = 11
            }, function()
                if _G.MyDeathNoteForeverAPI and _G.MyDeathNoteForeverAPI.ResetPositions then
                    _G.MyDeathNoteForeverAPI.ResetPositions()
                end
                PrintMsg(L("Позиции и размеры всех окон и таблички сброшены.", "All window and alert plate positions have been reset."))
            end)

            BuildListTab(mainFrame)
            BuildSettingsTab(mainFrame)
            ApplyLocalization()

            Theme.CreateResizeGrip(mainFrame, function()
                local cw = SafeNum(mainFrame:GetWidth()) or 960
                local ch = SafeNum(mainFrame:GetHeight()) or 640
                MyDeathNoteForeverDB.settings.mainSize = {
                    math.floor(math.max(660, math.min(1600, cw)) + 0.5),
                    math.floor(math.max(460, math.min(1024, ch)) + 0.5),
                }
                LayoutMainFrame()
            end)

            mainFrame:SetScript("OnSizeChanged", function() LayoutMainFrame() end)
            mainFrame:SetScript("OnShow", function() SelectTab(activeTab) end)
            mainFrame:Hide()

            NS.mainFrame = mainFrame
            NS.MAIN_ROW_HEIGHT = ROW_HEIGHT
            NS.ApplyLocalization = ApplyLocalization
        end

        if tabOverride then
            activeTab = tabOverride
            if not mainFrame:IsShown() then mainFrame:Show() else SelectTab(tabOverride) end
            if mainFrame.Raise then pcall(mainFrame.Raise, mainFrame) end
        elseif mainFrame:IsShown() then
            mainFrame:Hide()
        else
            mainFrame:Show()
            if mainFrame.Raise then pcall(mainFrame.Raise, mainFrame) end
        end
    end
    NS.OpenUI = OpenUI
end
