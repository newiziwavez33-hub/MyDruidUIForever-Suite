local ADDON_NAME, NS = ...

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
if type(NS) ~= "table" then NS = {} end

-- ============================================================================
-- My Death Note Forever - Core Constants, Design System, DB & State
-- ============================================================================

local BASE_PATH = "Interface\\AddOns\\" .. (ADDON_NAME or "MyDeathNoteForever") .. "\\"

NS.ADDON_NAME = ADDON_NAME or "MyDeathNoteForever"
NS.BRAND_NAME = "My Death Note Forever"
NS.BRAND_SHORT = "MDNF"

NS.TEX = {
    EYE             = "Interface\\Icons\\Spell_Holy_MindVision",
    SKULL           = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_8",
    CHECK_BLIZZ     = "Interface\\Buttons\\UI-CheckBox-Check",
    MINIMAP_BG      = "Interface\\Minimap\\UI-Minimap-Background",
    MINIMAP_BORDER  = "Interface\\Minimap\\MiniMap-TrackingBorder",
    MINIMAP_HL      = "Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight",
    WHITE           = "Interface\\Buttons\\WHITE8X8",
    RASTER = {
        obsidian     = BASE_PATH .. "Textures\\AlertPlate_ObsidianEye.tga",
        crimson      = BASE_PATH .. "Textures\\AlertPlate_CrimsonBlood.tga",
        alliance     = BASE_PATH .. "Textures\\AlertPlate_AllianceRoyal.tga",
        burst        = BASE_PATH .. "Textures\\AlertPlate_SolarBurst.tga",
        glow         = BASE_PATH .. "Textures\\AlertGlow_PulseMask.tga",
        crest        = BASE_PATH .. "Textures\\CrestFrame_Medallion.tga",
        dirPlate     = BASE_PATH .. "Textures\\DirArrowPlate_Compact.tga",
        compassArrow = BASE_PATH .. "Textures\\CompassArrow_EyeOfGod.tga",
        compassRing  = BASE_PATH .. "Textures\\CompassRing_Bezel.tga",
    },
    UI = {
        brandIcon = BASE_PATH .. "Textures\\UI\\Brand_Icon.tga",
        logoBadge = BASE_PATH .. "Textures\\UI\\Logo_Badge.tga",
        list      = BASE_PATH .. "Textures\\EUI\\list.png",
        gear      = BASE_PATH .. "Textures\\EUI\\settings.png",
        clock     = BASE_PATH .. "Textures\\EUI\\person.png",
        bars      = BASE_PATH .. "Textures\\UI\\Icon_Bars.tga",
        book      = BASE_PATH .. "Textures\\EUI\\impexp.png",
        target    = BASE_PATH .. "Textures\\EUI\\target.png",
        search    = BASE_PATH .. "Textures\\EUI\\filter.png",
        filter    = BASE_PATH .. "Textures\\EUI\\filter.png",
        chevron   = BASE_PATH .. "Textures\\EUI\\chevron.png",
        guilds    = BASE_PATH .. "Textures\\EUI\\guilds.png",
        radarScan = BASE_PATH .. "Textures\\EUI\\scan.png",
        check     = BASE_PATH .. "Textures\\UI\\Icon_Check.tga",
        info      = BASE_PATH .. "Textures\\EUI\\info.png",
        close     = BASE_PATH .. "Textures\\EUI\\close.png",
        edit      = BASE_PATH .. "Textures\\EUI\\edit.png",
        coords    = BASE_PATH .. "Textures\\EUI\\coords.png",
        delete    = BASE_PATH .. "Textures\\EUI\\delete.png",
        resize    = BASE_PATH .. "Textures\\EUI\\resize.png",
        inspect   = BASE_PATH .. "Textures\\EUI\\inspect.png",
        undo      = BASE_PATH .. "Textures\\EUI\\undo.png",
        sync      = BASE_PATH .. "Textures\\EUI\\sync.png",
        pill20      = BASE_PATH .. "Textures\\EUI\\pill-20.tga",
        pill10      = BASE_PATH .. "Textures\\EUI\\pill-10.tga",
        circle16    = BASE_PATH .. "Textures\\EUI\\circle-16.tga",
        circle14    = BASE_PATH .. "Textures\\EUI\\circle-14.tga",
        toggleTrack = BASE_PATH .. "Textures\\EUI\\Toggle_Track.tga",
        toggleKnob  = BASE_PATH .. "Textures\\EUI\\Toggle_Knob.tga",
        circleMask  = BASE_PATH .. "Textures\\EUI\\Circle_Mask.tga",
        fadeRight   = BASE_PATH .. "Textures\\EUI\\fade-right.tga",
        foreverBg = BASE_PATH .. "Textures\\EUI\\mdnf-bg-forever.png",
        dotGlow   = BASE_PATH .. "Textures\\UI\\Dot_Glow.tga",
    },
    ROUNDED = {
        R4 = {
            fillTL = BASE_PATH .. "Textures\\UI\\R4_Fill_TL.tga",
            fillTR = BASE_PATH .. "Textures\\UI\\R4_Fill_TR.tga",
            fillBL = BASE_PATH .. "Textures\\UI\\R4_Fill_BL.tga",
            fillBR = BASE_PATH .. "Textures\\UI\\R4_Fill_BR.tga",
            bdrTL  = BASE_PATH .. "Textures\\UI\\R4_Bdr_TL.tga",
            bdrTR  = BASE_PATH .. "Textures\\UI\\R4_Bdr_TR.tga",
            bdrBL  = BASE_PATH .. "Textures\\UI\\R4_Bdr_BL.tga",
            bdrBR  = BASE_PATH .. "Textures\\UI\\R4_Bdr_BR.tga",
        },
        R6 = {
            fillTL = BASE_PATH .. "Textures\\UI\\R6_Fill_TL.tga",
            fillTR = BASE_PATH .. "Textures\\UI\\R6_Fill_TR.tga",
            fillBL = BASE_PATH .. "Textures\\UI\\R6_Fill_BL.tga",
            fillBR = BASE_PATH .. "Textures\\UI\\R6_Fill_BR.tga",
            bdrTL  = BASE_PATH .. "Textures\\UI\\R6_Bdr_TL.tga",
            bdrTR  = BASE_PATH .. "Textures\\UI\\R6_Bdr_TR.tga",
            bdrBL  = BASE_PATH .. "Textures\\UI\\R6_Bdr_BL.tga",
            bdrBR  = BASE_PATH .. "Textures\\UI\\R6_Bdr_BR.tga",
        },
    },
}

NS.BACKDROP_TEMPLATE = BackdropTemplateMixin and "BackdropTemplate" or nil

NS.DEFAULT_SETTINGS = {
    enabled                = true,
    language               = "auto", -- "auto" | "ru" | "en"
    themePreset            = "obsidian", -- общая тема сборки (SuiteThemes)
    autoAddKillers         = true,
    autoWho                = true,
    autoInspect            = true,
    whoInterval            = 12,
    notifyOnlineChange     = true,
    worldMarker            = true,
    showWorldMapPins       = true,
    clearMapPinsPerSession = true,
    autoOpenKillersOnDeath = false,
    markerStyle            = "skull",
    markerScale            = 1.0,
    raidSkull              = true,
    alertSound             = true,
    alertBanner            = true,
    hostileFactionAlert    = true,
    stealthAlert           = true,
    soundFaction           = true,
    soundKiller            = true,
    soundOnline            = true,
    showRadar              = false,
    showMinimap            = true,
    boostNameplateRange    = true,
    announceGeneral        = false,
    announceGuild          = false,
    announceWhisper        = false,
    whisperTarget          = "",
    minimapAngle           = 250,
    mainSize               = { 880, 560 },
    killersSize            = { 620, 560 },
    radarWidth             = 340,
}

NS.CLASS_HEX = {
    WARRIOR     = "ffc79c6e",
    PALADIN     = "fff58cba",
    HUNTER      = "ffabd473",
    ROGUE       = "fffff569",
    PRIEST      = "ffffffff",
    DEATHKNIGHT = "ffc41f3b",
    SHAMAN      = "ff0070de",
    MAGE        = "ff3fc7eb",
    WARLOCK     = "ff8788ee",
    MONK        = "ff00ff96",
    DRUID       = "ffff7d0a",
    DEMONHUNTER = "ffa330c9",
    EVOKER      = "ff33937f",
}

NS.CLASS_NAMES_RU = {
    WARRIOR     = "воин",
    PALADIN     = "паладин",
    HUNTER      = "охотник",
    ROGUE       = "разбойник",
    PRIEST      = "жрец",
    DEATHKNIGHT = "рыцарь смерти",
    SHAMAN      = "шаман",
    MAGE        = "маг",
    WARLOCK     = "чернокнижник",
    MONK        = "монах",
    DRUID       = "друид",
    DEMONHUNTER = "охотник на демонов",
    EVOKER      = "пробудитель",
}

NS.CLASS_NAMES_EN = {
    WARRIOR     = "warrior",
    PALADIN     = "paladin",
    HUNTER      = "hunter",
    ROGUE       = "rogue",
    PRIEST      = "priest",
    DEATHKNIGHT = "death knight",
    SHAMAN      = "shaman",
    MAGE        = "mage",
    WARLOCK     = "warlock",
    MONK        = "monk",
    DRUID       = "druid",
    DEMONHUNTER = "demon hunter",
    EVOKER      = "evoker",
}

--- Resolve effective UI language ("ru" or "en") from settings and client locale.
function NS.GetLang()
    local pref = _G.MyDeathNoteForeverDB and _G.MyDeathNoteForeverDB.settings and _G.MyDeathNoteForeverDB.settings.language
    if pref == "ru" or pref == "en" then
        return pref
    end
    local loc = (GetLocale and GetLocale()) or (C_CVar and C_CVar.GetCVar and C_CVar.GetCVar("textLocale")) or "enUS"
    if type(loc) == "string" and string.lower(loc):find("^ru") then
        return "ru"
    end
    return "en"
end

--- Bilingual selector helper (returns Russian or English string based on GetLang()).
function NS.L(ruText, enText)
    if NS.GetLang() == "ru" then
        return ruText
    end
    return enText or ruText
end

local STATUS_EN_MAP = {
    ["Не рядом"]               = "Out of range",
    ["Недоступен"]             = "Unavailable",
    ["Открыт осмотр"]          = "Inspect open",
    ["Осмотр..."]              = "Inspecting...",
    ["Враг (осм. запр.)"]      = "Enemy (inspect blocked)",
    ["Осм. недоступен"]        = "Inspect unavailable",
    ["Осм. закр. (враг)"]      = "Enemy (inspect blocked)",
    ["Осм. запр."]             = "Inspect blocked",
    ["Рядом в мире!"]          = "Nearby!",
    ["Повержен рядом"]         = "Killed nearby",
    ["Убил вас!"]              = "Killed you!",
    ["Повержен в бою"]         = "Killed in combat",
    [">28м"]                   = ">28m",
    ["<10м"]                   = "<10m",
    ["<25м"]                   = "<25m",
    ["<28м"]                   = "<28m",
    ["<40м"]                   = "<40m",
    [">40м"]                   = ">40m",
    ["Не в сети"]              = "Offline",
    ["В сети"]                 = "Online",
    ["Добавлен вручную"]       = "Added manually",
    ["Неизвестно"]             = "Unknown",
}

function NS.TranslateStatusText(txt)
    if not txt or txt == "" or NS.GetLang() == "ru" then return txt end
    if STATUS_EN_MAP[txt] then return STATUS_EN_MAP[txt] end
    local out = txt:gsub("(%d+)м", "%1m"):gsub("Перенесён из ", "Migrated from ")
    return out
end

NS.SLOT_MOD_GS = {
    INVTYPE_HEAD           = 1.0,
    INVTYPE_NECK           = 0.5625,
    INVTYPE_SHOULDER       = 0.75,
    INVTYPE_CLOAK          = 0.5625,
    INVTYPE_CHEST          = 1.0,
    INVTYPE_ROBE           = 1.0,
    INVTYPE_WAIST          = 0.75,
    INVTYPE_LEGS           = 1.0,
    INVTYPE_FEET           = 0.75,
    INVTYPE_WRIST          = 0.5625,
    INVTYPE_HAND           = 0.75,
    INVTYPE_FINGER         = 0.5625,
    INVTYPE_TRINKET        = 0.5625,
    INVTYPE_2HWEAPON       = 2.0,
    INVTYPE_WEAPONMAINHAND = 1.0,
    INVTYPE_WEAPONOFFHAND  = 1.0,
    INVTYPE_WEAPON         = 1.0,
    INVTYPE_SHIELD         = 1.0,
    INVTYPE_HOLDABLE       = 1.0,
    INVTYPE_RANGED         = 0.3164,
    INVTYPE_RANGEDRIGHT    = 0.3164,
    INVTYPE_THROWN         = 0.3164,
    INVTYPE_RELIC          = 0.3164,
}

