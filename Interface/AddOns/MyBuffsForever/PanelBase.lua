local _, MBF = ...

local Utils = MBF.Utils
local PanelBase = {}
MBF.PanelBase = PanelBase

local table_insert = table.insert
local table_remove = table.remove
local table_sort = table.sort
local math_min = math.min
local math_max = math.max
local math_floor = math.floor
local GetTime = GetTime
local UnitExists = UnitExists
local pcall = pcall

local TEX_WHITE = "Interface\\Buttons\\WHITE8x8"
local BACKDROP_UNLOCK = {
    bgFile = TEX_WHITE,
    edgeFile = TEX_WHITE,
    edgeSize = 1,
    insets = { left = 1, right = 1, top = 1, bottom = 1 },
}

local sharedDurFmt = nil
local function GetDurationFormatter()
    if sharedDurFmt ~= nil then
        return sharedDurFmt or nil
    end
    if C_StringUtil and C_StringUtil.CreateNumericRuleFormatter and Enum and Enum.NumericRuleFormatRounding then
        local ok, fmt = pcall(function()
            local Up = Enum.NumericRuleFormatRounding.Up
            local f = C_StringUtil.CreateNumericRuleFormatter()
            f:SetBreakpoints({
                { threshold = 0,      format = "%.1f", rounding = Enum.NumericRuleFormatRounding.Nearest },
                { threshold = 4,      format = "%d",   step = 1,     rounding = Up },
                { threshold = 90,     format = "%dm",  step = 60,    rounding = Up, components = { { div = 60 } } },
                { threshold = 5401,   format = "%dh",  step = 3600,  rounding = Up, components = { { div = 3600 } } },
                { threshold = 129601, format = "%dd",  step = 86400, rounding = Up, components = { { div = 86400 } } },
            })
            return f
        end)
        sharedDurFmt = (ok and fmt) or false
    else
        sharedDurFmt = false
    end
    return sharedDurFmt or nil
end

local function EnsureAuraContainerAddon()
    if C_AddOns and C_AddOns.IsAddOnLoaded then
        local ok, loaded = pcall(C_AddOns.IsAddOnLoaded, "Blizzard_AuraContainer")
        if ok and loaded then return true end
        if C_AddOns.LoadAddOn then
            pcall(C_AddOns.LoadAddOn, "Blizzard_AuraContainer")
            ok, loaded = pcall(C_AddOns.IsAddOnLoaded, "Blizzard_AuraContainer")
            return ok and loaded == true
        end
    elseif IsAddOnLoaded and LoadAddOn then
        local ok, loaded = pcall(IsAddOnLoaded, "Blizzard_AuraContainer")
        if ok and loaded then return true end
        pcall(LoadAddOn, "Blizzard_AuraContainer")
        ok, loaded = pcall(IsAddOnLoaded, "Blizzard_AuraContainer")
        return ok and loaded == true
    end
    return false
end

