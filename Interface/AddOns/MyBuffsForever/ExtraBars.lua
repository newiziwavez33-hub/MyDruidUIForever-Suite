local _, MBF = ...

local Utils = MBF.Utils
local Theme = MBF.Theme
local ExtraBars = {}
MBF.ExtraBars = ExtraBars

local TEX_WHITE = (Theme and Theme.TEX_WHITE) or "Interface\\Buttons\\WHITE8X8"
local BACKDROP_TEMPLATE = Theme and Theme.BACKDROP_TEMPLATE

local BAG_BTN_NAMES = {
    "MainMenuBarBackpackButton",
    "CharacterBag0Slot",
    "CharacterBag1Slot",
    "CharacterBag2Slot",
    "CharacterBag3Slot",
    "CharacterReagentBag0Slot",
    "BagBarExpandToggle",
    "KeyRingButton",
}

local MICRO_BTN_NAMES = {
    "CharacterMicroButton",
    "ProfessionMicroButton",
    "PlayerSpellsMicroButton",
    "SpellbookMicroButton",
    "TalentMicroButton",
    "AchievementMicroButton",
    "QuestLogMicroButton",
    "GuildMicroButton",
    "LFDMicroButton",
    "CollectionsMicroButton",
    "EJMicroButton",
    "StoreMicroButton",
    "MainMenuMicroButton",
    "SocialsMicroButton",
    "PVPMicroButton",
    "LegacyMicroButton",
    "HousingMicroButton",
}

local MICRO_DECO_KEYS = {
    "Background", "PushedBackground", "FlashBorder",
    "Shadow", "PushedShadow", "Border", "Backdrop", "IconBorder", "SlotBackground",
}

local FV_BAG_ATLAS_HINTS = { "actionbar-frame", "iconframe-background", "iconframe" }

local STANDING_COLORS = {
    [1] = { 0.80, 0.16, 0.16 },
    [2] = { 0.90, 0.24, 0.20 },
    [3] = { 0.90, 0.44, 0.18 },
    [4] = { 0.90, 0.72, 0.20 },
    [5] = { 0.22, 0.78, 0.34 },
    [6] = { 0.16, 0.76, 0.56 },
    [7] = { 0.18, 0.64, 0.94 },
    [8] = { 0.68, 0.40, 0.98 },
}

local STANDING_RU = {
    [1] = "Ненависть", [2] = "Враждебность", [3] = "Неприязнь", [4] = "Равнодушие",
    [5] = "Дружелюбие", [6] = "Уважение", [7] = "Почтение", [8] = "Превознесение",
}

local bagsHolder, microHolder, xpFrame
local driverFrame
local suppressedBlizzXP = {}
local pendingLayout = false
local microHooked = false
local bagsFaded = false

local function SafeNum(v)
    if v == nil or Utils.IsSecret(v) or type(v) ~= "number" then return nil end
    return v
end

local function SafeStr(v)
    if v == nil or Utils.IsSecret(v) or type(v) ~= "string" then return nil end
    return v
end

local function SafeBool(v)
    if v == nil or Utils.IsSecret(v) or type(v) ~= "boolean" then return nil end
    return v
end

local function EnsureCfg()
    if not MBF.db then return nil end
    if type(MBF.db.extraBars) ~= "table" then
        MBF.db.extraBars = Utils.DeepCopy(MBF.DEFAULTS.extraBars)
    end
    for k, v in pairs(MBF.DEFAULTS.extraBars) do
        if MBF.db.extraBars[k] == nil then
            MBF.db.extraBars[k] = v
        end
    end
    return MBF.db.extraBars
end

local function ResolveThemeColors()
    local app = MBF.db and MBF.db.appearance
    local bCol = (app and app.borderColor) or { r = 0.863, g = 0.655, b = 0.498, a = 1.0 }
    local bgCol = (app and app.bgColor) or { r = 0.042, g = 0.054, b = 0.082, a = 0.94 }
    local edge = { bCol.r or 0.863, bCol.g or 0.655, bCol.b or 0.498, math.max(0.88, bCol.a or 1.0) }
    local fill = { bgCol.r or 0.042, bgCol.g or 0.054, bgCol.b or 0.082, math.max(0.92, bgCol.a or 0.94) }
    return edge, fill
end

local function ApplySavedPoint(frame, pointKey, defaultPt)
    if not frame then return end
    local cfg = EnsureCfg()
    local pt = (cfg and type(cfg[pointKey]) == "table" and type(cfg[pointKey][1]) == "string") and cfg[pointKey] or defaultPt
    frame:ClearAllPoints()
    frame:SetPoint(pt[1], _G[pt[2]] or UIParent, pt[3], SafeNum(pt[4]) or 0, SafeNum(pt[5]) or 0)
end

local DRUID_BAR_LEFT  = "Interface\\AddOns\\MyBuffsForever\\Media\\UI\\druid_bar_left.tga"
local DRUID_BAR_MID   = "Interface\\AddOns\\MyBuffsForever\\Media\\UI\\druid_bar_mid.tga"
local DRUID_BAR_RIGHT = "Interface\\AddOns\\MyBuffsForever\\Media\\UI\\druid_bar_right.tga"