NS.QUALITY_SCALE = {
    [0] = 0.005,
    [1] = 0.005,
    [2] = 0.75,
    [3] = 1.0,
    [4] = 1.30,
    [5] = 1.65,
    [6] = 1.69,
    [7] = 1.0,
}

local CYR_UPPER_TO_LOWER = {
    ["А"]="а",["Б"]="б",["В"]="в",["Г"]="г",["Д"]="д",["Е"]="е",["Ё"]="ё",
    ["Ж"]="ж",["З"]="з",["И"]="и",["Й"]="й",["К"]="к",["Л"]="л",["М"]="м",
    ["Н"]="н",["О"]="о",["П"]="п",["Р"]="р",["С"]="с",["Т"]="т",["У"]="у",
    ["Ф"]="ф",["Х"]="х",["Ц"]="ц",["Ч"]="ч",["Ш"]="ш",["Щ"]="щ",["Ъ"]="ъ",
    ["Ы"]="ы",["Ь"]="ь",["Э"]="э",["Ю"]="ю",["Я"]="я",
}

-- ============================================================================
-- Safety, Secret-Value Guards & Helpers
-- ============================================================================

local function IsSecret(v)
    if v == nil then return false end
    if issecretvalue and issecretvalue(v) then return true end
    if canaccessvalue and not canaccessvalue(v) then return true end
    return false
end
NS.IsSecret = IsSecret

local function SafeStr(v)
    if v == nil or IsSecret(v) or type(v) ~= "string" then
        return nil
    end
    return v
end
NS.SafeStr = SafeStr

local function NonEmptyStr(v)
    local s = SafeStr(v)
    if s and s ~= "" then
        return s
    end
    return nil
end
NS.NonEmptyStr = NonEmptyStr

local function SafeNum(v)
    if v == nil or IsSecret(v) or type(v) ~= "number" then
        return nil
    end
    if v ~= v or v == math.huge or v == -math.huge then
        return nil
    end
    return v
end
NS.SafeNum = SafeNum

local function SafeBool(v)
    if v == nil or IsSecret(v) then
        return nil
    end
    if v == true or v == 1 then return true end
    if v == false then return false end
    return nil
end
NS.SafeBool = SafeBool

local function WipeTable(t)
    if type(t) ~= "table" then return end
    if wipe then
        wipe(t)
    else
        for k in pairs(t) do
            t[k] = nil
        end
    end
end
NS.WipeTable = WipeTable

local function SafeRegisterEvent(frame, eventName, unitFilter)
    if not frame or not eventName then return false end
    if unitFilter and frame.RegisterUnitEvent then
        local ok = pcall(frame.RegisterUnitEvent, frame, eventName, unitFilter)
        if ok then return true end
    end
    if frame.RegisterEvent then
        local ok = pcall(frame.RegisterEvent, frame, eventName)
        return ok
    end
    return false
end
NS.SafeRegisterEvent = SafeRegisterEvent

local function PlaySoundSafe(soundKitOrId, channel)
    if not PlaySound or not soundKitOrId then return end
    pcall(PlaySound, soundKitOrId, channel or "SFX")
end
NS.PlaySoundSafe = PlaySoundSafe

local function IsPlateForbidden(plate)
    if not plate then return true end
    if plate.IsForbidden then
        local ok, forb = pcall(plate.IsForbidden, plate)
        if not ok or SafeBool(forb) == true then
            return true
        end
    end
    return false
end
NS.IsPlateForbidden = IsPlateForbidden

local function GetPlateUnit(plate)
    if IsPlateForbidden(plate) then return nil end
    local cached = NS.State and NS.State.plateUnits and NS.State.plateUnits[plate]
    local raw = cached or plate.namePlateUnitToken or (plate.UnitFrame and plate.UnitFrame.unit)
    return NonEmptyStr(raw)
end
NS.GetPlateUnit = GetPlateUnit

local function SetSolidColor(tex, r, g, b, a)
    if not tex then return end
    if tex.SetColorTexture then
        tex:SetColorTexture(r, g, b, a or 1)
    elseif tex.SetTexture then
        tex:SetTexture(NS.TEX.WHITE)
        if tex.SetVertexColor then
            tex:SetVertexColor(r, g, b, a or 1)
        end
    end
end
NS.SetSolidColor = SetSolidColor

