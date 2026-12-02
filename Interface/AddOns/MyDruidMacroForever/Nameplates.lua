-- ============================================================================
-- MyDruidMacroForever: Signature Enemy NamePlates (Midnight 12.1 / Forever 16001)
-- Syncs with panel/UF skin (Moon Guardian / Feral Cat / Emerald Dream),
-- displays obsidian+bronze/gold HP bar, our applied DoTs/Bleeds above plate,
-- target Combo Points, and interruptible CastBar with "СБИТЬ!" badge.
-- ============================================================================

local _, ns = ...
local MDM = (type(ns) == "table" and ns.MDM) or _G.MyDruidMacroForeverNS or _G.LookDruWarNS
if not MDM or not MDM._ufCtx then return end

local ctx               = MDM._ufCtx
local InitDB            = ctx.InitDB
local GetActiveSkin     = ctx.GetActiveSkin
local PANEL_SKINS       = ctx.PANEL_SKINS
local PrintMsg          = ctx.PrintMsg
local ApplyBarFiraFont  = ctx.ApplyBarFiraFont
local SafeNum           = ctx.SafeNum
local SafeStr           = ctx.SafeStr
local SafeBool          = ctx.SafeBool
local IsSecret          = ctx.IsSecret
local TEX_WHITE         = ctx.TEX_WHITE
local TEX_CAT_FALLBACK  = ctx.TEX_CAT_FALLBACK
local BACKDROP_TEMPLATE = ctx.BACKDROP_TEMPLATE
local DEFAULT_DB        = ctx.DEFAULT_DB
local LDW_UI            = ctx.LDW_UI