local function ApplyHolderChrome(f, edge, fill)
    if not f then return end
    if f.SetBackdrop then
        f:SetBackdrop({
            bgFile   = TEX_WHITE,
            edgeFile = TEX_WHITE,
            tile = false, edgeSize = 1,
            insets = { left = 1, right = 1, top = 1, bottom = 1 },
        })
        f:SetBackdropColor(0.031, 0.039, 0.063, 0.95)
        f:SetBackdropBorderColor(edge[1], edge[2], edge[3], edge[4] or 0.94)
    end
    if f._mbfWell then
        if f._mbfWell.SetColorTexture then
            f._mbfWell:SetColorTexture(fill[1], fill[2], fill[3], 0.42)
        elseif f._mbfWell.SetVertexColor then
            f._mbfWell:SetVertexColor(fill[1], fill[2], fill[3], 0.42)
        end
    end
    if f.glint then
        if f.glint.SetColorTexture then
            f.glint:SetColorTexture(edge[1], edge[2], edge[3], 0.36)
        elseif f.glint.SetVertexColor then
            f.glint:SetVertexColor(edge[1], edge[2], edge[3], 0.36)
        end
    end
    if f._druidLeft and f._druidMid and f._druidRight then
        local r = 0.72 + edge[1] * 0.28
        local g = 0.72 + edge[2] * 0.28
        local b = 0.72 + edge[3] * 0.28
        f._druidLeft:SetVertexColor(r, g, b, 0.98)
        f._druidMid:SetVertexColor(r, g, b, 0.98)
        f._druidRight:SetVertexColor(r, g, b, 0.98)
        local h = (f.GetHeight and f:GetHeight()) or 42
        local capW = math.max(36, math.floor(h * 0.95))
        f._druidLeft:SetWidth(capW)
        f._druidRight:SetWidth(capW)
    end
    if f.grip and f.grip.SetBackdropBorderColor then
        f.grip:SetBackdropBorderColor(edge[1], edge[2], edge[3], 0.94)
    end
    if f.gripTxt and f.gripTxt.SetTextColor then
        f.gripTxt:SetTextColor(edge[1], edge[2], edge[3], 1.0)
    end
end

local function SetupDragBehavior(frame, pointKey, defaultPt, labelText)
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")

    frame._pointKey = pointKey
    frame._defaultPt = defaultPt
    frame._savePos = function(self)
        local cfg = EnsureCfg()
        if not cfg then return end
        if self.GetCenter and UIParent and UIParent.GetCenter then
            local okC, cx, cy = pcall(self.GetCenter, self)
            local okU, ux, uy = pcall(UIParent.GetCenter, UIParent)
            cx, cy = okC and SafeNum(cx), okC and SafeNum(cy)
            ux, uy = okU and SafeNum(ux), okU and SafeNum(uy)
            if cx and cy and ux and uy then
                cfg[self._pointKey] = { "CENTER", "UIParent", "CENTER", math.floor((cx - ux) + 0.5), math.floor((cy - uy) + 0.5) }
                return
            end
        end
        local p, _, rp, x, y = self:GetPoint()
        local sx, sy = SafeNum(x), SafeNum(y)
        if type(p) == "string" and type(rp) == "string" and sx and sy then
            cfg[self._pointKey] = { p, "UIParent", rp, sx, sy }
        end
    end

    local well = frame:CreateTexture(nil, "BACKGROUND")
    well:SetPoint("TOPLEFT", 1, -1)
    well:SetPoint("BOTTOMRIGHT", -1, 1)
    frame._mbfWell = well

    local dLeft = frame:CreateTexture(nil, "BORDER")
    dLeft:SetPoint("TOPLEFT", frame, "TOPLEFT", -22, 10)
    dLeft:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", -22, -10)
    dLeft:SetWidth(48)
    dLeft:SetTexture(DRUID_BAR_LEFT)
    frame._druidLeft = dLeft

    local dRight = frame:CreateTexture(nil, "BORDER")
    dRight:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 22, 10)
    dRight:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 22, -10)
    dRight:SetWidth(48)
    dRight:SetTexture(DRUID_BAR_RIGHT)
    frame._druidRight = dRight

    local dMid = frame:CreateTexture(nil, "BORDER")
    dMid:SetPoint("TOPLEFT", dLeft, "TOPRIGHT", 0, 0)
    dMid:SetPoint("BOTTOMRIGHT", dRight, "BOTTOMLEFT", 0, 0)
    dMid:SetTexture(DRUID_BAR_MID)
    frame._druidMid = dMid

    local glint = frame:CreateTexture(nil, "OVERLAY")
    glint:SetPoint("TOPLEFT", frame, "TOPLEFT", 1, -1)
    glint:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -1, -1)
    glint:SetHeight(1)
    frame.glint = glint

    if labelText then
        local grip = CreateFrame("Frame", nil, frame, BACKDROP_TEMPLATE)
        grip:SetSize(74, 15)
        grip:SetPoint("BOTTOMLEFT", frame, "TOPLEFT", 2, 2)
        if grip.SetFrameLevel and frame.GetFrameLevel then
            grip:SetFrameLevel((frame:GetFrameLevel() or 5) + 4)
        end
        if grip.SetBackdrop then
            grip:SetBackdrop({
                bgFile   = TEX_WHITE,
                edgeFile = TEX_WHITE,
                tile = false, edgeSize = 1,
                insets = { left = 1, right = 1, top = 1, bottom = 1 },
            })
            grip:SetBackdropColor(0.04, 0.05, 0.08, 0.96)
            grip:SetBackdropBorderColor(0.86, 0.66, 0.44, 0.94)
        end
        grip:EnableMouse(true)
        grip:RegisterForDrag("LeftButton")
        grip:SetScript("OnDragStart", function()
            local cfg = EnsureCfg()
            if (cfg and cfg.locked == true) or (InCombatLockdown and InCombatLockdown()) then return end
            frame._mbfDragging = true
            if frame.StartMoving then frame:StartMoving() end
        end)
        grip:SetScript("OnDragStop", function()
            if not frame._mbfDragging then return end
            frame._mbfDragging = false
            if frame.StopMovingOrSizing then frame:StopMovingOrSizing() end
            if frame._savePos then frame:_savePos() end
        end)
        local gripTxt = grip:CreateFontString(nil, "OVERLAY")
        Theme.ApplyFont(gripTxt, "bold", 9)
        gripTxt:SetPoint("CENTER", 0, 0)
        gripTxt:SetText(labelText)
        frame.grip = grip
        frame.gripTxt = gripTxt
    end

    frame:SetScript("OnDragStart", function(self)
        local cfg = EnsureCfg()
        if (cfg and cfg.locked == true) or (InCombatLockdown and InCombatLockdown()) then return end
        self._mbfDragging = true
        if self.StartMoving then self:StartMoving() end
    end)
    frame:SetScript("OnDragStop", function(self)
        if not self._mbfDragging then return end
        self._mbfDragging = false
        if self.StopMovingOrSizing then self:StopMovingOrSizing() end
        self:_savePos()
    end)
