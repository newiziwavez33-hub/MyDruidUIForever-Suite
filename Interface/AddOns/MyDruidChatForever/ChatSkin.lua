local _, MDC = ...

local Theme = MDC.Theme
local copyFrame, copyEditBox
local chatChrome = {}

local SHORT_CHANNELS = {
    { "%[Гильдия%]",        "[Г]" },
    { "%[Офицер%]",         "[О]" },
    { "%[Группа%]",         "[Гр]" },
    { "%[Лидер группы%]",   "[ЛГ]" },
    { "%[Рейд%]",           "[Р]" },
    { "%[Лидер рейда%]",    "[ЛР]" },
    { "%[Объявление рейду%]", "[ОР]" },
    { "%[Поле боя%]",       "[ПБ]" },
    { "%[Подземелье%]",     "[П]" },
    { "%[Guild%]",          "[G]" },
    { "%[Party%]",          "[P]" },
    { "%[Raid%]",           "[R]" },
    { "%[Instance%]",       "[I]" },
}

local function IsSecretVal(v)
    return _G.issecretvalue and _G.issecretvalue(v) or false
end

local function StripTexturesAndButtons(cf, name)
    for _, suf in ipairs({
        "ButtonFrame", "EditBoxLeft", "EditBoxMid", "EditBoxRight",
        "Background", "TopLeftTexture", "TopRightTexture",
        "BottomLeftTexture", "BottomRightTexture",
        "TopTexture", "BottomTexture", "LeftTexture", "RightTexture",
    }) do
        local obj = _G[name .. suf]
        if obj and obj.SetAlpha then pcall(obj.SetAlpha, obj, 0) end
        if obj and obj.Hide then pcall(obj.Hide, obj) end
    end
    if cf.buttonFrame and cf.buttonFrame.Hide then pcall(cf.buttonFrame.Hide, cf.buttonFrame) end
end

function MDC.OpenCopyWindow(prefillText)
    if not copyFrame then
        local f = CreateFrame("Frame", "MyDruidChatForeverCopyFrame", UIParent, Theme.BACKDROP_TEMPLATE)
        f:SetSize(520, 340)
        f:SetPoint("CENTER", UIParent, "CENTER", 0, 20)
        f:SetFrameStrata("DIALOG")
        f:SetClampedToScreen(true)
        f:SetMovable(true)
        f:EnableMouse(true)
        f:RegisterForDrag("LeftButton")
        f:SetScript("OnDragStart", f.StartMoving)
        f:SetScript("OnDragStop", f.StopMovingOrSizing)
        Theme.ApplyGlassSkin(f)
        if type(_G.UISpecialFrames) == "table" then
            table.insert(_G.UISpecialFrames, "MyDruidChatForeverCopyFrame")
        end

        local title = f:CreateFontString(nil, "OVERLAY")
        Theme.ApplyFont(title, "bold", 13.5)
        title:SetPoint("TOPLEFT", 16, -12)
        title:SetText("КОПИРОВАНИЕ ЧАТА / ССЫЛКИ (Ctrl+C)")
        title:SetTextColor(0.863, 0.655, 0.498, 1)
        f._title = title

        local closeBtn = Theme.CreateCloseBtn(f, 22, function() f:Hide() end)
        closeBtn:SetPoint("TOPRIGHT", -10, -10)

        local well = CreateFrame("Frame", nil, f, Theme.BACKDROP_TEMPLATE)
        well:SetPoint("TOPLEFT", 12, -40)
        well:SetPoint("BOTTOMRIGHT", -12, 12)
        Theme.ApplyWellSkin(well)
        f._well = well

        local eb = CreateFrame("EditBox", nil, well)
        eb:SetPoint("TOPLEFT", 8, -8)
        eb:SetPoint("BOTTOMRIGHT", -8, 8)
        eb:SetMultiLine(true)
        eb:SetAutoFocus(true)
        Theme.ApplyFont(eb, "regular", 12)
        eb:SetTextColor(0.95, 0.97, 0.99, 1)
        eb:SetScript("OnEscapePressed", function() f:Hide() end)

        copyFrame = f
        copyEditBox = eb
    end

    local txt = prefillText
    if not txt and _G.ChatFrame1 and _G.ChatFrame1.GetNumMessages and _G.ChatFrame1.GetMessageInfo then
        local lines = {}
        local n = _G.ChatFrame1:GetNumMessages() or 0
        local start = math.max(1, n - 45)
        for i = start, n do
            local ok, msg = pcall(_G.ChatFrame1.GetMessageInfo, _G.ChatFrame1, i)
            if ok and type(msg) == "string" and not IsSecretVal(msg) then
                local clean = msg:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|H.-|h(.-)|h", "%1"):gsub("|T.-|t", "")
                table.insert(lines, clean)
            end
        end
        txt = table.concat(lines, "\n")
    end

    copyEditBox:SetText(txt or "")
    copyFrame:Show()
    if copyEditBox.HighlightText then pcall(copyEditBox.HighlightText, copyEditBox) end
    if copyEditBox.SetFocus then pcall(copyEditBox.SetFocus, copyEditBox) end
