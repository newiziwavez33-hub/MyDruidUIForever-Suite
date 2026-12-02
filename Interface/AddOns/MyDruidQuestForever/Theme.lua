local addonName, MDQ = ...

local Theme = {}
MDQ.Theme = Theme

local MEDIA_BASE = "Interface\\AddOns\\" .. (addonName or "MyDruidQuestForever") .. "\\Media\\"
local TEX_WHITE = "Interface\\Buttons\\WHITE8X8"
local BACKDROP_TEMPLATE = BackdropTemplateMixin and "BackdropTemplate" or nil

MDQ.MEDIA = {
    foreverBg  = MEDIA_BASE .. "UI\\mdnf-bg-forever.png",
    circleMask = MEDIA_BASE .. "UI\\Circle_Mask.tga",
    close      = MEDIA_BASE .. "UI\\close.png",
    chevron    = MEDIA_BASE .. "UI\\chevron.png",
    resize     = MEDIA_BASE .. "UI\\resize.png",
    list       = MEDIA_BASE .. "UI\\list.png",
    settings   = MEDIA_BASE .. "UI\\settings.png",
    druidLeft  = MEDIA_BASE .. "UI\\druid_bar_left.tga",
    druidMid   = MEDIA_BASE .. "UI\\druid_bar_mid.tga",
    druidRight = MEDIA_BASE .. "UI\\druid_bar_right.tga",
    fontMed    = MEDIA_BASE .. "Fonts\\FiraSans_Medium.ttf",
    fontBold   = MEDIA_BASE .. "Fonts\\FiraSans_Bold.ttf",
}

Theme.TEX_WHITE = TEX_WHITE
Theme.BACKDROP_TEMPLATE = BACKDROP_TEMPLATE

Theme.PALETTE = {
    bgWindow = { 0.055, 0.071, 0.102, 0.94 },
    bgWell   = { 0.031, 0.039, 0.063, 0.94 },
    bgTile   = { 0.068, 0.086, 0.125, 0.92 },
    border   = { 0.720, 0.780, 0.920, 0.20 },
    amber    = { 0.863, 0.655, 0.498, 1.00 },
    crimson  = { 0.788, 0.298, 0.341, 1.00 },
    emerald  = { 0.220, 0.780, 0.480, 1.00 },
    textMain = { 0.960, 0.970, 0.990, 1.00 },
    textDim  = { 0.820, 0.855, 0.920, 0.66 },
}

Theme.PRESET_ORDER = { "obsidian", "feral_cat", "emerald_dream", "moon_guardian", "nordrassil_bark", "sunwalker_grove", "frostmourne_ice", "blood_elf_ruby", "fel_legion" }
Theme.PRESETS = {
    obsidian = {
        id = "obsidian", name = "Obsidian Amber (Forever)",
        bg = { 0.042, 0.054, 0.082 }, edge = { 0.863, 0.655, 0.498 }, accent = { 0.96, 0.82, 0.48 },
    },
    feral_cat = {
        id = "feral_cat", name = "Когтистый Хищник (Бронза)",
        bg = { 0.068, 0.040, 0.024 }, edge = { 0.800, 0.560, 0.250 }, accent = { 0.98, 0.78, 0.40 },
    },
    emerald_dream = {
        id = "emerald_dream", name = "Изумрудный Сон (Нефрит)",
        bg = { 0.032, 0.072, 0.048 }, edge = { 0.340, 0.800, 0.520 }, accent = { 0.42, 0.95, 0.64 },
    },
    moon_guardian = {
        id = "moon_guardian", name = "Страж Луны (Элуна)",
        bg = { 0.038, 0.052, 0.094 }, edge = { 0.560, 0.720, 0.960 }, accent = { 0.68, 0.84, 1.00 },
    },
    nordrassil_bark = {
        id = "nordrassil_bark", name = "Древо Нордрассил",
        bg = { 0.070, 0.050, 0.040 }, edge = { 0.880, 0.620, 0.180 }, accent = { 0.96, 0.78, 0.30 },
    },
    sunwalker_grove = {
        id = "sunwalker_grove", name = "Солнечная Роща",
        bg = { 0.090, 0.060, 0.030 }, edge = { 0.980, 0.760, 0.240 }, accent = { 1.00, 0.90, 0.52 },
    },
    frostmourne_ice = {
        id = "frostmourne_ice", name = "Ледяная Корона",
        bg = { 0.040, 0.060, 0.090 }, edge = { 0.280, 0.760, 0.980 }, accent = { 0.68, 0.92, 1.00 },
    },
    blood_elf_ruby = {
        id = "blood_elf_ruby", name = "Кровь Син'дорай",
        bg = { 0.090, 0.030, 0.050 }, edge = { 0.860, 0.140, 0.240 }, accent = { 1.00, 0.80, 0.36 },
    },
    fel_legion = {
        id = "fel_legion", name = "Скверна Легиона",
        bg = { 0.050, 0.040, 0.070 }, edge = { 0.360, 0.960, 0.180 }, accent = { 0.78, 1.00, 0.38 },
    },
}