end

local function SyncLockVisuals(frame, unlocked)
    if not frame or not frame.grip then return end
    if unlocked then
        frame.grip:Show()
    else
        frame.grip:Hide()
    end
end

-- Unified obsidian + theme-trimmed button plate for both Bag and Micro buttons
local function TrimButtonTexture(tex, box, inset)
    if not tex then return end
    if tex.SetDrawLayer then pcall(tex.SetDrawLayer, tex, "ARTWORK") end
    if tex.SetTexCoord then pcall(tex.SetTexCoord, tex, 0.08, 0.92, 0.08, 0.92) end
    if tex.ClearAllPoints and box then
        pcall(tex.ClearAllPoints, tex)
        pcall(tex.SetPoint, tex, "TOPLEFT", box, "TOPLEFT", inset, -inset)
        pcall(tex.SetPoint, tex, "BOTTOMRIGHT", box, "BOTTOMRIGHT", -inset, inset)
    end
end

local function SkinSlotButton(btn, edge, fill, opts)
    if not btn or (btn.IsForbidden and btn:IsForbidden()) then return end
    opts = opts or {}
    local pad = opts.pad or 0
    local iconInset = opts.iconInset or 2

    if not btn._mbfSlotFrame and CreateFrame then
        local box = CreateFrame("Frame", nil, btn, BACKDROP_TEMPLATE)
        box:SetPoint("TOPLEFT", btn, "TOPLEFT", pad, -pad)
        box:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -pad, pad)
        if box.EnableMouse then box:EnableMouse(false) end
        if box.SetFrameLevel and btn.GetFrameLevel then
            box:SetFrameLevel((btn:GetFrameLevel() or 2) + 3)
        end
        if box.SetBackdrop then
            box:SetBackdrop({
                bgFile = nil,
                edgeFile = TEX_WHITE,
                tile = false, edgeSize = 1,
                insets = { left = 0, right = 0, top = 0, bottom = 0 },
            })
        end
        btn._mbfSlotFrame = box

        local bg = btn:CreateTexture(nil, "BACKGROUND", nil, -8)
        bg._mbfOwned = true
        bg:SetPoint("TOPLEFT", box, "TOPLEFT", 1, -1)
        bg:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", -1, 1)
        btn._mbfSlotBg = bg

        local gloss = box:CreateTexture(nil, "OVERLAY")
        gloss._mbfOwned = true
        gloss:SetPoint("TOPLEFT", box, "TOPLEFT", 1, -1)
        gloss:SetPoint("TOPRIGHT", box, "TOPRIGHT", -1, -1)
        gloss:SetHeight(1)
        gloss:SetTexture(TEX_WHITE)
        gloss:SetVertexColor(1, 1, 1, 0.18)
        btn._mbfSlotGloss = gloss

        local hl = btn.GetHighlightTexture and btn:GetHighlightTexture()
        if hl and hl.SetColorTexture then
            pcall(hl.SetColorTexture, hl, edge[1], edge[2], edge[3], 0.20)
            if hl.SetTexCoord then pcall(hl.SetTexCoord, hl, 0, 1, 0, 1) end
            if hl.ClearAllPoints then
                pcall(hl.ClearAllPoints, hl)
                pcall(hl.SetPoint, hl, "TOPLEFT", box, "TOPLEFT", 1, -1)
                pcall(hl.SetPoint, hl, "BOTTOMRIGHT", box, "BOTTOMRIGHT", -1, 1)
            end
        end
    end

    local box = btn._mbfSlotFrame
    if box and box.SetBackdropBorderColor then
        box:SetBackdropBorderColor(edge[1], edge[2], edge[3], edge[4] or 0.94)
    end
    if btn._mbfSlotBg then
        if btn._mbfSlotBg.SetColorTexture then
            btn._mbfSlotBg:SetColorTexture(fill[1], fill[2], fill[3], fill[4] or 0.94)
        elseif btn._mbfSlotBg.SetTexture then
            btn._mbfSlotBg:SetTexture(TEX_WHITE)
            if btn._mbfSlotBg.SetVertexColor then
                btn._mbfSlotBg:SetVertexColor(fill[1], fill[2], fill[3], fill[4] or 0.94)
            end
        end
    end

    for _, k in ipairs(MICRO_DECO_KEYS) do
        local r = btn[k]
        if (type(r) == "table" or type(r) == "userdata") and not r._mbfOwned and r.SetAlpha then
            pcall(r.SetAlpha, r, 0)
        end
    end

    local nt = (btn.GetNormalTexture and btn:GetNormalTexture()) or ((type(btn.NormalTexture) == "table" or type(btn.NormalTexture) == "userdata") and btn.NormalTexture or nil)
    local pt = (btn.GetPushedTexture and btn:GetPushedTexture()) or ((type(btn.PushedTexture) == "table" or type(btn.PushedTexture) == "userdata") and btn.PushedTexture or nil)
    local dt = (btn.GetDisabledTexture and btn:GetDisabledTexture()) or ((type(btn.DisabledTexture) == "table" or type(btn.DisabledTexture) == "userdata") and btn.DisabledTexture or nil)
    local icon = (type(btn.icon) == "table" or type(btn.icon) == "userdata") and btn.icon
        or ((type(btn.Icon) == "table" or type(btn.Icon) == "userdata") and btn.Icon)
        or (btn.GetName and btn:GetName() and _G[btn:GetName() .. "IconTexture"])
    local portrait = (type(btn.Portrait) == "table" or type(btn.Portrait) == "userdata") and btn.Portrait or nil

    if opts.isBag then
        local isKeyRing = (btn == _G.KeyRingButton)
        if isKeyRing and not (icon and icon.GetTexture and icon:GetTexture()) then
            icon = nt
        end
        if icon then
            TrimButtonTexture(icon, box, iconInset)
        end
        if nt and nt ~= icon and nt.SetAlpha then
            pcall(nt.SetAlpha, nt, 0)
        end
    else
        if nt then TrimButtonTexture(nt, box, iconInset) end
        if pt then TrimButtonTexture(pt, box, iconInset) end
        if dt then TrimButtonTexture(dt, box, iconInset) end
        if portrait then TrimButtonTexture(portrait, box, iconInset) end
    end

    if btn.GetRegions then
        local regs = { btn:GetRegions() }
        for i = 1, #regs do
            local r = regs[i]
            if (type(r) == "table" or type(r) == "userdata") and not r._mbfOwned and r.GetObjectType then
                local kind = r:GetObjectType()
                if kind == "MaskTexture" then
                    if icon and icon.RemoveMaskTexture then pcall(icon.RemoveMaskTexture, icon, r) end
                    if nt and nt ~= icon and nt.RemoveMaskTexture then pcall(nt.RemoveMaskTexture, nt, r) end
                    if pt and pt.RemoveMaskTexture then pcall(pt.RemoveMaskTexture, pt, r) end
                    if dt and dt.RemoveMaskTexture then pcall(dt.RemoveMaskTexture, dt, r) end
                    if portrait and portrait.RemoveMaskTexture then pcall(portrait.RemoveMaskTexture, portrait, r) end
                elseif opts.isBag and kind == "Texture" and r ~= icon and r ~= btn._mbfSlotBg and r ~= btn._mbfSlotGloss then
                    local atl = r.GetAtlas and r:GetAtlas()
                    local atlStr = atl and SafeStr(atl)
                    if atlStr then
                        local low = atlStr:lower()
                        if low:find("iconframe", 1, true) or low:find("bag-border", 1, true) or low:find("slot", 1, true) then
                            if r.SetAlpha then pcall(r.SetAlpha, r, 0) end
                        end
                    end
                end
            end
        end
    end
