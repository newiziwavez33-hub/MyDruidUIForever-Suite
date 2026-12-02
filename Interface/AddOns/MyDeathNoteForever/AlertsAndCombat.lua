local _, NS = ...

local TEX = NS.TEX
local RASTER_TEX = TEX.RASTER
local BACKDROP_TEMPLATE = NS.BACKDROP_TEMPLATE
local CLASS_HEX = NS.CLASS_HEX
local Theme = NS.Theme
local State = NS.State

local SafeStr = NS.SafeStr
local SafeNum = NS.SafeNum
local SafeBool = NS.SafeBool
local IsSecret = NS.IsSecret
local WipeTable = NS.WipeTable
local PlaySoundSafe = NS.PlaySoundSafe
local IsPlateForbidden = NS.IsPlateForbidden
local GetPlateUnit = NS.GetPlateUnit
local SetSolidColor = NS.SetSolidColor
local Trim = NS.Trim
local LowerUTF8 = NS.LowerUTF8
local IsForeverClient = NS.IsForeverClient
local NormalizeName = NS.NormalizeName
local GetUnitFullName = NS.GetUnitFullName
local PrintMsg = NS.PrintMsg
local GetZoneDisplay = NS.GetZoneDisplay
local InitDB = NS.InitDB
local L = NS.L
local FindEntry = NS.FindEntry
local FindEntryByGUID = NS.FindEntryByGUID
local UpsertTarget = NS.UpsertTarget
local NotifyDataChanged = NS.NotifyDataChanged

local ExtractVectorXY = NS.ExtractVectorXY
local CaptureMapCoords = NS.CaptureMapCoords
local GetUnitGuildSafe = NS.GetUnitGuildSafe
local IsGuildTracked = NS.IsGuildTracked
local InferSpecFromSpell = NS.InferSpecFromSpell
local ExtractUnitSpec = NS.ExtractUnitSpec
local ComputeThreatRating = NS.ComputeThreatRating
local IsInSanctuary = NS.IsInSanctuary
local IsOnBattleground = NS.IsOnBattleground
local AnnounceEnemyToChat = NS.AnnounceEnemyToChat
local ResolveUnitByGUID = NS.ResolveUnitByGUID
local CalcUnitGearScore = NS.CalcUnitGearScore
local ApplyGearScoreToTarget = NS.ApplyGearScoreToTarget
local RequestUnitInspect = NS.RequestUnitInspect

local recentAttackers = State.recentAttackers
local lastAlertAt = State.lastAlertAt
local plateMarkers = State.plateMarkers
local runtimeCache = State.runtimeCache

-- ============================================================================
-- Alert Banner Frame (MyDeathNoteForeverAlertFrame)
-- ============================================================================

local alertFrame = CreateFrame("Frame", "MyDeathNoteForeverAlertFrame", UIParent, BACKDROP_TEMPLATE)
alertFrame:SetSize(860, 215)
alertFrame:SetPoint("TOP", UIParent, "TOP", 0, -98)
alertFrame:SetFrameStrata("FULLSCREEN_DIALOG")
alertFrame:SetFrameLevel(50)
alertFrame:SetMovable(true)
alertFrame:EnableMouse(false)
alertFrame:SetClampedToScreen(true)
alertFrame:Hide()

do
    local CLASS_ICON_COORDS = {
        WARRIOR     = { 0.000, 0.250, 0.000, 0.250 },
        MAGE        = { 0.250, 0.496, 0.000, 0.250 },
        ROGUE       = { 0.496, 0.742, 0.000, 0.250 },
        DRUID       = { 0.742, 0.988, 0.000, 0.250 },
        HUNTER      = { 0.000, 0.250, 0.250, 0.500 },
        SHAMAN      = { 0.250, 0.496, 0.250, 0.500 },
        PRIEST      = { 0.496, 0.742, 0.250, 0.500 },
        WARLOCK     = { 0.742, 0.988, 0.250, 0.500 },
        PALADIN     = { 0.000, 0.250, 0.500, 0.750 },
        DEATHKNIGHT = { 0.250, 0.500, 0.500, 0.750 },
        MONK        = { 0.500, 0.738, 0.500, 0.750 },
        DEMONHUNTER = { 0.742, 0.988, 0.500, 0.750 },
        EVOKER      = { 0.000, 0.250, 0.750, 1.000 },
    }

    alertFrame.ApplyClassIcon = function(tex, classFile)
        if not tex then return false end
        local cls = type(classFile) == "string" and string.upper(classFile) or ""
        local tc = (_G.CLASS_ICON_TCOORDS and _G.CLASS_ICON_TCOORDS[cls]) or CLASS_ICON_COORDS[cls]
        if tc then
            tex:SetTexture("Interface\\TargetingFrame\\UI-Classes-Circles")
            tex:SetTexCoord(tc[1], tc[2], tc[3], tc[4])
            return true
        end
        tex:SetTexture(TEX.EYE)
        tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        return false
    end

    local plateBg = alertFrame:CreateTexture(nil, "BACKGROUND", nil, 0)
    plateBg:SetAllPoints(alertFrame)
    plateBg:SetTexture(RASTER_TEX.obsidian)
    plateBg:SetTexCoord(0, 1, 0, 1)
    alertFrame.plateBg = plateBg

    local plateGlow = alertFrame:CreateTexture(nil, "BACKGROUND", nil, 2)
    plateGlow:SetAllPoints(alertFrame)
    plateGlow:SetTexture(RASTER_TEX.glow)
    plateGlow:SetTexCoord(0, 1, 0, 1)
    if plateGlow.SetBlendMode then plateGlow:SetBlendMode("ADD") end
    if plateGlow.SetVertexColor then plateGlow:SetVertexColor(0.62, 0.36, 0.95, 0) end
    plateGlow:SetAlpha(0)
    alertFrame.plateGlow = plateGlow

    local crestHolder = CreateFrame("Frame", nil, alertFrame)
    crestHolder:SetSize(76, 76)
    crestHolder:SetPoint("TOPLEFT", alertFrame, "TOPLEFT", 166, -74)
    alertFrame.crestHolder = crestHolder

    local crestInnerBg = crestHolder:CreateTexture(nil, "BACKGROUND", nil, 1)
    crestInnerBg:SetSize(56, 56)
    crestInnerBg:SetPoint("CENTER", crestHolder, "CENTER", 0, 0)
    crestInnerBg:SetTexture("Interface\\CHARACTERFRAME\\TempPortraitAlphaMask")
    if crestInnerBg.SetVertexColor then crestInnerBg:SetVertexColor(0.05, 0.03, 0.08, 0.95) end

    local factionLogo = crestHolder:CreateTexture(nil, "ARTWORK", nil, 0)
    factionLogo:SetSize(54, 54)
    factionLogo:SetPoint("CENTER", crestHolder, "CENTER", 0, 0)
    factionLogo:SetTexture(TEX.EYE)
    factionLogo:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    if crestHolder.CreateMaskTexture and factionLogo.AddMaskTexture then
        local fMask = crestHolder:CreateMaskTexture()
        fMask:SetTexture(TEX.UI.circleMask or "Interface\\CHARACTERFRAME\\TempPortraitAlphaMask")
        fMask:SetAllPoints(factionLogo)
        pcall(factionLogo.AddMaskTexture, factionLogo, fMask)
        factionLogo._roundMask = fMask
    end
    alertFrame.factionLogo = factionLogo

    local crestBezel = crestHolder:CreateTexture(nil, "OVERLAY", nil, 1)
    crestBezel:SetSize(78, 78)
    crestBezel:SetPoint("CENTER", crestHolder, "CENTER", 0, 0)
    crestBezel:SetTexture(RASTER_TEX.crest)
    crestBezel:SetTexCoord(0, 1, 0, 1)
    alertFrame.crestBezel = crestBezel

    local classBadge = crestHolder:CreateTexture(nil, "OVERLAY", nil, 3)
    classBadge:SetSize(26, 26)
    classBadge:SetPoint("BOTTOMRIGHT", crestHolder, "BOTTOMRIGHT", 3, -3)
    classBadge:Hide()
    alertFrame.classBadge = classBadge

    local RACE_ICON_COORDS = {
        HUMAN_MALE      = { 0.000, 0.125, 0.000, 0.250 },
        HUMAN_FEMALE    = { 0.000, 0.125, 0.500, 0.750 },
        DWARF_MALE      = { 0.125, 0.250, 0.000, 0.250 },
        DWARF_FEMALE    = { 0.125, 0.250, 0.500, 0.750 },
        NIGHTELF_MALE   = { 0.250, 0.375, 0.000, 0.250 },
        NIGHTELF_FEMALE = { 0.250, 0.375, 0.500, 0.750 },
        GNOME_MALE      = { 0.375, 0.500, 0.000, 0.250 },
        GNOME_FEMALE    = { 0.375, 0.500, 0.500, 0.750 },
        DRAENEI_MALE    = { 0.500, 0.625, 0.000, 0.250 },
        DRAENEI_FEMALE  = { 0.500, 0.625, 0.500, 0.750 },
        TAUREN_MALE     = { 0.000, 0.125, 0.250, 0.500 },
        TAUREN_FEMALE   = { 0.000, 0.125, 0.750, 1.000 },
        SCOURGE_MALE    = { 0.125, 0.250, 0.250, 0.500 },
        SCOURGE_FEMALE  = { 0.125, 0.250, 0.750, 1.000 },
        TROLL_MALE      = { 0.250, 0.375, 0.250, 0.500 },
        TROLL_FEMALE    = { 0.250, 0.375, 0.750, 1.000 },
        ORC_MALE        = { 0.375, 0.500, 0.250, 0.500 },
        ORC_FEMALE      = { 0.375, 0.500, 0.750, 1.000 },
        BLOODELF_MALE   = { 0.500, 0.625, 0.250, 0.500 },
        BLOODELF_FEMALE = { 0.500, 0.625, 0.750, 1.000 },
    }

    alertFrame.ApplyRaceIcon = function(tex, raceFile, sex, liveUnit, faction)
        if not tex then return false end
        -- Must detach MaskTexture BEFORE any SetAtlas / SetTexCoord on Forever 1.60.1
        if tex._roundMask and tex.RemoveMaskTexture then
            pcall(tex.RemoveMaskTexture, tex, tex._roundMask)
        end
        local function ReattachMask()
            if tex._roundMask and tex.AddMaskTexture then
                pcall(tex.AddMaskTexture, tex, tex._roundMask)
            end
        end

        local rf = SafeStr(raceFile)
        local uSex = SafeNum(sex)
        if (not rf or rf == "") and liveUnit and UnitExists and SafeBool(UnitExists(liveUnit)) == true and UnitRace then
            local okR, _, rTok = pcall(UnitRace, liveUnit)
            if okR then rf = SafeStr(rTok) end
        end
        if (not uSex or uSex < 2) and liveUnit and UnitExists and SafeBool(UnitExists(liveUnit)) == true and UnitSex then
            local okS, sVal = pcall(UnitSex, liveUnit)
            if okS then uSex = SafeNum(sVal) end
        end
        if (not rf or rf == "") and faction then
            rf = (faction == "Horde") and "Orc" or ((faction == "Alliance") and "Human" or nil)
        end

        local sexStr = (uSex == 3) and "female" or "male"
        local sexKey = (uSex == 3) and "FEMALE" or "MALE"

        if rf and rf ~= "" then
            local lower = string.lower(rf)
            if tex.SetAtlas then
                local slugs = (lower == "scourge") and { "undead", "scourge" } or { lower }
                local hasInfo = C_Texture and C_Texture.GetAtlasInfo
                for i = 1, #slugs do
                    local atl = "raceicon-" .. slugs[i] .. "-" .. sexStr
                    if (not hasInfo) or C_Texture.GetAtlasInfo(atl) then
                        pcall(tex.SetTexCoord, tex, 0, 1, 0, 1)
                        local okA, atlOk = pcall(tex.SetAtlas, tex, atl, false, nil, true)
                        if okA and atlOk ~= false then
                            tex._raceArt = atl
                            ReattachMask()
                            return true
                        end
                    end
                end
            end
            local coordKey = string.upper(rf) .. "_" .. sexKey
            if coordKey == "UNDEAD_MALE" then coordKey = "SCOURGE_MALE"
            elseif coordKey == "UNDEAD_FEMALE" then coordKey = "SCOURGE_FEMALE" end
            local rc = RACE_ICON_COORDS[coordKey]
            if rc then
                tex:SetTexture("Interface\\Glues\\CharacterCreate\\UI-CharacterCreate-Races")
                -- Crop deeply inward (~18.4%) so zero square silver frame pixels enter the circular medallion
                pcall(tex.SetTexCoord, tex, rc[1] + 0.023, rc[2] - 0.023, rc[3] + 0.046, rc[4] - 0.046)
                tex._raceArt = coordKey
                ReattachMask()
                return true
            end
        end

        if liveUnit and SetPortraitTexture and UnitExists and SafeBool(UnitExists(liveUnit)) == true then
            pcall(tex.SetTexCoord, tex, 0, 1, 0, 1)
            if pcall(SetPortraitTexture, tex, liveUnit) then
                tex._raceArt = "portrait"
                ReattachMask()
                return true
            end
        end

        tex:SetTexture(TEX.EYE)
        pcall(tex.SetTexCoord, tex, 0.08, 0.92, 0.08, 0.92)
        tex._raceArt = TEX.EYE
        ReattachMask()
        return false
    end

    local vDiv = alertFrame:CreateTexture(nil, "BORDER", nil, 0)
    vDiv:SetSize(1, 86)
    vDiv:SetPoint("TOPLEFT", alertFrame, "TOPLEFT", 584, -67)
    Theme.ApplyGradient(vDiv, "VERTICAL", 0.85, 0.65, 0.24, 0.0, 0.92, 0.74, 0.30, 0.52)
    alertFrame.vDiv = vDiv

    -- Ring sits on OVERLAY above circular masked raceLogo so edges meet cleanly inside the ring
    local compassRing = alertFrame:CreateTexture(nil, "OVERLAY", nil, 1)
    compassRing:SetSize(102, 102)
    compassRing:SetPoint("CENTER", alertFrame, "TOPLEFT", 644, -110)
    compassRing:SetTexture(RASTER_TEX.compassRing)
    compassRing:SetTexCoord(0, 1, 0, 1)
    alertFrame.compassRing = compassRing

    local raceInnerBg = alertFrame:CreateTexture(nil, "BACKGROUND", nil, 1)
    raceInnerBg:SetSize(84, 84)
    raceInnerBg:SetPoint("CENTER", compassRing, "CENTER", 0, 0)
    raceInnerBg:SetTexture(TEX.UI.circleMask or "Interface\\CHARACTERFRAME\\TempPortraitAlphaMask")
    if raceInnerBg.SetVertexColor then raceInnerBg:SetVertexColor(0.06, 0.04, 0.08, 0.96) end
    alertFrame.raceInnerBg = raceInnerBg

    -- Circular enemy Race icon inside the right circle (uses Circle_Mask + RemoveMaskTexture before SetTexCoord)
    local raceLogo = alertFrame:CreateTexture(nil, "ARTWORK", nil, 1)
    raceLogo:SetSize(84, 84)
    raceLogo:SetPoint("CENTER", compassRing, "CENTER", 0, 0)
    raceLogo:SetTexture(TEX.EYE)
    raceLogo:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    if alertFrame.CreateMaskTexture and raceLogo.AddMaskTexture then
        local rMask = alertFrame:CreateMaskTexture()
        rMask:SetTexture(TEX.UI.circleMask or "Interface\\CHARACTERFRAME\\TempPortraitAlphaMask")
        rMask:SetAllPoints(raceLogo)
        pcall(raceLogo.AddMaskTexture, raceLogo, rMask)
        raceLogo._roundMask = rMask
    end
    alertFrame.raceLogo = raceLogo

    local alertArrow = alertFrame:CreateTexture(nil, "OVERLAY", nil, 3)
    alertArrow:SetSize(24, 24)
    alertArrow:SetPoint("BOTTOMRIGHT", compassRing, "BOTTOMRIGHT", 4, -4)
    alertArrow:SetTexture(RASTER_TEX.compassArrow)
    alertArrow:SetTexCoord(0, 1, 0, 1)
    alertArrow:Hide()
    alertFrame.arrow = alertArrow

    local alertDirLabel = alertFrame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    alertDirLabel:SetPoint("TOP", compassRing, "BOTTOM", 0, 3)
    alertDirLabel:SetWidth(98)
    alertDirLabel:SetJustifyH("CENTER")
    if alertDirLabel.SetWordWrap then alertDirLabel:SetWordWrap(false) end
    Theme.ApplyFont(alertDirLabel, "semibold", 11.5, "OUTLINE")
    if alertDirLabel.SetShadowOffset then pcall(alertDirLabel.SetShadowOffset, alertDirLabel, 1, -1) end
    if alertDirLabel.SetShadowColor then pcall(alertDirLabel.SetShadowColor, alertDirLabel, 0, 0, 0, 0.92) end
    alertDirLabel:SetText("")
    alertFrame.dirLabel = alertDirLabel

    local function BumpFont(fs, size)
        if not fs then return end
        Theme.ApplyFont(fs, (size >= 15.5 and "bold" or (size >= 12 and "semibold" or "regular")), size, "OUTLINE")
        if fs.SetShadowOffset then pcall(fs.SetShadowOffset, fs, 1.5, -1.5) end
        if fs.SetShadowColor then pcall(fs.SetShadowColor, fs, 0, 0, 0, 0.94) end
    end

    local tTitle = alertFrame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    tTitle:SetPoint("TOPLEFT", alertFrame, "TOPLEFT", 250, -76)
    tTitle:SetPoint("RIGHT", alertFrame, "LEFT", 576, 0)
    tTitle:SetJustifyH("LEFT")
    if tTitle.SetWordWrap then tTitle:SetWordWrap(false) end
    BumpFont(tTitle, 16)
    alertFrame.title = tTitle

    local tSub = alertFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    tSub:SetPoint("TOPLEFT", tTitle, "BOTTOMLEFT", 0, -5)
    tSub:SetPoint("RIGHT", alertFrame, "LEFT", 576, 0)
    tSub:SetJustifyH("LEFT")
    if tSub.SetTextColor then tSub:SetTextColor(0.93, 0.90, 0.95, 1.0) end
    if tSub.SetSpacing then pcall(tSub.SetSpacing, tSub, 2) end
    if tSub.SetWordWrap then tSub:SetWordWrap(true) end
    if tSub.SetMaxLines then pcall(tSub.SetMaxLines, tSub, 2) end
    BumpFont(tSub, 12.5)
    alertFrame.sub = tSub

    local hintRule = alertFrame:CreateTexture(nil, "BORDER", nil, 0)
    hintRule:SetPoint("TOPLEFT", alertFrame, "TOPLEFT", 250, -139)
    hintRule:SetSize(326, 1)
    Theme.ApplyGradient(hintRule, "HORIZONTAL", 0.85, 0.65, 0.24, 0.40, 0.85, 0.65, 0.24, 0.0)
    alertFrame.hintRule = hintRule

    local tHint = alertFrame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    tHint:SetPoint("TOPLEFT", alertFrame, "TOPLEFT", 250, -143)
    tHint:SetPoint("RIGHT", alertFrame, "LEFT", 576, 0)
    tHint:SetJustifyH("LEFT")
    if tHint.SetWordWrap then tHint:SetWordWrap(false) end
    BumpFont(tHint, 10)
    tHint:SetText("|cff9a90acЛКМ: список  |  ПКМ: отслеживать  |  Тащить: позиция|r")
    alertFrame.hint = tHint

    -- Pure-Lua entrance fade & urgent glow pulse (never relies on Scale AnimationGroup,
    -- which can scale frames to 0x0 on WoW Classic/Forever 1.60.1 builds).
    alertFrame._shownAt = 0
    alertFrame._urgentGlow = false
    alertFrame._pulseSpeed = 5.5

    alertFrame.PlayBannerEffect = function(isUrgent, alertKind)
        local now = GetTime and SafeNum(GetTime()) or 0
        alertFrame._shownAt = now
        -- Баннер мог быть скрыт — возвращаем покадровую анимацию затухания.
        if alertFrame._alertOnUpdate then
            alertFrame:SetScript("OnUpdate", alertFrame._alertOnUpdate)
        end
        alertFrame._urgentGlow = (isUrgent == true)
        alertFrame._pulseSpeed = (alertKind == "stealth" or alertKind == "cast") and 8.0 or 5.2
        if alertFrame.SetScale then pcall(alertFrame.SetScale, alertFrame, 1.0) end
        alertFrame._alphaSettled = false
        alertFrame:SetAlpha(1.0)
        if plateGlow then
            plateGlow:SetAlpha(isUrgent and 0.65 or 0.24)
        end
    end

    alertFrame.StopBannerEffect = function()
        alertFrame._urgentGlow = false
        if plateGlow then plateGlow:SetAlpha(0) end
    end

    alertFrame.ApplyFactionStyle = function(faction, classFile, isUrgent, alertKind, raceFile, sex, liveUnit)
        local tex = alertFrame.factionLogo
        alertFrame._factionApplied = faction or "Neutral"
        if alertFrame.raceLogo and alertFrame.ApplyRaceIcon then
            alertFrame.ApplyRaceIcon(alertFrame.raceLogo, raceFile, sex, liveUnit, faction)
        end
        if tex and tex._roundMask and tex.RemoveMaskTexture then
            pcall(tex.RemoveMaskTexture, tex, tex._roundMask)
        end
        if faction == "Horde" or faction == "Alliance" then
            local lower = string.lower(faction)
            local atlases = {
                "talenttree-" .. lower .. "-cornerlogo",
                "UI-HUD-UnitFrame-Player-PVP-" .. faction .. "Icon",
                "poi-" .. lower,
            }
            local applied = false
            if tex.SetAtlas then
                local hasInfo = C_Texture and C_Texture.GetAtlasInfo
                for i = 1, #atlases do
                    if (not hasInfo) or C_Texture.GetAtlasInfo(atlases[i]) then
                        pcall(tex.SetTexCoord, tex, 0, 1, 0, 1)
                        local okA, atlOk = pcall(tex.SetAtlas, tex, atlases[i], false, nil, true)
                        if okA and atlOk ~= false then
                            tex._emblemArt = atlases[i]
                            applied = true
                            break
                        end
                    end
                end
            end
            if not applied then
                local fallbackPath = "Interface\\TargetingFrame\\UI-PVP-" .. faction
                tex:SetTexture(fallbackPath)
                pcall(tex.SetTexCoord, tex, 0, 0.65625, 0, 0.65625)
                tex._emblemArt = fallbackPath
            end
        else
            tex:SetTexture(TEX.EYE)
            pcall(tex.SetTexCoord, tex, 0.08, 0.92, 0.08, 0.92)
            tex._emblemArt = TEX.EYE
        end
        if tex and tex._roundMask and tex.AddMaskTexture then
            pcall(tex.AddMaskTexture, tex, tex._roundMask)
        end

        local plateTex = RASTER_TEX.obsidian
        local gr, gg, gb = 0.62, 0.36, 0.95
        local rr, rg, rb = 0.96, 0.78, 0.30

        if alertKind == "burst" then
            plateTex = RASTER_TEX.burst
            gr, gg, gb = 1.00, 0.58, 0.12
            rr, rg, rb = 1.00, 0.68, 0.20
        elseif alertKind == "stealth" or alertKind == "cast" or faction == "Horde" or isUrgent then
            plateTex = RASTER_TEX.crimson
            if alertKind == "cast" then
                gr, gg, gb = 1.00, 0.10, 0.38
                rr, rg, rb = 1.00, 0.22, 0.42
            elseif alertKind == "stealth" then
                gr, gg, gb = 1.00, 0.18, 0.32
                rr, rg, rb = 1.00, 0.28, 0.38
            else
                gr, gg, gb = 0.95, 0.16, 0.20
                rr, rg, rb = 0.98, 0.30, 0.30
            end
        elseif faction == "Alliance" then
            plateTex = RASTER_TEX.alliance
            gr, gg, gb = 0.22, 0.58, 1.00
            rr, rg, rb = 0.36, 0.72, 1.00
        end

        plateBg:SetTexture(plateTex)
        alertFrame._plateTexture = plateTex
        if plateGlow.SetVertexColor then plateGlow:SetVertexColor(gr, gg, gb, 1.0) end
        if compassRing.SetVertexColor then compassRing:SetVertexColor(rr, rg, rb, 0.92) end
        if crestInnerBg.SetVertexColor then
            if faction == "Horde" then
                crestInnerBg:SetVertexColor(0.28, 0.05, 0.07, 0.96)
            elseif faction == "Alliance" then
                crestInnerBg:SetVertexColor(0.05, 0.12, 0.28, 0.96)
            else
                crestInnerBg:SetVertexColor(0.08, 0.05, 0.14, 0.96)
            end
        end

        if classFile and alertFrame.ApplyClassIcon(classBadge, classFile) then
            classBadge:Show()
        else
            classBadge:Hide()
        end
    end