Theme.VARIANTS = {
    slate = {
        bg  = { 0.078, 0.098, 0.140, 0.95 }, bdr  = { 0.800, 0.850, 0.960, 0.24 },
        hBg = { 0.125, 0.155, 0.220, 0.99 }, hBdr = { 0.880, 0.920, 1.000, 0.48 },
        txt = { 0.960, 0.970, 0.990, 0.96 },
    },
    amber = {
        bg  = { 0.840, 0.630, 0.470, 1.00 }, bdr  = { 0.960, 0.790, 0.650, 1.00 },
        hBg = { 0.920, 0.720, 0.560, 1.00 }, hBdr = { 1.000, 0.880, 0.760, 1.00 },
        txt = { 0.055, 0.071, 0.102, 1.00 },
    },
    bronze = {
        bg  = { 0.160, 0.125, 0.100, 0.96 }, bdr  = { 0.863, 0.655, 0.498, 0.65 },
        hBg = { 0.220, 0.170, 0.130, 0.99 }, hBdr = { 0.940, 0.740, 0.580, 0.92 },
        txt = { 0.960, 0.860, 0.760, 1.00 },
    },
    emerald = {
        bg  = { 0.075, 0.185, 0.130, 0.95 }, bdr  = { 0.220, 0.760, 0.500, 0.68 },
        hBg = { 0.100, 0.240, 0.170, 0.99 }, hBdr = { 0.300, 0.880, 0.620, 0.94 },
        txt = { 0.860, 0.980, 0.920, 1.00 },
    },
    crimson = {
        bg  = { 0.220, 0.082, 0.095, 0.95 }, bdr  = { 0.820, 0.280, 0.320, 0.68 },
        hBg = { 0.300, 0.110, 0.128, 0.99 }, hBdr = { 0.960, 0.400, 0.440, 0.94 },
        txt = { 1.000, 0.910, 0.920, 1.00 },
    },
}