end

-- ============================================================================
-- 1. Панель сумок (BagsBar)
-- ============================================================================
local function IsReagentBagEmpty()
    local rb = _G.CharacterReagentBag0Slot
    if not rb then return false end
    if C_Container and C_Container.GetContainerNumSlots then
        local okS, nSlots = pcall(C_Container.GetContainerNumSlots, 5)
        if okS and SafeNum(nSlots) and SafeNum(nSlots) > 0 then
            return false
        end
    end
    if rb.GetID and GetInventoryItemID then
        local okId, invId = pcall(rb.GetID, rb)
        if okId and SafeNum(invId) and SafeNum(invId) > 0 then
            local okItem, itemId = pcall(GetInventoryItemID, "player", invId)
            if okItem and itemId then
                return false
            end
        end
    end
    return true
end

local function FadeBlizzBagsChrome()
    local bar = _G.BagsBar
    if not bar or bagsFaded then return end
    bagsFaded = true
    if bar.GetRegions then
        local regs = { bar:GetRegions() }
        for i = 1, #regs do
            local r = regs[i]
            local atl = r and r.GetAtlas and r:GetAtlas()
            local atlStr = atl and SafeStr(atl)
            if atlStr then
                local low = atlStr:lower()
                for j = 1, #FV_BAG_ATLAS_HINTS do
                    if low:find(FV_BAG_ATLAS_HINTS[j], 1, true) and r.SetAlpha then
                        pcall(r.SetAlpha, r, 0)
                        break
                    end
                end
            end
        end
    end
end

local function SyncBagsBar()
    local cfg = EnsureCfg()
    if not cfg then return end
    local edge, fill = ResolveThemeColors()
    local blizzBags = _G.BagsBar
    local enabled = (MBF.db.general.enabled ~= false) and (cfg.enabled ~= false) and (cfg.showBags ~= false)

    if not blizzBags then
        if bagsHolder then bagsHolder:Hide() end
        return
    end

    if not bagsHolder then
        bagsHolder = CreateFrame("Frame", "MyBuffsForeverBagsHolder", UIParent, BACKDROP_TEMPLATE)
        bagsHolder:SetSize(208, 44)
        bagsHolder:SetFrameStrata("LOW")
        SetupDragBehavior(bagsHolder, "bagsPoint", { "BOTTOMRIGHT", "UIParent", "BOTTOMRIGHT", -14, 14 }, ":: " .. (MBF.L.EXTRABARS_GRIP_BAGS or "Сумки"))
        ApplySavedPoint(bagsHolder, "bagsPoint", bagsHolder._defaultPt)
    end

    ApplyHolderChrome(bagsHolder, edge, fill)
    SyncLockVisuals(bagsHolder, cfg.locked ~= true)

    if not enabled then
        bagsHolder:Hide()
        if blizzBags._mbfOrigPt and not (InCombatLockdown and InCombatLockdown()) then
            local op = blizzBags._mbfOrigPt
            blizzBags:ClearAllPoints()
            blizzBags:SetPoint(op[1], op[2] or UIParent, op[3], op[4] or 0, op[5] or 0)
        end
        return
    end

    if InCombatLockdown and InCombatLockdown() then
        pendingLayout = true
        return
    end

    if not blizzBags._mbfOrigPt and blizzBags.GetPoint then
        local okP, p, rel, rp, x, y = pcall(blizzBags.GetPoint, blizzBags, 1)
        if okP and type(p) == "string" then
            blizzBags._mbfOrigPt = { p, rel, rp, SafeNum(x) or 0, SafeNum(y) or 0 }
        end
    end

    FadeBlizzBagsChrome()

    local hideReagent = (cfg.hideEmptyReagent ~= false) and IsReagentBagEmpty()
    local rb = _G.CharacterReagentBag0Slot
    local rbShift = 0
    if rb then
        local rbW = (rb.GetWidth and SafeNum(rb:GetWidth())) or 30
        if hideReagent then
            if rb.SetAlpha then pcall(rb.SetAlpha, rb, 0) end
            if rb.EnableMouse then pcall(rb.EnableMouse, rb, false) end
            rbShift = -(rbW + 2) * 0.5
        else
            if rb.SetAlpha then pcall(rb.SetAlpha, rb, 1) end
            if rb.EnableMouse then pcall(rb.EnableMouse, rb, true) end
        end
    end

    for _, bName in ipairs(BAG_BTN_NAMES) do
        local btn = _G[bName]
        if btn and not (hideReagent and btn == rb) then
            SkinSlotButton(btn, edge, fill, { isBag = true, pad = 0, iconInset = 2 })
        end
    end

    local bw = (blizzBags.GetWidth and SafeNum(blizzBags:GetWidth())) or 196
    local bh = (blizzBags.GetHeight and SafeNum(blizzBags:GetHeight())) or 36
    if hideReagent and rb then
        local rbW = (rb.GetWidth and SafeNum(rb:GetWidth())) or 30
        bw = bw - rbW - 2
    end
    bw = math.max(152, math.min(340, bw))
    bh = math.max(34, math.min(72, bh))
    bagsHolder:SetSize(bw + 10, bh + 10)
    ApplySavedPoint(bagsHolder, "bagsPoint", bagsHolder._defaultPt)

    blizzBags._mbfSettingPt = true
    blizzBags:ClearAllPoints()
    blizzBags:SetPoint("CENTER", bagsHolder, "CENTER", rbShift, 0)
    blizzBags._mbfSettingPt = nil

    if not blizzBags._mbfAnchorHooked and hooksecurefunc and blizzBags.SetPoint then
        blizzBags._mbfAnchorHooked = true
        hooksecurefunc(blizzBags, "SetPoint", function(self)
            local dNow = EnsureCfg()
            if dNow and MBF.db.general.enabled ~= false and dNow.enabled ~= false and dNow.showBags ~= false and bagsHolder and not self._mbfSettingPt then
                if InCombatLockdown and InCombatLockdown() then
                    pendingLayout = true
                    return
                end
                local hideR = (dNow.hideEmptyReagent ~= false) and IsReagentBagEmpty()
                local rbRef = _G.CharacterReagentBag0Slot
                local shift = (hideR and rbRef) and (-(((rbRef.GetWidth and SafeNum(rbRef:GetWidth())) or 30) + 2) * 0.5) or 0
                self._mbfSettingPt = true
                self:ClearAllPoints()
                self:SetPoint("CENTER", bagsHolder, "CENTER", shift, 0)
                self._mbfSettingPt = nil
            end
        end)
    end

    bagsHolder:Show()