end

local ALERT_PRIORITY = { scan = 1, killer = 2, burst = 3, stealth = 4, cast = 5 }
NS.ALERT_PRIORITY = ALERT_PRIORITY

local alertTargetBtn = CreateFrame("Button", "MyDeathNoteForeverAlertTargetBtn", alertFrame)
do
    alertTargetBtn:SetPoint("TOPLEFT", alertFrame, "TOPLEFT", 150, -56)
    alertTargetBtn:SetPoint("BOTTOMRIGHT", alertFrame, "BOTTOMRIGHT", -166, 52)
    alertTargetBtn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    alertTargetBtn:RegisterForDrag("LeftButton")
    alertTargetBtn:SetScript("OnDragStart", function(self)
        self._wasDragged = true
        alertFrame._isDragging = true
        alertFrame:StartMoving()
    end)
    alertTargetBtn:SetScript("OnDragStop", function(self)
        alertFrame:StopMovingOrSizing()
        alertFrame._isDragging = false
        local p, _, rp, x, y = alertFrame:GetPoint()
        local sx, sy = SafeNum(x), SafeNum(y)
        if MyDeathNoteForeverDB and MyDeathNoteForeverDB.settings and type(p) == "string" and type(rp) == "string" and sx and sy then
            MyDeathNoteForeverDB.settings.alertPoint = { p, "UIParent", rp, sx, sy }
        end
        if C_Timer and C_Timer.After then
            C_Timer.After(0.05, function() self._wasDragged = false end)
        else
            self._wasDragged = false
        end
    end)

    alertTargetBtn:SetScript("OnEnter", function(self)
        if GameTooltip then
            local L = NS.L
            GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
            GameTooltip:AddLine("|cffdca77f" .. L("Быстрые действия", "Quick Actions") .. "|r")
            if alertFrame._tgtName then
                GameTooltip:AddLine(L("ЛКМ: Открыть / добавить " .. alertFrame._tgtName .. " в списке", "Click: Open / add " .. alertFrame._tgtName .. " in list"), 0.55, 0.95, 0.65)
                GameTooltip:AddLine(L("ПКМ: Добавить / отслеживать на карте и неймплейтах", "Right-Click: Add / track on map and nameplates"), 1, 0.85, 0.4)
                GameTooltip:AddLine(L("Перетаскивание: Переместить табличку", "Drag: Move alert plate"), 0.72, 0.72, 0.82)
            end
            GameTooltip:Show()
        end
    end)
    alertTargetBtn:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    alertTargetBtn:SetScript("OnClick", function(self, button)
        if self._wasDragged or alertFrame._isDragging or not alertFrame._tgtName then return end
        local k, _, fn = NormalizeName(alertFrame._tgtName)
        local existingEntry, foundKey = FindEntry(k, fn)
        if button == "RightButton" then
            local liveUnit = State.alertTargetGUID and ResolveUnitByGUID(State.alertTargetGUID) or nil
            local mID, mX, mY, mName
            if liveUnit then mID, mX, mY, mName = CaptureMapCoords(liveUnit) end
            local e = UpsertTarget(alertFrame._tgtName, {
                guid      = State.alertTargetGUID,
                classFile = alertFrame._tgtClass,
                level     = alertFrame._tgtLevel,
                guild     = alertFrame._tgtGuild,
                specName  = alertFrame._tgtSpec,
                zone      = GetZoneDisplay(),
                mapID     = mID,
                mapX      = mX,
                mapY      = mY,
                coordZone = mName,
                online    = true,
                tracked   = true,
                source    = "alert",
            })
            if e then
                e.tracked = true
                PrintMsg(L("Добавлен в отслеживание: ", "Added to tracking: ") .. e.name)
                if NS.RefreshAllPlateMarkers then NS.RefreshAllPlateMarkers() end
                NotifyDataChanged("pins")
                NotifyDataChanged("list")
            end
        else
            if foundKey and existingEntry then
                State.highlightedTargetKey = foundKey
                if NS.OpenUI then NS.OpenUI("list") end
            else
                local liveUnit = State.alertTargetGUID and ResolveUnitByGUID(State.alertTargetGUID) or nil
                local mID, mX, mY, mName
                if liveUnit then mID, mX, mY, mName = CaptureMapCoords(liveUnit) end
                local e = UpsertTarget(alertFrame._tgtName, {
                    guid      = State.alertTargetGUID,
                    classFile = alertFrame._tgtClass,
                    level     = alertFrame._tgtLevel,
                    guild     = alertFrame._tgtGuild,
                    specName  = alertFrame._tgtSpec,
                    zone      = GetZoneDisplay(),
                    mapID     = mID,
                    mapX      = mX,
                    mapY      = mY,
                    coordZone = mName,
                    online    = true,
                    tracked   = true,
                    source    = "alert",
                })
                if e then
                    State.highlightedTargetKey = e.key
                    PrintMsg(L("Добавлен и открыт в списке: ", "Added and opened in list: ") .. e.name)
                    if NS.RefreshAllPlateMarkers then NS.RefreshAllPlateMarkers() end
                    NotifyDataChanged("pins")
                    if NS.OpenUI then NS.OpenUI("list") end
                end
            end
        end
    end)
    alertFrame.targetBtn = alertTargetBtn

    alertFrame.GetUnitDistanceBand = function(unit)
        if not unit or not UnitExists or SafeBool(UnitExists(unit)) ~= true then
            return nil, nil
        end
        if CheckInteractDistance and (not InCombatLockdown or not InCombatLockdown()) then
            local ok3, r10 = pcall(CheckInteractDistance, unit, 3)
            if ok3 and SafeBool(r10) == true then
                return L("<10м", "<10m"), "ffff4455"
            end
            local ok1, r28 = pcall(CheckInteractDistance, unit, 1)
            if ok1 and SafeBool(r28) == true then
                return L("<28м", "<28m"), "ffffcc44"
            elseif ok1 and SafeBool(r28) == false then
                return L(">28м", ">28m"), "ff9a90ac"
            end
        end
        -- Combat-safe range fallback for Forever / Retail (avoids CheckInteractDistance lockdown)
        if C_Item and C_Item.IsItemInRange then
            local ok5, r5 = pcall(C_Item.IsItemInRange, 37727, unit)
            if ok5 and SafeBool(r5) == true then
                return L("<10м", "<10m"), "ffff4455"
            end
            local ok20, r20 = pcall(C_Item.IsItemInRange, 21519, unit)
            if ok20 and SafeBool(r20) == true then
                return L("<25м", "<25m"), "ffffcc44"
            end
        end
        if UnitInRange then
            local okR, inRange = pcall(UnitInRange, unit)
            if okR then
                local b = SafeBool(inRange)
                if b == true then
                    return L("<40м", "<40m"), "ffffaa33"
                elseif b == false then
                    return L(">40м", ">40m"), "ff9a90ac"
                end
            end
        end
        return nil, nil
    end
end

local function ConfigureAlertTargetButton(name, guid, cls, lvl, guild, spec)
    alertFrame._tgtName   = name
    State.alertTargetGUID = guid
    alertFrame._tgtClass  = cls
    alertFrame._tgtLevel  = lvl
    alertFrame._tgtGuild  = guild
    alertFrame._tgtSpec   = spec
end

local function FormatDirectionFromRelAngle(rel)
    local L = NS.L
    local deg = math.deg(rel)
    if deg > 180 then deg = deg - 360 end
    if deg < -180 then deg = deg + 360 end
    local a = math.abs(deg)
    if a <= 22.5 then
        return L("Впереди", "Ahead")
    elseif a >= 157.5 then
        return L("Сзади", "Behind")
    elseif deg > 0 then
        if a < 67.5 then return L("Спереди-сл.", "Front-Left")
        elseif a <= 112.5 then return L("Слева", "Left")
        else return L("Сзади-сл.", "Back-Left") end
    else
        if a < 67.5 then return L("Спереди-спр.", "Front-Right")
        elseif a <= 112.5 then return L("Справа", "Right")
        else return L("Сзади-спр.", "Back-Right") end
    end
end

local ComputeRelativeArrowAngle
do
    local pCacheAt, pCacheMap, pCacheFace, pCacheX, pCacheY = -1, nil, nil, nil, nil
    ComputeRelativeArrowAngle = function(unit)
        if not unit or not UnitExists or SafeBool(UnitExists(unit)) ~= true then return nil end

        if C_Map and C_Map.GetBestMapForUnit and C_Map.GetPlayerMapPosition and GetPlayerFacing then
            local now = GetTime and SafeNum(GetTime()) or 0
            if (now - pCacheAt) > 0.08 then
                pCacheAt = now
                pCacheMap, pCacheFace, pCacheX, pCacheY = nil, nil, nil, nil
                local okM, rawMapID = pcall(C_Map.GetBestMapForUnit, "player")
                local okF, rawFacing = pcall(GetPlayerFacing)
                local mapID = okM and SafeNum(rawMapID)
                local facing = okF and SafeNum(rawFacing)
                if mapID and mapID > 0 and facing then
                    local okP, pPos = pcall(C_Map.GetPlayerMapPosition, mapID, "player")
                    if okP and pPos then
                        local px, py = ExtractVectorXY(pPos)
                        if px and py and (px > 0 or py > 0) and px >= 0 and px <= 1 and py >= 0 and py <= 1 then
                            pCacheMap, pCacheFace, pCacheX, pCacheY = mapID, facing, px, py
                        end
                    end
                end
            end
            if pCacheMap and pCacheFace and pCacheX and pCacheY then
                local okU, uPos = pcall(C_Map.GetPlayerMapPosition, pCacheMap, unit)
                if okU and uPos then
                    local ux, uy = ExtractVectorXY(uPos)
                    if ux and uy and (ux > 0 or uy > 0) and ux >= 0 and ux <= 1 and uy >= 0 and uy <= 1 then
                        local dx, dy = ux - pCacheX, pCacheY - uy
                        if (dx * dx + dy * dy) > 1e-10 then
                            local bearing = math.atan2(-dx, dy)
                            local rel = (bearing - pCacheFace + math.pi) % (2 * math.pi) - math.pi
                            return rel
                        end
                    end
                end
            end
        end

        if C_NamePlate and C_NamePlate.GetNamePlateForUnit and UIParent and UIParent.GetCenter then
            local okPl, plate = pcall(C_NamePlate.GetNamePlateForUnit, unit)
            if okPl and plate and not IsPlateForbidden(plate)
                and (not plate.IsVisible or SafeBool(plate:IsVisible()) == true)
                and plate.GetCenter then
                local okS, sx, sy = pcall(plate.GetCenter, plate)
                local okC, cx, cy = pcall(UIParent.GetCenter, UIParent)
                sx = okS and SafeNum(sx)
                sy = okS and SafeNum(sy)
                cx = okC and SafeNum(cx)
                cy = okC and SafeNum(cy)
                if sx and sy and cx and cy then
                    local pScale = (plate.GetEffectiveScale and SafeNum(select(2, pcall(plate.GetEffectiveScale, plate)))) or 1
                    local uScale = (UIParent.GetEffectiveScale and SafeNum(select(2, pcall(UIParent.GetEffectiveScale, UIParent)))) or 1
                    local dx = sx * pScale - cx * uScale
                    local dy = sy * pScale - cy * uScale
                    if math.abs(dx) > 10 or math.abs(dy) > 10 then
                        return math.atan2(-dx, (math.abs(dy) < 1) and 1 or dy)
                    end
                end
            end
        end

        return nil
    end
