local _, MDBT = ...

local Theme = MDBT.Theme
local inLane, outLane
local activeNodes = {}
local nodePool = {}
local animFrame
local OnAnimUpdate -- объявляется ниже; SpawnText перевзводит аниматор

local MISS_RU = {
    MISS    = "Промах",
    DODGE   = "Уклонение",
    PARRY   = "Парирование",
    BLOCK   = "Блок",
    RESIST  = "Сопротивление",
    ABSORB  = "Поглощение",
    IMMUNE  = "Невосприимчивость",
    REFLECT = "Отражение",
    DEFLECT = "Отклонение",
    EVADE   = "Уход",
}

local SCHOOL_COLORS = {
    [1]  = { 1.00, 0.88, 0.42 }, -- Physical
    [2]  = { 1.00, 0.92, 0.54 }, -- Holy
    [4]  = { 1.00, 0.44, 0.20 }, -- Fire
    [8]  = { 0.36, 0.94, 0.48 }, -- Nature
    [16] = { 0.42, 0.82, 1.00 }, -- Frost
    [32] = { 0.72, 0.46, 0.98 }, -- Shadow
    [64] = { 0.48, 0.78, 1.00 }, -- Arcane
}

local function FormatNum(n)
    n = math.floor((tonumber(n) or 0) + 0.5)
    if n >= 1000000 then
        return string.format("%.1fM", n / 1000000)
    elseif n >= 1000 then
        local s = tostring(n)
        return s:gsub("(%d)(%d%d%d)$", "%1 %2")
    end
    return tostring(n)
end

local function GetSchoolColor(school, isIncoming, isHeal)
    if isHeal then
        return isIncoming and { 0.24, 0.92, 0.54 } or { 0.42, 0.96, 0.68 }
    end
    if isIncoming then
        return { 0.96, 0.30, 0.34 }
    end
    if school and SCHOOL_COLORS[school] then
        return SCHOOL_COLORS[school]
    end
    return { 1.00, 0.82, 0.38 }
end

local function GetSpellIconSafe(spellId)
    if not spellId then return nil end
    if C_Spell and C_Spell.GetSpellTexture then
        local ok, tex = pcall(C_Spell.GetSpellTexture, spellId)
        if ok and tex then return tex end
    elseif GetSpellTexture then
        local ok, tex = pcall(GetSpellTexture, spellId)
        if ok and tex then return tex end
    elseif GetSpellInfo then
        local ok, _, _, tex = pcall(GetSpellInfo, spellId)
        if ok and tex then return tex end
    end
    return nil
end

local function CreateLaneFrame(name, isIncoming)
    local db = MDBT.InitDB()
    local f = CreateFrame("Frame", name, UIParent, Theme.BACKDROP_TEMPLATE)
    f:SetSize(210, 220)
    local pt = isIncoming and db.inPoint or db.outPoint
    f:SetPoint(pt[1], _G[pt[2]] or UIParent, pt[3], pt[4] or 0, pt[5] or 0)
    f:SetFrameStrata("MEDIUM")
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", function(self)
        local d = MDBT.InitDB()
        if not d.locked and not (InCombatLockdown and InCombatLockdown()) then
            self._dragging = true
            self:StartMoving()
        end
    end)
    f:SetScript("OnDragStop", function(self)
        if not self._dragging then return end
        self._dragging = false
        self:StopMovingOrSizing()
        local p, _, rp, x, y = self:GetPoint()
        if type(p) == "string" and type(rp) == "string" then
            local d = MDBT.InitDB()
            local saved = { p, "UIParent", rp, math.floor((x or 0) + 0.5), math.floor((y or 0) + 0.5) }
            if isIncoming then d.inPoint = saved else d.outPoint = saved end
        end
    end)

    local lbl = f:CreateFontString(nil, "OVERLAY")
    Theme.ApplyFont(lbl, "bold", 11)
    lbl:SetPoint("CENTER", 0, 0)
    lbl:SetText(isIncoming and "ПОЛУЧАЕМЫЙ УРОН\n(слева от цели)" or "НАНОСИМЫЙ УРОН\n(справа от цели)")
    lbl:SetTextColor(0.96, 0.86, 0.72, 0.95)
    f._anchorLbl = lbl
    f._isIncoming = isIncoming
    return f
end

local function AcquireNode(parent)
    local node = table.remove(nodePool)
    if not node then
        node = CreateFrame("Frame", nil, parent)
        node:SetSize(220, 28)

        local icon = node:CreateTexture(nil, "ARTWORK")
        icon:SetSize(18, 18)
        if icon.SetTexCoord then icon:SetTexCoord(0.08, 0.92, 0.08, 0.92) end
        node.icon = icon

        local text = node:CreateFontString(nil, "OVERLAY")
        Theme.ApplyFont(text, "bold", 18, "OUTLINE")
        node.text = text
    else
        node:SetParent(parent)
    end
    node:SetAlpha(1)
    node:Show()
    return node