-- ============================================================================
-- EllesmereUI Forever Design System (Warm Charcoal #120f0c + Soft Bronze #dca77f)
-- ============================================================================

local Theme = {
    FONTS = {
        regular  = BASE_PATH .. "Fonts\\FiraSans_Medium.ttf",
        semibold = BASE_PATH .. "Fonts\\FiraSans_Medium.ttf",
        bold     = BASE_PATH .. "Fonts\\FiraSans_Bold.ttf",
    },
    PALETTE = {
        bgWindow     = { 0.055, 0.071, 0.102, 0.97 }, -- #0e121a Midnight Obsidian Slate
        bgWindowBot  = { 0.043, 0.055, 0.082, 0.98 }, -- #0b0e15 Deep Slate
        bgHeader     = { 0.039, 0.051, 0.078, 0.99 }, -- #0a0d14 Midnight Header
        bgWell       = { 0.031, 0.039, 0.063, 0.98 }, -- #080a10 Recessed Table Well
        bgRowAlt     = { 0.000, 0.000, 0.000, 0.22 }, -- Deep row stripe
        bgRowHover   = { 1.000, 1.000, 1.000, 0.07 }, -- Subtle crisp hover
        bgRowSel     = { 0.788, 0.298, 0.341, 0.18 }, -- Subtle Crimson-Ember #c94c57 wash
        border       = { 0.720, 0.780, 0.920, 0.14 }, -- Cool steel translucent hairline
        borderLight  = { 0.863, 0.655, 0.498, 0.48 }, -- #dca77f warm gold highlight border
        divider      = { 0.750, 0.820, 0.950, 0.10 },
        textPrimary  = { 1.000, 1.000, 1.000, 0.96 },
        textMuted    = { 0.820, 0.855, 0.920, 0.56 },
        amberAccent  = { 0.863, 0.655, 0.498, 1.00 }, -- #dca77f Warm Amber-Gold accent
        blueCheckbox = { 0.788, 0.298, 0.341, 1.00 }, -- #c94c57 Crimson-Ember toggle fill
        tealSpark    = { 0.788, 0.298, 0.341, 0.85 }, -- #c94c57 Crimson edge glint
    },
    VARIANTS = {
        -- Deep Midnight Slate neutral button
        slate = {
            top = { 0.094, 0.118, 0.165, 0.94 }, bot = { 0.068, 0.086, 0.125, 0.94 },
            bdr = { 0.800, 0.850, 0.960, 0.22 }, hi  = { 1.000, 1.000, 1.000, 0.08 },
            hTop= { 0.145, 0.180, 0.245, 0.98 }, hBot= { 0.105, 0.132, 0.185, 0.98 },
            hBdr= { 0.880, 0.920, 1.000, 0.42 }, txt = { 0.960, 0.970, 0.990, 0.92 },
        },
        -- Forever signature active pill (#dca77f soft bronze, dark contrasting text)
        amber = {
            top = { 0.902, 0.706, 0.553, 1.00 }, bot = { 0.820, 0.608, 0.451, 1.00 },
            bdr = { 0.960, 0.790, 0.650, 1.00 }, hi  = { 1.000, 0.920, 0.840, 0.42 },
            hTop= { 0.945, 0.765, 0.620, 1.00 }, hBot= { 0.875, 0.671, 0.514, 1.00 },
            hBdr= { 1.000, 0.880, 0.760, 1.00 }, txt = { 0.069, 0.058, 0.047, 1.00 },
        },
        -- Refined EUI dark tinted buttons (quiet charcoal fill + refined accent border)
        emerald = {
            top = { 0.090, 0.220, 0.155, 0.94 }, bot = { 0.065, 0.165, 0.115, 0.94 },
            bdr = { 0.180, 0.720, 0.480, 0.65 }, hi  = { 0.300, 0.880, 0.620, 0.18 },
            hTop= { 0.115, 0.280, 0.195, 0.98 }, hBot= { 0.085, 0.215, 0.150, 0.98 },
            hBdr= { 0.280, 0.860, 0.600, 0.90 }, txt = { 0.840, 0.980, 0.910, 1.00 },
        },
        bronze = {
            top = { 0.196, 0.149, 0.110, 0.94 }, bot = { 0.145, 0.110, 0.080, 0.94 },
            bdr = { 0.863, 0.655, 0.498, 0.58 }, hi  = { 0.940, 0.760, 0.600, 0.18 },
            hTop= { 0.255, 0.196, 0.145, 0.98 }, hBot= { 0.192, 0.145, 0.106, 0.98 },
            hBdr= { 0.940, 0.740, 0.580, 0.88 }, txt = { 0.960, 0.860, 0.760, 1.00 },
        },
        indigo = {
            top = { 0.118, 0.137, 0.180, 0.94 }, bot = { 0.088, 0.102, 0.135, 0.94 },
            bdr = { 0.420, 0.560, 0.780, 0.52 }, hi  = { 0.550, 0.720, 0.960, 0.14 },
            hTop= { 0.155, 0.180, 0.235, 0.98 }, hBot= { 0.115, 0.135, 0.180, 0.98 },
            hBdr= { 0.580, 0.740, 0.960, 0.82 }, txt = { 0.880, 0.930, 1.000, 1.00 },
        },
        blue = {
            top = { 0.086, 0.165, 0.204, 0.94 }, bot = { 0.063, 0.125, 0.157, 0.94 },
            bdr = { 0.239, 0.663, 0.769, 0.62 }, hi  = { 0.400, 0.840, 0.940, 0.18 },
            hTop= { 0.115, 0.220, 0.270, 0.98 }, hBot= { 0.085, 0.168, 0.210, 0.98 },
            hBdr= { 0.360, 0.800, 0.920, 0.90 }, txt = { 0.880, 0.975, 1.000, 1.00 },
        },
        violet = {
            top = { 0.165, 0.125, 0.195, 0.94 }, bot = { 0.125, 0.094, 0.148, 0.94 },
            bdr = { 0.620, 0.460, 0.780, 0.56 }, hi  = { 0.760, 0.600, 0.940, 0.16 },
            hTop= { 0.215, 0.165, 0.255, 0.98 }, hBot= { 0.165, 0.125, 0.195, 0.98 },
            hBdr= { 0.780, 0.620, 0.940, 0.85 }, txt = { 0.940, 0.900, 1.000, 1.00 },
        },
        crimson = {
            top = { 0.255, 0.095, 0.105, 0.94 }, bot = { 0.190, 0.068, 0.078, 0.94 },
            bdr = { 0.820, 0.280, 0.320, 0.62 }, hi  = { 0.960, 0.460, 0.500, 0.16 },
            hTop= { 0.340, 0.125, 0.138, 0.98 }, hBot= { 0.255, 0.092, 0.102, 0.98 },
            hBdr= { 0.960, 0.380, 0.420, 0.90 }, txt = { 1.000, 0.900, 0.910, 1.00 },
        },
    },
}
NS.Theme = Theme

--===========================================================================
-- Единый движок тем MY Forever (SuiteThemes.lua): 9 общих тем сборки
--===========================================================================
do
    local ST = NS.SuiteThemes
    if ST then
        local ORDER, PRESETS = {}, {}
        for _, tid in ipairs(ST.ORDER) do
            local th = ST.THEMES[tid]
            if th then
                ORDER[#ORDER + 1] = tid
                PRESETS[tid] = {
                    id = th.id, label = th.name, name = th.name, desc = th.desc,
                    bg = th.bg, edge = th.edge, accent = th.accent,
                    wall = th.wall, deep = th.deep, well = th.well, tile = th.tile,
                    border = th.border, text = th.text, textDim = th.textDim,
                    glow = th.glow, artTint = th.artTint,
                }
            end
        end
        Theme.SUITE_ORDER = ORDER
        Theme.SUITE_THEMES = PRESETS
        Theme.PRESET_ORDER = ORDER
        Theme.PRESETS = PRESETS

        local function lerp(a, b, k) return a + (b - a) * k end
        local function lighten(c, k)
            return { lerp(c[1], 1, k), lerp(c[2], 1, k), lerp(c[3], 1, k), c[4] or 1 }
        end

        function Theme.ApplySuiteTheme(themeId)
            local t = ST.Get(themeId or "obsidian")
            if not t then return nil end
            local p = Theme.PALETTE
            p.bgWindow    = { t.wall[1], t.wall[2], t.wall[3], 0.97 }
            p.bgWindowBot = { t.deep[1], t.deep[2], t.deep[3], 0.98 }
            p.bgHeader    = { t.deep[1], t.deep[2], t.deep[3], 0.99 }
            p.bgWell      = { t.well[1], t.well[2], t.well[3], 0.98 }
            p.border      = { t.border[1], t.border[2], t.border[3], 0.15 }
            p.borderLight = { t.edge[1], t.edge[2], t.edge[3], 0.48 }
            p.amberAccent = { t.edge[1], t.edge[2], t.edge[3], 1.00 }
            p.textPrimary = { t.text[1], t.text[2], t.text[3], 0.96 }
            p.textMuted   = { t.textDim[1], t.textDim[2], t.textDim[3], 0.58 }
            p.divider     = { t.border[1], t.border[2], t.border[3], 0.12 }
            p.bgRowSel    = { t.edge[1], t.edge[2], t.edge[3], 0.16 }
            p.blueCheckbox= { t.accent[1], t.accent[2], t.accent[3], 1.00 }
            p.tealSpark   = { t.glow[1], t.glow[2], t.glow[3], 0.85 }

            local v = Theme.VARIANTS
            if v.slate then
                v.slate.top  = { t.tile[1], t.tile[2], t.tile[3], 0.94 }
                v.slate.bot  = { t.well[1], t.well[2], t.well[3], 0.94 }
                v.slate.bdr  = { t.border[1], t.border[2], t.border[3], 0.26 }
                local hot = lighten(t.tile, 0.10)
                v.slate.hTop = { hot[1], hot[2], hot[3], 0.98 }
                v.slate.hBot = { hot[1] * 0.88, hot[2] * 0.88, hot[3] * 0.88, 0.98 }
                v.slate.hBdr = { t.edge[1], t.edge[2], t.edge[3], 0.42 }
                v.slate.txt  = { t.text[1], t.text[2], t.text[3], 0.95 }
            end
            if v.amber then
                local h = lighten(t.edge, 0.22)
                v.amber.top  = { t.edge[1], t.edge[2], t.edge[3], 1 }
                v.amber.bot  = { t.edge[1] * 0.86, t.edge[2] * 0.86, t.edge[3] * 0.86, 1 }
                v.amber.bdr  = { h[1], h[2], h[3], 1 }
                v.amber.hTop = { h[1], h[2], h[3], 1 }
                v.amber.hBot = { h[1] * 0.94, h[2] * 0.94, h[3] * 0.94, 1 }
                v.amber.txt  = { 0.05, 0.045, 0.04, 1 }
            end
            -- дополнительные акцентные варианты кнопок (эмеральд/индиго/синий/фиолетовый/багровый)
            local function paintVariant(name, base, bdrCol)
                local vv = v[name]
                if not vv then return end
                vv.top  = { base[1], base[2], base[3], 0.94 }
                vv.bot  = { base[1] * 0.78, base[2] * 0.78, base[3] * 0.78, 0.94 }
                vv.bdr  = { bdrCol[1], bdrCol[2], bdrCol[3], 0.62 }
                vv.hi   = { 1, 1, 1, 0.10 }
                vv.hTop = { lighten(base, 0.18)[1], lighten(base, 0.18)[2], lighten(base, 0.18)[3], 0.98 }
                vv.hBot = { lighten(base, 0.10)[1], lighten(base, 0.10)[2], lighten(base, 0.10)[3], 0.98 }
                vv.hBdr = { lighten(bdrCol, 0.20)[1], lighten(bdrCol, 0.20)[2], lighten(bdrCol, 0.20)[3], 0.90 }
                vv.txt  = { 0.96, 0.97, 0.99, 0.95 }
            end
            paintVariant("emerald", t.accent, t.glow)
            paintVariant("indigo",  t.tile,   t.border)
            paintVariant("blue",    t.well,   t.edge)
            paintVariant("violet",  t.deep,   t.glow)
            paintVariant("crimson", { t.edge[1] * 0.85, t.edge[2] * 0.30, t.edge[3] * 0.32 }, t.edge)

            if v.bronze then
                v.bronze.top  = { t.wall[1] * 0.82, t.wall[2] * 0.82, t.wall[3] * 0.82, 0.96 }
                v.bronze.bot  = { t.wall[1], t.wall[2], t.wall[3], 0.96 }
                v.bronze.bdr  = { t.edge[1], t.edge[2], t.edge[3], 0.60 }
                v.bronze.hBdr = { lighten(t.edge, 0.22)[1], lighten(t.edge, 0.22)[2], lighten(t.edge, 0.22)[3], 0.90 }
                v.bronze.txt  = { t.text[1], t.text[2], t.text[3], 1 }
            end
            Theme.activeTheme = t
            Theme.activeThemeId = t.id
            return t
        end
        Theme.ApplySuiteTheme("obsidian")
    end

    function NS.GetSuiteTheme()
        local id = _G.MyDruidUIForeverDB and _G.MyDruidUIForeverDB.suiteTheme
        if not id and _G.MyDeathNoteForeverDB then
            local d = _G.MyDeathNoteForeverDB
            id = (d.settings and d.settings.themePreset) or d.suiteTheme
        end
        if NS.SuiteThemes then return NS.SuiteThemes.Get(id or "obsidian") end
        return Theme.activeTheme
    end

    -- Автоприменение сохранённой темы после загрузки аддона (Theme.lua грузится первым)
    do
        local ef = CreateFrame("Frame")
        ef:RegisterEvent("ADDON_LOADED")
        ef:SetScript("OnEvent", function(self, _, name)
            if name ~= ADDON_NAME then return end
            self:UnregisterEvent("ADDON_LOADED")
            local d = _G.MyDeathNoteForeverDB
            local id = d and ((d.settings and d.settings.themePreset) or d.suiteTheme)
            if type(id) == "string" and Theme.ApplySuiteTheme then
                pcall(Theme.ApplySuiteTheme, id)
            end
        end)
    end

    -- Публичная смена темы: перекрашивает окна и обновляет списки без перезагрузки
    function NS.ApplySuiteThemeAndRefresh(themeId)
        local t = Theme.ApplySuiteTheme and Theme.ApplySuiteTheme(themeId)
        if t then
            if _G.MyDeathNoteForeverDB then
                _G.MyDeathNoteForeverDB.suiteTheme = t.id
                if _G.MyDeathNoteForeverDB.settings then _G.MyDeathNoteForeverDB.settings.themePreset = t.id end
            end
            if _G.MyDruidUIForeverDB then _G.MyDruidUIForeverDB.suiteTheme = t.id end
        end
        if NS.RefreshUI then pcall(NS.RefreshUI) end
        if NS.RefreshRadarUI then pcall(NS.RefreshRadarUI) end
        if NS.RefreshKillersUI then pcall(NS.RefreshKillersUI) end
        if NS.mainFrame and t then
            local p = Theme.PALETTE
            if NS.mainFrame.SetBackdropColor then
                pcall(NS.mainFrame.SetBackdropColor, NS.mainFrame, p.bgWindow[1], p.bgWindow[2], p.bgWindow[3], 0.97)
            end
            if NS.mainFrame.SetBackdropBorderColor then
                pcall(NS.mainFrame.SetBackdropBorderColor, NS.mainFrame, p.borderLight[1], p.borderLight[2], p.borderLight[3], 0.48)
            end
        end
        return t
    end
end

function Theme.ApplyFont(obj, weight, size, flags)
    if not obj then return end
    local path = Theme.FONTS[weight or "regular"] or Theme.FONTS.regular
    local sz = size and math.floor(size + 0.5) or 12
    local wantShadow = false
    local realFlags = flags or ""
    if realFlags == "SHADOW" then
        wantShadow = true
        realFlags = ""
    end
    if obj.SetFont then
        local ok, applied = pcall(obj.SetFont, obj, path, sz, realFlags)
        if not ok or applied == false then
            local fb = _G.STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
            pcall(obj.SetFont, obj, fb, sz, realFlags)
        end
    end
    if not (realFlags ~= "" and realFlags:find("OUTLINE", 1, true)) then
        if obj.SetShadowOffset then pcall(obj.SetShadowOffset, obj, wantShadow and 1 or 0, wantShadow and -1 or 0) end
        if obj.SetShadowColor then pcall(obj.SetShadowColor, obj, 0, 0, 0, wantShadow and 0.65 or 0) end
    end
end

function Theme.MeasureTextWidth(fs)
    if not fs then return 0 end
    if fs.GetUnboundedStringWidth then
        local ok, raw = pcall(fs.GetUnboundedStringWidth, fs)
        local n = ok and SafeNum(raw)
        if n then return n end
    end
    if fs.GetStringWidth then
        local ok, raw = pcall(fs.GetStringWidth, fs)
        local n = ok and SafeNum(raw)
        if n then return n end
    end
    return 0
end

function Theme.FitFontToWidth(fs, maxW, weight, baseSize, minSize, flags)
    if not fs then return end
    local sz = baseSize or 12
    local lo = minSize or 9.0
    Theme.ApplyFont(fs, weight, sz, flags)
    if maxW and maxW > 0 then
        local sw = Theme.MeasureTextWidth(fs)
        while sw and sw > maxW and sz > lo do
            sz = math.max(lo, sz - 0.5)
            Theme.ApplyFont(fs, weight, sz, flags)
            sw = Theme.MeasureTextWidth(fs)
            if sz <= lo then break end
        end
    end
end

if CreateFont then
    pcall(function()
        local specs = {
            { "MyDeathNoteForeverFont_Regular",  "regular",  12, "" },
            { "MyDeathNoteForeverFont_Small",    "regular",  11, "" },
            { "MyDeathNoteForeverFont_SemiBold", "semibold", 12, "" },
            { "MyDeathNoteForeverFont_Bold",     "bold",     13, "" },
            { "MyDeathNoteForeverFont_Title",    "bold",     15, "" },
        }
        for i = 1, #specs do
            local s = specs[i]
            local fo = _G[s[1]] or CreateFont(s[1])
            if fo then
                Theme.ApplyFont(fo, s[2], s[3], s[4])
            end
        end
    end)
end

function Theme.ApplyGradient(tex, orientation, minR, minG, minB, minA, maxR, maxG, maxB, maxA)
    if not tex then return end
    if tex.SetColorTexture then
        tex:SetColorTexture(1, 1, 1, 1)
    elseif tex.SetTexture then
        tex:SetTexture(NS.TEX.WHITE)
    end
    if CreateColor and tex.SetGradient then
        local okMin, cMin = pcall(CreateColor, minR, minG, minB, minA)
        local okMax, cMax = pcall(CreateColor, maxR, maxG, maxB, maxA)
        if okMin and okMax and cMin and cMax then
            pcall(tex.SetGradient, tex, orientation or "VERTICAL", cMin, cMax)
            return
        end
    elseif tex.SetGradientAlpha then
        local okG = pcall(tex.SetGradientAlpha, tex, orientation or "VERTICAL", minR, minG, minB, minA, maxR, maxG, maxB, maxA)
        if okG then return end
    end
    SetSolidColor(tex, (minR + maxR) * 0.5, (minG + maxG) * 0.5, (minB + maxB) * 0.5, math.max(minA, maxA))
end

local function ApplyVerticalGradient(tex, minR, minG, minB, minA, maxR, maxG, maxB, maxA)
    Theme.ApplyGradient(tex, "VERTICAL", minR, minG, minB, minA, maxR, maxG, maxB, maxA)
end
NS.ApplyVerticalGradient = ApplyVerticalGradient

function Theme.ApplyHorizontalGradient(tex, leftR, leftG, leftB, leftA, rightR, rightG, rightB, rightA)
    Theme.ApplyGradient(tex, "HORIZONTAL", leftR, leftG, leftB, leftA, rightR, rightG, rightB, rightA)
end

function Theme.CreateDivider(parent, alpha)
    if not parent or not parent.CreateTexture then return nil end
    local line = parent:CreateTexture(nil, "BORDER")
    line:SetHeight(1)
    SetSolidColor(line, 0.165, 0.196, 0.282, alpha or 0.90)
    return line
end

--- Apply crisp 9-slice 4px or 6px Google/Apple rounded rectangle skin with hairline border.
function Theme.SetRoundedBoxColors(f, bgR, bgG, bgB, bgA, bdrR, bdrG, bdrB, bdrA)
    local rb = f and f._mdnfRounded
    if not rb then return end
    if bgR then
        for i = 1, #rb.fills do
            local tex = rb.fills[i]
            if tex.SetVertexColor then tex:SetVertexColor(bgR, bgG, bgB, bgA or 1) end
        end
    end
    if bdrR then
        for i = 1, #rb.bdrs do
            local tex = rb.bdrs[i]
            if tex.SetVertexColor then tex:SetVertexColor(bdrR, bdrG, bdrB, bdrA or 1) end
        end
    end
end

function Theme.ApplyRoundedBox(f, opts)
    if not f or not f.CreateTexture then return end
    opts = opts or {}
    local radius = (opts.radius == 6) and "R6" or "R4"
    local pack = NS.TEX.ROUNDED[radius]
    local cap = opts.cap or 8

    local bgR = opts.bgR or 0.078
    local bgG = opts.bgG or 0.094
    local bgB = opts.bgB or 0.141
    local bgA = opts.bgA or 0.96
    local bdrR = opts.bdrR or 0.165
    local bdrG = opts.bdrG or 0.196
    local bdrB = opts.bdrB or 0.282
    local bdrA = opts.bdrA or 1.0

    if not f._mdnfRounded then
        if f.SetBackdrop then pcall(f.SetBackdrop, f, nil) end
        local rb = { radius = (opts.radius == 6) and 6 or 4, fills = {}, bdrs = {} }

        local function makeCorner(layer, subLvl, texPath, u1, u2, v1, v2, p1, p2)
            local t = f:CreateTexture(nil, layer, nil, subLvl)
            t:SetSize(cap, cap)
            t:SetPoint(p1, f, p2, 0, 0)
            t:SetTexture(texPath)
            t:SetTexCoord(u1, u2, v1, v2)
            return t
        end

        local fTL = makeCorner("BACKGROUND", -3, pack.fillTL, 0, 0.5, 0, 0.5, "TOPLEFT", "TOPLEFT")
        local fTR = makeCorner("BACKGROUND", -3, pack.fillTR, 0.5, 1, 0, 0.5, "TOPRIGHT", "TOPRIGHT")
        local fBL = makeCorner("BACKGROUND", -3, pack.fillBL, 0, 0.5, 0.5, 1, "BOTTOMLEFT", "BOTTOMLEFT")
        local fBR = makeCorner("BACKGROUND", -3, pack.fillBR, 0.5, 1, 0.5, 1, "BOTTOMRIGHT", "BOTTOMRIGHT")

        local fTop = f:CreateTexture(nil, "BACKGROUND", nil, -3)
        fTop:SetTexture(NS.TEX.WHITE)
        fTop:SetPoint("TOPLEFT", fTL, "TOPRIGHT", 0, 0)
        fTop:SetPoint("BOTTOMRIGHT", fTR, "BOTTOMLEFT", 0, 0)

        local fBot = f:CreateTexture(nil, "BACKGROUND", nil, -3)
        fBot:SetTexture(NS.TEX.WHITE)
        fBot:SetPoint("TOPLEFT", fBL, "TOPRIGHT", 0, 0)
        fBot:SetPoint("BOTTOMRIGHT", fBR, "BOTTOMLEFT", 0, 0)

        local fMid = f:CreateTexture(nil, "BACKGROUND", nil, -3)
        fMid:SetTexture(NS.TEX.WHITE)
        fMid:SetPoint("TOPLEFT", fTL, "BOTTOMLEFT", 0, 0)
        fMid:SetPoint("BOTTOMRIGHT", fBR, "TOPRIGHT", 0, 0)

        rb.fills = { fTL, fTR, fBL, fBR, fTop, fBot, fMid }

        local bTL = makeCorner("BORDER", 3, pack.bdrTL, 0, 0.5, 0, 0.5, "TOPLEFT", "TOPLEFT")
        local bTR = makeCorner("BORDER", 3, pack.bdrTR, 0.5, 1, 0, 0.5, "TOPRIGHT", "TOPRIGHT")
        local bBL = makeCorner("BORDER", 3, pack.bdrBL, 0, 0.5, 0.5, 1, "BOTTOMLEFT", "BOTTOMLEFT")
        local bBR = makeCorner("BORDER", 3, pack.bdrBR, 0.5, 1, 0.5, 1, "BOTTOMRIGHT", "BOTTOMRIGHT")

        local bTop = f:CreateTexture(nil, "BORDER", nil, 3)
        bTop:SetTexture(NS.TEX.WHITE); bTop:SetHeight(1)
        bTop:SetPoint("TOPLEFT", bTL, "TOPRIGHT", 0, 0)
        bTop:SetPoint("TOPRIGHT", bTR, "TOPLEFT", 0, 0)

        local bBot = f:CreateTexture(nil, "BORDER", nil, 3)
        bBot:SetTexture(NS.TEX.WHITE); bBot:SetHeight(1)
        bBot:SetPoint("BOTTOMLEFT", bBL, "BOTTOMRIGHT", 0, 0)
        bBot:SetPoint("BOTTOMRIGHT", bBR, "BOTTOMLEFT", 0, 0)

        local bLeft = f:CreateTexture(nil, "BORDER", nil, 3)
        bLeft:SetTexture(NS.TEX.WHITE); bLeft:SetWidth(1)
        bLeft:SetPoint("TOPLEFT", bTL, "BOTTOMLEFT", 0, 0)
        bLeft:SetPoint("BOTTOMLEFT", bBL, "TOPLEFT", 0, 0)

        local bRight = f:CreateTexture(nil, "BORDER", nil, 3)
        bRight:SetTexture(NS.TEX.WHITE); bRight:SetWidth(1)
        bRight:SetPoint("TOPRIGHT", bTR, "BOTTOMRIGHT", 0, 0)
        bRight:SetPoint("BOTTOMRIGHT", bBR, "TOPRIGHT", 0, 0)

        rb.bdrs = { bTL, bTR, bBL, bBR, bTop, bBot, bLeft, bRight }
        f._mdnfRounded = rb

        -- Seamlessly route Backdrop color mutators to the rounded 9-slice
        f.SetBackdropColor = function(_, r, g, b, a)
            Theme.SetRoundedBoxColors(f, r, g, b, a, nil, nil, nil, nil)
        end
        f.SetBackdropBorderColor = function(_, r, g, b, a)
            Theme.SetRoundedBoxColors(f, nil, nil, nil, nil, r, g, b, a)
        end
    end

    Theme.SetRoundedBoxColors(f, bgR, bgG, bgB, bgA, bdrR, bdrG, bdrB, bdrA)
end

function Theme.ApplyBackdrop(f, bgA, borderR, borderG, borderB, borderA, bgR, bgG, bgB, radius)
    if not f then return end
    Theme.ApplyRoundedBox(f, {
        radius = radius or 4,
        bgR = bgR or 0.069,
        bgG = bgG or 0.058,
        bgB = bgB or 0.047,
        bgA = bgA or 0.96,
        bdrR = borderR or 1.000,
        bdrG = borderG or 1.000,
        bdrB = borderB or 1.000,
        bdrA = borderA or 0.12,
    })
end

function Theme.ApplyWellSkin(f)
    if not f then return end
    Theme.ApplyBackdrop(f, 0.98, 1.000, 1.000, 1.000, 0.10, 0.043, 0.036, 0.029, 4)
end

function Theme.ApplyGlassSkin(frame, opts)
    if not frame then return end
    opts = opts or {}
    Theme.ApplyBackdrop(
        frame,
        opts.bgAlpha or 1.00,
        opts.borderR or 1.000,
        opts.borderG or 1.000,
        opts.borderB or 1.000,
        opts.borderA or 0.16,
        0.045, 0.055, 0.080,
        4
    )
    if frame.SetToplevel then pcall(frame.SetToplevel, frame, true) end
    if frame.HookScript and not frame._mdnfRaiseHooked then
        frame._mdnfRaiseHooked = true
        frame:HookScript("OnMouseDown", function(self)
            if self.Raise then pcall(self.Raise, self) end
        end)
        frame:HookScript("OnShow", function(self)
            if self.Raise then pcall(self.Raise, self) end
        end)
    end
    if not frame.CreateTexture then return end
    if frame._mdnfGlassSkin then return frame._mdnfGlassSkin end

    local solidBase = frame:CreateTexture(nil, "BACKGROUND", nil, -8)
    solidBase:SetPoint("TOPLEFT", frame, "TOPLEFT", 2, -2)
    solidBase:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -2, 2)
    SetSolidColor(solidBase, 0.045, 0.055, 0.080, 1.00)

    local baseGrad = frame:CreateTexture(nil, "BACKGROUND", nil, -1)
    baseGrad:SetPoint("TOPLEFT", frame, "TOPLEFT", 2, -2)
    baseGrad:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -2, 2)
    ApplyVerticalGradient(baseGrad, 0.082, 0.071, 0.060, 1.00, 0.055, 0.048, 0.042, 1.00)

    local headerBar
    if not opts.noHeaderBar then
        headerBar = frame:CreateTexture(nil, "BACKGROUND", nil, 0)
        headerBar:SetPoint("TOPLEFT", frame, "TOPLEFT", 3, -2)
        headerBar:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -3, -2)
        headerBar:SetHeight(opts.headerBarH or 42)
        SetSolidColor(headerBar, 0.052, 0.044, 0.036, 0.98)

        local hdrLine = frame:CreateTexture(nil, "BORDER")
        hdrLine:SetPoint("TOPLEFT", headerBar, "BOTTOMLEFT", -2, 0)
        hdrLine:SetPoint("TOPRIGHT", headerBar, "BOTTOMRIGHT", 2, 0)
        hdrLine:SetHeight(1)
        Theme.ApplyHorizontalGradient(hdrLine, 0.863, 0.655, 0.498, 0.55, 0.239, 0.663, 0.769, 0.55)
    end

    local innerTop = frame:CreateTexture(nil, "BORDER")
    innerTop:SetPoint("TOPLEFT", frame, "TOPLEFT", 6, -1)
    innerTop:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -6, -1)
    innerTop:SetHeight(1)
    SetSolidColor(innerTop, 0.863, 0.655, 0.498, 0.22)

    local sk = { baseGrad = baseGrad, headerBar = headerBar, innerTop = innerTop }
    frame._mdnfGlassSkin = sk
    return sk
