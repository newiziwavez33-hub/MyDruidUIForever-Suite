local _, MDU = ...

-- Lua 5.1 в WoW не содержит math.atan2 (удалён) — совместимый шим
local function __atan2(y, x)
    if x == nil then x = 0 end
    if x > 0 then return math.atan(y / x) end
    if x < 0 and y >= 0 then return math.atan(y / x) + math.pi end
    if x < 0 and y < 0 then return math.atan(y / x) - math.pi end
    if x == 0 and y > 0 then return math.pi / 2 end
    if x == 0 and y < 0 then return -math.pi / 2 end
    return 0
end
if not math.atan2 then math.atan2 = __atan2 end


local Theme = MDU.Theme
local minimapBtn = nil
local drawerFrame = nil
local collectedButtons = {}

local IGNORE_MINIMAP_CHILDREN = {
    MyDruidUIForeverMinimapBtn = true,
    MyDruidUIForeverMinimapDrawer = true,
    MyDruidMapForeverFrame = true,
    MinimapZoomIn = true,
    MinimapZoomOut = true,
    MinimapToggleButton = true,
    MiniMapTracking = true,
    MiniMapTrackingButton = true,
    MiniMapMailFrame = true,
    MiniMapBattlefieldFrame = true,
    MiniMapWorldMapButton = true,
    MiniMapLFGFrame = true,
    QueueStatusMinimapButton = true,
    GameTimeFrame = true,
    TimeManagerClockButton = true,
    MinimapZoneTextButton = true,
    GarrisonLandingPageMinimapButton = true,
    ExpansionLandingPageMinimapButton = true,
}

local SUITE_BUTTONS = {
    LookDruWarMinimapBtn = true,
    MyBuffsForeverMinimapButton = true,
    MyDeathNoteForeverMinimapButton = true,
    MyDruidQuestForeverMinimapBtn = true,
    MyDruidQuestForeverMinimapButton = true,
    MyDruidBattleTextForeverMinimapBtn = true,
}

local function UpdateMinimapPosition(btn, angle)
    if not btn or not Minimap then return end
    local rad = math.rad(angle or 195)
    local radius = 80
    if Minimap.GetWidth then
        local mw = Minimap:GetWidth()
        if type(mw) == "number" and mw > 40 then
            radius = (mw * 0.5) + 10
        end
    end
    btn:ClearAllPoints()
    btn:SetPoint("CENTER", Minimap, "CENTER", math.cos(rad) * radius, math.sin(rad) * radius)
end

local function SkinCollectedButton(btn)
    if not btn or btn._mduSkinned then return end
    btn._mduSkinned = true
    if btn.GetRegions then
        for _, reg in ipairs({ btn:GetRegions() }) do
            if reg and reg.GetObjectType and reg:GetObjectType() == "Texture" then
                local tex = reg.GetTexture and tostring(reg:GetTexture() or "") or ""
                if reg ~= btn.icon and (tex:find("TrackingBorder") or tex:find("Minimap%-Background") or tex:find("Border")) then
                    if reg.SetAlpha then pcall(reg.SetAlpha, reg, 0) end
                    if reg.Hide then pcall(reg.Hide, reg) end
                end
            end
        end
    end
    if btn.icon then
        if btn.icon.ClearAllPoints and btn.icon.SetPoint then
            btn.icon:ClearAllPoints()
            btn.icon:SetPoint("TOPLEFT", btn, "TOPLEFT", 4, -4)
            btn.icon:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -4, 4)
        end
        if btn.icon.SetTexCoord then pcall(btn.icon.SetTexCoord, btn.icon, 0.08, 0.92, 0.08, 0.92) end
    end
    if btn.SetBackdrop then
        Theme.ApplyBackdrop(btn, 0.068, 0.086, 0.125, 0.96, 0.863, 0.655, 0.498, 0.48, 1)
    elseif btn.CreateTexture and not btn._mduTileBg then
        local bg = btn:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints()
        bg:SetTexture(Theme.TEX_WHITE)
        bg:SetVertexColor(0.068, 0.086, 0.125, 0.96)
        btn._mduTileBg = bg
        local bdr = btn:CreateTexture(nil, "BORDER")
        bdr:SetPoint("TOPLEFT", -1, 1)
        bdr:SetPoint("BOTTOMRIGHT", 1, -1)
        bdr:SetTexture(Theme.TEX_WHITE)
        bdr:SetVertexColor(0.863, 0.655, 0.498, 0.48)
        btn._mduTileBdr = bdr
    end
end