end

local function FormatChatLine(text)
    if type(text) ~= "string" or IsSecretVal(text) then return text end
    local db = MDC.InitDB()
    local out = text

    if db.shortChannels ~= false then
        for _, pair in ipairs(SHORT_CHANNELS) do
            out = out:gsub(pair[1], pair[2])
        end
    end

    if db.detectUrls ~= false then
        out = out:gsub("(%f[%w]https?://[%w%.%-_~:/%?#@!$&'%(%)%*%+,;=%%]+)", "|cff55b8ff|Hurl:%1|h[%1]|h|r")
        out = out:gsub("(%f[%w]www%.[%w%.%-_~:/%?#@!$&'%(%)%*%+,;=%%]+)", "|cff55b8ff|Hurl:https://%1|h[%1]|h|r")
    end

    if db.showTimestamps ~= false and date and not out:find("^%[%d%d:%d%d%]") then
        out = "|cff7b879c[" .. date("%H:%M") .. "]|r " .. out
    end
    return out
end

local function HookUrlClicks()
    if _G.ChatFrame_OnHyperlinkShow and not MDC._urlHooked then
        MDC._urlHooked = true
        hooksecurefunc("ChatFrame_OnHyperlinkShow", function(_, link)
            if type(link) == "string" and link:sub(1, 4) == "url:" then
                MDC.OpenCopyWindow(link:sub(5))
            end
        end)
    end
end