function Theme.ApplyFont(fs, weight, size, flags)
    if not fs or not fs.SetFont then return end
    local path = (weight == "bold") and MDQ.MEDIA.fontBold or MDQ.MEDIA.fontMed
    local sz = size and math.floor(size + 0.5) or 11.5
    local ok = pcall(fs.SetFont, fs, path, sz, flags or "")
    if not ok then
        pcall(fs.SetFont, fs, STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", sz, flags or "")
    end
    if not flags or flags == "" then
        if fs.SetShadowOffset then pcall(fs.SetShadowOffset, fs, 1, -1) end
        if fs.SetShadowColor then pcall(fs.SetShadowColor, fs, 0, 0, 0, 0.85) end
    end
end

function Theme.ApplyBackdrop(frame, bgR, bgG, bgB, bgA, bR, bG, bB, bA, edgeSize)
    if not frame or not frame.SetBackdrop then return end
    frame:SetBackdrop({
        bgFile   = TEX_WHITE,
        edgeFile = TEX_WHITE,
        tile     = false,
        edgeSize = edgeSize or 1,
        insets   = { left = 1, right = 1, top = 1, bottom = 1 },
    })
    if frame.SetBackdropColor then frame:SetBackdropColor(bgR, bgG, bgB, bgA or 0.94) end
    if frame.SetBackdropBorderColor then frame:SetBackdropBorderColor(bR, bG, bB, bA or 0.24) end
end

function Theme.ApplyGlassSkin(frame, cropRightOnly)
    if not frame then return end
    local p = Theme.PALETTE
    Theme.ApplyBackdrop(frame, p.bgWindow[1], p.bgWindow[2], p.bgWindow[3], 1.00, p.border[1], p.border[2], p.border[3], 0.24, 1)
    if frame.SetToplevel then pcall(frame.SetToplevel, frame, true) end
    if frame.HookScript and not frame._mdqRaiseHooked then
        frame._mdqRaiseHooked = true
        frame:HookScript("OnMouseDown", function(self)
            if self.Raise then pcall(self.Raise, self) end
        end)
        frame:HookScript("OnShow", function(self)
            if self.Raise then pcall(self.Raise, self) end
        end)
    end
    if frame.CreateTexture and not frame._mdqGlassApplied then
        frame._mdqGlassApplied = true
        local solid = frame:CreateTexture(nil, "BACKGROUND", nil, -8)
        solid:SetPoint("TOPLEFT", 1, -1)
        solid:SetPoint("BOTTOMRIGHT", -1, 1)
        if solid.SetColorTexture then
            solid:SetColorTexture(0.042, 0.054, 0.082, 1.00)
        else
            solid:SetTexture(TEX_WHITE)
            if solid.SetVertexColor then solid:SetVertexColor(0.042, 0.054, 0.082, 1.00) end
        end
        local bg = frame:CreateTexture(nil, "BACKGROUND", nil, 0)
        bg:SetAllPoints(frame)
        bg:SetTexture(MDQ.MEDIA.foreverBg)
        if cropRightOnly and bg.SetTexCoord then
            bg:SetTexCoord(0.2291, 1.0, 0.0, 1.0)
        elseif bg.SetTexCoord then
            bg:SetTexCoord(0, 1, 0, 1)
        end
    end
end

function Theme.CreatePillBtn(parent, opts, onClick)
    opts = opts or {}
    local b = CreateFrame("Button", nil, parent, BACKDROP_TEMPLATE)
    b:SetSize(opts.width or 90, opts.height or 24)
    b._variant = opts.variant or "slate"
    b._fontSize = opts.fontSize or 10.5
    b._weight = opts.fontWeight or "semibold"

    local fs = b:CreateFontString(nil, "OVERLAY")
    Theme.ApplyFont(fs, b._weight, b._fontSize)
    fs:SetPoint("CENTER", 0, 0)
    fs:SetText(opts.text or "")
    b.label = fs

    local function Paint(hovered)
        local v = Theme.VARIANTS[b._variant or "slate"] or Theme.VARIANTS.slate
        local bg = hovered and v.hBg or v.bg
        local bdr = hovered and v.hBdr or v.bdr
        Theme.ApplyBackdrop(b, bg[1], bg[2], bg[3], bg[4], bdr[1], bdr[2], bdr[3], bdr[4], 1)
        if b.label then b.label:SetTextColor(v.txt[1], v.txt[2], v.txt[3], v.txt[4]) end
    end

    function b:SetVariant(variant)
        self._variant = variant or "slate"
        Paint(self._hovered)
    end
    function b:SetPillText(txt)
        if self.label then self.label:SetText(txt or "") end
    end

    b:SetScript("OnEnter", function(self) self._hovered = true; Paint(true) end)
    b:SetScript("OnLeave", function(self) self._hovered = false; Paint(false) end)
    if onClick then b:SetScript("OnClick", onClick) end
    Paint(false)
    return b
end

function Theme.CreateCloseBtn(parent, size, onClick)
    local b = CreateFrame("Button", nil, parent, BACKDROP_TEMPLATE)
    b:SetSize(size or 22, size or 22)
    local icon = b:CreateTexture(nil, "ARTWORK")
    icon:SetSize(11, 11)
    icon:SetPoint("CENTER")
    icon:SetTexture(MDQ.MEDIA.close)

    local function Paint(hovered)
        if hovered then
            Theme.ApplyBackdrop(b, 0.30, 0.10, 0.12, 0.95, 0.92, 0.36, 0.40, 0.85, 1)
            icon:SetVertexColor(1, 0.92, 0.92, 1)
        else
            Theme.ApplyBackdrop(b, 0.08, 0.10, 0.14, 0.90, 0.72, 0.78, 0.92, 0.22, 1)
            icon:SetVertexColor(0.84, 0.88, 0.96, 0.82)
        end
    end
    b:SetScript("OnEnter", function(self) Paint(true) end)
    b:SetScript("OnLeave", function(self) Paint(false) end)
    b:SetScript("OnClick", onClick or function() if parent and parent.Hide then parent:Hide() end end)
    Paint(false)
    return b
end


--===========================================================================
-- Единый движок тем MY Forever (SuiteThemes.lua): 9 общих тем сборки
--===========================================================================
do
    local ST = MDQ.SuiteThemes
    if not ST then return end

    local ORDER, PRESETS = {}, {}
    for _, tid in ipairs(ST.ORDER) do
        local th = ST.THEMES[tid]
        if th then
            ORDER[#ORDER + 1] = tid
            PRESETS[tid] = {
                id = th.id, label = th.name, name = th.name, desc = th.desc,
                bg = { th.bg[1], th.bg[2], th.bg[3] },
                edge = { th.edge[1], th.edge[2], th.edge[3] },
                accent = { th.accent[1], th.accent[2], th.accent[3] },
                wall = th.wall, deep = th.deep, well = th.well, tile = th.tile,
                border = th.border, text = th.text, textDim = th.textDim,
                glow = th.glow, artTint = th.artTint,
                -- палитра старых виджетов (фон / кромка / ауры)
                bgColor     = { r = th.wall[1], g = th.wall[2], b = th.wall[3], a = 0.94 },
                borderColor = { r = th.edge[1], g = th.edge[2], b = th.edge[3], a = 1.00 },
                buffColor   = { r = th.accent[1], g = th.accent[2], b = th.accent[3], a = 1.00 },
                debuffColor = { r = 0.860, g = 0.240, b = 0.280, a = 1.00 },
                ownColor    = { r = th.glow[1], g = th.glow[2], b = th.glow[3], a = 1.00 },
            }
        end
    end
    Theme.PRESET_ORDER = ORDER
    Theme.PRESETS = PRESETS
    Theme.SUITE_THEMES = PRESETS
    Theme.SUITE_ORDER = ORDER

    local function lerp(a, b, k) return a + (b - a) * k end
    local function lighten(c, k)
        return { lerp(c[1], 1, k), lerp(c[2], 1, k), lerp(c[3], 1, k), c[4] or 1 }
    end

    function Theme.ApplySuiteTheme(themeId)
        local t = ST.Get(themeId or "obsidian")
        if not t then return nil end
        local p = Theme.PALETTE
        p.bgWindow = { t.wall[1], t.wall[2], t.wall[3], p.bgWindow and p.bgWindow[4] or 1.00 }
        p.bgWell   = { t.well[1], t.well[2], t.well[3], p.bgWell and p.bgWell[4] or 0.96 }
        if p.bgTile then p.bgTile = { t.tile[1], t.tile[2], t.tile[3], p.bgTile[4] or 0.94 } end
        p.border   = { t.border[1], t.border[2], t.border[3], p.border and p.border[4] or 0.18 }
        p.amber    = { t.edge[1], t.edge[2], t.edge[3], 1.00 }
        p.accent   = { t.accent[1], t.accent[2], t.accent[3], 1.00 }
        p.textMain = { t.text[1], t.text[2], t.text[3], 1.00 }
        p.textDim  = { t.textDim[1], t.textDim[2], t.textDim[3], p.textDim and p.textDim[4] or 0.64 }

        local v = Theme.VARIANTS
        if v and v.slate then
            v.slate.bg   = { t.tile[1], t.tile[2], t.tile[3], 0.95 }
            v.slate.bdr  = { t.border[1], t.border[2], t.border[3], math.max(0.22, t.border[4] or 0.22) }
            v.slate.hBg  = { lighten(t.tile, 0.16)[1], lighten(t.tile, 0.16)[2], lighten(t.tile, 0.16)[3], 0.99 }
            v.slate.hBdr = { lighten(t.border, 0.45)[1], lighten(t.border, 0.45)[2], lighten(t.border, 0.45)[3], 0.62 }
            v.slate.txt  = { t.text[1], t.text[2], t.text[3], 0.96 }
        end
        if v and v.amber then
            local h = lighten(t.edge, 0.22)
            v.amber.bg, v.amber.bdr, v.amber.hBg = { t.edge[1], t.edge[2], t.edge[3], 1 }, { h[1], h[2], h[3], 1 }, { h[1], h[2], h[3], 1 }
            v.amber.txt = { 0.055, 0.045, 0.035, 1 }
        end
        if v and v.bronze then
            v.bronze.bg   = { t.wall[1] * 0.72, t.wall[2] * 0.72, t.wall[3] * 0.72, 0.96 }
            v.bronze.bdr  = { t.edge[1], t.edge[2], t.edge[3], 0.62 }
            v.bronze.hBg  = { t.wall[1], t.wall[2], t.wall[3], 0.99 }
            v.bronze.hBdr = { lighten(t.edge, 0.22)[1], lighten(t.edge, 0.22)[2], lighten(t.edge, 0.22)[3], 0.92 }
            v.bronze.txt  = { t.text[1], t.text[2], t.text[3], 1 }
        end
        Theme.activeTheme = t
        Theme.activeThemeId = t.id
        return t
    end

    Theme.ApplySuiteTheme("obsidian")
end

-- Тема применяется повторно после полной загрузки аддона (Theme.lua грузится первым)
do
    local ef = CreateFrame("Frame")
    ef:RegisterEvent("ADDON_LOADED")
    ef:SetScript("OnEvent", function(self, _, name)
        if name ~= addonName then return end
        self:UnregisterEvent("ADDON_LOADED")
        -- берём сохранённую тему из БД аддона/сборки, иначе после /reload вернётся дефолт
        if Theme.ApplySuiteTheme then
            local d = _G.MyDruidQuestForeverDB
            local id = (d and d.suiteTheme) or (_G.MyDruidUIForeverDB and _G.MyDruidUIForeverDB.suiteTheme)
                        or Theme.activeThemeId or "obsidian"
            Theme.ApplySuiteTheme(id)
        end
        if Theme.RepaintAll then pcall(Theme.RepaintAll) end
    end)
end