do
    local helpers                = MDM._ufHelpers or {}
    local UF_SKINS               = helpers.UF_SKINS
    local GetActiveUFSkin        = helpers.GetActiveUFSkin
    local ReadAuraListForUnit     = helpers.ReadAuraListForUnit
    local RenderAuraSlotsForUnit  = helpers.RenderAuraSlotsForUnit
    local CreateEngineAuraStrip   = helpers.CreateEngineAuraStrip
    local BindEngineAuraStrip     = helpers.BindEngineAuraStrip
    local SuppressCooldownNumbers = helpers.SuppressCooldownNumbers
    local FormatCompactVal       = helpers.FormatCompactVal
    local SafeTruthy             = helpers.SafeTruthy

    local function ResolveActiveNPSkin()
        local db = InitDB()
        local choice = db.npSkin or "auto"
        if choice == "auto" then
            if GetActiveUFSkin then
                return GetActiveUFSkin()
            end
            return GetActiveSkin()
        end
        if UF_SKINS and UF_SKINS[choice] then
            return UF_SKINS[choice]
        end
        if PANEL_SKINS and PANEL_SKINS[choice] then
            return PANEL_SKINS[choice]
        end
        return GetActiveSkin()
    end

    local function ShouldYieldToExternalNameplates()
        local isLoaded = C_AddOns and C_AddOns.IsAddOnLoaded or IsAddOnLoaded
        if isLoaded then
            local ok, loaded = pcall(isLoaded, "EllesmereUINameplates")
            if ok and loaded then return true end
        end
        return _G.EllesmereNameplates_NS ~= nil
    end

    local function IsPlateForbidden(plate)
        if not plate then return true end
        if IsSecret(plate) then return true end
        if plate.IsForbidden then
            local okF, forb = pcall(plate.IsForbidden, plate)
            if okF and SafeBool(forb) == true then return true end
        end
        return false
    end

    local function SuppressBlizzardUnitFrame(plate)
        if IsPlateForbidden(plate) then return end
        local uf = plate.UnitFrame
        if not uf or IsPlateForbidden(uf) then return end

        if not uf._mdmAlphaHooked and hooksecurefunc then
            uf._mdmAlphaHooked = true
            hooksecurefunc(uf, "SetAlpha", function(self, a)
                if self._mdmSuppressing and not self._mdmInAlphaHook and a and a > 0.01 then
                    self._mdmInAlphaHook = true
                    pcall(self.SetAlpha, self, 0)
                    self._mdmInAlphaHook = nil
                end
            end)
        end

        uf._mdmSuppressing = true
        if uf.SetAlpha then pcall(uf.SetAlpha, uf, 0) end

        -- Keep Blizzard click hit-box intact on plate & uf; only silence visual widgets and regions
        if not uf._mdmParkedChildren then uf._mdmParkedChildren = {} end
        if uf.GetChildren then
            local children = { uf:GetChildren() }
            for i = 1, #children do
                local ch = children[i]
                if ch and ch ~= plate._mdmPlate and ch ~= uf.WidgetContainer and ch ~= uf.SoftTargetFrame and not IsPlateForbidden(ch) then
                    local isProt = ch.IsProtected and SafeBool(ch:IsProtected()) == true
                    if not isProt then
                        if not uf._mdmParkedChildren[ch] then
                            uf._mdmParkedChildren[ch] = ch.GetAlpha and SafeNum(ch:GetAlpha()) or 1
                        end
                        if ch.SetAlpha then pcall(ch.SetAlpha, ch, 0) end
                    end
                end
            end
        end
        if not uf._mdmParkedRegions then uf._mdmParkedRegions = {} end
        if uf.GetRegions then
            local regs = { uf:GetRegions() }
            for i = 1, #regs do
                local rg = regs[i]
                if rg and not IsPlateForbidden(rg) then
                    if not uf._mdmParkedRegions[rg] then
                        uf._mdmParkedRegions[rg] = rg.GetAlpha and SafeNum(rg:GetAlpha()) or 1
                    end
                    if rg.SetAlpha then pcall(rg.SetAlpha, rg, 0) end
                end
            end
        end
    end

    local function ReclaimBlizzardUnitFrame(plate)
        if IsPlateForbidden(plate) then return end
        local uf = plate.UnitFrame
        if not uf or IsPlateForbidden(uf) then return end
        uf._mdmSuppressing = false
        if uf.SetAlpha then pcall(uf.SetAlpha, uf, 1) end
        if uf._mdmParkedChildren then
            for ch, origA in pairs(uf._mdmParkedChildren) do
                if ch and not IsPlateForbidden(ch) and ch.SetAlpha then
                    pcall(ch.SetAlpha, ch, origA or 1)
                end
            end
        end
        if uf._mdmParkedRegions then
            for rg, origA in pairs(uf._mdmParkedRegions) do
                if rg and not IsPlateForbidden(rg) and rg.SetAlpha then
                    pcall(rg.SetAlpha, rg, origA or 1)
                end
            end
        end
    end

    local activePlates = {} -- [unitToken] = np
    local plateByBlizz = {} -- [blizzPlate] = np
    local freePool     = {} -- array of reusable np frames
    local MAX_NP_DOTS  = 8

    local npDriver     = nil
    local timerActive  = false
    local timerElapsed = 0

    local function CreateDotTile(parent)
        local tile = CreateFrame("Frame", nil, parent, BACKDROP_TEMPLATE)
        tile:SetSize(18, 18)
        if tile.EnableMouse then tile:EnableMouse(false) end
        if tile.SetBackdrop then
            tile:SetBackdrop({
                bgFile   = TEX_WHITE,
                edgeFile = TEX_WHITE,
                tile = false, edgeSize = 1,
                insets = { left = 1, right = 1, top = 1, bottom = 1 },
            })
            tile:SetBackdropColor(0.04, 0.05, 0.08, 0.96)
            tile:SetBackdropBorderColor(0.86, 0.66, 0.44, 0.95)
        end

        local ic = tile:CreateTexture(nil, "ARTWORK")
        ic:SetPoint("TOPLEFT", 1, -1)
        ic:SetPoint("BOTTOMRIGHT", -1, 1)
        if ic.SetTexCoord then ic:SetTexCoord(0.08, 0.92, 0.08, 0.92) end
        tile.icon = ic

        local cd = CreateFrame("Cooldown", nil, tile, "CooldownFrameTemplate")
        cd:SetAllPoints(ic)
        if cd.SetDrawEdge then cd:SetDrawEdge(false) end
        if cd.SetSwipeColor then cd:SetSwipeColor(0, 0, 0, 0.62) end
        if SuppressCooldownNumbers then SuppressCooldownNumbers(cd) end
        tile.cd = cd

        local txtFrame = CreateFrame("Frame", nil, tile)
        txtFrame:SetAllPoints(tile)
        if txtFrame.SetFrameLevel and tile.GetFrameLevel then
            txtFrame:SetFrameLevel((tile:GetFrameLevel() or 5) + 4)
        end

        local tagTxt = txtFrame:CreateFontString(nil, "OVERLAY")
        ApplyBarFiraFont(tagTxt, 6.5, "bold")
        tagTxt:SetPoint("TOP", txtFrame, "TOP", 0, -1)
        if tagTxt.SetShadowOffset then tagTxt:SetShadowOffset(1, -1) end
        tile.tagTxt = tagTxt

        local durTxt = txtFrame:CreateFontString(nil, "OVERLAY")
        ApplyBarFiraFont(durTxt, 8.5, "bold")
        durTxt:SetPoint("BOTTOM", txtFrame, "BOTTOM", 0, -1)
        if durTxt.SetTextColor then durTxt:SetTextColor(1.0, 0.96, 0.80, 1.0) end
        if durTxt.SetShadowOffset then durTxt:SetShadowOffset(1, -1) end
        tile.durTxt = durTxt

        local cntTxt = txtFrame:CreateFontString(nil, "OVERLAY")
        ApplyBarFiraFont(cntTxt, 7.5, "bold")
        cntTxt:SetPoint("BOTTOMRIGHT", txtFrame, "BOTTOMRIGHT", 0, 0)
        if cntTxt.SetTextColor then cntTxt:SetTextColor(1.0, 1.0, 1.0, 1.0) end
        if cntTxt.SetShadowOffset then cntTxt:SetShadowOffset(1, -1) end
        tile.cntTxt = cntTxt

        tile:Hide()
        return tile
    end

    local function EnsureNPDotEngine(np)
        if not np or np.dotEngine or not np.hpBox or not CreateEngineAuraStrip then return end
        local db = InitDB()
        local w = math.max(110, math.min(220, math.floor(tonumber(db.npWidth) or DEFAULT_DB.npWidth or 148)))
        local dotEng = CreateEngineAuraStrip(np.hpBox, {
            groupKey    = "mdmNPDots",
            filter      = "HARMFUL|PLAYER|INCLUDE_NAME_PLATE_ONLY",
            size        = 18,
            spacing     = 2,
            maxCount    = MAX_NP_DOTS,
            rowWidth    = w,
            anchorPoint = "BOTTOMLEFT",
            growthH     = "Right",
            growthV     = "Up",
            clickable   = false,
            noTooltip   = true,
            borderColor = { 1.0, 0.44, 0.16, 0.98 },
            fontDurSize = 8.5,
            fontCntSize = 7.5,
            point       = { "BOTTOMLEFT", np.hpBox, "TOPLEFT", 0, 17 },
        })
        if dotEng then
            dotEng:ClearAllPoints()
            dotEng:SetPoint("BOTTOMLEFT", np.hpBox, "TOPLEFT", 0, 17)
            np.dotEngine = dotEng
        end
    end

    local function BuildNameplateFrame()
        local np = CreateFrame("Frame", nil, UIParent)
        np:SetSize(148, 42)
        if np.EnableMouse then np:EnableMouse(false) end
        if np.SetFrameStrata then np:SetFrameStrata("LOW") end

        -- Outer Glow / Target Frame
        local targetGlow = CreateFrame("Frame", nil, np, BACKDROP_TEMPLATE)
        targetGlow:SetPoint("TOPLEFT", np, "TOPLEFT", -3, 3)
        targetGlow:SetPoint("BOTTOMRIGHT", np, "BOTTOMRIGHT", 3, -3)
        if targetGlow.EnableMouse then targetGlow:EnableMouse(false) end
        if targetGlow.SetBackdrop then
            targetGlow:SetBackdrop({
                bgFile   = nil,
                edgeFile = TEX_WHITE,
                tile = false, edgeSize = 2,
                insets = { left = 0, right = 0, top = 0, bottom = 0 },
            })
            targetGlow:SetBackdropBorderColor(1.0, 0.82, 0.28, 0.96)
        end
        targetGlow:Hide()
        np.targetGlow = targetGlow

        -- Left / Right Target Chevrons (vector chevron texture instead of missing font glyphs)
        local chevTex = (LDW_UI and LDW_UI.chevron) or TEX_WHITE
        local chevL = targetGlow:CreateTexture(nil, "OVERLAY")
        chevL:SetSize(11, 11)
        chevL:SetPoint("RIGHT", targetGlow, "LEFT", -2, 0)
        chevL:SetTexture(chevTex)
        if chevL.SetTexCoord then chevL:SetTexCoord(0, 0, 1, 0, 0, 1, 1, 1) end
        if chevL.SetVertexColor then chevL:SetVertexColor(1.0, 0.84, 0.30, 1.0) end
        np.chevL = chevL

        local chevR = targetGlow:CreateTexture(nil, "OVERLAY")
        chevR:SetSize(11, 11)
        chevR:SetPoint("LEFT", targetGlow, "RIGHT", 2, 0)
        chevR:SetTexture(chevTex)
        if chevR.SetTexCoord then chevR:SetTexCoord(0, 1, 1, 1, 0, 0, 1, 0) end
        if chevR.SetVertexColor then chevR:SetVertexColor(1.0, 0.84, 0.30, 1.0) end
        np.chevR = chevR

        -- Health Box (Carved Obsidian & Skin Border)
        local hpBox = CreateFrame("Frame", nil, np, BACKDROP_TEMPLATE)
        hpBox:SetSize(148, 14)
        hpBox:SetPoint("CENTER", np, "CENTER", 0, 0)
        if hpBox.EnableMouse then hpBox:EnableMouse(false) end
        if hpBox.SetBackdrop then
            hpBox:SetBackdrop({
                bgFile   = TEX_WHITE,
                edgeFile = TEX_WHITE,
                tile = false, edgeSize = 1,
                insets = { left = 1, right = 1, top = 1, bottom = 1 },
            })
            hpBox:SetBackdropColor(0.035, 0.042, 0.068, 0.94)
            hpBox:SetBackdropBorderColor(0.86, 0.66, 0.44, 0.92)
        end
        np.hpBox = hpBox

        local trayBg = hpBox:CreateTexture(nil, "BACKGROUND")
        trayBg:SetPoint("TOPLEFT", 1, -1)
        trayBg:SetPoint("BOTTOMRIGHT", -1, 1)
        trayBg:SetAlpha(0.32)
        np.trayBg = trayBg

        local hpBar = CreateFrame("StatusBar", nil, hpBox)
        hpBar:SetPoint("TOPLEFT", hpBox, "TOPLEFT", 1, -1)
        hpBar:SetPoint("BOTTOMRIGHT", hpBox, "BOTTOMRIGHT", -1, 1)
        if hpBar.EnableMouse then hpBar:EnableMouse(false) end
        hpBar:SetStatusBarTexture(TEX_WHITE)
        if hpBar.SetMinMaxValues then hpBar:SetMinMaxValues(0, 100) end
        if hpBar.SetValue then hpBar:SetValue(100) end
        if hpBar.SetStatusBarColor then hpBar:SetStatusBarColor(0.86, 0.22, 0.24, 0.96) end
        np.hpBar = hpBar

        -- Top Inner Bevel Highlight
        local glint = hpBar:CreateTexture(nil, "OVERLAY")
        glint:SetPoint("TOPLEFT", hpBar, "TOPLEFT", 0, 0)
        glint:SetPoint("TOPRIGHT", hpBar, "TOPRIGHT", 0, 0)
        glint:SetHeight(1)
        if glint.SetColorTexture then
            glint:SetColorTexture(1, 1, 1, 0.18)
        else
            glint:SetTexture(TEX_WHITE)
            if glint.SetVertexColor then glint:SetVertexColor(1, 1, 1, 0.18) end
        end
        np.glint = glint

        -- HP Text (Right inside bar)
        local hpTxt = hpBar:CreateFontString(nil, "OVERLAY")
        ApplyBarFiraFont(hpTxt, 8.5, "bold")
        hpTxt:SetPoint("RIGHT", hpBar, "RIGHT", -3, 0)
        hpTxt:SetJustifyH("RIGHT")
        if hpTxt.SetTextColor then hpTxt:SetTextColor(1, 1, 1, 0.98) end
        if hpTxt.SetShadowOffset then hpTxt:SetShadowOffset(1, -1) end
        np.hpTxt = hpTxt

        -- Name + Level/Elite Badge above HP bar
        local lvlTxt = hpBox:CreateFontString(nil, "OVERLAY")
        ApplyBarFiraFont(lvlTxt, 8.5, "bold")
        lvlTxt:SetPoint("BOTTOMRIGHT", hpBox, "TOPRIGHT", 0, 3)
        lvlTxt:SetJustifyH("RIGHT")
        if lvlTxt.SetShadowOffset then lvlTxt:SetShadowOffset(1, -1) end
        np.lvlTxt = lvlTxt

        local nameTxt = hpBox:CreateFontString(nil, "OVERLAY")
        ApplyBarFiraFont(nameTxt, 9.5, "bold")
        nameTxt:SetPoint("BOTTOMLEFT", hpBox, "TOPLEFT", 1, 3)
        nameTxt:SetPoint("RIGHT", lvlTxt, "LEFT", -4, 0)
        nameTxt:SetJustifyH("LEFT")
        if nameTxt.SetWordWrap then nameTxt:SetWordWrap(false) end
        if nameTxt.SetShadowOffset then nameTxt:SetShadowOffset(1, -1) end
        np.nameTxt = nameTxt

        -- Raid Marker (Left of HP box)
        local raidIcon = hpBox:CreateTexture(nil, "OVERLAY")
        raidIcon:SetSize(16, 16)
        raidIcon:SetPoint("RIGHT", hpBox, "LEFT", -4, 0)
        raidIcon:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcons")
        raidIcon:Hide()
        np.raidIcon = raidIcon

        -- Leaf / Skin Crest Accent on Target/Elite (Right of chevron so it never overlaps)
        local leafOrnament = hpBox:CreateTexture(nil, "OVERLAY")
        leafOrnament:SetSize(14, 14)
        leafOrnament:SetPoint("LEFT", chevR, "RIGHT", 2, 0)
        leafOrnament:Hide()
        np.leafOrnament = leafOrnament

        -- Optional MyDeathNoteForever KOS / PvP Score tag integrated neatly above Nameplate
        local kosTxt = hpBox:CreateFontString(nil, "OVERLAY")
        ApplyBarFiraFont(kosTxt, 7.5, "bold")
        kosTxt:SetPoint("BOTTOMLEFT", nameTxt, "TOPLEFT", 0, 1)
        if kosTxt.SetShadowOffset then kosTxt:SetShadowOffset(1, -1) end
        kosTxt:Hide()
        np.kosTxt = kosTxt

        -- Our Applied DoTs / Bleeds Strip ABOVE Name
        local dotHost = CreateFrame("Frame", nil, hpBox)
        dotHost:SetSize(148, 20)
        dotHost:SetPoint("BOTTOMLEFT", hpBox, "TOPLEFT", 0, 17)
        if dotHost.EnableMouse then dotHost:EnableMouse(false) end
        dotHost:Hide()
        np.dotHost = dotHost

        np.dotSlots = {}
        for di = 1, MAX_NP_DOTS do
            local tile = CreateDotTile(dotHost)
            tile:SetPoint("BOTTOMLEFT", dotHost, "BOTTOMLEFT", (di - 1) * 19, 0)
            np.dotSlots[di] = tile
        end

        -- Native 12.1 CustomAuraContainer for combat/secret player debuffs, bleeds & DoTs on plates
        EnsureNPDotEngine(np)

        -- Target Combo Points Pips (1..5) directly below HP box
        local cpHost = CreateFrame("Frame", nil, hpBox)
        cpHost:SetSize(148, 5)
        cpHost:SetPoint("TOPLEFT", hpBox, "BOTTOMLEFT", 0, -2)
        if cpHost.EnableMouse then cpHost:EnableMouse(false) end
        cpHost:Hide()
        np.cpHost = cpHost
        np.cpPips = {}
        for pi = 1, 5 do
            local pBg = cpHost:CreateTexture(nil, "BACKGROUND")
            pBg:SetSize(26, 4)
            if pBg.SetColorTexture then pBg:SetColorTexture(0.06, 0.08, 0.12, 0.90)
            else pBg:SetTexture(TEX_WHITE); if pBg.SetVertexColor then pBg:SetVertexColor(0.06, 0.08, 0.12, 0.90) end end
            local pFill = cpHost:CreateTexture(nil, "ARTWORK")
            pFill:SetAllPoints(pBg)
            if pFill.SetColorTexture then pFill:SetColorTexture(1.0, 0.80, 0.22, 0.98)
            else pFill:SetTexture(TEX_WHITE); if pFill.SetVertexColor then pFill:SetVertexColor(1.0, 0.80, 0.22, 0.98) end end
            pFill:Hide()
            np.cpPips[pi] = { bg = pBg, fill = pFill }
        end

        -- CastBar below HP/CP
        local castBar = CreateFrame("StatusBar", nil, hpBox, BACKDROP_TEMPLATE)
        castBar:SetSize(130, 10)
        castBar:SetPoint("TOPLEFT", hpBox, "BOTTOMLEFT", 18, -3)
        if castBar.EnableMouse then castBar:EnableMouse(false) end
        castBar:SetStatusBarTexture(TEX_WHITE)
        if castBar.SetBackdrop then
            castBar:SetBackdrop({
                bgFile   = TEX_WHITE,
                edgeFile = TEX_WHITE,
                tile = false, edgeSize = 1,
                insets = { left = 1, right = 1, top = 1, bottom = 1 },
            })
            castBar:SetBackdropColor(0.03, 0.04, 0.07, 0.95)
            castBar:SetBackdropBorderColor(0.86, 0.66, 0.44, 0.95)
        end
        if castBar.SetMinMaxValues then castBar:SetMinMaxValues(0, 1) end
        if castBar.SetValue then castBar:SetValue(0) end

        local iconWrap = CreateFrame("Frame", nil, castBar, BACKDROP_TEMPLATE)
        iconWrap:SetSize(15, 15)
        iconWrap:SetPoint("TOPRIGHT", castBar, "TOPLEFT", -3, 2)
        if iconWrap.EnableMouse then iconWrap:EnableMouse(false) end
        if iconWrap.SetBackdrop then
            iconWrap:SetBackdrop({
                bgFile   = TEX_WHITE,
                edgeFile = TEX_WHITE,
                tile = false, edgeSize = 1,
                insets = { left = 1, right = 1, top = 1, bottom = 1 },
            })
            iconWrap:SetBackdropColor(0.04, 0.05, 0.08, 0.96)
            iconWrap:SetBackdropBorderColor(0.86, 0.66, 0.44, 0.96)
        end
        local cIcon = iconWrap:CreateTexture(nil, "ARTWORK")
        cIcon:SetPoint("TOPLEFT", 1, -1)
        cIcon:SetPoint("BOTTOMRIGHT", -1, 1)
        if cIcon.SetTexCoord then cIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92) end
        castBar.iconWrap = iconWrap
        castBar.icon = cIcon

        local spark = castBar:CreateTexture(nil, "OVERLAY")
        spark:SetSize(4, 14)
        spark:SetTexture("Interface\\CastingBar\\UI-CastingBar-Spark")
        if spark.SetBlendMode then spark:SetBlendMode("ADD") end
        spark:Hide()
        castBar.spark = spark

        local spellTxt = castBar:CreateFontString(nil, "OVERLAY")
        ApplyBarFiraFont(spellTxt, 8, "bold")
        spellTxt:SetPoint("LEFT", castBar, "LEFT", 3, 0)
        spellTxt:SetPoint("RIGHT", castBar, "RIGHT", -28, 0)
        spellTxt:SetJustifyH("LEFT")
        if spellTxt.SetWordWrap then spellTxt:SetWordWrap(false) end
        if spellTxt.SetShadowOffset then spellTxt:SetShadowOffset(1, -1) end
        castBar.spellTxt = spellTxt

        local timeTxt = castBar:CreateFontString(nil, "OVERLAY")
        ApplyBarFiraFont(timeTxt, 8, "bold")
        timeTxt:SetPoint("RIGHT", castBar, "RIGHT", -2, 0)
        timeTxt:SetJustifyH("RIGHT")
        if timeTxt.SetShadowOffset then timeTxt:SetShadowOffset(1, -1) end
        castBar.timeTxt = timeTxt

        local kickBadge = castBar:CreateFontString(nil, "OVERLAY")
        ApplyBarFiraFont(kickBadge, 8, "bold")
        kickBadge:SetPoint("LEFT", castBar, "RIGHT", 4, 0)
        if kickBadge.SetTextColor then kickBadge:SetTextColor(0.28, 0.96, 1.0, 1.0) end
        if kickBadge.SetShadowOffset then kickBadge:SetShadowOffset(1, -1) end
        kickBadge:SetText("СБИТЬ!")
        kickBadge:Hide()
        castBar.kickBadge = kickBadge

        castBar:Hide()
        np.castBar = castBar
        np:Hide()
        return np
    end

    local function AcquireNPFrame()
        local np = table.remove(freePool)
        if not np then
            np = BuildNameplateFrame()
        else
            EnsureNPDotEngine(np)
        end
        return np
    end

    local function LayoutAndSkinNP(np)
        if not np then return end
        local db = InitDB()
        local skin = ResolveActiveNPSkin()
        local w = math.max(110, math.min(220, math.floor(tonumber(db.npWidth) or DEFAULT_DB.npWidth or 148)))
        local sc = math.max(0.70, math.min(1.60, tonumber(db.npScale) or DEFAULT_DB.npScale or 1.0))
        local edge = skin and skin.barEdge or { 0.86, 0.66, 0.44, 0.94 }

        np:SetSize(w, 16)
        if np.hpBox then
            np.hpBox:SetSize(w, 14)
            if np.hpBox.SetBackdropBorderColor and not np._isTarget then
                np.hpBox:SetBackdropBorderColor(edge[1], edge[2], edge[3], 0.92)
            end
        end
        if np.trayBg and skin and skin.trayTex and np.trayBg.SetTexture then
            np.trayBg:SetTexture(skin.trayTex)
        end
        if np.leafOrnament and skin and skin.leafTex and np.leafOrnament.SetTexture then
            np.leafOrnament:SetTexture(skin.leafTex)
        end
        if np.dotHost then
            np.dotHost:SetWidth(w)
        end
        if np.dotEngine then
            local setRW = np.dotEngine.SetFlowLayoutMaximumLineSize or np.dotEngine.SetAuraLayoutRowWidth
            if setRW then pcall(setRW, np.dotEngine, w) end
        end
        if np.cpHost then
            np.cpHost:SetWidth(w)
            local gap = 3
            local pw = math.floor((w - gap * 4) / 5)
            for pi = 1, 5 do
                local pip = np.cpPips and np.cpPips[pi]
                if pip and pip.bg then
                    pip.bg:SetSize(pw, 4)
                    pip.bg:ClearAllPoints()
                    pip.bg:SetPoint("LEFT", np.cpHost, "LEFT", (pi - 1) * (pw + gap), 0)
                end
            end
        end
        if np.castBar then
            np.castBar:SetSize(math.max(88, w - 18), 10)
            np.castBar:ClearAllPoints()
            local yOff = (np._cpShown) and -9 or -3
            np.castBar:SetPoint("TOPLEFT", np.hpBox, "BOTTOMLEFT", 18, yOff)
            if np.castBar.SetBackdropBorderColor and not np._kickHighlight then
                np.castBar:SetBackdropBorderColor(edge[1], edge[2], edge[3], 0.94)
            end
            if np.castBar.iconWrap and np.castBar.iconWrap.SetBackdropBorderColor and not np._kickHighlight then
                np.castBar.iconWrap:SetBackdropBorderColor(edge[1], edge[2], edge[3], 0.94)
            end
        end
        local finalScale = np._isTarget and (sc * 1.07) or sc
        if np.SetScale then pcall(np.SetScale, np, finalScale) end
    end

    local function UpdateNPTargetAndCP(np)
        if not np or not np._unit then return end
        local u = np._unit
        local db = InitDB()
        local isTgt = false
        if UnitIsUnit then
            local okT, tv = pcall(UnitIsUnit, u, "target")
            if okT and SafeBool(tv) == true then isTgt = true end
        end
        np._isTarget = isTgt

        if isTgt then
            np.targetGlow:Show()
            if np.leafOrnament then np.leafOrnament:Show() end
            if np.raidIcon then
                np.raidIcon:ClearAllPoints()
                np.raidIcon:SetPoint("RIGHT", np.chevL or np.targetGlow, "LEFT", -2, 0)
            end
            if np.hpBox and np.hpBox.SetBackdropBorderColor then
                np.hpBox:SetBackdropBorderColor(1.0, 0.84, 0.30, 1.0)
            end
        else
            np.targetGlow:Hide()
            if np.leafOrnament then np.leafOrnament:Hide() end
            if np.raidIcon then
                np.raidIcon:ClearAllPoints()
                np.raidIcon:SetPoint("RIGHT", np.hpBox, "LEFT", -4, 0)
            end
        end

        local cp = 0
        if isTgt and db.npShowCP ~= false then
            cp = (GetComboPoints and SafeNum(GetComboPoints("player", "target")))
                or (UnitPower and SafeNum(UnitPower("player", 4))) or 0
        end
        local showCP = isTgt and db.npShowCP ~= false and cp and cp > 0
        np._cpShown = showCP
        if showCP then
            np.cpHost:Show()
            local isHigh = cp >= 4
            for pi = 1, 5 do
                local pip = np.cpPips[pi]
                if pip and pip.fill then
                    if pi <= cp then
                        if pip.fill.SetColorTexture then
                            if isHigh then pip.fill:SetColorTexture(1.0, 0.32, 0.32, 0.98)
                            else pip.fill:SetColorTexture(1.0, 0.82, 0.24, 0.98) end
                        elseif pip.fill.SetVertexColor then
                            if isHigh then pip.fill:SetVertexColor(1.0, 0.32, 0.32, 0.98)
                            else pip.fill:SetVertexColor(1.0, 0.82, 0.24, 0.98) end
                        end
                        pip.fill:Show()
                    else
                        pip.fill:Hide()
                    end
                end
            end
        else
            np.cpHost:Hide()
        end

        local wantAlpha = (isTgt or (np.castBar and np.castBar:IsShown() and np._kickHighlight)) and 1.0 or 0.82
        if np.SetAlpha then np:SetAlpha(wantAlpha) end
        LayoutAndSkinNP(np)
    end

    local function UpdateNPHealthAndMeta(np)
        if not np or not np._unit then return end
        local u = np._unit

        local rawName = UnitName and UnitName(u)
        local uName
        do
            local fn = UnitNameUnmodified or UnitName
            if fn then
                local okN, first, surname = pcall(fn, u)
                if okN then
                    if rawName == nil then rawName = first end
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
        end
        local isPlayerUnit = UnitIsPlayer and (SafeBool(UnitIsPlayer(u)) == true)
        local canAtk = UnitCanAttack and (SafeBool(UnitCanAttack("player", u)) == true)
        local dead = UnitIsDeadOrGhost and (SafeBool(UnitIsDeadOrGhost(u)) == true)
        local tapDenied = UnitIsTapDenied and (SafeBool(UnitIsTapDenied(u)) == true)

        local engCls = nil
        if UnitClass then
            local okC, _, cFile = pcall(UnitClass, u)
            if okC then engCls = SafeStr(cFile) end
        end

        local hpR, hpG, hpB = 0.86, 0.20, 0.24
        local nameR, nameG, nameB = 1.0, 0.92, 0.86
        if dead then
            hpR, hpG, hpB = 0.34, 0.35, 0.40
            nameR, nameG, nameB = 0.65, 0.66, 0.72
        elseif tapDenied then
            hpR, hpG, hpB = 0.52, 0.52, 0.52
            nameR, nameG, nameB = 0.72, 0.72, 0.72
        elseif isPlayerUnit and engCls and RAID_CLASS_COLORS and RAID_CLASS_COLORS[engCls] then
            local cc = RAID_CLASS_COLORS[engCls]
            hpR = SafeNum(cc.r) or 0.86
            hpG = SafeNum(cc.g) or 0.22
            hpB = SafeNum(cc.b) or 0.24
            nameR, nameG, nameB = hpR, hpG, hpB
        elseif canAtk then
            local isEnemy = UnitIsEnemy and (SafeBool(UnitIsEnemy("player", u)) == true)
            if isEnemy == false then
                -- Neutral mob that can be attacked
                hpR, hpG, hpB = 0.90, 0.72, 0.18
                nameR, nameG, nameB = 1.0, 0.88, 0.42
            else
                hpR, hpG, hpB = 0.86, 0.20, 0.24
                nameR, nameG, nameB = 1.0, 0.48, 0.44
            end
        end

        if np.nameTxt then
            if uName then
                np.nameTxt:SetText(uName)
            elseif rawName ~= nil and np.nameTxt.SetFormattedText then
                pcall(np.nameTxt.SetFormattedText, np.nameTxt, "%s", rawName)
            else
                np.nameTxt:SetText("Враг")
            end
            if np.nameTxt.SetTextColor then np.nameTxt:SetTextColor(nameR, nameG, nameB, 1.0) end
        end

        -- Sync KOS / PvP badge if MyDeathNoteForever API is loaded
        if np.kosTxt then
            local mdnfApi = _G.MyDeathNoteForeverAPI
            local snap = (isPlayerUnit and mdnfApi and mdnfApi.GetEnemySnapshot) and mdnfApi.GetEnemySnapshot(u) or nil
            if snap and (snap.tracked or (snap.killsOnMe or 0) > 0 or (snap.myKills or 0) > 0) then
                local tag = snap.tracked and "|cffff3b4e* KOS|r" or "|cffdca77f! Враг|r"
                if (snap.killsOnMe or 0) > 0 or (snap.myKills or 0) > 0 then
                    tag = tag .. string.format(" |cff94a3b8(|cffff6677-%d|r/|cff4ade80+%d|r)|r", snap.killsOnMe or 0, snap.myKills or 0)
                end
                np.kosTxt:SetText(tag)
                np.kosTxt:Show()
                if np.dotHost then
                    np.dotHost:ClearAllPoints()
                    np.dotHost:SetPoint("BOTTOMLEFT", np.hpBox, "TOPLEFT", 0, 26)
                end
                if np.dotEngine then
                    np.dotEngine:ClearAllPoints()
                    np.dotEngine:SetPoint("BOTTOMLEFT", np.hpBox, "TOPLEFT", 0, 26)
                end
            else
                np.kosTxt:Hide()
                if np.dotHost then
                    np.dotHost:ClearAllPoints()
                    np.dotHost:SetPoint("BOTTOMLEFT", np.hpBox, "TOPLEFT", 0, 17)
                end
                if np.dotEngine then
                    np.dotEngine:ClearAllPoints()
                    np.dotEngine:SetPoint("BOTTOMLEFT", np.hpBox, "TOPLEFT", 0, 17)
                end
            end
        end

        -- Level & Classification
        local uLvl = UnitLevel and SafeNum(UnitLevel(u))
        local uCls = UnitClassification and SafeStr(UnitClassification(u))
        local lvlStr = (uLvl and uLvl > 0) and tostring(uLvl) or "??"
        local lr, lg, lb = 0.96, 0.86, 0.48
        if uCls == "worldboss" then
            lvlStr = lvlStr .. " **"
            lr, lg, lb = 1.0, 0.36, 0.30
        elseif uCls == "rareelite" then
            lvlStr = lvlStr .. "+*"
            lr, lg, lb = 0.84, 0.88, 1.0
        elseif uCls == "elite" then
            lvlStr = lvlStr .. "+"
            lr, lg, lb = 1.0, 0.82, 0.24
        elseif uCls == "rare" then
            lvlStr = lvlStr .. "*"
            lr, lg, lb = 0.80, 0.86, 0.98
        end
        if np.lvlTxt then
            np.lvlTxt:SetText(lvlStr)
            if np.lvlTxt.SetTextColor then np.lvlTxt:SetTextColor(lr, lg, lb, 1.0) end
        end

        -- Health Value (Secret-safe)
        local rawH = UnitHealth and UnitHealth(u)
        local rawMH = UnitHealthMax and UnitHealthMax(u)
        local cH, mH = SafeNum(rawH), SafeNum(rawMH)
        if np.hpBar.SetMinMaxValues then pcall(np.hpBar.SetMinMaxValues, np.hpBar, 0, mH or rawMH or 100) end
        if np.hpBar.SetValue then pcall(np.hpBar.SetValue, np.hpBar, cH or rawH or 0) end
        if np.hpBar.SetStatusBarColor then np.hpBar:SetStatusBarColor(hpR, hpG, hpB, 0.96) end

        if np.hpTxt then
            if dead then
                np.hpTxt:SetText("Мёртв")
            elseif cH and mH and mH > 0 then
                local curS = (FormatCompactVal and FormatCompactVal(cH)) or tostring(cH)
                np.hpTxt:SetText(string.format("%s | %.0f%%", curS, (cH / mH) * 100))
            elseif UnitHealthPercent then
                local okHP, hpPct
                if CurveConstants and CurveConstants.ScaleTo100 then
                    okHP, hpPct = pcall(UnitHealthPercent, u, true, CurveConstants.ScaleTo100)
                else
                    okHP, hpPct = pcall(UnitHealthPercent, u, true)
                end
                if okHP and hpPct ~= nil then
                    local pVal = SafeNum(hpPct)
                    if pVal then
                        np.hpTxt:SetText(string.format("%.0f%%", pVal))
                    elseif np.hpTxt.SetFormattedText then
                        local okFT = pcall(np.hpTxt.SetFormattedText, np.hpTxt, "%.0f%%", hpPct)
                        if not okFT then np.hpTxt:SetText("") end
                    else
                        np.hpTxt:SetText("")
                    end
                else
                    np.hpTxt:SetText("")
                end
            else
                np.hpTxt:SetText("")
            end
        end

        -- Raid Target Marker
        if np.raidIcon then
            local rtIdx = GetRaidTargetIndex and SafeNum(GetRaidTargetIndex(u))
            if rtIdx and rtIdx >= 1 and rtIdx <= 8 and SetRaidTargetIconTexture then
                pcall(SetRaidTargetIconTexture, np.raidIcon, rtIdx)
                np.raidIcon:Show()
            else
                np.raidIcon:Hide()
            end
        end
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

    local function UpdateNPAuras(np)
        if not np or not np._unit or not np.dotHost then return end
        local db = InitDB()
        if db.npShowMyDots ~= true or not ReadAuraListForUnit then
            np.dotHost:Hide()
            if BindEngineAuraStrip then BindEngineAuraStrip(np.dotEngine, nil, false) end
            np._hasDots = false
            return
        end
        local u = np._unit
        local now = (GetTime and SafeNum(GetTime())) or 0
        local seenMine = {}
        local mineList, isSec = ReadAuraListForUnit(u, "HARMFUL|PLAYER", true, true, seenMine)
        local extraNP, secNP = ReadAuraListForUnit(u, "HARMFUL|PLAYER|INCLUDE_NAME_PLATE_ONLY", true, true, seenMine)
        isSec = isSec or secNP
        for _, it in ipairs(extraNP) do table.insert(mineList, it) end
        if #mineList == 0 then
            local pList, pSec = ReadAuraListForUnit(u, "PLAYER|HARMFUL", true, true, seenMine)
            isSec = isSec or pSec
            mineList = pList
        end
        if not isSec then
            local fallList, fallSec = ReadAuraListForUnit(u, "HARMFUL", true, true, seenMine)
            isSec = isSec or fallSec
            for _, it in ipairs(fallList) do table.insert(mineList, it) end
        end
        if (isSec or #mineList == 0) and np.dotEngine and BindEngineAuraStrip then
            np.dotHost:Hide()
            np._hasDots = false
            BindEngineAuraStrip(np.dotEngine, u, true)
            return
        end
        if #mineList == 0 then
            np.dotHost:Hide()
            np._hasDots = false
            if BindEngineAuraStrip and np.dotEngine then
                BindEngineAuraStrip(np.dotEngine, u, true)
            end
            return
        end
        if BindEngineAuraStrip then BindEngineAuraStrip(np.dotEngine, nil, false) end
        -- Render using shared UnitFrames renderer cleanly
        if RenderAuraSlotsForUnit then
            local shown = RenderAuraSlotsForUnit(u, now, mineList, np.dotSlots, true, true)
            for si = MAX_NP_DOTS + 1, #np.dotSlots do
                if np.dotSlots[si] then
                    np.dotSlots[si]._expTime = nil
                    np.dotSlots[si]:Hide()
                end
            end
            np._hasDots = (shown and shown > 0) and true or false
            if np._hasDots then
                -- Pulse crimson border on expiring bleeds/DoTs (< 3.5s) and store _expTime for shared ticker
                for si = 1, MAX_NP_DOTS do
                    local tile = np.dotSlots[si]
                    local item = (si <= shown) and mineList[si] or nil
                    if tile then
                        tile._expTime = (item and item.expTime) or nil
                        if item and item.expTime and item.expTime > now then
                            local rem = item.expTime - now
                            if rem <= 3.5 and tile.durTxt and tile.durTxt.SetTextColor then
                                tile.durTxt:SetTextColor(1.0, 0.36, 0.36, 1.0)
                            elseif tile.durTxt and tile.durTxt.SetTextColor then
                                tile.durTxt:SetTextColor(1.0, 0.96, 0.80, 1.0)
                            end
                        end
                    end
                end
                np.dotHost:Show()
            else
                for si = 1, MAX_NP_DOTS do
                    if np.dotSlots[si] then np.dotSlots[si]._expTime = nil end
                end
                np.dotHost:Hide()
            end
        else
            np.dotHost:Hide()
            np._hasDots = false
        end
    end

    local function EnsureTimerLoop()
        if not npDriver then return end
        local needTimer = false
        for _, np in pairs(activePlates) do
            if np and np:IsShown() and ((np.castBar and np.castBar._casting) or np._hasDots) then
                needTimer = true
                break
            end
        end
        if needTimer and not timerActive then
            timerActive = true
            timerElapsed = 0
            npDriver:SetScript("OnUpdate", function(_, elapsed)
                timerElapsed = timerElapsed + (elapsed or 0)
                if timerElapsed < 0.06 then return end
                timerElapsed = 0
                local now = (GetTime and SafeNum(GetTime())) or 0
                local anyActive = false
                for _, np in pairs(activePlates) do
                    if np and np:IsShown() then
                        local cb = np.castBar
                        if cb and cb._casting and not cb._usingDurationObj and cb._startSec and cb._endSec then
                            anyActive = true
                            local dur = cb._endSec - cb._startSec
                            if dur > 0 then
                                if cb._channel then
                                    local rem = cb._endSec - now
                                    if rem <= 0 then
                                        cb._casting = false
                                        cb:Hide()
                                    else
                                        if cb.SetMinMaxValues then cb:SetMinMaxValues(0, dur) end
                                        if cb.SetValue then cb:SetValue(rem) end
                                        if cb.timeTxt then cb.timeTxt:SetText(string.format("%.1f", rem)) end
                                        if cb.spark and cb.GetWidth then
                                            local pct = math.max(0, math.min(1, rem / dur))
                                            cb.spark:ClearAllPoints()
                                            cb.spark:SetPoint("CENTER", cb, "LEFT", (cb:GetWidth() or 120) * pct, 0)
                                            cb.spark:Show()
                                        end
                                    end
                                else
                                    local prog = now - cb._startSec
                                    local rem = cb._endSec - now
                                    if rem <= 0 then
                                        cb._casting = false
                                        cb:Hide()
                                    else
                                        if cb.SetMinMaxValues then cb:SetMinMaxValues(0, dur) end
                                        if cb.SetValue then cb:SetValue(prog) end
                                        if cb.timeTxt then cb.timeTxt:SetText(string.format("%.1f", rem)) end
                                        if cb.spark and cb.GetWidth then
                                            local pct = math.max(0, math.min(1, prog / dur))
                                            cb.spark:ClearAllPoints()
                                            cb.spark:SetPoint("CENTER", cb, "LEFT", (cb:GetWidth() or 120) * pct, 0)
                                            cb.spark:Show()
                                        end
                                    end
                                end
                            end
                        elseif cb and cb._casting then
                            anyActive = true
                        end
                        if np._hasDots and now > 0 then
                            anyActive = true
                            for si = 1, MAX_NP_DOTS do
                                local tile = np.dotSlots[si]
                                if tile and tile:IsShown() and tile._expTime and tile._expTime > now then
                                    local rem = tile._expTime - now
                                    tile.durTxt:SetText(rem < 4 and string.format("%.1f", rem) or (rem >= 60 and (tostring(math.floor(rem / 60)) .. "м") or tostring(math.ceil(rem))))
                                    if rem <= 3.5 and tile.durTxt.SetTextColor then
                                        tile.durTxt:SetTextColor(1.0, 0.36, 0.36, 1.0)
                                    end
                                end
                            end
                        end
                    end
                end
                if not anyActive then
                    timerActive = false
                    npDriver:SetScript("OnUpdate", nil)
                end
            end)
        elseif not needTimer and timerActive then
            timerActive = false
            npDriver:SetScript("OnUpdate", nil)
        end
    end

    local function UpdateNPCastbar(np)
        if not np or not np._unit or not np.castBar then return end
        local db = InitDB()
        local cb = np.castBar
        if db.npShowCastbar == false then
            cb._casting = false
            np._kickHighlight = false
            cb:Hide()
            EnsureTimerLoop()
            return
        end
        local u = np._unit
        local hasCast, isChan = false, false
        local rawName, safeName, rawTex, startMS, endMS, notInt, durObj = nil, nil, nil, nil, nil, false, nil

        if UnitCastingInfo then
            local ok, n, _, tx, sMS, eMS, _, _, ni = pcall(UnitCastingInfo, u)
            if ok and n ~= nil then
                hasCast = true
                rawName = n
                safeName = SafeStr(n)
                rawTex = tx
                startMS = SafeNum(sMS)
                endMS = SafeNum(eMS)
                notInt = (not IsSecret(ni)) and (SafeBool(ni) == true)
                if UnitCastingDuration then
                    local okD, dObj = pcall(UnitCastingDuration, u)
                    if okD and dObj ~= nil then durObj = dObj end
                end
            end
        end
        if not hasCast and UnitChannelInfo then
            local ok, n, _, tx, sMS, eMS, _, ni = pcall(UnitChannelInfo, u)
            if ok and n ~= nil then
                hasCast = true
                isChan = true
                rawName = n
                safeName = SafeStr(n)
                rawTex = tx
                startMS = SafeNum(sMS)
                endMS = SafeNum(eMS)
                notInt = (not IsSecret(ni)) and (SafeBool(ni) == true)
                if UnitChannelDuration then
                    local okD, dObj = pcall(UnitChannelDuration, u)
                    if okD and dObj ~= nil then durObj = dObj end
                end
            end
        end

        if not hasCast then
            cb._casting = false
            cb._usingDurationObj = false
            np._kickHighlight = false
            if cb.kickBadge then cb.kickBadge:Hide() end
            cb:Hide()
            if not np._isTarget and np.SetAlpha then np:SetAlpha(0.82) end
            EnsureTimerLoop()
            return
        end

        cb._casting = true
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

        local canKickNow = false
        if not notInt and MDM.HasReadyInterrupt then
            canKickNow = MDM.HasReadyInterrupt()
        end
        np._kickHighlight = (not notInt) and canKickNow

        if notInt then
            if cb.SetStatusBarColor then cb:SetStatusBarColor(0.46, 0.50, 0.58, 0.96) end
            if cb.kickBadge then cb.kickBadge:Hide() end
            LayoutAndSkinNP(np)
        elseif np._kickHighlight then
            if cb.SetStatusBarColor then cb:SetStatusBarColor(0.18, 0.86, 0.98, 0.98) end
            if cb.SetBackdropBorderColor then cb:SetBackdropBorderColor(0.28, 0.96, 1.0, 1.0) end
            if cb.iconWrap and cb.iconWrap.SetBackdropBorderColor then cb.iconWrap:SetBackdropBorderColor(0.28, 0.96, 1.0, 1.0) end
            if cb.kickBadge then cb.kickBadge:Show() end
            if np.SetAlpha then np:SetAlpha(1.0) end
        else
            if cb.SetStatusBarColor then cb:SetStatusBarColor(0.96, 0.66, 0.18, 0.96) end
            if cb.kickBadge then cb.kickBadge:Hide() end
            LayoutAndSkinNP(np)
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
        cb:Show()
        EnsureTimerLoop()
    end

    local function DetachNameplate(unit, blizzPlate)
        local np = (unit and activePlates[unit]) or (blizzPlate and plateByBlizz[blizzPlate])
        if np then
            if np._unit then activePlates[np._unit] = nil end
            if np._blizzPlate then
                ReclaimBlizzardUnitFrame(np._blizzPlate)
                plateByBlizz[np._blizzPlate] = nil
                if np._blizzPlate._mdmPlate == np then
                    np._blizzPlate._mdmPlate = nil
                end
            end
            np._unit = nil
            np._blizzPlate = nil
            np._isTarget = false
            np._cpShown = false
            np._hasDots = false
            np._kickHighlight = false
            if np.castBar then np.castBar._casting = false; np.castBar:Hide() end
            if np.dotHost then np.dotHost:Hide() end
            if BindEngineAuraStrip and np.dotEngine then BindEngineAuraStrip(np.dotEngine, nil, false) end
            if np.cpHost then np.cpHost:Hide() end
            np:ClearAllPoints()
            np:SetParent(UIParent)
            np:Hide()
            -- Пул не должен расти бесконечно: имяплейты в рейде появляются и
            -- исчезают постоянно, и каждый «лишний» кадр — это живой набор
            -- регионов, который клиент продолжает учитывать. Держим запас
            -- 20 и просто перестаём копить сверх него.
            if #freePool < 20 then
                table.insert(freePool, np)
            end
        elseif blizzPlate then
            ReclaimBlizzardUnitFrame(blizzPlate)
        end
        EnsureTimerLoop()
    end

    local function AttachOrUpdateNameplate(unit)
        if type(unit) ~= "string" or unit == "" then return end
        local db = InitDB()
        if db.showNameplates == false or ShouldYieldToExternalNameplates() then
            DetachNameplate(unit)
            return
        end
        if not C_NamePlate or not C_NamePlate.GetNamePlateForUnit then return end
        local okP, plate = pcall(C_NamePlate.GetNamePlateForUnit, unit)
        if not okP or IsPlateForbidden(plate) then return end

        -- Style ONLY attackable/hostile units; keep friendly plates clean Blizzard!
        local canAtk = UnitCanAttack and SafeBool(UnitCanAttack("player", unit)) == true
        local isFriend = UnitIsFriend and SafeBool(UnitIsFriend("player", unit)) == true
        if not canAtk or isFriend then
            DetachNameplate(unit, plate)
            return
        end

        local existing = plateByBlizz[plate]
        if existing and existing._unit and existing._unit ~= unit then
            activePlates[existing._unit] = nil
        end

        local np = existing or activePlates[unit] or AcquireNPFrame()
        if existing and activePlates[unit] and activePlates[unit] ~= existing then
            DetachNameplate(unit)
        end

        np._unit = unit
        np._blizzPlate = plate
        plate._mdmPlate = np
        activePlates[unit] = np
        plateByBlizz[plate] = np

        SuppressBlizzardUnitFrame(plate)

        np:SetParent(plate)
        np:ClearAllPoints()
        np:SetPoint("CENTER", plate, "CENTER", 0, 0)
        if np.SetFrameLevel and plate.GetFrameLevel then
            np:SetFrameLevel((plate:GetFrameLevel() or 2) + 8)
        end
        UpdateNPTargetAndCP(np)
        UpdateNPHealthAndMeta(np)
        UpdateNPAuras(np)
        UpdateNPCastbar(np)
        np:Show()
    end

    function MDM.UpdateNameplates()
        for unit, np in pairs(activePlates) do
            if np and np:IsShown() then
                UpdateNPTargetAndCP(np)
                UpdateNPHealthAndMeta(np)
                UpdateNPAuras(np)
                UpdateNPCastbar(np)
            else
                AttachOrUpdateNameplate(unit)
            end
        end
    end

    function MDM.ApplyNameplatesSkin()
        for _, np in pairs(activePlates) do
            if np then LayoutAndSkinNP(np) end
        end
    end

    function MDM.RefreshNameplatesInterrupt()
        for _, np in pairs(activePlates) do
            if np and np.castBar and np.castBar._casting then
                UpdateNPCastbar(np)
            end
        end
    end

    function MDM.GetNameplates()
        return activePlates
    end

    function MDM.SetNameplatesEnabled(enabled)
        if InCombatLockdown and InCombatLockdown() then
            if PrintMsg then PrintMsg("Нельзя переключать плейты врагов в бою.") end
            return false
        end
        local db = InitDB()
        db.showNameplates = enabled and true or false
        if _G.MyDeathNoteForeverAPI and _G.MyDeathNoteForeverAPI.SetExternalPlateRenderer then
            _G.MyDeathNoteForeverAPI.SetExternalPlateRenderer(db.showNameplates and not ShouldYieldToExternalNameplates())
        end
        if db.showNameplates and not ShouldYieldToExternalNameplates() then
            MDM.InitNameplates()
            if C_NamePlate and C_NamePlate.GetNamePlates then
                local okNP, list = pcall(C_NamePlate.GetNamePlates)
                if okNP and type(list) == "table" and not IsSecret(list) then
                    for i = 1, #list do
                        local pl = list[i]
                        local pu = (type(pl) == "table" and not IsPlateForbidden(pl))
                            and (pl.namePlateUnitToken or (pl.UnitFrame and pl.UnitFrame.unit)) or nil
                        if type(pu) == "string" and not IsSecret(pu) then
                            AttachOrUpdateNameplate(pu)
                        end
                    end
                end
            end
        else
            local units = {}
            for u in pairs(activePlates) do table.insert(units, u) end
            for _, u in ipairs(units) do DetachNameplate(u) end
        end
        return true
    end

    function MDM.InitNameplates()
        local db = InitDB()
        if not npDriver then
            local f = CreateFrame("Frame")
            npDriver = f
            for _, evName in ipairs({
                "NAME_PLATE_UNIT_ADDED",
                "NAME_PLATE_UNIT_REMOVED",
                "PLAYER_TARGET_CHANGED",
                "UNIT_HEALTH",
                "UNIT_MAXHEALTH",
                "UNIT_NAME_UPDATE",
                "UNIT_FACTION",
                "UNIT_AURA",
                "UNIT_COMBO_POINTS",
                "UNIT_POWER_UPDATE",
                "RAID_TARGET_UPDATE",
                "UNIT_SPELLCAST_START",
                "UNIT_SPELLCAST_STOP",
                "UNIT_SPELLCAST_FAILED",
                "UNIT_SPELLCAST_INTERRUPTED",
                "UNIT_SPELLCAST_DELAYED",
                "UNIT_SPELLCAST_CHANNEL_START",
                "UNIT_SPELLCAST_CHANNEL_UPDATE",
                "UNIT_SPELLCAST_CHANNEL_STOP",
                "UNIT_SPELLCAST_INTERRUPTIBLE",
                "UNIT_SPELLCAST_NOT_INTERRUPTIBLE",
            }) do
                if f.RegisterEvent then pcall(f.RegisterEvent, f, evName) end
            end

            f:SetScript("OnEvent", function(_, event, arg1)
                local d = InitDB()
                if d.showNameplates == false or ShouldYieldToExternalNameplates() then
                    if event == "NAME_PLATE_UNIT_REMOVED" and type(arg1) == "string" then
                        DetachNameplate(arg1)
                    end
                    return
                end

                if event == "NAME_PLATE_UNIT_ADDED" then
                    local u = SafeStr(arg1)
                    if u then AttachOrUpdateNameplate(u) end
                elseif event == "NAME_PLATE_UNIT_REMOVED" then
                    local u = SafeStr(arg1)
                    if u then
                        local okP, pl = C_NamePlate and C_NamePlate.GetNamePlateForUnit and pcall(C_NamePlate.GetNamePlateForUnit, u)
                        DetachNameplate(u, okP and pl or nil)
                    end
                elseif event == "PLAYER_TARGET_CHANGED" or event == "UNIT_COMBO_POINTS" then
                    for _, np in pairs(activePlates) do
                        if np then UpdateNPTargetAndCP(np) end
                    end
                elseif event == "UNIT_POWER_UPDATE" then
                    local u = SafeStr(arg1)
                    if u == "player" then
                        for _, np in pairs(activePlates) do
                            if np and np._isTarget then UpdateNPTargetAndCP(np) end
                        end
                    end
                elseif event == "RAID_TARGET_UPDATE" then
                    for _, np in pairs(activePlates) do
                        if np then UpdateNPHealthAndMeta(np) end
                    end
                else
                    local u = SafeStr(arg1)
                    local np = u and activePlates[u]
                    if event == "UNIT_FACTION" and u and u:find("^nameplate") then
                        AttachOrUpdateNameplate(u)
                    elseif np then
                        if event == "UNIT_AURA" then
                            UpdateNPAuras(np)
                        elseif event:find("^UNIT_SPELLCAST") then
                            UpdateNPCastbar(np)
                        else
                            UpdateNPHealthAndMeta(np)
                        end
                    end
                end
            end)
        end

        -- Pre-warm pool out of combat so combat-spawned plates inherit pre-created AuraContainers
        if not (InCombatLockdown and InCombatLockdown()) and #freePool < 20 then
            local toWarm = 20 - #freePool
            for _ = 1, toWarm do
                local pre = BuildNameplateFrame()
                if pre then
                    pre:Hide()
                    table.insert(freePool, pre)
                end
            end
        end

        if db.showNameplates ~= false and not ShouldYieldToExternalNameplates() then
            if _G.MyDeathNoteForeverAPI and _G.MyDeathNoteForeverAPI.SetExternalPlateRenderer then
                _G.MyDeathNoteForeverAPI.SetExternalPlateRenderer(true)
            end
            if C_NamePlate and C_NamePlate.GetNamePlates then
                local okNP, list = pcall(C_NamePlate.GetNamePlates)
                if okNP and type(list) == "table" and not IsSecret(list) then
                    for i = 1, #list do
                        local pl = list[i]
                        local pu = (type(pl) == "table" and not IsPlateForbidden(pl))
                            and (pl.namePlateUnitToken or (pl.UnitFrame and pl.UnitFrame.unit)) or nil
                        if type(pu) == "string" and not IsSecret(pu) then
                            AttachOrUpdateNameplate(pu)
                        end
                    end
                end
            end
        end
    end
end