end

-- ============================================================================
-- 2. Системное меню / Микроменю (MicroMenu)
-- ============================================================================
local function IsMicroDockedInVehicle()
    local mm = _G.MicroMenu
    local mmc = _G.MicroMenuContainer
    local oab = _G.OverrideActionBar
    local pbf = _G.PetBattleFrame
    if UnitHasVehicleUI and SafeBool(UnitHasVehicleUI("player")) == true then
        return true
    end
    if oab and oab.IsShown and SafeBool(oab:IsShown()) == true then
        return true
    end
    for _, node in ipairs({ mm, mmc }) do
        if node and node.GetParent then
            local p = node:GetParent()
            while p do
                if p == oab or p == pbf then return true end
                p = p.GetParent and p:GetParent() or nil
            end
        end
    end
    return false
end

local function ReskinMicroButtons()
    local edge, fill = ResolveThemeColors()
    local mm = _G.MicroMenu
    if mm then
        local bgArt = mm.BackgroundArt
        if (type(bgArt) == "table" or type(bgArt) == "userdata") and bgArt.SetAlpha then pcall(bgArt.SetAlpha, bgArt, 0) end
        local bdrArt = mm.BorderArt
        if (type(bdrArt) == "table" or type(bdrArt) == "userdata") and bdrArt.SetAlpha then pcall(bdrArt.SetAlpha, bdrArt, 0) end
        if mm.GetChildren then
            local children = { mm:GetChildren() }
            for i = 1, #children do
                local ch = children[i]
                if ch and ch.GetObjectType and ch:GetObjectType() == "Button" then
                    SkinSlotButton(ch, edge, fill, { isBag = false, pad = 1, iconInset = 2 })
                end
            end
        end
    end
    for _, mName in ipairs(MICRO_BTN_NAMES) do
        local btn = _G[mName]
        if btn then
            SkinSlotButton(btn, edge, fill, { isBag = false, pad = 1, iconInset = 2 })
        end
    end
end