local function LayoutDrawer()
    if not drawerFrame then return end
    local visibleList = {}
    for _, btn in ipairs(collectedButtons) do
        if btn and not btn._mduSuiteHidden and (not btn.IsShown or btn:IsShown()) then
            table.insert(visibleList, btn)
        end
    end
    local count = #visibleList
    local cols = math.max(1, math.min(4, count))
    local rows = math.max(1, math.ceil(math.max(1, count) / cols))
    local cell = 30
    local gap = 6
    local pad = 10
    local w = math.max(146, pad * 2 + cols * cell + (cols - 1) * gap)
    local h = 30 + pad + rows * cell + (rows - 1) * gap + pad
    drawerFrame:SetSize(w, h)

    if count == 0 then
        if drawerFrame._emptyTxt then drawerFrame._emptyTxt:Show() end
    else
        if drawerFrame._emptyTxt then drawerFrame._emptyTxt:Hide() end
        for i, btn in ipairs(visibleList) do
            local col = (i - 1) % cols
            local row = math.floor((i - 1) / cols)
            btn._mduPlacing = true
            if btn.SetParent then pcall(btn.SetParent, btn, drawerFrame) end
            if btn.ClearAllPoints then btn:ClearAllPoints() end
            if btn.SetPoint then btn:SetPoint("TOPLEFT", drawerFrame, "TOPLEFT", pad + col * (cell + gap), -30 - row * (cell + gap)) end
            if btn.SetSize then btn:SetSize(cell, cell) end
            if btn.SetAlpha then pcall(btn.SetAlpha, btn, 1) end
            SkinCollectedButton(btn)
            btn._mduPlacing = nil
        end
    end
end

local function CaptureThirdPartyButton(btn)
    if not btn or btn._mduCaptured then return end
    btn._mduCaptured = true
    table.insert(collectedButtons, btn)
    if hooksecurefunc and btn.SetPoint then
        hooksecurefunc(btn, "SetPoint", function(self)
            if self._mduPlacing or not drawerFrame then return end
            if MDU.InitDB().hideSuiteMinimapBtns ~= false then
                LayoutDrawer()
            end
        end)
    end
end