local function SkinSingleChatFrame(idx)
    local name = "ChatFrame" .. tostring(idx)
    local cf = _G[name]
    if not cf then return end
    local db = MDC.InitDB()

    StripTexturesAndButtons(cf, name)

    if cf.SetFont then
        local flags = db.fontOutline and "OUTLINE" or ""
        local sz = math.max(10, math.min(22, db.fontSize or 13))
        pcall(cf.SetFont, cf, MDC.MEDIA.fontMed, sz, flags)
    end
    if cf.SetFading then pcall(cf.SetFading, cf, true) end
    if cf.SetTimeVisible then pcall(cf.SetTimeVisible, cf, 45) end
    if cf.EnableMouseWheel then pcall(cf.EnableMouseWheel, cf, true) end

    if not cf._mdcWheelHooked and cf.SetScript then
        cf._mdcWheelHooked = true
        cf:SetScript("OnMouseWheel", function(self, delta)
            if IsShiftKeyDown and IsShiftKeyDown() then
                if delta > 0 and self.ScrollToTop then self:ScrollToTop()
                elseif delta < 0 and self.ScrollToBottom then self:ScrollToBottom() end
            elseif IsControlKeyDown and IsControlKeyDown() then
                for _ = 1, 6 do
                    if delta > 0 and self.ScrollUp then self:ScrollUp()
                    elseif delta < 0 and self.ScrollDown then self:ScrollDown() end
                end
            else
                for _ = 1, 3 do
                    if delta > 0 and self.ScrollUp then self:ScrollUp()
                    elseif delta < 0 and self.ScrollDown then self:ScrollDown() end
                end
            end
        end)
    end

    if idx == 1 and not cf._mdcSizeHooked and cf.HookScript then
        cf._mdcSizeHooked = true
        cf:HookScript("OnSizeChanged", function(self)
            local h = chatChrome[1]
            -- Рамка чата — защищённый фрейм: во время боя любая правка
            -- якорей может дать «Interface action failed because of an AddOn».
            if not h or not self.GetPoint then return end
            if InCombatLockdown and InCombatLockdown() then return end
            h:ClearAllPoints()
            h:SetPoint("TOPLEFT", self, "TOPLEFT", -8, 26)
            h:SetPoint("BOTTOMRIGHT", self, "BOTTOMRIGHT", 8, -8)
        end)
    end

    if not cf._mdcAddMsgHooked and cf.AddMessage then
        cf._mdcAddMsgHooked = true
        local origAdd = cf.AddMessage
        cf.AddMessage = function(self, text, ...)
            return origAdd(self, FormatChatLine(text), ...)
        end
    end

    -- Backdrop + Druid branches/claws crown + drag/resize on ChatFrame1
    if idx == 1 and not chatChrome[idx] then
        if cf.SetMovable then cf:SetMovable(true) end
        if cf.SetResizable then pcall(cf.SetResizable, cf, true) end
        if cf.SetClampedToScreen then cf:SetClampedToScreen(true) end
        if cf.SetResizeBounds then
            pcall(cf.SetResizeBounds, cf, 260, 120, 820, 620)
        elseif cf.SetMinResize and cf.SetMaxResize then
            pcall(cf.SetMinResize, cf, 260, 120)
            pcall(cf.SetMaxResize, cf, 820, 620)
        end

        local holder = CreateFrame("Frame", "MyDruidChatForeverHolder", cf, Theme.BACKDROP_TEMPLATE)
        holder:SetPoint("TOPLEFT", cf, "TOPLEFT", -8, 26)
        holder:SetPoint("BOTTOMRIGHT", cf, "BOTTOMRIGHT", 8, -8)
        holder:SetFrameStrata("LOW")
        if holder.SetFrameLevel and cf.GetFrameLevel then
            holder:SetFrameLevel(math.max(1, (cf:GetFrameLevel() or 2) - 1))
        end

        local dLeft = holder:CreateTexture(nil, "BORDER")
        dLeft:SetPoint("TOPLEFT", holder, "TOPLEFT", -18, 10)
        dLeft:SetSize(44, 30)
        dLeft:SetTexture(MDC.MEDIA.druidLeft)
        holder._druidLeft = dLeft

        local dRight = holder:CreateTexture(nil, "BORDER")
        dRight:SetPoint("TOPRIGHT", holder, "TOPRIGHT", 18, 10)
        dRight:SetSize(44, 30)
        dRight:SetTexture(MDC.MEDIA.druidRight)
        holder._druidRight = dRight

        local dMid = holder:CreateTexture(nil, "BORDER")
        dMid:SetPoint("TOPLEFT", dLeft, "TOPRIGHT", 0, 0)
        dMid:SetPoint("TOPRIGHT", dRight, "TOPLEFT", 0, 0)
        dMid:SetHeight(30)
        dMid:SetTexture(MDC.MEDIA.druidMid)
        holder._druidMid = dMid

        -- Top drag handle bar across holder header
        local dragBar = CreateFrame("Frame", nil, holder)
        dragBar:SetHeight(24)
        dragBar:SetPoint("TOPLEFT", holder, "TOPLEFT", 0, 0)
        dragBar:SetPoint("TOPRIGHT", holder, "TOPRIGHT", -84, 0)
        dragBar:EnableMouse(true)
        dragBar:RegisterForDrag("LeftButton")
        dragBar:SetScript("OnDragStart", function()
            local db = MDC.InitDB()
            if db.locked == true or (InCombatLockdown and InCombatLockdown()) then return end
            if cf._mdcDragging then return end
            cf._mdcDragging = true
            if cf.StartMoving then pcall(cf.StartMoving, cf) end
        end)
        dragBar:SetScript("OnDragStop", function()
            if not cf._mdcDragging then return end
            cf._mdcDragging = false
            if cf.StopMovingOrSizing then cf:StopMovingOrSizing() end
            local p, _, rp, x, y = cf:GetPoint()
            if type(p) == "string" and type(rp) == "string" then
                MDC.InitDB().chatPoint = { p, "UIParent", rp, math.floor((x or 0) + 0.5), math.floor((y or 0) + 0.5) }
            end
        end)
        holder._dragBar = dragBar

        -- Resize grip at bottom-right
        local grip = CreateFrame("Button", nil, holder)
        grip:SetSize(16, 16)
        grip:SetPoint("BOTTOMRIGHT", holder, "BOTTOMRIGHT", -2, 2)
        local gTex = grip:CreateTexture(nil, "OVERLAY")
        gTex:SetAllPoints()
        gTex:SetTexture(MDC.MEDIA.resize or Theme.TEX_WHITE)
        gTex:SetVertexColor(0.863, 0.655, 0.498, 0.80)
        holder._gripTex = gTex
        grip:SetScript("OnMouseDown", function()
            if MDC.InitDB().locked ~= true and not (InCombatLockdown and InCombatLockdown()) and cf.StartSizing then
                cf._mdcSizing = true
                cf:StartSizing("BOTTOMRIGHT")
            end
        end)
        grip:SetScript("OnMouseUp", function()
            if not cf._mdcSizing then return end
            cf._mdcSizing = false
            if cf.StopMovingOrSizing then cf:StopMovingOrSizing() end
            if cf.GetWidth and cf.GetHeight then
                local d = MDC.InitDB()
                d.chatSize = { math.floor((cf:GetWidth() or 420) + 0.5), math.floor((cf:GetHeight() or 190) + 0.5) }
                if d.chatSize and _G.FCF_SavePositionAndDimensions then
                    pcall(_G.FCF_SavePositionAndDimensions, cf)
                end
            end
        end)
        holder._grip = grip

        local copyBtn = Theme.CreatePillBtn(holder, { width = 54, height = 18, text = "Копир.", variant = "bronze", fontSize = 9.5 }, function()
            MDC.OpenCopyWindow()
        end)
        copyBtn:SetPoint("TOPRIGHT", holder, "TOPRIGHT", -26, -4)
        holder._copyBtn = copyBtn

        local cfgBtn = Theme.CreatePillBtn(holder, { width = 20, height = 18, text = "", variant = "slate", fontSize = 9.5 }, function()
            if MDC.ToggleSettings then MDC.ToggleSettings() end
        end)
        cfgBtn:SetPoint("TOPRIGHT", holder, "TOPRIGHT", -4, -4)
        local cfgIc = cfgBtn:CreateTexture(nil, "ARTWORK")
        cfgIc:SetSize(11, 11)
        cfgIc:SetPoint("CENTER")
        cfgIc:SetTexture(MDC.MEDIA.settings)
        cfgIc:SetVertexColor(0.863, 0.655, 0.498, 1)
        holder._cfgBtn = cfgBtn
        holder._cfgIc = cfgIc

        chatChrome[idx] = holder
        MDC.mainHolder = holder
    end

    local eb = _G[name .. "EditBox"]
    if eb then
        StripTexturesAndButtons(eb, name .. "EditBox")
        if eb.SetFont then
            pcall(eb.SetFont, eb, MDC.MEDIA.fontMed, math.max(11, (db.fontSize or 13)), "")
        end
        if idx == 1 and not eb._mdcBg then
            local ebg = CreateFrame("Frame", nil, eb, Theme.BACKDROP_TEMPLATE)
            ebg:SetPoint("TOPLEFT", eb, "TOPLEFT", 0, 0)
            ebg:SetPoint("BOTTOMRIGHT", eb, "BOTTOMRIGHT", 0, 0)
            if ebg.SetFrameLevel and eb.GetFrameLevel then
                ebg:SetFrameLevel(math.max(1, (eb:GetFrameLevel() or 2) - 1))
            end
            eb._mdcBg = ebg
        end
        if eb.ClearAllPoints and eb.SetPoint and chatChrome[1] and idx == 1 then
            eb:ClearAllPoints()
            eb:SetPoint("TOPLEFT", chatChrome[1], "BOTTOMLEFT", 0, -4)
            eb:SetPoint("TOPRIGHT", chatChrome[1], "BOTTOMRIGHT", 0, -4)
            if eb.SetHeight then eb:SetHeight(24) end
        end
        if eb.SetAltArrowKeyMode then pcall(eb.SetAltArrowKeyMode, eb, false) end
    end