end

--- EllesmereUI Forever 6px rounded squircle checkbox (2x classic size).
function Theme.CreateRoundedCheckBox(parent, size)
    local sz = size or 26
    local cb = CreateFrame("Button", nil, parent)
    cb:SetSize(sz, sz)
    Theme.ApplyRoundedBox(cb, {
        radius = 6,
        cap = 8,
        bgR = 0.112, bgG = 0.105, bgB = 0.098, bgA = 0.98,
        bdrR = 1.000, bdrG = 1.000, bdrB = 1.000, bdrA = 0.14,
    })

    local chk = cb:CreateTexture(nil, "ARTWORK")
    local iconSz = math.max(14, math.floor(sz * 0.62))
    chk:SetSize(iconSz, iconSz)
    chk:SetPoint("CENTER", 0, 0)
    chk:SetTexture(NS.TEX.UI.check)
    if chk.SetVertexColor then chk:SetVertexColor(0.069, 0.058, 0.047, 1) end
    cb._chkTex = chk

    cb.SetCheckedVisual = function(self, checked, hovered)
        if checked then
            Theme.SetRoundedBoxColors(
                self,
                hovered and 0.925 or 0.863, hovered and 0.725 or 0.655, hovered and 0.576 or 0.498, 1.0,
                hovered and 1.000 or 0.940, hovered and 0.850 or 0.760, hovered and 0.720 or 0.620, 1.0
            )
            chk:Show()
        else
            Theme.SetRoundedBoxColors(
                self,
                hovered and 0.165 or 0.112, hovered and 0.153 or 0.105, hovered and 0.141 or 0.098, 0.98,
                1.000, 1.000, 1.000, hovered and 0.34 or 0.14
            )
            chk:Hide()
        end
    end
    cb:SetCheckedVisual(false, false)
    return cb
