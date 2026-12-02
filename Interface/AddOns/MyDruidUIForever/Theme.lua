local addonName, MDU = ...

local Theme = {}
MDU.Theme = Theme

local MEDIA_BASE = "Interface\\AddOns\\" .. (addonName or "MyDruidUIForever") .. "\\Media\\"
local TEX_WHITE = "Interface\\Buttons\\WHITE8X8"
local BACKDROP_TEMPLATE = BackdropTemplateMixin and "BackdropTemplate" or nil

MDU.MEDIA = {
    catDruid   = MEDIA_BASE .. "UI\\cat_druid.tga",
    mduIcon    = MEDIA_BASE .. "UI\\mdu_icon.tga",
    foreverBg  = MEDIA_BASE .. "UI\\mdnf-bg-forever.png",
    circleMask = MEDIA_BASE .. "UI\\Circle_Mask.tga",
    close      = MEDIA_BASE .. "UI\\close.png",
    resize     = MEDIA_BASE .. "UI\\resize.png",
    settings   = MEDIA_BASE .. "UI\\settings.png",
    list       = MEDIA_BASE .. "UI\\list.png",
    info       = MEDIA_BASE .. "UI\\info.png",
    fontMed    = MEDIA_BASE .. "Fonts\\FiraSans_Medium.ttf",
    fontBold   = MEDIA_BASE .. "Fonts\\FiraSans_Bold.ttf",
}

Theme.TEX_WHITE = TEX_WHITE
Theme.BACKDROP_TEMPLATE = BACKDROP_TEMPLATE