end

function MDC.RefreshChat()
    local db = MDC.InitDB()
    local preset = (Theme.PRESETS and Theme.PRESETS[db.themePreset or "feral_cat"]) or Theme.PRESETS.feral_cat
    local bg, edge = preset.bg, preset.edge

    if db.hideBlizzardButtons ~= false then
        for _, btnName in ipairs({ "ChatFrameMenuButton", "ChatFrameChannelButton", "QuickJoinToastButton" }) do
            local b = _G[btnName]
            if b and b.Hide then pcall(b.Hide, b) end
        end
    end

    if C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.DisableAddOn then
        local ok, loaded = pcall(C_AddOns.IsAddOnLoaded, "EllesmereUIChat")
        if ok and loaded then
            pcall(C_AddOns.DisableAddOn, "EllesmereUIChat")
            pcall(C_AddOns.SaveAddOns)
        end
    end

    for i = 1, 10 do
        SkinSingleChatFrame(i)
    end

    local h = chatChrome[1]
    local acc = preset.accent or edge
    if h then
        if db.enabled == false then
            h:Hide()
        else
            h:Show()
            local cf1 = _G.ChatFrame1
            if cf1 and not (InCombatLockdown and InCombatLockdown()) then
                if db.locked == true and _G.FCF_SetLocked then
                    pcall(_G.FCF_SetLocked, cf1, true)
                elseif db.locked ~= true and _G.FCF_SetLocked then
                    pcall(_G.FCF_SetLocked, cf1, false)
                end
                if type(db.chatSize) == "table" and tonumber(db.chatSize[1]) and tonumber(db.chatSize[2]) and cf1.SetSize then
                    cf1:SetSize(db.chatSize[1], db.chatSize[2])
                end
                if type(db.chatPoint) == "table" and type(db.chatPoint[1]) == "string" and cf1.ClearAllPoints and cf1.SetPoint then
                    cf1:ClearAllPoints()
                    cf1:SetPoint(db.chatPoint[1], _G[db.chatPoint[2]] or UIParent, db.chatPoint[3] or db.chatPoint[1], db.chatPoint[4] or 0, db.chatPoint[5] or 0)
                    if cf1.SetUserPlaced then pcall(cf1.SetUserPlaced, cf1, false) end
                    cf1._mdcApplied = true
                end
            end
            if h._grip then
                if db.locked == true then h._grip:Hide() else h._grip:Show() end
            end
            if h._gripTex then
                h._gripTex:SetVertexColor(edge[1], edge[2], edge[3], 0.85)
            end
            if h._dragBar then
                if db.locked == true then h._dragBar:EnableMouse(false) else h._dragBar:EnableMouse(true) end
            end
            Theme.ApplyBackdrop(h, bg[1], bg[2], bg[3], db.bgAlpha or 0.76, edge[1], edge[2], edge[3], 0.72, 1)
            if h._druidLeft and h._druidMid and h._druidRight then
                local r, g, b = 0.35 + edge[1] * 0.65, 0.35 + edge[2] * 0.65, 0.35 + edge[3] * 0.65
                h._druidLeft:SetVertexColor(r, g, b, 0.98)
                h._druidMid:SetVertexColor(r, g, b, 0.98)
                h._druidRight:SetVertexColor(r, g, b, 0.98)
            end
            if h._copyBtn then
                Theme.ApplyBackdrop(h._copyBtn, bg[1] * 1.4, bg[2] * 1.4, bg[3] * 1.4, 0.94, edge[1], edge[2], edge[3], 0.78, 1)
                if h._copyBtn.label then h._copyBtn.label:SetTextColor(acc[1], acc[2], acc[3], 1) end
            end
            if h._cfgBtn then
                Theme.ApplyBackdrop(h._cfgBtn, bg[1] * 1.4, bg[2] * 1.4, bg[3] * 1.4, 0.94, edge[1], edge[2], edge[3], 0.65, 1)
            end
            if h._cfgIc then
                h._cfgIc:SetVertexColor(acc[1], acc[2], acc[3], 1)
            end
        end
    end

    local eb1 = _G.ChatFrame1EditBox
    if eb1 then
        local ebTarget = eb1._mdcBg or (eb1.SetBackdrop and eb1) or nil
        if ebTarget then
            Theme.ApplyBackdrop(ebTarget, bg[1], bg[2], bg[3], 0.92, edge[1], edge[2], edge[3], 0.82, 1)
        end
    end
    if copyFrame then
        Theme.ApplyBackdrop(copyFrame, bg[1], bg[2], bg[3], 0.98, edge[1], edge[2], edge[3], 0.65, 1)
        if copyFrame._title then copyFrame._title:SetTextColor(acc[1], acc[2], acc[3], 1) end
        if copyFrame._well then Theme.ApplyBackdrop(copyFrame._well, bg[1] * 0.7, bg[2] * 0.7, bg[3] * 0.7, 0.96, edge[1], edge[2], edge[3], 0.35, 1) end
    end
end

function MDC.InitChatSkin()
    HookUrlClicks()
    MDC.RefreshChat()
end