end

local UpdateAlertDirection
local ApplyDirectionToWidgets
do
    local dirFixedUnits = { "target", "focus", "mouseover" }
    local dirCandidates = {}

    ApplyDirectionToWidgets = function(arrowTex, dirLbl, targetGUID, isFactionScan, IsOppFn, stealthRem)
        if not arrowTex or not dirLbl then return end
        local liveUnit = targetGUID and ResolveUnitByGUID(targetGUID) or nil
        local rel = liveUnit and ComputeRelativeArrowAngle(liveUnit) or nil

        if not rel and isFactionScan and IsOppFn then
            WipeTable(dirCandidates)
            for i = 1, #dirFixedUnits do
                dirCandidates[i] = dirFixedUnits[i]
            end
            if C_NamePlate and C_NamePlate.GetNamePlates then
                local ok, plates = pcall(C_NamePlate.GetNamePlates)
                if ok and type(plates) == "table" then
                    for i = 1, #plates do
                        local u = GetPlateUnit(plates[i])
                        if u then dirCandidates[#dirCandidates + 1] = u end
                    end
                end
            end
            for i = 1, #dirCandidates do
                if IsOppFn(dirCandidates[i]) then
                    rel = ComputeRelativeArrowAngle(dirCandidates[i])
                    if rel then break end
                end
            end
        end

        local stealthSuffix = (stealthRem and stealthRem > 0) and string.format(" |cffff5566%.1fс|r", stealthRem) or ""
        if rel then
            if arrowTex.SetRotation then arrowTex:SetRotation(rel) end
            arrowTex:Show()
            dirLbl:SetText("|cffffd24d" .. FormatDirectionFromRelAngle(rel) .. "|r" .. stealthSuffix)
            dirLbl:Show()
        else
            arrowTex:Hide()
            local distLbl, distHex = nil, nil
            if liveUnit and alertFrame.GetUnitDistanceBand then
                distLbl, distHex = alertFrame.GetUnitDistanceBand(liveUnit)
            end
            if stealthRem and stealthRem > 0 then
                dirLbl:SetText(string.format("|cffff5566Инвиз: %.1fс|r", stealthRem))
                dirLbl:Show()
            elseif distLbl then
                dirLbl:SetText("|c" .. distHex .. distLbl .. "|r")
                dirLbl:Show()
            else
                dirLbl:SetText(isFactionScan and "|cffff9933Рядом|r" or "")
            end
        end
    end

    UpdateAlertDirection = function(IsOppFn)
        local now = GetTime and SafeNum(GetTime()) or 0
        local rem = (alertFrame._stealthUntil and alertFrame._stealthUntil > now) and (alertFrame._stealthUntil - now) or nil
        ApplyDirectionToWidgets(alertFrame.arrow, alertFrame.dirLabel, State.alertTargetGUID, State.alertFactionScan, IsOppFn, rem)
    end
end

local IsOppositeFactionPlayer

alertFrame._alertOnUpdate = function(self)
    if self._isDragging then return end
    local now = GetTime and SafeNum(GetTime()) or 0
    if now >= (State.alertHideAt or 0) then
        if self.StopBannerEffect then self.StopBannerEffect() end
        self:Hide()
        -- Скрытый фрейм всё равно продолжает получать OnUpdate каждый кадр.
        -- Снимаем скрипт; PlayBannerEffect/Show снова его поставят.
        self:SetScript("OnUpdate", nil)
        self:SetAlpha(1)
        State.alertTargetGUID = nil
        State.alertFactionScan = false
        self._stealthUntil = nil
        self._activeAlertPriority = 0
        return
    elseif (State.alertHideAt - now) < 0.8 then
        self._alphaSettled = false
        self:SetAlpha(math.max(0.05, (State.alertHideAt - now) / 0.8))
    elseif (now - (self._shownAt or 0)) < 0.14 then
        local t = math.max(0.15, (now - (self._shownAt or 0)) / 0.14)
        self._alphaSettled = false
        self:SetAlpha(math.min(1.0, t))
    elseif not self._alphaSettled then
        -- Полная непрозрачность выставляется один раз, а не каждый кадр:
        -- SetAlpha заставляет клиент пересчитывать прозрачность поддерева.
        self._alphaSettled = true
        self:SetAlpha(1)
    end
    if self._urgentGlow and self.plateGlow then
        local pa = 0.22 + 0.56 * (0.5 + 0.5 * math.sin(now * (self._pulseSpeed or 5.5)))
        self.plateGlow:SetAlpha(pa)
    end
    if (now - (State.lastAlertDirRefresh or 0)) >= 0.12 then
        State.lastAlertDirRefresh = now
        if self._stealthUntil and self._stealthUntil <= now then
            self._stealthUntil = nil
        end
        UpdateAlertDirection(IsOppositeFactionPlayer)
    end
end
alertFrame:SetScript("OnUpdate", alertFrame._alertOnUpdate)

local factionAlertState = {
    globalAt = 0,
    soundAt = 0,
    pFac = nil,
    pFacAt = -1,
    byActor = {},
    bannerShownAt = {},
    seenActors = {},
    stealthAt = {},
    burstAt = {},
    castAt = {},
    BANNER_COOLDOWN = 300, -- 5 minutes per hostile player for banner + mini-plate + sound
    STEALTH_SPELL_IDS = {
        [1784] = true, [1785] = true, [1786] = true, [1787] = true,
        [1856] = true, [1857] = true, [26889] = true,
        [5215] = true, [6783] = true, [9913] = true,
        [58984] = true, [20580] = true,
        [51753] = true, [199483] = true,
        [115191] = true, [185313] = true, [185422] = true,
    },
    STEALTH_SPELL_NAMES = {
        ["незаметность"] = true, ["stealth"] = true,
        ["исчезновение"] = true, ["vanish"] = true,
        ["крадущийся зверь"] = true, ["prowl"] = true,
        ["слиться с тенью"] = true, ["shadowmeld"] = true,
        ["камуфляж"] = true, ["camouflage"] = true,
        ["танец теней"] = true, ["shadow dance"] = true,
    },
    BURST_SPELL_IDS = {
        [31884] = true, [642] = true, [1020] = true, [1022] = true, [5599] = true, [10278] = true,
        [12042] = true, [12472] = true, [11129] = true, [45438] = true,
        [1719] = true, [12292] = true, [46924] = true, [20230] = true, [871] = true,
        [13750] = true, [51690] = true, [31224] = true, [5277] = true, [14177] = true, [13877] = true,
        [50334] = true, [48505] = true, [22812] = true, [17116] = true,
        [19574] = true, [3045] = true, [19263] = true,
        [10060] = true, [47585] = true, [33206] = true,
        [16166] = true, [2825] = true, [32182] = true,
        [47241] = true, [103958] = true,
        [48792] = true, [49016] = true,
    },
    BURST_SPELL_NAMES = {
        ["гнев карателя"] = true, ["avenging wrath"] = true,
        ["божественный щит"] = true, ["divine shield"] = true,
        ["благословение защиты"] = true, ["blessing of protection"] = true, ["длань защиты"] = true, ["hand of protection"] = true,
        ["мощь тайной магии"] = true, ["arcane power"] = true,
        ["стылая кровь"] = true, ["icy veins"] = true,
        ["возгорание"] = true, ["combustion"] = true,
        ["ледяная глыба"] = true, ["ice block"] = true,
        ["безрассудство"] = true, ["recklessness"] = true,
        ["инстинкт смерти"] = true, ["death wish"] = true,
        ["возмездие"] = true, ["retaliation"] = true,
        ["глухая оборона"] = true, ["shield wall"] = true,
        ["вихрь клинков"] = true, ["bladestorm"] = true,
        ["выброс адреналина"] = true, ["adrenaline rush"] = true,
        ["череда убийств"] = true, ["killing spree"] = true,
        ["плащ теней"] = true, ["cloak of shadows"] = true,
        ["ускользание"] = true, ["evasion"] = true,
        ["хладнокровие"] = true, ["cold blood"] = true,
        ["шквал клинков"] = true, ["blade flurry"] = true,
        ["берсерк"] = true, ["berserk"] = true,
        ["звездопад"] = true, ["starfall"] = true,
        ["дубовая кожа"] = true, ["barkskin"] = true,
        ["природная стремительность"] = true, ["nature's swiftness"] = true,
        ["звериный гнев"] = true, ["bestial wrath"] = true,
        ["быстрая стрельба"] = true, ["rapid fire"] = true,
        ["сдерживание"] = true, ["deterrence"] = true,
        ["придание сил"] = true, ["power infusion"] = true,
        ["слияние с тьмой"] = true, ["dispersion"] = true,
        ["подавление боли"] = true, ["pain suppression"] = true,
        ["покорение стихий"] = true, ["elemental mastery"] = true,
        ["жажда крови"] = true, ["bloodlust"] = true,
        ["героизм"] = true, ["heroism"] = true,
        ["метаморфоза"] = true, ["metamorphosis"] = true,
        ["незыблемость льда"] = true, ["icebound fortitude"] = true,
    },
    DANGER_CAST_IDS = {
        [118] = true, [12824] = true, [12825] = true, [12826] = true, [28271] = true, [28272] = true, [61305] = true, [61721] = true, [61780] = true,
        [5782] = true, [6213] = true, [6215] = true,
        [19434] = true, [20900] = true, [20901] = true, [20902] = true, [20903] = true, [20904] = true, [49050] = true,
        [11366] = true, [12505] = true, [12522] = true, [12523] = true, [12524] = true, [12525] = true, [12526] = true, [18809] = true, [42891] = true,
        [6353] = true, [17924] = true,
        [6358] = true,
        [2637] = true, [18657] = true, [18658] = true,
        [50796] = true, [59172] = true, [116858] = true,
        [33786] = true,
        [51514] = true,
        [605] = true, [10911] = true, [10912] = true,
    },
    DANGER_CAST_NAMES = {
        ["превращение"] = true, ["polymorph"] = true,
        ["страх"] = true, ["fear"] = true,
        ["прицельный выстрел"] = true, ["aimed shot"] = true,
        ["огненная глыба"] = true, ["pyroblast"] = true,
        ["ожог души"] = true, ["soul fire"] = true,
        ["соблазн"] = true, ["seduction"] = true,
        ["спячка"] = true, ["hibernate"] = true,
        ["стрела хаоса"] = true, ["chaos bolt"] = true,
        ["смерч"] = true, ["cyclone"] = true,
        ["сглаз"] = true, ["hex"] = true,
        ["контроль над разумом"] = true, ["mind control"] = true,
    },
}

function factionAlertState.MatchSpellSet(idTbl, nameTbl, spellId, spellName)
    if spellId and idTbl[spellId] then return true end
    if type(spellName) == "string" and spellName ~= "" then
        local ln = LowerUTF8(Trim(spellName))
        if ln ~= "" and nameTbl[ln] then return true end
    end
    return false
end

function factionAlertState.IsStealthSpell(spellId, spellName)
    return factionAlertState.MatchSpellSet(factionAlertState.STEALTH_SPELL_IDS, factionAlertState.STEALTH_SPELL_NAMES, spellId, spellName)
end

function factionAlertState.IsBurstSpell(spellId, spellName)
    return factionAlertState.MatchSpellSet(factionAlertState.BURST_SPELL_IDS, factionAlertState.BURST_SPELL_NAMES, spellId, spellName)
end

function factionAlertState.IsDangerCastSpell(spellId, spellName)
    return factionAlertState.MatchSpellSet(factionAlertState.DANGER_CAST_IDS, factionAlertState.DANGER_CAST_NAMES, spellId, spellName)
end

function factionAlertState.NormalizeActorKey(key, name)
    local raw = (type(key) == "string" and key ~= "" and key) or (type(name) == "string" and name ~= "" and name) or nil
    if not raw then return nil end
    return LowerUTF8(Trim(raw))
end

function factionAlertState.WasBannerShownRecently(now, guid, key, name)
    local bsa = factionAlertState.bannerShownAt
    local cd = factionAlertState.BANNER_COOLDOWN or 300
    if type(guid) == "string" and guid ~= "" and bsa[guid] and (now - bsa[guid]) < cd then
        return true
    end
    local nk = factionAlertState.NormalizeActorKey(key, name)
    if nk and bsa[nk] and (now - bsa[nk]) < cd then
        return true
    end
    return false
end

function factionAlertState.MarkBannerShown(now, guid, key, name)
    local bsa = factionAlertState.bannerShownAt
    if type(guid) == "string" and guid ~= "" then
        bsa[guid] = now
    end
    local nk = factionAlertState.NormalizeActorKey(key, name)
    if nk then
        bsa[nk] = now
    end
end

function factionAlertState.MarkEnemySeen(now, guid, key, name, info)
    local sa = factionAlertState.seenActors
    if not sa then return nil end
    local nk = factionAlertState.NormalizeActorKey(key, name)
    local rec = (type(guid) == "string" and guid ~= "" and sa[guid]) or (nk and sa[nk]) or {}
    rec.at = now or (GetTime and SafeNum(GetTime())) or 0
    if type(info) == "table" then
        if info.name and info.name ~= "" then rec.name = info.name end
        if info.classFile and info.classFile ~= "" then rec.classFile = info.classFile end
        if info.level and info.level > 0 then rec.level = info.level end
        if info.gearScore and info.gearScore > 0 then rec.gearScore = info.gearScore end
        if info.avgILvl and info.avgILvl > 0 then rec.avgILvl = info.avgILvl end
    elseif name and name ~= "" and not rec.name then
        rec.name = name
    end
    if type(guid) == "string" and guid ~= "" then sa[guid] = rec end
    if nk then sa[nk] = rec end
    return rec
end

function factionAlertState.FindSeenActor(guid, key, name)
    local sa = factionAlertState.seenActors
    if not sa then return nil end
    if type(guid) == "string" and guid ~= "" and sa[guid] then
        return sa[guid]
    end
    local nk = factionAlertState.NormalizeActorKey(key, name)
    if nk and sa[nk] then
        return sa[nk]
    end
    return nil
end

local function GetLocalizedClassDisplay(cls)
    if not cls or cls == "" then return nil end
    local up = string.upper(cls)
    local map = {
        WARRIOR     = L("Воин", "Warrior"),
        MAGE        = L("Маг", "Mage"),
        ROGUE       = L("Разбойник", "Rogue"),
        DRUID       = L("Друид", "Druid"),
        HUNTER      = L("Охотник", "Hunter"),
        SHAMAN      = L("Шаман", "Shaman"),
        PRIEST      = L("Жрец", "Priest"),
        WARLOCK     = L("Чернокнижник", "Warlock"),
        PALADIN     = L("Паладин", "Paladin"),
        DEATHKNIGHT = L("Рыцарь смерти", "Death Knight"),
        MONK        = L("Монах", "Monk"),
        DEMONHUNTER = L("Охотник на демонов", "Demon Hunter"),
        EVOKER      = L("Пробудитель", "Evoker"),
    }
    if map[up] then return map[up] end
    if _G.LOCALIZED_CLASS_NAMES_MALE and _G.LOCALIZED_CLASS_NAMES_MALE[up] then
        return SafeStr(_G.LOCALIZED_CLASS_NAMES_MALE[up])
    end
    return up
end

function factionAlertState.EnsureSoloArrowFrame()
    if alertFrame._soloArrow then return alertFrame._soloArrow end
    local solo = CreateFrame("Frame", "MyDeathNoteForeverDirArrowFrame", UIParent)
    solo:SetSize(296, 122)
    local pt = (MyDeathNoteForeverDB and MyDeathNoteForeverDB.settings and MyDeathNoteForeverDB.settings.soloArrowPoint) or { "TOP", "UIParent", "TOP", 0, -120 }
    solo:SetPoint(pt[1], _G[pt[2]] or UIParent, pt[3], pt[4], pt[5])
    solo:SetFrameStrata("HIGH")
    solo:SetMovable(true)
    solo:EnableMouse(true)
    solo:SetClampedToScreen(true)
    solo:RegisterForDrag("LeftButton")

    local plateTex = solo:CreateTexture(nil, "BACKGROUND", nil, 0)
    plateTex:SetAllPoints(solo)
    plateTex:SetTexture(RASTER_TEX.dirPlate)
    plateTex:SetTexCoord(0, 1, 0, 1)
    solo.plateTex = plateTex

    local ring = solo:CreateTexture(nil, "OVERLAY", nil, 1)
    ring:SetSize(62, 62)
    ring:SetPoint("TOPLEFT", solo, "TOPLEFT", 18, -14)
    ring:SetTexture(RASTER_TEX.compassRing)
    ring:SetTexCoord(0, 1, 0, 1)
    solo.compassRing = ring

    local raceBg = solo:CreateTexture(nil, "BACKGROUND", nil, 1)
    raceBg:SetSize(50, 50)
    raceBg:SetPoint("CENTER", ring, "CENTER", 0, 0)
    raceBg:SetTexture(TEX.UI.circleMask or "Interface\\CHARACTERFRAME\\TempPortraitAlphaMask")
    if raceBg.SetVertexColor then raceBg:SetVertexColor(0.06, 0.04, 0.08, 0.96) end
    solo.raceInnerBg = raceBg

    local raceLogo = solo:CreateTexture(nil, "ARTWORK", nil, 1)
    raceLogo:SetSize(50, 50)
    raceLogo:SetPoint("CENTER", ring, "CENTER", 0, 0)
    raceLogo:SetTexture(TEX.EYE)
    raceLogo:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    if solo.CreateMaskTexture and raceLogo.AddMaskTexture then
        local rMask = solo:CreateMaskTexture()
        rMask:SetTexture(TEX.UI.circleMask or "Interface\\CHARACTERFRAME\\TempPortraitAlphaMask")
        rMask:SetAllPoints(raceLogo)
        pcall(raceLogo.AddMaskTexture, raceLogo, rMask)
        raceLogo._roundMask = rMask
    end
    solo.raceLogo = raceLogo

    local arrow = solo:CreateTexture(nil, "OVERLAY", nil, 3)
    arrow:SetSize(20, 20)
    arrow:SetPoint("BOTTOMRIGHT", ring, "BOTTOMRIGHT", 3, -3)
    arrow:SetTexture(RASTER_TEX.compassArrow)
    arrow:SetTexCoord(0, 1, 0, 1)
    arrow:Hide()
    solo.arrow = arrow

    local dirLbl = solo:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    dirLbl:SetPoint("TOP", ring, "BOTTOM", 0, -2)
    dirLbl:SetWidth(76)
    dirLbl:SetJustifyH("CENTER")
    Theme.ApplyFont(dirLbl, "semibold", 10.5, "OUTLINE")
    if dirLbl.SetShadowOffset then pcall(dirLbl.SetShadowOffset, dirLbl, 1, -1) end
    if dirLbl.SetShadowColor then pcall(dirLbl.SetShadowColor, dirLbl, 0, 0, 0, 0.92) end
    solo.dirLabel = dirLbl

    local nameLbl = solo:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    nameLbl:SetPoint("TOPLEFT", ring, "TOPRIGHT", 10, -2)
    nameLbl:SetPoint("RIGHT", solo, "RIGHT", -16, 0)
    nameLbl:SetJustifyH("LEFT")
    if nameLbl.SetWordWrap then nameLbl:SetWordWrap(true) end
    if nameLbl.SetMaxLines then pcall(nameLbl.SetMaxLines, nameLbl, 2) end
    if nameLbl.SetSpacing then pcall(nameLbl.SetSpacing, nameLbl, 1) end
    Theme.ApplyFont(nameLbl, "bold", 13.5, "OUTLINE")
    if nameLbl.SetShadowOffset then pcall(nameLbl.SetShadowOffset, nameLbl, 1, -1) end
    if nameLbl.SetShadowColor then pcall(nameLbl.SetShadowColor, nameLbl, 0, 0, 0, 0.92) end
    solo.nameLabel = nameLbl

    local infoLbl = solo:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    infoLbl:SetPoint("TOPLEFT", nameLbl, "BOTTOMLEFT", 0, -4)
    infoLbl:SetPoint("RIGHT", solo, "RIGHT", -16, 0)
    infoLbl:SetJustifyH("LEFT")
    if infoLbl.SetWordWrap then infoLbl:SetWordWrap(true) end
    if infoLbl.SetMaxLines then pcall(infoLbl.SetMaxLines, infoLbl, 2) end
    Theme.ApplyFont(infoLbl, "semibold", 11.5, "OUTLINE")
    if infoLbl.SetShadowOffset then pcall(infoLbl.SetShadowOffset, infoLbl, 1, -1) end
    if infoLbl.SetShadowColor then pcall(infoLbl.SetShadowColor, infoLbl, 0, 0, 0, 0.92) end
    solo.infoLabel = infoLbl

    local gsLbl = solo:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    gsLbl:SetPoint("TOPLEFT", infoLbl, "BOTTOMLEFT", 0, -4)
    gsLbl:SetPoint("RIGHT", solo, "RIGHT", -16, 0)
    gsLbl:SetJustifyH("LEFT")
    if gsLbl.SetWordWrap then gsLbl:SetWordWrap(false) end
    Theme.ApplyFont(gsLbl, "bold", 11, "OUTLINE")
    if gsLbl.SetShadowOffset then pcall(gsLbl.SetShadowOffset, gsLbl, 1, -1) end
    if gsLbl.SetShadowColor then pcall(gsLbl.SetShadowColor, gsLbl, 0, 0, 0, 0.92) end
    solo.gsLabel = gsLbl

    local metaLbl = solo:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    metaLbl:SetPoint("TOPLEFT", gsLbl, "BOTTOMLEFT", 0, -4)
    metaLbl:SetPoint("RIGHT", solo, "RIGHT", -16, 0)
    metaLbl:SetJustifyH("LEFT")
    if metaLbl.SetWordWrap then metaLbl:SetWordWrap(true) end
    if metaLbl.SetMaxLines then pcall(metaLbl.SetMaxLines, metaLbl, 2) end
    if metaLbl.SetSpacing then pcall(metaLbl.SetSpacing, metaLbl, 1) end
    Theme.ApplyFont(metaLbl, "regular", 10.5, "OUTLINE")
    if metaLbl.SetShadowOffset then pcall(metaLbl.SetShadowOffset, metaLbl, 1, -1) end
    if metaLbl.SetShadowColor then pcall(metaLbl.SetShadowColor, metaLbl, 0, 0, 0, 0.92) end
    solo.metaLabel = metaLbl

    solo:SetScript("OnDragStart", function(self)
        self._isDragging = true
        self._justDragged = true
        self:StartMoving()
    end)
    solo:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        self._isDragging = false
        local p, _, rp, x, y = self:GetPoint()
        local sx, sy = SafeNum(x), SafeNum(y)
        if MyDeathNoteForeverDB and MyDeathNoteForeverDB.settings and type(p) == "string" and type(rp) == "string" and sx and sy then
            MyDeathNoteForeverDB.settings.soloArrowPoint = { p, "UIParent", rp, sx, sy }
        end
        if C_Timer and C_Timer.After then
            C_Timer.After(0.05, function() self._justDragged = false end)
        else
            self._justDragged = false
        end
    end)
    solo:SetScript("OnMouseUp", function(self, btn)
        if self._isDragging or self._justDragged or not self._tgtName then return end
        local k, _, fn = NormalizeName(self._tgtName)
        local _, fk = FindEntry(k, fn)
        if btn == "RightButton" then
            local e = UpsertTarget(self._tgtName, { guid = self._tgtGUID, tracked = true, online = true, source = "alert" })
            if e then
                e.tracked = true
                PrintMsg(L("Добавлен в отслеживание: ", "Added to tracking: ") .. e.name)
                if NS.RefreshAllPlateMarkers then NS.RefreshAllPlateMarkers() end
                NotifyDataChanged("list")
            end
        elseif btn == "LeftButton" and fk and NS.OpenUI then
            State.highlightedTargetKey = fk
            NS.OpenUI("list")
        end
    end)

    local function LayoutSoloFrame(self)
        local leftBlockW = 90
        local rightPad = 16
        local wName = Theme.MeasureTextWidth(self.nameLabel) or 140
        local wInfo = Theme.MeasureTextWidth(self.infoLabel) or 140
        local wGS   = Theme.MeasureTextWidth(self.gsLabel) or 120
        local maxTextW = math.max(wName, wInfo, wGS, 174)
        local targetTextW = math.max(176, math.min(266, math.ceil(maxTextW + 8)))
        local soloW = leftBlockW + targetTextW + rightPad
        local availW = soloW - leftBlockW - rightPad

        self:SetWidth(soloW)
        Theme.FitFontToWidth(self.nameLabel, availW, "bold", 13.5, 10.5, "OUTLINE")
        Theme.FitFontToWidth(self.infoLabel, availW, "semibold", 11.5, 9.5, "OUTLINE")
        Theme.FitFontToWidth(self.gsLabel, availW, "bold", 11, 9.5, "OUTLINE")
        if self.metaLabel then
            self.metaLabel:SetWidth(availW)
        end

        self.nameLabel:SetWidth(availW)
        self.infoLabel:SetWidth(availW)
        self.gsLabel:SetWidth(availW)

        local hName = (self.nameLabel.GetStringHeight and SafeNum(self.nameLabel:GetStringHeight())) or 16
        local hInfo = (self.infoLabel.IsShown and self.infoLabel:IsShown() and self.infoLabel.GetStringHeight and SafeNum(self.infoLabel:GetStringHeight())) or 0
        local hGS   = (self.gsLabel.IsShown and self.gsLabel:IsShown() and self.gsLabel.GetStringHeight and SafeNum(self.gsLabel:GetStringHeight())) or 0
        local hMeta = (self.metaLabel and self.metaLabel.IsShown and self.metaLabel:IsShown() and self.metaLabel.GetStringHeight and SafeNum(self.metaLabel:GetStringHeight())) or 0

        local totalTextH = 16 + hName
        if hInfo > 0 then totalTextH = totalTextH + 4 + hInfo end
        if hGS > 0 then totalTextH = totalTextH + 4 + hGS end
        if hMeta > 0 then totalTextH = totalTextH + 4 + hMeta end
        local soloH = math.max(114, math.min(160, math.ceil(math.max(96, totalTextH) + 14)))
        self:SetHeight(soloH)
    end

    local function UpdateSoloInfoLines(self, entry, liveUnit, cls, lvl, gs, ail, guild, specName)
        local hex = CLASS_HEX[cls or ""] or "ffff9933"
        local clsDisp = GetLocalizedClassDisplay(cls)
        local effLvl = (lvl and lvl > 0 and lvl) or (entry and entry.level and entry.level > 0 and entry.level) or nil
        if (not effLvl) and liveUnit and UnitLevel and UnitExists and SafeBool(UnitExists(liveUnit)) == true then
            local ul = SafeNum(UnitLevel(liveUnit))
            if ul and ul > 0 then effLvl = ul end
        end
        local effSpec = (specName and specName ~= "" and specName) or (entry and entry.specName and entry.specName ~= "" and entry.specName) or nil
        local infoParts = {}
        if effLvl then infoParts[#infoParts + 1] = "|cffffd24d" .. L("Ур. ", "Lvl ") .. effLvl .. "|r" end
        if clsDisp then
            local clsStr = "|c" .. hex .. clsDisp .. "|r"
            if effSpec then clsStr = clsStr .. " |cffb8c4d8(" .. effSpec .. ")|r" end
            infoParts[#infoParts + 1] = clsStr
        end
        if #infoParts > 0 then
            self.infoLabel:SetText(table.concat(infoParts, " | "))
            self.infoLabel:Show()
        else
            self.infoLabel:SetText("")
            self.infoLabel:Hide()
        end

        local effGS = (gs and gs > 0 and gs) or (entry and entry.gearScore and entry.gearScore > 0 and entry.gearScore) or nil
        local effAil = (ail and ail > 0 and ail) or (entry and entry.avgILvl and entry.avgILvl > 0 and entry.avgILvl) or nil
        local scorePart = ""
        if entry and ((entry.killsOnMe or 0) > 0 or (entry.myKills or 0) > 0) then
            scorePart = string.format("  |cff94a3b8(|cffff5566-%d|r/|cff4ade80+%d|r)|r", entry.killsOnMe or 0, entry.myKills or 0)
        end
        if effGS then
            local ilvlSuffix = effAil and (" |cff7cb6ff| " .. effAil .. " iLvl|r") or ""
            self.gsLabel:SetText("|cffdca77fGS " .. effGS .. "|r" .. ilvlSuffix .. scorePart)
            self.gsLabel:Show()
        elseif effAil then
            self.gsLabel:SetText("|cff7cb6ff" .. effAil .. " iLvl|r" .. scorePart)
            self.gsLabel:Show()
        else
            local hasLive = liveUnit and UnitExists and SafeBool(UnitExists(liveUnit)) == true
            if hasLive then
                self.gsLabel:SetText("|cff8fa8c8" .. L("GS: осмотр...", "GS: inspecting...") .. "|r" .. scorePart)
                if NS.TryAutoInspectNearby and not self._inspectedThisShow then
                    self._inspectedThisShow = true
                    pcall(NS.TryAutoInspectNearby, liveUnit)
                end
            else
                self.gsLabel:SetText("|cff7a869a" .. L("GS: неизвестен", "GS: unknown") .. "|r" .. scorePart)
            end
            self.gsLabel:Show()
        end

        if self.metaLabel then
            local effGuild = (guild and guild ~= "" and guild) or (entry and entry.guild and entry.guild ~= "" and entry.guild) or nil
            if (not effGuild) and liveUnit and GetUnitGuildSafe then
                effGuild = GetUnitGuildSafe(liveUnit)
            end
            local effZone = (entry and entry.zone and entry.zone ~= "" and entry.zone) or GetZoneDisplay()
            local metaParts = {}
            if effGuild then metaParts[#metaParts + 1] = "|cff8fd89e<" .. effGuild .. ">|r" end
            if effZone and effZone ~= "" then metaParts[#metaParts + 1] = "|cff94a3b8" .. effZone .. "|r" end
            if entry and entry.note and entry.note ~= "" then
                metaParts[#metaParts + 1] = "|cffdca77f" .. entry.note .. "|r"
            end
            if #metaParts > 0 then
                self.metaLabel:SetText(table.concat(metaParts, " | "))
                self.metaLabel:Show()
            else
                self.metaLabel:SetText("")
                self.metaLabel:Hide()
            end
        end

        LayoutSoloFrame(self)
    end

    solo._hideAt = 0
    solo._lastRefresh = 0
    solo._lastMetaSync = 0
    solo._soloOnUpdate = function(self)
        if self._isDragging then return end
        local now = GetTime and SafeNum(GetTime()) or 0
        if now >= (self._hideAt or 0) then
            self:Hide()
            -- Скрытый фрейм продолжает получать OnUpdate: снимаем его до
            -- следующего показа, иначе в простое это холостой кадровый вызов.
            self:SetScript("OnUpdate", nil)
            self._alphaSettled = false
            self:SetAlpha(1)
            self._tgtGUID = nil
            self._factionScan = false
            self._inspectedThisShow = false
            return
        elseif (self._hideAt - now) < 0.8 then
            self._alphaSettled = false
            self:SetAlpha(math.max(0.05, (self._hideAt - now) / 0.8))
        elseif not self._alphaSettled then
            self._alphaSettled = true
            self:SetAlpha(1)
        end
        if (now - (self._lastRefresh or 0)) >= 0.12 then
            self._lastRefresh = now
            ApplyDirectionToWidgets(self.arrow, self.dirLabel, self._tgtGUID, self._factionScan, IsOppositeFactionPlayer)
        end
        if (now - (self._lastMetaSync or 0)) >= 0.35 and self._tgtName then
            self._lastMetaSync = now
            local k, _, fn = NormalizeName(self._tgtName)
            local dbEntry = k and select(1, FindEntry(k, fn))
            if not dbEntry and self._tgtGUID then
                dbEntry = select(1, FindEntryByGUID(self._tgtGUID))
            end
            local liveUnit = self._tgtGUID and ResolveUnitByGUID(self._tgtGUID) or nil
            UpdateSoloInfoLines(self, dbEntry, liveUnit, self._tgtClass, self._tgtLevel, self._tgtGS, self._tgtILvl, self._tgtGuild, self._tgtSpec)
        end
    end
    solo.UpdateSoloInfoLines = UpdateSoloInfoLines
    solo.LayoutSoloFrame = LayoutSoloFrame
    solo:Hide()
    alertFrame._soloArrow = solo
    return solo
end

function factionAlertState.ShowSoloArrow(name, guid, cls, isFactionScan, duration, extra)
    local solo = factionAlertState.EnsureSoloArrowFrame()
    local now = GetTime and SafeNum(GetTime()) or 0
    extra = type(extra) == "table" and extra or {}
    local k, _, fn = name and NormalizeName(name)
    local dbEntry = (k and select(1, FindEntry(k, fn))) or (guid and select(1, FindEntryByGUID(guid))) or nil
    local liveUnit = extra.unit or (guid and ResolveUnitByGUID(guid)) or nil

    local effClass = cls or extra.classFile or (dbEntry and dbEntry.classFile)
    if (not effClass or effClass == "") and liveUnit and UnitClass then
        local okC, _, cTok = pcall(UnitClass, liveUnit)
        if okC then effClass = SafeStr(cTok) end
    end
    local effRace  = extra.raceFile or (dbEntry and dbEntry.raceFile)
    local effSex   = extra.sex or (dbEntry and dbEntry.sex)
    local effFac   = extra.faction or (dbEntry and dbEntry.faction)
    local effLvl   = extra.level or (dbEntry and dbEntry.level)
    local effGS    = extra.gearScore or (dbEntry and dbEntry.gearScore)
    local effAil   = extra.avgILvl or (dbEntry and dbEntry.avgILvl)
    local effGuild = extra.guild or (dbEntry and dbEntry.guild)
    local effSpec  = extra.specName or (dbEntry and dbEntry.specName)

    local hex = CLASS_HEX[effClass or ""] or "ffff9933"
    solo._tgtGUID = guid
    solo._tgtName = name
    solo._tgtClass = effClass
    solo._tgtLevel = effLvl
    solo._tgtGS = effGS
    solo._tgtILvl = effAil
    solo._tgtGuild = effGuild
    solo._tgtSpec = effSpec
    solo._factionScan = isFactionScan and true or false
    solo._inspectedThisShow = false
    solo._lastRefresh = now
    solo._lastMetaSync = now
    solo._hideAt = now + (duration or 5.0)
    solo._alphaSettled = false
    if solo._soloOnUpdate then
        solo:SetScript("OnUpdate", solo._soloOnUpdate)
    end

    solo.nameLabel:SetText("|c" .. hex .. (name or L("Враг", "Enemy")) .. "|r")
    if solo.UpdateSoloInfoLines then
        solo:UpdateSoloInfoLines(dbEntry, liveUnit, effClass, effLvl, effGS, effAil, effGuild, effSpec)
    end
    if alertFrame.ApplyRaceIcon and solo.raceLogo then
        alertFrame.ApplyRaceIcon(solo.raceLogo, effRace, effSex, liveUnit, effFac)
    end

    solo:SetAlpha(1)
    solo:Show()
    if solo.Raise then solo:Raise() end
    pcall(ApplyDirectionToWidgets, solo.arrow, solo.dirLabel, guid, solo._factionScan, IsOppositeFactionPlayer)
    return solo
end

IsOppositeFactionPlayer = function(unit)
    if not unit or not UnitExists or SafeBool(UnitExists(unit)) ~= true then return false end
    if UnitIsUnit and SafeBool(UnitIsUnit(unit, "player")) == true then return false end
    local okP, isPlayer = pcall(UnitIsPlayer, unit)
    if not okP or SafeBool(isPlayer) ~= true then return false end
    if UnitIsDeadOrGhost and SafeBool(UnitIsDeadOrGhost(unit)) == true then return false end
    if not UnitFactionGroup then return false end

    local now = GetTime and SafeNum(GetTime()) or 0
    local pFaction = factionAlertState.pFac
    if not pFaction or (now - (factionAlertState.pFacAt or -1)) > 5.0 then
        local okPF, rawPF = pcall(UnitFactionGroup, "player")
        pFaction = okPF and SafeStr(rawPF) or nil
        if pFaction == "Alliance" or pFaction == "Horde" then
            factionAlertState.pFac = pFaction
            factionAlertState.pFacAt = now
        end
    end
    if pFaction ~= "Alliance" and pFaction ~= "Horde" then
        return false
    end

    if UnitIsFriend then
        local okF, isFriend = pcall(UnitIsFriend, "player", unit)
        if okF and SafeBool(isFriend) == true then return false end
    end

    local okUF, uFaction = pcall(UnitFactionGroup, unit)
    uFaction = okUF and SafeStr(uFaction)
    if uFaction == "Alliance" or uFaction == "Horde" then
        if pFaction == uFaction then
            return false
        end
        return true, uFaction
    end

    if runtimeCache.duelActive then
        local uKey = select(1, GetUnitFullName(unit))
        local uGuid = UnitGUID and SafeStr(UnitGUID(unit))
        if (uKey and uKey == runtimeCache.lastDuelOpponentKey) or (uGuid and uGuid == runtimeCache.lastDuelOpponentGUID) then
            return false
        end
    end

    local isHostile = false
    if UnitCanAttack then
        local okA, canAtk = pcall(UnitCanAttack, "player", unit)
        if okA and SafeBool(canAtk) == true then isHostile = true end
    end
    if not isHostile and UnitIsEnemy then
        local okE, isEn = pcall(UnitIsEnemy, "player", unit)
        if okE and SafeBool(isEn) == true then isHostile = true end
    end
    if isHostile then
        return true, (pFaction == "Alliance") and "Horde" or "Alliance"
    end
    return false
end

local function TriggerHostileFactionBanner(opts)
    InitDB()
    local s = MyDeathNoteForeverDB.settings
    local alertKind = opts and (opts.alertKind or (opts.isStealth and "stealth" or nil)) or nil
    local isUrgentPvP = (alertKind == "stealth" or alertKind == "burst" or alertKind == "cast")
    if not s.enabled then return false end
    if isUrgentPvP then
        if s.stealthAlert == false and not s.hostileFactionAlert then return false end
        if alertKind == "stealth" and s.stealthAlert == false then return false end
    elseif not s.hostileFactionAlert then
        return false
    end
    if IsOnBattleground() or IsInSanctuary() then return false end

    local uFaction = opts and opts.faction
    if uFaction ~= "Horde" and uFaction ~= "Alliance" and UnitFactionGroup then
        local okPF, pFac = pcall(UnitFactionGroup, "player")
        pFac = okPF and SafeStr(pFac)
        if pFac == "Alliance" then uFaction = "Horde"
        elseif pFac == "Horde" then uFaction = "Alliance" end
    end
    if uFaction ~= "Horde" and uFaction ~= "Alliance" then return false end

    local actorId = (opts and (opts.guid or opts.key or opts.unit or opts.name))
    if not actorId then return false end
    local now = GetTime and SafeNum(GetTime()) or 0

    local whoName = opts.name or L("Неизвестный", "Unknown")
    local kNorm, _, fn = NormalizeName(whoName)
    local normKey = opts.key or kNorm
    local dbEntry = (opts.guid and select(1, FindEntryByGUID(opts.guid))) or (normKey and select(1, FindEntry(normKey, fn))) or nil
    local cls = opts.classFile or (dbEntry and dbEntry.classFile)
    local pRaceFile, pSex = nil, nil
    if opts.guid and GetPlayerInfoByGUID then
        local okG, _, cFile, _, rFile, gSex = pcall(GetPlayerInfoByGUID, opts.guid)
        if okG then
            if not cls then cls = SafeStr(cFile) end
            pRaceFile = SafeStr(rFile)
            pSex = SafeNum(gSex)
        end
    end
    local effRace  = opts.raceFile or pRaceFile or (dbEntry and dbEntry.raceFile)
    local effSex   = opts.sex or pSex or (dbEntry and dbEntry.sex)
    local effGuild = (opts.guild and opts.guild ~= "" and opts.guild) or (dbEntry and dbEntry.guild)
    local effSpec  = (opts.specName and opts.specName ~= "" and opts.specName) or (dbEntry and dbEntry.specName)
    local effGS    = (opts.gearScore and opts.gearScore > 0 and opts.gearScore) or (dbEntry and dbEntry.gearScore)
    local effAil   = (opts.avgILvl and opts.avgILvl > 0 and opts.avgILvl) or (dbEntry and dbEntry.avgILvl)
    local lvl      = opts.level or (dbEntry and dbEntry.level)
    if (not effGS or effGS <= 0) and opts.unit and NS.TryAutoInspectNearby then
        pcall(NS.TryAutoInspectNearby, opts.unit)
    end

    -- Record player as already seen so nameplate shows nick strip + skull immediately
    factionAlertState.MarkEnemySeen(now, opts.guid, normKey, whoName, {
        name = whoName, classFile = cls, level = lvl, gearScore = effGS, avgILvl = effAil,
    })

    if opts.suppress then
        factionAlertState.byActor[actorId] = now
        return false
    end

    -- Strict 5-minute (300s) cooldown per hostile player across banner, mini-plate, AND sound
    local cooldownSec = factionAlertState.BANNER_COOLDOWN or 300
    if factionAlertState.WasBannerShownRecently(now, opts.guid, normKey, whoName)
        or (normKey and lastAlertAt[normKey] and (now - lastAlertAt[normKey]) < cooldownSec)
        or (factionAlertState.byActor[actorId] and (now - factionAlertState.byActor[actorId]) < cooldownSec) then
        return false
    end

    if opts.unit and C_NamePlate and C_NamePlate.GetNamePlateForUnit then
        local okPl, plate = pcall(C_NamePlate.GetNamePlateForUnit, opts.unit)
        if okPl and plate and UpdatePlateMarker then UpdatePlateMarker(plate, opts.unit) end
    end

    if not isUrgentPvP then
        if (now - factionAlertState.globalAt) < 1.2 and actorId ~= State.alertTargetGUID then
            return false
        end
    else
        if (now - factionAlertState.globalAt) < 0.45 and actorId ~= State.alertTargetGUID then
            local curPrio = (alertFrame:IsShown() and now < (State.alertHideAt or 0) and alertFrame._activeAlertPriority) or 0
            local newPrio = ALERT_PRIORITY[alertKind or "scan"] or 1
            if newPrio <= curPrio then
                return false
            end
        end
    end

    factionAlertState.globalAt = now
    factionAlertState.byActor[actorId] = now
    factionAlertState.MarkBannerShown(now, opts.guid, normKey, whoName)
    if normKey then lastAlertAt[normKey] = now end

    if s.alertSound and s.soundFaction ~= false and (isUrgentPvP or (now - factionAlertState.soundAt) >= 4.0) then
        factionAlertState.soundAt = now
        if alertKind == "stealth" or alertKind == "cast" then
            PlaySoundSafe((SOUNDKIT and SOUNDKIT.RAID_WARNING) or 8959, "Master")
        else
            PlaySoundSafe((SOUNDKIT and (SOUNDKIT.READY_CHECK or SOUNDKIT.PVP_ENTER_QUEUE)) or 8960, "Master")
        end
    end

    local L = NS.L
    local facLoc = (uFaction == "Horde") and L("|cffff4040Орда|r", "|cffff4040Horde|r") or L("|cff4da6ffАльянс|r", "|cff4da6ffAlliance|r")
    local bannerHeader
    if alertKind == "stealth" then
        bannerHeader = L("|cffff3848ОСТОРОЖНО! ИНВИЗ!|r", "|cffff3848STEALTH ALERT!|r")
    elseif alertKind == "burst" then
        bannerHeader = L("|cffff9922ОПАСНЫЙ БУРСТ!|r", "|cffff9922DANGEROUS BURST!|r")
    elseif alertKind == "cast" then
        bannerHeader = L("|cffff2255ВНИМАНИЕ! КАСТ!|r", "|cffff2255DANGER CAST!|r")
    else
        bannerHeader = (uFaction == "Horde")
            and L("|cffff4040ОРДА РЯДОМ!|r", "|cffff4040HORDE NEARBY!|r")
            or  L("|cff4da6ffАЛЬЯНС РЯДОМ!|r", "|cff4da6ffALLIANCE NEARBY!|r")
    end
    local lvlTxt = (lvl and lvl > 0) and (L(", ур. ", ", lvl ") .. lvl) or ""
    local rangeSuffix = opts.rangeTag and (" (" .. opts.rangeTag .. ")") or ""
    local spellLabel = opts.alertSpell or opts.stealthSpell or L("Незаметность", "Stealth")
    if alertKind == "stealth" then
        PrintMsg(string.format(L("|cffff3848ИНВИЗ РЯДОМ!|r %s [%s]%s применил %s!", "|cffff3848STEALTH!|r %s [%s]%s used %s!"), whoName, facLoc, lvlTxt, spellLabel))
    elseif alertKind == "burst" then
        PrintMsg(string.format(L("|cffff9922ОПАСНЫЙ БУРСТ!|r %s [%s]%s прожал %s!", "|cffff9922BURST!|r %s [%s]%s popped %s!"), whoName, facLoc, lvlTxt, spellLabel))
    elseif alertKind == "cast" then
        PrintMsg(string.format(L("|cffff2255ВНИМАНИЕ КАСТ!|r %s [%s]%s кастует %s!", "|cffff2255DANGER CAST!|r %s [%s]%s casting %s!"), whoName, facLoc, lvlTxt, spellLabel))
    else
        PrintMsg(string.format("%s — %s [%s]%s%s", bannerHeader, whoName, facLoc, lvlTxt, rangeSuffix))
    end

    local newPrio = ALERT_PRIORITY[alertKind or "scan"] or 1
    local curPrio = (alertFrame:IsShown() and now < (State.alertHideAt or 0) and alertFrame._activeAlertPriority) or 0
    local bannerBlockedByHigherPrio = alertFrame:IsShown() and now < (State.alertHideAt or 0) and newPrio < curPrio and actorId ~= State.alertTargetGUID
    local canShowBanner = s.alertBanner and not bannerBlockedByHigherPrio
    if bannerBlockedByHigherPrio then
        factionAlertState.ShowSoloArrow(whoName, opts.guid, cls, true, 5.0, {
            raceFile = effRace, sex = effSex, level = lvl, faction = uFaction,
            gearScore = effGS, avgILvl = effAil, guild = effGuild, specName = effSpec, unit = opts.unit,
        })
    elseif canShowBanner then
        do
            local hex = CLASS_HEX[cls or ""] or "ffff9933"
            local clsDisp = GetLocalizedClassDisplay(cls)
            local clsTag = clsDisp and (" | |c" .. hex .. clsDisp .. "|r") or ""
            local specTag = effSpec and (" (" .. effSpec .. ")") or ""
            local gsTag = (effGS and effGS > 0) and (" |cffdca77f| GS " .. effGS .. "|r") or ""
            local guildTxt = effGuild and (" <" .. effGuild .. ">") or ""
            if alertFrame.ApplyFactionStyle then
                alertFrame.ApplyFactionStyle(uFaction, cls, isUrgentPvP, alertKind, effRace, effSex, opts.unit)
            end
            if alertKind == "stealth" then
                alertFrame.title:SetText(L("|cffff3848ИНВИЗ РЯДОМ!|r ", "|cffff3848STEALTH!|r ") .. "|c" .. hex .. whoName .. "|r")
                alertFrame.sub:SetText(L("Враг в инвизе (", "Enemy stealthed (") .. spellLabel .. ")" .. lvlTxt .. clsTag .. specTag .. gsTag .. guildTxt .. " — " .. GetZoneDisplay())
                alertFrame._stealthUntil = now + 10.0
            elseif alertKind == "burst" then
                alertFrame.title:SetText(L("|cffff9922ОПАСНЫЙ БУРСТ!|r ", "|cffff9922BURST!|r ") .. "|c" .. hex .. whoName .. "|r")
                alertFrame.sub:SetText(L("Прожал КД: ", "Popped CD: ") .. spellLabel .. lvlTxt .. clsTag .. specTag .. gsTag .. guildTxt .. " — " .. GetZoneDisplay())
                alertFrame._stealthUntil = nil
            elseif alertKind == "cast" then
                alertFrame.title:SetText(L("|cffff2255ВНИМАНИЕ КАСТ!|r ", "|cffff2255DANGER CAST!|r ") .. "|c" .. hex .. whoName .. "|r")
                alertFrame.sub:SetText(L("Кастует: ", "Casting: ") .. spellLabel .. lvlTxt .. clsTag .. specTag .. gsTag .. guildTxt .. " — " .. GetZoneDisplay())
                alertFrame._stealthUntil = nil
            else
                alertFrame.title:SetText(bannerHeader)
                alertFrame.sub:SetText("|c" .. hex .. whoName .. "|r" .. lvlTxt .. clsTag .. specTag .. gsTag .. guildTxt .. " — " .. GetZoneDisplay() .. rangeSuffix)
                alertFrame._stealthUntil = nil
            end
            alertFrame.hint:SetText(L("|cff9a90acЛКМ: список  |  ПКМ: отслеживать  |  Тащить: позиция|r", "|cff9a90acClick: list  |  Right-Click: track  |  Drag: move|r"))
            Theme.FitFontToWidth(alertFrame.title, 342, "bold", 16, 11.5, "OUTLINE")
            Theme.FitFontToWidth(alertFrame.sub, 326, "semibold", 12.5, 10.0, "OUTLINE")
            ConfigureAlertTargetButton(whoName, opts.guid, cls, lvl, effGuild, effSpec)
            State.alertFactionScan = true
            alertFrame._activeAlertPriority = newPrio
            State.lastAlertDirRefresh = now
            State.alertHideAt = now + ((alertKind == "stealth") and 13.0 or (isUrgentPvP and 9.0 or 8.0))
            if alertFrame._soloArrow then alertFrame._soloArrow:Hide() end
            alertFrame:SetAlpha(1)
            alertFrame:Show()
            if alertFrame.Raise then alertFrame:Raise() end
            if alertFrame.PlayBannerEffect then alertFrame.PlayBannerEffect(isUrgentPvP, alertKind) end
            pcall(UpdateAlertDirection, IsOppositeFactionPlayer)
        end
    end

    if not opts.skipAnnounce then
        local mID, mX, mY, mName = CaptureMapCoords(opts.unit)
        AnnounceEnemyToChat({
            key = opts.key, name = whoName, classFile = cls, level = lvl, guild = opts.guild, specName = opts.specName,
            mapID = mID, mapX = mX, mapY = mY, coordZone = mName or GetZoneDisplay(),
        }, "AUTO")
    end
    return true
end

local function CheckHostileFactionAlert(unit, suppressIfTracked)
    InitDB()
    local s = MyDeathNoteForeverDB.settings
    if not s.enabled or not s.hostileFactionAlert then return false end
    if IsOnBattleground() or IsInSanctuary() then return false end

    local isOpp, uFaction = IsOppositeFactionPlayer(unit)
    if not isOpp then return false end

    local guid = UnitGUID and SafeStr(UnitGUID(unit))
    local key, display = GetUnitFullName(unit)
    local cls = nil
    if UnitClass then
        local okCl, _, cFile = pcall(UnitClass, unit)
        if okCl then cls = SafeStr(cFile) end
    end
    local lvl = UnitLevel and SafeNum(UnitLevel(unit))
    local uRaceFile = nil
    if UnitRace then
        local okR, _, rTok = pcall(UnitRace, unit)
        if okR then uRaceFile = SafeStr(rTok) end
    end
    local uSex = UnitSex and SafeNum(UnitSex(unit)) or nil
    return TriggerHostileFactionBanner({
        unit = unit,
        guid = guid,
        key = key,
        name = display,
        faction = uFaction,
        classFile = cls,
        raceFile = uRaceFile,
        sex = uSex,
        level = lvl,
        guild = GetUnitGuildSafe and GetUnitGuildSafe(unit) or nil,
        specName = ExtractUnitSpec and ExtractUnitSpec(unit) or nil,
        suppress = suppressIfTracked,
    })
end

local function ShowEncounterAlert(entry)
    InitDB()
    local s = MyDeathNoteForeverDB.settings
    if not s.enabled or not entry or not entry.tracked then return end
    if IsOnBattleground() or IsInSanctuary() then return end
    local now = GetTime and SafeNum(GetTime()) or 0

    local uFaction = entry.faction
    local liveUnit = entry.guid and ResolveUnitByGUID(entry.guid) or nil
    if liveUnit then
        if UnitIsFriend and SafeBool(UnitIsFriend("player", liveUnit)) == true then
            return
        end
        if UnitFactionGroup then
            local okUF, uf = pcall(UnitFactionGroup, liveUnit)
            uf = okUF and SafeStr(uf)
            if uf == "Horde" or uf == "Alliance" then uFaction = uf end
        end
    end
    if uFaction ~= "Horde" and uFaction ~= "Alliance" and UnitFactionGroup then
        local okPF, pf = pcall(UnitFactionGroup, "player")
        pf = okPF and SafeStr(pf)
        if pf == "Horde" then uFaction = "Alliance" elseif pf == "Alliance" then uFaction = "Horde" end
    end

    -- Ensure nameplate marker stays visible whenever enemy is encountered
    factionAlertState.MarkEnemySeen(now, entry.guid, entry.key, entry.name, {
        name = entry.name, classFile = entry.classFile, level = entry.level,
        gearScore = entry.gearScore, avgILvl = entry.avgILvl,
    })
    if RefreshAllPlateMarkers then RefreshAllPlateMarkers() end

    -- Strict 5-minute (300s) cooldown per hostile player across banner, mini-plate, and sound
    local cooldownSec = factionAlertState.BANNER_COOLDOWN or 300
    if (lastAlertAt[entry.key] and (now - lastAlertAt[entry.key]) < cooldownSec)
        or factionAlertState.WasBannerShownRecently(now, entry.guid, entry.key, entry.name) then
        return
    end
    lastAlertAt[entry.key] = now
    factionAlertState.MarkBannerShown(now, entry.guid, entry.key, entry.name)

    if s.alertBanner then
        local killerPrio = ALERT_PRIORITY.killer or 2
        local curPrio = (alertFrame:IsShown() and now < (State.alertHideAt or 0) and alertFrame._activeAlertPriority) or 0
        if alertFrame:IsShown() and now < (State.alertHideAt or 0) and curPrio > killerPrio then
            factionAlertState.ShowSoloArrow(entry.name, entry.guid, entry.classFile, false, State.alertDuration or 7.5, {
                raceFile = entry.raceFile, sex = entry.sex, level = entry.level, faction = uFaction,
                gearScore = entry.gearScore, avgILvl = entry.avgILvl, guild = entry.guild, specName = entry.specName, unit = liveUnit,
            })
        else
            local hex = CLASS_HEX[entry.classFile or ""] or "ffff4444"
            local clsDisp = GetLocalizedClassDisplay(entry.classFile)
            local lvlStr = entry.level and ("[" .. entry.level .. "] ") or ""
            local classPart = clsDisp and (clsDisp .. ((entry.specName and entry.specName ~= "") and (" (" .. entry.specName .. ")") or "")) or ((entry.specName and entry.specName ~= "") and entry.specName or nil)
            local classSpecStr = classPart and (" | |c" .. hex .. classPart .. "|r") or ""
            local gsStr = entry.gearScore and (" | |cffdca77fGS " .. entry.gearScore .. "|r") or ""
            local thrLbl, thrHex = ComputeThreatRating(entry)
            local thrStr = thrLbl and (" |c" .. thrHex .. "[" .. thrLbl .. "]|r") or ""
            local noteStr = (entry.note and entry.note ~= "") and (" — " .. entry.note) or ""
            if alertFrame.ApplyFactionStyle then
                local liveU = entry.guid and ResolveUnitByGUID(entry.guid) or nil
                alertFrame.ApplyFactionStyle(uFaction, entry.classFile, true, "killer", entry.raceFile, entry.sex, liveU)
            end
            local L = NS.L
            alertFrame._stealthUntil = nil
            alertFrame.title:SetText(L("|cffff3848УГРОЗА! ВРАГ РЯДОМ:|r ", "|cffff3848THREAT! ENEMY NEARBY:|r ") .. "|c" .. hex .. lvlStr .. entry.name .. "|r" .. thrStr)
            Theme.FitFontToWidth(alertFrame.title, 342, "bold", 16, 11.5, "OUTLINE")
            alertFrame.sub:SetText((entry.zone or GetZoneDisplay()) .. classSpecStr .. gsStr .. noteStr)
            Theme.FitFontToWidth(alertFrame.sub, 326, "semibold", 12.5, 10.0, "OUTLINE")
            alertFrame.hint:SetText(L("|cff9a90acЛКМ: список  |  ПКМ: отслеживать  |  Тащить: позиция|r", "|cff9a90acClick: list  |  Right-Click: track  |  Drag: move|r"))
            ConfigureAlertTargetButton(entry.name, entry.guid, entry.classFile, entry.level, entry.guild, entry.specName)
            State.alertFactionScan = false
            alertFrame._activeAlertPriority = killerPrio
            State.lastAlertDirRefresh = now
            State.alertHideAt = now + (State.alertDuration or 7.5)
            factionAlertState.MarkBannerShown(now, entry.guid, entry.key, entry.name)
            if alertFrame._soloArrow then alertFrame._soloArrow:Hide() end
            alertFrame:SetAlpha(1)
            alertFrame:Show()
            if alertFrame.Raise then alertFrame:Raise() end
            if alertFrame.PlayBannerEffect then alertFrame.PlayBannerEffect(true, "killer") end
            pcall(UpdateAlertDirection, IsOppositeFactionPlayer)
        end
    end
    if s.alertSound and s.soundKiller ~= false then
        PlaySoundSafe((SOUNDKIT and SOUNDKIT.RAID_WARNING) or 8959, "Master")
    end
    PrintMsg(string.format(L("|cffff4455Враг рядом:|r %s (%s)", "|cffff4455Enemy nearby:|r %s (%s)"), entry.name, entry.zone or GetZoneDisplay()))
    AnnounceEnemyToChat(entry, "AUTO")
end

-- ============================================================================
-- NamePlate World Markers
-- ============================================================================

local function EnsurePlateMarker(plate)
    local m = plateMarkers[plate]
    if m then return m end

    local host = CreateFrame("Frame", nil, plate)
    host:SetSize(160, 40)
    pcall(host.SetPoint, host, "BOTTOM", plate, "TOP", 0, 12)
    host:SetFrameStrata("HIGH")

    local badge = CreateFrame("Frame", nil, host, BACKDROP_TEMPLATE)
    badge:SetSize(150, 22)
    badge:SetPoint("BOTTOM", host, "BOTTOM", 0, 0)
    Theme.ApplyBackdrop(badge, 0.84, 0.90, 0.18, 0.22, 0.95)

    local icon = host:CreateTexture(nil, "OVERLAY")
    icon:SetSize(22, 22)
    icon:SetPoint("BOTTOM", badge, "TOP", 0, 2)
    icon:SetTexture(TEX.SKULL)

    local txt = badge:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    txt:SetPoint("LEFT", badge, "LEFT", 6, 0)
    txt:SetPoint("RIGHT", badge, "RIGHT", -6, 0)
    txt:SetJustifyH("CENTER")
    if txt.SetWordWrap then txt:SetWordWrap(false) end
    local fontPath = txt.GetFont and SafeStr(txt:GetFont())
    if fontPath and txt.SetFont then
        pcall(txt.SetFont, txt, fontPath, 10, "OUTLINE")
    end

    m = { host = host, badge = badge, icon = icon, text = txt }
    plateMarkers[plate] = m
    return m
end

local function UpdatePlateMarker(plate, unit)
    if IsPlateForbidden(plate) then return end
    if State.externalPlateRenderer then
        if plateMarkers[plate] then plateMarkers[plate].host:Hide() end
        return
    end
    local s = MyDeathNoteForeverDB and MyDeathNoteForeverDB.settings
    if not s or not s.enabled or not s.worldMarker or not unit or not UnitExists or SafeBool(UnitExists(unit)) ~= true then
        if plateMarkers[plate] then plateMarkers[plate].host:Hide() end
        return
    end
    local okP, isPlayer = pcall(UnitIsPlayer, unit)
    if not okP or SafeBool(isPlayer) ~= true then
        if plateMarkers[plate] then plateMarkers[plate].host:Hide() end
        return
    end
    if UnitIsFriend and SafeBool(UnitIsFriend("player", unit)) == true then
        if plateMarkers[plate] then plateMarkers[plate].host:Hide() end
        return
    end

    local key, display, firstName = GetUnitFullName(unit)
    local guid = UnitGUID and SafeStr(UnitGUID(unit)) or nil
    local entry = (guid and select(1, NS.FindEntryByGUID(guid))) or (key and select(1, FindEntry(key, firstName)))
    local seen = factionAlertState.FindSeenActor and factionAlertState.FindSeenActor(guid, key, firstName) or nil
    if not ((entry and (entry.tracked or entry.seen or (entry.killsOnMe or 0) > 0)) or seen) then
        if plateMarkers[plate] then plateMarkers[plate].host:Hide() end
        return
    end

    local m = EnsurePlateMarker(plate)
    local scale = SafeNum(s.markerScale) or 1.0
    if m.host.SetScale then m.host:SetScale(scale) end

    local isDead = UnitIsDeadOrGhost and SafeBool(UnitIsDeadOrGhost(unit)) == true
    local style = s.markerStyle or "skull"
    local dispName = (entry and entry.name) or (seen and seen.name) or display or firstName or "?"
    local clsFile = (entry and entry.classFile) or (seen and seen.classFile)
    if (not clsFile or clsFile == "") and UnitClass then
        local okC, _, cTok = pcall(UnitClass, unit)
        if okC then clsFile = SafeStr(cTok) end
    end
    local effLvl = (entry and entry.level) or (seen and seen.level) or (UnitLevel and SafeNum(UnitLevel(unit)))
    if effLvl and effLvl <= 0 then effLvl = nil end
    local effGS = (entry and entry.gearScore) or (seen and seen.gearScore)
    local effAil = (entry and entry.avgILvl) or (seen and seen.avgILvl)

    local hex = CLASS_HEX[clsFile or ""] or "ffff4444"
    local gsPart = effGS and (" |cffffd100" .. effGS .. "|r")
        or (effAil and (" |cff88bbff" .. effAil .. "i|r") or "")
    local lvlPart = effLvl and ("[" .. effLvl .. "] ") or ""
    local deadTag = isDead and (" |cff999999" .. L("(Мёртв)", "(Dead)") .. "|r") or ""
    local fullText = "|c" .. hex .. lvlPart .. dispName .. "|r" .. gsPart .. deadTag
    local trackedTag = (entry and entry.tracked) and "T" or "F"
    local renderKey = style .. "|" .. trackedTag .. "|" .. fullText
    if m._lastRenderKey ~= renderKey then
        m._lastRenderKey = renderKey
        if style == "compact" then
            if m.icon.Hide then m.icon:Hide() end
            m.host:SetHeight(24)
        else
            if m.icon.Show then m.icon:Show() end
            m.host:SetHeight(40)
            if style == "eye" and (entry and entry.tracked) then
                m.icon:SetTexture(TEX.EYE)
                m.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            else
                m.icon:SetTexture(TEX.SKULL)
                m.icon:SetTexCoord(0, 1, 0, 1)
            end
            m.icon:SetSize(22, 22)
        end
        m.text:SetText(fullText)
        local measuredW = (m.text.GetStringWidth and SafeNum(m.text:GetStringWidth())) or 120
        local badgeW = math.max(style == "compact" and 96 or 120, math.min(248, math.ceil(measuredW + 18)))
        m.badge:SetSize(badgeW, 20)
        m.host:SetWidth(math.max(badgeW + 10, 160))
    end
    m.host:Show()
end

local function RefreshAllPlateMarkers()
    if not C_NamePlate or not C_NamePlate.GetNamePlates then return end
    local ok, plates = pcall(C_NamePlate.GetNamePlates)
    if not ok or type(plates) ~= "table" then return end
    for i = 1, #plates do
        local plate = plates[i]
        local unit = GetPlateUnit(plate)
        if unit then
            UpdatePlateMarker(plate, unit)
        elseif plate and not IsPlateForbidden(plate) and plateMarkers[plate] then
            plateMarkers[plate].host:Hide()
        end
    end
end

-- ============================================================================
-- Hostile Combat Tracking, Unit Observation & Killer Capture
-- ============================================================================

local function IsSameFactionUnit(unit)
    if not unit or not UnitFactionGroup then return false end
    local okP, pf = pcall(UnitFactionGroup, "player")
    local okU, uf = pcall(UnitFactionGroup, unit)
    pf = okP and SafeStr(pf)
    uf = okU and SafeStr(uf)
    return (pf == "Alliance" or pf == "Horde") and (pf == uf)
end

local function SnapshotUnitAsAttacker(unit, now)
    if IsOnBattleground() or IsInSanctuary() then return end
    if not unit or not UnitExists or SafeBool(UnitExists(unit)) ~= true then return end
    if UnitIsUnit and SafeBool(UnitIsUnit(unit, "player")) == true then return end
    local okP, isPlayer = pcall(UnitIsPlayer, unit)
    if not okP or SafeBool(isPlayer) ~= true then return end
    if UnitIsDeadOrGhost and SafeBool(UnitIsDeadOrGhost(unit)) == true then return end
    if UnitIsFriend and SafeBool(UnitIsFriend("player", unit)) == true then return end
    if IsSameFactionUnit(unit) then return end

    local isHostile = false
    if UnitCanAttack then
        local okA, canAtk = pcall(UnitCanAttack, "player", unit)
        if okA and SafeBool(canAtk) == true then isHostile = true end
    end
    if not isHostile and UnitIsEnemy then
        local okE, isEn = pcall(UnitIsEnemy, "player", unit)
        if okE and SafeBool(isEn) == true then isHostile = true end
    end
    if not isHostile then return end

    local key, display, firstName = GetUnitFullName(unit)
    if not key or not display then return end
    local guid = UnitGUID and SafeStr(UnitGUID(unit))
    local cls = nil
    if UnitClass then
        local okC, _, cFile = pcall(UnitClass, unit)
        if okC then cls = SafeStr(cFile) end
    end
    local lvl = UnitLevel and SafeNum(UnitLevel(unit))
    local targetingMe = UnitIsUnit and SafeBool(UnitIsUnit(unit .. "target", "player")) == true
    local inCombat = UnitAffectingCombat and SafeBool(UnitAffectingCombat(unit)) == true
    local isMyTarget = UnitIsUnit and SafeBool(UnitIsUnit(unit, "target")) == true

    local score = (targetingMe and 100 or 0) + (inCombat and 40 or 0) + (isMyTarget and 20 or 0) + 1
    local recKey = guid or key
    local prev = recentAttackers[recKey]
    local mID, mX, mY, mName
    if prev and prev.at and (now - prev.at) < 1.0 and prev.mapID then
        mID, mX, mY, mName = prev.mapID, prev.mapX, prev.mapY, prev.coordZone
    else
        mID, mX, mY, mName = CaptureMapCoords(unit)
    end
    recentAttackers[recKey] = {
        guid      = guid,
        name      = display,
        firstName = firstName,
        classFile = cls or (prev and prev.classFile),
        level     = (lvl and lvl > 0) and lvl or (prev and prev.level),
        mapID     = mID or (prev and prev.mapID),
        mapX      = mX or (prev and prev.mapX),
        mapY      = mY or (prev and prev.mapY),
        coordZone = mName or (prev and prev.coordZone),
        at        = now,
        fatal     = prev and prev.fatal or false,
        score     = math.max(score, prev and prev.score or 0),
    }
end

local SnapshotNearbyHostilePlayers
do
    local snap = {
        tokens = { "target", "focus", "mouseover", "targettarget", "focustarget" },
        npTokens = {},
        lastAt = 0,
    }
    for np = 1, 40 do snap.npTokens[np] = "nameplate" .. np end

    SnapshotNearbyHostilePlayers = function(force)
        if IsOnBattleground() or IsInSanctuary() then return end
        local now = GetTime and SafeNum(GetTime()) or 0
        if not force and (now - snap.lastAt) < 0.35 then
            return
        end
        snap.lastAt = now
        local tokens = snap.tokens
        for i = 1, #tokens do
            SnapshotUnitAsAttacker(tokens[i], now)
        end
        if C_NamePlate and C_NamePlate.GetNamePlates then
            local ok, plates = pcall(C_NamePlate.GetNamePlates)
            if ok and type(plates) == "table" then
                for i = 1, #plates do
                    local u = GetPlateUnit(plates[i])
                    if u then SnapshotUnitAsAttacker(u, now) end
                end
            end
        elseif UnitExists then
            local npTokens = snap.npTokens
            for i = 1, 40 do
                local u = npTokens[i]
                if SafeBool(UnitExists(u)) == true then
                    SnapshotUnitAsAttacker(u, now)
                end
            end
        end
    end
end

local function HidePlateMarkerForUnit(unit)
    if not unit or not C_NamePlate or not C_NamePlate.GetNamePlateForUnit then return end
    local okPl, plate = pcall(C_NamePlate.GetNamePlateForUnit, unit)
    if okPl and plate and not IsPlateForbidden(plate) and plateMarkers[plate] then
        plateMarkers[plate].host:Hide()
    end
end

local function ObserveUnit(unit, fromPlate)
    InitDB()
    local s = MyDeathNoteForeverDB.settings
    if not s.enabled then
        if fromPlate then HidePlateMarkerForUnit(unit) end
        return
    end
    if not unit or not UnitExists or SafeBool(UnitExists(unit)) ~= true then
        if fromPlate then HidePlateMarkerForUnit(unit) end
        return
    end
    if UnitIsUnit and SafeBool(UnitIsUnit(unit, "player")) == true then
        if fromPlate then HidePlateMarkerForUnit(unit) end
        return
    end
    local okP, isPlayer = pcall(UnitIsPlayer, unit)
    if not okP or SafeBool(isPlayer) ~= true then
        if fromPlate then HidePlateMarkerForUnit(unit) end
        return
    end
    if UnitIsFriend and SafeBool(UnitIsFriend("player", unit)) == true then
        if fromPlate then HidePlateMarkerForUnit(unit) end
        return
    end

    local onBG = IsOnBattleground()
    local inSanctuary = IsInSanctuary()
    local now = GetTime and SafeNum(GetTime()) or 0
    if not onBG and not inSanctuary then
        SnapshotUnitAsAttacker(unit, now)
    end

    local key, display, firstName = GetUnitFullName(unit)
    if not key or not display then
        if fromPlate then HidePlateMarkerForUnit(unit) end
        return
    end

    local uGuild = GetUnitGuildSafe(unit)
    local uSpec = ExtractUnitSpec and ExtractUnitSpec(unit) or nil
    local existing = select(1, FindEntry(key, firstName))
    if not existing then
        if not onBG and not inSanctuary and uGuild and IsGuildTracked(uGuild) and not IsSameFactionUnit(unit) then
            local gLvl = UnitLevel and SafeNum(UnitLevel(unit))
            local gCls = nil
            if UnitClass then
                local okCl, _, cFile = pcall(UnitClass, unit)
                if okCl then gCls = SafeStr(cFile) end
            end
            local gGuid = UnitGUID and SafeStr(UnitGUID(unit))
            local mID, mX, mY, mName = CaptureMapCoords(unit)
            existing = UpsertTarget(display, {
                guid      = gGuid,
                classFile = gCls,
                level     = (gLvl and gLvl > 0) and gLvl or nil,
                guild     = uGuild,
                specName  = uSpec,
                zone      = GetZoneDisplay(),
                mapID     = mID,
                mapX      = mX,
                mapY      = mY,
                coordZone = mName,
                online    = true,
                whoStatus = "Враж. гильдия <" .. uGuild .. ">",
                source    = "guild",
                seen      = true,
            })
        else
            if not onBG and not inSanctuary then
                CheckHostileFactionAlert(unit, false)
            end
            if fromPlate and C_NamePlate and C_NamePlate.GetNamePlateForUnit then
                local okPl, plate = pcall(C_NamePlate.GetNamePlateForUnit, unit)
                if okPl and plate then UpdatePlateMarker(plate, unit) end
            end
            return
        end
    end

    if onBG or inSanctuary then
        if existing.tracked and C_NamePlate and C_NamePlate.GetNamePlateForUnit then
            local okPl, plate = pcall(C_NamePlate.GetNamePlateForUnit, unit)
            if okPl and plate then UpdatePlateMarker(plate, unit) end
        elseif fromPlate then
            HidePlateMarkerForUnit(unit)
        end
        return
    end

    local lvl = UnitLevel and SafeNum(UnitLevel(unit))
    local cls = nil
    if UnitClass then
        local okCl, _, cFile = pcall(UnitClass, unit)
        if okCl then cls = SafeStr(cFile) end
    end
    local guid = UnitGUID and SafeStr(UnitGUID(unit))
    local isDead = UnitIsDeadOrGhost and SafeBool(UnitIsDeadOrGhost(unit)) == true
    local gs, ail, gsMissing = existing.gearScore, existing.avgILvl, 0
    local lastGsAt = runtimeCache.gsCalcAt[existing.key]
    if (not gs or gs <= 0 or existing.gsPartial) or not lastGsAt or (now - lastGsAt) >= 15 then
        runtimeCache.gsCalcAt[existing.key] = now
        local cGs, cAil, cMiss = CalcUnitGearScore(unit, existing.key, function(cbGuid, cbGs, cbAil)
            ApplyGearScoreToTarget(cbGuid, existing.key, cbGs, cbAil)
        end)
        if cGs and cGs > 0 then gs = cGs end
        if cAil and cAil > 0 then ail = cAil end
        gsMissing = cMiss or 0
    end

    local cachedAtk = guid and recentAttackers[guid]
    local mID, mX, mY, mName
    if cachedAtk and cachedAtk.at and (now - cachedAtk.at) < 1.0 and cachedAtk.mapID then
        mID, mX, mY, mName = cachedAtk.mapID, cachedAtk.mapX, cachedAtk.mapY, cachedAtk.coordZone
    else
        mID, mX, mY, mName = CaptureMapCoords(unit)
    end
    local raceTok = nil
    if UnitRace then
        local okR, _, rTok = pcall(UnitRace, unit)
        if okR then raceTok = SafeStr(rTok) end
    end
    local entry = UpsertTarget(display, {
        guid       = guid,
        classFile  = cls,
        raceFile   = raceTok,
        sex        = UnitSex and SafeNum(UnitSex(unit)) or nil,
        level      = (lvl and lvl > 0) and lvl or nil,
        guild      = uGuild,
        specName   = uSpec,
        gearScore  = gs,
        avgILvl    = ail,
        zone       = GetZoneDisplay(),
        mapID      = mID,
        mapX       = mX,
        mapY       = mY,
        coordZone  = mName,
        online     = true,
        whoStatus  = isDead and "Повержен рядом" or "Рядом в мире!",
        seen       = true,
    })
    if not entry then return end
    if gs and gs > 0 then
        entry.gsPartial = (gsMissing and gsMissing > 0) or nil
    end

    local tsNow = time and SafeNum(time()) or 0
    if not gs or entry.gsPartial or not entry.lastInspectAt or (tsNow - entry.lastInspectAt) > 120 then
        RequestUnitInspect(unit, entry, false)
    end
    NotifyDataChanged("pins")

    if entry.tracked then
        -- Never call SetRaidTarget() from Lua sweeps on Midnight 12.0 / Forever 16001:
        -- Blizzard triggers ADDON_ACTION_FORBIDDEN; overhead skull renders safely via UpdatePlateMarker
        -- and hardware-click raid skull runs via SecureActionButton /tm 8 macro on the Target button.
        if C_NamePlate and C_NamePlate.GetNamePlateForUnit then
            local okPl, plate = pcall(C_NamePlate.GetNamePlateForUnit, unit)
            if okPl and plate then UpdatePlateMarker(plate, unit) end
        end
        if not isDead then
            ShowEncounterAlert(entry)
            CheckHostileFactionAlert(unit, true)
        end
    else
        CheckHostileFactionAlert(unit, false)
    end

    NotifyDataChanged("list")
end

local function TryDeathRecapKiller()
    if not C_DeathRecap or not C_DeathRecap.GetRecapEvents then return nil end
    local recapID = nil
    if C_DamageMeter and C_DamageMeter.GetCombatSessionFromType and Enum and Enum.DamageMeterSessionType and Enum.DamageMeterType then
        local ok, sess = pcall(C_DamageMeter.GetCombatSessionFromType, Enum.DamageMeterSessionType.Current, Enum.DamageMeterType.Deaths)
        if ok and not IsSecret(sess) and type(sess) == "table" and not IsSecret(sess.combatSources) and type(sess.combatSources) == "table" then
            for i = 1, #sess.combatSources do
                local src = sess.combatSources[i]
                if type(src) == "table" and not IsSecret(src) and SafeBool(src.isLocalPlayer) == true then
                    local rid = SafeNum(src.deathRecapID)
                    if rid and rid > 0 then
                        recapID = rid
                        break
                    end
                end
            end
        end
    end
    -- Forever / Classic fallback when C_DamageMeter returns nil
    if not recapID and _G.DeathRecapFrame and _G.DeathRecapFrame.recapID then
        local fid = SafeNum(_G.DeathRecapFrame.recapID)
        if fid and fid > 0 then
            recapID = fid
        end
    end
    if not recapID and C_DeathRecap.GetRecapMaxHealth then
        -- Some builds maintain recapID = 1 for the latest death
        local okTest, testEv = pcall(C_DeathRecap.GetRecapEvents, 1)
        if okTest and type(testEv) == "table" and #testEv > 0 then
            recapID = 1
        end
    end
    if not recapID then return nil end
    local okE, events = pcall(C_DeathRecap.GetRecapEvents, recapID)
    if not okE or IsSecret(events) or type(events) ~= "table" then return nil end
    for i = 1, #events do
        local ev = events[i]
        if type(ev) == "table" and not IsSecret(ev) then
            local evType = SafeStr(ev.event) or ""
            if evType ~= "SPELL_HEAL" and evType ~= "SPELL_PERIODIC_HEAL"
                and evType ~= "SPELL_ENERGIZE" and evType ~= "SPELL_PERIODIC_ENERGIZE"
                and evType ~= "ENVIRONMENTAL_DAMAGE" then
                local srcGUID = SafeStr(ev.sourceGUID)
                local srcName = SafeStr(ev.sourceName)
                if srcGUID and srcGUID ~= State.playerGUID and srcGUID:find("^Player%-") and srcName then
                    local lu = ResolveUnitByGUID(srcGUID)
                    local isFriend = lu and ((UnitIsFriend and SafeBool(UnitIsFriend("player", lu)) == true) or IsSameFactionUnit(lu))
                    if not isFriend then
                        return { guid = srcGUID, name = srcName }
                    end
                end
            end
        end
    end
    return nil
end

local function RecordRecentKiller(entry, killMapID, killMapX, killMapY, killZoneName)
    if not MyDeathNoteForeverDB or not entry then return end
    if type(MyDeathNoteForeverDB.recentKillers) ~= "table" then
        MyDeathNoteForeverDB.recentKillers = {}
    end
    local rk = MyDeathNoteForeverDB.recentKillers
    for i = #rk, 1, -1 do
        if type(rk[i]) == "table" and rk[i].key == entry.key then
            table.remove(rk, i)
        end
    end
    local nowUnix = time and SafeNum(time()) or 0
    local rec = {
        key       = entry.key,
        name      = entry.name,
        classFile = entry.classFile,
        level     = entry.level,
        gearScore = entry.gearScore,
        avgILvl   = entry.avgILvl,
        specName  = entry.specName,
        guild     = entry.guild,
        killedAt  = nowUnix,
        killZone  = (killZoneName and killZoneName ~= "") and killZoneName or entry.coordZone or entry.zone or GetZoneDisplay(),
        killMapID = killMapID or entry.mapID,
        killMapX  = killMapX or entry.mapX,
        killMapY  = killMapY or entry.mapY,
        killsOnMe = entry.killsOnMe or 1,
    }
    table.insert(rk, 1, rec)
    while #rk > 20 do
        table.remove(rk)
    end
end

local function CommitKiller(killerGuid, killerName, killerClass, killerLevel, fallbackCoords)
    InitDB()
    local s = MyDeathNoteForeverDB.settings
    if not s.enabled or not s.autoAddKillers then return false end
    if IsOnBattleground() or IsInSanctuary() then return false end
    if killerGuid and not killerGuid:find("^Player%-") then return false end
    local now = GetTime and SafeNum(GetTime()) or 0
    if (now - (State.lastDeathHandledAt or 0)) < 2.0 then
        return false
    end

    local liveUnit = killerGuid and ResolveUnitByGUID(killerGuid) or nil
    if liveUnit then
        if UnitIsPlayer and SafeBool(UnitIsPlayer(liveUnit)) ~= true then return false end
        if (UnitIsFriend and SafeBool(UnitIsFriend("player", liveUnit)) == true) or IsSameFactionUnit(liveUnit) then
            return false
        end
    end
    if runtimeCache.duelActive or (now - (runtimeCache.lastDuelAt or -999)) < 5.0 then
        if killerGuid and killerGuid == runtimeCache.lastDuelOpponentGUID then
            return false
        end
    end

    if killerGuid then
        local knownEntry = select(1, FindEntryByGUID(killerGuid))
        if knownEntry then
            if not killerName or killerName == "" then killerName = knownEntry.name end
            if not killerClass then killerClass = knownEntry.classFile end
            if not killerLevel then killerLevel = knownEntry.level end
        end
        local recAtk = recentAttackers[killerGuid]
        if recAtk then
            if not killerName or killerName == "" then killerName = recAtk.name end
            if not killerClass then killerClass = recAtk.classFile end
            if not killerLevel then killerLevel = recAtk.level end
            if not fallbackCoords then fallbackCoords = recAtk end
        end
        if (not killerClass or not killerName or killerName == "" or not killerLevel) and GetPlayerInfoByGUID then
            local ok, _, engClass, _, _, _, gName, gRealm, gLevel = pcall(GetPlayerInfoByGUID, killerGuid)
            if ok then
                if not killerClass then killerClass = SafeStr(engClass) end
                if (not killerLevel or killerLevel <= 0) then
                    local nl = SafeNum(gLevel)
                    if nl and nl > 0 then killerLevel = nl end
                end
                if (not killerName or killerName == "") and SafeStr(gName) then
                    local sec = (not IsForeverClient()) and SafeStr(gRealm) or nil
                    local _, disp = NormalizeName(SafeStr(gName), sec)
                    killerName = disp
                end
            end
        end
    end
    if (not killerName or killerName == "") and liveUnit then
        local _, disp = GetUnitFullName(liveUnit)
        if disp then killerName = disp end
    end
    if not killerName or killerName == "" then return false end
    if runtimeCache.duelActive or (now - (runtimeCache.lastDuelAt or -999)) < 5.0 then
        local kk = select(1, NormalizeName(killerName))
        if kk and kk == runtimeCache.lastDuelOpponentKey then
            return false
        end
    end

    local mID, mX, mY, mName = CaptureMapCoords(liveUnit)
    if (not mID or not mX or not mY) and type(fallbackCoords) == "table" then
        mID = SafeNum(fallbackCoords.mapID)
        mX = SafeNum(fallbackCoords.mapX)
        mY = SafeNum(fallbackCoords.mapY)
        mName = SafeStr(fallbackCoords.coordZone)
    end

    local killDisplayZone = GetZoneDisplay()
    local e, isNew = UpsertTarget(killerName, {
        guid      = killerGuid,
        classFile = killerClass,
        level     = killerLevel,
        zone      = killDisplayZone,
        mapID     = mID,
        mapX      = mX,
        mapY      = mY,
        coordZone = mName,
        killedMe  = true,
        source    = "kill",
    })
    if e then
        State.lastDeathHandledAt = now
        WipeTable(recentAttackers)
        RecordRecentKiller(e, mID, mX, mY, mName or killDisplayZone)
        local coordNote = (e.mapX and e.mapY) and string.format(" (%.1f, %.1f)", e.mapX * 100, e.mapY * 100) or ""
        PrintMsg((isNew and L("|cffff3848Записан убийца:|r ", "|cffff3848Killer recorded:|r ") or L("|cffff3848Убийца обновлён:|r ", "|cffff3848Killer updated:|r ")) .. e.name .. " (" .. (e.zone or "?") .. coordNote .. ")")
        AnnounceEnemyToChat(e, "AUTO")
        RefreshAllPlateMarkers()
        NotifyDataChanged("pins")
        NotifyDataChanged("killers")
        if s.autoOpenKillersOnDeath and NS.OpenKillersUI then
            NS.OpenKillersUI(e.key)
        end
        NotifyDataChanged("list")
        return true
    end
    return false
end

local function ResolveKillerFromState()
    if IsOnBattleground() or IsInSanctuary() then return false end
    local now = GetTime and SafeNum(GetTime()) or 0
    if (now - (State.lastDeathHandledAt or 0)) < 2.0 then return true end

    local recapHit = TryDeathRecapKiller()
    if recapHit and CommitKiller(recapHit.guid, recapHit.name) then
        return true
    end

    SnapshotNearbyHostilePlayers(true)
    local recentPvPHit = (now - (runtimeCache.lastHostileDamageAt or -999)) <= 15
    local chosen = nil
    for _, atk in pairs(recentAttackers) do
        if (now - (atk.at or 0)) <= 20 and ((atk.score or 0) >= 40 or atk.fatal or recentPvPHit) then
            if not chosen then
                chosen = atk
            elseif atk.fatal and not chosen.fatal then
                chosen = atk
            elseif atk.fatal == chosen.fatal then
                local aScore = atk.score or 0
                local cScore = chosen.score or 0
                if aScore > cScore or (aScore == cScore and (atk.at or 0) > (chosen.at or 0)) then
                    chosen = atk
                end
            end
        end
    end
    if chosen then
        return CommitKiller(chosen.guid, chosen.name, chosen.classFile, chosen.level, chosen)
    end
    return false
end

local function RecordOurKill(targetGUID, targetName)
    InitDB()
    if not MyDeathNoteForeverDB.settings.enabled then return end
    if targetGUID and not targetGUID:find("^Player%-") then return end
    local entry = nil
    if targetGUID then
        entry = select(1, FindEntryByGUID(targetGUID))
    end
    if not entry and targetName then
        local k, _, fn = NormalizeName(targetName)
        entry = k and select(1, FindEntry(k, fn))
    end
    if not entry and targetGUID and GetPlayerInfoByGUID then
        local ok, _, _, _, _, _, gName, gRealm = pcall(GetPlayerInfoByGUID, targetGUID)
        if ok and SafeStr(gName) then
            local sec = (not IsForeverClient()) and SafeStr(gRealm) or nil
            local k, _, fn = NormalizeName(SafeStr(gName), sec)
            entry = k and select(1, FindEntry(k, fn))
        end
    end
    if entry then
        UpsertTarget(entry.name, {
            guid       = targetGUID or entry.guid,
            zone       = GetZoneDisplay(),
            killedByMe = true,
        })
        PrintMsg(L("|cff66ff88Вы одолели врага из списка:|r ", "|cff66ff88You defeated a tracked enemy:|r ") .. entry.name)
        NotifyDataChanged("list")
    end
end

local function HandleCombatLogHostileActor(actorGUID, actorName, actorFlags, now, spellId, spellName)
    if IsInSanctuary() then return end
    if not actorGUID or actorGUID == State.playerGUID or not actorName or actorName == "" then return end
    if not actorGUID:find("^Player%-") then return end
    if not actorFlags or not bit or not bit.band or not COMBATLOG_OBJECT_TYPE_PLAYER or not COMBATLOG_OBJECT_REACTION_HOSTILE then
        return
    end
    if bit.band(actorFlags, COMBATLOG_OBJECT_TYPE_PLAYER) == 0 or bit.band(actorFlags, COMBATLOG_OBJECT_REACTION_HOSTILE) == 0 then
        return
    end

    local k, disp, fn = NormalizeName(actorName)
    local entry = FindEntryByGUID(actorGUID) or (k and select(1, FindEntry(k, fn)))

    -- Infer enemy specialization from observed combat log spells when known entry lacks specName
    if entry and (not entry.specName or entry.specName == "") and InferSpecFromSpell and (spellId or spellName) then
        local guessedSpec = InferSpecFromSpell(spellId, spellName)
        if guessedSpec then
            entry.specName = guessedSpec
        end
    end

    local prevSeen = runtimeCache.cleuActorAt[actorGUID]
    if prevSeen and (now - prevSeen) < 1.5 then
        return
    end
    runtimeCache.cleuActorAt[actorGUID] = now

    local liveU = ResolveUnitByGUID(actorGUID)
    if liveU then
        if IsSameFactionUnit(liveU) or (UnitIsFriend and SafeBool(UnitIsFriend("player", liveU)) == true) then
            return
        end
        CheckHostileFactionAlert(liveU, false)
        return
    end

    if entry and entry.tracked then
        ShowEncounterAlert(entry)
        return
    end
    TriggerHostileFactionBanner({
        guid = actorGUID,
        key = k,
        name = disp or actorName,
        rangeTag = "дальний контакт",
        skipAnnounce = true,
    })
end

function factionAlertState.HandleCombatPvPCLEU(subEvent, srcGUID, srcName, srcFlags, dstGUID, spellId, spellName, now)
    if IsInSanctuary() then return end
    local isAuraOrSuccess = (subEvent == "SPELL_AURA_APPLIED" or subEvent == "SPELL_CAST_SUCCESS" or subEvent == "SPELL_AURA_REFRESH")
    local isCastStart = (subEvent == "SPELL_CAST_START")
    if not isAuraOrSuccess and not isCastStart then return end
    if not srcGUID or srcGUID == State.playerGUID or not srcName or srcName == "" then return end
    if not srcGUID:find("^Player%-") then return end
    if not srcFlags or not bit or not bit.band or not COMBATLOG_OBJECT_TYPE_PLAYER or not COMBATLOG_OBJECT_REACTION_HOSTILE then
        return
    end
    if bit.band(srcFlags, COMBATLOG_OBJECT_TYPE_PLAYER) == 0 or bit.band(srcFlags, COMBATLOG_OBJECT_REACTION_HOSTILE) == 0 then
        return
    end
    local liveU = ResolveUnitByGUID(srcGUID)
    if liveU and (IsSameFactionUnit(liveU) or (UnitIsFriend and SafeBool(UnitIsFriend("player", liveU)) == true)) then
        return
    end

    local alertKind, throttleTbl, throttleSec, defaultSpell = nil, nil, 6.0, nil
    if isAuraOrSuccess and factionAlertState.IsStealthSpell(spellId, spellName) then
        if MyDeathNoteForeverDB and MyDeathNoteForeverDB.settings and MyDeathNoteForeverDB.settings.stealthAlert == false then return end
        alertKind, throttleTbl, throttleSec, defaultSpell = "stealth", factionAlertState.stealthAt, 8.0, "Незаметность"
    elseif isAuraOrSuccess and factionAlertState.IsBurstSpell(spellId, spellName) then
        alertKind, throttleTbl, throttleSec, defaultSpell = "burst", factionAlertState.burstAt, 8.0, "Бурст"
    elseif isCastStart and factionAlertState.IsDangerCastSpell(spellId, spellName) then
        -- Allow empty / zero GUIDs on Forever 1.60.1 CLEU casts, or target == player
        local hasTarget = type(dstGUID) == "string" and dstGUID ~= "" and not dstGUID:find("^0x?0+$")
        if hasTarget and dstGUID ~= State.playerGUID then
            if not (liveU and UnitIsUnit and SafeBool(UnitIsUnit(liveU .. "target", "player")) == true) then
                return
            end
        end
        alertKind, throttleTbl, throttleSec, defaultSpell = "cast", factionAlertState.castAt, 4.0, "Опасное заклинание"
    else
        return
    end

    local prev = throttleTbl[srcGUID]
    if prev and (now - prev) < throttleSec then return end
    throttleTbl[srcGUID] = now

    local k, disp, fn = NormalizeName(srcName)
    local entry = FindEntryByGUID(srcGUID) or (k and select(1, FindEntry(k, fn)))
    if entry and (not entry.specName or entry.specName == "") and InferSpecFromSpell then
        local guessed = InferSpecFromSpell(spellId, spellName)
        if guessed then entry.specName = guessed end
    end
    TriggerHostileFactionBanner({
        guid = srcGUID,
        key = k,
        name = disp or srcName,
        classFile = entry and entry.classFile or nil,
        level = entry and entry.level or nil,
        guild = entry and entry.guild or nil,
        specName = entry and entry.specName or nil,
        alertKind = alertKind,
        alertSpell = spellName or defaultSpell,
        skipAnnounce = true,
    })
end

local function RecordKillerFromCombatLog(subEvent, srcGUID, srcName, srcFlags, dstGUID, dstName, dstFlags, overkill, isCombatSubEvent, spellId, spellName)
    if not MyDeathNoteForeverDB or not MyDeathNoteForeverDB.settings or not MyDeathNoteForeverDB.settings.enabled then
        return
    end
    if IsOnBattleground() or IsInSanctuary() then return end
    if not State.playerGUID and UnitGUID then
        State.playerGUID = SafeStr(UnitGUID("player"))
    end
    local now = GetTime and SafeNum(GetTime()) or 0

    factionAlertState.HandleCombatPvPCLEU(subEvent, srcGUID, srcName, srcFlags, dstGUID, spellId, spellName, now)

    HandleCombatLogHostileActor(srcGUID, srcName, srcFlags, now, spellId, spellName)
    if dstGUID ~= srcGUID then
        HandleCombatLogHostileActor(dstGUID, dstName, dstFlags, now)
    end
    if isCombatSubEvent == false then return end

    srcGUID = SafeStr(srcGUID)
    dstGUID = SafeStr(dstGUID)
    srcName = SafeStr(srcName)
    dstName = SafeStr(dstName)

    if subEvent == "PARTY_KILL" then
        if dstGUID == State.playerGUID and srcGUID and srcGUID ~= State.playerGUID and srcGUID:find("^Player%-") then
            local isPlayer = false
            if srcFlags and bit and bit.band and COMBATLOG_OBJECT_TYPE_PLAYER then
                isPlayer = bit.band(srcFlags, COMBATLOG_OBJECT_TYPE_PLAYER) > 0
            else
                isPlayer = true
            end
            if isPlayer then
                CommitKiller(srcGUID, srcName)
            end
            return
        elseif srcGUID == State.playerGUID and dstGUID and dstGUID ~= State.playerGUID and dstGUID:find("^Player%-") then
            RecordOurKill(dstGUID, dstName)
            return
        end
    end

    if not MyDeathNoteForeverDB.settings.autoAddKillers then return end

    if srcGUID and dstGUID == State.playerGUID and srcGUID ~= State.playerGUID and srcGUID:find("^Player%-") then
        local isPlayer = false
        if srcFlags and bit and bit.band and COMBATLOG_OBJECT_TYPE_PLAYER then
            isPlayer = bit.band(srcFlags, COMBATLOG_OBJECT_TYPE_PLAYER) > 0
        else
            isPlayer = true
        end
        if isPlayer and srcName then
            local liveU = ResolveUnitByGUID(srcGUID)
            if liveU and (IsSameFactionUnit(liveU) or (UnitIsFriend and SafeBool(UnitIsFriend("player", liveU)) == true)) then
                return
            end
            runtimeCache.lastHostileDamageAt = now
            local _, display, firstName = NormalizeName(srcName)
            if display then
                local prev = recentAttackers[srcGUID]
                local isFatal = (SafeNum(overkill) or -1) > 0
                recentAttackers[srcGUID] = {
                    guid      = srcGUID,
                    name      = display,
                    firstName = firstName,
                    classFile = prev and prev.classFile,
                    level     = prev and prev.level,
                    mapID     = prev and prev.mapID,
                    mapX      = prev and prev.mapX,
                    mapY      = prev and prev.mapY,
                    coordZone = prev and prev.coordZone,
                    at        = now,
                    fatal     = isFatal or (prev and prev.fatal) or false,
                    score     = math.max(200, prev and prev.score or 0),
                }
            end
            local prevUp = runtimeCache.cleuUpsertAt[srcGUID]
            if not prevUp or (now - prevUp) >= 1.2 then
                runtimeCache.cleuUpsertAt[srcGUID] = now
                local k, disp, fn = NormalizeName(srcName)
                local targetEntry = k and select(1, FindEntry(k, fn))
                if targetEntry then
                    local guessedSpec = (not targetEntry.specName or targetEntry.specName == "")
                        and InferSpecFromSpell and InferSpecFromSpell(spellId, spellName) or nil
                    UpsertTarget(disp, {
                        guid      = srcGUID,
                        specName  = guessedSpec,
                        zone      = GetZoneDisplay(),
                        online    = true,
                        whoStatus = "Атаковал нас!",
                        seen      = true,
                    })
                    if targetEntry.tracked then
                        ShowEncounterAlert(targetEntry)
                    end
                    NotifyDataChanged("list")
                end
            end
        end
    end

    if subEvent == "UNIT_DIED" and dstGUID == State.playerGUID then
        ResolveKillerFromState()
    end
end

local function ShowTestAlert(alertKind)
    InitDB()
    local kind = alertKind or "killer"
    local now = GetTime and SafeNum(GetTime()) or 0
    local sample = {
        name = "Тестовый Убийца",
        level = 60,
        classFile = "ROGUE",
        faction = "Horde",
        raceFile = "Scourge",
        sex = 2,
        guild = "Test Guild",
        specName = "Скрытность",
        gearScore = 1480,
        zone = GetZoneDisplay(),
        note = "Тестовое уведомление My Death Note Forever",
        killsOnMe = 2,
        killedByMe = 0,
        tracked = true,
        key = "тестовый убийца",
    }
    if alertFrame.ApplyFactionStyle then
        alertFrame.ApplyFactionStyle("Horde", sample.classFile, true, kind, sample.raceFile, sample.sex, nil)
    end
    local L = NS.L
    alertFrame._stealthUntil = (kind == "stealth") and (now + 10.0) or nil
    if kind == "stealth" then
        alertFrame.title:SetText(L("|cffff3848ИНВИЗ РЯДОМ!|r ", "|cffff3848STEALTH NEARBY!|r ") .. "|c" .. CLASS_HEX.ROGUE .. sample.name .. "|r")
        alertFrame.sub:SetText(L("Враг в инвизе (Незаметность) | ", "Enemy stealthed (Stealth) | ") .. "|c" .. CLASS_HEX.ROGUE .. L("Разбойник", "Rogue") .. "|r |cffdca77f| GS 1480|r — " .. sample.zone)
    elseif kind == "burst" then
        alertFrame.title:SetText(L("|cffff9922ОПАСНЫЙ БУРСТ!|r ", "|cffff9922DANGEROUS BURST!|r ") .. "|c" .. CLASS_HEX.WARRIOR .. sample.name .. "|r")
        alertFrame.sub:SetText(L("Прожал КД: Безрассудство | ", "Used cooldown: Recklessness | ") .. "|c" .. CLASS_HEX.WARRIOR .. L("Воин", "Warrior") .. "|r |cffdca77f| GS 1520|r — " .. sample.zone)
    elseif kind == "cast" then
        alertFrame.title:SetText(L("|cffff2255ВНИМАНИЕ КАСТ!|r ", "|cffff2255DANGER CAST!|r ") .. "|c" .. CLASS_HEX.MAGE .. sample.name .. "|r")
        alertFrame.sub:SetText(L("Кастует: Превращение | ", "Casting: Polymorph | ") .. "|c" .. CLASS_HEX.MAGE .. L("Маг", "Mage") .. "|r |cffdca77f| GS 1490|r — " .. sample.zone)
    else
        alertFrame.title:SetText(L("|cffff3848УГРОЗА! ВРАГ РЯДОМ:|r ", "|cffff3848THREAT! ENEMY NEARBY:|r ") .. "|c" .. CLASS_HEX.ROGUE .. "[60] " .. sample.name .. "|r |cffff4d4d[" .. L("Опасен", "Dangerous") .. "]|r")
        alertFrame.sub:SetText(sample.zone .. " | |c" .. CLASS_HEX.ROGUE .. L("Разбойник", "Rogue") .. " (" .. L("Скрытность", "Subtlety") .. ")|r |cffdca77f| GS 1480|r — " .. L("Тестовое уведомление My Death Note Forever", "Test alert from My Death Note Forever"))
    end
    alertFrame.hint:SetText(L("|cff9a90acЛКМ: список  |  ПКМ: отслеживать  |  Тащить: позиция|r", "|cff9a90acClick: list  |  Right-Click: track  |  Drag: move|r"))
    Theme.FitFontToWidth(alertFrame.title, 342, "bold", 16, 11.5, "OUTLINE")
    Theme.FitFontToWidth(alertFrame.sub, 326, "semibold", 12.5, 10.0, "OUTLINE")
    ConfigureAlertTargetButton(sample.name, nil, sample.classFile, sample.level, sample.guild, sample.specName)
    State.alertFactionScan = false
    alertFrame._activeAlertPriority = ALERT_PRIORITY[kind] or 2
    State.lastAlertDirRefresh = now
    State.alertHideAt = now + (State.alertDuration or 7.5)
    if alertFrame._soloArrow then alertFrame._soloArrow:Hide() end
    alertFrame:SetAlpha(1)
    alertFrame:Show()
    if alertFrame.Raise then alertFrame:Raise() end
    if alertFrame.PlayBannerEffect then alertFrame.PlayBannerEffect(true, kind) end
    if MyDeathNoteForeverDB.settings.alertSound then
        PlaySoundSafe((SOUNDKIT and SOUNDKIT.RAID_WARNING) or 8959, "Master")
    end
end

NS.alertFrame = alertFrame
NS.alertTargetBtn = alertTargetBtn
NS.ComputeRelativeArrowAngle = ComputeRelativeArrowAngle
NS.UpdateAlertDirection = UpdateAlertDirection
NS.IsOppositeFactionPlayer = IsOppositeFactionPlayer
NS.factionAlertState = factionAlertState
NS.CheckHostileFactionAlert = CheckHostileFactionAlert
NS.ShowEncounterAlert = ShowEncounterAlert
NS.RefreshAllPlateMarkers = RefreshAllPlateMarkers
NS.IsSameFactionUnit = IsSameFactionUnit
NS.SnapshotUnitAsAttacker = SnapshotUnitAsAttacker
NS.SnapshotNearbyHostilePlayers = SnapshotNearbyHostilePlayers
NS.ObserveUnit = ObserveUnit
NS.CommitKiller = CommitKiller
NS.ResolveKillerFromState = ResolveKillerFromState
NS.RecordOurKill = RecordOurKill
NS.RecordKillerFromCombatLog = RecordKillerFromCombatLog
NS.ShowTestAlert = ShowTestAlert