end

--- EllesmereUI Forever signature stadium capsule toggle switch (crisp 2:1 capsule + round knob).
function Theme.CreateToggleSwitch(parent, width, height)
    local tw = width or 40
    local th = height or 20
    local pad = 2
    local d = th - pad * 2

    local btn = CreateFrame("Button", nil, parent)
    btn:SetSize(tw, th)

    local track = btn:CreateTexture(nil, "BACKGROUND")
    track:SetAllPoints(btn)
    track:SetTexture(NS.TEX.UI.toggleTrack or NS.TEX.UI.pill20)
    track:SetTexCoord(0, 1, 0, 1)
    btn._track = track

    local knob = btn:CreateTexture(nil, "ARTWORK")
    knob:SetSize(d, d)
    knob:SetTexture(NS.TEX.UI.toggleKnob or NS.TEX.UI.circle16)
    knob:SetTexCoord(0, 1, 0, 1)
    knob:SetPoint("LEFT", btn, "LEFT", pad, 0)
    btn._knob = knob

    btn.SetCheckedVisual = function(self, checked, hovered)
        if checked then
            if track.SetVertexColor then
                track:SetVertexColor(hovered and 0.92 or 0.863, hovered and 0.72 or 0.655, hovered and 0.56 or 0.498, hovered and 0.92 or 0.80)
            end
            if knob.SetVertexColor then knob:SetVertexColor(1, 1, 1, 1) end
            knob:ClearAllPoints()
            knob:SetPoint("RIGHT", btn, "RIGHT", -pad, 0)
        else
            if track.SetVertexColor then
                track:SetVertexColor(hovered and 0.34 or 0.267, hovered and 0.34 or 0.267, hovered and 0.34 or 0.267, hovered and 0.82 or 0.65)
            end
            if knob.SetVertexColor then knob:SetVertexColor(1, 1, 1, hovered and 0.78 or 0.55) end
            knob:ClearAllPoints()
            knob:SetPoint("LEFT", btn, "LEFT", pad, 0)
        end
    end
    btn:SetCheckedVisual(false, false)
    return btn
end

-- Unified Pill Button Factory (fix: anchor conflict, persistent variant, adaptive width, icon + chevron)
function Theme.CreatePillBtn(parent, opts, onClick, tooltipText)
    if type(opts) == "number" then
        -- Legacy positional shim if called internally
        opts = { width = opts }
    end
    opts = opts or {}
    local w = opts.width or 90
    local h = opts.height or 26
    local padX = opts.padX or opts.paddingX or (w <= 36 and 4 or 9)
    local variant = opts.variant or "slate"
    local text = opts.text or ""

    local b = CreateFrame("Button", nil, parent, NS.BACKDROP_TEMPLATE)
    b:SetSize(w, h)
    b._baseW = w
    b._padX = padX
    b._iconSize = opts.iconSize or math.min(13, math.max(10, h - 10))
    b._hasChevron = (opts.chevron == true) or (opts.rightIcon ~= nil)
    b._textSize = opts.fontSize or (h >= 24 and 11.5 or 10.5)
    b._fontWeight = opts.fontWeight or "semibold"
    b._palette = Theme.VARIANTS[variant] or Theme.VARIANTS.slate

    Theme.ApplyBackdrop(b, 0.96, b._palette.bdr[1], b._palette.bdr[2], b._palette.bdr[3], b._palette.bdr[4], b._palette.bot[1], b._palette.bot[2], b._palette.bot[3])

    if b.CreateTexture then
        local grad = b:CreateTexture(nil, "BACKGROUND", nil, -1)
        grad:SetPoint("TOPLEFT", 2, -2)
        grad:SetPoint("BOTTOMRIGHT", -2, 2)
        b._grad = grad

        local hi = b:CreateTexture(nil, "BORDER")
        hi:SetPoint("TOPLEFT", 5, -1)
        hi:SetPoint("TOPRIGHT", -5, -1)
        hi:SetHeight(1)
        b._hiLine = hi

        if opts.icon then
            local ic = b:CreateTexture(nil, "ARTWORK")
            ic:SetSize(b._iconSize, b._iconSize)
            ic:SetTexture(opts.icon)
            b._icon = ic
        end

        if b._hasChevron then
            local ch = b:CreateTexture(nil, "ARTWORK")
            ch:SetSize(10, 10)
            ch:SetTexture(NS.TEX.UI.chevron)
            b._chevron = ch
        end
    end

    local fs = b:CreateFontString(nil, "OVERLAY")
    if fs.SetWordWrap then fs:SetWordWrap(false) end
    fs:SetJustifyH(opts.align or "CENTER")
    Theme.ApplyFont(fs, b._fontWeight, b._textSize)
    if fs.SetShadowOffset then pcall(fs.SetShadowOffset, fs, 0, 0) end
    if fs.SetShadowColor then pcall(fs.SetShadowColor, fs, 0, 0, 0, 0) end
    b.label = fs

    local function LayoutContents()
        local tw = Theme.MeasureTextWidth(fs)
        local iconW = b._icon and (b._iconSize + 5) or 0
        local chevW = b._chevron and 14 or 0
        fs:ClearAllPoints()
        if b._icon and text == "" then
            b._icon:ClearAllPoints()
            b._icon:SetPoint("CENTER", 0, 0)
            fs:Hide()
            return
        end
        fs:Show()
        if b._chevron then
            b._chevron:ClearAllPoints()
            b._chevron:SetPoint("RIGHT", b, "RIGHT", -padX, 0)
        end
        if b._icon then
            -- Center icon + label cleanly when content fits inside button
            local totalContent = iconW + tw + chevW
            local curW = (b.GetWidth and SafeNum(b:GetWidth())) or w
            local startX = math.max(padX, math.floor((curW - totalContent) * 0.5))
            b._icon:ClearAllPoints()
            b._icon:SetPoint("LEFT", b, "LEFT", startX, 0)
            fs:SetPoint("LEFT", b._icon, "RIGHT", 5, 0)
            fs:SetPoint("TOP", b, "TOP", 0, 0)
            fs:SetPoint("BOTTOM", b, "BOTTOM", 0, 0)
            if b._chevron then
                fs:SetPoint("RIGHT", b._chevron, "LEFT", -4, 0)
            else
                fs:SetPoint("RIGHT", b, "RIGHT", -padX, 0)
            end
            fs:SetJustifyH("LEFT")
            if fs.SetJustifyV then fs:SetJustifyV("MIDDLE") end
        else
            fs:SetPoint("LEFT", b, "LEFT", padX, 0)
            fs:SetPoint("TOP", b, "TOP", 0, 0)
            fs:SetPoint("BOTTOM", b, "BOTTOM", 0, 0)
            if b._chevron then
                fs:SetPoint("RIGHT", b._chevron, "LEFT", -4, 0)
                fs:SetJustifyH("LEFT")
            else
                fs:SetPoint("RIGHT", b, "RIGHT", -padX, 0)
                fs:SetJustifyH(opts.align or "CENTER")
            end
            if fs.SetJustifyV then fs:SetJustifyV("MIDDLE") end
        end
    end

    local function ApplyVisual(state)
        local pal = b._palette or Theme.VARIANTS.slate
        local top = (state == "hover") and pal.hTop or pal.top
        local bot = (state == "hover") and pal.hBot or pal.bot
        local bdr = (state == "hover") and pal.hBdr or pal.bdr
        if state == "down" then
            top, bot = pal.bot, pal.top
        end
        if b.SetBackdropBorderColor then
            b:SetBackdropBorderColor(bdr[1], bdr[2], bdr[3], bdr[4])
        end
        if b.SetBackdropColor then
            b:SetBackdropColor(bot[1], bot[2], bot[3], bot[4])
        end
        if b._grad then
            ApplyVerticalGradient(b._grad, bot[1], bot[2], bot[3], bot[4], top[1], top[2], top[3], top[4])
        end
        if b._hiLine then
            SetSolidColor(b._hiLine, pal.hi[1], pal.hi[2], pal.hi[3], pal.hi[4])
        end
        if fs.SetTextColor and not b._rawColoredText then
            fs:SetTextColor(pal.txt[1], pal.txt[2], pal.txt[3], pal.txt[4])
        end
        if b._icon and b._icon.SetVertexColor then
            b._icon:SetVertexColor(pal.txt[1], pal.txt[2], pal.txt[3], 0.95)
        end
        if b._chevron and b._chevron.SetVertexColor then
            b._chevron:SetVertexColor(pal.txt[1], pal.txt[2], pal.txt[3], 0.80)
        end
    end

    b.MeasureMinWidth = function(self)
        Theme.ApplyFont(self.label, self._fontWeight, self._textSize)
        local tw = Theme.MeasureTextWidth(self.label)
        local iw = self._icon and (self._iconSize + 5) or 0
        local cw = self._chevron and 14 or 0
        return math.max(self._baseW, math.ceil(tw + iw + cw + self._padX * 2 + 2))
    end

    b.SetVariant = function(self, newVariant)
        self._palette = Theme.VARIANTS[newVariant] or Theme.VARIANTS.slate
        ApplyVisual((self.IsMouseOver and self:IsMouseOver()) and "hover" or "rest")
    end

    b.SetPillText = function(self, newText, autoResize)
        text = newText or ""
        self._rawColoredText = text:find("|c", 1, true) ~= nil
        self.label:SetText(text)
        Theme.ApplyFont(self.label, self._fontWeight, self._textSize)
        if autoResize or opts.autoWidth then
            self:SetWidth(self:MeasureMinWidth())
        else
            local curW = (self.GetWidth and SafeNum(self:GetWidth())) or self._baseW
            local iw = self._icon and (self._iconSize + 5) or 0
            local cw = self._chevron and 14 or 0
            Theme.FitFontToWidth(self.label, math.max(12, curW - self._padX * 2 - iw - cw), self._fontWeight, self._textSize, 8.5)
        end
        LayoutContents()
        ApplyVisual((self.IsMouseOver and self:IsMouseOver()) and "hover" or "rest")
    end

    b:SetScript("OnSizeChanged", function()
        LayoutContents()
    end)
    b:SetScript("OnEnter", function(self)
        ApplyVisual("hover")
        local tip = (type(self._tooltipText) == "function") and self._tooltipText() or self._tooltipText
        if tip and tip ~= "" and GameTooltip then
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:AddLine(tip, 1, 1, 1, true)
            GameTooltip:Show()
        end
    end)
    b:SetScript("OnLeave", function(self)
        ApplyVisual("rest")
        if GameTooltip then GameTooltip:Hide() end
    end)
    b:SetScript("OnMouseDown", function() ApplyVisual("down") end)
    b:SetScript("OnMouseUp", function(self)
        ApplyVisual((self.IsMouseOver and self:IsMouseOver()) and "hover" or "rest")
    end)
    if b.RegisterForClicks then b:RegisterForClicks("LeftButtonUp", "RightButtonUp") end
    if onClick then b:SetScript("OnClick", onClick) end

    b._tooltipText = tooltipText
    b:SetPillText(text, opts.autoWidth)
    return b
end

function Theme.CreateCloseBtn(parent, size, onClick, tooltipText)
    local b = Theme.CreatePillBtn(parent, {
        width = size or 26,
        height = size or 26,
        variant = "slate",
        icon = NS.TEX.UI.close,
        iconSize = math.max(11, math.floor((size or 26) * 0.46)),
        padX = 0,
    }, onClick, tooltipText)
    b:HookScript("OnEnter", function(self)
        self:SetVariant("crimson")
    end)
    b:HookScript("OnLeave", function(self)
        self:SetVariant("slate")
    end)
    return b
end