Theme.PALETTE = {
    bgWindow = { 0.055, 0.071, 0.102, 1.00 }, -- #0e121a Midnight Obsidian Slate
    bgWell   = { 0.031, 0.039, 0.063, 0.98 }, -- #080a10 Recessed Well
    bgTile   = { 0.068, 0.086, 0.125, 0.96 }, -- #111620 Tile Surface
    border   = { 0.720, 0.780, 0.920, 0.18 }, -- Steel Hairline
    amber    = { 0.863, 0.655, 0.498, 1.00 }, -- #dca77f Amber Gold
    crimson  = { 0.788, 0.298, 0.341, 1.00 }, -- #c94c57 Crimson Ruby
    emerald  = { 0.220, 0.780, 0.480, 1.00 }, -- #38c77a Emerald
    violet   = { 0.660, 0.420, 0.960, 1.00 }, -- Night Elf Sabercat Violet
    textMain = { 0.960, 0.970, 0.990, 1.00 },
    textDim  = { 0.820, 0.855, 0.920, 0.64 },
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

--===========================================================================
-- Единый движок тем MY Forever (SuiteThemes.lua) — 9 общих тем сборки
--===========================================================================
local ST = MDU.SuiteThemes
local SUITE_ORDER, SUITE_THEMES = {}, {}
if ST then
    SUITE_ORDER = ST.ORDER
    for _, tid in ipairs(ST.ORDER) do
        local th = ST.THEMES[tid]
        if th then SUITE_THEMES[tid] = th end
    end
end
MDU.SUITE_ORDER = SUITE_ORDER
MDU.SUITE_THEMES = SUITE_THEMES

local function lerp(a, b, k) return a + (b - a) * k end
local function darken(c, k)
    return { c[1] * k, c[2] * k, c[3] * k, c[4] or 1 }
end
local function lighten(c, k)
    return { lerp(c[1], 1, k), lerp(c[2], 1, k), lerp(c[3], 1, k), c[4] or 1 }
end

-- Перекраска палитры и вариантов кнопок под общую тему
function Theme.ApplySuiteTheme(themeId)
    local t = ST and ST.Get(themeId or "obsidian") or ST.THEMES.obsidian
    if not t then return nil end
    local p = Theme.PALETTE
    p.bgWindow = { t.wall[1], t.wall[2], t.wall[3], 1.00 }
    p.bgWell   = { t.well[1], t.well[2], t.well[3], 0.98 }
    p.bgTile   = { t.tile[1], t.tile[2], t.tile[3], 0.96 }
    p.border   = { t.border[1], t.border[2], t.border[3], t.border[4] or 0.18 }
    p.amber    = { t.edge[1], t.edge[2], t.edge[3], 1.00 }
    p.accent   = { t.accent[1], t.accent[2], t.accent[3], 1.00 }
    p.textMain = { t.text[1], t.text[2], t.text[3], 1.00 }
    p.textDim  = { t.textDim[1], t.textDim[2], t.textDim[3], t.textDim[4] or 0.64 }
    p.emerald  = { 0.220, 0.780, 0.480, 1.00 }
    p.crimson  = { 0.788, 0.298, 0.341, 1.00 }

    local v = Theme.VARIANTS
    if v.slate then
        v.slate.bg   = { t.tile[1], t.tile[2], t.tile[3], 0.95 }
        v.slate.bdr  = { t.border[1], t.border[2], t.border[3], math.max(0.22, t.border[4] or 0.22) }
        v.slate.hBg  = { lighten(t.tile, 0.16)[1], lighten(t.tile, 0.16)[2], lighten(t.tile, 0.16)[3], 0.99 }
        v.slate.hBdr = { lighten(t.border, 0.45)[1], lighten(t.border, 0.45)[2], lighten(t.border, 0.45)[3], 0.62 }
        v.slate.txt  = { t.text[1], t.text[2], t.text[3], 0.96 }
    end
    if v.amber then
        local h = lighten(t.edge, 0.22)
        v.amber.bg   = { t.edge[1], t.edge[2], t.edge[3], 1 }
        v.amber.bdr  = { h[1], h[2], h[3], 1 }
        v.amber.hBg  = { h[1], h[2], h[3], 1 }
        v.amber.hBdr = { lighten(t.edge, 0.45)[1], lighten(t.edge, 0.45)[2], lighten(t.edge, 0.45)[3], 1 }
        v.amber.txt  = { 0.055, 0.045, 0.035, 1 }
    end
    if v.bronze then
        local d = darken(t.wall, 0.72)
        v.bronze.bg   = { d[1], d[2], d[3], 0.96 }
        v.bronze.bdr  = { t.edge[1], t.edge[2], t.edge[3], 0.62 }
        v.bronze.hBg  = { t.wall[1], t.wall[2], t.wall[3], 0.99 }
        v.bronze.hBdr = { lighten(t.edge, 0.22)[1], lighten(t.edge, 0.22)[2], lighten(t.edge, 0.22)[3], 0.92 }
        v.bronze.txt  = { t.text[1], t.text[2], t.text[3], 1 }
    end

    Theme.activeTheme = t
    Theme.activeThemeId = t.id
    return t
end
Theme.ApplySuiteTheme("feral_cat")

function MDU.GetSuiteTheme()
    local id = MDU.db and MDU.db.suiteTheme
    local t = MDU.SuiteThemes and MDU.SuiteThemes.Get(id or "feral_cat")
    return t or Theme.activeTheme
end

function MDU.ThemeNameFor(id)
    local t = MDU.SuiteThemes and MDU.SuiteThemes.Get(id)
    return (t and t.name) or tostring(id or "Forever")
end

function Theme.ApplyFont(fs, weight, size, flags)
    if not fs or not fs.SetFont then return end
    local path = (weight == "bold") and MDU.MEDIA.fontBold or MDU.MEDIA.fontMed
    local sz = size and math.floor(size + 0.5) or 12
    local ok = pcall(fs.SetFont, fs, path, sz, flags or "")
    if not ok then
        pcall(fs.SetFont, fs, STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", sz, flags or "")
    end
    if not flags or flags == "" then
        if fs.SetShadowOffset then pcall(fs.SetShadowOffset, fs, 0, 0) end
        if fs.SetShadowColor then pcall(fs.SetShadowColor, fs, 0, 0, 0, 0) end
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
    if frame.SetBackdropColor then frame:SetBackdropColor(bgR, bgG, bgB, bgA or 0.98) end
    if frame.SetBackdropBorderColor then frame:SetBackdropBorderColor(bR, bG, bB, bA or 0.18) end
end

function Theme.ApplyGlassSkin(frame, cropRightOnly)
    if not frame then return end
    local p = Theme.PALETTE
    Theme.RegisterGlass(frame)
    Theme.ApplyBackdrop(frame, p.bgWindow[1], p.bgWindow[2], p.bgWindow[3], 1.00, p.border[1], p.border[2], p.border[3], 0.24, 1)
    if frame.SetToplevel then pcall(frame.SetToplevel, frame, true) end
    if frame.HookScript and not frame._mduRaiseHooked then
        frame._mduRaiseHooked = true
        frame:HookScript("OnMouseDown", function(self)
            if self.Raise then pcall(self.Raise, self) end
        end)
        frame:HookScript("OnShow", function(self)
            if self.Raise then pcall(self.Raise, self) end
        end)
    end
    if frame.CreateTexture and not frame._mduGlassApplied then
        frame._mduGlassApplied = true
        local solid = frame:CreateTexture(nil, "BACKGROUND", nil, -8)
        solid:SetPoint("TOPLEFT", 1, -1)
        solid:SetPoint("BOTTOMRIGHT", -1, 1)
        if solid.SetColorTexture then
            solid:SetColorTexture(p.bgWindow[1], p.bgWindow[2], p.bgWindow[3], 1)
        else
            solid:SetTexture(TEX_WHITE)
            if solid.SetVertexColor then solid:SetVertexColor(p.bgWindow[1], p.bgWindow[2], p.bgWindow[3], 1) end
        end
        frame._mduSolidUnderlay = solid

        local bg = frame:CreateTexture(nil, "BACKGROUND", nil, 0)
        bg:SetAllPoints(frame)
        bg:SetTexture(MDU.MEDIA.foreverBg)
        if cropRightOnly and bg.SetTexCoord then
            bg:SetTexCoord(0.2291, 1.0, 0.0, 1.0)
        elseif bg.SetTexCoord then
            bg:SetTexCoord(0, 1, 0, 1)
        end
        frame._mduBgTex = bg
    end
end

--===========================================================================
-- Живая перекраска окон при смене темы
--===========================================================================
local GLASS = setmetatable({}, { __mode = "k" })
Theme.GLASS = GLASS

function Theme.RegisterGlass(frame)
    if frame then GLASS[frame] = true end
end

function Theme.RepaintAll()
    local p = Theme.PALETTE
    for f in pairs(GLASS) do
        if f and f.SetBackdropColor then
            pcall(f.SetBackdropColor, f, p.bgWindow[1], p.bgWindow[2], p.bgWindow[3], 1)
            if f.SetBackdropBorderColor then
                pcall(f.SetBackdropBorderColor, f, p.border[1], p.border[2], p.border[3], p.border[4] or 0.24)
            end
            if f._mduSolidUnderlay and f._mduSolidUnderlay.SetColorTexture then
                pcall(f._mduSolidUnderlay.SetColorTexture, f._mduSolidUnderlay,
                    p.bgWindow[1], p.bgWindow[2], p.bgWindow[3], 1)
            end
        end
    end
end

function Theme.ApplyWellSkin(frame)
    if not frame then return end
    local p = Theme.PALETTE
    Theme.ApplyBackdrop(frame, p.bgWell[1], p.bgWell[2], p.bgWell[3], p.bgWell[4], p.border[1], p.border[2], p.border[3], 0.16, 1)
end

function Theme.ApplyTileSkin(frame)
    if not frame then return end
    local p = Theme.PALETTE
    Theme.ApplyBackdrop(frame, p.bgTile[1], p.bgTile[2], p.bgTile[3], p.bgTile[4], p.border[1], p.border[2], p.border[3], 0.24, 1)
end

function Theme.CreatePillBtn(parent, opts, onClick)
    opts = opts or {}
    local b = CreateFrame("Button", nil, parent, BACKDROP_TEMPLATE)
    b:SetSize(opts.width or 96, opts.height or 24)
    b._variant = opts.variant or "slate"
    b._fontSize = opts.fontSize or 11
    b._weight = opts.fontWeight or "semibold"

    local fs = b:CreateFontString(nil, "OVERLAY")
    Theme.ApplyFont(fs, b._weight, b._fontSize)
    fs:SetPoint("LEFT", 8, 0)
    fs:SetPoint("RIGHT", -8, 0)
    fs:SetJustifyH("CENTER")
    if fs.SetWordWrap then fs:SetWordWrap(false) end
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

    function b:SetAdaptiveText(fullText, shortText, threshold)
        local w = (self.GetWidth and self:GetWidth()) or 0
        self:SetPillText((w > 0 and w < (threshold or 160)) and (shortText or fullText) or (fullText or ""))
    end

    b:SetScript("OnEnter", function(self) self._hovered = true; Paint(true) end)
    b:SetScript("OnLeave", function(self) self._hovered = false; Paint(false) end)
    if onClick then b:SetScript("OnClick", onClick) end
    Paint(false)
    return b
end

function Theme.CreateCloseBtn(parent, size, onClick)
    local b = CreateFrame("Button", nil, parent, BACKDROP_TEMPLATE)
    b:SetSize(size or 24, size or 24)
    local icon = b:CreateTexture(nil, "ARTWORK")
    icon:SetSize(12, 12)
    icon:SetPoint("CENTER")
    icon:SetTexture(MDU.MEDIA.close)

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