local function SyncMicroBar()
    local cfg = EnsureCfg()
    if not cfg then return end
    local edge, fill = ResolveThemeColors()
    local mmTarget = _G.MicroMenuContainer or _G.MicroMenu
    local enabled = (MBF.db.general.enabled ~= false) and (cfg.enabled ~= false) and (cfg.showMicro ~= false)

    if not mmTarget then
        if microHolder then microHolder:Hide() end
        return
    end

    if not microHolder then
        microHolder = CreateFrame("Frame", "MyBuffsForeverMicroHolder", UIParent, BACKDROP_TEMPLATE)
        microHolder:SetSize(240, 40)
        microHolder:SetFrameStrata("LOW")
        SetupDragBehavior(microHolder, "microPoint", { "BOTTOMRIGHT", "UIParent", "BOTTOMRIGHT", -14, 86 }, ":: " .. (MBF.L.EXTRABARS_GRIP_MICRO or "Меню"))
        ApplySavedPoint(microHolder, "microPoint", microHolder._defaultPt)
    end

    ApplyHolderChrome(microHolder, edge, fill)
    SyncLockVisuals(microHolder, cfg.locked ~= true)

    if not enabled then
        microHolder:Hide()
        if mmTarget._mbfOrigPt and not IsMicroDockedInVehicle() and not (InCombatLockdown and InCombatLockdown()) then
            local op = mmTarget._mbfOrigPt
            mmTarget:ClearAllPoints()
            mmTarget:SetPoint(op[1], op[2] or UIParent, op[3], op[4] or 0, op[5] or 0)
        end
        return
    end

    if InCombatLockdown and InCombatLockdown() then
        pendingLayout = true
        return
    end

    if IsMicroDockedInVehicle() then
        microHolder:Hide()
        return
    end

    if not mmTarget._mbfOrigPt and mmTarget.GetPoint then
        local okP, p, rel, rp, x, y = pcall(mmTarget.GetPoint, mmTarget, 1)
        if okP and type(p) == "string" then
            mmTarget._mbfOrigPt = { p, rel, rp, SafeNum(x) or 0, SafeNum(y) or 0 }
        end
    end

    ReskinMicroButtons()

    if not microHooked and _G.UpdateMicroButtons and hooksecurefunc then
        microHooked = true
        hooksecurefunc("UpdateMicroButtons", function()
            local c = EnsureCfg()
            if c and MBF.db.general.enabled ~= false and c.enabled ~= false and c.showMicro ~= false and not (InCombatLockdown and InCombatLockdown()) then
                ReskinMicroButtons()
            end
        end)
    end

    local mw = (mmTarget.GetWidth and SafeNum(mmTarget:GetWidth())) or 230
    local mh = (mmTarget.GetHeight and SafeNum(mmTarget:GetHeight())) or 32
    mw = math.max(180, math.min(440, mw))
    mh = math.max(28, math.min(64, mh))
    microHolder:SetSize(mw + 10, mh + 10)
    ApplySavedPoint(microHolder, "microPoint", microHolder._defaultPt)

    mmTarget._mbfSettingPt = true
    mmTarget:ClearAllPoints()
    mmTarget:SetPoint("CENTER", microHolder, "CENTER", 0, 0)
    mmTarget._mbfSettingPt = nil

    if not mmTarget._mbfAnchorHooked and hooksecurefunc and mmTarget.SetPoint then
        mmTarget._mbfAnchorHooked = true
        hooksecurefunc(mmTarget, "SetPoint", function(self)
            local c = EnsureCfg()
            if c and MBF.db.general.enabled ~= false and c.enabled ~= false and c.showMicro ~= false and microHolder and not self._mbfSettingPt and not IsMicroDockedInVehicle() then
                if InCombatLockdown and InCombatLockdown() then
                    pendingLayout = true
                    return
                end
                self._mbfSettingPt = true
                self:ClearAllPoints()
                self:SetPoint("CENTER", microHolder, "CENTER", 0, 0)
                self._mbfSettingPt = nil
            end
        end)
    end

    microHolder:Show()
end

-- ============================================================================
-- 3. Панель опыта и репутации (MyBuffsForeverXPBar)
-- ============================================================================
local function SuppressBlizzXPBars(hideIt)
    if InCombatLockdown and InCombatLockdown() then
        pendingLayout = true
        return
    end
    for _, gName in ipairs({ "StatusTrackingBarManager", "MainStatusTrackingBarContainer", "SecondaryStatusTrackingBarContainer" }) do
        local bf = _G[gName]
        if bf then
            if hideIt then
                if not suppressedBlizzXP[bf] then
                    suppressedBlizzXP[bf] = {
                        wasShown = (bf.IsShown and SafeBool(bf:IsShown()) == true) or false,
                        alpha = (bf.GetAlpha and SafeNum(bf:GetAlpha())) or 1,
                    }
                end
                if not bf._mbfXPHooked and hooksecurefunc and bf.Show then
                    bf._mbfXPHooked = true
                    hooksecurefunc(bf, "Show", function(self)
                        local cfg = EnsureCfg()
                        if cfg and MBF.db.general.enabled ~= false and cfg.enabled ~= false and cfg.showXP ~= false and not self._mbfInHide and not (InCombatLockdown and InCombatLockdown()) then
                            self._mbfInHide = true
                            local h = self.HideBase or self.Hide
                            if h then pcall(h, self) end
                            if self.SetAlpha then pcall(self.SetAlpha, self, 0) end
                            self._mbfInHide = nil
                        end
                    end)
                end
                if bf.SetAlpha then pcall(bf.SetAlpha, bf, 0) end
                local h = bf.HideBase or bf.Hide
                if h then pcall(h, bf) end
            elseif suppressedBlizzXP[bf] then
                local st = suppressedBlizzXP[bf]
                if bf.SetAlpha then pcall(bf.SetAlpha, bf, st.alpha or 1) end
                if st.wasShown and bf.Show then pcall(bf.Show, bf) end
                suppressedBlizzXP[bf] = nil
            end
        end
    end
end

local function ReadWatchedReputation()
    if C_Reputation and C_Reputation.GetWatchedFactionData then
        local okR, fd = pcall(C_Reputation.GetWatchedFactionData)
        if okR and type(fd) == "table" and not Utils.IsSecret(fd) then
            local nm = SafeStr(fd.name)
            local stand = SafeNum(fd.reaction) or 4
            local bMin = SafeNum(fd.currentReactionThreshold) or 0
            local bMax = SafeNum(fd.nextReactionThreshold) or 1
            local bVal = SafeNum(fd.currentStanding) or 0
            if nm and bMax > bMin then
                return nm, stand, bVal - bMin, bMax - bMin
            end
        end
    end
    if GetWatchedFactionInfo then
        local okW, nm, stand, bMin, bMax, bVal = pcall(GetWatchedFactionInfo)
        if okW then
            local sNm = SafeStr(nm)
            local nMin, nMax, nVal = SafeNum(bMin) or 0, SafeNum(bMax) or 1, SafeNum(bVal) or 0
            if sNm and nMax > nMin then
                return sNm, SafeNum(stand) or 4, nVal - nMin, nMax - nMin
            end
        end
    end
    return nil
end

local function CompactNum(v)
    local n = SafeNum(v)
    if not n then return "0" end
    if n >= 1000000 then return string.format("%.2fM", n / 1000000) end
    if n >= 1000 then return string.format("%.1fk", n / 1000) end
    return tostring(math.floor(n + 0.5))
end