end

local function ReleaseNode(idx)
    local node = table.remove(activeNodes, idx)
    if not node then return end
    node:Hide()
    node:ClearAllPoints()
    table.insert(nodePool, node)
end

local function SpawnText(isIncoming, msg, color, isCrit, iconTex)
    local db = MDBT.InitDB()
    if db.enabled == false then return end
    if not inLane or not outLane then MDBT.InitCombatText() end

    local lane = isIncoming and inLane or outLane
    if not lane then return end

    local node = AcquireNode(lane)
    local baseSz = db.fontSize or 18
    local sz = isCrit and math.floor(baseSz * (db.critScale or 1.35) + 0.5) or baseSz
    Theme.ApplyFont(node.text, "bold", sz, isCrit and "THICKOUTLINE" or "OUTLINE")
    node.text:SetText(msg)
    node.text:SetTextColor(color[1], color[2], color[3], 1)

    if db.showIcons ~= false and iconTex then
        local icoSz = math.max(14, math.floor(sz * 0.95))
        node.icon:SetSize(icoSz, icoSz)
        node.icon:SetTexture(iconTex)
        node.icon:Show()
        node.icon:ClearAllPoints()
        node.text:ClearAllPoints()
        if isIncoming then
            node.text:SetPoint("RIGHT", node, "RIGHT", 0, 0)
            node.icon:SetPoint("RIGHT", node.text, "LEFT", -5, 0)
        else
            node.icon:SetPoint("LEFT", node, "LEFT", 0, 0)
            node.text:SetPoint("LEFT", node.icon, "RIGHT", 5, 0)
        end
    else
        node.icon:Hide()
        node.text:ClearAllPoints()
        node.text:SetPoint(isIncoming and "RIGHT" or "LEFT", node, isIncoming and "RIGHT" or "LEFT", 0, 0)
    end

    -- Adaptive node size based on actual rendered text & icon dimensions
    local textW = (node.text.GetStringWidth and node.text:GetStringWidth()) or (#tostring(msg or "") * sz * 0.55)
    local textH = (node.text.GetStringHeight and node.text:GetStringHeight()) or sz
    local icoW = (db.showIcons ~= false and iconTex) and (math.max(14, math.floor(sz * 0.95)) + 6) or 0
    local nodeW = math.max(180, math.ceil(textW + icoW + 14))
    local nodeH = math.max(24, math.ceil(textH + 6))
    node:SetSize(nodeW, nodeH)

    -- Anti-overlap: push existing active nodes in the same lane upward if too close
    local startY = -70
    local minGap = nodeH + 4
    for _, existing in ipairs(activeNodes) do
        if existing._lane == lane and existing._y < (startY + minGap) then
            existing._y = existing._y + minGap
        end
    end

    -- Subtle horizontal stagger for rapid multi-hits
    lane._stagger = ((lane._stagger or 0) + 1) % 3
    local xOff = (lane._stagger - 1) * (isIncoming and -10 or 10)
    node._lane = lane
    node._xOff = xOff
    node._y = startY
    node._age = 0
    node._duration = db.duration or 1.65
    if animFrame and not animFrame:IsShown() then
        animFrame:Show()
        animFrame:SetScript("OnUpdate", OnAnimUpdate)
    end
    node._speed = 74 * (db.scrollSpeed or 1.0)
    node._maxAlpha = db.alpha or 0.96
    node:ClearAllPoints()
    node:SetPoint("CENTER", lane, "CENTER", xOff, node._y)
    table.insert(activeNodes, node)
end

function OnAnimUpdate(_, elapsed)
    local dt = math.min(0.05, elapsed or 0.016)
    for i = #activeNodes, 1, -1 do
        local node = activeNodes[i]
        node._age = node._age + dt
        if node._age >= node._duration then
            ReleaseNode(i)
        else
            node._y = node._y + node._speed * dt
            local p = node._age / node._duration
            local a = node._maxAlpha
            if p > 0.65 then
                a = node._maxAlpha * math.max(0, 1 - (p - 0.65) / 0.35)
            end
            node:SetAlpha(a)
            node:ClearAllPoints()
            node:SetPoint("CENTER", node._lane, "CENTER", node._xOff, node._y)
        end
    end
    -- В простое не крутим OnUpdate: без узлов работа прерывается и
    -- перезапускается из SpawnText().
    if #activeNodes == 0 and animFrame then
        animFrame:Hide()
        animFrame:SetScript("OnUpdate", nil)
    end
end

function MDBT.RefreshLanes()
    if not inLane or not outLane then return end
    local db = MDBT.InitDB()
    local preset = (Theme.PRESETS and Theme.PRESETS[db.themePreset or "feral_cat"]) or Theme.PRESETS.feral_cat
    local edge = preset.edge

    -- Фолбэк-таблицы: если в БД лежит битая точка якоря (nil/не таблица),
    -- SetPoint упадёт на nil и полосы боевого текста исчезнут совсем.
    local inP = (type(db.inPoint) == "table" and type(db.inPoint[1]) == "string") and db.inPoint or MDBT.DEFAULTS.inPoint
    local outP = (type(db.outPoint) == "table" and type(db.outPoint[1]) == "string") and db.outPoint or MDBT.DEFAULTS.outPoint
    inLane:ClearAllPoints()
    inLane:SetPoint(inP[1], _G[inP[2]] or UIParent, inP[3] or inP[1], inP[4] or 0, inP[5] or 0)
    outLane:ClearAllPoints()
    outLane:SetPoint(outP[1], _G[outP[2]] or UIParent, outP[3] or outP[1], outP[4] or 0, outP[5] or 0)

    for _, lane in ipairs({ inLane, outLane }) do
        if db.locked then
            lane:EnableMouse(false)
            if lane.SetBackdrop then lane:SetBackdrop(nil) end
            lane._anchorLbl:Hide()
        else
            lane:EnableMouse(true)
            Theme.ApplyBackdrop(lane, 0.05, 0.07, 0.10, 0.68, edge[1], edge[2], edge[3], 0.85, 1)
            lane._anchorLbl:SetTextColor(preset.accent[1], preset.accent[2], preset.accent[3], 1)
            lane._anchorLbl:Show()
        end
    end
end

local lastPlayerSpellIcon = nil
local lastPlayerSpellTime = 0

local function IsSecretVal(v)
    return _G.issecretvalue and _G.issecretvalue(v) or false
end

function MDBT.OnSpellcastSucceeded(unit, _, spellId)
    if IsSecretVal(unit) or unit ~= "player" then return end
    if spellId and not IsSecretVal(spellId) then
        local tex = GetSpellIconSafe(spellId)
        if tex then
            lastPlayerSpellIcon = tex
            lastPlayerSpellTime = GetTime and GetTime() or 0
        end
    end
end

function MDBT.OnUnitCombat(unitTarget, action, descriptor, damage, damageType)
    local db = MDBT.InitDB()
    if db.enabled == false then return end
    if IsSecretVal(unitTarget) then return end
    if unitTarget ~= "player" and unitTarget ~= "target" then return end

    local isIncoming = (unitTarget == "player")
    local act = (not IsSecretVal(action)) and tostring(action or "") or ""
    local desc = (not IsSecretVal(descriptor)) and tostring(descriptor or "") or ""
    local dmg = (not IsSecretVal(damage)) and tonumber(damage) or 0
    local school = (not IsSecretVal(damageType)) and tonumber(damageType) or 1
    local isCrit = (desc == "CRITICAL")

    local iconTex = nil
    if not isIncoming and lastPlayerSpellIcon and ((GetTime and GetTime() or 0) - lastPlayerSpellTime) <= 1.5 then
        iconTex = lastPlayerSpellIcon
    end

    if act == "WOUND" or act == "ENVIRONMENTAL" then
        if dmg > 0 then
            local col = GetSchoolColor(school, isIncoming, false)
            local txt = (isIncoming and "-" or "") .. FormatNum(dmg) .. (isCrit and "!" or "")
            SpawnText(isIncoming, txt, col, isCrit, iconTex)
        end
    elseif act == "HEAL" and db.showHealing ~= false then
        if dmg > 0 then
            local col = GetSchoolColor(school, isIncoming, true)
            local txt = "+" .. FormatNum(dmg) .. (isCrit and "!" or "")
            SpawnText(isIncoming, txt, col, isCrit, iconTex)
        end
    elseif act ~= "" and db.showMisses ~= false then
        local label = MISS_RU[act]
        if label then
            SpawnText(isIncoming, label, { 0.72, 0.78, 0.88 }, false, iconTex)
        end
    end
end

function MDBT.OnCombatLogEvent(...)
    local db = MDBT.InitDB()
    if db.enabled == false then return end

    local _, subevent, _, srcGUID, _, _, _, dstGUID, _, _, _, arg12, arg13, arg14, arg15, arg16, arg17, arg18
    if CombatLogGetCurrentEventInfo then
        _, subevent, _, srcGUID, _, _, _, dstGUID, _, _, _, arg12, arg13, arg14, arg15, arg16, arg17, arg18 = CombatLogGetCurrentEventInfo()
    else
        _, subevent, _, srcGUID, _, _, _, dstGUID, _, _, _, arg12, arg13, arg14, arg15, arg16, arg17, arg18 = ...
    end
    if not subevent then return end

    local pGUID = UnitGUID and UnitGUID("player")
    local petGUID = UnitGUID and UnitGUID("pet")
    local isIncoming = (dstGUID == pGUID)
    local isOutgoing = (not isIncoming) and (srcGUID == pGUID or (petGUID and srcGUID == petGUID))
    if not isIncoming and not isOutgoing then return end

    if subevent == "SWING_DAMAGE" then
        local amt, _, school, _, _, _, crit = arg12, arg13, arg14, arg15, arg16, arg17, arg18
        if amt and amt > 0 then
            local col = GetSchoolColor(school or 1, isIncoming, false)
            local txt = (isIncoming and "-" or "") .. FormatNum(amt) .. (crit and "!" or "")
            SpawnText(isIncoming, txt, col, crit, nil)
        end
    elseif subevent == "RANGE_DAMAGE" or subevent == "SPELL_DAMAGE" or subevent == "SPELL_PERIODIC_DAMAGE" then
        if subevent == "SPELL_PERIODIC_DAMAGE" and db.showDots == false then return end
        local spellId, spellName, school, amt, _, _, _, _, _, crit = arg12, arg13, arg14, arg15, arg16, arg17, arg18, nil, nil, nil
        -- In CLEU, critical is arg21 for SPELL_DAMAGE; extract safely via select if needed
        local cCrit = crit
        if CombatLogGetCurrentEventInfo then
            cCrit = select(21, CombatLogGetCurrentEventInfo())
        else
            cCrit = select(21, ...)
        end
        if amt and amt > 0 then
            local col = GetSchoolColor(school or 1, isIncoming, false)
            local prefix = (db.showSpellName and spellName) and (spellName .. " ") or ""
            local txt = prefix .. (isIncoming and "-" or "") .. FormatNum(amt) .. (cCrit and "!" or "")
            SpawnText(isIncoming, txt, col, cCrit, GetSpellIconSafe(spellId))
        end
    elseif (subevent == "SPELL_HEAL" or subevent == "SPELL_PERIODIC_HEAL") and db.showHealing ~= false then
        local spellId, spellName, school, amt, overhealing, _, crit = arg12, arg13, arg14, arg15, arg16, arg17, arg18
        local eff = (amt or 0) - (overhealing or 0)
        if eff > 0 then
            local col = GetSchoolColor(school or 8, isIncoming, true)
            local prefix = (db.showSpellName and spellName) and (spellName .. " ") or ""
            local txt = prefix .. "+" .. FormatNum(eff) .. (crit and "!" or "")
            SpawnText(isIncoming, txt, col, crit, GetSpellIconSafe(spellId))
        end
    elseif (subevent == "SWING_MISSED" or subevent == "RANGE_MISSED" or subevent == "SPELL_MISSED") and db.showMisses ~= false then
        local missType = (subevent == "SWING_MISSED") and arg12 or arg15
        local spellId = (subevent ~= "SWING_MISSED") and arg12 or nil
        local label = MISS_RU[tostring(missType or "")] or tostring(missType or "Промах")
        SpawnText(isIncoming, label, { 0.72, 0.78, 0.88 }, false, GetSpellIconSafe(spellId))
    end
end

function MDBT.RunTest()
    if not inLane or not outLane then MDBT.InitCombatText() end
    -- Incoming (left)
    SpawnText(true, "-1 240", { 0.96, 0.30, 0.34 }, false, "Interface\\Icons\\Ability_Warrior_SavageBlow")
    SpawnText(true, "+980", { 0.24, 0.92, 0.54 }, false, "Interface\\Icons\\Spell_Nature_Rejuvenation")
    SpawnText(true, "-3 420!", { 0.96, 0.28, 0.32 }, true, "Interface\\Icons\\Spell_Shadow_ShadowBolt")
    -- Outgoing (right)
    SpawnText(false, "1 850", { 1.00, 0.88, 0.42 }, false, "Interface\\Icons\\Ability_Druid_Rake")
    SpawnText(false, "4 690!", { 1.00, 0.72, 0.26 }, true, "Interface\\Icons\\Ability_Druid_FerociousBite")
    SpawnText(false, "820", { 0.36, 0.94, 0.48 }, false, "Interface\\Icons\\Spell_Nature_StarFall")
end

function MDBT.InitCombatText()
    if not inLane then
        inLane = CreateLaneFrame("MyDruidBattleTextIncoming", true)
        MDBT.inLane = inLane
    end
    if not outLane then
        outLane = CreateLaneFrame("MyDruidBattleTextOutgoing", false)
        MDBT.outLane = outLane
    end
    if not animFrame then
        animFrame = CreateFrame("Frame", nil, UIParent)
        animFrame:SetScript("OnUpdate", OnAnimUpdate)
    end
    MDBT.RefreshLanes()
end