function Theme.CreateIconInput(parent, opts)
    opts = opts or {}
    local box = CreateFrame("EditBox", opts.name, parent, NS.BACKDROP_TEMPLATE)
    box:SetSize(opts.width or 200, opts.height or 26)
    box:SetAutoFocus(false)
    box:SetMaxLetters(opts.maxLetters or 48)
    box:SetFontObject(GameFontHighlightSmall)
    Theme.ApplyFont(box, "regular", opts.fontSize or 11.5)
    Theme.ApplyWellSkin(box)

    local leftPad = opts.icon and 28 or 9
    local hasClear = opts.clearBtn or opts.hasClear
    local rightPad = hasClear and 24 or 9
    box:SetTextInsets(leftPad, rightPad, 0, 0)

    if opts.icon and box.CreateTexture then
        local ic = box:CreateTexture(nil, "OVERLAY")
        ic:SetSize(13, 13)
        ic:SetPoint("LEFT", box, "LEFT", 9, 0)
        ic:SetTexture(opts.icon)
        ic:SetVertexColor(0.863, 0.655, 0.498, 0.78)
        box._icon = ic
    end

    local hint = box:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    hint:SetPoint("LEFT", box, "LEFT", leftPad, 0)
    hint:SetPoint("RIGHT", box, "RIGHT", -rightPad, 0)
    hint:SetJustifyH("LEFT")
    if hint.SetWordWrap then hint:SetWordWrap(false) end
    Theme.ApplyFont(hint, "regular", opts.fontSize or 11.0)
    if hint.SetTextColor then hint:SetTextColor(1.0, 1.0, 1.0, 0.42) end
    hint:SetText(opts.placeholder or "")
    box._hint = hint

    if hasClear then
        local clr = Theme.CreatePillBtn(box, {
            width = 18, height = 18, variant = "slate",
            icon = NS.TEX.UI.close, iconSize = 9, padX = 0,
        }, function()
            box:ClearFocus()
            box:SetText("")
            if opts.onClear then opts.onClear(box) end
        end)
        clr:SetPoint("RIGHT", box, "RIGHT", -4, 0)
        clr:SetFrameLevel((box.GetFrameLevel and box:GetFrameLevel() or 2) + 4)
        clr:Hide()
        box._clrBtn = clr
    end

    box:SetScript("OnEditFocusGained", function(self)
        if self.SetBackdropBorderColor then self:SetBackdropBorderColor(0.863, 0.655, 0.498, 0.95) end
    end)
    box:SetScript("OnEditFocusLost", function(self)
        if self.SetBackdropBorderColor then self:SetBackdropBorderColor(1.000, 1.000, 1.000, 0.12) end
    end)
    box:SetScript("OnTextChanged", function(self)
        local txt = self:GetText() or ""
        local nonEmpty = NS.Trim and NS.Trim(txt) ~= "" or txt ~= ""
        if nonEmpty then hint:Hide() else hint:Show() end
        if box._clrBtn then
            if nonEmpty then box._clrBtn:Show() else box._clrBtn:Hide() end
        end
        if opts.onTextChanged then opts.onTextChanged(self, txt) end
    end)
    box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    return box
end

function Theme.CreateCustomScrollbar(parent, onValueChanged)
    local sl = CreateFrame("Slider", nil, parent, NS.BACKDROP_TEMPLATE)
    sl:SetWidth(10)
    sl:SetOrientation("VERTICAL")
    sl:SetValueStep(1)
    if sl.SetObeyStepOnDrag then sl:SetObeyStepOnDrag(true) end
    Theme.ApplyBackdrop(sl, 0.90, 1.000, 1.000, 1.000, 0.12, 0.040, 0.033, 0.026)

    local thumb = sl:CreateTexture(nil, "ARTWORK")
    thumb:SetSize(8, 32)
    SetSolidColor(thumb, 0.863, 0.655, 0.498, 0.62)
    sl:SetThumbTexture(thumb)
    sl._thumb = thumb
    sl:SetMinMaxValues(0, 0)
    sl:SetValue(0)
    sl._suppress = false

    sl.UpdateBounds = function(self, maxOff, curOff, visibleCount, totalCount)
        self._suppress = true
        self:SetMinMaxValues(0, math.max(0, maxOff or 0))
        self:SetValue(math.max(0, math.min(maxOff or 0, curOff or 0)))
        local trackH = (self.GetHeight and SafeNum(self:GetHeight())) or 240
        if (maxOff or 0) > 0 and (totalCount or 0) > 0 and (visibleCount or 0) > 0 then
            local th = math.max(24, math.min(trackH - 6, math.floor(trackH * (visibleCount / totalCount))))
            thumb:SetHeight(th)
            self:SetAlpha(1.0)
            self:EnableMouse(true)
        else
            thumb:SetHeight(math.min(48, math.max(24, trackH - 8)))
            self:SetAlpha(0.28)
            self:EnableMouse(false)
        end
        self._suppress = false
    end

    sl:SetScript("OnValueChanged", function(self, v)
        if self._suppress then return end
        if onValueChanged then onValueChanged(math.floor((SafeNum(v) or 0) + 0.5)) end
    end)
    return sl
end

function Theme.CreateResizeGrip(targetFrame, onResizeDone)
    local grip = CreateFrame("Button", nil, targetFrame)
    grip:SetSize(16, 16)
    grip:SetPoint("BOTTOMRIGHT", targetFrame, "BOTTOMRIGHT", -3, 3)
    grip:SetFrameLevel((targetFrame.GetFrameLevel and targetFrame:GetFrameLevel() or 5) + 12)
    if grip.CreateTexture then
        local ic = grip:CreateTexture(nil, "OVERLAY")
        ic:SetSize(12, 12)
        ic:SetPoint("CENTER", 0, 0)
        ic:SetTexture(NS.TEX.UI.resize)
        if ic.SetVertexColor then ic:SetVertexColor(1.0, 1.0, 1.0, 0.45) end
        grip._icon = ic
    end
    grip:SetScript("OnEnter", function(self)
        if self._icon and self._icon.SetVertexColor then self._icon:SetVertexColor(0.863, 0.655, 0.498, 0.95) end
    end)
    grip:SetScript("OnLeave", function(self)
        if self._icon and self._icon.SetVertexColor then self._icon:SetVertexColor(1.0, 1.0, 1.0, 0.45) end
    end)
    grip:SetScript("OnMouseDown", function()
        if targetFrame.StartSizing then targetFrame:StartSizing("BOTTOMRIGHT") end
    end)
    grip:SetScript("OnMouseUp", function()
        if targetFrame.StopMovingOrSizing then targetFrame:StopMovingOrSizing() end
        if onResizeDone then onResizeDone(targetFrame) end
    end)
    return grip
end

-- ============================================================================
-- UTF-8 Normalization & WoW Client Utilities
-- ============================================================================

local function Trim(s)
    if IsSecret(s) or type(s) ~= "string" then return "" end
    local res = s:gsub("%s+", " ")
    return res:match("^%s*(.-)%s*$") or ""
end
NS.Trim = Trim

local LowerUTF8
do
    local lowerCache = {}
    local lowerCount = 0
    LowerUTF8 = function(s)
        if IsSecret(s) or type(s) ~= "string" then return "" end
        if s == "" then return "" end
        local cached = lowerCache[s]
        if cached then return cached end
        local res = string.lower(s)
        res = res:gsub("[\208-\209][\128-\191]", CYR_UPPER_TO_LOWER)
        if lowerCount >= 256 then
            WipeTable(lowerCache)
            lowerCount = 0
        end
        lowerCache[s] = res
        lowerCount = lowerCount + 1
        return res
    end
end
NS.LowerUTF8 = LowerUTF8

local function IsForeverClient()
    if RegionalUniqueNamesEnabled then
        local ok, res = pcall(RegionalUniqueNamesEnabled)
        if ok and SafeBool(res) ~= nil then
            return res == true
        end
    end
    if GetBuildInfo then
        local ok, _, _, _, iface = pcall(GetBuildInfo)
        iface = ok and SafeNum(iface)
        if iface then
            return iface >= 16000 and iface < 20000
        end
    end
    return GetNormalizedRealmName == nil and GetRealmName == nil
end
NS.IsForeverClient = IsForeverClient