local function UpdateXPBar()
    local cfg = EnsureCfg()
    if not cfg then return end
    local edge, fill = ResolveThemeColors()
    local enabled = (MBF.db.general.enabled ~= false) and (cfg.enabled ~= false) and (cfg.showXP ~= false)

    if not xpFrame then
        xpFrame = CreateFrame("Frame", "MyBuffsForeverXPBar", UIParent, BACKDROP_TEMPLATE)
        xpFrame:SetSize(380, 15)
        xpFrame:SetFrameStrata("LOW")
        SetupDragBehavior(xpFrame, "xpPoint", { "BOTTOM", "UIParent", "BOTTOM", 0, 8 }, ":: " .. (MBF.L.EXTRABARS_GRIP_XP or "Опыт"))
        ApplySavedPoint(xpFrame, "xpPoint", xpFrame._defaultPt)

        local restBar = CreateFrame("StatusBar", nil, xpFrame)
        restBar:SetPoint("TOPLEFT", 1, -1)
        restBar:SetPoint("BOTTOMRIGHT", -1, 1)
        restBar:SetStatusBarTexture(TEX_WHITE)
        if restBar.SetStatusBarColor then restBar:SetStatusBarColor(0.24, 0.52, 0.96, 0.38) end
        if restBar.SetMinMaxValues then restBar:SetMinMaxValues(0, 1) end
        if restBar.SetValue then restBar:SetValue(0) end
        restBar:Hide()
        xpFrame.restBar = restBar

        local fillBar = CreateFrame("StatusBar", nil, xpFrame)
        fillBar:SetPoint("TOPLEFT", 1, -1)
        fillBar:SetPoint("BOTTOMRIGHT", -1, 1)
        fillBar:SetStatusBarTexture(TEX_WHITE)
        if fillBar.SetFrameLevel and restBar.GetFrameLevel then
            fillBar:SetFrameLevel((restBar:GetFrameLevel() or 2) + 1)
        end
        if fillBar.SetMinMaxValues then fillBar:SetMinMaxValues(0, 1) end
        if fillBar.SetValue then fillBar:SetValue(0) end
        xpFrame.fillBar = fillBar

        local txtHost = CreateFrame("Frame", nil, xpFrame)
        txtHost:SetAllPoints(xpFrame)
        if txtHost.EnableMouse then txtHost:EnableMouse(false) end
        if txtHost.SetFrameLevel and fillBar.GetFrameLevel then
            txtHost:SetFrameLevel((fillBar:GetFrameLevel() or 3) + 2)
        end
        local txt = txtHost:CreateFontString(nil, "OVERLAY")
        Theme.ApplyFont(txt, "bold", 10, "OUTLINE")
        txt:SetPoint("CENTER", 0, 0)
        if txt.SetTextColor then txt:SetTextColor(1, 1, 1, 0.98) end
        if txt.SetShadowOffset then txt:SetShadowOffset(1, -1) end
        xpFrame.txt = txt

        xpFrame:SetScript("OnEnter", function(self)
            if not GameTooltip then return end
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            if self._tipTitle then GameTooltip:AddLine(self._tipTitle, 1.0, 0.84, 0.28) end
            if self._tipLine1 then GameTooltip:AddLine(self._tipLine1, 0.95, 0.95, 0.95) end
            if self._tipLine2 then GameTooltip:AddLine(self._tipLine2, 0.45, 0.80, 1.0) end
            GameTooltip:AddLine(MBF.L.EXTRABARS_XP_TOOLTIP_DRAG or "Зажмите ЛКМ для перетаскивания (если не закреплено)", 0.65, 0.72, 0.82)
            GameTooltip:Show()
        end)
        xpFrame:SetScript("OnLeave", function()
            if GameTooltip then GameTooltip:Hide() end
        end)
    end

    ApplyHolderChrome(xpFrame, edge, fill)
    SyncLockVisuals(xpFrame, cfg.locked ~= true)

    if not enabled then
        SuppressBlizzXPBars(false)
        xpFrame:Hide()
        return
    end

    SuppressBlizzXPBars(true)
    ApplySavedPoint(xpFrame, "xpPoint", xpFrame._defaultPt)

    local lvl = (UnitLevel and SafeNum(UnitLevel("player"))) or 1
    local maxLvl = (GetMaxPlayerLevel and SafeNum(GetMaxPlayerLevel())) or _G.MAX_PLAYER_LEVEL or 60
    local curXP = (UnitXP and SafeNum(UnitXP("player"))) or 0
    local maxXP = (UnitXPMax and SafeNum(UnitXPMax("player"))) or 0
    local rested = (GetXPExhaustion and SafeNum(GetXPExhaustion())) or 0

    local repName, repStand, repCur, repMax = ReadWatchedReputation()
    local isMaxLvl = (lvl >= maxLvl) or (maxXP <= 0)

    if not isMaxLvl and maxXP > 0 then
        local pct = (curXP / maxXP) * 100
        if xpFrame.fillBar.SetMinMaxValues then xpFrame.fillBar:SetMinMaxValues(0, maxXP) end
        if xpFrame.fillBar.SetValue then xpFrame.fillBar:SetValue(curXP) end
        if rested > 0 then
            if xpFrame.fillBar.SetStatusBarColor then xpFrame.fillBar:SetStatusBarColor(0.32, 0.62, 0.98, 0.95) end
            if xpFrame.restBar.SetMinMaxValues then xpFrame.restBar:SetMinMaxValues(0, maxXP) end
            if xpFrame.restBar.SetValue then xpFrame.restBar:SetValue(math.min(maxXP, curXP + rested)) end
            xpFrame.restBar:Show()
        else
            if xpFrame.fillBar.SetStatusBarColor then xpFrame.fillBar:SetStatusBarColor(0.62, 0.34, 0.88, 0.95) end
            xpFrame.restBar:Hide()
        end
        local restStr = rested > 0 and string.format("  |  Отдых +%s", CompactNum(rested)) or ""
        xpFrame.txt:SetText(string.format("Ур. %d  |  %s / %s (%.1f%%)%s", lvl, CompactNum(curXP), CompactNum(maxXP), pct, restStr))
        xpFrame._tipTitle = string.format("Опыт персонажа (Уровень %d)", lvl)
        xpFrame._tipLine1 = string.format("Текущий опыт: %d / %d (%.1f%%), осталось %s", curXP, maxXP, pct, CompactNum(maxXP - curXP))
        xpFrame._tipLine2 = rested > 0 and string.format("Бонус отдыха: +%s (%.0f%%)", CompactNum(rested), (rested / maxXP) * 100) or (repName and (repName .. ": " .. CompactNum(repCur) .. " / " .. CompactNum(repMax)) or nil)
        xpFrame:Show()
    elseif repName and repMax > 0 then
        xpFrame.restBar:Hide()
        local col = STANDING_COLORS[repStand] or { 0.22, 0.78, 0.34 }
        if xpFrame.fillBar.SetStatusBarColor then xpFrame.fillBar:SetStatusBarColor(col[1], col[2], col[3], 0.94) end
        if xpFrame.fillBar.SetMinMaxValues then xpFrame.fillBar:SetMinMaxValues(0, repMax) end
        if xpFrame.fillBar.SetValue then xpFrame.fillBar:SetValue(repCur) end
        local pct = (repCur / repMax) * 100
        local stTxt = STANDING_RU[repStand] or ""
        xpFrame.txt:SetText(string.format("%s (%s)  |  %s / %s (%.0f%%)", repName, stTxt, CompactNum(repCur), CompactNum(repMax), pct))
        xpFrame._tipTitle = repName .. " (" .. stTxt .. ")"
        xpFrame._tipLine1 = string.format("Репутация: %d / %d (%.1f%%)", repCur, repMax, pct)
        xpFrame._tipLine2 = nil
        xpFrame:Show()
    else
        xpFrame.restBar:Hide()
        if xpFrame.fillBar.SetStatusBarColor then xpFrame.fillBar:SetStatusBarColor(edge[1], edge[2], edge[3], 0.45) end
        if xpFrame.fillBar.SetMinMaxValues then xpFrame.fillBar:SetMinMaxValues(0, 1) end
        if xpFrame.fillBar.SetValue then xpFrame.fillBar:SetValue(1) end
        xpFrame.txt:SetText(string.format("Максимальный уровень (%d)  |  Выберите репутацию", lvl))
        xpFrame._tipTitle = string.format("Уровень %d", lvl)
        xpFrame._tipLine1 = "Включите отображение репутации любой фракции для отслеживания на полосе."
        xpFrame._tipLine2 = nil
        xpFrame:Show()
    end