local function GeneratePreviewAuras(panelKey, unit, filter)
    local now = GetTime()
    local isDebuff = (filter == "HARMFUL")
    local icons = isDebuff and {
        "Interface\\Icons\\Spell_Shadow_ShadowWordPain",
        "Interface\\Icons\\Spell_Fire_Immolation",
        "Interface\\Icons\\Ability_Druid_Disembowel",
        "Interface\\Icons\\Ability_GhoulishFrenzy",
        "Interface\\Icons\\Ability_Rogue_DualWeild",
        "Interface\\Icons\\Spell_Shadow_CurseOfSargeras",
    } or {
        "Interface\\Icons\\Spell_Holy_PowerWordFortitude",
        "Interface\\Icons\\Spell_Nature_Regeneration",
        "Interface\\Icons\\Spell_Nature_Thorns",
        "Interface\\Icons\\Spell_Holy_MagicalSentry",
        "Interface\\Icons\\Spell_Nature_Rejuvenation",
        "Interface\\Icons\\Ability_Druid_CatForm",
    }
    local names = isDebuff and {
        "Глубокая рана", "Разорвать", "Смертельный яд", "Кровавая чума", "Лунный огонь", "Проклятие слабости",
        "Огненный шок", "Озноб", "Укус змеи", "Волшебный огонь", "Ослабление", "Порча",
    } or {
        "Знак дикой природы", "Шипы", "Омоложение", "Стойкость", "Интеллект", "Дух",
        "Благословение", "Аура лунного совуха", "Быстрое восстановление", "Дубовая кожа", "Порыв", "Иннервация",
    }
    local out = {}
    local durations = { 8.5, 14, 22, 45, 0, 12, 18, 30, 6, 25, 0, 40 }
    for i = 1, 12 do
        local d = durations[i]
        table_insert(out, {
            auraInstanceID = -i,
            unit = unit,
            filter = filter,
            isHelpful = not isDebuff,
            isHarmful = isDebuff,
            name = names[i],
            icon = icons[((i - 1) % #icons) + 1],
            applications = (i % 3 == 0) and 3 or ((i % 4 == 0) and 2 or 0),
            duration = d,
            expirationTime = (d > 0) and (now + d * 0.7) or 0,
            isFromPlayer = (i % 2 == 1),
            isPreview = true,
        })
    end
    return out
end

local function SortAuras(auras)
    pcall(table_sort, auras, function(a, b)
        local expA = a.expirationTime
        local expB = b.expirationTime
        local durA = a.duration or 0
        local durB = b.duration or 0
        local secA = Utils.IsSecret(expA) or Utils.IsSecret(durA)
        local secB = Utils.IsSecret(expB) or Utils.IsSecret(durB)
        if secA ~= secB then
            return not secA
        end
        if secA and secB then
            local idA, idB = a.auraInstanceID, b.auraInstanceID
            if idA and idB and not Utils.IsSecret(idA) and not Utils.IsSecret(idB) then
                return idA < idB
            end
            return false
        end
        local hasA = (durA > 0 and expA and expA > 0)
        local hasB = (durB > 0 and expB and expB > 0)
        if hasA and not hasB then
            return true
        elseif not hasA and hasB then
            return false
        elseif hasA and hasB and expA ~= expB then
            return expA < expB
        end
        local idA, idB = a.auraInstanceID, b.auraInstanceID
        local hasIdA = (idA ~= nil and not Utils.IsSecret(idA))
        local hasIdB = (idB ~= nil and not Utils.IsSecret(idB))
        if hasIdA ~= hasIdB then
            return hasIdA
        end
        if hasIdA and hasIdB then
            return idA < idB
        end
        return false
    end)
end

local function BuildFilterString(baseFilter, filterMode)
    if filterMode == "PLAYER" then
        return baseFilter .. "|PLAYER"
    elseif filterMode == "OTHERS" then
        return baseFilter .. "|!PLAYER"
    end
    return baseFilter
end

function PanelBase:Create(opts)
    local panel = {
        key = opts.key,
        title = opts.title,
        unit = opts.unit,
        filter = opts.filter,
        activeWidgets = {},
    }

    local frame = CreateFrame("Frame", "MyBuffsForever_" .. opts.key, UIParent, "BackdropTemplate")
    frame:SetSize(200, 36)
    frame:SetMovable(true)
    frame:SetClampedToScreen(true)
    if frame.SetClipsChildren then frame:SetClipsChildren(false) end
    frame:RegisterForDrag("LeftButton")
    frame:SetBackdrop(BACKDROP_UNLOCK)
    frame:SetBackdropColor(0.05, 0.06, 0.08, 0)
    frame:SetBackdropBorderColor(0, 0, 0, 0)

    local dragPill = CreateFrame("Frame", nil, frame, "BackdropTemplate")
    dragPill:SetHeight(16)
    dragPill:SetPoint("BOTTOMLEFT", frame, "TOPLEFT", 0, 14)
    dragPill:SetPoint("BOTTOMRIGHT", frame, "TOPRIGHT", 0, 14)
    if dragPill.SetFrameLevel and frame.GetFrameLevel then
        dragPill:SetFrameLevel((frame:GetFrameLevel() or 2) + 4)
    end
    dragPill:SetBackdrop(BACKDROP_UNLOCK)
    dragPill:SetBackdropColor(0.055, 0.071, 0.102, 0.94)
    dragPill:SetBackdropBorderColor(0.863, 0.655, 0.498, 0.95)
    dragPill:Hide()
    frame.dragPill = dragPill

    local dragLabel = dragPill:CreateFontString(nil, "OVERLAY")
    if MBF.Theme then MBF.Theme.ApplyFont(dragLabel, "bold", 10) else dragLabel:SetFont(MBF.DEFAULT_FONT, 10, "OUTLINE") end
    dragLabel:SetTextColor(0.99, 0.90, 0.76, 1)
    dragLabel:SetPoint("CENTER", 0, 0)
    dragLabel:SetText(":: " .. tostring(opts.title))
    dragLabel:Hide()
    frame.dragLabel = dragLabel

    local emptyLabel = frame:CreateFontString(nil, "OVERLAY")
    if MBF.Theme then MBF.Theme.ApplyFont(emptyLabel, "semibold", 10.5) else emptyLabel:SetFont(MBF.DEFAULT_FONT, 10, "OUTLINE") end
    emptyLabel:SetPoint("CENTER")
    emptyLabel:SetTextColor(0.82, 0.86, 0.92, 0.72)
    emptyLabel:SetText(MBF.L.NO_TARGET)
    emptyLabel:Hide()
    frame.emptyLabel = emptyLabel

    local function SaveFramePosition(self)
        self:StopMovingOrSizing()
        local cfg = MBF.db and MBF.db.panels[panel.key]
        if cfg then
            local point, _, relPoint, x, y = self:GetPoint()
            if type(point) == "string" and type(relPoint) == "string" and not Utils.IsSecret(x) and not Utils.IsSecret(y) then
                cfg.point = point
                cfg.relativePoint = relPoint
                cfg.x = math_floor((x or 0) + 0.5)
                cfg.y = math_floor((y or 0) + 0.5)
            end
        end
    end

    frame:SetScript("OnDragStart", function(self)
        local cfg = MBF.db and MBF.db.panels[panel.key]
        if cfg and (MBF.isUnlocked or not cfg.locked) then
            self:StartMoving()
        end
    end)

    frame:SetScript("OnDragStop", SaveFramePosition)

    dragPill:RegisterForDrag("LeftButton")
    dragPill:SetScript("OnDragStart", function()
        local cfg = MBF.db and MBF.db.panels[panel.key]
        if cfg and (MBF.isUnlocked or not cfg.locked) then
            frame:StartMoving()
        end
    end)
    dragPill:SetScript("OnDragStop", function()
        SaveFramePosition(frame)
    end)

    panel.frame = frame
    panel._startDrag = function()
        local cfg = MBF.db and MBF.db.panels[panel.key]
        if cfg and not cfg.locked then
            frame:StartMoving()
        end
    end
    panel._stopDrag = function()
        SaveFramePosition(frame)
    end

    local function GetDisplayMode(cfg)
        local gMode = MBF.db and MBF.db.general and MBF.db.general.displayMode
        return (cfg and cfg.displayMode) or gMode or "icon"
    end

    local function GetEngineGroupDims(cfg, dMode)
        local sz = math_max(16, cfg.iconSize or 32)
        local sp = cfg.spacing or 4
        if dMode == "bar" then
            local bw = math_max(100, cfg.barWidth or 180)
            local bh = math_max(16, cfg.barHeight or 20)
            return bw, bh, sp, 0
        elseif dMode == "compact" then
            local compSz = math_max(18, math_floor(sz * 0.72 + 0.5))
            return compSz, compSz, sp, 3
        end
        return sz, sz, sp, 14
    end

    local function EnsureEngineGroup(container, cfg, app, forceMode)
        if not container or not container.AddAuraGroup then return end
        local fMode = cfg.filterMode or "ALL"
        local dMode = forceMode or GetDisplayMode(cfg)
        local gKey = "mbf_" .. fMode .. "_" .. dMode
        container._mbfGroups = container._mbfGroups or {}
        container._mbfGroupBtns = container._mbfGroupBtns or {}

        local elemW, elemH, sp, rowTimerPad = GetEngineGroupDims(cfg, dMode)
        local maxCount = cfg.maxAuras or 16
        local isDebuff = (panel.filter == "HARMFUL")
        local bCol = isDebuff and app.debuffColor or ((fMode == "PLAYER") and app.ownColor or app.buffColor)

        if not container._mbfGroups[gKey] then
            container._mbfGroupBtns[gKey] = {}
            local function InitEngineBtn(button)
                if not button then return end
                table_insert(container._mbfGroupBtns[gKey], button)
                button:SetSize(elemW, elemH)
                if button.SetMouseClickEnabled then pcall(button.SetMouseClickEnabled, button, false) end

                local bg = button:CreateTexture(nil, "BACKGROUND")
                bg:SetAllPoints(button)
                if bg.SetColorTexture then
                    bg:SetColorTexture(app.bgColor.r, app.bgColor.g, app.bgColor.b, app.bgColor.a or 0.94)
                else
                    bg:SetTexture(TEX_WHITE)
                    if bg.SetVertexColor then bg:SetVertexColor(app.bgColor.r, app.bgColor.g, app.bgColor.b, app.bgColor.a or 0.94) end
                end

                local ic = button:CreateTexture(nil, "ARTWORK")
                if dMode == "bar" then
                    ic:SetPoint("TOPLEFT", button, "TOPLEFT", 1, -1)
                    ic:SetSize(math_max(12, elemH - 2), math_max(12, elemH - 2))
                else
                    ic:SetPoint("TOPLEFT", 1, -1)
                    ic:SetPoint("BOTTOMRIGHT", -1, 1)
                end
                if ic.SetTexCoord then ic:SetTexCoord(0.06, 0.94, 0.06, 0.94) end
                button._mbfIcon = ic

                if dMode == "bar" then
                    local barFill = button:CreateTexture(nil, "BORDER")
                    barFill:SetPoint("TOPLEFT", ic, "TOPRIGHT", 2, 0)
                    barFill:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -1, 1)
                    if barFill.SetColorTexture then
                        barFill:SetColorTexture(bCol.r, bCol.g, bCol.b, 0.34)
                    else
                        barFill:SetTexture(TEX_WHITE)
                        if barFill.SetVertexColor then barFill:SetVertexColor(bCol.r, bCol.g, bCol.b, 0.34) end
                    end
                    button._mbfBarFill = barFill
                end

                local cd = CreateFrame("Cooldown", nil, button, "CooldownFrameTemplate")
                cd:SetAllPoints(ic)
                if cd.SetDrawEdge then cd:SetDrawEdge(false) end
                if cd.SetHideCountdownNumbers then cd:SetHideCountdownNumbers(true) end
                if cd.SetSwipeColor then cd:SetSwipeColor(0, 0, 0, 0.58) end

                local bHost = CreateFrame("Frame", nil, button, BackdropTemplateMixin and "BackdropTemplate" or nil)
                bHost:SetAllPoints(button)
                if bHost.EnableMouse then bHost:EnableMouse(false) end
                if bHost.SetBackdrop then
                    bHost:SetBackdrop({
                        bgFile = nil,
                        edgeFile = TEX_WHITE,
                        edgeSize = 1,
                        insets = { left = 0, right = 0, top = 0, bottom = 0 },
                    })
                    bHost:SetBackdropBorderColor(bCol.r, bCol.g, bCol.b, bCol.a or 1)
                end
                if bHost.SetFrameLevel and cd.GetFrameLevel then
                    bHost:SetFrameLevel((cd:GetFrameLevel() or 2) + 1)
                end
                button._mbfBHost = bHost

                local overlayHost = CreateFrame("Frame", nil, button)
                overlayHost:SetAllPoints(button)
                if overlayHost.EnableMouse then overlayHost:EnableMouse(false) end
                if overlayHost.SetFrameLevel and cd.GetFrameLevel then
                    overlayHost:SetFrameLevel((cd:GetFrameLevel() or 2) + 3)
                end

                local gloss = overlayHost:CreateTexture(nil, "OVERLAY")
                gloss:SetPoint("TOPLEFT", ic, "TOPLEFT", 0, 0)
                gloss:SetPoint("TOPRIGHT", dMode == "bar" and button or ic, dMode == "bar" and "TOPRIGHT" or "TOPRIGHT", dMode == "bar" and -1 or 0, 0)
                gloss:SetHeight(1)
                gloss:SetTexture(TEX_WHITE)
                gloss:SetVertexColor(1, 1, 1, 0.18)

                local stacks = overlayHost:CreateFontString(nil, "OVERLAY")
                stacks:SetPoint("BOTTOMRIGHT", ic, "BOTTOMRIGHT", -1, 1)
                stacks:SetJustifyH("RIGHT")
                local sFontSize = math_max(8, (app.fontSize or 11) - ((dMode == "compact") and 2 or 1))
                if not pcall(stacks.SetFont, stacks, app.font, sFontSize, "OUTLINE") then
                    if MBF.Theme then MBF.Theme.ApplyFont(stacks, "bold", sFontSize, "OUTLINE") end
                end
                if stacks.SetShadowOffset then stacks:SetShadowOffset(1, -1) end

                local durTxt = overlayHost:CreateFontString(nil, "OVERLAY")
                if dMode == "bar" then
                    durTxt:SetPoint("RIGHT", overlayHost, "RIGHT", -5, 0)
                    durTxt:SetJustifyH("RIGHT")
                elseif dMode == "compact" then
                    durTxt:SetPoint("CENTER", overlayHost, "CENTER", 0, 0)
                    durTxt:SetJustifyH("CENTER")
                else
                    durTxt:SetPoint("BOTTOM", overlayHost, "TOP", 0, 2)
                    durTxt:SetJustifyH("CENTER")
                end
                local dFontSize = (dMode == "compact") and math_max(9, (app.fontSize or 11) - 1) or (app.fontSize or 11)
                if not pcall(durTxt.SetFont, durTxt, app.font, dFontSize, "OUTLINE") then
                    if MBF.Theme then MBF.Theme.ApplyFont(durTxt, "bold", dFontSize, "OUTLINE") end
                end
                if durTxt.SetShadowOffset then durTxt:SetShadowOffset(1, -1) end
                if durTxt.SetTextColor then durTxt:SetTextColor(1, 1, 1, 1) end

                if button.SetIcon then pcall(button.SetIcon, button, ic) end
                if button.SetDurationCooldown then pcall(button.SetDurationCooldown, button, cd) end
                if button.SetApplicationCount then pcall(button.SetApplicationCount, button, stacks, {}) end
                if button.SetDurationText then
                    local fmt = GetDurationFormatter()
                    local okDT = fmt and pcall(button.SetDurationText, button, durTxt, { textFormatter = fmt }) or false
                    if not okDT then
                        pcall(button.SetDurationText, button, durTxt, {})
                    end
                end
                if dMode == "bar" and (button.SetNameText or button.SetSpellName) then
                    local nameTxt = overlayHost:CreateFontString(nil, "OVERLAY")
                    nameTxt:SetPoint("LEFT", ic, "RIGHT", 5, 0)
                    nameTxt:SetPoint("RIGHT", durTxt, "LEFT", -4, 0)
                    nameTxt:SetJustifyH("LEFT")
                    if nameTxt.SetWordWrap then nameTxt:SetWordWrap(false) end
                    if not pcall(nameTxt.SetFont, nameTxt, app.font, math_max(9, (app.fontSize or 11) - 1), "OUTLINE") then
                        if MBF.Theme then MBF.Theme.ApplyFont(nameTxt, "semibold", math_max(9, (app.fontSize or 11) - 1), "OUTLINE") end
                    end
                    pcall(button.SetNameText or button.SetSpellName, button, nameTxt)
                end
                if isDebuff and (button.AddDispelTypeTexture or button.SetAuraBorder) then
                    local dispelHost = CreateFrame("Frame", nil, button)
                    dispelHost:SetAllPoints(button)
                    if dispelHost.EnableMouse then dispelHost:EnableMouse(false) end
                    if dispelHost.SetFrameLevel and overlayHost.GetFrameLevel then
                        dispelHost:SetFrameLevel((overlayHost:GetFrameLevel() or 5) - 1)
                    end
                    local enumD = Enum and Enum.CustomAuraButtonDispelTypeTextureStyle
                    local preserveStyle = enumD and (enumD.PreserveAsset or enumD.Color)
                    local addFn = button.AddDispelTypeTexture or button.SetAuraBorder
                    if preserveStyle ~= nil then
                        local px = 2
                        local stripOpts = {
                            style = preserveStyle,
                            showWhenHarmful = true,
                            showWhenHelpful = false,
                        }
                        for idx = 1, 4 do
                            local s = dispelHost:CreateTexture(nil, "OVERLAY", nil, 2)
                            s:SetTexture(TEX_WHITE)
                            s:SetVertexColor(1, 1, 1, 1)
                            if idx == 1 then
                                s:SetPoint("TOPLEFT", dispelHost, "TOPLEFT", 0, 0)
                                s:SetPoint("TOPRIGHT", dispelHost, "TOPRIGHT", 0, 0)
                                s:SetHeight(px)
                            elseif idx == 2 then
                                s:SetPoint("BOTTOMLEFT", dispelHost, "BOTTOMLEFT", 0, 0)
                                s:SetPoint("BOTTOMRIGHT", dispelHost, "BOTTOMRIGHT", 0, 0)
                                s:SetHeight(px)
                            elseif idx == 3 then
                                s:SetPoint("TOPLEFT", dispelHost, "TOPLEFT", 0, -px)
                                s:SetPoint("BOTTOMLEFT", dispelHost, "BOTTOMLEFT", 0, px)
                                s:SetWidth(px)
                            else
                                s:SetPoint("TOPRIGHT", dispelHost, "TOPRIGHT", 0, -px)
                                s:SetPoint("BOTTOMRIGHT", dispelHost, "BOTTOMRIGHT", 0, px)
                                s:SetWidth(px)
                            end
                            s:Hide()
                            pcall(addFn, button, s, stripOpts)
                        end
                    elseif enumD and enumD.Border ~= nil then
                        local dispelTex = dispelHost:CreateTexture(nil, "OVERLAY", nil, 2)
                        dispelTex:SetPoint("TOPLEFT", dispelHost, "TOPLEFT", -2, 2)
                        dispelTex:SetPoint("BOTTOMRIGHT", dispelHost, "BOTTOMRIGHT", 2, -2)
                        dispelTex:Hide()
                        pcall(addFn, button, dispelTex, {
                            style = enumD.Border, showWhenHarmful = true, showWhenHelpful = false, showWithoutDispelType = true,
                        })
                    end
                end
            end

            local sortSM = _G.AuraContainerSortMethod or (Enum and Enum.AuraContainerSortMethod)
            local sortSD = _G.AuraContainerSortDirection or (Enum and Enum.AuraContainerSortDirection)
            local sortM = sortSM and (sortSM.Default or sortSM.Expiration) or nil
            local sortD = sortSD and sortSD.Normal or nil
            local filterStr = BuildFilterString(panel.filter, fMode)
            local okG = pcall(container.AddAuraGroup, container, gKey, filterStr, {
                maxFrameCount = maxCount,
                sortMethod = sortM,
                sortDirection = sortD,
                initializeFrame = InitEngineBtn,
                layout = {
                    elementWidth = elemW,
                    elementHeight = elemH,
                    elementSpacing = sp,
                    lineSpacing = sp + rowTimerPad,
                },
            })
            if okG then
                container._mbfGroups[gKey] = true
            end
        end

        if not forceMode then
            if container.SetAuraGroupLayout then
                pcall(container.SetAuraGroupLayout, container, gKey, {
                    elementWidth = elemW,
                    elementHeight = elemH,
                    elementSpacing = sp,
                    lineSpacing = sp + rowTimerPad,
                })
            end
            for _, btn in ipairs(container._mbfGroupBtns[gKey] or {}) do
                if btn and btn.SetSize then pcall(btn.SetSize, btn, elemW, elemH) end
                if dMode == "bar" and btn._mbfIcon and btn._mbfIcon.SetSize then
                    pcall(btn._mbfIcon.SetSize, btn._mbfIcon, math_max(12, elemH - 2), math_max(12, elemH - 2))
                end
                if btn._mbfBHost and btn._mbfBHost.SetBackdropBorderColor then
                    pcall(btn._mbfBHost.SetBackdropBorderColor, btn._mbfBHost, bCol.r, bCol.g, bCol.b, bCol.a or 1)
                end
            end
            for key in pairs(container._mbfGroups) do
                local active = (key == gKey)
                if container.SetAuraGroupEnabled then
                    pcall(container.SetAuraGroupEnabled, container, key, active)
                end
                if container.SetAuraGroupMaxFrameCount then
                    pcall(container.SetAuraGroupMaxFrameCount, container, key, active and maxCount or 0)
                end
            end
        end
    end

    local function SyncEngineLayout(container, cfg)
        if not container then return end
        local dMode = GetDisplayMode(cfg)
        local elemW, elemH, sp, rowTimerPad = GetEngineGroupDims(cfg, dMode)
        local perRow = (dMode == "bar") and 1 or math_max(1, cfg.perRow or 8)
        local rawDir = cfg.growDirection or "RIGHT"
        local dir = (dMode == "bar" and rawDir ~= "UP") and "DOWN" or rawDir
        local pad = 4

        container:ClearAllPoints()
        local ancPt, gh, gv = "TOPLEFT", "Right", "Down"
        if dir == "LEFT" then
            ancPt, gh, gv = "TOPRIGHT", "Left", "Down"
            container:SetPoint("TOPRIGHT", panel.frame, "TOPRIGHT", -pad, -pad)
        elseif dir == "UP" then
            ancPt, gh, gv = "BOTTOMLEFT", "Right", "Up"
            container:SetPoint("BOTTOMLEFT", panel.frame, "BOTTOMLEFT", pad, pad)
        else
            ancPt, gh, gv = "TOPLEFT", "Right", "Down"
            container:SetPoint("TOPLEFT", panel.frame, "TOPLEFT", pad, -pad)
        end

        local setAnc = container.SetFlowLayoutAnchorPoint or container.SetAuraLayoutAnchorPoint
        if setAnc then pcall(setAnc, container, ancPt) end

        local axes = AnchorUtil and AnchorUtil.FlowLayoutAxis
        if axes and container.SetFlowLayoutAxis then
            pcall(container.SetFlowLayoutAxis, container, (dMode == "bar") and axes.Vertical or axes.Horizontal)
        end

        local FD = AnchorUtil and AnchorUtil.FlowDirection
        local setGrow = container.SetFlowLayoutGrowthDirection or container.SetAuraLayoutGrowthDirection
        if setGrow and FD then
            local dH = (gh == "Left") and FD.Left or FD.Right
            local dV = (gv == "Up") and FD.Up or FD.Down
            pcall(setGrow, container, dH, dV)
        end

        local maxLine = (dMode == "bar") and (elemW + 2) or (perRow * (elemW + sp))
        local setRW = container.SetFlowLayoutMaximumLineSize or container.SetAuraLayoutRowWidth
        if setRW then pcall(setRW, container, maxLine) end

        local boxW = (dMode == "bar") and math_max(140, elemW + 8) or math_max(120, perRow * (elemW + sp) + 8)
        local boxH = math_max(elemH + 8, (elemH + sp + rowTimerPad) * 2 + 8)
        if container.SetSize then pcall(container.SetSize, container, boxW, boxH) end
    end

    local function EnsureEngineContainer()
        if panel.engineContainer then return panel.engineContainer end
        if not EnsureAuraContainerAddon() then return nil end
        local okC, c = pcall(CreateFrame, "AuraContainer", nil, panel.frame, "CustomAuraContainerTemplate")
        if not okC or not c or not c.AddAuraGroup then return nil end
        if c.EnableMouse then pcall(c.EnableMouse, c, false) end
        c:SetSize(288, 76)
        c:SetPoint("TOPLEFT", panel.frame, "TOPLEFT", 4, -4)
        c:Hide()
        panel.engineContainer = c
        return c
    end

    local function BindEngine(unit, enable, forceRebind)
        local c = enable and EnsureEngineContainer() or panel.engineContainer
        if not c then return false end
        if enable and unit then
            local cfg = MBF.db and MBF.db.panels[panel.key]
            local app = MBF.db and MBF.db.appearance
            if cfg and app then
                SyncEngineLayout(c, cfg)
                EnsureEngineGroup(c, cfg, app)
            end
            c:Show()
            if forceRebind or c._mbfBoundUnit ~= unit then
                c._mbfBoundUnit = unit
                pcall(c.SetUnit, c, unit)
            end
            if c.UpdateAllAuras then pcall(c.UpdateAllAuras, c) end
            return true
        else
            if c._mbfBoundUnit ~= nil then
                c._mbfBoundUnit = nil
                if not pcall(c.SetUnit, c, "none") then
                    pcall(c.SetUnit, c, nil)
                end
            end
            c:Hide()
            return false
        end
    end

    function panel:ApplyPositionAndState()
        local db = MBF.db
        if not db then
            return
        end
        local cfg = db.panels[self.key]
        if not cfg then
            return
        end

        self.frame:ClearAllPoints()
        self.frame:SetPoint(cfg.point or "CENTER", UIParent, cfg.relativePoint or "CENTER", cfg.x or 0, cfg.y or 0)
        self.frame:SetScale(cfg.scale or db.general.scale or 1.0)
        self.frame:SetAlpha(cfg.alpha or 1.0)

        local canDrag = not cfg.locked
        self.frame:EnableMouse(canDrag)
        if self.frame.dragPill then
            self.frame.dragPill:EnableMouse(canDrag)
        end
        if canDrag then
            self.frame:SetBackdropColor(0.045, 0.058, 0.085, 0.42)
            self.frame:SetBackdropBorderColor(0.863, 0.655, 0.498, 0.78)
            if self.frame.dragPill then self.frame.dragPill:Show() end
            self.frame.dragLabel:Show()
        else
            self.frame:SetBackdropColor(0, 0, 0, 0)
            self.frame:SetBackdropBorderColor(0, 0, 0, 0)
            if self.frame.dragPill then self.frame.dragPill:Hide() end
            self.frame.dragLabel:Hide()
        end

        if not db.general.enabled or not cfg.enabled then
            self.frame:Hide()
        else
            self.frame:Show()
        end
    end

    function panel:ClearWidgets()
        for i = #self.activeWidgets, 1, -1 do
            local w = table_remove(self.activeWidgets, i)
            if w.isBarWidget then
                MBF.Bars:Release(w)
            else
                MBF.Icons:Release(w)
            end
        end
    end

    function panel:ResolveColor(entry, cfg)
        local app = MBF.db.appearance
        local filters = MBF.db.filters

        if not Utils.IsSecret(entry.name) and entry.name then
            if filters.dangerous[entry.name] then
                return app.dangerousColor
            end
            if filters.important[entry.name] then
                return app.importantColor
            end
        end

        if cfg.highlightOwn and entry.isFromPlayer == true then
            return app.ownColor
        end

        if self.filter == "HARMFUL" then
            return app.debuffColor
        end
        return app.buffColor
    end

    function panel:Refresh()
        local db = MBF.db
        if not db then
            return
        end
        local cfg = db.panels[self.key]
        if not cfg or not db.general.enabled or not cfg.enabled then
            self:ClearWidgets()
            BindEngine(nil, false)
            self.frame:Hide()
            return
        end

        self:ApplyPositionAndState()
        self:ClearWidgets()

        if not MBF.isPreview and self.unit == "target" then
            local okEx, exists = pcall(UnitExists, "target")
            if not okEx or Utils.IsSecret(exists) or not exists then
                BindEngine(nil, false)
                if cfg.showEmptyState then
                    self.frame.emptyLabel:Show()
                else
                    self.frame.emptyLabel:Hide()
                end
                return
            end
        end
        self.frame.emptyLabel:Hide()

        -- Native Midnight 12.1 CustomAuraContainer path when auras are secret/tainted in combat
        local mode = GetDisplayMode(cfg)
        if not MBF.isPreview and MBF.AuraScanner and MBF.AuraScanner:IsRestricted(self.unit) then
            local okEng = BindEngine(self.unit, true, self._forceRebind)
            self._forceRebind = nil
            if okEng then
                local elemW, elemH, sp = GetEngineGroupDims(cfg, mode)
                local perRow = math_max(1, cfg.perRow or 8)
                local boxW = (mode == "bar") and math_max(140, elemW + 8) or math_max(140, perRow * elemW + math_max(0, perRow - 1) * sp + 8)
                local boxH = (mode == "bar") and math_max(36, elemH * 2 + sp + 8) or (elemH + 8)
                self.frame:SetSize(boxW, boxH)
                return
            end
        end
        self._forceRebind = nil
        BindEngine(nil, false)

        local auras
        if MBF.isPreview then
            auras = GeneratePreviewAuras(self.key, self.unit, self.filter)
        else
            auras = MBF.AuraScanner:GetAuras(self.unit, self.filter)
        end

        if MBF.Filters and not MBF.isPreview then
            auras = MBF.Filters:Apply(auras, cfg)
        end

        if cfg.sortByRemaining and #auras > 1 then
            SortAuras(auras)
        end

        local maxAuras = cfg.maxAuras or 16
        local spacing = cfg.spacing or 4
        local rawDir = cfg.growDirection or "RIGHT"
        local dir = (mode == "bar" and rawDir ~= "UP") and "DOWN" or rawDir
        local perRow = (mode == "bar") and 1 or math_max(1, cfg.perRow or 8)
        local rowTimerPad = (mode == "icon") and 14 or ((mode == "compact") and 3 or 0)

        local count = math_min(#auras, maxAuras)
        local defW, defH = GetEngineGroupDims(cfg, mode)
        local cellW, cellH = defW, defH
        for i = 1, count do
            local entry = auras[i]
            local color = self:ResolveColor(entry, cfg)
            local widget

            if mode == "bar" then
                widget = MBF.Bars:Acquire(self.frame)
                widget.isBarWidget = true
                widget._panelRef = self
                MBF.Bars:Bind(widget, entry, cfg, color)
            else
                widget = MBF.Icons:Acquire(self.frame)
                widget.isBarWidget = false
                widget._panelRef = self
                MBF.Icons:Bind(widget, entry, cfg, mode == "compact", color)
            end

            local w = widget:GetWidth()
            local h = widget:GetHeight()
            cellW, cellH = w, h
            local stepX, stepY = 0, 0
            local pad = 4
            local col = (i - 1) % perRow
            local row = math_floor((i - 1) / perRow)
            local dx = col * (w + spacing)
            local dy = row * (h + spacing + rowTimerPad)
            if dir == "LEFT" then
                stepX = -(dx + pad)
                stepY = -(dy + pad)
            elseif dir == "UP" then
                stepX = dx + pad
                stepY = dy + pad
            else
                stepX = dx + pad
                stepY = -(dy + pad)
            end

            widget:ClearAllPoints()
            if dir == "LEFT" then
                widget:SetPoint("TOPRIGHT", self.frame, "TOPRIGHT", stepX, stepY)
            elseif dir == "UP" then
                widget:SetPoint("BOTTOMLEFT", self.frame, "BOTTOMLEFT", stepX, stepY)
            else
                widget:SetPoint("TOPLEFT", self.frame, "TOPLEFT", stepX, stepY)
            end

            table_insert(self.activeWidgets, widget)
        end

        local cols = math_min(perRow, math_max(1, count))
        local rows = math_max(1, math_floor((math_max(1, count) - 1) / perRow) + 1)
        local boxW = math_max(140, cols * cellW + math_max(0, cols - 1) * spacing + 8)
        local boxH = math_max(36, rows * cellH + math_max(0, rows - 1) * (spacing + rowTimerPad) + 8)
        self.frame:SetSize(boxW, boxH)
    end

    MBF:RegisterCallback("ADDON_READY", panel, function(self)
        -- Pre-warm CustomAuraContainer + all 3 display mode groups out of combat
        if not (InCombatLockdown and InCombatLockdown()) then
            local c = EnsureEngineContainer()
            local cfg = MBF.db and MBF.db.panels and MBF.db.panels[self.key]
            local app = MBF.db and MBF.db.appearance
            if c and cfg and app then
                SyncEngineLayout(c, cfg)
                EnsureEngineGroup(c, cfg, app, "icon")
                EnsureEngineGroup(c, cfg, app, "compact")
                EnsureEngineGroup(c, cfg, app, "bar")
                EnsureEngineGroup(c, cfg, app)
            end
        end
        self:ApplyPositionAndState()
        self:Refresh()
    end)

    -- Прилетает пачками (по одному событию на юнит): склеиваем в одну
    -- перерисовку на кадр, иначе на каждый UNIT_AURA/UNIT_AURA-батч панель
    -- пересобирает все иконки.
    local function ScheduleRefresh(panelObj)
        if panelObj._refreshPending then return end
        panelObj._refreshPending = true
        if C_Timer and C_Timer.After then
            C_Timer.After(0.04, function()
                panelObj._refreshPending = nil
                panelObj:Refresh()
            end)
        else
            panelObj._refreshPending = nil
            panelObj:Refresh()
        end
    end
    panel.ScheduleRefresh = ScheduleRefresh

    MBF:RegisterCallback("AURAS_UPDATED", panel, function(self, updatedUnit)
        if updatedUnit == self.unit and not MBF.isPreview then
            ScheduleRefresh(self)
        end
    end)

    if opts.unit == "target" then
        MBF:RegisterCallback("TARGET_CHANGED", panel, function(self)
            if not MBF.isPreview then
                self._forceRebind = true
                self:Refresh()
            end
        end)
    end

    MBF:RegisterCallback("REFRESH_ALL", panel, function(self)
        self:Refresh()
    end)

    return panel
end