local function NormalizeName(rawName, secondPart)
    local clean = Trim(SafeStr(rawName))
    if clean == "" then return nil, nil, nil, nil end
    if UNKNOWNOBJECT and clean == UNKNOWNOBJECT then return nil, nil, nil, nil end

    local cleanSecond = Trim(SafeStr(secondPart))
    if UNKNOWNOBJECT and cleanSecond == UNKNOWNOBJECT then cleanSecond = "" end

    local forever = IsForeverClient()
    local display = clean

    if cleanSecond ~= "" then
        if forever then
            local tailSpace = LowerUTF8(" " .. cleanSecond)
            local tailDash  = LowerUTF8("-" .. cleanSecond)
            local dispLow   = LowerUTF8(display)
            if dispLow:sub(-#tailSpace) ~= tailSpace and dispLow:sub(-#tailDash) ~= tailDash then
                display = display .. " " .. cleanSecond
            end
        else
            local ownRealm = GetNormalizedRealmName and NonEmptyStr(GetNormalizedRealmName())
            if not ownRealm or LowerUTF8(cleanSecond) ~= LowerUTF8(ownRealm) then
                if not display:find("-", 1, true) then
                    display = display .. "-" .. cleanSecond
                end
            end
        end
    end

    if forever then
        if not display:find(" ", 1, true) then
            local first, surname = display:match("^([^%-]+)%-([^%-]+)$")
            if first and surname and first ~= "" and surname ~= "" then
                display = first .. " " .. surname
            end
        end
    else
        local ownRealm = GetNormalizedRealmName and NonEmptyStr(GetNormalizedRealmName())
        if ownRealm then
            local before, after = display:match("^([^%-]+)%-(.+)$")
            if before and LowerUTF8(after) == LowerUTF8(ownRealm) then
                display = before
            end
        end
    end

    display = Trim(display)
    if display == "" then return nil, nil, nil, nil end
    local firstName = display:match("^([^%s%-]+)") or display
    return LowerUTF8(display), display, firstName, clean
end
NS.NormalizeName = NormalizeName

local function GetUnitFullName(unit)
    if not unit then return nil, nil, nil end
    local fn = UnitNameUnmodified or UnitName
    if fn then
        local ok, r1, r2 = pcall(fn, unit)
        if ok then
            local s1 = SafeStr(r1)
            local s2 = SafeStr(r2)
            if s1 and s1 ~= "" and (not UNKNOWNOBJECT or s1 ~= UNKNOWNOBJECT) then
                return NormalizeName(s1, s2)
            end
        end
    end
    if GetUnitName then
        local ok, gn = pcall(GetUnitName, unit, true)
        if ok then
            local sg = SafeStr(gn)
            if sg and sg ~= "" and (not UNKNOWNOBJECT or sg ~= UNKNOWNOBJECT) then
                return NormalizeName(sg)
            end
        end
    end
    return nil, nil, nil
end
NS.GetUnitFullName = GetUnitFullName

local function PrintMsg(msg)
    if DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.AddMessage then
        DEFAULT_CHAT_FRAME:AddMessage("|cffe69f24[" .. NS.BRAND_NAME .. "]|r " .. tostring(msg or ""))
    end
end
NS.PrintMsg = PrintMsg

local function GetZoneDisplay()
    local z = GetRealZoneText and SafeStr(GetRealZoneText())
    if (not z or z == "") and GetZoneText then
        z = SafeStr(GetZoneText())
    end
    local sub = GetSubZoneText and SafeStr(GetSubZoneText())
    if z and z ~= "" and sub and sub ~= "" and sub ~= z then
        return z .. " (" .. sub .. ")"
    end
    return (z and z ~= "") and z or "Неизвестно"
end
NS.GetZoneDisplay = GetZoneDisplay

local function FormatAgo(ts)
    ts = SafeNum(ts)
    if not ts or ts <= 0 then return "—" end
    local now = time and SafeNum(time()) or 0
    local diff = math.max(0, now - ts)
    if NS.GetLang() == "en" then
        if diff < 60 then return "just now" end
        if diff < 3600 then return math.floor(diff / 60) .. "m ago" end
        if diff < 86400 then return math.floor(diff / 3600) .. "h ago" end
        return math.floor(diff / 86400) .. "d ago"
    end
    if diff < 60 then return "только что" end
    if diff < 3600 then return math.floor(diff / 60) .. "м назад" end
    if diff < 86400 then return math.floor(diff / 3600) .. "ч назад" end
    return math.floor(diff / 86400) .. "д назад"
end
NS.FormatAgo = FormatAgo

-- ============================================================================
-- SavedVariables & Lossless Migration (EyeOfGodDB + EyeOfOgdDB -> MyDeathNoteForeverDB)
-- ============================================================================

local function ValidatePoint(pt, fallback)
    if type(pt) ~= "table" or type(pt[1]) ~= "string" or not SafeNum(pt[4]) or not SafeNum(pt[5]) then
        return { fallback[1], fallback[2], fallback[3], fallback[4], fallback[5] }
    end
    return { pt[1], pt[2] or "UIParent", pt[3] or pt[1], SafeNum(pt[4]) or fallback[4], SafeNum(pt[5]) or fallback[5] }
end

local function ClampSettings(s)
    if s.language ~= "auto" and s.language ~= "ru" and s.language ~= "en" then
        s.language = "auto"
    end
    s.whoInterval = math.max(6, math.min(30, SafeNum(s.whoInterval) or NS.DEFAULT_SETTINGS.whoInterval))
    s.markerScale = math.max(0.8, math.min(1.6, SafeNum(s.markerScale) or NS.DEFAULT_SETTINGS.markerScale))
    s.markerScale = math.floor(s.markerScale * 10 + 0.5) / 10
    if s.markerStyle ~= "skull" and s.markerStyle ~= "eye" and s.markerStyle ~= "compact" then
        s.markerStyle = NS.DEFAULT_SETTINGS.markerStyle
    end
    s.minimapAngle = SafeNum(s.minimapAngle) or NS.DEFAULT_SETTINGS.minimapAngle
    if type(s.whisperTarget) ~= "string" then s.whisperTarget = "" end
    s.point          = ValidatePoint(s.point,          { "CENTER", "UIParent", "CENTER", 0, 20 })
    s.killersPoint   = ValidatePoint(s.killersPoint,   { "CENTER", "UIParent", "CENTER", 110, 10 })
    s.radarPoint     = ValidatePoint(s.radarPoint,     { "CENTER", "UIParent", "CENTER", -320, 120 })
    s.alertPoint     = ValidatePoint(s.alertPoint,     { "TOP", "UIParent", "TOP", 0, -98 })
    s.soloArrowPoint = ValidatePoint(s.soloArrowPoint, { "TOP", "UIParent", "TOP", 0, -120 })

    if type(s.mainSize) ~= "table" then s.mainSize = { 880, 560 } end
    s.mainSize[1] = math.max(660, math.min(1600, SafeNum(s.mainSize[1]) or 880))
    s.mainSize[2] = math.max(460, math.min(1024, SafeNum(s.mainSize[2]) or 560))

    if type(s.killersSize) ~= "table" then s.killersSize = { 620, 560 } end
    s.killersSize[1] = math.max(560, math.min(1100, SafeNum(s.killersSize[1]) or 620))
    s.killersSize[2] = math.max(420, math.min(860,  SafeNum(s.killersSize[2]) or 560))

    if s.showRadar == nil then s.showRadar = false end
    s.radarWidth = math.max(290, math.min(520, SafeNum(s.radarWidth) or 340))
end
NS.ClampSettings = ClampSettings

local function BackfillRecentKillers()
    local db = _G.MyDeathNoteForeverDB
    if type(db) ~= "table" or type(db.targets) ~= "table" then return end
    if type(db.recentKillers) ~= "table" then db.recentKillers = {} end
    if #db.recentKillers > 0 then return end

    local candidates = {}
    for _, e in pairs(db.targets) do
        if type(e) == "table" and (SafeNum(e.killsOnMe) or 0) > 0 then
            candidates[#candidates + 1] = e
        end
    end
    table.sort(candidates, function(a, b)
        local ta = math.max(SafeNum(a.lastKillAt) or 0, SafeNum(a.lastSeen) or 0)
        local tb = math.max(SafeNum(b.lastKillAt) or 0, SafeNum(b.lastSeen) or 0)
        if ta ~= tb then return ta > tb end
        return tostring(a.key or "") < tostring(b.key or "")
    end)
    for i = 1, math.min(20, #candidates) do
        local e = candidates[i]
        db.recentKillers[#db.recentKillers + 1] = {
            key       = e.key,
            name      = e.name,
            classFile = e.classFile,
            level     = e.level,
            gearScore = e.gearScore,
            avgILvl   = e.avgILvl,
            specName  = e.specName,
            guild     = e.guild,
            killedAt  = e.lastKillAt or e.lastSeen or 0,
            killZone  = e.coordZone or e.zone,
            killMapID = e.mapID,
            killMapX  = e.mapX,
            killMapY  = e.mapY,
            killsOnMe = e.killsOnMe or 1,
        }
    end
end

local function MergeSourceDB(srcDB, flagKey, label, wasFreshDB)
    local db = _G.MyDeathNoteForeverDB
    if type(srcDB) ~= "table" or db[flagKey] then return end

    if wasFreshDB and type(srcDB.settings) == "table" then
        for k, v in pairs(srcDB.settings) do
            if type(v) == "table" then
                local cp = {}
                for tk, tv in pairs(v) do cp[tk] = tv end
                db.settings[k] = cp
            else
                db.settings[k] = v
            end
        end
    end

    local migratedCount = 0
    if type(srcDB.targets) == "table" then
        for oldKey, e in pairs(srcDB.targets) do
            if type(e) == "table" then
                local raw = NonEmptyStr(e.fullName) or NonEmptyStr(e.name) or NonEmptyStr(oldKey)
                local newKey, display, firstName = NormalizeName(raw)
                if newKey and display and not db.targets[newKey] then
                    local lvl = SafeNum(e.level)
                    local gs  = SafeNum(e.gearScore)
                    local ail = SafeNum(e.avgILvl)
                    local mID = SafeNum(e.mapID)
                    local mX  = SafeNum(e.mapX)
                    local mY  = SafeNum(e.mapY)
                    local trailCopy = nil
                    if type(e.trail) == "table" then
                        trailCopy = {}
                        for ti = 1, #e.trail do
                            local pt = e.trail[ti]
                            if type(pt) == "table" and SafeNum(pt.mapID) and SafeNum(pt.mapX) and SafeNum(pt.mapY) then
                                trailCopy[#trailCopy + 1] = {
                                    mapID = SafeNum(pt.mapID),
                                    mapX  = SafeNum(pt.mapX),
                                    mapY  = SafeNum(pt.mapY),
                                    zone  = SafeStr(pt.zone),
                                    at    = SafeNum(pt.at) or 0,
                                }
                            end
                        end
                    end
                    db.targets[newKey] = {
                        key            = newKey,
                        name           = display,
                        fullName       = display,
                        firstName      = firstName,
                        guid           = NonEmptyStr(e.guid),
                        classFile      = NonEmptyStr(e.classFile),
                        faction        = NonEmptyStr(e.faction),
                        level          = (lvl and lvl > 0) and lvl or nil,
                        gearScore      = (gs and gs > 0) and gs or nil,
                        avgILvl        = (ail and ail > 0) and ail or nil,
                        gsPartial      = SafeBool(e.gsPartial),
                        inspectStatus  = NonEmptyStr(e.inspectStatus),
                        specName       = NonEmptyStr(e.specName),
                        guild          = NonEmptyStr(e.guild),
                        zone           = NonEmptyStr(e.zone),
                        mapID          = (mID and mID > 0) and mID or nil,
                        mapX           = (mX and mX >= 0 and mX <= 1) and mX or nil,
                        mapY           = (mY and mY >= 0 and mY <= 1) and mY or nil,
                        coordZone      = NonEmptyStr(e.coordZone),
                        coordUpdatedAt = SafeNum(e.coordUpdatedAt),
                        trail          = trailCopy,
                        note           = NonEmptyStr(e.note),
                        online         = SafeBool(e.online),
                        whoStatus      = NonEmptyStr(e.whoStatus) or ("Перенесён из " .. label),
                        tracked        = (e.tracked ~= false),
                        killsOnMe      = SafeNum(e.killsOnMe) or 0,
                        myKills        = SafeNum(e.myKills) or 0,
                        source         = NonEmptyStr(e.source) or "manual",
                        addedAt        = SafeNum(e.addedAt) or (time and time() or 0),
                        lastSeen       = SafeNum(e.lastSeen),
                        lastKillAt     = SafeNum(e.lastKillAt),
                        lastWhoAt      = SafeNum(e.lastWhoAt),
                        lastInspectAt  = SafeNum(e.lastInspectAt),
                    }
                    migratedCount = migratedCount + 1
                end
            end
        end
    end

    if type(srcDB.guilds) == "table" then
        for gk, g in pairs(srcDB.guilds) do
            if type(g) == "table" and NonEmptyStr(g.name) then
                local cleanG = Trim(g.name)
                local keyG = LowerUTF8(cleanG)
                if keyG ~= "" and not db.guilds[keyG] then
                    db.guilds[keyG] = { key = keyG, name = cleanG, tracked = (g.tracked ~= false), addedAt = SafeNum(g.addedAt) or (time and time() or 0) }
                end
            elseif type(gk) == "string" and type(g) == "string" and Trim(g) ~= "" then
                local cleanG = Trim(g)
                local keyG = LowerUTF8(cleanG)
                if keyG ~= "" and not db.guilds[keyG] then
                    db.guilds[keyG] = { key = keyG, name = cleanG, tracked = true, addedAt = time and time() or 0 }
                end
            end
        end
    end

    if type(srcDB.recentKillers) == "table" and #db.recentKillers == 0 then
        local seenRK = {}
        for i = 1, math.min(20, #srcDB.recentKillers) do
            local rk = srcDB.recentKillers[i]
            if type(rk) == "table" and NonEmptyStr(rk.name) then
                local nKey, nDisp = NormalizeName(rk.name)
                if nKey and nDisp and not seenRK[nKey] then
                    seenRK[nKey] = true
                    db.recentKillers[#db.recentKillers + 1] = {
                        key       = nKey,
                        name      = nDisp,
                        classFile = NonEmptyStr(rk.classFile),
                        level     = (SafeNum(rk.level) or 0) > 0 and SafeNum(rk.level) or nil,
                        gearScore = (SafeNum(rk.gearScore) or 0) > 0 and SafeNum(rk.gearScore) or nil,
                        avgILvl   = (SafeNum(rk.avgILvl) or 0) > 0 and SafeNum(rk.avgILvl) or nil,
                        specName  = NonEmptyStr(rk.specName),
                        guild     = NonEmptyStr(rk.guild),
                        killedAt  = SafeNum(rk.killedAt) or 0,
                        killZone  = NonEmptyStr(rk.killZone),
                        killMapID = SafeNum(rk.killMapID),
                        killMapX  = SafeNum(rk.killMapX),
                        killMapY  = SafeNum(rk.killMapY),
                        killsOnMe = SafeNum(rk.killsOnMe) or 1,
                    }
                end
            end
        end
    end

    db[flagKey] = true
    ClampSettings(db.settings)
    if migratedCount > 0 then
        PrintMsg(string.format("Миграция из %s завершена: перенесено целей — %d.", label, migratedCount))
    end
end

local dbInitializedRef = nil

local function InitDB()
    if dbInitializedRef == _G.MyDeathNoteForeverDB and type(_G.MyDeathNoteForeverDB) == "table"
        and type(_G.MyDeathNoteForeverDB.targets) == "table"
        and type(_G.MyDeathNoteForeverDB.recentKillers) == "table"
        and type(_G.MyDeathNoteForeverDB.guilds) == "table"
        and type(_G.MyDeathNoteForeverDB.settings) == "table" then
        return _G.MyDeathNoteForeverDB
    end

    local wasFreshDB = (type(_G.MyDeathNoteForeverDB) ~= "table" or next(_G.MyDeathNoteForeverDB) == nil)
    if type(_G.MyDeathNoteForeverDB) ~= "table" then _G.MyDeathNoteForeverDB = {} end
    local db = _G.MyDeathNoteForeverDB
    if type(db.targets) ~= "table" then db.targets = {} end
    if type(db.recentKillers) ~= "table" then db.recentKillers = {} end
    if type(db.guilds) ~= "table" then db.guilds = {} end
    if type(db.settings) ~= "table" then db.settings = {} end

    MergeSourceDB(_G.EyeOfGodDB, "_migratedFromEyeOfGod", "EyeOfGod", wasFreshDB)
    MergeSourceDB(_G.EyeOfOgdDB, "_migratedFromEyeOfOgd", "EyeOfOgd", wasFreshDB and not db._migratedFromEyeOfGod)

    for k, v in pairs(NS.DEFAULT_SETTINGS) do
        if db.settings[k] == nil then
            if type(v) == "table" then
                db.settings[k] = { v[1], v[2] }
            else
                db.settings[k] = v
            end
        end
    end

    ClampSettings(db.settings)
    BackfillRecentKillers()
    dbInitializedRef = db
    return db
end
NS.InitDB = InitDB

-- ============================================================================
-- Shared Runtime State & Unified UI Invalidation Bus
-- ============================================================================

NS.State = {
    playerGUID = nil,
    recentAttackers = {},
    lastAlertAt = {},
    lastInspectRequestAt = {},
    lastGlobalInspectAt = 0,
    pendingInspect = nil,
    cachedInspectSnapshots = {},
    uncachedItemWaiters = {},
    autoInspectElapsed = 0,
    lastDeathHandledAt = -999,
    delayedDeathCheckPending = false,
    highlightedTargetKey = nil,
    plateMarkers = setmetatable({}, { __mode = "k" }),
    plateUnits = setmetatable({}, { __mode = "k" }),
    whoQueue = {},
    whoIndex = 1,
    whoPendingKey = nil,
    whoPendingAt = 0,
    whoPendingManual = false,
    whoElapsed = 0,
    cachedSelfGS = nil,
    cachedSelfILvl = nil,
    cachedSelfGSAt = 0,
    alertHideAt = 0,
    alertDuration = 7.5,
    alertTargetGUID = nil,
    alertFactionScan = false,
    lastAlertDirRefresh = 0,
    runtimeCache = {
        cleuActorAt = {},
        gsCalcAt = {},
        cleuUpsertAt = {},
        auraScanAt = {},
        eyeWaypoint = nil,
        sanctuaryAt = -1,
        sanctuaryVal = false,
        bgAt = -1,
        bgVal = false,
        pendingUnhushWho = nil,
        pendingRangeBoost = nil,
        origNameplateMaxDistance = nil,
        duelActive = false,
        lastDuelOpponentKey = nil,
        lastDuelOpponentGUID = nil,
        lastDuelAt = -999,
        lastHostileDamageAt = -999,
    },
}

function NS.NotifyDataChanged(scope)
    if scope == "all" and NS.ApplyLocalization then
        NS.ApplyLocalization()
    end
    if scope == "all" or scope == "list" or scope == "selection" then
        if NS.UpdateHeaderMetrics then NS.UpdateHeaderMetrics() end
        if NS.RefreshUI then
            if scope == "selection" and NS.RenderVisibleRows then
                NS.RenderVisibleRows()
            else
                NS.RefreshUI()
            end
        end
    end
    if scope == "all" or scope == "list" or scope == "killers" then
        if NS.RefreshKillersUI then NS.RefreshKillersUI() end
    end
    if scope == "all" or scope == "list" or scope == "pins" then
        if NS.RefreshAllPlateMarkers then NS.RefreshAllPlateMarkers() end
        if NS.RefreshWorldMapPins then NS.RefreshWorldMapPins() end
    end
    if scope == "all" or scope == "radar" then
        if NS.RefreshRadarUI then NS.RefreshRadarUI() end
    end
    if scope == "all" or scope == "settings" then
        if NS.RefreshSettingsControls then NS.RefreshSettingsControls() end
    end
    if NS.UpdateGuildsBadge then pcall(NS.UpdateGuildsBadge) end
end

-- ============================================================================
-- Target Lookup & Upsert
-- ============================================================================

local function IsSelfTarget(key, guid)
    local S = NS.State
    if guid and S.playerGUID and guid == S.playerGUID then return true end
    local selfKey = select(1, GetUnitFullName("player"))
    if selfKey and key == selfKey then return true end
    return false
end
NS.IsSelfTarget = IsSelfTarget

local function FindEntry(key, firstName)
    local db = _G.MyDeathNoteForeverDB
    if not db or not db.targets then return nil, nil end
    if key and db.targets[key] then
        return db.targets[key], key
    end
    if firstName and IsForeverClient() then
        local fk = LowerUTF8(firstName)
        local fallback = db.targets[fk]
        if fallback and not (fallback.name and fallback.name:find("[%s%-]")) then
            return fallback, fk
        end
        if key == fk then
            local foundEntry, foundKey, count = nil, nil, 0
            for ek, ee in pairs(db.targets) do
                if type(ee) == "table" and ee.firstName and LowerUTF8(ee.firstName) == fk then
                    foundEntry, foundKey = ee, ek
                    count = count + 1
                    if count > 1 then break end
                end
            end
            if count == 1 then return foundEntry, foundKey end
        end
    end
    return nil, nil
end
NS.FindEntry = FindEntry

local function FindEntryByGUID(guid)
    local db = _G.MyDeathNoteForeverDB
    if not guid or IsSecret(guid) or not db or not db.targets then return nil, nil end
    local S = NS.State
    S.guidIndex = S.guidIndex or {}
    local cachedKey = S.guidIndex[guid]
    if cachedKey then
        local cachedEntry = db.targets[cachedKey]
        if type(cachedEntry) == "table" and cachedEntry.guid == guid then
            return cachedEntry, cachedKey
        end
        S.guidIndex[guid] = nil
    end
    for k, e in pairs(db.targets) do
        if type(e) == "table" and e.guid then
            S.guidIndex[e.guid] = k
            if e.guid == guid then
                return e, k
            end
        end
    end
    return nil, nil
end
NS.FindEntryByGUID = FindEntryByGUID

local function MigrateEntryKeyReferences(oldKey, newKey, newDisplay)
    if not oldKey or not newKey or oldKey == newKey then return end
    local db = _G.MyDeathNoteForeverDB
    local S = NS.State
    if db and type(db.recentKillers) == "table" then
        for i = 1, #db.recentKillers do
            local rk = db.recentKillers[i]
            if type(rk) == "table" and rk.key == oldKey then
                rk.key = newKey
                if newDisplay and newDisplay ~= "" then rk.name = newDisplay end
            end
        end
    end
    if S.highlightedTargetKey == oldKey then S.highlightedTargetKey = newKey end
    if S.lastAlertAt[oldKey] ~= nil then
        S.lastAlertAt[newKey] = S.lastAlertAt[newKey] or S.lastAlertAt[oldKey]
        S.lastAlertAt[oldKey] = nil
    end
    if S.lastInspectRequestAt[oldKey] ~= nil then
        S.lastInspectRequestAt[newKey] = S.lastInspectRequestAt[newKey] or S.lastInspectRequestAt[oldKey]
        S.lastInspectRequestAt[oldKey] = nil
    end
    if S.runtimeCache.gsCalcAt[oldKey] ~= nil then
        S.runtimeCache.gsCalcAt[newKey] = S.runtimeCache.gsCalcAt[newKey] or S.runtimeCache.gsCalcAt[oldKey]
        S.runtimeCache.gsCalcAt[oldKey] = nil
    end
end
NS.MigrateEntryKeyReferences = MigrateEntryKeyReferences

local function UpsertTarget(rawName, opts)
    local db = InitDB()
    opts = opts or {}
    local key, display, firstName = NormalizeName(rawName, opts.surname)
    if not key or not display then return nil, false end
    if IsSelfTarget(key, opts.guid) then return nil, false end

    local now = time and SafeNum(time()) or 0
    local entry, existingKey = FindEntry(key, firstName)
    local isNew = (entry == nil)

    if entry and existingKey and existingKey ~= key and not db.targets[key] then
        db.targets[existingKey] = nil
        entry.key = key
        entry.name = display
        entry.fullName = display
        entry.firstName = firstName
        db.targets[key] = entry
        MigrateEntryKeyReferences(existingKey, key, display)
    end

    if isNew then
        entry = {
            key       = key,
            name      = display,
            fullName  = display,
            firstName = firstName,
            tracked   = true,
            killsOnMe = 0,
            myKills   = 0,
            addedAt   = now,
            source    = opts.source or "manual",
            online    = nil,
            whoStatus = "Ожидает проверки",
        }
        db.targets[key] = entry
    else
        if display:find(" ", 1, true) and not (entry.name and entry.name:find("[%s%-]")) then
            entry.name = display
            entry.fullName = display
        elseif not entry.fullName then
            entry.fullName = entry.name or display
        end
        if not entry.firstName then entry.firstName = firstName end
    end

    local prevOnline = entry.online
    local prevZone   = entry.zone

    if opts.guid then entry.guid = opts.guid end
    if opts.classFile then entry.classFile = opts.classFile end
    if opts.faction then entry.faction = opts.faction end
    if opts.raceFile and opts.raceFile ~= "" then entry.raceFile = opts.raceFile end
    if opts.sex and opts.sex > 0 then entry.sex = opts.sex end
    if opts.level and opts.level > 0 then entry.level = opts.level end
    if opts.gearScore and opts.gearScore > 0 then
        entry.gearScore = opts.gearScore
        entry.lastInspectAt = now
        entry.inspectStatus = nil
    end
    if opts.avgILvl and opts.avgILvl > 0 then
        entry.avgILvl = opts.avgILvl
        if not entry.lastInspectAt then entry.lastInspectAt = now end
    end
    if opts.inspectStatus ~= nil and type(opts.inspectStatus) == "string" then
        entry.inspectStatus = (opts.inspectStatus ~= "") and opts.inspectStatus or nil
    elseif opts.inspectStatus == false then
        entry.inspectStatus = nil
    end
    if opts.specName and opts.specName ~= "" then entry.specName = opts.specName end
    if opts.guild and opts.guild ~= "" then entry.guild = opts.guild end
    if opts.zone and opts.zone ~= "" then entry.zone = opts.zone end
    if opts.mapID and opts.mapID > 0 and opts.mapX and opts.mapY then
        entry.mapID = opts.mapID
        entry.mapX = opts.mapX
        entry.mapY = opts.mapY
        entry.coordUpdatedAt = opts.coordUpdatedAt or now
        if opts.coordZone and opts.coordZone ~= "" then entry.coordZone = opts.coordZone end
        if type(entry.trail) ~= "table" then entry.trail = {} end
        local lastPt = entry.trail[#entry.trail]
        local movedFar = true
        if lastPt and lastPt.mapID == opts.mapID then
            local d2 = (lastPt.mapX - opts.mapX) ^ 2 + (lastPt.mapY - opts.mapY) ^ 2
            movedFar = (d2 > 0.000225) or ((now - (lastPt.at or 0)) >= 60)
        end
        if movedFar then
            entry.trail[#entry.trail + 1] = {
                mapID = opts.mapID,
                mapX = opts.mapX,
                mapY = opts.mapY,
                zone = opts.coordZone or entry.zone,
                at = now,
            }
            while #entry.trail > 5 do table.remove(entry.trail, 1) end
        end
    end
    if opts.online ~= nil then entry.online = opts.online end
    if opts.whoStatus then entry.whoStatus = opts.whoStatus end
    if opts.note ~= nil then entry.note = opts.note end
    if opts.seen then entry.lastSeen = now end
    if opts.whoChecked then entry.lastWhoAt = now end

    if opts.killedMe then
        entry.killsOnMe = (entry.killsOnMe or 0) + 1
        entry.lastKillAt = now
        entry.lastSeen = now
        entry.online = true
        entry.whoStatus = "Убил вас!"
        if opts.source then entry.source = opts.source end
    end
    if opts.killedByMe then
        entry.myKills = (entry.myKills or 0) + 1
        entry.lastSeen = now
        entry.online = true
        entry.whoStatus = "Повержен в бою"
    end

    local s = db.settings
    if opts.whoChecked and entry.tracked then
        if prevOnline == false and entry.online == true then
            if s.alertSound and s.soundOnline then
                PlaySoundSafe((SOUNDKIT and SOUNDKIT.TELL_MESSAGE) or 3081, "Master")
            end
            if s.notifyOnlineChange then
                PrintMsg(string.format("|cff22c55eВ сети:|r %s — %s", entry.name, entry.zone or "Неизвестно"))
            end
        elseif s.notifyOnlineChange and prevOnline == true and entry.online == false then
            PrintMsg(string.format("|cff94a3b8Вышел из сети:|r %s", entry.name))
        elseif s.notifyOnlineChange and prevOnline == true and entry.online == true and entry.zone and prevZone and entry.zone ~= prevZone then
            PrintMsg(string.format("|cfff5b841Сменил локацию:|r %s -> %s", entry.name, entry.zone))
        end
    end

    return entry, isNew
end
NS.UpsertTarget = UpsertTarget