end

-- ============================================================================
-- Public API & Lifecycle
-- ============================================================================
function ExtraBars:Refresh()
    SyncBagsBar()
    SyncMicroBar()
    UpdateXPBar()
end

function ExtraBars:SetLocked(locked)
    local cfg = EnsureCfg()
    if not cfg then return false end
    cfg.locked = (locked == true)
    local unlocked = (cfg.locked ~= true)
    SyncLockVisuals(bagsHolder, unlocked)
    SyncLockVisuals(microHolder, unlocked)
    SyncLockVisuals(xpFrame, unlocked)
    MBF:Fire("REFRESH_ALL")
    return cfg.locked
end

function ExtraBars:SetEnabled(enabled)
    if InCombatLockdown and InCombatLockdown() then
        Utils.Print(MBF.L.EXTRABARS_ERR_COMBAT or "Нельзя переключать дополнительные панели в бою.")
        return false
    end
    local cfg = EnsureCfg()
    if not cfg then return false end
    cfg.enabled = (enabled == true)
    self:Refresh()
    MBF:Fire("REFRESH_ALL")
    return true
end

function ExtraBars:ResetPositions()
    if InCombatLockdown and InCombatLockdown() then
        Utils.Print(MBF.L.EXTRABARS_ERR_COMBAT or "Нельзя сбрасывать позиции панелей в бою.")
        return false
    end
    local cfg = EnsureCfg()
    if not cfg then return false end
    cfg.bagsPoint = nil
    cfg.microPoint = nil
    cfg.xpPoint = nil
    if bagsHolder then ApplySavedPoint(bagsHolder, "bagsPoint", bagsHolder._defaultPt) end
    if microHolder then ApplySavedPoint(microHolder, "microPoint", microHolder._defaultPt) end
    if xpFrame then ApplySavedPoint(xpFrame, "xpPoint", xpFrame._defaultPt) end
    Utils.Print(MBF.L.EXTRABARS_POS_RESET or "Позиции панелей сумок, меню и опыта сброшены.")
    return true
end

function ExtraBars:GetFrames()
    return bagsHolder, microHolder, xpFrame
end

function ExtraBars:Init()
    if not driverFrame then
        driverFrame = CreateFrame("Frame", "MyBuffsForeverExtraBarsDriver")
        for _, evName in ipairs({
            "PLAYER_ENTERING_WORLD",
            "PLAYER_XP_UPDATE",
            "UPDATE_EXHAUSTION",
            "PLAYER_LEVEL_UP",
            "UPDATE_FACTION",
            "BAG_UPDATE_DELAYED",
            "EDIT_MODE_LAYOUTS_UPDATED",
            "UNIT_ENTERED_VEHICLE",
            "UNIT_EXITED_VEHICLE",
            "UPDATE_OVERRIDE_ACTIONBAR",
            "PLAYER_REGEN_ENABLED",
        }) do
            if driverFrame.RegisterEvent then pcall(driverFrame.RegisterEvent, driverFrame, evName) end
        end
        driverFrame:SetScript("OnEvent", function(_, event)
            if event == "PLAYER_REGEN_ENABLED" then
                if pendingLayout then
                    pendingLayout = false
                    ExtraBars:Refresh()
                end
                return
            end
            if event == "PLAYER_XP_UPDATE" or event == "UPDATE_EXHAUSTION" or event == "PLAYER_LEVEL_UP" or event == "UPDATE_FACTION" then
                UpdateXPBar()
            elseif event == "UNIT_ENTERED_VEHICLE" or event == "UNIT_EXITED_VEHICLE" or event == "UPDATE_OVERRIDE_ACTIONBAR" then
                SyncMicroBar()
            else
                ExtraBars:Refresh()
            end
        end)
    end
    self:Refresh()
end

MBF:RegisterCallback("ADDON_READY", ExtraBars, function(self)
    self:Init()
end)

MBF:RegisterCallback("REFRESH_ALL", ExtraBars, function(self)
    self:Refresh()
end)
