local _, ns = ...
local MDM = type(ns) == "table" and ns.MDM or nil
if not MDM or not MDM._ufCtx then return end
local ctx               = MDM._ufCtx
local InitDB            = ctx.InitDB
local GetActiveSkin     = ctx.GetActiveSkin
local ApplyBarFiraFont  = ctx.ApplyBarFiraFont
local SafeNum           = ctx.SafeNum
local SafeStr           = ctx.SafeStr
local SafeBool          = ctx.SafeBool
local IsSecret          = ctx.IsSecret
local TEX_WHITE         = ctx.TEX_WHITE
local TEX_CAT_FALLBACK  = ctx.TEX_CAT_FALLBACK
local BACKDROP_TEMPLATE = ctx.BACKDROP_TEMPLATE
local LDW_UI            = ctx.LDW_UI
local DEFAULT_DB        = ctx.DEFAULT_DB
local LDWTheme          = ctx.LDWTheme
local PANEL_SKINS       = ctx.PANEL_SKINS
local PrintMsg          = ctx.PrintMsg

-- ============================================================================
-- Druid Wood & Bronze UnitFrames (Player & Target / Enemy Portrait Frames)
-- ============================================================================
do
    local SECURE_UF_TEMPLATE = BACKDROP_TEMPLATE and ("SecureUnitButtonTemplate," .. BACKDROP_TEMPLATE) or "SecureUnitButtonTemplate"
    local hiddenUFHost = CreateFrame("Frame", "LookDruWarHiddenUFHost", UIParent)
    hiddenUFHost:Hide()
    local suppressedOrigins = {}
    local ufSettingsFrame

    local UF_SKIN_ORDER = {
        "auto", "feral_cat", "emerald_dream", "moon_guardian", "sunwalker_grove", "nordrassil_bark",
    }
    local UF_SKINS = {
        auto = {
            id = "auto",
            name = "Как скин панели",
            desc = "Синхронизация с выбранной темой макро-панели",
            barEdge = { 0.863, 0.655, 0.498, 0.92 },
        },
        sunwalker_grove = {
            id         = "sunwalker_grove",
            name       = "Золотая Роща",
            desc       = "Красное дерево, античная бронза и осенние золотые листья",
            ufBodyTex  = LDW_UI.skinSunwalkerUFBody,
            ufRingTex  = LDW_UI.skinSunwalkerUFRing,
            ufEliteTex = LDW_UI.skinSunwalkerUFElite,
            trayTex    = LDW_UI.skinSunwalkerTray,
            barEdge    = { 0.92, 0.62, 0.24, 0.95 },
        },
        nordrassil_bark = {
            id         = "nordrassil_bark",
            name       = "Кора Нордрассила",
            desc       = "Древний ясень, мифриловый кант и бирюзовые светлячки",
            ufBodyTex  = LDW_UI.skinNordrassilUFBody,
            ufRingTex  = LDW_UI.skinNordrassilUFRing,
            ufEliteTex = LDW_UI.skinNordrassilUFElite,
            trayTex    = LDW_UI.skinNordrassilTray,
            barEdge    = { 0.52, 0.82, 0.78, 0.95 },
        },
    }

    local function GetActiveUFSkin()
        local db = InitDB()
        local choice = db.ufSkin or "auto"
        if choice == "auto" then
            return GetActiveSkin()
        end
        if UF_SKINS[choice] and UF_SKINS[choice].ufBodyTex then
            return UF_SKINS[choice]
        end
        if PANEL_SKINS and PANEL_SKINS[choice] then
            return PANEL_SKINS[choice]
        end
        return GetActiveSkin()
    end

    MDM.GetUFSkins = function()
        return UF_SKINS, UF_SKIN_ORDER
    end

    local function FormatCompactVal(v)
        local n = SafeNum(v)
        if not n then return nil end
        if n >= 1000000 then
            return string.format("%.2fM", n / 1000000)
        elseif n >= 10000 then
            return string.format("%.1fk", n / 1000)
        end
        return tostring(math.floor(n + 0.5))
    end

    local function GetPowerBarRGB(tok, pNum)
        if tok == "ENERGY" or pNum == 3 then
            return 0.98, 0.78, 0.16
        elseif tok == "RAGE" or pNum == 1 then
            return 0.86, 0.20, 0.22
        elseif tok == "FOCUS" or pNum == 2 then
            return 0.96, 0.54, 0.18
        elseif tok == "RUNIC_POWER" or pNum == 6 then
            return 0.12, 0.78, 0.94
        elseif tok == "MANA" or pNum == 0 then
            return 0.16, 0.52, 0.96
        end
        local info = PowerBarColor and (PowerBarColor[tok] or PowerBarColor[pNum])
        if type(info) == "table" and info.r and info.g and info.b then
            return SafeNum(info.r) or 0.16, SafeNum(info.g) or 0.52, SafeNum(info.b) or 0.96
        end
        return 0.16, 0.52, 0.96
    end

    local function SuppressExternalFrame(frameObj, hideIt)
        if not frameObj or type(frameObj) ~= "table" then return end
        if InCombatLockdown and InCombatLockdown() then return end
        if hideIt then
            if not suppressedOrigins[frameObj] then
                suppressedOrigins[frameObj] = {
                    wasShown = (frameObj.IsShown and SafeBool(frameObj:IsShown()) == true) or false,
                }
            end
            if not frameObj._ldwSuppressHooked and frameObj.HookScript then
                frameObj._ldwSuppressHooked = true
                pcall(frameObj.HookScript, frameObj, "OnShow", function(self)
                    local db = InitDB()
                    if db.showUnitFrames ~= false and not (InCombatLockdown and InCombatLockdown()) then
                        if self.SetAlpha then self:SetAlpha(0) end
                        if self.EnableMouse then pcall(self.EnableMouse, self, false) end
                        if self.Hide then self:Hide() end
                    end
                end)
            end
            if frameObj.SetAlpha then frameObj:SetAlpha(0) end
            if frameObj.EnableMouse then pcall(frameObj.EnableMouse, frameObj, false) end
            if frameObj.Hide then frameObj:Hide() end
        elseif suppressedOrigins[frameObj] then
            if frameObj.SetAlpha then frameObj:SetAlpha(1) end
            if frameObj.EnableMouse then pcall(frameObj.EnableMouse, frameObj, true) end
            if frameObj.Show and suppressedOrigins[frameObj].wasShown then
                frameObj:Show()
            end
            suppressedOrigins[frameObj] = nil
        end
    end

    MDM.SyncReplacedUnitFrames = function(enableDruidFrames)
        local names = { "PlayerFrame", "TargetFrame", "EllesmereUIUnitFrames_Player", "EllesmereUIUnitFrames_Target" }
        for _, gName in ipairs(names) do
            SuppressExternalFrame(_G[gName], enableDruidFrames)
        end
    end

    local function SuppressCooldownNumbers(cd)
        if not cd then return end
        cd.noCooldownCount = true
        if cd.SetHideCountdownNumbers then pcall(cd.SetHideCountdownNumbers, cd, true) end
        if not cd._fontsHidden and cd.GetRegions then
            cd._fontsHidden = true
            local regs = { cd:GetRegions() }
            for _, r in ipairs(regs) do
                if r and r.GetObjectType and r:GetObjectType() == "FontString" then
                    if r.SetAlpha then r:SetAlpha(0) end
                    if r.Hide then r:Hide() end
                end
            end
        end
    end

    local sharedEngineDurFmt = nil
    local function GetSharedEngineDurationFormatter()
        if sharedEngineDurFmt ~= nil then
            return sharedEngineDurFmt or nil
        end
        if C_StringUtil and C_StringUtil.CreateNumericRuleFormatter and Enum and Enum.NumericRuleFormatRounding then
            local okF, fmt = pcall(function()
                local Up = Enum.NumericRuleFormatRounding.Up
                local f = C_StringUtil.CreateNumericRuleFormatter()
                f:SetBreakpoints({
                    { threshold = 0,     format = "%d",  step = 1,     rounding = Up },
                    { threshold = 90,    format = "%dm", step = 60,    rounding = Up, components = { { div = 60 } } },
                    { threshold = 5401,  format = "%dh", step = 3600,  rounding = Up, components = { { div = 3600 } } },
                    { threshold = 129601,format = "%dd", step = 86400, rounding = Up, components = { { div = 86400 } } },
                })
                return f
            end)
            sharedEngineDurFmt = (okF and fmt) or false
        else
            sharedEngineDurFmt = false
        end
        return sharedEngineDurFmt or nil
    end

    local function CreateEngineAuraStrip(parent, opts)
        if not parent then return nil end
        if InCombatLockdown and InCombatLockdown() then return nil end
        opts = opts or {}
        local loaded = false
        if C_AddOns and C_AddOns.IsAddOnLoaded then
            local okL, isL = pcall(C_AddOns.IsAddOnLoaded, "Blizzard_AuraContainer")
            loaded = okL and (isL == true)
            if not loaded and C_AddOns.LoadAddOn then
                pcall(C_AddOns.LoadAddOn, "Blizzard_AuraContainer")
                okL, isL = pcall(C_AddOns.IsAddOnLoaded, "Blizzard_AuraContainer")
                loaded = okL and (isL == true)
            end
        elseif IsAddOnLoaded and LoadAddOn then
            local okL, isL = pcall(IsAddOnLoaded, "Blizzard_AuraContainer")
            loaded = okL and (isL == true)
            if not loaded then
                pcall(LoadAddOn, "Blizzard_AuraContainer")
                okL, isL = pcall(IsAddOnLoaded, "Blizzard_AuraContainer")
                loaded = okL and (isL == true)
            end
        end
        if not loaded then return nil end
        local okC, container = pcall(CreateFrame, "AuraContainer", nil, parent, "CustomAuraContainerTemplate")
        if not okC or not container or not container.AddAuraGroup then
            return nil
        end

        local sz = opts.size or 20
        local sp = opts.spacing or 2
        local bCol = opts.borderColor or { 0.86, 0.66, 0.44, 0.96 }
        if container.EnableMouse then pcall(container.EnableMouse, container, false) end
        if opts.point and container.SetPoint then
            container:ClearAllPoints()
            container:SetPoint(opts.point[1], opts.point[2], opts.point[3], opts.point[4], opts.point[5])
        end
        container:SetSize(opts.rowWidth or (sz * 4), sz)
        if opts.frameLevel and container.SetFrameLevel then
            pcall(container.SetFrameLevel, container, opts.frameLevel)
        end

        local setAnc = container.SetFlowLayoutAnchorPoint or container.SetAuraLayoutAnchorPoint
        if setAnc then pcall(setAnc, container, opts.anchorPoint or "BOTTOMLEFT") end
        local axes = AnchorUtil and AnchorUtil.FlowLayoutAxis
        if axes and container.SetFlowLayoutAxis then
            pcall(container.SetFlowLayoutAxis, container, axes.Horizontal)
        end
        local setGrow = container.SetFlowLayoutGrowthDirection or container.SetAuraLayoutGrowthDirection
        local FD = AnchorUtil and AnchorUtil.FlowDirection
        if setGrow and FD then
            local gh = (opts.growthH == "Left") and FD.Left or FD.Right
            local gv = (opts.growthV == "Down") and FD.Down or FD.Up
            pcall(setGrow, container, gh, gv)
        end
        local setRW = container.SetFlowLayoutMaximumLineSize or container.SetAuraLayoutRowWidth
        if setRW and opts.rowWidth then
            pcall(setRW, container, opts.rowWidth)
        end

        local function InitEngineButton(button)
            if not button then return end
            button:SetSize(sz, sz)
            if opts.clickable == false and button.SetMouseClickEnabled then
                pcall(button.SetMouseClickEnabled, button, false)
            end
            if opts.noTooltip and button.SetMouseMotionEnabled then
                pcall(button.SetMouseMotionEnabled, button, false)
            end

            local bg = button:CreateTexture(nil, "BACKGROUND")
            bg:SetAllPoints(button)
            if bg.SetColorTexture then
                bg:SetColorTexture(0.04, 0.05, 0.08, 0.92)
            else
                bg:SetTexture(TEX_WHITE)
                if bg.SetVertexColor then bg:SetVertexColor(0.04, 0.05, 0.08, 0.92) end
            end

            local ic = button:CreateTexture(nil, "ARTWORK")
            ic:SetPoint("TOPLEFT", 1, -1)
            ic:SetPoint("BOTTOMRIGHT", -1, 1)
            if ic.SetTexCoord then ic:SetTexCoord(0.08, 0.92, 0.08, 0.92) end

            local cd = CreateFrame("Cooldown", nil, button, "CooldownFrameTemplate")
            cd:SetAllPoints(ic)
            if cd.SetDrawEdge then cd:SetDrawEdge(false) end
            if cd.SetSwipeColor then cd:SetSwipeColor(0, 0, 0, 0.62) end
            SuppressCooldownNumbers(cd)

            local bHost = CreateFrame("Frame", nil, button, BACKDROP_TEMPLATE)
            bHost:SetAllPoints(button)
            if bHost.EnableMouse then bHost:EnableMouse(false) end
            if bHost.SetBackdrop then
                bHost:SetBackdrop({
                    bgFile   = nil,
                    edgeFile = TEX_WHITE,
                    tile = false, edgeSize = 1,
                    insets = { left = 0, right = 0, top = 0, bottom = 0 },
                })
                bHost:SetBackdropBorderColor(bCol[1], bCol[2], bCol[3], bCol[4] or 0.96)
            end

            if bHost.SetFrameLevel and cd.GetFrameLevel then
                bHost:SetFrameLevel((cd:GetFrameLevel() or 4) + 1)
            end

            local txtHost = CreateFrame("Frame", nil, button)
            txtHost:SetAllPoints(button)
            if txtHost.EnableMouse then txtHost:EnableMouse(false) end
            if txtHost.SetFrameLevel and cd.GetFrameLevel then
                txtHost:SetFrameLevel((cd:GetFrameLevel() or 4) + 3)
            end

            local cntTxt = txtHost:CreateFontString(nil, "OVERLAY")
            ApplyBarFiraFont(cntTxt, opts.fontCntSize or 8.0, "bold")
            cntTxt:SetPoint("BOTTOMRIGHT", txtHost, "BOTTOMRIGHT", 0, 0)
            if cntTxt.SetTextColor then cntTxt:SetTextColor(1.0, 1.0, 1.0, 1.0) end
            if cntTxt.SetShadowOffset then cntTxt:SetShadowOffset(1, -1) end

            local durTxt = txtHost:CreateFontString(nil, "OVERLAY")
            ApplyBarFiraFont(durTxt, opts.fontDurSize or 8.5, "bold")
            durTxt:SetPoint("BOTTOM", txtHost, "BOTTOM", 0, -1)
            if durTxt.SetTextColor then durTxt:SetTextColor(1.0, 0.96, 0.80, 1.0) end
            if durTxt.SetShadowOffset then durTxt:SetShadowOffset(1, -1) end

            if button.SetIcon then pcall(button.SetIcon, button, ic) end
            if button.SetDurationCooldown then pcall(button.SetDurationCooldown, button, cd) end
            if button.SetApplicationCount then pcall(button.SetApplicationCount, button, cntTxt, {}) end
            if button.SetDurationText then
                local fmt = GetSharedEngineDurationFormatter()
                local okDT = fmt and pcall(button.SetDurationText, button, durTxt, { textFormatter = fmt }) or false
                if not okDT then
                    pcall(button.SetDurationText, button, durTxt, {})
                end
            end

            if opts.dispelBorder and (button.AddDispelTypeTexture or button.SetAuraBorder) then
                local dispelTex = txtHost:CreateTexture(nil, "OVERLAY", nil, 1)
                dispelTex:SetPoint("TOPLEFT", txtHost, "TOPLEFT", -2, 2)
                dispelTex:SetPoint("BOTTOMRIGHT", txtHost, "BOTTOMRIGHT", 2, -2)
                dispelTex:Hide()
                local dStyle = Enum and Enum.CustomAuraButtonDispelTypeTextureStyle and Enum.CustomAuraButtonDispelTypeTextureStyle.Border
                if dStyle ~= nil then
                    pcall(button.AddDispelTypeTexture or button.SetAuraBorder, button, dispelTex, {
                        style = dStyle, showWhenHarmful = true, showWhenHelpful = false, showWithoutDispelType = true,
                    })
                end
            end
        end

        local sortSM = _G.AuraContainerSortMethod or (Enum and Enum.AuraContainerSortMethod)
        local sortSD = _G.AuraContainerSortDirection or (Enum and Enum.AuraContainerSortDirection)
        local sortM = sortSM and (sortSM.Default or sortSM.Expiration) or nil
        local sortD = sortSD and sortSD.Normal or nil
        local groupCfg = {
            maxFrameCount = opts.maxCount or 8,
            sortMethod = sortM,
            sortDirection = sortD,
            initializeFrame = InitEngineButton,
            layout = {
                elementWidth = sz,
                elementHeight = sz,
                elementSpacing = sp,
                lineSpacing = sp,
            },
        }
        local okG = pcall(container.AddAuraGroup, container, opts.groupKey or "mdm", opts.filter or "HARMFUL|PLAYER", groupCfg)
        if not okG and opts.fallbackFilter then
            okG = pcall(container.AddAuraGroup, container, opts.groupKey or "mdm", opts.fallbackFilter, groupCfg)
        end
        if not okG then
            container:Hide()
            return nil
        end
        container:Hide()
        return container
    end

    local function BindEngineAuraStrip(container, unit, enable)
        if not container then return end
        if enable and unit then
            container:Show()
            if container._mdmBoundUnit ~= unit then
                container._mdmBoundUnit = unit
                pcall(container.SetUnit, container, unit)
            end
            if container.UpdateAllAuras then pcall(container.UpdateAllAuras, container) end
        else
            if container._mdmBoundUnit ~= nil then
                container._mdmBoundUnit = nil
                if not pcall(container.SetUnit, container, "none") then
                    pcall(container.SetUnit, container, nil)
                end
            end
            container:Hide()
        end
    end

    local function BuildUnitFrame(unit, globalName, isTarget)
        local skin = GetActiveUFSkin()
        local uf = CreateFrame("Button", globalName, UIParent, SECURE_UF_TEMPLATE)
        uf:SetSize(266, 76)
        uf:SetFrameStrata("LOW")
        uf:SetClampedToScreen(true)
        uf:EnableMouse(true)
        uf:SetMovable(true)
        uf:RegisterForDrag("LeftButton")
        if uf.RegisterForClicks then pcall(uf.RegisterForClicks, uf, "AnyUp") end
        if uf.SetAttribute then
            pcall(uf.SetAttribute, uf, "useOnKeyDown", false)
            pcall(uf.SetAttribute, uf, "unit", unit)
            pcall(uf.SetAttribute, uf, "*type1", "target")
            pcall(uf.SetAttribute, uf, "*type2", "togglemenu")
        end
        uf.unit = unit
        uf._unit = unit
        uf._isTarget = isTarget

        -- Carved Wood & Bronze Plaque + Top Gnarled Druid Branches
        local plaque = CreateFrame("Frame", nil, uf)
        plaque:SetSize(218, 72)
        if isTarget then
            plaque:SetPoint("LEFT", uf, "LEFT", 0, 2)
        else
            plaque:SetPoint("RIGHT", uf, "RIGHT", 0, 2)
        end
        local bodyTex = plaque:CreateTexture(nil, "BACKGROUND")
        bodyTex:SetAllPoints(plaque)
        bodyTex:SetTexture(skin.ufBodyTex or LDW_UI.skinFeralCatUFBody)
        if isTarget and bodyTex.SetTexCoord then
            bodyTex:SetTexCoord(1, 0, 0, 1)
        end
        uf.plaque = plaque
        uf.bodyTex = bodyTex

        -- Interior recessed trays behind Nameplate, Health Bar & Resource Bar
        local xIn = isTarget and 10 or 32
        local barW = 176

        local hpTray = plaque:CreateTexture(nil, "BORDER")
        hpTray:SetPoint("TOPLEFT", plaque, "TOPLEFT", xIn - 2, -26)
        hpTray:SetSize(barW + 4, 20)
        hpTray:SetTexture(skin.trayTex or LDW_UI.skinFeralCatTray)
        uf.hpTray = hpTray

        local pwTray = plaque:CreateTexture(nil, "BORDER")
        pwTray:SetPoint("TOPLEFT", plaque, "TOPLEFT", xIn - 2, -47)
        pwTray:SetSize(barW + 4, 15)
        pwTray:SetTexture(skin.trayTex or LDW_UI.skinFeralCatTray)
        uf.pwTray = pwTray

        -- Name & Level Header inside Carved Plaque top strip
        local lvlBadge = CreateFrame("Frame", nil, plaque, BACKDROP_TEMPLATE)
        lvlBadge:SetSize(28, 15)
        if isTarget then
            lvlBadge:SetPoint("TOPLEFT", plaque, "TOPLEFT", xIn, -10)
        else
            lvlBadge:SetPoint("TOPRIGHT", plaque, "TOPRIGHT", -10, -10)
        end
        if lvlBadge.SetBackdrop then
            lvlBadge:SetBackdrop({ bgFile = TEX_WHITE, edgeFile = TEX_WHITE, tile = false, edgeSize = 1, insets = { left = 1, right = 1, top = 1, bottom = 1 } })
            lvlBadge:SetBackdropColor(0.08, 0.045, 0.025, 0.94)
            lvlBadge:SetBackdropBorderColor(0.82, 0.58, 0.25, 0.90)
        end
        local lvlTxt = lvlBadge:CreateFontString(nil, "OVERLAY")
        ApplyBarFiraFont(lvlTxt, 9.5, "bold")
        lvlTxt:SetPoint("CENTER", 0, 0)
        if lvlTxt.SetTextColor then lvlTxt:SetTextColor(1.0, 0.86, 0.42, 1.0) end
        lvlTxt:SetText("1")
        uf.lvlBadge = lvlBadge
        uf.lvlTxt = lvlTxt

        local nameTxt = plaque:CreateFontString(nil, "OVERLAY")
        ApplyBarFiraFont(nameTxt, 10.5, "bold")
        if isTarget then
            nameTxt:SetPoint("LEFT", lvlBadge, "RIGHT", 5, 0)
            nameTxt:SetPoint("RIGHT", plaque, "RIGHT", -24, 0)
            nameTxt:SetJustifyH("LEFT")
        else
            nameTxt:SetPoint("LEFT", plaque, "LEFT", xIn, 0)
            nameTxt:SetPoint("TOP", plaque, "TOP", 0, -11)
            nameTxt:SetPoint("RIGHT", lvlBadge, "LEFT", -4, 0)
            nameTxt:SetJustifyH("LEFT")
        end
        if nameTxt.SetWordWrap then nameTxt:SetWordWrap(false) end
        if nameTxt.SetShadowOffset then nameTxt:SetShadowOffset(1, -1) end
        uf.nameTxt = nameTxt

        -- Health StatusBar
        local hpBar = CreateFrame("StatusBar", nil, plaque, BACKDROP_TEMPLATE)
        hpBar:SetSize(barW, 16)
        hpBar:SetPoint("TOPLEFT", plaque, "TOPLEFT", xIn, -28)
        if hpBar.SetStatusBarTexture then hpBar:SetStatusBarTexture(TEX_WHITE) end
        if hpBar.SetMinMaxValues then hpBar:SetMinMaxValues(0, 100) end
        if hpBar.SetValue then hpBar:SetValue(100) end
        if hpBar.SetStatusBarColor then hpBar:SetStatusBarColor(1.0, 0.49, 0.04, 1.0) end
        local hpBg = hpBar:CreateTexture(nil, "BACKGROUND")
        hpBg:SetAllPoints(hpBar)
        if hpBg.SetColorTexture then hpBg:SetColorTexture(0.06, 0.03, 0.02, 0.90) else hpBg:SetTexture(TEX_WHITE) end
        local hpValTxt = hpBar:CreateFontString(nil, "OVERLAY")
        ApplyBarFiraFont(hpValTxt, 9.5, "bold")
        hpValTxt:SetPoint("LEFT", hpBar, "LEFT", 6, 0)
        hpValTxt:SetPoint("RIGHT", hpBar, "RIGHT", -42, 0)
        if hpValTxt.SetJustifyH then hpValTxt:SetJustifyH("LEFT") end
        if hpValTxt.SetWordWrap then hpValTxt:SetWordWrap(false) end
        if hpValTxt.SetShadowOffset then hpValTxt:SetShadowOffset(1, -1) end
        local hpPctTxt = hpBar:CreateFontString(nil, "OVERLAY")
        ApplyBarFiraFont(hpPctTxt, 9.5, "bold")
        hpPctTxt:SetPoint("RIGHT", hpBar, "RIGHT", -5, 0)
        if hpPctTxt.SetShadowOffset then hpPctTxt:SetShadowOffset(1, -1) end
        uf.hpBar = hpBar
        uf.hpValTxt = hpValTxt
        uf.hpPctTxt = hpPctTxt

        -- Primary Dynamic Power Bar (Mana / Energy / Rage / Focus / Runic Power)
        local powerBar = CreateFrame("StatusBar", nil, plaque, BACKDROP_TEMPLATE)
        powerBar:SetSize(barW, 11)
        powerBar:SetPoint("TOPLEFT", plaque, "TOPLEFT", xIn, -49)
        if powerBar.SetStatusBarTexture then powerBar:SetStatusBarTexture(TEX_WHITE) end
        if powerBar.SetMinMaxValues then powerBar:SetMinMaxValues(0, 100) end
        if powerBar.SetValue then powerBar:SetValue(100) end
        if powerBar.SetStatusBarColor then powerBar:SetStatusBarColor(0.16, 0.52, 0.96, 1.0) end
        local pwBg = powerBar:CreateTexture(nil, "BACKGROUND")
        pwBg:SetAllPoints(powerBar)
        if pwBg.SetColorTexture then pwBg:SetColorTexture(0.04, 0.03, 0.02, 0.92) else pwBg:SetTexture(TEX_WHITE) end
        local pwTxt = powerBar:CreateFontString(nil, "OVERLAY")
        ApplyBarFiraFont(pwTxt, 8.5, "bold")
        pwTxt:SetPoint("CENTER", powerBar, "CENTER", 0, 0)
        if pwTxt.SetShadowOffset then pwTxt:SetShadowOffset(1, -1) end
        uf.powerBar = powerBar
        uf.pwTxt = pwTxt

        -- Optional Secondary Druid Shapeshift Mana Strip (shown on Player in Cat/Bear forms)
        if not isTarget then
            local secMana = CreateFrame("StatusBar", nil, plaque)
            secMana:SetSize(barW, 4)
            secMana:SetPoint("TOPLEFT", powerBar, "BOTTOMLEFT", 0, -2)
            if secMana.SetStatusBarTexture then secMana:SetStatusBarTexture(TEX_WHITE) end
            if secMana.SetMinMaxValues then secMana:SetMinMaxValues(0, 100) end
            if secMana.SetValue then secMana:SetValue(100) end
            if secMana.SetStatusBarColor then secMana:SetStatusBarColor(0.16, 0.56, 0.98, 0.95) end
            local smBg = secMana:CreateTexture(nil, "BACKGROUND")
            smBg:SetAllPoints(secMana)
            if smBg.SetColorTexture then smBg:SetColorTexture(0.03, 0.05, 0.12, 0.90) else smBg:SetTexture(TEX_WHITE) end
            secMana:Hide()
            uf.secManaBar = secMana
        end

        -- Circular Leaf-Trimmed Bronze Portrait Medallion
        local portWrap = CreateFrame("Frame", nil, uf)
        portWrap:SetSize(82, 82)
        if isTarget then
            portWrap:SetPoint("RIGHT", uf, "RIGHT", 6, -1)
        else
            portWrap:SetPoint("LEFT", uf, "LEFT", -6, -1)
        end
        local baseLvl = (uf.GetFrameLevel and SafeNum(uf:GetFrameLevel())) or 1
        plaque:SetFrameLevel(baseLvl + 1)
        hpBar:SetFrameLevel(baseLvl + 2)
        powerBar:SetFrameLevel(baseLvl + 2)
        if uf.secManaBar and uf.secManaBar.SetFrameLevel then uf.secManaBar:SetFrameLevel(baseLvl + 2) end
        lvlBadge:SetFrameLevel(baseLvl + 3)
        portWrap:SetFrameLevel(baseLvl + 4)

        local portWell = portWrap:CreateTexture(nil, "BACKGROUND")
        portWell:SetSize(58, 58)
        portWell:SetPoint("CENTER", portWrap, "CENTER", 0, 0)
        portWell:SetTexture(TEX_WHITE)
        if portWell.SetMask then pcall(portWell.SetMask, portWell, LDW_UI.circleMask) end
        if portWell.SetVertexColor then portWell:SetVertexColor(0.05, 0.03, 0.02, 1.0) end

        local portrait = portWrap:CreateTexture(nil, "ARTWORK")
        portrait:SetSize(56, 56)
        portrait:SetPoint("CENTER", portWrap, "CENTER", 0, 0)
        portrait:SetTexture(TEX_CAT_FALLBACK)
        if portrait.SetMask then pcall(portrait.SetMask, portrait, LDW_UI.circleMask) end
        uf.portrait = portrait

        local ringTex = portWrap:CreateTexture(nil, "OVERLAY")
        ringTex:SetAllPoints(portWrap)
        ringTex:SetTexture(skin.ufRingTex or LDW_UI.skinFeralCatUFRing)
        if isTarget and ringTex.SetTexCoord then ringTex:SetTexCoord(1, 0, 0, 1) end
        uf.ringTex = ringTex

        local eliteTex = portWrap:CreateTexture(nil, "OVERLAY")
        eliteTex:SetSize(96, 96)
        eliteTex:SetPoint("CENTER", portWrap, "CENTER", 0, 8)
        eliteTex:SetTexture(skin.ufEliteTex or LDW_UI.skinFeralCatUFElite)
        eliteTex:Hide()
        uf.eliteTex = eliteTex

        local raidIcon = portWrap:CreateTexture(nil, "OVERLAY")
        raidIcon:SetSize(18, 18)
        raidIcon:SetPoint("TOP", portWrap, "TOP", 0, 6)
        raidIcon:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcons")
        raidIcon:Hide()
        uf.raidIcon = raidIcon

        if not isTarget then
            local stateIcon = portWrap:CreateTexture(nil, "OVERLAY")
            stateIcon:SetSize(18, 18)
            stateIcon:SetPoint("BOTTOMLEFT", portWrap, "BOTTOMLEFT", 6, 4)
            stateIcon:SetTexture("Interface\\CharacterFrame\\UI-StateIcon")
            stateIcon:Hide()
            uf.stateIcon = stateIcon
        end

        -- Stylized Sub-Frames under Plaque: Buffs / Procs + Debuffs (Diseases/Poison/Curse/Magic) + Carved Castbar
        local function CreateAuraTile(parentFrame, filterType)
            local tile = CreateFrame("Frame", nil, parentFrame, BACKDROP_TEMPLATE)
            tile:SetSize(19, 19)
            tile:EnableMouse(true)
            if tile.SetBackdrop then
                tile:SetBackdrop({
                    bgFile   = TEX_WHITE,
                    edgeFile = TEX_WHITE,
                    tile = false, edgeSize = 1,
                    insets = { left = 1, right = 1, top = 1, bottom = 1 },
                })
                tile:SetBackdropColor(0.05, 0.03, 0.02, 0.94)
                tile:SetBackdropBorderColor(0.76, 0.56, 0.24, 0.90)
            end
            local ic = tile:CreateTexture(nil, "ARTWORK")
            ic:SetPoint("TOPLEFT", 2, -2); ic:SetPoint("BOTTOMRIGHT", -2, 2)
            if ic.SetTexCoord then ic:SetTexCoord(0.08, 0.92, 0.08, 0.92) end
            tile.icon = ic

            local cd = CreateFrame("Cooldown", nil, tile)
            cd:SetPoint("TOPLEFT", 2, -2); cd:SetPoint("BOTTOMRIGHT", -2, 2)
            if cd.SetDrawSwipe then cd:SetDrawSwipe(true) end
            if cd.SetDrawEdge then cd:SetDrawEdge(false) end
            if cd.SetDrawBling then cd:SetDrawBling(false) end
            if cd.SetReverse then cd:SetReverse(true) end
            if cd.SetHideCountdownNumbers then cd:SetHideCountdownNumbers(true) end
            cd.noCooldownCount = true
            if cd.GetRegions then
                local regs = { cd:GetRegions() }
                for _, r in ipairs(regs) do
                    if r and r.GetObjectType and r:GetObjectType() == "FontString" then
                        if r.SetAlpha then r:SetAlpha(0) end
                        if r.Hide then r:Hide() end
                    end
                end
            end
            cd:Hide()
            tile.cd = cd

            local durTxt = tile:CreateFontString(nil, "OVERLAY")
            ApplyBarFiraFont(durTxt, 8, "bold")
            durTxt:SetPoint("BOTTOM", tile, "BOTTOM", 0, 1)
            if durTxt.SetTextColor then durTxt:SetTextColor(1.0, 0.95, 0.72, 1.0) end
            if durTxt.SetShadowOffset then durTxt:SetShadowOffset(1, -1) end
            tile.durTxt = durTxt

            local cntTxt = tile:CreateFontString(nil, "OVERLAY")
            ApplyBarFiraFont(cntTxt, 7.5, "bold")
            cntTxt:SetPoint("TOPRIGHT", tile, "TOPRIGHT", -1, -1)
            if cntTxt.SetTextColor then cntTxt:SetTextColor(1.0, 1.0, 1.0, 1.0) end
            if cntTxt.SetShadowOffset then cntTxt:SetShadowOffset(1, -1) end
            tile.cntTxt = cntTxt

            local tagTxt = tile:CreateFontString(nil, "OVERLAY")
            ApplyBarFiraFont(tagTxt, 6.5, "bold")
            tagTxt:SetPoint("TOPLEFT", tile, "TOPLEFT", 1, -1)
            if tagTxt.SetShadowOffset then tagTxt:SetShadowOffset(1, -1) end
            tile.tagTxt = tagTxt

            local procGlow = tile:CreateTexture(nil, "OVERLAY")
            procGlow:SetPoint("TOPLEFT", -1, 1); procGlow:SetPoint("BOTTOMRIGHT", 1, -1)
            if procGlow.SetColorTexture then
                procGlow:SetColorTexture(1.0, 0.84, 0.20, 0.24)
            else
                procGlow:SetTexture(TEX_WHITE)
                if procGlow.SetVertexColor then procGlow:SetVertexColor(1.0, 0.84, 0.20, 0.24) end
            end
            procGlow:Hide()
            tile.procGlow = procGlow

            tile._filter = filterType
            tile:SetScript("OnEnter", function(self)
                if not GameTooltip or not self._auraUnit then return end
                GameTooltip:SetOwner(self, "ANCHOR_BOTTOMRIGHT")
                if self._sampleName then
                    GameTooltip:AddLine(self._sampleName, 1.0, 0.86, 0.36)
                    if self._sampleDesc then GameTooltip:AddLine(self._sampleDesc, 0.9, 0.9, 0.9) end
                elseif self._auraInstID ~= nil and self._isHarmful and GameTooltip.SetUnitDebuffByAuraInstanceID then
                    pcall(GameTooltip.SetUnitDebuffByAuraInstanceID, GameTooltip, self._auraUnit, self._auraInstID)
                elseif self._auraInstID ~= nil and (not self._isHarmful) and GameTooltip.SetUnitBuffByAuraInstanceID then
                    pcall(GameTooltip.SetUnitBuffByAuraInstanceID, GameTooltip, self._auraUnit, self._auraInstID)
                elseif self._auraIdx and GameTooltip.SetUnitAura then
                    pcall(GameTooltip.SetUnitAura, GameTooltip, self._auraUnit, self._auraIdx, self._tileFilter or self._filter)
                end
                GameTooltip:Show()
            end)
            tile:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
            tile:Hide()
            return tile
        end

        local auraHost = CreateFrame("Frame", nil, uf)
        auraHost:SetSize(barW + 4, 42)
        auraHost:SetPoint("TOPLEFT", plaque, "BOTTOMLEFT", xIn - 2, -2)
        if auraHost.SetFrameLevel then auraHost:SetFrameLevel(baseLvl + 6) end
        uf.auraHost = auraHost
        uf.buffSlots = {}
        uf.debuffSlots = {}
        for ai = 1, 8 do
            local bf = CreateAuraTile(auraHost, "HELPFUL")
            bf:SetPoint("TOPLEFT", auraHost, "TOPLEFT", (ai - 1) * 22, 0)
            uf.buffSlots[ai] = bf

            local df = CreateAuraTile(auraHost, "HARMFUL")
            df:SetPoint("TOPLEFT", auraHost, "TOPLEFT", (ai - 1) * 22, -22)
            uf.debuffSlots[ai] = df
        end

        -- Own Applied Buffs, Debuffs, Bleeds & Diseases Strip ABOVE the Enemy Target Panel
        if isTarget then
            local myDebuffHost = CreateFrame("Frame", nil, uf)
            myDebuffHost:SetSize(barW + 4, 24)
            myDebuffHost:SetPoint("BOTTOMLEFT", plaque, "TOPLEFT", xIn - 2, 4)
            if myDebuffHost.SetFrameLevel then myDebuffHost:SetFrameLevel(baseLvl + 6) end
            uf.myDebuffHost = myDebuffHost
            uf.myDebuffSlots = {}
            for mi = 1, 12 do
                local mt = CreateAuraTile(myDebuffHost, "HARMFUL|PLAYER")
                mt:SetSize(21, 21)
                local col = (mi - 1) % 8
                local row = math.floor((mi - 1) / 8)
                mt:SetPoint("BOTTOMLEFT", myDebuffHost, "BOTTOMLEFT", col * 23, row * 23)
                uf.myDebuffSlots[mi] = mt
            end

            -- Native 12.1 CustomAuraContainer fallback for secret combat/PvP enemy debuffs & target auras
            local myEng = CreateEngineAuraStrip(uf, {
                groupKey = "mdmTargetMine",
                filter = "HARMFUL|PLAYER|INCLUDE_NAME_PLATE_ONLY",
                fallbackFilter = "HARMFUL|PLAYER",
                size = 21,
                spacing = 2,
                maxCount = 12,
                rowWidth = barW + 4,
                anchorPoint = "BOTTOMLEFT",
                growthH = "Right",
                growthV = "Up",
                clickable = true,
                borderColor = { 1.0, 0.56, 0.16, 0.98 },
                frameLevel = baseLvl + 6,
                point = { "BOTTOMLEFT", plaque, "TOPLEFT", xIn - 2, 7 },
            })
            if myEng then
                myEng:ClearAllPoints()
                myEng:SetPoint("BOTTOMLEFT", plaque, "TOPLEFT", xIn - 2, 7)
                uf.myDebuffEngine = myEng
            end

            local debEng = CreateEngineAuraStrip(auraHost, {
                groupKey = "mdmTargetDebuffs",
                filter = "HARMFUL",
                size = 20,
                spacing = 2,
                maxCount = 8,
                rowWidth = barW + 4,
                anchorPoint = "TOPLEFT",
                growthH = "Right",
                growthV = "Down",
                clickable = true,
                dispelBorder = true,
                borderColor = { 0.86, 0.24, 0.22, 0.96 },
                frameLevel = baseLvl + 6,
                point = { "TOPLEFT", auraHost, "TOPLEFT", 0, -21 },
            })
            if debEng then
                debEng:ClearAllPoints()
                debEng:SetPoint("TOPLEFT", auraHost, "TOPLEFT", 0, -21)
                uf.debuffEngine = debEng
            end

            local debOtherEng = CreateEngineAuraStrip(auraHost, {
                groupKey = "mdmTargetOtherDebuffs",
                filter = "HARMFUL|!PLAYER",
                size = 20,
                spacing = 2,
                maxCount = 8,
                rowWidth = barW + 4,
                anchorPoint = "TOPLEFT",
                growthH = "Right",
                growthV = "Down",
                clickable = true,
                dispelBorder = true,
                borderColor = { 0.86, 0.24, 0.22, 0.96 },
                frameLevel = baseLvl + 6,
                point = { "TOPLEFT", auraHost, "TOPLEFT", 0, -21 },
            })
            if debOtherEng then
                debOtherEng:ClearAllPoints()
                debOtherEng:SetPoint("TOPLEFT", auraHost, "TOPLEFT", 0, -21)
                uf.debuffOtherEngine = debOtherEng
            end

            local bufEng = CreateEngineAuraStrip(auraHost, {
                groupKey = "mdmTargetBuffs",
                filter = "HELPFUL",
                size = 20,
                spacing = 2,
                maxCount = 8,
                rowWidth = barW + 4,
                anchorPoint = "TOPLEFT",
                growthH = "Right",
                growthV = "Down",
                clickable = true,
                borderColor = { 0.72, 0.56, 0.28, 0.92 },
                frameLevel = baseLvl + 6,
                point = { "TOPLEFT", auraHost, "TOPLEFT", 0, 0 },
            })
            if bufEng then
                bufEng:ClearAllPoints()
                bufEng:SetPoint("TOPLEFT", auraHost, "TOPLEFT", 0, 0)
                uf.buffEngine = bufEng
            end
        end

        -- Stylized Carved Wood & Bronze Castbar under Aura strip / Plaque
        local castName = isTarget and "LookDruWarTargetCastbar" or "LookDruWarPlayerCastbar"
        local castBar = CreateFrame("StatusBar", castName, uf, BACKDROP_TEMPLATE)
        castBar:SetSize(barW - 18, 17)
        if castBar.SetFrameLevel then castBar:SetFrameLevel(baseLvl + 6) end
        if castBar.SetStatusBarTexture then castBar:SetStatusBarTexture(TEX_WHITE) end
        if castBar.SetMinMaxValues then castBar:SetMinMaxValues(0, 1) end
        if castBar.SetValue then castBar:SetValue(0) end
        if castBar.SetStatusBarColor then castBar:SetStatusBarColor(0.96, 0.68, 0.18, 0.96) end
        if castBar.SetBackdrop then
            castBar:SetBackdrop({
                bgFile   = TEX_WHITE,
                edgeFile = TEX_WHITE,
                tile = false, edgeSize = 1,
                insets = { left = 1, right = 1, top = 1, bottom = 1 },
            })
            castBar:SetBackdropColor(0.07, 0.04, 0.025, 0.94)
            castBar:SetBackdropBorderColor(0.82, 0.58, 0.24, 0.94)
        end

        local castTray = castBar:CreateTexture(nil, "BACKGROUND")
        castTray:SetPoint("TOPLEFT", -2, 2); castTray:SetPoint("BOTTOMRIGHT", 2, -2)
        castTray:SetTexture(skin.trayTex or LDW_UI.skinFeralCatTray)
        castBar.trayTex = castTray

        local castIconWrap = CreateFrame("Frame", nil, castBar, BACKDROP_TEMPLATE)
        castIconWrap:SetSize(19, 19)
        castIconWrap:SetPoint("RIGHT", castBar, "LEFT", -3, 0)
        if castIconWrap.SetBackdrop then
            castIconWrap:SetBackdrop({
                bgFile = TEX_WHITE, edgeFile = TEX_WHITE, tile = false, edgeSize = 1, insets = { left = 1, right = 1, top = 1, bottom = 1 },
            })
            castIconWrap:SetBackdropColor(0.05, 0.03, 0.02, 0.96)
            castIconWrap:SetBackdropBorderColor(0.82, 0.58, 0.24, 0.94)
        end
        local castIcon = castIconWrap:CreateTexture(nil, "ARTWORK")
        castIcon:SetPoint("TOPLEFT", 2, -2); castIcon:SetPoint("BOTTOMRIGHT", -2, 2)
        if castIcon.SetTexCoord then castIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92) end
        castIcon:SetTexture(TEX_CAT_FALLBACK)
        castBar.iconWrap = castIconWrap
        castBar.icon = castIcon

        local castNameTxt = castBar:CreateFontString(nil, "OVERLAY")
        ApplyBarFiraFont(castNameTxt, 9, "bold")
        castNameTxt:SetPoint("LEFT", castBar, "LEFT", 5, 0)
        castNameTxt:SetPoint("RIGHT", castBar, "RIGHT", -34, 0)
        castNameTxt:SetJustifyH("LEFT")
        if castNameTxt.SetWordWrap then castNameTxt:SetWordWrap(false) end
        if castNameTxt.SetShadowOffset then castNameTxt:SetShadowOffset(1, -1) end
        castBar.spellTxt = castNameTxt

        local castTimeTxt = castBar:CreateFontString(nil, "OVERLAY")
        ApplyBarFiraFont(castTimeTxt, 8.5, "bold")
        castTimeTxt:SetPoint("RIGHT", castBar, "RIGHT", -4, 0)
        if castTimeTxt.SetShadowOffset then castTimeTxt:SetShadowOffset(1, -1) end
        castBar.timeTxt = castTimeTxt

        local castSpark = castBar:CreateTexture(nil, "OVERLAY")
        castSpark:SetSize(2, 16)
        if castSpark.SetColorTexture then castSpark:SetColorTexture(1.0, 0.96, 0.78, 0.95) else castSpark:SetTexture(TEX_WHITE) end
        castSpark:Hide()
        castBar.spark = castSpark

        castBar:SetScript("OnUpdate", function(self, elapsed)
            if self._isPreview or not self._casting then return end
            if self._usingDurationObj and self.GetTimerDuration then
                local okD, durObj = pcall(self.GetTimerDuration, self)
                if okD and durObj and durObj.GetRemainingDuration and self.timeTxt and self.timeTxt.SetFormattedText then
                    local okR, rem = pcall(durObj.GetRemainingDuration, durObj)
                    if okR and rem ~= nil then
                        pcall(self.timeTxt.SetFormattedText, self.timeTxt, "%.1fs", rem)
                        local rNum = SafeNum(rem)
                        if rNum and rNum <= 0 then
                            local stillCasting = (self._unit and ((UnitCastingInfo and UnitCastingInfo(self._unit)) or (UnitChannelInfo and UnitChannelInfo(self._unit))))
                            if not stillCasting then
                                self._casting = false
                                self:Hide()
                            end
                        end
                    end
                end
                return
            end
            local now = (GetTime and SafeNum(GetTime())) or 0
            local st = self._startSec
            local en = self._endSec
            if st and en and en > st then
                local val = self._channel and (en - now) or (now - st)
                local rem = math.max(0, en - now)
                local tot = en - st
                if self.SetMinMaxValues then self:SetMinMaxValues(0, tot) end
                if self.SetValue then self:SetValue(math.max(0, math.min(tot, val))) end
                if self.timeTxt then self.timeTxt:SetText(string.format("%.1fs", rem)) end
                if self.spark and self.GetWidth then
                    local w = SafeNum(self:GetWidth()) or 140
                    local frac = math.max(0, math.min(1, val / tot))
                    self.spark:ClearAllPoints()
                    self.spark:SetPoint("CENTER", self, "LEFT", frac * w, 0)
                    self.spark:Show()
                end
                if now >= en + 0.05 then
                    self._casting = false
                    self:Hide()
                end
            end
        end)
        castBar:Hide()
        uf.castBar = castBar

        -- Mover overlay for unlocked dragging & empty-target positioning preview
        local moverBox = CreateFrame("Frame", nil, uf, BACKDROP_TEMPLATE)
        moverBox:SetAllPoints(uf)
        if moverBox.SetFrameLevel then moverBox:SetFrameLevel(baseLvl + 8) end
        if moverBox.SetBackdrop then
            moverBox:SetBackdrop({
                bgFile   = TEX_WHITE,
                edgeFile = TEX_WHITE,
                tile = false, edgeSize = 2,
                insets = { left = 1, right = 1, top = 1, bottom = 1 },
            })
            moverBox:SetBackdropColor(0.863, 0.655, 0.498, 0.14)
            moverBox:SetBackdropBorderColor(1.0, 0.78, 0.22, 0.92)
        end
        local moverLbl = moverBox:CreateFontString(nil, "OVERLAY")
        ApplyBarFiraFont(moverLbl, 9.5, "bold")
        moverLbl:SetPoint("BOTTOM", moverBox, "TOP", 0, 3)
        if moverLbl.SetTextColor then moverLbl:SetTextColor(1.0, 0.88, 0.42, 1.0) end
        moverLbl:SetText(isTarget and "Цель — перетащите мышью" or "Игрок — перетащите мышью")
        moverBox:Hide()
        uf.moverBox = moverBox
        uf.moverLbl = moverLbl

        uf:SetScript("OnDragStart", function(self)
            local db = InitDB()
            if db.ufLocked == true or (InCombatLockdown and InCombatLockdown()) then return end
            self._dragging = true
            self:StartMoving()
        end)
        uf:SetScript("OnDragStop", function(self)
            if not self._dragging then return end
            self._dragging = false
            self:StopMovingOrSizing()
            local p, _, rp, x, y = self:GetPoint()
            local sx, sy = SafeNum(x), SafeNum(y)
            if type(p) == "string" and type(rp) == "string" and sx and sy then
                local db = InitDB()
                if self._isTarget then
                    db.targetUFPoint = { p, "UIParent", rp, sx, sy }
                else
                    db.playerUFPoint = { p, "UIParent", rp, sx, sy }
                end
            end
        end)
        uf:SetScript("OnEnter", function(self)
            if not GameTooltip then return end
            local u = self.unit or self._unit
            if MDM.ufMoverActive then
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                GameTooltip:AddLine(self._isTarget and "Рамка цели (перемещение)" or "Рамка игрока (перемещение)", 1.0, 0.82, 0.28)
                GameTooltip:AddLine("Зажмите ЛКМ для перетаскивания", 0.9, 0.9, 0.9)
                GameTooltip:AddLine("/mdmf ufconfig — размер, скин и фиксация", 0.65, 0.85, 1.0)
                GameTooltip:Show()
                return
            end
            if u and UnitExists and UnitExists(u) then
                if GameTooltip_SetDefaultAnchor then
                    pcall(GameTooltip_SetDefaultAnchor, GameTooltip, self)
                else
                    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                end
                pcall(GameTooltip.SetUnit, GameTooltip, u)
                GameTooltip:Show()
            end
        end)
        uf:SetScript("OnLeave", function()
            if GameTooltip then GameTooltip:Hide() end
        end)

        return uf
    end

    MDM.UpdateUnitFrame = function(unit)
        local uf = (unit == "target") and MDM.targetUF or ((unit == "player") and MDM.playerUF or nil)
        if not uf then return end
        local db = InitDB()
        if db.showUnitFrames == false then return end
        local exists = (unit == "player") or (UnitExists and SafeBool(UnitExists(unit)) == true)
        if not exists then
            if unit == "target" and not MDM.ufMoverActive and not RegisterUnitWatch and not (InCombatLockdown and InCombatLockdown()) then
                if uf:IsShown() then uf:Hide() end
            end
            return
        end
        if unit == "target" and not RegisterUnitWatch and not (InCombatLockdown and InCombatLockdown()) then
            if not uf:IsShown() then uf:Show() end
        end

        -- Portrait & Raid Marker & Elite/Rare Classification
        -- SetPortraitTexture — один из самых дорогих вызовов клиента: он каждый
        -- раз рендерит модель юнита. Эта функция летит на UNIT_HEALTH/POWER/AURA,
        -- то есть десятки раз в секунду, а портрет меняется только при смене
        -- цели или её облика. Кэшируем по GUID + форме.
        if uf.portrait then
            local pGuid = UnitGUID and SafeStr(UnitGUID(unit))
            local pForm = GetShapeshiftForm and SafeNum(GetShapeshiftForm())
            local pKey = tostring(pGuid) .. ":" .. tostring(pForm)
            if uf._portraitKey ~= pKey then
                uf._portraitKey = pKey
                if SetPortraitTexture then
                    local okP = pcall(SetPortraitTexture, uf.portrait, unit)
                    if not okP then uf.portrait:SetTexture(TEX_CAT_FALLBACK) end
                else
                    uf.portrait:SetTexture(TEX_CAT_FALLBACK)
                end
            end
        end
        if uf.raidIcon and GetRaidTargetIndex then
            local okR, rIdx = pcall(GetRaidTargetIndex, unit)
            local idx = okR and SafeNum(rIdx)
            if idx and idx >= 1 and idx <= 8 then
                if SetRaidTargetIconTexture then
                    pcall(SetRaidTargetIconTexture, uf.raidIcon, idx)
                end
                uf.raidIcon:Show()
            else
                uf.raidIcon:Hide()
            end
        end
        if uf.eliteTex then
            local clsRank = UnitClassification and SafeStr(UnitClassification(unit))
            if clsRank == "worldboss" or clsRank == "elite" then
                if uf.eliteTex.SetVertexColor then uf.eliteTex:SetVertexColor(1.0, 0.94, 0.72, 1.0) end
                uf.eliteTex:Show()
            elseif clsRank == "rareelite" or clsRank == "rare" then
                if uf.eliteTex.SetVertexColor then uf.eliteTex:SetVertexColor(0.74, 0.88, 1.0, 1.0) end
                uf.eliteTex:Show()
            else
                uf.eliteTex:Hide()
            end
        end
        if uf.stateIcon and unit == "player" then
            local inC = UnitAffectingCombat and SafeBool(UnitAffectingCombat("player")) == true
            local rest = IsResting and SafeBool(IsResting()) == true
            if inC then
                if uf.stateIcon.SetTexCoord then uf.stateIcon:SetTexCoord(0.5, 1.0, 0.0, 0.5) end
                uf.stateIcon:Show()
            elseif rest then
                if uf.stateIcon.SetTexCoord then uf.stateIcon:SetTexCoord(0.0, 0.5, 0.0, 0.5) end
                uf.stateIcon:Show()
            else
                uf.stateIcon:Hide()
            end
        end

        -- Name & Level (WoW Forever returns firstName, surname from UnitName/UnitNameUnmodified)
        local uName
        do
            local fn = UnitNameUnmodified or UnitName
            if fn then
                local okN, first, surname = pcall(fn, unit)
                if okN then
                    local fStr = SafeStr(first)
                    local sStr = SafeStr(surname)
                    if fStr and fStr ~= "" then
                        if sStr and sStr ~= "" then
                            local sep = (Constants and Constants.CharacterNameSeparatorConsts and Constants.CharacterNameSeparatorConsts.CHARACTERNAME_SURNAME_SEPARATOR) or " "
                            local tail = sep .. sStr
                            uName = (fStr:sub(-#tail) == tail) and fStr or (fStr .. tail)
                        else
                            uName = fStr
                        end
                    end
                end
            end
            if (not uName or uName == "") and GetUnitName then
                local okG, gNm = pcall(GetUnitName, unit, false)
                if okG then uName = SafeStr(gNm) end
            end
            if not uName or uName == "" then
                uName = (unit == "player") and "Друид" or "Цель"
            end
        end
        local uLvl = UnitLevel and SafeNum(UnitLevel(unit))
        if uf.lvlTxt then
            local lvlStr = (uLvl and uLvl > 0) and tostring(uLvl) or "??"
            if uf._lvlStr ~= lvlStr then
                uf._lvlStr = lvlStr
                uf.lvlTxt:SetText(lvlStr)
                if uf.lvlTxt.SetTextColor then
                    if uLvl and uLvl > 0 then
                        uf.lvlTxt:SetTextColor(1.0, 0.86, 0.42, 1.0)
                    else
                        uf.lvlTxt:SetTextColor(0.98, 0.34, 0.30, 1.0)
                    end
                end
            end
        end

        -- Class / Hostility color logic (Player vs Friend vs Enemy)
        local hpR, hpG, hpB = 1.0, 0.49, 0.04
        local nameR, nameG, nameB = 1.0, 0.94, 0.82
        local engCls = nil
        if UnitClass then
            local okC, _, cFile = pcall(UnitClass, unit)
            if okC then engCls = SafeStr(cFile) end
        end
        local isPlayerUnit = (unit == "player") or (UnitIsPlayer and SafeBool(UnitIsPlayer(unit)) == true)
        local canAtk = (unit ~= "player") and UnitCanAttack and (SafeBool(UnitCanAttack("player", unit)) == true)
        local isFriend = (unit == "player") or (UnitIsFriend and SafeBool(UnitIsFriend("player", unit)) == true)
        local dead = UnitIsDeadOrGhost and (SafeBool(UnitIsDeadOrGhost(unit)) == true)

        if dead then
            hpR, hpG, hpB = 0.36, 0.36, 0.40
            nameR, nameG, nameB = 0.65, 0.65, 0.70
        elseif unit == "target" and UnitIsTapDenied and SafeBool(UnitIsTapDenied(unit)) == true then
            hpR, hpG, hpB = 0.52, 0.52, 0.52
        elseif canAtk then
            -- Enemy target: vivid crimson HP + red highlight on ring, optional class tint for name if player
            hpR, hpG, hpB = 0.86, 0.22, 0.24
            if isPlayerUnit and engCls and RAID_CLASS_COLORS and RAID_CLASS_COLORS[engCls] then
                local cc = RAID_CLASS_COLORS[engCls]
                nameR, nameG, nameB = SafeNum(cc.r) or 1.0, SafeNum(cc.g) or 0.48, SafeNum(cc.b) or 0.48
            else
                nameR, nameG, nameB = 1.0, 0.46, 0.42
            end
        elseif isPlayerUnit and engCls and RAID_CLASS_COLORS and RAID_CLASS_COLORS[engCls] then
            local cc = RAID_CLASS_COLORS[engCls]
            hpR, hpG, hpB = SafeNum(cc.r) or 1.0, SafeNum(cc.g) or 0.49, SafeNum(cc.b) or 0.04
            nameR, nameG, nameB = 1.0, 0.95, 0.84
        elseif isFriend then
            hpR, hpG, hpB = 0.22, 0.78, 0.34
            nameR, nameG, nameB = 0.68, 0.98, 0.72
        else
            -- Neutral mob
            hpR, hpG, hpB = 0.90, 0.72, 0.18
            nameR, nameG, nameB = 0.98, 0.86, 0.42
        end

        -- Имя и подбор кегля (три прохода с IsTruncated + ApplyBarFiraFont) —
        -- тоже только при реальной смене имени или цвета.
        if uf.nameTxt then
            local nameKey = tostring(uName) .. "|" .. string.format("%.2f,%.2f,%.2f", nameR, nameG, nameB)
            if uf._nameKey ~= nameKey then
                uf._nameKey = nameKey
                ApplyBarFiraFont(uf.nameTxt, 10.5, "bold")
                uf.nameTxt:SetText(uName)
                if uf.nameTxt.IsTruncated and uf.nameTxt:IsTruncated() then
                    ApplyBarFiraFont(uf.nameTxt, 9.5, "bold")
                    uf.nameTxt:SetText(uName)
                    if uf.nameTxt:IsTruncated() then
                        ApplyBarFiraFont(uf.nameTxt, 8.5, "bold")
                        uf.nameTxt:SetText(uName)
                    end
                end
                if uf.nameTxt.SetTextColor then uf.nameTxt:SetTextColor(nameR, nameG, nameB, 1.0) end
            end
        end

        -- Health Value & Secret-Safe Percent (Midnight 12.0 / Forever 16001 compatible)
        local rawH = UnitHealth and UnitHealth(unit)
        local rawMH = UnitHealthMax and UnitHealthMax(unit)
        local cH, mH = SafeNum(rawH), SafeNum(rawMH)
        if uf.hpBar.SetMinMaxValues then pcall(uf.hpBar.SetMinMaxValues, uf.hpBar, 0, mH or rawMH or 100) end
        if uf.hpBar.SetValue then pcall(uf.hpBar.SetValue, uf.hpBar, cH or rawH or 0) end
        if uf.hpBar.SetStatusBarColor then
            local hpColKey = string.format("%.2f,%.2f", hpR, hpG)
            if uf._hpColKey ~= hpColKey then
                uf._hpColKey = hpColKey
                uf.hpBar:SetStatusBarColor(hpR, hpG, hpB, 0.96)
            end
        end
        if dead then
            uf.hpValTxt:SetText("Мёртв")
            uf.hpPctTxt:SetText("0%")
        elseif cH and mH and mH > 0 then
            local curS = FormatCompactVal(cH) or tostring(cH)
            local maxS = FormatCompactVal(mH) or tostring(mH)
            uf.hpValTxt:SetText(curS .. " / " .. maxS)
            uf.hpPctTxt:SetText(string.format("%.1f%%", (cH / mH) * 100))
        else
            local dispH, dispMH = rawH, rawMH
            if AbbreviateNumbers then
                if rawH ~= nil then
                    local okAH, abH = pcall(AbbreviateNumbers, rawH)
                    if okAH and abH ~= nil then dispH = abH end
                end
                if rawMH ~= nil then
                    local okAM, abMH = pcall(AbbreviateNumbers, rawMH)
                    if okAM and abMH ~= nil then dispMH = abMH end
                end
            end
            local valShown = false
            if dispH ~= nil and dispMH ~= nil and uf.hpValTxt.SetFormattedText then
                valShown = pcall(uf.hpValTxt.SetFormattedText, uf.hpValTxt, "%s / %s", dispH, dispMH)
            elseif dispH ~= nil and uf.hpValTxt.SetFormattedText then
                valShown = pcall(uf.hpValTxt.SetFormattedText, uf.hpValTxt, "%s", dispH)
            elseif dispH ~= nil then
                valShown = pcall(uf.hpValTxt.SetText, uf.hpValTxt, dispH)
            end
            if not valShown then uf.hpValTxt:SetText("") end

            local pctShown = false
            if UnitHealthPercent then
                local okHP, hpPct
                if CurveConstants and CurveConstants.ScaleTo100 then
                    okHP, hpPct = pcall(UnitHealthPercent, unit, true, CurveConstants.ScaleTo100)
                else
                    okHP, hpPct = pcall(UnitHealthPercent, unit, true)
                end
                if okHP and hpPct ~= nil then
                    local pVal = SafeNum(hpPct)
                    if pVal then
                        uf.hpPctTxt:SetText(string.format("%.1f%%", pVal))
                        pctShown = true
                    elseif uf.hpPctTxt.SetFormattedText then
                        pctShown = pcall(uf.hpPctTxt.SetFormattedText, uf.hpPctTxt, "%.0f%%", hpPct)
                    end
                end
            end
            if not pctShown then uf.hpPctTxt:SetText("") end
        end

        -- Primary Power Bar by Unit Resource Type (Mana / Energy / Rage / Focus / Runic Power)
        local rawPT, rawTok = nil, nil
        if UnitPowerType then
            local okPT, pt, pk = pcall(UnitPowerType, unit)
            if okPT then rawPT, rawTok = SafeNum(pt), SafeStr(pk) end
        end
        local pTypeNum = rawPT or 0
        local pTok = rawTok or (pTypeNum == 3 and "ENERGY" or (pTypeNum == 1 and "RAGE" or "MANA"))
        local pR, pG, pB = GetPowerBarRGB(pTok, pTypeNum)
        local rawP = UnitPower and UnitPower(unit, pTypeNum)
        local rawMP = UnitPowerMax and UnitPowerMax(unit, pTypeNum)
        local cP, mP = SafeNum(rawP), SafeNum(rawMP)
        if uf.powerBar.SetStatusBarColor then uf.powerBar:SetStatusBarColor(pR, pG, pB, 0.96) end
        if mP == 0 then
            if uf.powerBar.SetMinMaxValues then uf.powerBar:SetMinMaxValues(0, 1) end
            if uf.powerBar.SetValue then uf.powerBar:SetValue(0) end
            if uf.powerBar.SetAlpha then uf.powerBar:SetAlpha(0.32) end
            uf.pwTxt:SetText("")
        else
            if uf.powerBar.SetAlpha then uf.powerBar:SetAlpha(1.0) end
            if uf.powerBar.SetMinMaxValues then pcall(uf.powerBar.SetMinMaxValues, uf.powerBar, 0, mP or rawMP or 100) end
            if uf.powerBar.SetValue then pcall(uf.powerBar.SetValue, uf.powerBar, cP or rawP or 0) end
            if cP and mP and mP > 0 then
                if pTok == "MANA" then
                    uf.pwTxt:SetText(string.format("%s  (%d%%)", FormatCompactVal(cP) or "", math.floor((cP / mP) * 100 + 0.5)))
                else
                    uf.pwTxt:SetText(string.format("%d / %d", cP, mP))
                end
            elseif rawP ~= nil and uf.pwTxt.SetFormattedText then
                local dP, dMP = rawP, rawMP
                if AbbreviateNumbers then
                    local ok1, ap = pcall(AbbreviateNumbers, rawP)
                    if ok1 and ap ~= nil then dP = ap end
                    if rawMP ~= nil then
                        local ok2, amp = pcall(AbbreviateNumbers, rawMP)
                        if ok2 and amp ~= nil then dMP = amp end
                    end
                end
                local okPTxt = (dMP ~= nil)
                    and pcall(uf.pwTxt.SetFormattedText, uf.pwTxt, "%s / %s", dP, dMP)
                    or pcall(uf.pwTxt.SetFormattedText, uf.pwTxt, "%s", dP)
                if not okPTxt then uf.pwTxt:SetText("") end
            else
                uf.pwTxt:SetText("")
            end
        end

        -- Secondary Shapeshift Mana Bar for Druids in Cat/Bear Forms
        if uf.secManaBar then
            local rawM = UnitPower and UnitPower("player", 0)
            local rawMM = UnitPowerMax and UnitPowerMax("player", 0)
            local cM, mM = SafeNum(rawM), SafeNum(rawMM)
            if db.ufShowSecMana ~= false and pTok ~= "MANA" and ((mM and mM > 0) or (rawMM and IsSecret(rawMM))) then
                if uf.secManaBar.SetMinMaxValues then pcall(uf.secManaBar.SetMinMaxValues, uf.secManaBar, 0, mM or rawMM or 100) end
                if uf.secManaBar.SetValue then pcall(uf.secManaBar.SetValue, uf.secManaBar, cM or rawM or 0) end
                uf.secManaBar:Show()
            else
                uf.secManaBar:Hide()
            end
        end
    end

    local PROC_SPELL_IDS = {
        [16870] = true, -- Ясность мысли / Omen of Clarity
        [69369] = true, -- Стремительность хищника / Predatory Swiftness
        [5217]  = true, -- Тигриное неистовство
        [50334] = true, -- Берсерк
        [52610] = true, -- Дикий рёв
        [48517] = true, -- Солнечное затмение
        [48518] = true, -- Лунное затмение
        [17116] = true, -- Природная стремительность
    }

    local DISPEL_COLORS = {
        Disease = { 0.84, 0.62, 0.14, "БЛЗ" },
        Poison  = { 0.14, 0.88, 0.30, "ЯД"  },
        Curse   = { 0.72, 0.32, 0.98, "ПР"  },
        Magic   = { 0.24, 0.64, 1.00, "МАГ" },
    }

    local BLEED_SPELL_IDS = {
        -- Глубокая рана / Rake (all ranks)
        [1822]=true,[1823]=true,[1824]=true,[9904]=true,[27003]=true,[48573]=true,[48574]=true,
        -- Разорвать / Rip (all ranks)
        [1079]=true,[9492]=true,[9493]=true,[9752]=true,[9894]=true,[9896]=true,[27008]=true,[49799]=true,[49800]=true,
        -- Растерзать / Lacerate
        [33745]=true,[48567]=true,[48568]=true,
        -- Взбучка / Thrash
        [77758]=true,[106830]=true,
        -- Наскок / Pounce bleed
        [9007]=true,[9823]=true,[9827]=true,[27006]=true,[49803]=true,
    }

    local DRUID_DEBUFF_IDS = {
        -- Волшебный огонь / Faerie Fire
        [770]="ВО",[778]="ВО",[9749]="ВО",[9907]="ВО",[26993]="ВО",
        [16857]="ВО",[17390]="ВО",[17391]="ВО",[17392]="ВО",[27011]="ВО",
        -- Увечье / Mangle
        [33876]="УВЧ",[33982]="УВЧ",[33983]="УВЧ",[48565]="УВЧ",[48566]="УВЧ",
        [33878]="УВЧ",[33986]="УВЧ",[33987]="УВЧ",[48563]="УВЧ",[48564]="УВЧ",
        -- Лунный огонь / Moonfire
        [8921]="ДОТ",[8924]="ДОТ",[8925]="ДОТ",[8926]="ДОТ",[8927]="ДОТ",[8928]="ДОТ",[8929]="ДОТ",
        [9833]="ДОТ",[9834]="ДОТ",[9835]="ДОТ",[26987]="ДОТ",[26988]="ДОТ",[48462]="ДОТ",[48463]="ДОТ",[164812]="ДОТ",
        -- Солнечный огонь / Sunfire & Рой насекомых / Insect Swarm
        [93402]="ДОТ",[164815]="ДОТ",
        [5570]="ДОТ",[24974]="ДОТ",[24975]="ДОТ",[24976]="ДОТ",[24977]="ДОТ",[27013]="ДОТ",[48467]="ДОТ",[48468]="ДОТ",
        -- Устрашающий рев / Demoralizing Roar
        [99]="РЁВ",[1735]="РЁВ",[9490]="РЁВ",[9747]="РЁВ",[9898]="РЁВ",[26998]="РЁВ",[48560]="РЁВ",
    }

    local function IsBleedAura(sid, aName)
        if sid and BLEED_SPELL_IDS[sid] then return true end
        if aName then
            local low = aName:lower()
            if low:find("разорв", 1, true) or low:find("глубокая рана", 1, true) or low:find("растерз", 1, true)
                or low:find("кровотеч", 1, true) or low:find("взбуч", 1, true) or low:find("наскок", 1, true)
                or low:find("rake", 1, true) or low:find("rip", 1, true) or low:find("lacerate", 1, true)
                or low:find("thrash", 1, true) or low:find("pounce", 1, true) then
                return true
            end
        end
        return false
    end

    local function GetDruidDebuffTag(sid, aName)
        if sid and DRUID_DEBUFF_IDS[sid] then return DRUID_DEBUFF_IDS[sid] end
        if aName then
            local low = aName:lower()
            if low:find("волшебн", 1, true) or low:find("faerie", 1, true) then return "ВО" end
            if low:find("увечь", 1, true) or low:find("mangle", 1, true) then return "УВЧ" end
            if low:find("лунный огонь", 1, true) or low:find("солнечн", 1, true) or low:find("рой насекомых", 1, true)
                or low:find("moonfire", 1, true) or low:find("sunfire", 1, true) or low:find("insect swarm", 1, true) then
                return "ДОТ"
            end
            if low:find("устраш", 1, true) or low:find("demoralizing", 1, true) then return "РЁВ" end
        end
        return nil
    end

    local function SafeTruthy(v)
        if v == nil or IsSecret(v) then return false end
        return v == true or v == 1
    end

    local function IsMyBuffsForeverActive()
        if _G.MyBuffsForeverDB and type(_G.MyBuffsForeverDB) == "table"
            and _G.MyBuffsForeverDB.general and _G.MyBuffsForeverDB.general.enabled == false then
            return false
        end
        if _G.MyBuffsForeverEventFrame or _G.MyBuffsForeverDB then return true end
        if C_AddOns and C_AddOns.IsAddOnLoaded then
            local ok, res = pcall(C_AddOns.IsAddOnLoaded, "MyBuffsForever")
            if ok and res == true then return true end
        end
        return false
    end

    MDM.RepositionUnitSubframes = function(uf)
        if not uf then return end
        local db = InitDB()
        local w = math.max(220, math.min(350, math.floor(tonumber(db.ufWidth) or DEFAULT_DB.ufWidth or 266)))
        local plaqueW = w - 48
        local barW = plaqueW - 42
        local xIn = uf._isTarget and 10 or 32
        local gapPerTile = 21
        local maxTiles = math.max(5, math.min(8, math.floor((barW + 6) / gapPerTile)))

        if uf.myDebuffHost and uf.plaque then
            local maxMy = math.max(5, math.min(8, math.floor((barW + 6) / 23)))
            uf.myDebuffHost:ClearAllPoints()
            uf.myDebuffHost:SetPoint("BOTTOMLEFT", uf.plaque, "TOPLEFT", xIn - 2, 7)
            uf.myDebuffHost:SetSize(barW + 4, 46)
            for mi = 1, 12 do
                local mt = uf.myDebuffSlots and uf.myDebuffSlots[mi]
                if mt then
                    local col = (mi - 1) % maxMy
                    local row = math.floor((mi - 1) / maxMy)
                    mt:ClearAllPoints()
                    mt:SetPoint("BOTTOMLEFT", uf.myDebuffHost, "BOTTOMLEFT", col * 23, row * 23)
                    if row >= 2 then mt:Hide() end
                end
            end
            if uf.myDebuffEngine then
                uf.myDebuffEngine:ClearAllPoints()
                uf.myDebuffEngine:SetPoint("BOTTOMLEFT", uf.plaque, "TOPLEFT", xIn - 2, 7)
                local setRW = uf.myDebuffEngine.SetFlowLayoutMaximumLineSize or uf.myDebuffEngine.SetAuraLayoutRowWidth
                if setRW then pcall(setRW, uf.myDebuffEngine, barW + 4) end
            end
        end

        local hasBuffs = (not IsMyBuffsForeverActive() and db.ufShowAuras == true) and (((uf._visibleBuffs or 0) > 0) or (uf.buffEngine and uf.buffEngine:IsShown() and true or false))
        local hasDebuffs = (not IsMyBuffsForeverActive() and db.ufShowAuras == true) and (((uf._visibleDebuffs or 0) > 0)
            or (uf.debuffEngine and uf.debuffEngine:IsShown() and true or false)
            or (uf.debuffOtherEngine and uf.debuffOtherEngine:IsShown() and true or false))
        local auraDropY = 4
        if uf.auraHost and db.ufShowAuras == true and not IsMyBuffsForeverActive() then
            uf.auraHost:ClearAllPoints()
            uf.auraHost:SetPoint("TOPLEFT", uf.plaque, "BOTTOMLEFT", xIn - 2, -2)
            uf.auraHost:SetSize(barW + 4, math.max(22, (hasBuffs and 20 or 0) + (hasDebuffs and 22 or 0)))
            local debuffY = hasBuffs and -21 or 0
            for ai = 1, 8 do
                if uf.debuffSlots and uf.debuffSlots[ai] then
                    uf.debuffSlots[ai]:ClearAllPoints()
                    uf.debuffSlots[ai]:SetPoint("TOPLEFT", uf.auraHost, "TOPLEFT", (ai - 1) * 21, debuffY)
                    if ai > maxTiles then uf.debuffSlots[ai]:Hide() end
                end
                if uf.buffSlots and uf.buffSlots[ai] then
                    uf.buffSlots[ai]:ClearAllPoints()
                    uf.buffSlots[ai]:SetPoint("TOPLEFT", uf.auraHost, "TOPLEFT", (ai - 1) * 21, 0)
                    if ai > maxTiles then uf.buffSlots[ai]:Hide() end
                end
            end
            if uf.buffEngine then
                uf.buffEngine:ClearAllPoints()
                uf.buffEngine:SetPoint("TOPLEFT", uf.auraHost, "TOPLEFT", 0, 0)
                local setRW = uf.buffEngine.SetFlowLayoutMaximumLineSize or uf.buffEngine.SetAuraLayoutRowWidth
                if setRW then pcall(setRW, uf.buffEngine, barW + 4) end
            end
            if uf.debuffEngine then
                uf.debuffEngine:ClearAllPoints()
                uf.debuffEngine:SetPoint("TOPLEFT", uf.auraHost, "TOPLEFT", 0, debuffY)
                local setRW = uf.debuffEngine.SetFlowLayoutMaximumLineSize or uf.debuffEngine.SetAuraLayoutRowWidth
                if setRW then pcall(setRW, uf.debuffEngine, barW + 4) end
            end
            if uf.debuffOtherEngine then
                uf.debuffOtherEngine:ClearAllPoints()
                uf.debuffOtherEngine:SetPoint("TOPLEFT", uf.auraHost, "TOPLEFT", 0, debuffY)
                local setRW = uf.debuffOtherEngine.SetFlowLayoutMaximumLineSize or uf.debuffOtherEngine.SetAuraLayoutRowWidth
                if setRW then pcall(setRW, uf.debuffOtherEngine, barW + 4) end
            end
            if hasBuffs then auraDropY = auraDropY + 21 end
            if hasDebuffs then auraDropY = auraDropY + 21 end
        end
        if uf.castBar then
            uf.castBar:SetSize(math.max(120, barW - 18), 17)
            uf.castBar:ClearAllPoints()
            uf.castBar:SetPoint("TOPLEFT", uf.plaque, "BOTTOMLEFT", xIn + 20, -auraDropY)
        end
    end

    -- Hoisted aura readers, extractors, and comparators (zero per-event closure allocations!)
    local function SafeExtractAuraFields(a)
        local ok, ic, appRaw, dispRaw, expRaw, durRaw, sidRaw, nmRaw, srcRaw, fromPlayerRaw, instID = pcall(function()
            return a.icon, a.applications, a.dispelName, a.expirationTime, a.duration,
                   a.spellId, a.name, a.sourceUnit, a.isFromPlayerOrPlayerPet, a.auraInstanceID
        end)
        if not ok then return false end
        return true, ic, appRaw, dispRaw, expRaw, durRaw, sidRaw, nmRaw, srcRaw, fromPlayerRaw, instID
    end

    local function SortHelpfulList(a, b)
        if a.isProc ~= b.isProc then return a.isProc end
        return a.idx < b.idx
    end

    local function SortHarmfulList(a, b)
        if a.isHarmful ~= b.isHarmful then return a.isHarmful end
        local da = (a.dispel and DISPEL_COLORS[a.dispel] ~= nil) or (a._onlyMineSort and a.isBleed) or (a._onlyMineSort and a.druidTag ~= nil)
        local dbp = (b.dispel and DISPEL_COLORS[b.dispel] ~= nil) or (b._onlyMineSort and b.isBleed) or (b._onlyMineSort and b.druidTag ~= nil)
        if da ~= dbp then return da end
        return a.idx < b.idx
    end

    local function ReadAuraListForUnit(unit, filter, isHarmful, onlyMine, seenMap)
        local list = {}
        local rawAuras = nil
        local sawRestricted = false
        if C_Secrets and C_Secrets.ShouldAurasBeSecret then
            local okSec, secVal = pcall(C_Secrets.ShouldAurasBeSecret)
            if okSec and secVal == true then
                sawRestricted = true
            end
        end
        local hasPlayerFilter = filter and (filter:find("PLAYER", 1, true) ~= nil)

        if C_UnitAuras and C_UnitAuras.GetUnitAuras then
            local okU, arr = pcall(C_UnitAuras.GetUnitAuras, unit, filter)
            if not okU then
                sawRestricted = true
            elseif type(arr) == "table" then
                if IsSecret(arr) or (canaccesstable and not canaccesstable(arr)) then
                    sawRestricted = true
                elseif #arr > 0 then
                    rawAuras = arr
                end
            end
        end

        local function AppendEntry(i, iconRaw, countRaw, countNum, dispel, expTime, durNum, sid, aName, isMine, instID)
            local instKey = SafeNum(instID)
            if seenMap and instKey then
                if seenMap[instKey] then return end
                seenMap[instKey] = true
            end
            local isProc = (not isHarmful) and sid and PROC_SPELL_IDS[sid] or false
            if not isProc and (not isHarmful) and aName then
                local low = aName:lower()
                if low:find("ясность", 1, true) or low:find("стремительность", 1, true) or low:find("затмен", 1, true) or low:find("берсерк", 1, true) then
                    isProc = true
                end
            end
            table.insert(list, {
                idx = i,
                rawIcon = iconRaw,
                rawCount = countRaw,
                count = countNum,
                dispel = dispel,
                expTime = expTime,
                durNum = durNum,
                sid = sid,
                aName = aName,
                isMine = isMine,
                instID = instID,
                filter = filter,
                isHarmful = isHarmful,
                isProc = isProc,
                isBleed = isHarmful and IsBleedAura(sid, aName) or false,
                druidTag = isHarmful and GetDruidDebuffTag(sid, aName) or nil,
                _onlyMineSort = onlyMine,
            })
        end

        local function CheckIsMine(fromPlayerRaw, src, instID)
            if hasPlayerFilter or (SafeBool(fromPlayerRaw) == true) or (src == "player") or (src == "pet") then
                return true
            end
            if src and UnitIsUnit then
                local okU, isPl = pcall(UnitIsUnit, src, "player")
                if okU and SafeBool(isPl) == true then return true end
            end
            if onlyMine and instID ~= nil and C_UnitAuras and C_UnitAuras.IsAuraFilteredOutByInstanceID then
                local pf = isHarmful and "HARMFUL|PLAYER" or "HELPFUL|PLAYER"
                local okF, filteredOut = pcall(C_UnitAuras.IsAuraFilteredOutByInstanceID, unit, instID, pf)
                if okF and SafeBool(filteredOut) == false then
                    return true
                end
            end
            return false
        end

        local function TryConsumeAuraTable(i, a)
            if type(a) ~= "table" then return end
            if IsSecret(a) or (canaccesstable and not canaccesstable(a)) then
                sawRestricted = true
                return
            end
            local okF, ic, appRaw, dispRaw, expRaw, durRaw, sidRaw, nmRaw, srcRaw, fromPlayerRaw, instID = SafeExtractAuraFields(a)
            if not okF then
                sawRestricted = true
                return
            end
            local src = SafeStr(srcRaw)
            local isMine = CheckIsMine(fromPlayerRaw, src, instID)
            if not onlyMine or isMine then
                AppendEntry(i, ic, appRaw, SafeNum(appRaw), SafeStr(dispRaw), SafeNum(expRaw), SafeNum(durRaw), SafeNum(sidRaw), SafeStr(nmRaw), isMine, instID)
            end
        end

        if rawAuras then
            for i = 1, #rawAuras do
                TryConsumeAuraTable(i, rawAuras[i])
            end
        end

        if #list == 0 and C_UnitAuras and C_UnitAuras.GetAuraDataByIndex then
            for i = 1, 40 do
                local ok, a = pcall(C_UnitAuras.GetAuraDataByIndex, unit, i, filter)
                if not ok then
                    sawRestricted = true
                    break
                end
                if a == nil then break end
                TryConsumeAuraTable(i, a)
            end
        end

        if #list == 0 and C_UnitAuras and C_UnitAuras.GetAuraSlots and C_UnitAuras.GetAuraDataBySlot then
            local okS, resSlots = pcall(function()
                return { C_UnitAuras.GetAuraSlots(unit, filter) }
            end)
            if not okS then
                sawRestricted = true
            elseif type(resSlots) == "table" then
                for si = 2, #resSlots do
                    local slotId = resSlots[si]
                    if slotId ~= nil then
                        local okD, a = pcall(C_UnitAuras.GetAuraDataBySlot, unit, slotId)
                        if not okD then
                            sawRestricted = true
                        elseif a ~= nil then
                            TryConsumeAuraTable(si - 1, a)
                        end
                    end
                end
            end
        end

        if #list == 0 and UnitAura then
            for i = 1, 40 do
                local ok, nm, ic, cnt, dType, dur, expRaw, srcRaw, _, _, sRaw = pcall(UnitAura, unit, i, filter)
                if not ok then
                    sawRestricted = true
                    break
                end
                if nm == nil then break end
                local src = SafeStr(srcRaw)
                local isMine = hasPlayerFilter or (src == "player") or (src == "pet")
                if not onlyMine or isMine then
                    AppendEntry(i, ic, cnt, SafeNum(cnt), SafeStr(dType), SafeNum(expRaw), SafeNum(dur), SafeNum(sRaw), SafeStr(nm), isMine, nil)
                end
            end
        end

        return list, sawRestricted
    end

    local function RenderAuraSlotsForUnit(unit, now, list, slots, isHarmful, onlyMine)
        if not isHarmful then
            table.sort(list, SortHelpfulList)
        else
            table.sort(list, SortHarmfulList)
        end

        local maxSlots = math.max(8, #slots)
        local shownCount = math.min(maxSlots, #list)
        for si = 1, maxSlots do
            local tile = slots[si]
            if tile then
                local item = list[si]
                if item then
                    tile._auraUnit = unit
                    tile._auraIdx = item.idx
                    tile._auraInstID = item.instID
                    tile._tileFilter = item.filter
                    tile._isHarmful = item.isHarmful
                    tile._sampleName = nil
                    tile._sampleDesc = nil
                    local okTex = false
                    if item.rawIcon ~= nil then
                        okTex = pcall(tile.icon.SetTexture, tile.icon, item.rawIcon)
                    end
                    if not okTex then
                        tile.icon:SetTexture(TEX_CAT_FALLBACK)
                    end

                    -- Stacks
                    if item.count and item.count > 1 then
                        tile.cntTxt:SetText(tostring(item.count))
                    elseif item.instID ~= nil and C_UnitAuras and C_UnitAuras.GetAuraApplicationDisplayCount and tile.cntTxt.SetFormattedText then
                        local okC, cStr = pcall(C_UnitAuras.GetAuraApplicationDisplayCount, unit, item.instID, 2, 99)
                        if okC and cStr ~= nil then
                            pcall(tile.cntTxt.SetFormattedText, tile.cntTxt, "%s", cStr)
                        else
                            tile.cntTxt:SetText("")
                        end
                    else
                        tile.cntTxt:SetText("")
                    end

                    -- Small bottom timer text ONLY (no giant Blizzard/OmniCC numbers over icon)
                    if item.expTime and item.expTime > now and now > 0 then
                        local rem = item.expTime - now
                        tile.durTxt:SetText(rem < 4 and string.format("%.1f", rem) or (rem >= 60 and (tostring(math.floor(rem / 60)) .. "м") or tostring(math.ceil(rem))))
                        if tile.cd then
                            if item.durNum and item.durNum > 0 and tile.cd.SetCooldown then
                                pcall(tile.cd.SetCooldown, tile.cd, item.expTime - item.durNum, item.durNum)
                                SuppressCooldownNumbers(tile.cd)
                                tile.cd:Show()
                            else
                                tile.cd:Hide()
                            end
                        end
                    else
                        tile.durTxt:SetText("")
                        local didCD = false
                        if tile.cd and item.instID ~= nil and C_UnitAuras and C_UnitAuras.GetAuraDuration and tile.cd.SetCooldownFromDurationObject then
                            local okGD, durObj = pcall(C_UnitAuras.GetAuraDuration, unit, item.instID)
                            if okGD and durObj ~= nil then
                                local okSC = pcall(tile.cd.SetCooldownFromDurationObject, tile.cd, durObj)
                                if okSC then
                                    SuppressCooldownNumbers(tile.cd)
                                    tile.cd:Show()
                                    didCD = true
                                end
                            end
                        end
                        if not didCD and tile.cd then tile.cd:Hide() end
                    end

                    if item.isHarmful then
                        local dc = item.dispel and DISPEL_COLORS[item.dispel]
                        if dc then
                            if tile.SetBackdropBorderColor then tile:SetBackdropBorderColor(dc[1], dc[2], dc[3], 1.0) end
                            tile.tagTxt:SetText(dc[4])
                            if tile.tagTxt.SetTextColor then tile.tagTxt:SetTextColor(dc[1], dc[2], dc[3], 1.0) end
                        elseif item.isBleed then
                            if tile.SetBackdropBorderColor then tile:SetBackdropBorderColor(0.94, 0.22, 0.24, 1.0) end
                            tile.tagTxt:SetText("КРВ")
                            if tile.tagTxt.SetTextColor then tile.tagTxt:SetTextColor(1.0, 0.38, 0.38, 1.0) end
                        elseif item.druidTag then
                            if tile.SetBackdropBorderColor then tile:SetBackdropBorderColor(1.0, 0.62, 0.16, 0.98) end
                            tile.tagTxt:SetText(item.druidTag)
                            if tile.tagTxt.SetTextColor then tile.tagTxt:SetTextColor(1.0, 0.78, 0.28, 1.0) end
                        elseif onlyMine then
                            if tile.SetBackdropBorderColor then tile:SetBackdropBorderColor(1.0, 0.62, 0.16, 0.98) end
                            tile.tagTxt:SetText("")
                        else
                            if tile.SetBackdropBorderColor then tile:SetBackdropBorderColor(0.84, 0.24, 0.22, 0.95) end
                            tile.tagTxt:SetText("")
                        end
                        if tile.procGlow then tile.procGlow:Hide() end
                    else
                        if onlyMine then
                            if tile.SetBackdropBorderColor then tile:SetBackdropBorderColor(0.24, 0.88, 0.44, 0.98) end
                            tile.tagTxt:SetText("БАФ")
                            if tile.tagTxt.SetTextColor then tile.tagTxt:SetTextColor(0.38, 0.98, 0.56, 1.0) end
                        else
                            tile.tagTxt:SetText("")
                            if item.isProc then
                                if tile.SetBackdropBorderColor then tile:SetBackdropBorderColor(1.0, 0.85, 0.20, 1.0) end
                            else
                                if tile.SetBackdropBorderColor then tile:SetBackdropBorderColor(0.72, 0.56, 0.28, 0.90) end
                            end
                        end
                        if item.isProc and tile.procGlow then
                            tile.procGlow:Show()
                        elseif tile.procGlow then
                            tile.procGlow:Hide()
                        end
                    end
                    tile:Show()
                else
                    tile:Hide()
                end
            end
        end
        return shownCount
    end

    MDM.UpdateUnitAuras = function(unit)
        local uf = (unit == "target") and MDM.targetUF or ((unit == "player") and MDM.playerUF or nil)
        if not uf or not uf.auraHost then return end
        local db = InitDB()
        if db.showUnitFrames == false or db.ufShowAuras ~= true or IsMyBuffsForeverActive() then
            uf.auraHost:Hide()
            if uf.myDebuffHost then uf.myDebuffHost:Hide() end
            BindEngineAuraStrip(uf.myDebuffEngine, nil, false)
            BindEngineAuraStrip(uf.buffEngine, nil, false)
            BindEngineAuraStrip(uf.debuffEngine, nil, false)
            BindEngineAuraStrip(uf.debuffOtherEngine, nil, false)
            uf._visibleBuffs, uf._visibleDebuffs = 0, 0
            MDM.RepositionUnitSubframes(uf)
            return
        end
        local exists = (unit == "player") or (UnitExists and SafeTruthy(UnitExists(unit)))
        if not exists then
            BindEngineAuraStrip(uf.myDebuffEngine, nil, false)
            BindEngineAuraStrip(uf.buffEngine, nil, false)
            BindEngineAuraStrip(uf.debuffEngine, nil, false)
            BindEngineAuraStrip(uf.debuffOtherEngine, nil, false)
            if MDM.ufMoverActive and uf._isTarget then
                uf.auraHost:Show()
                if uf.myDebuffHost then
                    uf.myDebuffHost:Show()
                    for mi = 1, #uf.myDebuffSlots do
                        local mt = uf.myDebuffSlots[mi]
                        if mi <= 2 and mt then
                            mt._sampleName = (mi == 1) and "Разорвать (Кровотечение)" or "Глубокая рана (Кровотечение)"
                            mt._sampleDesc = "Наши наложенные дебаффы и кровотечения"
                            mt.icon:SetTexture(mi == 1 and "Interface\\Icons\\Ability_GhoulFrenzy" or "Interface\\Icons\\Ability_Druid_Disembowel")
                            mt.durTxt:SetText(mi == 1 and "14" or "8")
                            mt.cntTxt:SetText("")
                            mt.tagTxt:SetText("|cffff5555КРВ|r")
                            if mt.SetBackdropBorderColor then mt:SetBackdropBorderColor(0.94, 0.22, 0.24, 1.0) end
                            if mt.cd then mt.cd:Hide() end
                            mt:Show()
                        elseif mt then
                            mt:Hide()
                        end
                    end
                end
                uf._visibleBuffs, uf._visibleDebuffs = 2, 1
                for i = 1, 8 do
                    local b = uf.buffSlots[i]
                    local d = uf.debuffSlots[i]
                    if i <= 2 and b then
                        b._sampleName = (i == 1) and "Ясность мысли (Прок)" or "Дикий рёв"
                        b._sampleDesc = "Пример отображения баффа/прока"
                        b.icon:SetTexture(i == 1 and "Interface\\Icons\\Spell_Shadow_ManaBurn" or "Interface\\Icons\\Ability_Druid_SkinTeeth")
                        b.durTxt:SetText(i == 1 and "12" or "24")
                        b.cntTxt:SetText("")
                        b.tagTxt:SetText("")
                        if i == 1 and b.procGlow then b.procGlow:Show() elseif b.procGlow then b.procGlow:Hide() end
                        if b.SetBackdropBorderColor then b:SetBackdropBorderColor(1.0, 0.84, 0.22, 1.0) end
                        if b.cd then b.cd:Hide() end
                        b:Show()
                    elseif b then
                        b:Hide()
                    end
                    if i == 1 and d then
                        d._sampleName = "Смертельная болезнь (Болезнь)"
                        d._sampleDesc = "Подсветка болезней/ядов/проклятий"
                        d.icon:SetTexture("Interface\\Icons\\Spell_Shadow_PlagueCloud")
                        d.durTxt:SetText("18")
                        d.cntTxt:SetText("2")
                        d.tagTxt:SetText("|cffffcc33БЛЗ|r")
                        if d.SetBackdropBorderColor then d:SetBackdropBorderColor(0.84, 0.62, 0.14, 1.0) end
                        if d.cd then d.cd:Hide() end
                        d:Show()
                    elseif d then
                        d:Hide()
                    end
                end
                MDM.RepositionUnitSubframes(uf)
                return
            end
            uf.auraHost:Hide()
            if uf.myDebuffHost then uf.myDebuffHost:Hide() end
            uf._visibleBuffs, uf._visibleDebuffs = 0, 0
            MDM.RepositionUnitSubframes(uf)
            return
        end

        uf.auraHost:Show()
        local now = (GetTime and SafeNum(GetTime())) or 0
        uf._lastAuraAt = now

        local canAtkEnemy = UnitCanAttack and UnitCanAttack("player", unit)
        local isAttackable = not IsSecret(canAtkEnemy) and (canAtkEnemy == true or canAtkEnemy == 1)

        local allHelpful, helpSec = ReadAuraListForUnit(unit, "HELPFUL", false, false)
        local allHarmful, harmSec = ReadAuraListForUnit(unit, "HARMFUL", true, false)

        if helpSec and uf._isTarget and uf.buffEngine then
            uf._visibleBuffs = RenderAuraSlotsForUnit(unit, now, {}, uf.buffSlots or {}, false, false)
            BindEngineAuraStrip(uf.buffEngine, unit, true)
            uf._visibleBuffs = math.max(uf._visibleBuffs or 0, 1)
        else
            uf._visibleBuffs = RenderAuraSlotsForUnit(unit, now, allHelpful, uf.buffSlots or {}, false, false)
            if uf._isTarget and uf.buffEngine then
                if #allHelpful > 0 then
                    BindEngineAuraStrip(uf.buffEngine, nil, false)
                else
                    BindEngineAuraStrip(uf.buffEngine, unit, true)
                end
            end
        end

        if uf._isTarget and isAttackable and uf.debuffOtherEngine and harmSec then
            BindEngineAuraStrip(uf.debuffEngine, nil, false)
            uf._visibleDebuffs = RenderAuraSlotsForUnit(unit, now, {}, uf.debuffSlots or {}, true, false)
            BindEngineAuraStrip(uf.debuffOtherEngine, unit, true)
            uf._visibleDebuffs = math.max(uf._visibleDebuffs or 0, 1)
        else
            BindEngineAuraStrip(uf.debuffOtherEngine, nil, false)
            if harmSec and uf._isTarget and uf.debuffEngine then
                uf._visibleDebuffs = RenderAuraSlotsForUnit(unit, now, {}, uf.debuffSlots or {}, true, false)
                BindEngineAuraStrip(uf.debuffEngine, unit, true)
                uf._visibleDebuffs = math.max(uf._visibleDebuffs or 0, 1)
            else
                uf._visibleDebuffs = RenderAuraSlotsForUnit(unit, now, allHarmful, uf.debuffSlots or {}, true, false)
                if uf._isTarget and uf.debuffEngine then
                    if #allHarmful > 0 then
                        BindEngineAuraStrip(uf.debuffEngine, nil, false)
                    else
                        BindEngineAuraStrip(uf.debuffEngine, unit, true)
                    end
                end
            end
        end

        if uf._isTarget and uf.myDebuffHost and uf.myDebuffSlots then
            local seenMine = {}
            local mineList, mineSec = ReadAuraListForUnit(unit, "HARMFUL|PLAYER", true, true, seenMine)
            if #mineList == 0 then
                mineList, mineSec = ReadAuraListForUnit(unit, "HARMFUL|PLAYER|INCLUDE_NAME_PLATE_ONLY", true, true, seenMine)
            end
            if #mineList == 0 then
                local p2, s2 = ReadAuraListForUnit(unit, "PLAYER|HARMFUL", true, true, seenMine)
                mineSec = mineSec or s2
                mineList = p2
            end
            local myBuffs, bSec = ReadAuraListForUnit(unit, "HELPFUL|PLAYER", false, true, seenMine)
            mineSec = mineSec or bSec
            if #myBuffs == 0 then
                myBuffs = ReadAuraListForUnit(unit, "PLAYER|HELPFUL", false, true, seenMine)
            end
            for _, bItem in ipairs(myBuffs) do
                table.insert(mineList, bItem)
            end
            if #mineList == 0 then
                local hFall, sFall = ReadAuraListForUnit(unit, "HARMFUL", true, true, {})
                local bFall, sbFall = ReadAuraListForUnit(unit, "HELPFUL", false, true, {})
                mineSec = mineSec or sFall or sbFall
                mineList = hFall
                for _, bItem in ipairs(bFall) do table.insert(mineList, bItem) end
            end
            if (mineSec or (#mineList == 0 and #allHarmful == 0)) and uf.myDebuffEngine then
                RenderAuraSlotsForUnit(unit, now, {}, uf.myDebuffSlots, true, true)
                uf.myDebuffHost:Hide()
                BindEngineAuraStrip(uf.myDebuffEngine, unit, true)
            else
                if #mineList == 0 and #allHarmful > 0 and isAttackable and not uf.myDebuffEngine then
                    mineList = allHarmful
                end
                local myCnt = RenderAuraSlotsForUnit(unit, now, mineList, uf.myDebuffSlots, true, true)
                if myCnt > 0 then
                    uf.myDebuffHost:Show()
                    BindEngineAuraStrip(uf.myDebuffEngine, nil, false)
                elseif uf.myDebuffEngine then
                    uf.myDebuffHost:Hide()
                    BindEngineAuraStrip(uf.myDebuffEngine, unit, true)
                else
                    uf.myDebuffHost:Hide()
                    BindEngineAuraStrip(uf.myDebuffEngine, nil, false)
                end
            end
        end
        MDM.RepositionUnitSubframes(uf)
    end

    MDM.UpdateUnitCastbar = function(unit)
        local uf = (unit == "target") and MDM.targetUF or ((unit == "player") and MDM.playerUF or nil)
        if not uf or not uf.castBar then return end
        local cb = uf.castBar
        cb._unit = unit
        local db = InitDB()
        if db.showUnitFrames == false or db.ufShowCastbar == false then
            cb._casting = false
            cb._usingDurationObj = false
            cb._isPreview = false
            cb:Hide()
            return
        end
        local exists = (unit == "player") or (UnitExists and SafeBool(UnitExists(unit)) == true)
        local hasCast, rawName, safeName, rawTex, startMS, endMS, notInt, isChan, durObj = false, nil, nil, nil, nil, nil, false, false, nil
        if exists and UnitCastingInfo then
            local ok, n, _, tx, sMS, eMS, _, _, ni = pcall(UnitCastingInfo, unit)
            if ok and n ~= nil then
                hasCast = true
                rawName = n
                safeName = SafeStr(n)
                rawTex = tx
                startMS = SafeNum(sMS)
                endMS = SafeNum(eMS)
                notInt = (SafeBool(ni) == true)
                isChan = false
                if UnitCastingDuration then
                    local okD, dObj = pcall(UnitCastingDuration, unit)
                    if okD and dObj ~= nil then durObj = dObj end
                end
            end
        end
        if exists and not hasCast and UnitChannelInfo then
            local ok, n, _, tx, sMS, eMS, _, ni = pcall(UnitChannelInfo, unit)
            if ok and n ~= nil then
                hasCast = true
                rawName = n
                safeName = SafeStr(n)
                rawTex = tx
                startMS = SafeNum(sMS)
                endMS = SafeNum(eMS)
                notInt = (SafeBool(ni) == true)
                isChan = true
                if UnitChannelDuration then
                    local okD, dObj = pcall(UnitChannelDuration, unit)
                    if okD and dObj ~= nil then durObj = dObj end
                end
            end
        end
        if hasCast then
            cb._casting = true
            cb._isPreview = false
            cb._channel = isChan
            cb._startSec = startMS and (startMS / 1000.0) or nil
            cb._endSec = endMS and (endMS / 1000.0) or nil
            cb._usingDurationObj = false

            local okIc = (rawTex ~= nil) and pcall(cb.icon.SetTexture, cb.icon, rawTex)
            if not okIc then cb.icon:SetTexture(TEX_CAT_FALLBACK) end

            if safeName then
                cb.spellTxt:SetText((notInt and "[Щит] " or "") .. safeName)
            elseif cb.spellTxt.SetFormattedText then
                local okST = pcall(cb.spellTxt.SetFormattedText, cb.spellTxt, "%s", rawName)
                if not okST then cb.spellTxt:SetText("Заклинание...") end
            else
                cb.spellTxt:SetText("Заклинание...")
            end

            if isChan then
                if cb.SetStatusBarColor then cb:SetStatusBarColor(0.24, 0.84, 0.48, 0.96) end
            elseif notInt then
                if cb.SetStatusBarColor then cb:SetStatusBarColor(0.58, 0.62, 0.70, 0.96) end
            elseif unit == "target" then
                if cb.SetStatusBarColor then cb:SetStatusBarColor(0.92, 0.30, 0.20, 0.96) end
            else
                if cb.SetStatusBarColor then cb:SetStatusBarColor(0.96, 0.68, 0.18, 0.96) end
            end

            if (not cb._startSec or not cb._endSec) and durObj ~= nil and cb.SetTimerDuration then
                local dir = Enum and Enum.StatusBarTimerDirection and (isChan and Enum.StatusBarTimerDirection.RemainingTime or Enum.StatusBarTimerDirection.ElapsedTime)
                local okTD = pcall(cb.SetTimerDuration, cb, durObj, nil, dir)
                if okTD then
                    cb._usingDurationObj = true
                    if cb.spark then cb.spark:Hide() end
                    if cb.timeTxt then cb.timeTxt:SetText("") end
                end
            end
            if not cb._usingDurationObj and (not cb._startSec or not cb._endSec) then
                if cb.SetMinMaxValues then cb:SetMinMaxValues(0, 1) end
                if cb.SetValue then cb:SetValue(1) end
                if cb.timeTxt then cb.timeTxt:SetText("") end
                if cb.spark then cb.spark:Hide() end
            end
            MDM.RepositionUnitSubframes(uf)
            cb:Show()
        elseif MDM.ufMoverActive then
            cb._casting = false
            cb._usingDurationObj = false
            cb._isPreview = true
            cb.icon:SetTexture("Interface\\Icons\\Spell_Nature_HealingTouch")
            cb.spellTxt:SetText(uf._isTarget and "Каст цели (образец)" or "Полоска каста (образец)")
            cb.timeTxt:SetText("1.4s")
            if cb.SetMinMaxValues then cb:SetMinMaxValues(0, 100) end
            if cb.SetValue then cb:SetValue(62) end
            if cb.SetStatusBarColor then cb:SetStatusBarColor(0.96, 0.68, 0.18, 0.96) end
            if cb.spark then cb.spark:Hide() end
            MDM.RepositionUnitSubframes(uf)
            cb:Show()
        else
            cb._casting = false
            cb._usingDurationObj = false
            cb._isPreview = false
            cb:Hide()
        end
    end

    MDM.LayoutUnitFrame = function(uf)
        if not uf then return end
        local db = InitDB()
        local w = math.max(220, math.min(350, math.floor(tonumber(db.ufWidth) or DEFAULT_DB.ufWidth or 266)))
        local sc = math.max(0.65, math.min(1.60, tonumber(db.ufScale) or DEFAULT_DB.ufScale or 1.0))
        if not (InCombatLockdown and InCombatLockdown()) then
            uf:SetSize(w, 76)
            if uf.SetScale then uf:SetScale(sc) end
        end
        local plaqueW = w - 48
        local barW = plaqueW - 42
        local xIn = uf._isTarget and 10 or 32
        if uf.plaque then uf.plaque:SetSize(plaqueW, 72) end
        if uf.hpTray then uf.hpTray:SetSize(barW + 4, 20) end
        if uf.pwTray then uf.pwTray:SetSize(barW + 4, 15) end
        if uf.hpBar then uf.hpBar:SetSize(barW, 16) end
        if uf.powerBar then uf.powerBar:SetSize(barW, 11) end
        if uf.secManaBar then uf.secManaBar:SetSize(barW, 4) end
        if uf.nameTxt and uf.lvlBadge and uf.plaque then
            uf.nameTxt:ClearAllPoints()
            if uf._isTarget then
                uf.nameTxt:SetPoint("LEFT", uf.lvlBadge, "RIGHT", 5, 0)
                uf.nameTxt:SetPoint("RIGHT", uf.plaque, "RIGHT", -24, 0)
            else
                uf.nameTxt:SetPoint("LEFT", uf.plaque, "LEFT", xIn, 0)
                uf.nameTxt:SetPoint("TOP", uf.plaque, "TOP", 0, -11)
                uf.nameTxt:SetPoint("RIGHT", uf.lvlBadge, "LEFT", -4, 0)
            end
        end
        MDM.RepositionUnitSubframes(uf)
    end

    MDM.ApplyUnitFrameSkin = function()
        local skin = GetActiveUFSkin()
        for _, uf in ipairs({ MDM.playerUF, MDM.targetUF }) do
            if uf then
                MDM.LayoutUnitFrame(uf)
                if uf.bodyTex and skin.ufBodyTex then uf.bodyTex:SetTexture(skin.ufBodyTex) end
                if uf.ringTex and skin.ufRingTex then uf.ringTex:SetTexture(skin.ufRingTex) end
                if uf.eliteTex and skin.ufEliteTex then uf.eliteTex:SetTexture(skin.ufEliteTex) end
                if uf.hpTray and skin.trayTex then uf.hpTray:SetTexture(skin.trayTex) end
                if uf.pwTray and skin.trayTex then uf.pwTray:SetTexture(skin.trayTex) end
                if uf.castBar and uf.castBar.trayTex and skin.trayTex then uf.castBar.trayTex:SetTexture(skin.trayTex) end
                if uf.castBar and uf.castBar.SetBackdropBorderColor and skin.barEdge then
                    uf.castBar:SetBackdropBorderColor(skin.barEdge[1], skin.barEdge[2], skin.barEdge[3], 0.94)
                end
                if uf.castBar and uf.castBar.iconWrap and uf.castBar.iconWrap.SetBackdropBorderColor and skin.barEdge then
                    uf.castBar.iconWrap:SetBackdropBorderColor(skin.barEdge[1], skin.barEdge[2], skin.barEdge[3], 0.94)
                end
                if uf.lvlBadge and uf.lvlBadge.SetBackdropBorderColor and skin.barEdge then
                    uf.lvlBadge:SetBackdropBorderColor(skin.barEdge[1], skin.barEdge[2], skin.barEdge[3], 0.90)
                end
            end
        end
    end

    MDM.UpdateUnitFrames = function()
        MDM.UpdateUnitFrame("player")
        MDM.UpdateUnitFrame("target")
        if MDM.UpdateUnitAuras then
            MDM.UpdateUnitAuras("player")
            MDM.UpdateUnitAuras("target")
        end
        if MDM.UpdateUnitCastbar then
            MDM.UpdateUnitCastbar("player")
            MDM.UpdateUnitCastbar("target")
        end
        if MDM.ufMoverActive and MDM.targetUF and not (UnitExists and SafeBool(UnitExists("target")) == true) then
            local tu = MDM.targetUF
            if tu.nameTxt then
                tu.nameTxt:SetText("Цель (образец)")
                if tu.nameTxt.SetTextColor then tu.nameTxt:SetTextColor(1.0, 0.48, 0.42, 1.0) end
            end
            if tu.lvlTxt then tu.lvlTxt:SetText("40") end
            if tu.hpBar then
                if tu.hpBar.SetMinMaxValues then tu.hpBar:SetMinMaxValues(0, 100) end
                if tu.hpBar.SetValue then tu.hpBar:SetValue(82) end
                if tu.hpBar.SetStatusBarColor then tu.hpBar:SetStatusBarColor(0.86, 0.22, 0.24, 0.96) end
            end
            if tu.hpValTxt then tu.hpValTxt:SetText("980") end
            if tu.hpPctTxt then tu.hpPctTxt:SetText("82.0%") end
            if tu.powerBar then
                if tu.powerBar.SetMinMaxValues then tu.powerBar:SetMinMaxValues(0, 100) end
                if tu.powerBar.SetValue then tu.powerBar:SetValue(64) end
                if tu.powerBar.SetStatusBarColor then tu.powerBar:SetStatusBarColor(0.16, 0.52, 0.96, 0.96) end
                if tu.powerBar.SetAlpha then tu.powerBar:SetAlpha(1.0) end
            end
            if tu.pwTxt then tu.pwTxt:SetText("64%") end
            if tu.eliteTex then tu.eliteTex:Show() end
        end
    end

    MDM.SetUFSkin = function(skinId)
        local db = InitDB()
        local numIdx = tonumber(skinId)
        if numIdx and UF_SKIN_ORDER[numIdx + 1] then
            skinId = UF_SKIN_ORDER[numIdx + 1]
        end
        if skinId ~= "auto" and not UF_SKINS[skinId] and not (PANEL_SKINS and PANEL_SKINS[skinId]) then
            return false
        end
        db.ufSkin = skinId
        MDM.ApplyUnitFrameSkin()
        if MDM.RefreshUFSettingsUI then MDM.RefreshUFSettingsUI() end
        local info = UF_SKINS[skinId] or (PANEL_SKINS and PANEL_SKINS[skinId])
        if PrintMsg and info then
            PrintMsg("Скин портретов: |cffdca77f" .. tostring(info.name or skinId) .. "|r")
        end
        return true
    end

    MDM.SetUFSize = function(scale, width)
        if InCombatLockdown and InCombatLockdown() then
            if PrintMsg then PrintMsg("Нельзя менять размер рамок портретов в бою.") end
            return false
        end
        local db = InitDB()
        if scale ~= nil then
            db.ufScale = math.max(0.65, math.min(1.60, tonumber(scale) or 1.0))
        end
        if width ~= nil then
            db.ufWidth = math.max(220, math.min(350, math.floor(tonumber(width) or 266)))
        end
        MDM.LayoutUnitFrame(MDM.playerUF)
        MDM.LayoutUnitFrame(MDM.targetUF)
        if MDM.RefreshUFSettingsUI then MDM.RefreshUFSettingsUI() end
        return true
    end

    MDM.SetUFLocked = function(locked)
        local db = InitDB()
        db.ufLocked = locked and true or false
        if db.ufLocked and MDM.ufMoverActive then
            MDM.SetUFMoverMode(false)
        end
        if MDM.RefreshUFSettingsUI then MDM.RefreshUFSettingsUI() end
        return db.ufLocked
    end

    MDM.SetUFMoverMode = function(active)
        if InCombatLockdown and InCombatLockdown() then
            if PrintMsg then PrintMsg("Нельзя менять режим перемещения в бою.") end
            return false
        end
        local db = InitDB()
        local on = active and true or false
        if on then db.ufLocked = false end
        MDM.ufMoverActive = on
        for _, uf in ipairs({ MDM.playerUF, MDM.targetUF }) do
            if uf and uf.moverBox then
                if on then uf.moverBox:Show() else uf.moverBox:Hide() end
            end
        end
        if MDM.targetUF then
            if on then
                if UnregisterUnitWatch then pcall(UnregisterUnitWatch, MDM.targetUF) end
                if db.showUnitFrames ~= false then MDM.targetUF:Show() end
            else
                if db.showUnitFrames ~= false and RegisterUnitWatch then pcall(RegisterUnitWatch, MDM.targetUF) end
                if not (UnitExists and SafeBool(UnitExists("target")) == true) or db.showUnitFrames == false then
                    MDM.targetUF:Hide()
                end
            end
        end
        MDM.UpdateUnitFrames()
        if MDM.RefreshUFSettingsUI then MDM.RefreshUFSettingsUI() end
        return true
    end

    MDM.SetUnitFramesEnabled = function(enabled)
        if InCombatLockdown and InCombatLockdown() then
            if PrintMsg then PrintMsg("Нельзя переключать рамки портретов в бою.") end
            return false
        end
        local db = InitDB()
        db.showUnitFrames = enabled and true or false
        if not MDM.playerUF or not MDM.targetUF then
            MDM.InitUnitFrames()
        end
        if db.showUnitFrames then
            if MDM.playerUF then MDM.playerUF:Show() end
            if MDM.targetUF then
                if RegisterUnitWatch and not MDM.ufMoverActive then pcall(RegisterUnitWatch, MDM.targetUF) end
                if (UnitExists and SafeBool(UnitExists("target")) == true) or MDM.ufMoverActive then
                    MDM.targetUF:Show()
                else
                    MDM.targetUF:Hide()
                end
            end
            MDM.SyncReplacedUnitFrames(true)
            MDM.UpdateUnitFrames()
        else
            if MDM.ufMoverActive then MDM.ufMoverActive = false end
            if MDM.playerUF then MDM.playerUF:Hide() end
            if MDM.targetUF then
                if UnregisterUnitWatch then pcall(UnregisterUnitWatch, MDM.targetUF) end
                MDM.targetUF:Hide()
            end
            MDM.SyncReplacedUnitFrames(false)
        end
        if MDM.RefreshUFSettingsUI then MDM.RefreshUFSettingsUI() end
    end

    MDM.ResetUnitFramePositions = function()
        if InCombatLockdown and InCombatLockdown() then return end
        local db = InitDB()
        db.ufScale = DEFAULT_DB.ufScale or 1.0
        db.ufWidth = DEFAULT_DB.ufWidth or 266
        db.playerUFPoint = { DEFAULT_DB.playerUFPoint[1], DEFAULT_DB.playerUFPoint[2], DEFAULT_DB.playerUFPoint[3], DEFAULT_DB.playerUFPoint[4], DEFAULT_DB.playerUFPoint[5] }
        db.targetUFPoint = { DEFAULT_DB.targetUFPoint[1], DEFAULT_DB.targetUFPoint[2], DEFAULT_DB.targetUFPoint[3], DEFAULT_DB.targetUFPoint[4], DEFAULT_DB.targetUFPoint[5] }
        MDM.LayoutUnitFrame(MDM.playerUF)
        MDM.LayoutUnitFrame(MDM.targetUF)
        if MDM.playerUF then
            MDM.playerUF:ClearAllPoints()
            MDM.playerUF:SetPoint(db.playerUFPoint[1], _G[db.playerUFPoint[2]] or UIParent, db.playerUFPoint[3], db.playerUFPoint[4], db.playerUFPoint[5])
        end
        if MDM.targetUF then
            MDM.targetUF:ClearAllPoints()
            MDM.targetUF:SetPoint(db.targetUFPoint[1], _G[db.targetUFPoint[2]] or UIParent, db.targetUFPoint[3], db.targetUFPoint[4], db.targetUFPoint[5])
        end
        if MDM.RefreshUFSettingsUI then MDM.RefreshUFSettingsUI() end
    end

    MDM.RefreshUFSettingsUI = function()
        if not ufSettingsFrame then return end
        local db = InitDB()
        local curSkin = db.ufSkin or "auto"
        for i = 1, #UF_SKIN_ORDER do
            local sid = UF_SKIN_ORDER[i]
            local card = ufSettingsFrame.skinCards[i]
            local active = (curSkin == sid)
            if card and card.SetBackdropBorderColor then
                if active then
                    card:SetBackdropBorderColor(0.863, 0.655, 0.498, 1.0)
                    if card.SetBackdropColor then card:SetBackdropColor(0.863, 0.655, 0.498, 0.16) end
                else
                    card:SetBackdropBorderColor(0.720, 0.780, 0.920, 0.16)
                    if card.SetBackdropColor then card:SetBackdropColor(0.031, 0.039, 0.063, 0.98) end
                end
            end
            if card and card.statusTxt then
                card.statusTxt:SetText(active and "|cff4ade80Активен|r" or "|cff8c96a8Выбрать|r")
            end
        end
        local pct = math.floor((db.ufScale or 1.0) * 100 + 0.5)
        if ufSettingsFrame.scaleHdr then
            ufSettingsFrame.scaleHdr:SetText("Масштаб портретов: |cffdca77f" .. tostring(pct) .. "%|r")
        end
        if ufSettingsFrame.scaleBtns then
            for _, item in ipairs(ufSettingsFrame.scaleBtns) do
                if item.btn and item.btn.SetVariant then
                    item.btn:SetVariant((math.abs((db.ufScale or 1.0) - item.val) < 0.02) and "amber" or "slate")
                end
            end
        end
        local cw = math.floor(db.ufWidth or 266)
        if ufSettingsFrame.widthHdr then
            ufSettingsFrame.widthHdr:SetText("Ширина рамок: |cffdca77f" .. tostring(cw) .. " px|r")
        end
        if ufSettingsFrame.widthBtns then
            for _, item in ipairs(ufSettingsFrame.widthBtns) do
                if item.btn and item.btn.SetVariant then
                    item.btn:SetVariant((math.abs(cw - item.val) <= 2) and "amber" or "slate")
                end
            end
        end
        if ufSettingsFrame.lockBtn then
            local lck = (db.ufLocked == true)
            ufSettingsFrame.lockBtn:SetPillText(lck and "Фиксация: Закреплены" or "Фиксация: Свободны")
            ufSettingsFrame.lockBtn:SetVariant(lck and "bronze" or "slate")
        end
        if ufSettingsFrame.moverBtn then
            local mv = (MDM.ufMoverActive == true)
            ufSettingsFrame.moverBtn:SetPillText(mv and "Перемещение: Вкл" or "Перемещение: Выкл")
            ufSettingsFrame.moverBtn:SetVariant(mv and "amber" or "slate")
        end
        if ufSettingsFrame.visBtn then
            local on = (db.showUnitFrames ~= false)
            ufSettingsFrame.visBtn:SetPillText(on and "Портреты: Показаны" or "Портреты: Скрыты")
            ufSettingsFrame.visBtn:SetVariant(on and "amber" or "crimson")
        end
        if ufSettingsFrame.secManaBtn then
            local sm = (db.ufShowSecMana ~= false)
            ufSettingsFrame.secManaBtn:SetPillText(sm and "Доп. мана в форме: Вкл" or "Доп. мана в форме: Выкл")
            ufSettingsFrame.secManaBtn:SetVariant(sm and "amber" or "slate")
        end
        if ufSettingsFrame.aurasBtn then
            if IsMyBuffsForeverActive() then
                ufSettingsFrame.aurasBtn:SetPillText("Ауры: MyBuffsForever")
                ufSettingsFrame.aurasBtn:SetVariant("slate")
            else
                local au = (db.ufShowAuras == true)
                ufSettingsFrame.aurasBtn:SetPillText(au and "Баффы / Болезни: Вкл" or "Баффы / Болезни: Выкл")
                ufSettingsFrame.aurasBtn:SetVariant(au and "amber" or "slate")
            end
        end
        if ufSettingsFrame.castBtn then
            local cbOn = (db.ufShowCastbar ~= false)
            ufSettingsFrame.castBtn:SetPillText(cbOn and "Полоса каста: Вкл" or "Полоса каста: Выкл")
            ufSettingsFrame.castBtn:SetVariant(cbOn and "amber" or "slate")
        end
    end

    MDM.OpenUFSettingsFrame = function()
        if not LDWTheme then return end
        if not ufSettingsFrame then
            local ufDb = InitDB()
            local f = CreateFrame("Frame", "LookDruWarUFSettingsFrame", UIParent, BACKDROP_TEMPLATE)
            f:SetSize(412, 624)
            local ufPt = type(ufDb.ufSettingsPoint) == "table" and type(ufDb.ufSettingsPoint[1]) == "string" and ufDb.ufSettingsPoint or nil
            if ufPt then
                f:SetPoint(ufPt[1], _G[ufPt[2]] or UIParent, ufPt[3] or ufPt[1], SafeNum(ufPt[4]) or 0, SafeNum(ufPt[5]) or 0)
            else
                f:SetPoint("CENTER", UIParent, "CENTER", 0, 10)
            end
            f:SetFrameStrata("DIALOG")
            f:SetClampedToScreen(true)
            f:EnableMouse(true)
            f:SetMovable(true)
            f:RegisterForDrag("LeftButton")
            f:SetScript("OnDragStart", function(self) self:StartMoving() end)
            f:SetScript("OnDragStop", function(self)
                self:StopMovingOrSizing()
                local p, _, rp, x, y = self:GetPoint()
                if type(p) == "string" and type(rp) == "string" then
                    InitDB().ufSettingsPoint = { p, "UIParent", rp, math.floor((SafeNum(x) or 0) + 0.5), math.floor((SafeNum(y) or 0) + 0.5) }
                end
            end)
            LDWTheme.ApplyGlassSkin(f, true)
            if MDM.PrepareDialogWindow then MDM.PrepareDialogWindow(f) end

            local title = f:CreateFontString(nil, "OVERLAY")
            title:SetPoint("TOPLEFT", 16, -14)
            LDWTheme.ApplyFont(title, "bold", 13.5)
            title:SetText("|cffffffffНастройка рамок портретов|r")

            local sub = f:CreateFontString(nil, "OVERLAY")
            sub:SetPoint("TOPLEFT", 16, -33)
            LDWTheme.ApplyFont(sub, "regular", 10.5)
            sub:SetText("|cff8c96a86 скинов (3 базовых + 3 новых), размер, перетаскивание и фиксация|r")

            local closeBtn = LDWTheme.CreateCloseBtn(f, 24, function()
                if MDM.ufMoverActive then MDM.SetUFMoverMode(false) end
                f:Hide()
            end)
            closeBtn:SetPoint("TOPRIGHT", -12, -12)

            local secSkins = f:CreateFontString(nil, "OVERLAY")
            secSkins:SetPoint("TOPLEFT", 16, -58)
            LDWTheme.ApplyFont(secSkins, "semibold", 11.5)
            secSkins:SetText("СКИН РАМОК ИГРОКА И ЦЕЛИ")

            f.skinCards = {}
            for i = 1, #UF_SKIN_ORDER do
                local sid = UF_SKIN_ORDER[i]
                local info = UF_SKINS[sid] or (PANEL_SKINS and PANEL_SKINS[sid])
                local card = CreateFrame("Button", nil, f, BACKDROP_TEMPLATE)
                card:SetSize(380, 44)
                card:SetPoint("TOPLEFT", 16, -78 - (i - 1) * 48)
                LDWTheme.ApplyWellSkin(card)

                local swFrame = CreateFrame("Frame", nil, card, BACKDROP_TEMPLATE)
                swFrame:SetSize(64, 28)
                swFrame:SetPoint("LEFT", 8, 0)
                local col = info and info.barEdge or { 0.82, 0.58, 0.25, 0.9 }
                LDWTheme.ApplyBackdrop(swFrame, 0.08, 0.05, 0.03, 0.95, col[1], col[2], col[3], 0.85, 1)
                local swTex = swFrame:CreateTexture(nil, "ARTWORK")
                swTex:SetPoint("TOPLEFT", 2, -2); swTex:SetPoint("BOTTOMRIGHT", -2, 2)
                local previewTex = (info and (info.ufBodyTex or info.artTex)) or LDW_UI.skinFeralCatUFBody
                swTex:SetTexture(previewTex)

                local st = card:CreateFontString(nil, "OVERLAY")
                st:SetPoint("TOPRIGHT", -10, -8)
                LDWTheme.ApplyFont(st, "semibold", 10.5)
                card.statusTxt = st

                local cName = card:CreateFontString(nil, "OVERLAY")
                cName:SetPoint("TOPLEFT", swFrame, "TOPRIGHT", 10, 2)
                cName:SetPoint("RIGHT", st, "LEFT", -6, 0)
                cName:SetJustifyH("LEFT")
                LDWTheme.ApplyFont(cName, "bold", 11.5)
                cName:SetText("|cffffffff" .. tostring(info and info.name or sid) .. "|r")

                local cDesc = card:CreateFontString(nil, "OVERLAY")
                cDesc:SetPoint("TOPLEFT", swFrame, "TOPRIGHT", 10, -14)
                cDesc:SetPoint("RIGHT", -10, 0)
                cDesc:SetJustifyH("LEFT")
                if cDesc.SetWordWrap then cDesc:SetWordWrap(false) end
                LDWTheme.ApplyFont(cDesc, "regular", 9.5)
                cDesc:SetTextColor(1, 1, 1, 0.56)
                cDesc:SetText(tostring(info and info.desc or ""))

                card:SetScript("OnClick", function() MDM.SetUFSkin(sid) end)
                f.skinCards[i] = card
            end

            local scaleHdr = f:CreateFontString(nil, "OVERLAY")
            scaleHdr:SetPoint("TOPLEFT", 16, -374)
            LDWTheme.ApplyFont(scaleHdr, "semibold", 11.5)
            f.scaleHdr = scaleHdr

            local minusS = LDWTheme.CreatePillBtn(f, { width = 28, height = 24, text = "-", variant = "slate", fontSize = 12 }, function()
                local db = InitDB()
                MDM.SetUFSize((db.ufScale or 1.0) - 0.05, nil)
            end, "Уменьшить масштаб на 5%")
            minusS:SetPoint("TOPLEFT", 16, -394)

            f.scaleBtns = {}
            local scPresets = { 0.75, 0.90, 1.00, 1.15, 1.30 }
            for si = 1, #scPresets do
                local v = scPresets[si]
                local b = LDWTheme.CreatePillBtn(f, {
                    width = 58, height = 24, text = tostring(math.floor(v * 100 + 0.5)) .. "%", variant = "slate", fontSize = 10.5,
                }, function()
                    MDM.SetUFSize(v, nil)
                end)
                b:SetPoint("TOPLEFT", 48 + (si - 1) * 62, -394)
                table.insert(f.scaleBtns, { val = v, btn = b })
            end

            local plusS = LDWTheme.CreatePillBtn(f, { width = 28, height = 24, text = "+", variant = "amber", fontSize = 12 }, function()
                local db = InitDB()
                MDM.SetUFSize((db.ufScale or 1.0) + 0.05, nil)
            end, "Увеличить масштаб на 5%")
            plusS:SetPoint("TOPLEFT", 360, -394)

            local widthHdr = f:CreateFontString(nil, "OVERLAY")
            widthHdr:SetPoint("TOPLEFT", 16, -428)
            LDWTheme.ApplyFont(widthHdr, "semibold", 11.5)
            f.widthHdr = widthHdr

            f.widthBtns = {}
            local wPresets = { { w = 236, lbl = "Компакт (236)" }, { w = 266, lbl = "Стандарт (266)" }, { w = 310, lbl = "Широкие (310)" } }
            for wi = 1, #wPresets do
                local wp = wPresets[wi]
                local wb = LDWTheme.CreatePillBtn(f, {
                    width = 122, height = 24, text = wp.lbl, variant = "slate", fontSize = 10.5,
                }, function()
                    MDM.SetUFSize(nil, wp.w)
                end)
                wb:SetPoint("TOPLEFT", 16 + (wi - 1) * 129, -448)
                table.insert(f.widthBtns, { val = wp.w, btn = wb })
            end

            local lockBtn = LDWTheme.CreatePillBtn(f, { width = 186, height = 26, text = "Фиксация: Свободны", variant = "slate", fontSize = 11 }, function()
                local db = InitDB()
                MDM.SetUFLocked(not (db.ufLocked == true))
            end)
            lockBtn:SetPoint("TOPLEFT", 16, -484)
            f.lockBtn = lockBtn

            local moverBtn = LDWTheme.CreatePillBtn(f, { width = 186, height = 26, text = "Перемещение: Выкл", variant = "slate", fontSize = 11 }, function()
                MDM.SetUFMoverMode(not (MDM.ufMoverActive == true))
            end, "Показать рамки игрока и цели с якорями для перетаскивания мышью")
            moverBtn:SetPoint("TOPLEFT", 210, -484)
            f.moverBtn = moverBtn

            local visBtn = LDWTheme.CreatePillBtn(f, { width = 186, height = 26, text = "Портреты: Показаны", variant = "amber", fontSize = 11 }, function()
                local db = InitDB()
                MDM.SetUnitFramesEnabled(db.showUnitFrames == false)
            end)
            visBtn:SetPoint("TOPLEFT", 16, -516)
            f.visBtn = visBtn

            local secManaBtn = LDWTheme.CreatePillBtn(f, { width = 186, height = 26, text = "Доп. мана в форме: Вкл", variant = "amber", fontSize = 11 }, function()
                local db = InitDB()
                db.ufShowSecMana = (db.ufShowSecMana == false)
                MDM.UpdateUnitFrames()
                MDM.RefreshUFSettingsUI()
            end)
            secManaBtn:SetPoint("TOPLEFT", 210, -516)
            f.secManaBtn = secManaBtn

            local aurasBtn = LDWTheme.CreatePillBtn(f, { width = 186, height = 26, text = "Баффы / Болезни: Выкл", variant = "slate", fontSize = 11 }, function()
                local db = InitDB()
                if IsMyBuffsForeverActive() then
                    db.ufShowAuras = false
                    if PrintMsg then PrintMsg("Ауры на портретах и плейтах управляются аддоном MyBuffsForever (/mybuffs).") end
                else
                    db.ufShowAuras = not (db.ufShowAuras == true)
                end
                MDM.UpdateUnitFrames()
                MDM.RefreshUFSettingsUI()
            end)
            aurasBtn:SetPoint("TOPLEFT", 16, -548)
            f.aurasBtn = aurasBtn

            local castBtn = LDWTheme.CreatePillBtn(f, { width = 186, height = 26, text = "Полоса каста: Вкл", variant = "amber", fontSize = 11 }, function()
                local db = InitDB()
                db.ufShowCastbar = (db.ufShowCastbar == false)
                MDM.UpdateUnitFrames()
                MDM.RefreshUFSettingsUI()
            end)
            castBtn:SetPoint("TOPLEFT", 210, -548)
            f.castBtn = castBtn

            local alignBtn = LDWTheme.CreatePillBtn(f, { width = 186, height = 24, text = "Выровнять симметрично", variant = "bronze", fontSize = 10.5 }, function()
                MDM.ResetUnitFramePositions()
                if PrintMsg then PrintMsg("Рамки игрока и цели выровнены симметрично.") end
            end)
            alignBtn:SetPoint("TOPLEFT", 16, -582)

            local closeFoot = LDWTheme.CreatePillBtn(f, { width = 186, height = 24, text = "Закрыть", variant = "crimson", fontSize = 10.5 }, function()
                if MDM.ufMoverActive then MDM.SetUFMoverMode(false) end
                f:Hide()
            end)
            closeFoot:SetPoint("TOPLEFT", 210, -582)

            if _G.UISpecialFrames and type(_G.UISpecialFrames) == "table" then
                table.insert(_G.UISpecialFrames, "LookDruWarUFSettingsFrame")
            end
            f:Hide()
            ufSettingsFrame = f
        end
        if MDM.CloseOtherDialogs then MDM.CloseOtherDialogs("LookDruWarUFSettingsFrame") end
        MDM.RefreshUFSettingsUI()
        ufSettingsFrame:Show()
        if ufSettingsFrame.Raise then pcall(ufSettingsFrame.Raise, ufSettingsFrame) end
    end

    MDM.InitUnitFrames = function()
        if not MDM.playerUF then
            MDM.playerUF = BuildUnitFrame("player", "LookDruWarPlayerUF", false)
        end
        if not MDM.targetUF then
            MDM.targetUF = BuildUnitFrame("target", "LookDruWarTargetUF", true)
        end
        local db = InitDB()
        if not (InCombatLockdown and InCombatLockdown()) then
            local pp = (type(db.playerUFPoint) == "table" and type(db.playerUFPoint[1]) == "string") and db.playerUFPoint or DEFAULT_DB.playerUFPoint
            MDM.playerUF:ClearAllPoints()
            MDM.playerUF:SetPoint(pp[1], _G[pp[2]] or UIParent, pp[3], SafeNum(pp[4]) or 0, SafeNum(pp[5]) or 0)
            local tp = (type(db.targetUFPoint) == "table" and type(db.targetUFPoint[1]) == "string") and db.targetUFPoint or DEFAULT_DB.targetUFPoint
            MDM.targetUF:ClearAllPoints()
            MDM.targetUF:SetPoint(tp[1], _G[tp[2]] or UIParent, tp[3], SafeNum(tp[4]) or 0, SafeNum(tp[5]) or 0)
        end
        MDM.ApplyUnitFrameSkin()
        if db.showUnitFrames == false then
            MDM.playerUF:Hide()
            if UnregisterUnitWatch then pcall(UnregisterUnitWatch, MDM.targetUF) end
            MDM.targetUF:Hide()
            MDM.SyncReplacedUnitFrames(false)
        else
            MDM.playerUF:Show()
            if RegisterUnitWatch then pcall(RegisterUnitWatch, MDM.targetUF) end
            if not (UnitExists and SafeBool(UnitExists("target")) == true) then
                MDM.targetUF:Hide()
            else
                MDM.targetUF:Show()
            end
            MDM.SyncReplacedUnitFrames(true)
            MDM.UpdateUnitFrames()
        end

        if not MDM._ufUnitWatcher then
            local function AttachUnitWatcher(ufFrame, watchUnit)
                if not ufFrame then return end
                local wEv = CreateFrame("Frame")
                local unitEvents = {
                    "UNIT_AURA",
                    "UNIT_HEALTH", "UNIT_MAXHEALTH",
                    "UNIT_POWER_UPDATE", "UNIT_POWER_FREQUENT", "UNIT_DISPLAYPOWER",
                    "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_FAILED",
                    "UNIT_SPELLCAST_INTERRUPTED", "UNIT_SPELLCAST_DELAYED",
                    "UNIT_SPELLCAST_CHANNEL_START", "UNIT_SPELLCAST_CHANNEL_UPDATE", "UNIT_SPELLCAST_CHANNEL_STOP",
                }
                for _, evName in ipairs(unitEvents) do
                    if wEv.RegisterUnitEvent then
                        pcall(wEv.RegisterUnitEvent, wEv, evName, watchUnit)
                    elseif wEv.RegisterEvent then
                        pcall(wEv.RegisterEvent, wEv, evName)
                    end
                end
                wEv:SetScript("OnEvent", function(_, evName, argU)
                    local d = InitDB()
                    if d.showUnitFrames == false then return end
                    local uStr = SafeStr(argU)
                    if uStr and uStr ~= watchUnit then return end
                    if evName == "UNIT_AURA" then
                        MDM.UpdateUnitAuras(watchUnit)
                    elseif evName:find("UNIT_SPELLCAST", 1, true) then
                        MDM.UpdateUnitCastbar(watchUnit)
                    else
                        MDM.UpdateUnitFrame(watchUnit)
                    end
                end)
                ufFrame._unitWatcher = wEv
            end
            AttachUnitWatcher(MDM.playerUF, "player")
            AttachUnitWatcher(MDM.targetUF, "target")
            if MDM.targetUF then
                MDM.targetUF:HookScript("OnShow", function(self)
                    if self._inOnShow then return end
                    self._inOnShow = true
                    MDM.UpdateUnitFrame("target")
                    MDM.UpdateUnitAuras("target")
                    MDM.UpdateUnitCastbar("target")
                    self._inOnShow = false
                end)
                local pollEl = 0
                MDM.targetUF:HookScript("OnUpdate", function(self, elapsed)
                    pollEl = pollEl + (elapsed or 0)
                    if pollEl >= 0.50 then
                        pollEl = 0
                        if not MDM.ufMoverActive and UnitExists and SafeTruthy(UnitExists("target")) then
                            local now = (GetTime and SafeNum(GetTime())) or 0
                            if not self._lastAuraAt or (now - self._lastAuraAt) >= 0.45 then
                                MDM.UpdateUnitAuras("target")
                            end
                            if not (self.castBar and self.castBar._casting) then
                                MDM.UpdateUnitCastbar("target")
                            end
                        end
                    end
                end)
            end
            MDM._ufUnitWatcher = true
        end
    end

    MDM._ufHelpers = {
        UF_SKINS                = UF_SKINS,
        UF_SKIN_ORDER           = UF_SKIN_ORDER,
        GetActiveUFSkin         = GetActiveUFSkin,
        ReadAuraListForUnit     = ReadAuraListForUnit,
        RenderAuraSlotsForUnit  = RenderAuraSlotsForUnit,
        CreateEngineAuraStrip   = CreateEngineAuraStrip,
        BindEngineAuraStrip     = BindEngineAuraStrip,
        SuppressCooldownNumbers = SuppressCooldownNumbers,
        FormatCompactVal        = FormatCompactVal,
        SafeTruthy              = SafeTruthy,
        DISPEL_COLORS           = DISPEL_COLORS,
    }
end