function MDU.CollectMinimapButtons()
    if not Minimap then return end
    local db = MDU.InitDB()
    if db.hideSuiteMinimapBtns == false then
        if drawerFrame then drawerFrame:Hide() end
        return
    end

    local candidates = {}
    local seen = {}
    local function ScanParent(p)
        if not p or not p.GetChildren then return end
        local children = { p:GetChildren() }
        for _, child in ipairs(children) do
            if child and not seen[child] and child ~= Minimap.ZoomIn and child ~= Minimap.ZoomOut then
                seen[child] = true
                local name = child.GetName and child:GetName() or nil
                local objType = child.GetObjectType and child:GetObjectType() or ""
                if objType == "Button" and name and not IGNORE_MINIMAP_CHILDREN[name] and not SUITE_BUTTONS[name] then
                    if name:find("^LibDBIcon10_") or name:find("Minimap") or name:find("Button") or name:find("Btn") then
                        table.insert(candidates, child)
                    end
                elseif objType == "Button" and not name and child.dataObject then
                    table.insert(candidates, child)
                end
            end
        end
    end

    ScanParent(Minimap)
    ScanParent(_G.MinimapBackdrop)
    -- Полный обход _G дорогой (десятки тысяч ключей). Кнопки LibDBIcon создаются
    -- при загрузке аддонов, поэтому кэшируем результат и пересканируем не чаще
    -- раза в 10 секунд — заодно это ловит поздно загруженные аддоны.
    local now = (GetTime and GetTime()) or 0
    local cache = MDU._libDBCache
    if not cache or (now - (cache.at or 0)) > 10 then
        cache = { at = now, names = {} }
        for k, v in pairs(_G) do
            if type(k) == "string" and k:find("^LibDBIcon10_", 1, false) and type(v) == "table" then
                cache.names[#cache.names + 1] = k
            end
        end
        MDU._libDBCache = cache
    end
    for _, k in ipairs(cache.names) do
        local v = _G[k]
        if type(v) == "table" and not seen[v] then
            seen[v] = true
            table.insert(candidates, v)
        end
    end

    for _, btn in ipairs(candidates) do
        CaptureThirdPartyButton(btn)
    end
    LayoutDrawer()
end

function MDU.ToggleMinimapDrawer()
    if not drawerFrame then return end
    MDU.CollectMinimapButtons()
    if drawerFrame:IsShown() then
        drawerFrame:Hide()
    else
        LayoutDrawer()
        drawerFrame:Show()
        if drawerFrame.Raise then pcall(drawerFrame.Raise, drawerFrame) end
    end
end

function MDU.EnsureMinimapButton()
    local db = MDU.InitDB()
    if not Minimap then return end
    if not minimapBtn then
        local b = CreateFrame("Button", "MyDruidUIForeverMinimapBtn", Minimap, Theme.BACKDROP_TEMPLATE)
        b:SetSize(31, 31)
        b:SetFrameStrata("MEDIUM")
        b:SetFrameLevel(8)
        b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        b:RegisterForDrag("LeftButton")

        Theme.ApplyBackdrop(b, 0.055, 0.071, 0.102, 0.96, 0.863, 0.655, 0.498, 0.92, 1)

        local ic = b:CreateTexture(nil, "ARTWORK")
        ic:SetPoint("TOPLEFT", 1, -1)
        ic:SetPoint("BOTTOMRIGHT", -1, 1)
        ic:SetTexture(MDU.MEDIA.mduIcon or MDU.MEDIA.catDruid)

        drawerFrame = CreateFrame("Frame", "MyDruidUIForeverMinimapDrawer", UIParent, Theme.BACKDROP_TEMPLATE)
        drawerFrame:SetSize(156, 76)
        drawerFrame:SetPoint("TOPRIGHT", b, "TOPLEFT", -8, 4)
        drawerFrame:SetFrameStrata("DIALOG")
        drawerFrame:SetClampedToScreen(true)
        Theme.ApplyGlassSkin(drawerFrame, true)
        local dTitle = drawerFrame:CreateFontString(nil, "OVERLAY")
        Theme.ApplyFont(dTitle, "bold", 10.5)
        dTitle:SetPoint("TOPLEFT", 10, -8)
        dTitle:SetText("КНОПКИ АДДОНОВ")
        dTitle:SetTextColor(0.863, 0.655, 0.498, 1)

        local emptyTxt = drawerFrame:CreateFontString(nil, "OVERLAY")
        Theme.ApplyFont(emptyTxt, "regular", 10)
        emptyTxt:SetPoint("CENTER", 0, -8)
        emptyTxt:SetText("Нет сторонних кнопок")
        emptyTxt:SetTextColor(0.75, 0.80, 0.88, 0.75)
        drawerFrame._emptyTxt = emptyTxt
        drawerFrame:Hide()
        MDU.minimapDrawer = drawerFrame

        b:SetScript("OnDragStart", function(self)
            self._dragging = true
            self:SetScript("OnUpdate", function()
                if not self._dragging or not Minimap or not GetCursorPosition then return end
                local mx, my = Minimap:GetCenter()
                local cx, cy = GetCursorPosition()
                local sc = (Minimap.GetEffectiveScale and Minimap:GetEffectiveScale()) or 1
                if not mx or not my or not cx or not cy or sc == 0 then return end
                cx, cy = cx / sc, cy / sc
                local ang = math.deg(math.atan2(cy - my, cx - mx))
                MDU.InitDB().minimap.angle = ang
                UpdateMinimapPosition(self, ang)
            end)
        end)

        b:SetScript("OnDragStop", function(self)
            self:SetScript("OnUpdate", nil)
            self._ignoreNextClick = true
            self._dragging = false
        end)

        b:SetScript("OnClick", function(self, button)
            if self._ignoreNextClick then
                self._ignoreNextClick = nil
                return
            end
            if button == "RightButton" then
                if IsShiftKeyDown and IsShiftKeyDown() then
                    MDU.SafeReloadUI()
                else
                    MDU.ToggleMinimapDrawer()
                end
            else
                MDU.ToggleUI()
            end
        end)

        b:SetScript("OnEnter", function(self)
            if not GameTooltip then return end
            GameTooltip:SetOwner(self, "ANCHOR_LEFT")
            GameTooltip:AddLine("My Druid UI Forever", 0.863, 0.655, 0.498)
            GameTooltip:AddLine("ЛКМ: Открыть центр управления", 0.95, 0.96, 0.99)
            GameTooltip:AddLine("ПКМ: Кнопки аддонов (" .. tostring(#collectedButtons) .. ")", 0.36, 0.90, 0.62)
            GameTooltip:AddLine("Shift+ПКМ: Перезагрузить (/reload)", 0.86, 0.72, 0.52)
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function()
            if GameTooltip then GameTooltip:Hide() end
        end)

        minimapBtn = b
        MDU.minimapBtn = b
    end

    UpdateMinimapPosition(minimapBtn, db.minimap.angle)
    if db.minimap.hide then
        minimapBtn:Hide()
    else
        minimapBtn:Show()
    end
end
