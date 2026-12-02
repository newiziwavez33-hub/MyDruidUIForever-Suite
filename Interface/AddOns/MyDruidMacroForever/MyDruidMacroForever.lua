local ADDON_NAME = ...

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


-- ============================================================================
-- My Druid Macro Forever - Unified Feral Druid Combat & Macro Bar
-- ============================================================================

local CAT_FORM_SPELL_ID      = 768
local BEAR_FORM_SPELL_ID     = 5487
local DIRE_BEAR_SPELL_ID     = 9634
local PROWL_SPELL_ID         = 5215
local POUNCE_SPELL_ID        = 9005
local RAVAGE_SPELL_ID        = 6785
local RAKE_SPELL_ID          = 1822
local CLAW_SPELL_ID          = 1082
local SHRED_SPELL_ID         = 5221
local MANGLE_CAT_SPELL_ID    = 33876
local TIGERS_FURY_SPELL_ID   = 5217
local BERSERK_SPELL_ID       = 50334
local SAVAGE_ROAR_SPELL_ID   = 52610
local FAERIE_FERAL_SPELL_ID  = 16857
local FAERIE_SPELL_ID        = 770
local FEROCIOUS_BITE_ID      = 22568
local RIP_SPELL_ID           = 1079
local MAIM_SPELL_ID          = 22570
local BASH_SPELL_ID          = 5211
local FERAL_CHARGE_CAT_ID    = 49376
local FERAL_CHARGE_BEAR_ID   = 16979
local FERAL_CHARGE_FOREVER_ID = 1238122
local SHIFTING_POWER_ID      = 1322605
local PRIMAL_BITE_IDS        = { 407995, 1238069, 1238070 }
local LACERATE_FOREVER_IDS   = { 1328617, 1328616, 414644, 1235826, 1235827, 33745 }
local DASH_SPELL_ID          = 1850
local BARKSKIN_SPELL_ID      = 22812
local FRENZIED_REGEN_ID      = 22842
local SURVIVAL_INSTINCTS_ID  = 61336
local MAUL_SPELL_ID          = 6807
local SWIPE_SPELL_ID         = 779
local MANGLE_BEAR_SPELL_ID   = 33878
local LACERATE_SPELL_ID      = 33745
local ENRAGE_SPELL_ID        = 5229
local DEMO_ROAR_SPELL_ID     = 99
local GROWL_SPELL_ID         = 6795
local MARK_OF_THE_WILD_ID    = 1126
local GIFT_OF_THE_WILD_ID    = 21849
local THORNS_SPELL_ID        = 467
local INNERVATE_SPELL_ID     = 29166
local REBIRTH_SPELL_ID       = 20484
local ABOLISH_POISON_ID      = 2893
local CURE_POISON_ID         = 8946
local REMOVE_CURSE_ID        = 2782
local TRAVEL_FORM_ID         = 783
local AQUATIC_FORM_ID        = 1066

local TEX_CAT_FALLBACK      = "Interface\\Icons\\Ability_Druid_CatForm"
local TEX_WHITE             = "Interface\\Buttons\\WHITE8X8"
local BACKDROP_TEMPLATE     = BackdropTemplateMixin and "BackdropTemplate" or nil
local LDW_MEDIA             = "Interface\\AddOns\\" .. (ADDON_NAME or "MyDruidMacroForever") .. "\\Media\\"
local LDW_UI                = {
    foreverBg           = LDW_MEDIA .. "UI\\mdnf-bg-forever.png",
    pawIcon             = LDW_MEDIA .. "UI\\druid_paw_icon.png",
    redFlag             = LDW_MEDIA .. "UI\\druid_red_flag.png",
    skinFeralCat        = LDW_MEDIA .. "UI\\skin_feral_cat_panel.png",
    skinFeralCatL       = LDW_MEDIA .. "UI\\skin_feral_cat_left.png",
    skinFeralCatR       = LDW_MEDIA .. "UI\\skin_feral_cat_right.png",
    skinFeralCatC       = LDW_MEDIA .. "UI\\skin_feral_cat_crest.png",
    skinFeralCatHood    = LDW_MEDIA .. "UI\\skin_feral_cat_hood.png",
    skinFeralCatVines   = LDW_MEDIA .. "UI\\skin_feral_cat_topvines.png",
    skinFeralCatBanner  = LDW_MEDIA .. "UI\\skin_feral_cat_banner.png",
    skinFeralCatTray    = LDW_MEDIA .. "UI\\skin_feral_cat_tray.png",
    skinFeralCatEnergy  = LDW_MEDIA .. "UI\\skin_feral_cat_energy.png",
    skinFeralCatGem     = LDW_MEDIA .. "UI\\skin_feral_cat_gem.png",
    skinFeralCatLeaf    = LDW_MEDIA .. "UI\\skin_feral_cat_leaf.png",
    skinFeralCatUFBody  = LDW_MEDIA .. "UI\\skin_feral_cat_uf_body.png",
    skinFeralCatUFRing  = LDW_MEDIA .. "UI\\skin_feral_cat_uf_ring.png",
    skinFeralCatUFElite = LDW_MEDIA .. "UI\\skin_feral_cat_uf_elite.png",
    skinEmeraldDream    = LDW_MEDIA .. "UI\\skin_emerald_dream_panel.png",
    skinEmeraldDreamL   = LDW_MEDIA .. "UI\\skin_emerald_dream_left.png",
    skinEmeraldDreamR   = LDW_MEDIA .. "UI\\skin_emerald_dream_right.png",
    skinEmeraldDreamC   = LDW_MEDIA .. "UI\\skin_emerald_dream_crest.png",
    skinEmeraldDreamHood   = LDW_MEDIA .. "UI\\skin_emerald_dream_hood.png",
    skinEmeraldDreamVines  = LDW_MEDIA .. "UI\\skin_emerald_dream_topvines.png",
    skinEmeraldDreamBanner = LDW_MEDIA .. "UI\\skin_emerald_dream_banner.png",
    skinEmeraldDreamTray   = LDW_MEDIA .. "UI\\skin_emerald_dream_tray.png",
    skinEmeraldDreamEnergy = LDW_MEDIA .. "UI\\skin_emerald_dream_energy.png",
    skinEmeraldDreamGem    = LDW_MEDIA .. "UI\\skin_emerald_dream_gem.png",
    skinEmeraldDreamLeaf   = LDW_MEDIA .. "UI\\skin_emerald_dream_leaf.png",
    skinEmeraldDreamUFBody  = LDW_MEDIA .. "UI\\skin_emerald_dream_uf_body.png",
    skinEmeraldDreamUFRing  = LDW_MEDIA .. "UI\\skin_emerald_dream_uf_ring.png",
    skinEmeraldDreamUFElite = LDW_MEDIA .. "UI\\skin_emerald_dream_uf_elite.png",
    skinMoonGuard       = LDW_MEDIA .. "UI\\skin_moon_guardian_panel.png",
    skinMoonGuardL      = LDW_MEDIA .. "UI\\skin_moon_guardian_left.png",
    skinMoonGuardR      = LDW_MEDIA .. "UI\\skin_moon_guardian_right.png",
    skinMoonGuardC      = LDW_MEDIA .. "UI\\skin_moon_guardian_crest.png",
    skinMoonGuardHood   = LDW_MEDIA .. "UI\\skin_moon_guardian_hood.png",
    skinMoonGuardVines  = LDW_MEDIA .. "UI\\skin_moon_guardian_topvines.png",
    skinMoonGuardBanner = LDW_MEDIA .. "UI\\skin_moon_guardian_banner.png",
    skinMoonGuardTray   = LDW_MEDIA .. "UI\\skin_moon_guardian_tray.png",
    skinMoonGuardEnergy = LDW_MEDIA .. "UI\\skin_moon_guardian_energy.png",
    skinMoonGuardGem    = LDW_MEDIA .. "UI\\skin_moon_guardian_gem.png",
    skinMoonGuardLeaf   = LDW_MEDIA .. "UI\\skin_moon_guardian_leaf.png",
    skinMoonGuardUFBody  = LDW_MEDIA .. "UI\\skin_moon_guardian_uf_body.png",
    skinMoonGuardUFRing  = LDW_MEDIA .. "UI\\skin_moon_guardian_uf_ring.png",
    skinMoonGuardUFElite = LDW_MEDIA .. "UI\\skin_moon_guardian_uf_elite.png",
    skinSunwalkerTray    = LDW_MEDIA .. "UI\\skin_sunwalker_grove_tray.png",
    skinSunwalkerUFBody  = LDW_MEDIA .. "UI\\skin_sunwalker_grove_uf_body.png",
    skinSunwalkerUFRing  = LDW_MEDIA .. "UI\\skin_sunwalker_grove_uf_ring.png",
    skinSunwalkerUFElite = LDW_MEDIA .. "UI\\skin_sunwalker_grove_uf_elite.png",
    skinNordrassilTray    = LDW_MEDIA .. "UI\\skin_nordrassil_bark_tray.png",
    skinNordrassilUFBody  = LDW_MEDIA .. "UI\\skin_nordrassil_bark_uf_body.png",
    skinNordrassilUFRing  = LDW_MEDIA .. "UI\\skin_nordrassil_bark_uf_ring.png",
    skinNordrassilUFElite = LDW_MEDIA .. "UI\\skin_nordrassil_bark_uf_elite.png",
    circleMask          = LDW_MEDIA .. "UI\\Circle_Mask.tga",
    fadeRight           = LDW_MEDIA .. "UI\\fade-right.tga",
    close               = LDW_MEDIA .. "UI\\close.png",
    filter              = LDW_MEDIA .. "UI\\filter.png",
    delete              = LDW_MEDIA .. "UI\\delete.png",
    chevron             = LDW_MEDIA .. "UI\\chevron.png",
    resize              = LDW_MEDIA .. "UI\\resize.png",
    settings            = LDW_MEDIA .. "UI\\settings.png",
    list                = LDW_MEDIA .. "UI\\list.png",
    info                = LDW_MEDIA .. "UI\\info.png",
    fontMed             = LDW_MEDIA .. "Fonts\\FiraSans_Medium.ttf",
    fontBold            = LDW_MEDIA .. "Fonts\\FiraSans_Bold.ttf",
}

_G.BINDING_HEADER_LOOKDRUWAR = "My Druid Macro Forever"
_G["BINDING_NAME_CLICK LookDruWarButton:LeftButton"]         = "1. Кот + Невидимость"
_G["BINDING_NAME_CLICK LookDruWarBtn_Opener:LeftButton"]     = "2. Опенер (Наскок / Глубокая рана)"
_G["BINDING_NAME_CLICK LookDruWarBtn_Burst:LeftButton"]      = "3. Бурст (Тигриное неистовство + Берсерк)"
_G["BINDING_NAME_CLICK LookDruWarBtn_Powershift:LeftButton"] = "4. Powershift (+40 энергии)"
_G["BINDING_NAME_CLICK LookDruWarBtn_Faerie:LeftButton"]     = "5. Волшебный огонь -> Свирепый укус"
_G["BINDING_NAME_CLICK LookDruWarBtn_Shred:LeftButton"]      = "6. Увечье -> Полоснуть"
_G["BINDING_NAME_CLICK LookDruWarBtn_Finisher:LeftButton"]   = "7. Дикий рёв -> Разорвать -> Укус"
_G["BINDING_NAME_CLICK LookDruWarBtn_Charge:LeftButton"]     = "8. Миша: Рывок / Оглушить"
_G["BINDING_NAME_CLICK LookDruWarBtn_BearMangle:LeftButton"] = "9. Миша: Увечье -> Растерзать + Трёпка"
_G["BINDING_NAME_CLICK LookDruWarBtn_BearSwipe:LeftButton"]  = "10. Миша: Устраш. рёв -> Размах + Трёпка"
_G["BINDING_NAME_CLICK LookDruWarBtn_BearTank:LeftButton"]   = "11. Миша: Сейв + Ярость + Берсерк + Рык"
for bi = 1, 11 do
    _G["BINDING_NAME_CLICK LookDruWarBuffBtn_" .. bi .. ":LeftButton"] = "Баф / Книга #" .. bi
end
for ei = 1, 66 do
    local er = math.floor((ei - 1) / 11) + 1
    local ec = ((ei - 1) % 11) + 1
    _G["BINDING_NAME_CLICK LookDruWarExtraBtn_" .. ei .. ":LeftButton"] = (er == 1) and ("Своя панель #" .. ec) or string.format("Доп. панель #%d — #%d", er, ec)
end
_G["BINDING_NAME_CLICK LookDruWarStanceBtn_1:LeftButton"] = "Стойка 1: Облик медведя"
_G["BINDING_NAME_CLICK LookDruWarStanceBtn_2:LeftButton"] = "Стойка 2: Облик кошки"
_G["BINDING_NAME_CLICK LookDruWarStanceBtn_3:LeftButton"] = "Стойка 3: Походный / Водный"

local PANEL_SKIN_ORDER = {
    "feral_cat", "emerald_dream", "moon_guardian",
    "obsidian", "nordrassil_bark", "sunwalker_grove",
    "frostmourne_ice", "blood_elf_ruby", "fel_legion",
}
local PANEL_SKINS = {
    feral_cat = {
        id         = "feral_cat",
        name       = "Когтистый Хищник",
        desc       = "Резное дерево и бронза друида, пантера и саблезуб",
        artTex     = LDW_UI.skinFeralCat,
        wingLeft   = LDW_UI.skinFeralCatL,
        wingRight  = LDW_UI.skinFeralCatR,
        crestTop   = LDW_UI.skinFeralCatC,
        hoodTex    = LDW_UI.skinFeralCatHood,
        vinesTex   = LDW_UI.skinFeralCatVines,
        bannerTex  = LDW_UI.skinFeralCatBanner,
        trayTex    = LDW_UI.skinFeralCatTray,
        energyTex  = LDW_UI.skinFeralCatEnergy,
        gemTex     = LDW_UI.skinFeralCatGem,
        leafTex    = LDW_UI.skinFeralCatLeaf,
        ufBodyTex  = LDW_UI.skinFeralCatUFBody,
        ufRingTex  = LDW_UI.skinFeralCatUFRing,
        ufEliteTex = LDW_UI.skinFeralCatUFElite,
        artAlpha   = 1.00,
        scrim      = { 0.04, 0.02, 0.01, 0.06 },
        barBg      = { 0.140, 0.085, 0.048, 0.98 },
        barEdge    = { 0.80, 0.56, 0.25, 0.96 },
        topGlint   = { 0.94, 0.76, 0.42, 0.82 },
        btnBg      = { 0.068, 0.040, 0.024, 0.96 },
        catTxt     = { 0.99, 0.92, 0.78, 1.00 },
        catLine    = { 0.78, 0.54, 0.24, 0.00 },
        bearTxt    = { 0.99, 0.92, 0.78, 1.00 },
        bearLine   = { 0.78, 0.54, 0.24, 0.00 },
        buffTxt    = { 0.99, 0.92, 0.78, 0.98 },
        buffLine   = { 0.78, 0.54, 0.24, 0.00 },
        extTxt     = { 0.99, 0.92, 0.78, 1.00 },
        extLine    = { 0.78, 0.54, 0.24, 0.00 },
        extBorder  = { 0.82, 0.58, 0.26 },
        stanceTxt  = { 0.99, 0.93, 0.79, 1.00 },
        stanceLine = { 0.84, 0.58, 0.24, 0.00 },
    },
    emerald_dream = {
        id         = "emerald_dream",
        name       = "Изумрудный Сон",
        desc       = "Ветви рощи Кенария, изумрудная лапа и нефритовое дерево",
        artTex     = LDW_UI.skinEmeraldDream,
        wingLeft   = LDW_UI.skinEmeraldDreamL,
        wingRight  = LDW_UI.skinEmeraldDreamR,
        crestTop   = LDW_UI.skinEmeraldDreamC,
        hoodTex    = LDW_UI.skinEmeraldDreamHood,
        vinesTex   = LDW_UI.skinEmeraldDreamVines,
        bannerTex  = LDW_UI.skinEmeraldDreamBanner,
        trayTex    = LDW_UI.skinEmeraldDreamTray,
        energyTex  = LDW_UI.skinEmeraldDreamEnergy,
        gemTex     = LDW_UI.skinEmeraldDreamGem,
        leafTex    = LDW_UI.skinEmeraldDreamLeaf,
        ufBodyTex  = LDW_UI.skinEmeraldDreamUFBody,
        ufRingTex  = LDW_UI.skinEmeraldDreamUFRing,
        ufEliteTex = LDW_UI.skinEmeraldDreamUFElite,
        artAlpha   = 1.00,
        scrim      = { 0.01, 0.04, 0.02, 0.08 },
        barBg      = { 0.055, 0.135, 0.088, 0.98 },
        barEdge    = { 0.34, 0.80, 0.52, 0.96 },
        topGlint   = { 0.56, 0.96, 0.70, 0.85 },
        btnBg      = { 0.032, 0.072, 0.048, 0.96 },
        catTxt     = { 0.88, 0.98, 0.84, 1.00 },
        catLine    = { 0.34, 0.80, 0.52, 0.00 },
        bearTxt    = { 0.82, 0.98, 0.88, 1.00 },
        bearLine   = { 0.34, 0.80, 0.52, 0.00 },
        buffTxt    = { 0.86, 0.96, 0.88, 0.98 },
        buffLine   = { 0.34, 0.80, 0.52, 0.00 },
        extTxt     = { 0.88, 0.98, 0.84, 1.00 },
        extLine    = { 0.34, 0.80, 0.52, 0.00 },
        extBorder  = { 0.34, 0.84, 0.54 },
        stanceTxt  = { 0.90, 1.00, 0.90, 1.00 },
        stanceLine = { 0.34, 0.86, 0.56, 0.00 },
    },
    moon_guardian = {
        id         = "moon_guardian",
        name       = "Страж Луны",
        desc       = "Резное серебро Элуны, медведь Урсока и астральная лапа",
        artTex     = LDW_UI.skinMoonGuard,
        wingLeft   = LDW_UI.skinMoonGuardL,
        wingRight  = LDW_UI.skinMoonGuardR,
        crestTop   = LDW_UI.skinMoonGuardC,
        hoodTex    = LDW_UI.skinMoonGuardHood,
        vinesTex   = LDW_UI.skinMoonGuardVines,
        bannerTex  = LDW_UI.skinMoonGuardBanner,
        trayTex    = LDW_UI.skinMoonGuardTray,
        energyTex  = LDW_UI.skinMoonGuardEnergy,
        gemTex     = LDW_UI.skinMoonGuardGem,
        leafTex    = LDW_UI.skinMoonGuardLeaf,
        ufBodyTex  = LDW_UI.skinMoonGuardUFBody,
        ufRingTex  = LDW_UI.skinMoonGuardUFRing,
        ufEliteTex = LDW_UI.skinMoonGuardUFElite,
        artAlpha   = 1.00,
        scrim      = { 0.02, 0.03, 0.07, 0.08 },
        barBg      = { 0.070, 0.095, 0.165, 0.98 },
        barEdge    = { 0.56, 0.72, 0.96, 0.96 },
        topGlint   = { 0.72, 0.86, 1.00, 0.85 },
        btnBg      = { 0.038, 0.052, 0.094, 0.96 },
        catTxt     = { 0.90, 0.94, 1.00, 1.00 },
        catLine    = { 0.56, 0.74, 0.98, 0.00 },
        bearTxt    = { 0.84, 0.92, 1.00, 1.00 },
        bearLine   = { 0.56, 0.74, 0.98, 0.00 },
        buffTxt    = { 0.88, 0.92, 1.00, 0.98 },
        buffLine   = { 0.56, 0.74, 0.98, 0.00 },
        extTxt     = { 0.90, 0.94, 1.00, 1.00 },
        extLine    = { 0.56, 0.74, 0.98, 0.00 },
        extBorder  = { 0.56, 0.74, 0.98 },
        stanceTxt  = { 0.94, 0.96, 1.00, 1.00 },
        stanceLine = { 0.62, 0.78, 1.00, 0.00 },
    },
    obsidian = {
        id = "obsidian", name = "Obsidian Amber", desc = "Чёрный обсидиан, сталь и янтарное золото Forever",
        artTex = LDW_UI.skinFeralCat, wingLeft = LDW_UI.skinFeralCatL, wingRight = LDW_UI.skinFeralCatR,
        crestTop = LDW_UI.skinFeralCatC, hoodTex = LDW_UI.skinFeralCatHood, vinesTex = LDW_UI.skinFeralCatVines,
        bannerTex = LDW_UI.skinFeralCatBanner, trayTex = LDW_UI.skinFeralCatTray,
        energyTex = LDW_UI.skinFeralCatEnergy, gemTex = LDW_UI.skinFeralCatGem, leafTex = LDW_UI.skinFeralCatLeaf,
        ufBodyTex = LDW_UI.skinFeralCatUFBody, ufRingTex = LDW_UI.skinFeralCatUFRing, ufEliteTex = LDW_UI.skinFeralCatUFElite,
        artAlpha = 1.00, scrim = { 0.02, 0.02, 0.03, 0.10 },
        barBg = { 0.055, 0.071, 0.102, 0.98 }, barEdge = { 0.86, 0.66, 0.50, 0.96 }, topGlint = { 1.00, 0.85, 0.60, 0.85 },
        btnBg = { 0.043, 0.055, 0.078, 0.96 }, catTxt = { 1.00, 0.92, 0.76, 1 }, catLine = { 0.86, 0.66, 0.50, 0 },
        bearTxt = { 1.00, 0.90, 0.72, 1 }, bearLine = { 0.86, 0.66, 0.50, 0 }, buffTxt = { 0.96, 0.94, 0.88, 1 }, buffLine = { 0.86, 0.66, 0.50, 0 },
        extTxt = { 1.00, 0.92, 0.76, 1 }, extLine = { 0.86, 0.66, 0.50, 0 }, extBorder = { 0.86, 0.66, 0.50 },
        stanceTxt = { 1.00, 0.95, 0.82, 1 }, stanceLine = { 0.86, 0.66, 0.50, 0 },
    },
    nordrassil_bark = {
        id = "nordrassil_bark", name = "Древо Нордрассил", desc = "Живая кора Мирового Древа, янтарный сок и лесной изумруд",
        artTex = LDW_UI.skinFeralCat, wingLeft = LDW_UI.skinFeralCatL, wingRight = LDW_UI.skinFeralCatR,
        crestTop = LDW_UI.skinFeralCatC, hoodTex = LDW_UI.skinFeralCatHood, vinesTex = LDW_UI.skinFeralCatVines,
        bannerTex = LDW_UI.skinFeralCatBanner, trayTex = LDW_UI.skinNordrassilTray or LDW_UI.skinFeralCatTray,
        energyTex = LDW_UI.skinFeralCatEnergy, gemTex = LDW_UI.skinFeralCatGem, leafTex = LDW_UI.skinFeralCatLeaf,
        ufBodyTex = LDW_UI.skinNordrassilUFBody or LDW_UI.skinFeralCatUFBody,
        ufRingTex = LDW_UI.skinNordrassilUFRing or LDW_UI.skinFeralCatUFRing,
        ufEliteTex = LDW_UI.skinNordrassilUFElite or LDW_UI.skinFeralCatUFElite,
        artAlpha = 1.00, scrim = { 0.04, 0.03, 0.02, 0.08 },
        barBg = { 0.07, 0.05, 0.04, 0.96 }, barEdge = { 0.88, 0.62, 0.18, 0.96 }, topGlint = { 0.96, 0.78, 0.30, 0.85 },
        btnBg = { 0.06, 0.04, 0.03, 0.96 }, catTxt = { 0.96, 0.86, 0.64, 1 }, catLine = { 0.88, 0.62, 0.18, 0 },
        bearTxt = { 0.88, 0.96, 0.76, 1 }, bearLine = { 0.20, 0.72, 0.42, 0 }, buffTxt = { 0.94, 0.88, 0.76, 1 }, buffLine = { 0.88, 0.62, 0.18, 0 },
        extTxt = { 0.96, 0.86, 0.64, 1 }, extLine = { 0.88, 0.62, 0.18, 0 }, extBorder = { 0.88, 0.62, 0.18 },
        stanceTxt = { 0.98, 0.92, 0.76, 1 }, stanceLine = { 0.88, 0.62, 0.18, 0 },
    },
    sunwalker_grove = {
        id = "sunwalker_grove", name = "Солнечная Роща", desc = "Золото рассвета, тёплая бронза и солнечный свет",
        artTex = LDW_UI.skinFeralCat, wingLeft = LDW_UI.skinFeralCatL, wingRight = LDW_UI.skinFeralCatR,
        crestTop = LDW_UI.skinFeralCatC, hoodTex = LDW_UI.skinFeralCatHood, vinesTex = LDW_UI.skinFeralCatVines,
        bannerTex = LDW_UI.skinFeralCatBanner, trayTex = LDW_UI.skinSunwalkerTray or LDW_UI.skinFeralCatTray,
        energyTex = LDW_UI.skinFeralCatEnergy, gemTex = LDW_UI.skinFeralCatGem, leafTex = LDW_UI.skinFeralCatLeaf,
        ufBodyTex = LDW_UI.skinSunwalkerUFBody or LDW_UI.skinFeralCatUFBody,
        ufRingTex = LDW_UI.skinSunwalkerUFRing or LDW_UI.skinFeralCatUFRing,
        ufEliteTex = LDW_UI.skinSunwalkerUFElite or LDW_UI.skinFeralCatUFElite,
        artAlpha = 1.00, scrim = { 0.05, 0.03, 0.01, 0.08 },
        barBg = { 0.09, 0.06, 0.03, 0.96 }, barEdge = { 0.98, 0.76, 0.24, 0.96 }, topGlint = { 1.00, 0.90, 0.52, 0.85 },
        btnBg = { 0.07, 0.05, 0.02, 0.96 }, catTxt = { 1.00, 0.90, 0.58, 1 }, catLine = { 0.98, 0.76, 0.24, 0 },
        bearTxt = { 1.00, 0.88, 0.56, 1 }, bearLine = { 0.98, 0.76, 0.24, 0 }, buffTxt = { 0.98, 0.92, 0.78, 1 }, buffLine = { 0.98, 0.76, 0.24, 0 },
        extTxt = { 1.00, 0.90, 0.58, 1 }, extLine = { 0.98, 0.76, 0.24, 0 }, extBorder = { 0.98, 0.76, 0.24 },
        stanceTxt = { 1.00, 0.94, 0.74, 1 }, stanceLine = { 0.98, 0.76, 0.24, 0 },
    },
    frostmourne_ice = {
        id = "frostmourne_ice", name = "Ледяная Корона", desc = "Ледяная сталь Цитадели, рунический голубой и обсидиан",
        artTex = LDW_UI.skinMoonGuard, wingLeft = LDW_UI.skinMoonGuardL, wingRight = LDW_UI.skinMoonGuardR,
        crestTop = LDW_UI.skinMoonGuardC, hoodTex = LDW_UI.skinMoonGuardHood, vinesTex = LDW_UI.skinMoonGuardVines,
        bannerTex = LDW_UI.skinMoonGuardBanner, trayTex = LDW_UI.skinMoonGuardTray,
        energyTex = LDW_UI.skinMoonGuardEnergy, gemTex = LDW_UI.skinMoonGuardGem, leafTex = LDW_UI.skinMoonGuardLeaf,
        ufBodyTex = LDW_UI.skinMoonGuardUFBody, ufRingTex = LDW_UI.skinMoonGuardUFRing, ufEliteTex = LDW_UI.skinMoonGuardUFElite,
        artAlpha = 1.00, scrim = { 0.01, 0.04, 0.08, 0.10 },
        barBg = { 0.04, 0.06, 0.09, 0.96 }, barEdge = { 0.28, 0.76, 0.98, 0.96 }, topGlint = { 0.68, 0.92, 1.00, 0.85 },
        btnBg = { 0.03, 0.05, 0.08, 0.96 }, catTxt = { 0.68, 0.92, 1.00, 1 }, catLine = { 0.28, 0.76, 0.98, 0 },
        bearTxt = { 0.68, 0.92, 1.00, 1 }, bearLine = { 0.28, 0.76, 0.98, 0 }, buffTxt = { 0.82, 0.95, 1.00, 1 }, buffLine = { 0.28, 0.76, 0.98, 0 },
        extTxt = { 0.68, 0.92, 1.00, 1 }, extLine = { 0.28, 0.76, 0.98, 0 }, extBorder = { 0.28, 0.76, 0.98 },
        stanceTxt = { 0.84, 0.96, 1.00, 1 }, stanceLine = { 0.28, 0.76, 0.98, 0 },
    },
    blood_elf_ruby = {
        id = "blood_elf_ruby", name = "Кровь Син'дорай", desc = "Рубиновый багрянец Луносвета и арканное золото",
        artTex = LDW_UI.skinFeralCat, wingLeft = LDW_UI.skinFeralCatL, wingRight = LDW_UI.skinFeralCatR,
        crestTop = LDW_UI.skinFeralCatC, hoodTex = LDW_UI.skinFeralCatHood, vinesTex = LDW_UI.skinFeralCatVines,
        bannerTex = LDW_UI.skinFeralCatBanner, trayTex = LDW_UI.skinFeralCatTray,
        energyTex = LDW_UI.skinFeralCatEnergy, gemTex = LDW_UI.skinFeralCatGem, leafTex = LDW_UI.skinFeralCatLeaf,
        ufBodyTex = LDW_UI.skinFeralCatUFBody, ufRingTex = LDW_UI.skinFeralCatUFRing, ufEliteTex = LDW_UI.skinFeralCatUFElite,
        artAlpha = 1.00, scrim = { 0.08, 0.01, 0.03, 0.10 },
        barBg = { 0.09, 0.03, 0.05, 0.96 }, barEdge = { 0.86, 0.14, 0.24, 0.96 }, topGlint = { 1.00, 0.80, 0.36, 0.85 },
        btnBg = { 0.07, 0.02, 0.04, 0.96 }, catTxt = { 1.00, 0.80, 0.36, 1 }, catLine = { 0.86, 0.14, 0.24, 0 },
        bearTxt = { 1.00, 0.68, 0.72, 1 }, bearLine = { 0.86, 0.14, 0.24, 0 }, buffTxt = { 0.98, 0.86, 0.78, 1 }, buffLine = { 0.86, 0.14, 0.24, 0 },
        extTxt = { 1.00, 0.80, 0.36, 1 }, extLine = { 0.86, 0.14, 0.24, 0 }, extBorder = { 0.86, 0.14, 0.24 },
        stanceTxt = { 1.00, 0.86, 0.56, 1 }, stanceLine = { 0.86, 0.14, 0.24, 0 },
    },
    fel_legion = {
        id = "fel_legion", name = "Скверна Легиона", desc = "Неоновый зелёный скверны, обугленное железо и фиолет",
        artTex = LDW_UI.skinEmeraldDream, wingLeft = LDW_UI.skinEmeraldDreamL, wingRight = LDW_UI.skinEmeraldDreamR,
        crestTop = LDW_UI.skinEmeraldDreamC, hoodTex = LDW_UI.skinEmeraldDreamHood, vinesTex = LDW_UI.skinEmeraldDreamVines,
        bannerTex = LDW_UI.skinEmeraldDreamBanner, trayTex = LDW_UI.skinEmeraldDreamTray,
        energyTex = LDW_UI.skinEmeraldDreamEnergy, gemTex = LDW_UI.skinEmeraldDreamGem, leafTex = LDW_UI.skinEmeraldDreamLeaf,
        ufBodyTex = LDW_UI.skinEmeraldDreamUFBody, ufRingTex = LDW_UI.skinEmeraldDreamUFRing, ufEliteTex = LDW_UI.skinEmeraldDreamUFElite,
        artAlpha = 1.00, scrim = { 0.02, 0.05, 0.02, 0.10 },
        barBg = { 0.05, 0.04, 0.07, 0.96 }, barEdge = { 0.36, 0.96, 0.18, 0.96 }, topGlint = { 0.78, 1.00, 0.38, 0.85 },
        btnBg = { 0.04, 0.03, 0.05, 0.96 }, catTxt = { 0.78, 1.00, 0.38, 1 }, catLine = { 0.36, 0.96, 0.18, 0 },
        bearTxt = { 0.64, 0.98, 0.44, 1 }, bearLine = { 0.36, 0.96, 0.18, 0 }, buffTxt = { 0.84, 0.98, 0.78, 1 }, buffLine = { 0.36, 0.96, 0.18, 0 },
        extTxt = { 0.78, 1.00, 0.38, 1 }, extLine = { 0.36, 0.96, 0.18, 0 }, extBorder = { 0.36, 0.96, 0.18 },
        stanceTxt = { 0.82, 1.00, 0.56, 1 }, stanceLine = { 0.36, 0.96, 0.18, 0 },
    },
}

local DEFAULT_DB = {
    point          = { "BOTTOM", "UIParent", "BOTTOM", 0, 34 },
    size           = 42,
    locked         = false,
    hotkey         = nil,
    hotkeys        = {},
    skin           = "feral_cat",
    addedExtraBars = 0,
    showPowerBar   = true,
    showTick       = true,
    showTracker    = true,
    showUnitFrames = true,
    ufSkin         = "auto",
    ufScale        = 1.0,
    ufWidth        = 266,
    ufLocked       = false,
    ufShowSecMana  = true,
    ufShowAuras    = false,
    ufShowCastbar  = true,
    playerUFPoint  = { "CENTER", "UIParent", "CENTER", -445, -80 },
    targetUFPoint  = { "CENTER", "UIParent", "CENTER",  445, -80 },
    activeProfile  = "Универсальный",
    profiles       = {},
    autoSpecProfile = false,
    specProfiles   = {},
    minimapAngle   = 215,
    minimapShown   = true,
    bookScale      = 1.0,
    bookW          = 980,
    bookH          = 640,
    hintGlow       = true,
    interruptGlow  = true,
    hiddenBuiltins = {},
    exportedMacros = {},
    showNameplates = true,
    npSkin         = "auto",
    npScale        = 1.0,
    npWidth        = 148,
    npShowMyDots   = false,
    npShowCastbar  = true,
    npShowCP       = true,
    hideBlizzardBars = true,
    skinExtraBars    = true,
    extraBarsLocked  = false,
}

local function IsSecret(v)
    return issecretvalue and issecretvalue(v) or false
end

local function SafeStr(v)
    if IsSecret(v) then return nil end
    if type(v) == "string" and v ~= "" then return v end
    return nil
end

local function SafeNum(v)
    if IsSecret(v) then return nil end
    if type(v) == "number" and v == v and v ~= math.huge and v ~= -math.huge then
        return v
    end
    return nil
end

local function SafeBool(v)
    if IsSecret(v) then return nil end
    if type(v) == "boolean" then return v end
    return nil
end

local knownBookIDs = {}
local knownBookNames = {}
local highestSpellByNorm = {}
local highestSpellByID = {}
local spellBookList = {}
local spellBookScanned = false
local foreverSpells = {}
local GetRawSpellNameSubtext
local MDM = { itemList = {}, profileNames = { "Универсальный", "Ферал PvE", "Ферал PvP", "Медведь-танк", "Фарм / Полёты" } }

local Utf8Lower
do
    local CYR_LOWER_MAP = {
        ["А"]="а", ["Б"]="б", ["В"]="в", ["Г"]="г", ["Д"]="д", ["Е"]="е", ["Ё"]="ё", ["Ж"]="ж",
        ["З"]="з", ["И"]="и", ["Й"]="й", ["К"]="к", ["Л"]="л", ["М"]="м", ["Н"]="н", ["О"]="о",
        ["П"]="п", ["Р"]="р", ["С"]="с", ["Т"]="т", ["У"]="у", ["Ф"]="ф", ["Х"]="х", ["Ц"]="ц",
        ["Ч"]="ч", ["Ш"]="ш", ["Щ"]="щ", ["Ъ"]="ъ", ["Ы"]="ы", ["Ь"]="ь", ["Э"]="э", ["Ю"]="ю", ["Я"]="я",
    }
    Utf8Lower = function(s)
        if IsSecret(s) or type(s) ~= "string" then return nil end
        return (s:gsub("[\208\209].", CYR_LOWER_MAP)):lower()
    end
end

local function CleanSpellName(name)
    if IsSecret(name) or type(name) ~= "string" then return nil end
    local s = name:gsub("%s*%([^)]*[Уу][Рр][Оо][Вв][^)]*%)", "")
    s = s:gsub("%s*%([^)]*[Уу]ров[^)]*%)", "")
    s = s:gsub("%s*%([^)]*[Rr]ank[^)]*%)", "")
    s = s:gsub("^%s+", ""):gsub("%s+$", "")
    return s
end

local function NormalizeSpellKey(name)
    if type(name) ~= "string" then return nil end
    local clean = CleanSpellName(name)
    return clean and Utf8Lower(clean) or nil
end

local function ExtractSpellRankNum(text)
    local s = SafeStr(text)
    if not s then return 0 end
    local low = Utf8Lower(s)
    if low and (low:find("уров", 1, true) or low:find("rank", 1, true)) then
        local n = tonumber(low:match("(%d+)"))
        if n then return n end
    end
    return 0
end

local function IsPassiveSpellSafe(spellId)
    if not spellId then return false end
    if C_Spell and C_Spell.IsSpellPassive then
        local ok, res = pcall(C_Spell.IsSpellPassive, spellId)
        if ok and not IsSecret(res) then return res == true end
    end
    if IsPassiveSpell then
        local ok, res = pcall(IsPassiveSpell, spellId)
        if ok and not IsSecret(res) then return res == true end
    end
    return false
end

local function GetSpellIconImmediate(spellId)
    if not spellId then return nil end
    if C_Spell and C_Spell.GetSpellTexture then
        local ok, tex = pcall(C_Spell.GetSpellTexture, spellId)
        if ok and not IsSecret(tex) and tex then return tex end
    end
    if GetSpellTexture then
        local ok, tex = pcall(GetSpellTexture, spellId)
        if ok and not IsSecret(tex) and tex then return tex end
    end
    if GetSpellInfo then
        local ok, _, _, icon = pcall(GetSpellInfo, spellId)
        if ok and not IsSecret(icon) and icon then return icon end
    end
    return nil
end

local function AddSpellToBookIndex(sid, sName, isPassive, seenEntry, scanSeq)
    if sid then knownBookIDs[sid] = true end
    if sName then
        knownBookNames[sName:lower()] = sName
        local norm = NormalizeSpellKey(sName)
        if norm then
            knownBookNames[norm] = sName
            local cleanName = CleanSpellName(sName)
            local rawN, rawSub = nil, nil
            if sid and GetRawSpellNameSubtext then
                rawN, rawSub = GetRawSpellNameSubtext(sid)
            end
            local rankNum = math.max(ExtractSpellRankNum(sName), ExtractSpellRankNum(rawSub))
            local seq = scanSeq or 0
            local iconTex = GetSpellIconImmediate(sid)

            local prev = highestSpellByNorm[norm]
            local isBetter = (not prev)
                or (rankNum > (prev.rankNum or 0))
                or (rankNum == (prev.rankNum or 0) and seq >= (prev.scanSeq or 0) and ((sid or 0) >= (prev.spellId or 0) or rankNum == 0))
            if isBetter then
                local best = {
                    spellId   = sid or (prev and prev.spellId),
                    name      = cleanName or (prev and prev.name) or sName,
                    icon      = iconTex or (prev and prev.icon),
                    rankNum   = rankNum,
                    subtext   = rawSub or (prev and prev.subtext),
                    scanSeq   = seq,
                }
                highestSpellByNorm[norm] = best
                if best.spellId then highestSpellByID[best.spellId] = best end
                if sid then highestSpellByID[sid] = best end
                if prev and prev.spellId then highestSpellByID[prev.spellId] = best end
            elseif sid then
                highestSpellByID[sid] = prev
            end

            local bestEntry = highestSpellByNorm[norm]
            if sid == SHIFTING_POWER_ID or norm:find("shifting power", 1, true) or norm:find("переменчивая сила", 1, true) or norm == "смена облика" then
                foreverSpells.shiftingPower = { id = bestEntry.spellId or SHIFTING_POWER_ID, name = bestEntry.name or cleanName }
            elseif sid == 407995 or sid == 1238069 or sid == 1238070 or norm:find("primal bite", 1, true) or norm:find("первобытный укус", 1, true) then
                foreverSpells.primalBite = { id = bestEntry.spellId or 407995, name = bestEntry.name or cleanName }
            elseif sid == 1328617 or sid == 1328616 or sid == 414644 or sid == 1235826 or sid == 1235827 or sid == LACERATE_SPELL_ID or norm == "растерзать" or norm == "lacerate" then
                foreverSpells.lacerate = { id = bestEntry.spellId or LACERATE_SPELL_ID, name = bestEntry.name or cleanName }
            elseif sid == FERAL_CHARGE_FOREVER_ID or sid == FERAL_CHARGE_BEAR_ID or sid == FERAL_CHARGE_CAT_ID or norm:find("звериная атака", 1, true) or norm:find("звериный рывок", 1, true) or norm:find("feral charge", 1, true) then
                foreverSpells.feralCharge = { id = bestEntry.spellId or FERAL_CHARGE_FOREVER_ID, name = bestEntry.name or cleanName }
            end

            if not isPassive and sid ~= 6603 then
                local existing = seenEntry[norm]
                if existing then
                    existing.spellId = bestEntry.spellId
                    existing.name    = bestEntry.name or existing.name
                    existing.icon    = bestEntry.icon or existing.icon
                    existing.rankNum = bestEntry.rankNum
                    existing.subtext = bestEntry.subtext
                else
                    local rec = {
                        spellId = bestEntry.spellId,
                        name    = bestEntry.name or cleanName,
                        icon    = bestEntry.icon or iconTex,
                        rankNum = bestEntry.rankNum,
                        subtext = bestEntry.subtext,
                    }
                    seenEntry[norm] = rec
                    spellBookList[#spellBookList + 1] = rec
                end
            end
        end
    end
end

local function ScanPlayerSpellbook()
    knownBookIDs = {}
    knownBookNames = {}
    highestSpellByNorm = {}
    highestSpellByID = {}
    spellBookList = {}
    spellBookScanned = false
    foreverSpells = {}
    local seenEntry = {}
    local scanSeq = 0
    if C_SpellBook and C_SpellBook.GetNumSpellBookSkillLines and C_SpellBook.GetSpellBookSkillLineInfo and C_SpellBook.GetSpellBookItemName then
        local okL, numLines = pcall(C_SpellBook.GetNumSpellBookSkillLines)
        numLines = okL and SafeNum(numLines) or 0
        if numLines > 0 then
            spellBookScanned = true
            local bank = Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player or 0
            for line = 1, numLines do
                local okI, info = pcall(C_SpellBook.GetSpellBookSkillLineInfo, line)
                if okI and type(info) == "table" then
                    local off = SafeNum(info.itemIndexOffset) or 0
                    local cnt = SafeNum(info.numSpellBookItems) or 0
                    for slot = off + 1, off + cnt do
                        scanSeq = scanSeq + 1
                        local okN, rawName = pcall(C_SpellBook.GetSpellBookItemName, slot, bank)
                        local sName = okN and SafeStr(rawName) or nil
                        local sid = nil
                        local isPassive = false
                        local isOffSpec = false
                        if C_SpellBook.GetSpellBookItemInfo then
                            local okS, sInfo = pcall(C_SpellBook.GetSpellBookItemInfo, slot, bank)
                            if okS and type(sInfo) == "table" then
                                sid = SafeNum(sInfo.spellID)
                                isPassive = (sInfo.isPassive == true) or IsPassiveSpellSafe(sid)
                                isOffSpec = (sInfo.isOffSpec == true)
                            end
                        end
                        if not isOffSpec then
                            AddSpellToBookIndex(sid, sName, isPassive, seenEntry, scanSeq)
                        end
                    end
                end
            end
        end
    elseif GetNumSpellTabs and GetSpellTabInfo and GetSpellBookItemName then
        local okT, numTabs = pcall(GetNumSpellTabs)
        numTabs = okT and SafeNum(numTabs) or 0
        if numTabs > 0 then
            spellBookScanned = true
            for tab = 1, numTabs do
                local okI, _, _, off, cnt = pcall(GetSpellTabInfo, tab)
                off = okI and SafeNum(off) or 0
                cnt = okI and SafeNum(cnt) or 0
                for slot = off + 1, off + cnt do
                    scanSeq = scanSeq + 1
                    local okN, rawName = pcall(GetSpellBookItemName, slot, "spell")
                    local sName = okN and SafeStr(rawName) or nil
                    local sid = nil
                    local itemType = nil
                    if GetSpellBookItemInfo then
                        local okS, tRaw, sIdRaw = pcall(GetSpellBookItemInfo, slot, "spell")
                        if okS then
                            itemType = SafeStr(tRaw)
                            sid = SafeNum(sIdRaw)
                        end
                    end
                    local isPassive = IsPassiveSpellSafe(sid) or (itemType == "FUTURESPELL")
                    AddSpellToBookIndex(sid, sName, isPassive, seenEntry, scanSeq)
                end
            end
        end
    end
end

GetRawSpellNameSubtext = function(spellId)
    local name, subtext = nil, nil
    if C_Spell and C_Spell.GetSpellInfo then
        local ok, info = pcall(C_Spell.GetSpellInfo, spellId)
        if ok and type(info) == "table" then
            name = SafeStr(info.name)
            subtext = SafeStr(info.subtext)
        end
    end
    if not name and GetSpellInfo then
        local ok, n, sub = pcall(GetSpellInfo, spellId)
        if ok then
            name = SafeStr(n)
            subtext = SafeStr(sub)
        end
    end
    if name and not subtext and GetSpellSubtext then
        local okS, s = pcall(GetSpellSubtext, spellId)
        if okS then subtext = SafeStr(s) end
    end
    return name, subtext
end

local function IsSpellKnownSafe(spellId)
    if not spellId then return false end
    if knownBookIDs[spellId] then return true end
    local apiAnswered = false
    if C_SpellBook and C_SpellBook.IsSpellKnown then
        local ok, res = pcall(C_SpellBook.IsSpellKnown, spellId)
        if ok and res ~= nil then
            if res == true then return true end
            apiAnswered = true
        end
    end
    if IsSpellKnownOrOverridesKnown then
        local ok, res = pcall(IsSpellKnownOrOverridesKnown, spellId)
        if ok and res ~= nil then
            if res == true then return true end
            apiAnswered = true
        end
    end
    if IsPlayerSpell then
        local ok, res = pcall(IsPlayerSpell, spellId)
        if ok and res ~= nil then
            if res == true then return true end
            apiAnswered = true
        end
    end
    if IsSpellKnown then
        local ok, res = pcall(IsSpellKnown, spellId)
        if ok and res ~= nil then
            if res == true then return true end
            apiAnswered = true
        end
    end
    if spellBookScanned then
        local rawName = GetRawSpellNameSubtext(spellId)
        if rawName then
            local norm = NormalizeSpellKey(rawName)
            if knownBookNames[rawName:lower()] or (norm and knownBookNames[norm]) then
                return true
            end
        end
        return false
    end
    if apiAnswered then
        return false
    end
    return true -- assume known in minimal mock environments without spellbook APIs
end

local function ResolveHighestSpell(spellId, spellName)
    local rec = nil
    if spellId and highestSpellByID[spellId] then
        rec = highestSpellByID[spellId]
    end
    local norm = NormalizeSpellKey(spellName)
    if not norm and spellId then
        local rn = GetRawSpellNameSubtext(spellId)
        if rn then norm = NormalizeSpellKey(rn) end
    end
    if norm and highestSpellByNorm[norm] then
        rec = highestSpellByNorm[norm]
    end
    if rec then
        return rec.spellId or spellId, rec.name or CleanSpellName(spellName), rec.icon, rec.rankNum or 0, rec.subtext
    end
    local qName = CleanSpellName(spellName)
    if not qName and spellId then
        local rn = GetRawSpellNameSubtext(spellId)
        qName = CleanSpellName(rn)
    end
    local bestId = spellId
    local bestIcon = nil
    if qName and C_Spell and C_Spell.GetSpellInfo then
        local ok, info = pcall(C_Spell.GetSpellInfo, qName)
        if ok and type(info) == "table" and SafeNum(info.spellID) then
            bestId = SafeNum(info.spellID)
            if info.iconID and not IsSecret(info.iconID) then
                bestIcon = info.iconID
            end
        end
    end
    return bestId, qName, bestIcon or (bestId and GetSpellIconImmediate(bestId)), 0, nil
end

local function GetSpellNameSafe(spellId, fallback, includeSubtext)
    local hid = ResolveHighestSpell(spellId)
    local name, subtext = GetRawSpellNameSubtext(hid or spellId)
    if not name and hid and hid ~= spellId then
        name, subtext = GetRawSpellNameSubtext(spellId)
    end
    if name then
        if includeSubtext and subtext and not name:find("%(") then
            local subLow = subtext:lower()
            if not subtext:find("Уров", 1, true) and not subLow:find("уров", 1, true) and not subLow:find("rank", 1, true) then
                return CleanSpellName(name) .. "(" .. subtext .. ")"
            end
        end
        return CleanSpellName(name) or name
    end
    return fallback
end

local function GetSpellIconSafe(spellId, fallback)
    local hid, _, hIcon = ResolveHighestSpell(spellId)
    if hIcon then return hIcon end
    local qid = hid or spellId
    if C_Spell and C_Spell.GetSpellTexture then
        local ok, tex = pcall(C_Spell.GetSpellTexture, qid)
        if ok and not IsSecret(tex) and tex then return tex end
    end
    if GetSpellTexture then
        local ok, tex = pcall(GetSpellTexture, qid)
        if ok and not IsSecret(tex) and tex then return tex end
    end
    if GetSpellInfo then
        local ok, _, _, icon = pcall(GetSpellInfo, qid)
        if ok and not IsSecret(icon) and icon then return icon end
    end
    return fallback
end

-- Горячий путь: вызывается для каждой из 91 кнопки на проход кулдаунов
-- (до 10 раз в секунду). pcall вокруг C-функции на каждый вызов — заметная
-- цена; сами функции кулдаунов не бросают, поэтому защищённый вызов убран.
-- «secret»-значения по-прежнему распознаются отдельно.
local function GetSpellCooldownSafe(spellId)
    if C_Spell and C_Spell.GetSpellCooldown then
        local info = C_Spell.GetSpellCooldown(spellId)
        if type(info) == "table" then
            if IsSecret(info.startTime) or IsSecret(info.duration) then
                return info.startTime, info.duration, true
            end
            return SafeNum(info.startTime) or 0, SafeNum(info.duration) or 0, false
        end
    end
    if GetSpellCooldown then
        local start, dur = GetSpellCooldown(spellId)
        if IsSecret(start) or IsSecret(dur) then
            return start, dur, true
        end
        return SafeNum(start) or 0, SafeNum(dur) or 0, false
    end
    return 0, 0, false
end

local function InitDB()
    -- Миграции прогоняем один раз за сессию: InitDB() зовётся из UpdatePowerBar и
    -- UpdateHintGlow каждый кадр, а внутри ~40 проверок type() и цикл по 96 хоткеям.
    local cached = MDM._db
    if cached and _G.MyDruidMacroForeverDB == cached then
        return cached
    end
    if type(_G.MyDruidMacroForeverDB) ~= "table" then
        if type(_G.LookDruWarDB) == "table" and next(_G.LookDruWarDB) ~= nil then
            _G.MyDruidMacroForeverDB = _G.LookDruWarDB
        else
            _G.MyDruidMacroForeverDB = {}
        end
    end
    local db = _G.MyDruidMacroForeverDB
    _G.LookDruWarDB = db
    if type(db.point) ~= "table" or #db.point < 5 then
        db.point = { DEFAULT_DB.point[1], DEFAULT_DB.point[2], DEFAULT_DB.point[3], DEFAULT_DB.point[4], DEFAULT_DB.point[5] }
    end
    if type(db.size) ~= "number" or db.size < 28 or db.size > 96 then
        db.size = DEFAULT_DB.size
    end
    if type(db.locked) ~= "boolean" then
        db.locked = DEFAULT_DB.locked
    end
    if db.hotkey ~= nil and type(db.hotkey) ~= "string" then
        db.hotkey = nil
    end
    if type(db.hotkeys) ~= "table" then
        db.hotkeys = {}
    end
    for i = 1, 96 do
        if db.hotkeys[i] ~= nil and type(db.hotkeys[i]) ~= "string" then
            db.hotkeys[i] = nil
        end
    end
    if type(db.buffSlots) ~= "table" then
        db.buffSlots = {}
    end
    if type(db.extraSlots) ~= "table" then
        db.extraSlots = {}
    end
    if type(db.addedExtraBars) ~= "number" or db.addedExtraBars ~= db.addedExtraBars then
        db.addedExtraBars = DEFAULT_DB.addedExtraBars
    else
        db.addedExtraBars = math.max(0, math.min(5, math.floor(db.addedExtraBars + 0.5)))
    end
    if type(db.showPowerBar) ~= "boolean" then
        db.showPowerBar = DEFAULT_DB.showPowerBar
    end
    if type(db.showTick) ~= "boolean" then
        db.showTick = DEFAULT_DB.showTick
    end
    if type(db.showTracker) ~= "boolean" then
        db.showTracker = DEFAULT_DB.showTracker
    end
    if type(db.showUnitFrames) ~= "boolean" then
        db.showUnitFrames = DEFAULT_DB.showUnitFrames
    end
    if type(db.ufLocked) ~= "boolean" then
        db.ufLocked = DEFAULT_DB.ufLocked
    end
    if type(db.ufShowSecMana) ~= "boolean" then
        db.ufShowSecMana = DEFAULT_DB.ufShowSecMana
    end
    if type(db.ufShowAuras) ~= "boolean" then
        db.ufShowAuras = DEFAULT_DB.ufShowAuras
    end
    if type(db.ufShowCastbar) ~= "boolean" then
        db.ufShowCastbar = DEFAULT_DB.ufShowCastbar
    end
    if type(db.activeProfile) ~= "string" or db.activeProfile == "" then
        db.activeProfile = DEFAULT_DB.activeProfile
    end
    if type(db.profiles) ~= "table" then
        db.profiles = {}
    end
    if type(db.autoSpecProfile) ~= "boolean" then
        db.autoSpecProfile = DEFAULT_DB.autoSpecProfile
    end
    if type(db.specProfiles) ~= "table" then
        db.specProfiles = {}
    end
    MDM.SKIN_COMPAT_MAP = MDM.SKIN_COMPAT_MAP or {
        obsidian_book     = "feral_cat",
        night_feral       = "moon_guardian",
        emerald_grove     = "emerald_dream",
        crimson_parchment = "feral_cat",
    }
    if type(db.skin) == "string" and MDM.SKIN_COMPAT_MAP[db.skin] then
        db.skin = MDM.SKIN_COMPAT_MAP[db.skin]
    end
    if type(db.skin) ~= "string" or not PANEL_SKINS[db.skin] then
        db.skin = DEFAULT_DB.skin
    end
    if type(db.minimapAngle) ~= "number" or db.minimapAngle ~= db.minimapAngle then
        db.minimapAngle = DEFAULT_DB.minimapAngle
    end
    if type(db.minimapShown) ~= "boolean" then
        db.minimapShown = DEFAULT_DB.minimapShown
    end
    if type(db.bookScale) ~= "number" or db.bookScale ~= db.bookScale or db.bookScale < 0.70 or db.bookScale > 1.40 then
        db.bookScale = DEFAULT_DB.bookScale
    end
    if type(db.bookW) ~= "number" or db.bookW ~= db.bookW or db.bookW < 860 or db.bookW > 1260 then
        db.bookW = DEFAULT_DB.bookW
    end
    if type(db.bookH) ~= "number" or db.bookH ~= db.bookH or db.bookH < 568 or db.bookH > 840 then
        db.bookH = DEFAULT_DB.bookH
    end
    if type(db.hintGlow) ~= "boolean" then
        db.hintGlow = DEFAULT_DB.hintGlow
    end
    if type(db.interruptGlow) ~= "boolean" then
        db.interruptGlow = DEFAULT_DB.interruptGlow
    end
    if type(db.hiddenBuiltins) ~= "table" then
        db.hiddenBuiltins = {}
    end
    if type(db.exportedMacros) ~= "table" then
        db.exportedMacros = {}
    end
    if type(db.showNameplates) ~= "boolean" then
        db.showNameplates = DEFAULT_DB.showNameplates
    end
    if type(db.npSkin) ~= "string" or db.npSkin == "" then
        db.npSkin = DEFAULT_DB.npSkin
    end
    if type(db.npScale) ~= "number" or db.npScale ~= db.npScale or db.npScale < 0.70 or db.npScale > 1.60 then
        db.npScale = DEFAULT_DB.npScale
    end
    if type(db.npWidth) ~= "number" or db.npWidth ~= db.npWidth or db.npWidth < 110 or db.npWidth > 220 then
        db.npWidth = DEFAULT_DB.npWidth
    end
    if type(db.npShowMyDots) ~= "boolean" then
        db.npShowMyDots = DEFAULT_DB.npShowMyDots
    end
    if not db._mbfAuraHandoffV1 then
        db._mbfAuraHandoffV1 = true
        db.ufShowAuras = false
        db.npShowMyDots = false
    end
    if type(db.npShowCastbar) ~= "boolean" then
        db.npShowCastbar = DEFAULT_DB.npShowCastbar
    end
    if type(db.npShowCP) ~= "boolean" then
        db.npShowCP = DEFAULT_DB.npShowCP
    end
    if type(db.hideBlizzardBars) ~= "boolean" then
        db.hideBlizzardBars = DEFAULT_DB.hideBlizzardBars
    end
    if type(db.skinExtraBars) ~= "boolean" then
        db.skinExtraBars = DEFAULT_DB.skinExtraBars
    end
    if type(db.extraBarsLocked) ~= "boolean" then
        db.extraBarsLocked = DEFAULT_DB.extraBarsLocked
    end
    if db.hotkey and not db.hotkeys[1] then
        db.hotkeys[1] = db.hotkey
    elseif db.hotkeys[1] and not db.hotkey then
        db.hotkey = db.hotkeys[1]
    end
    MDM._db = db
    return db
end

-- Принудительный сброс кэша БД (после подмены/очистки SavedVariables).
function MDM.InvalidateDB()
    MDM._db = nil
    return InitDB()
end

local function PrintMsg(msg)
    if DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.AddMessage then
        DEFAULT_CHAT_FRAME:AddMessage("|cffff7d0a[My Druid Macro Forever]|r " .. tostring(msg))
    end
end

local function FormatShortHotkey(key)
    if type(key) ~= "string" or key == "" then return "" end
    local s = key:upper()
    s = s:gsub("SHIFT%-", "S-")
    s = s:gsub("CTRL%-", "C-")
    s = s:gsub("ALT%-", "A-")
    s = s:gsub("BUTTON(%d+)", "M%1")
    s = s:gsub("NUMPAD", "N")
    return s
end

-- ============================================================================
-- Keybind Conflict Checker (Standard Skills, Action Bars & Bartender4)
-- ============================================================================

local ACTION_BAR_PREFIXES = {
    { "ACTIONBUTTON",          12, "Панель умений, слот " },
    { "MULTIACTIONBAR1BUTTON", 12, "Нижняя левая панель, слот " },
    { "MULTIACTIONBAR2BUTTON", 12, "Нижняя правая панель, слот " },
    { "MULTIACTIONBAR3BUTTON", 12, "Правая панель 1, слот " },
    { "MULTIACTIONBAR4BUTTON", 12, "Правая панель 2, слот " },
    { "SHAPESHIFTBUTTON",      10, "Панель стоек/обликов, слот " },
    { "BONUSACTIONBUTTON",     12, "Бонусная панель, слот " },
}

local BT_OBJECT_PREFIXES = {
    { "BT4Button",       180 },
    { "BT4StanceButton",  12 },
    { "BT4PetButton",     12 },
}

local function DescribeBindingAction(action)
    if not action or action == "" then return nil end
    if action:find("BT4", 1, true) or action:find("Bartender", 1, true) then
        return "Аддон Bartender4 (" .. action .. ")"
    end
    for i = 1, #ACTION_BAR_PREFIXES do
        local pfx = ACTION_BAR_PREFIXES[i]
        local idx = action:match("^" .. pfx[1] .. "(%d+)$")
        if idx then
            return pfx[3] .. idx
        end
    end
    if GetBindingText then
        local ok, txt = pcall(GetBindingText, action, "BINDING_NAME_")
        if ok and SafeStr(txt) then
            return txt
        end
    end
    return action
end

local function IsOurOwnBindingAction(act)
    if type(act) ~= "string" then return false end
    return act:find("^CLICK LookDruWar") ~= nil
end

local function CheckKeyConflict(rawKey, targetSlot)
    if type(rawKey) ~= "string" or rawKey == "" then
        return true, "Пустая клавиша"
    end
    local key = rawKey:upper()

    -- 0. Check our other buttons on the same LookDruWar bar
    local db = InitDB()
    for sIdx, hk in pairs(db.hotkeys) do
        if sIdx ~= (targetSlot or 1) and type(hk) == "string" and hk:upper() == key then
            return true, "Кнопка #" .. sIdx .. " панели lookdruwar"
        end
    end

    -- 1. Check both override bindings (Bartender4, etc.) and standard WoW bindings
    if GetBindingAction then
        local okO, actOverride = pcall(GetBindingAction, key, true)
        actOverride = okO and SafeStr(actOverride) or nil
        if actOverride and actOverride ~= "NONE" and not IsOurOwnBindingAction(actOverride) then
            return true, DescribeBindingAction(actOverride)
        end
        local okD, actDefault = pcall(GetBindingAction, key)
        actDefault = okD and SafeStr(actDefault) or nil
        if actDefault and actDefault ~= "NONE" and not IsOurOwnBindingAction(actDefault) then
            return true, DescribeBindingAction(actDefault)
        end
    end

    -- 2. Direct scan of standard action/stance bar binding keys
    if GetBindingKey then
        for i = 1, #ACTION_BAR_PREFIXES do
            local pfx = ACTION_BAR_PREFIXES[i]
            for slot = 1, pfx[2] do
                local act = pfx[1] .. slot
                local ok, k1, k2 = pcall(GetBindingKey, act)
                if ok then
                    if (k1 and k1:upper() == key) or (k2 and k2:upper() == key) then
                        return true, pfx[3] .. slot
                    end
                end
            end
        end

        -- 3. Direct scan of Bartender4 click bindings (BT4Button1..180)
        for slot = 1, 180 do
            local ok1, k1, k2 = pcall(GetBindingKey, "CLICK BT4Button" .. slot .. ":Keybind")
            if ok1 and ((k1 and k1:upper() == key) or (k2 and k2:upper() == key)) then
                return true, "Аддон Bartender4 (кнопка " .. slot .. ")"
            end
            local ok2, l1, l2 = pcall(GetBindingKey, "CLICK BT4Button" .. slot .. ":LeftButton")
            if ok2 and ((l1 and l1:upper() == key) or (l2 and l2:upper() == key)) then
                return true, "Аддон Bartender4 (кнопка " .. slot .. ")"
            end
        end
    end

    -- 4. Inspect live Bartender4 button objects (LibKeyBound / StanceBar)
    for p = 1, #BT_OBJECT_PREFIXES do
        local bp, maxS = BT_OBJECT_PREFIXES[p][1], BT_OBJECT_PREFIXES[p][2]
        for slot = 1, maxS do
            local bt = _G[bp .. slot]
            if bt and bt.GetBindings then
                local okB, b1, b2, b3, b4 = pcall(bt.GetBindings, bt)
                if okB then
                    if (type(b1) == "string" and b1:upper() == key)
                        or (type(b2) == "string" and b2:upper() == key)
                        or (type(b3) == "string" and b3:upper() == key)
                        or (type(b4) == "string" and b4:upper() == key) then
                        return true, "Аддон Bartender4 (" .. bp .. slot .. ")"
                    end
                end
            end
        end
    end

    return false, nil
end

-- ============================================================================
-- Spell / Form Helpers & Unified Feral Combat Bar (5 Buttons as 1 Bar)
-- ============================================================================

local function GetShapeshiftFormIndexByIds(id1, id2, iconHint, iconIdHint)
    if GetNumShapeshiftForms and GetShapeshiftFormInfo then
        local targetName1 = id1 and GetSpellNameSafe(id1)
        local targetName2 = id2 and GetSpellNameSafe(id2)
        local okN, n = pcall(GetNumShapeshiftForms)
        n = okN and SafeNum(n) or 0
        for i = 1, n do
            local okF, icon, _, _, spellId = pcall(GetShapeshiftFormInfo, i)
            if okF then
                local sid = SafeNum(spellId)
                if sid and (sid == id1 or (id2 and sid == id2)) then
                    return i
                end
                if sid then
                    local sName = GetSpellNameSafe(sid)
                    if sName and ((targetName1 and sName == targetName1) or (targetName2 and sName == targetName2)) then
                        return i
                    end
                end
                if iconIdHint and SafeNum(icon) == iconIdHint then
                    return i
                end
                local iconStr = SafeStr(icon)
                if iconHint and iconStr and iconStr:lower():find(iconHint, 1, true) then
                    return i
                end
            end
        end
    end
    return nil
end

local function GetCatFormIndex()
    return GetShapeshiftFormIndexByIds(CAT_FORM_SPELL_ID, nil, "catform", 132115)
end

local function GetBearFormIndex()
    return GetShapeshiftFormIndexByIds(DIRE_BEAR_SPELL_ID, BEAR_FORM_SPELL_ID, "bearform", 132276)
end

local function GetTravelFormIndex()
    return GetShapeshiftFormIndexByIds(TRAVEL_FORM_ID, nil, "travelform", 132144)
end

local function GetAquaticFormIndex()
    return GetShapeshiftFormIndexByIds(AQUATIC_FORM_ID, nil, "aquaticform", 132112)
end

local BAR_GAP           = 4
local SETTINGS_WIN_W    = 396
local SETTINGS_WIN_H    = 708
local BAR_PAD           = 10
local BAR_TOP_H         = 19
local BAR_ROW_GAP       = 6
local CAT_SLOTS         = 7
local BEAR_SLOTS        = 4
local BAR_SLOTS         = CAT_SLOTS + BEAR_SLOTS
local BUFF_SLOTS        = 11
local SLOTS_PER_ROW     = 11
local MAX_ADDED_BARS    = 5
local TOTAL_EXTRA_BARS  = 1 + MAX_ADDED_BARS -- 1 base row + up to 5 extra top rows (66 slots total)
local EXTRA_SLOTS       = SLOTS_PER_ROW
local TOTAL_EXTRA_SLOTS = SLOTS_PER_ROW * TOTAL_EXTRA_BARS
local STANCE_SLOTS      = 3

local function ClampAddedBars(n)
    local v = tonumber(n) or 0
    if v < 0 then v = 0 elseif v > MAX_ADDED_BARS then v = MAX_ADDED_BARS end
    return math.floor(v + 0.5)
end

local function GetActiveExtraSlotsCount()
    local db = InitDB()
    return (1 + ClampAddedBars(db.addedExtraBars)) * SLOTS_PER_ROW
end

local function GetExtraSlotId(ei)
    local idx = tonumber(ei) or 1
    if idx <= SLOTS_PER_ROW then
        return BAR_SLOTS + BUFF_SLOTS + idx
    end
    return BAR_SLOTS + BUFF_SLOTS + SLOTS_PER_ROW + STANCE_SLOTS + (idx - SLOTS_PER_ROW)
end

local function ApplyBarFiraFont(fs, size, weight)
    if not fs then return end
    local path = (weight == "medium") and LDW_UI.fontMed or LDW_UI.fontBold
    if fs.SetFont then
        local ok = pcall(fs.SetFont, fs, path, size or 10, "")
        if not ok then
            pcall(fs.SetFont, fs, "Fonts\\FRIZQT__.TTF", size or 10, "")
        end
    end
    if fs.SetShadowOffset then fs:SetShadowOffset(0, 0) end
end

local bar = CreateFrame("Frame", "LookDruWarBar", UIParent, BACKDROP_TEMPLATE)
bar:SetSize(BAR_PAD * 2 + DEFAULT_DB.size * BAR_SLOTS + BAR_GAP * (BAR_SLOTS - 1), BAR_PAD * 2 + BAR_TOP_H * 4 + BAR_ROW_GAP * 3 + DEFAULT_DB.size * 4)
bar:SetPoint(DEFAULT_DB.point[1], UIParent, DEFAULT_DB.point[3], DEFAULT_DB.point[4], DEFAULT_DB.point[5])
bar:SetFrameStrata("MEDIUM")
bar:SetClampedToScreen(true)
bar:SetMovable(true)
bar:EnableMouse(true)
bar:RegisterForDrag("LeftButton")

if bar.SetBackdrop then
    bar:SetBackdrop({
        bgFile   = TEX_WHITE,
        edgeFile = TEX_WHITE,
        tile = false, edgeSize = 1,
        insets = { left = 0, right = 0, top = 0, bottom = 0 },
    })
    -- Outer bar container stays 100% transparent so sky shows around narrower top stance arch
    bar:SetBackdropColor(0, 0, 0, 0)
    bar:SetBackdropBorderColor(0, 0, 0, 0)
end

do
    -- Split Wood-Bronze Architecture matching reference:
    -- 1. lowerBody (wide carved wood+bronze base covering combat, buffs & custom rows)
    -- 2. stanceHood (narrower arched wood+bronze top hood for Stances, [Книга][Настр.], Tracker, Power & crimson banner)
    -- 3. wingLeft / wingRight (leaf-trimmed circular Panther & Sabretooth medallions overlapping the junction seams)
    -- 4. chromeFrame (recessed row trays, paw-prefixed row labels, bronze stance banner & bottom diamond gem)
    local lowerBody = CreateFrame("Frame", "LookDruWarLowerBody", bar, BACKDROP_TEMPLATE)
    lowerBody:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", 0, 0)
    lowerBody:SetPoint("TOPRIGHT", bar, "TOPRIGHT", 0, -110)
    if lowerBody.SetBackdrop then
        lowerBody:SetBackdrop({
            bgFile   = TEX_WHITE,
            edgeFile = TEX_WHITE,
            tile = false, edgeSize = 1,
            insets = { left = 2, right = 2, top = 2, bottom = 2 },
        })
        lowerBody:SetBackdropColor(0.140, 0.085, 0.048, 0.98)
        lowerBody:SetBackdropBorderColor(0.80, 0.56, 0.25, 0.96)
    end
    bar.lowerBody = lowerBody

    local artFrame = CreateFrame("Frame", "LookDruWarBarArtFrame", lowerBody)
    artFrame:SetAllPoints(lowerBody)
    local artTex = artFrame:CreateTexture(nil, "BACKGROUND")
    artTex:SetAllPoints(lowerBody)
    artTex:SetTexture(LDW_UI.skinFeralCat)
    artTex:SetAlpha(1.0)

    local artScrim = artFrame:CreateTexture(nil, "BORDER")
    artScrim:SetPoint("TOPLEFT", lowerBody, "TOPLEFT", 4, -4)
    artScrim:SetPoint("BOTTOMRIGHT", lowerBody, "BOTTOMRIGHT", -4, 4)
    if artScrim.SetColorTexture then
        artScrim:SetColorTexture(0.04, 0.02, 0.01, 0.06)
    else
        artScrim:SetTexture(TEX_WHITE)
        if artScrim.SetVertexColor then artScrim:SetVertexColor(0.04, 0.02, 0.01, 0.06) end
    end
    bar.artFrame = artFrame
    bar.artTex   = artTex
    bar.artScrim = artScrim

    -- Arched Stance Top Hood
    local stanceHood = CreateFrame("Frame", "LookDruWarStanceHood", bar)
    stanceHood:SetSize(400, 140)
    local stanceHoodTex = stanceHood:CreateTexture(nil, "BACKGROUND")
    stanceHoodTex:SetAllPoints(stanceHood)
    stanceHoodTex:SetTexture(LDW_UI.skinFeralCatHood)
    bar.stanceHood = stanceHood
    bar.stanceHoodTex = stanceHoodTex

    -- Hanging Crimson Paw War-Banner inside upper-right of Stance Hood
    local crimsonFlag = stanceHood:CreateTexture(nil, "ARTWORK")
    crimsonFlag:SetSize(50, 74)
    crimsonFlag:SetTexture(LDW_UI.redFlag)
    bar.crimsonFlag = crimsonFlag

    -- Ornate Bronze Stance Nameplate Banner & Top Circular Paw Medallion
    local stanceBannerTex = stanceHood:CreateTexture(nil, "ARTWORK")
    stanceBannerTex:SetSize(210, 32)
    stanceBannerTex:SetTexture(LDW_UI.skinFeralCatBanner)
    bar.stanceBannerTex = stanceBannerTex

    local crestTop = stanceHood:CreateTexture(nil, "OVERLAY")
    crestTop:SetSize(48, 48)
    crestTop:SetPoint("BOTTOM", stanceBannerTex, "TOP", 0, -10)
    crestTop:SetTexture(LDW_UI.skinFeralCatC)
    bar.crestTop = crestTop

    local chromeFrame = CreateFrame("Frame", "LookDruWarBarChromeFrame", bar)
    chromeFrame:SetAllPoints(bar)
    bar.chromeFrame = chromeFrame

    -- Circular Leaf-Trimmed Left & Right Portraits overlapping seam junctions (behind spell buttons)
    local wingLeft = chromeFrame:CreateTexture(nil, "OVERLAY")
    wingLeft:SetSize(108, 108)
    wingLeft:SetTexture(LDW_UI.skinFeralCatL)
    bar.wingLeft = wingLeft

    local wingRight = chromeFrame:CreateTexture(nil, "OVERLAY")
    wingRight:SetSize(108, 108)
    wingRight:SetTexture(LDW_UI.skinFeralCatR)
    bar.wingRight = wingRight

    local bottomGem = chromeFrame:CreateTexture(nil, "OVERLAY")
    bottomGem:SetSize(56, 30)
    bottomGem:SetTexture(LDW_UI.skinFeralCatGem)
    bar.bottomGem = bottomGem

    -- Full-width painted horizontal druid branch & leaf garland across upper ridge of wide lower panel
    local topVines = chromeFrame:CreateTexture(nil, "ARTWORK")
    topVines:SetSize(512, 42)
    topVines:SetTexture(LDW_UI.skinFeralCatVines)
    bar.topVines = topVines

    -- Corner oak leaf flourishes on lowerBody outer corners (flipped symmetrically via SetTexCoord)
    bar.cornerLeaves = {}
    local leafDirs = {
        { key = "tl", point = "TOPLEFT",     ox = -12, oy =  12, tc = { 0, 1, 0, 1 } },
        { key = "tr", point = "TOPRIGHT",    ox =  12, oy =  12, tc = { 1, 0, 0, 1 } },
        { key = "bl", point = "BOTTOMLEFT",  ox = -12, oy = -12, tc = { 0, 1, 1, 0 } },
        { key = "br", point = "BOTTOMRIGHT", ox =  12, oy = -12, tc = { 1, 0, 1, 0 } },
    }
    for li = 1, #leafDirs do
        local ld = leafDirs[li]
        local lt = chromeFrame:CreateTexture(nil, "OVERLAY")
        lt:SetSize(44, 44)
        lt:SetPoint(ld.point, lowerBody, ld.point, ld.ox, ld.oy)
        lt:SetTexture(LDW_UI.skinFeralCatLeaf)
        if lt.SetTexCoord then lt:SetTexCoord(ld.tc[1], ld.tc[2], ld.tc[3], ld.tc[4]) end
        bar.cornerLeaves[ld.key] = lt
    end

    local function CreateRowTray()
        local t = chromeFrame:CreateTexture(nil, "BACKGROUND")
        t:SetTexture(LDW_UI.skinFeralCatTray)
        return t
    end
    bar.rowTrays = {
        cat   = CreateRowTray(),
        bear  = CreateRowTray(),
        buff  = CreateRowTray(),
        extra = {},
    }
    for er = 1, TOTAL_EXTRA_BARS do
        bar.rowTrays.extra[er] = CreateRowTray()
    end

    local topGlint = chromeFrame:CreateTexture(nil, "OVERLAY")
    topGlint:SetPoint("TOPLEFT", lowerBody, "TOPLEFT", 2, -1)
    topGlint:SetPoint("TOPRIGHT", lowerBody, "TOPRIGHT", -2, -1)
    topGlint:SetHeight(1)
    if topGlint.SetColorTexture then
        topGlint:SetColorTexture(0.94, 0.76, 0.42, 0.82)
    else
        topGlint:SetTexture(TEX_WHITE)
        if topGlint.SetVertexColor then topGlint:SetVertexColor(0.94, 0.76, 0.42, 0.82) end
    end
    bar.topGlint = topGlint

    local rowDivider = chromeFrame:CreateTexture(nil, "ARTWORK")
    rowDivider:SetHeight(1)
    if rowDivider.SetColorTexture then
        rowDivider:SetColorTexture(0.80, 0.56, 0.25, 0.40)
    else
        rowDivider:SetTexture(TEX_WHITE)
        if rowDivider.SetVertexColor then rowDivider:SetVertexColor(0.80, 0.56, 0.25, 0.40) end
    end
    rowDivider:Hide()
    bar.rowDivider = rowDivider

    local function CreateBarHeaderPair(text, txtCol, lineCol, withPaw)
        local hdr = chromeFrame:CreateFontString(nil, "OVERLAY")
        ApplyBarFiraFont(hdr, 9.5, "bold")
        hdr:SetJustifyH("CENTER")
        if hdr.SetTextColor then hdr:SetTextColor(txtCol[1], txtCol[2], txtCol[3], txtCol[4]) end
        if hdr.SetShadowOffset then hdr:SetShadowOffset(1, -1) end
        hdr:SetText(text)

        local paw = nil
        if withPaw then
            paw = chromeFrame:CreateTexture(nil, "OVERLAY")
            paw:SetSize(13, 13)
            paw:SetTexture(LDW_UI.pawIcon)
        end

        local line = chromeFrame:CreateTexture(nil, "ARTWORK")
        line:SetHeight(1)
        if line.SetColorTexture then
            line:SetColorTexture(lineCol[1], lineCol[2], lineCol[3], lineCol[4])
        else
            line:SetTexture(TEX_WHITE)
            if line.SetVertexColor then line:SetVertexColor(lineCol[1], lineCol[2], lineCol[3], lineCol[4]) end
        end
        return hdr, line, paw
    end

    bar.catHeader, bar.catHeaderLine, bar.catHeaderPaw       = CreateBarHeaderPair("КИТЯ",               { 0.99, 0.92, 0.78, 1.0 }, { 0.80, 0.56, 0.25, 0.00 }, true)
    bar.bearHeader, bar.bearHeaderLine, bar.bearHeaderPaw    = CreateBarHeaderPair("МИША",               { 0.99, 0.92, 0.78, 1.0 }, { 0.80, 0.56, 0.25, 0.00 }, true)
    bar.buffHeader, bar.buffHeaderLine, bar.buffHeaderPaw    = CreateBarHeaderPair("Баффы и заклинания", { 0.99, 0.92, 0.78, 0.98 }, { 0.80, 0.56, 0.25, 0.00 }, true)
    bar.stanceHeader, bar.stanceHeaderLine                   = CreateBarHeaderPair("Стойки (формы)",     { 0.99, 0.93, 0.79, 1.00 }, { 0.84, 0.58, 0.24, 0.00 }, false)

    bar.extraHeaders = {}
    bar.extraHeaderLines = {}
    bar.extraHeaderPaws = {}
    for er = 1, TOTAL_EXTRA_BARS do
        local label = (er == 1) and "Своя панель #1" or ("Доп. панель #" .. tostring(er))
        local h, l, p = CreateBarHeaderPair(label, { 0.99, 0.92, 0.78, 1.00 }, { 0.80, 0.56, 0.25, 0.00 }, true)
        bar.extraHeaders[er] = h
        bar.extraHeaderLines[er] = l
        bar.extraHeaderPaws[er] = p
    end
    bar.extraHeader = bar.extraHeaders[1]
    bar.extraHeaderLine = bar.extraHeaderLines[1]
    bar.extraHeaderPaw = bar.extraHeaderPaws[1]
end

-- Combo Points + Energy / Rage / Mana Bar + DoT/Proc Tracker under Stances (Midnight Obsidian style)
local PowerHUD = {
    tickLen    = 2.0,
    barH       = 26,
    trackerH   = 24,
    lastTick   = (GetTime and GetTime()) or 0,
    lastEnergy = 0,
}

local function FindTrackerAuraRemaining(unit, filter, spellId, nameHints)
    if C_UnitAuras and C_UnitAuras.GetAuraDataByIndex then
        for i = 1, 40 do
            local ok, aura = pcall(C_UnitAuras.GetAuraDataByIndex, unit, i, filter)
            if not ok or aura == nil then break end
            if not IsSecret(aura) and type(aura) == "table" and (not canaccesstable or canaccesstable(aura)) then
                local okA, sidRaw, nmRaw, expRaw = pcall(function() return aura.spellId, aura.name, aura.expirationTime end)
                if okA then
                    local sid = SafeNum(sidRaw)
                    local nm = SafeStr(nmRaw)
                    local matched = (sid and sid == spellId)
                    if not matched and nm and nameHints then
                        local low = Utf8Lower(nm)
                        if low then
                            for _, h in ipairs(nameHints) do
                                if low:find(h, 1, true) then matched = true; break end
                            end
                        end
                    end
                    if matched then
                        local exp = SafeNum(expRaw)
                        local now = (GetTime and SafeNum(GetTime())) or 0
                        if exp and exp > 0 then
                            return true, math.max(0, exp - now)
                        end
                        return true, nil
                    end
                end
            end
        end
    elseif UnitAura then
        for i = 1, 40 do
            local ok, nm, _, _, _, _, expRaw, _, _, _, sidRaw = pcall(UnitAura, unit, i, filter)
            if not ok or not nm then break end
            local sid = SafeNum(sidRaw)
            local sNm = SafeStr(nm)
            local matched = (sid and sid == spellId)
            if not matched and sNm and nameHints then
                local low = Utf8Lower(sNm)
                if low then
                    for _, h in ipairs(nameHints) do
                        if low:find(h, 1, true) then matched = true; break end
                    end
                end
            end
            if matched then
                local exp = SafeNum(expRaw)
                local now = (GetTime and SafeNum(GetTime())) or 0
                if exp and exp > 0 then
                    return true, math.max(0, exp - now)
                end
                return true, nil
            end
        end
    end
    return false, nil
end

local function UpdatePowerBar(forceTracker)
    local db = InitDB()
    local cpFrame = bar.cpFrame
    local powerBar = bar.powerBar
    local powerText = bar.powerText
    local tickSpark = bar.tickSpark
    local cpPips = bar.cpPips
    local trackerFrame = bar.trackerFrame
    if not cpFrame or not powerBar then return end

    local now = (GetTime and SafeNum(GetTime())) or 0

    -- Вызывается из OnUpdate каждый кадр: сначала самый дешёвый гейт, потом
    -- работа. 0.05 c = 20 обновлений в секунду вместо 30 — визуально
    -- неотличимо, но треть тяжёлых UpdatePowerBar уходит.
    if not forceTracker and PowerHUD._lastBarPulseAt and (now - PowerHUD._lastBarPulseAt) < 0.05 then
        return
    end

    if db.showPowerBar == false then
        if PowerHUD._barVisible ~= false then
            PowerHUD._barVisible = false
            if cpFrame.IsShown and cpFrame:IsShown() then cpFrame:Hide() end
            if powerBar.IsShown and powerBar:IsShown() then powerBar:Hide() end
            if trackerFrame and trackerFrame.IsShown and trackerFrame:IsShown() then trackerFrame:Hide() end
        end
        return
    end
    -- Show() зовём только при смене состояния: каждый кадр он не нужен.
    if PowerHUD._barVisible ~= true then
        PowerHUD._barVisible = true
        if cpFrame.IsShown and not cpFrame:IsShown() then cpFrame:Show() end
        if powerBar.IsShown and not powerBar:IsShown() then powerBar:Show() end
    end

    PowerHUD._lastBarPulseAt = now

    local powerToken = nil
    if UnitPowerType then
        local _, tok = UnitPowerType("player")
        powerToken = SafeStr(tok)
    end

    local cur, mx = 0, 100
    if powerToken == "ENERGY" then
        cur = (UnitPower and SafeNum(UnitPower("player", 3))) or 0
        mx  = (UnitPowerMax and SafeNum(UnitPowerMax("player", 3))) or 100
        if mx <= 0 then mx = 100 end
        if forceTracker or PowerHUD._lastTok ~= powerToken or PowerHUD._lastCur ~= cur or PowerHUD._lastMx ~= mx then
            if powerBar.SetMinMaxValues then powerBar:SetMinMaxValues(0, mx) end
            if powerBar.SetValue then powerBar:SetValue(cur) end
            if PowerHUD._lastTok ~= powerToken and powerBar.SetStatusBarColor then
                powerBar:SetStatusBarColor(0.95, 0.78, 0.20, 0.95)
            end
            -- В SetText уходит одинаковый текст на каждом тике энергии:
            -- пишем только при реальном изменении строки.
            local label = string.format("%d / %d", cur, mx)
            if PowerHUD._label ~= label then
                PowerHUD._label = label
                powerText:SetText(label)
            end
        end
        if db.showTick ~= false then
            local dt = (now - PowerHUD.lastTick) % PowerHUD.tickLen
            local pw = SafeNum(powerBar.GetWidth and powerBar:GetWidth()) or 220
            tickSpark:ClearAllPoints()
            tickSpark:SetPoint("CENTER", powerBar, "LEFT", (dt / PowerHUD.tickLen) * pw, 0)
            if not tickSpark:IsShown() then tickSpark:Show() end
        elseif tickSpark:IsShown() then
            tickSpark:Hide()
        end
    elseif powerToken == "RAGE" then
        cur = (UnitPower and SafeNum(UnitPower("player", 1))) or 0
        mx  = (UnitPowerMax and SafeNum(UnitPowerMax("player", 1))) or 100
        if mx <= 0 then mx = 100 end
        if forceTracker or PowerHUD._lastTok ~= powerToken or PowerHUD._lastCur ~= cur or PowerHUD._lastMx ~= mx then
            if powerBar.SetMinMaxValues then powerBar:SetMinMaxValues(0, mx) end
            if powerBar.SetValue then powerBar:SetValue(cur) end
            if PowerHUD._lastTok ~= powerToken and powerBar.SetStatusBarColor then
                powerBar:SetStatusBarColor(0.788, 0.240, 0.280, 0.95)
            end
            local label = string.format("%d / %d", cur, mx)
            if PowerHUD._label ~= label then
                PowerHUD._label = label
                powerText:SetText(label)
            end
        end
        if tickSpark:IsShown() then tickSpark:Hide() end
    else
        cur = (UnitPower and SafeNum(UnitPower("player", 0))) or 0
        mx  = (UnitPowerMax and SafeNum(UnitPowerMax("player", 0))) or 100
        if mx <= 0 then mx = 100 end
        if forceTracker or PowerHUD._lastTok ~= powerToken or PowerHUD._lastCur ~= cur or PowerHUD._lastMx ~= mx then
            if powerBar.SetMinMaxValues then powerBar:SetMinMaxValues(0, mx) end
            if powerBar.SetValue then powerBar:SetValue(cur) end
            if PowerHUD._lastTok ~= powerToken and powerBar.SetStatusBarColor then
                powerBar:SetStatusBarColor(0.22, 0.56, 0.94, 0.95)
            end
            local label = string.format("%d%%", math.floor((cur / mx) * 100 + 0.5))
            if PowerHUD._label ~= label then
                PowerHUD._label = label
                powerText:SetText(label)
            end
        end
        if tickSpark:IsShown() then tickSpark:Hide() end
    end
    PowerHUD._lastTok = powerToken
    PowerHUD._lastCur = cur
    PowerHUD._lastMx  = mx

    local cp = 0
    local hasTarget = (UnitExists and SafeBool(UnitExists("target")) == true)
    if hasTarget then
        cp = (GetComboPoints and SafeNum(GetComboPoints("player", "target")))
            or (UnitPower and SafeNum(UnitPower("player", 4)))
            or 0
    end
    if forceTracker or PowerHUD._lastCp ~= cp then
        PowerHUD._lastCp = cp
        for pi = 1, 5 do
            local fill = cpPips[pi].fill
            if fill then
                if pi <= cp then
                    if pi >= 4 then
                        if fill.SetColorTexture then fill:SetColorTexture(0.92, 0.28, 0.24, 1.0) elseif fill.SetVertexColor then fill:SetVertexColor(0.92, 0.28, 0.24, 1.0) end
                    else
                        if fill.SetColorTexture then fill:SetColorTexture(0.863, 0.655, 0.498, 1.0) elseif fill.SetVertexColor then fill:SetVertexColor(0.863, 0.655, 0.498, 1.0) end
                    end
                else
                    if fill.SetColorTexture then fill:SetColorTexture(0.10, 0.12, 0.18, 0.90) elseif fill.SetVertexColor then fill:SetVertexColor(0.10, 0.12, 0.18, 0.90) end
                end
            end
        end
    end

    if trackerFrame then
        if db.showTracker == false then
            if not trackerFrame.IsShown or trackerFrame:IsShown() then
                trackerFrame:Hide()
            end
        else
            if not trackerFrame.IsShown or not trackerFrame:IsShown() then
                trackerFrame:Show()
            end
            local now = (GetTime and SafeNum(GetTime())) or 0
            if forceTracker or (now - (PowerHUD.lastTrackerEval or 0)) >= 0.15 then
                PowerHUD.lastTrackerEval = now
                local items = bar.trackerSlots or {}
                for ti = 1, #items do
                    local slot = items[ti]
                    local def = slot._def
                    local active, rem = false, nil
                    if def.unit == "target" then
                        if hasTarget then
                            active, rem = FindTrackerAuraRemaining("target", def.filter, def.spellId, def.hints)
                        end
                    else
                        active, rem = FindTrackerAuraRemaining("player", def.filter, def.spellId, def.hints)
                    end
                    local isAct = active and true or false
                    if slot.icon and slot._lastActive ~= isAct then
                        slot._lastActive = isAct
                        slot.icon:SetAlpha(isAct and 1.0 or 0.44)
                    end
                    if slot.SetBackdropBorderColor then
                        local warn = (isAct and rem and rem < 3.5) and true or false
                        local bState = isAct and (warn and 2 or 1) or 0
                        if slot._lastBorderState ~= bState then
                            slot._lastBorderState = bState
                            if bState == 2 then
                                slot:SetBackdropBorderColor(0.95, 0.35, 0.30, 1.0)
                            elseif bState == 1 then
                                slot:SetBackdropBorderColor(def.col[1], def.col[2], def.col[3], 0.95)
                            else
                                slot:SetBackdropBorderColor(0.720, 0.780, 0.920, 0.24)
                            end
                        end
                    end
                    if slot.timerTxt then
                        local remTxt = (isAct and rem and rem > 0)
                            and (rem < 4 and string.format("%.1f", rem) or string.format("%d", math.ceil(rem)))
                            or ""
                        if slot._lastRemTxt ~= remTxt then
                            slot._lastRemTxt = remTxt
                            slot.timerTxt:SetText(remTxt)
                            if remTxt ~= "" then slot.timerTxt:Show() else slot.timerTxt:Hide() end
                        end
                    end
                end
                local hasOmen = false
                if bar.omenBadge then
                    hasOmen = FindTrackerAuraRemaining("player", "HELPFUL", 16870, { "ясность", "clearcasting", "omen of clarity" }) and true or false
                    if bar._lastHasOmen ~= hasOmen then
                        bar._lastHasOmen = hasOmen
                        if hasOmen then bar.omenBadge:Show() else bar.omenBadge:Hide() end
                    end
                end
                -- Center tracker icons dynamically whether Clearcasting badge is active or hidden
                local tw = SafeNum(trackerFrame.GetWidth and trackerFrame:GetWidth()) or 220
                local tSz = SafeNum(items[1] and items[1].GetWidth and items[1]:GetWidth()) or 20
                local tGap = 3
                local slotsW = #items * tSz + math.max(0, #items - 1) * tGap
                local omenActive = (hasOmen and bar.omenBadge ~= nil) and true or false
                local layoutChanged = (bar._lastOmenLayoutW ~= tw or bar._lastOmenLayoutSz ~= tSz or bar._lastOmenLayoutN ~= #items or bar._lastOmenLayoutShow ~= omenActive)
                if layoutChanged then
                    bar._lastOmenLayoutW = tw
                    bar._lastOmenLayoutSz = tSz
                    bar._lastOmenLayoutN = #items
                    bar._lastOmenLayoutShow = omenActive
                    local startX
                    if omenActive then
                        local badgeW = math.min(84, math.max(66, tw - slotsW - 8))
                        local totalGrp = slotsW + 6 + badgeW
                        startX = math.max(0, math.floor((tw - totalGrp) / 2))
                        bar.omenBadge:SetSize(badgeW, math.max(17, tSz - 1))
                        bar.omenBadge:ClearAllPoints()
                        bar.omenBadge:SetPoint("LEFT", trackerFrame, "LEFT", startX + slotsW + 6, 0)
                    else
                        startX = math.max(0, math.floor((tw - slotsW) / 2))
                    end
                    for ti = 1, #items do
                        local slot = items[ti]
                        slot:ClearAllPoints()
                        slot:SetPoint("LEFT", trackerFrame, "LEFT", startX + (ti - 1) * (tSz + tGap), 0)
                    end
                end
            end
        end
    end
end

do
    local cpFrame = CreateFrame("Frame", "LookDruWarComboFrame", bar)
    cpFrame:SetSize(220, 7)
    local cpPips = {}
    for pi = 1, 5 do
        local pipBg = cpFrame:CreateTexture(nil, "BACKGROUND")
        pipBg:SetSize(40, 6)
        pipBg:SetPoint("LEFT", cpFrame, "LEFT", (pi - 1) * 45, 0)
        if pipBg.SetColorTexture then pipBg:SetColorTexture(0.031, 0.039, 0.063, 0.96) else pipBg:SetTexture(TEX_WHITE) end

        local pip = cpFrame:CreateTexture(nil, "ARTWORK")
        pip:SetPoint("TOPLEFT", pipBg, "TOPLEFT", 1, -1)
        pip:SetPoint("BOTTOMRIGHT", pipBg, "BOTTOMRIGHT", -1, 1)
        if pip.SetColorTexture then pip:SetColorTexture(0.14, 0.16, 0.22, 0.85) else pip:SetTexture(TEX_WHITE) end
        cpPips[pi] = { bg = pipBg, fill = pip }
    end
    bar.cpFrame = cpFrame
    bar.cpPips = cpPips

    local powerBar = CreateFrame("StatusBar", "LookDruWarPowerBar", bar, BACKDROP_TEMPLATE)
    powerBar:SetSize(220, 15)
    if powerBar.SetStatusBarTexture then
        powerBar:SetStatusBarTexture(TEX_WHITE)
    end
    if powerBar.SetMinMaxValues then powerBar:SetMinMaxValues(0, 100) end
    if powerBar.SetValue then powerBar:SetValue(100) end
    if powerBar.SetStatusBarColor then powerBar:SetStatusBarColor(0.95, 0.78, 0.20, 1.0) end
    if powerBar.SetBackdrop then
        powerBar:SetBackdrop({
            bgFile   = TEX_WHITE,
            edgeFile = TEX_WHITE,
            tile = false, edgeSize = 1,
            insets = { left = 1, right = 1, top = 1, bottom = 1 },
        })
        powerBar:SetBackdropColor(0.085, 0.050, 0.028, 0.94)
        powerBar:SetBackdropBorderColor(0, 0, 0, 0)
    end

    local powerEnergyFrame = powerBar:CreateTexture(nil, "OVERLAY")
    powerEnergyFrame:SetTexture(LDW_UI.skinFeralCatEnergy)
    powerEnergyFrame:SetPoint("TOPLEFT", powerBar, "TOPLEFT", -12, 5)
    powerEnergyFrame:SetPoint("BOTTOMRIGHT", powerBar, "BOTTOMRIGHT", 12, -5)
    bar.powerEnergyFrame = powerEnergyFrame

    local powerText = powerBar:CreateFontString(nil, "OVERLAY")
    ApplyBarFiraFont(powerText, 10, "bold")
    powerText:SetPoint("CENTER", powerBar, "CENTER", 0, 0)
    if powerText.SetTextColor then powerText:SetTextColor(1, 1, 1, 0.96) end
    powerText:SetText("100 / 100")

    local tickSpark = powerBar:CreateTexture(nil, "OVERLAY")
    tickSpark:SetSize(2, 15)
    if tickSpark.SetColorTexture then tickSpark:SetColorTexture(1.0, 0.96, 0.82, 0.92) else tickSpark:SetTexture(TEX_WHITE) end
    tickSpark:SetPoint("CENTER", powerBar, "LEFT", 0, 0)

    bar.powerBar = powerBar
    bar.powerText = powerText
    bar.tickSpark = tickSpark

    -- Compact Buff/DoT & Omen of Clarity Tracker Strip above Combo Points
    local trackerFrame = CreateFrame("Frame", "LookDruWarTrackerFrame", bar)
    trackerFrame:SetSize(220, 22)
    local trackerDefs = {
        { spellId = SAVAGE_ROAR_SPELL_ID, unit = "player", filter = "HELPFUL",        fallback = "Interface\\Icons\\Ability_Druid_SkinTeeth",       hints = { "дикий рев", "дикий рёв", "savage roar" }, col = { 0.863, 0.655, 0.498 } },
        { spellId = TIGERS_FURY_SPELL_ID, unit = "player", filter = "HELPFUL",        fallback = "Interface\\Icons\\Ability_Mount_JungleTiger",     hints = { "тигрин", "tiger" },                       col = { 0.36, 0.88, 1.0 } },
        { spellId = RAKE_SPELL_ID,        unit = "target", filter = "PLAYER|HARMFUL", fallback = "Interface\\Icons\\Ability_Druid_Disembowel",      hints = { "глубокая рана", "rake" },                 col = { 0.95, 0.55, 0.24 } },
        { spellId = RIP_SPELL_ID,         unit = "target", filter = "PLAYER|HARMFUL", fallback = "Interface\\Icons\\Ability_GhoulFrenzy",           hints = { "разорвать", "rip" },                      col = { 0.92, 0.28, 0.34 } },
    }
    bar.trackerSlots = {}
    for ti = 1, #trackerDefs do
        local td = trackerDefs[ti]
        local slot = CreateFrame("Frame", nil, trackerFrame, BACKDROP_TEMPLATE)
        slot:SetSize(21, 21)
        slot:SetPoint("LEFT", trackerFrame, "LEFT", (ti - 1) * 25, 0)
        slot._def = td
        if slot.SetBackdrop then
            slot:SetBackdrop({
                bgFile = TEX_WHITE, edgeFile = TEX_WHITE,
                tile = false, edgeSize = 1, insets = { left = 1, right = 1, top = 1, bottom = 1 },
            })
            slot:SetBackdropColor(0.031, 0.039, 0.063, 0.96)
            slot:SetBackdropBorderColor(0.720, 0.780, 0.920, 0.16)
        end
        local ic = slot:CreateTexture(nil, "ARTWORK")
        ic:SetPoint("TOPLEFT", 2, -2); ic:SetPoint("BOTTOMRIGHT", -2, 2)
        ic:SetTexture(GetSpellIconSafe(td.spellId, td.fallback))
        ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        ic:SetAlpha(0.24)
        slot.icon = ic
        local tTxt = slot:CreateFontString(nil, "OVERLAY")
        ApplyBarFiraFont(tTxt, 9, "bold")
        tTxt:SetPoint("CENTER", 0, 0)
        if tTxt.SetTextColor then tTxt:SetTextColor(1.0, 0.95, 0.72, 1.0) end
        tTxt:Hide()
        slot.timerTxt = tTxt
        bar.trackerSlots[ti] = slot
    end

    local omenBadge = CreateFrame("Frame", nil, trackerFrame, BACKDROP_TEMPLATE)
    omenBadge:SetSize(84, 19)
    omenBadge:SetPoint("RIGHT", trackerFrame, "RIGHT", 0, 0)
    if omenBadge.SetBackdrop then
        omenBadge:SetBackdrop({
            bgFile = TEX_WHITE, edgeFile = TEX_WHITE,
            tile = false, edgeSize = 1, insets = { left = 1, right = 1, top = 1, bottom = 1 },
        })
        omenBadge:SetBackdropColor(0.06, 0.22, 0.16, 0.96)
        omenBadge:SetBackdropBorderColor(0.290, 0.871, 0.502, 0.95)
    end
    local omenTxt = omenBadge:CreateFontString(nil, "OVERLAY")
    ApplyBarFiraFont(omenTxt, 9.5, "bold")
    omenTxt:SetPoint("CENTER", 0, 0)
    omenTxt:SetText("|cff4ade80ЯСНОСТЬ!|r")
    omenBadge:Hide()
    trackerFrame.omenBadge = omenBadge
    bar.omenBadge = omenBadge
    bar.trackerFrame = trackerFrame
end

local buttons = {}
local extraButtons = {}
local pendingBindApply = false
local lastStealthVisual = nil
local lastCooldownRefreshAt = -1
local OpenBindModal

local SLOT_SPECS = {
    {
        id       = 1,
        name     = "LookDruWarButton",
        spellId  = CAT_FORM_SPELL_ID,
        cdSpell  = PROWL_SPELL_ID,
        fallback = TEX_CAT_FALLBACK,
        title    = "Кот + Невидимость",
        desc     = "Одно нажатие: Облик кошки и сразу Крадущийся зверь",
        dpsTip   = "Вход в кота и стелс без лишних модификаторов. Диагностика: /ldw debug",
        borderR  = 1.0, borderG = 0.49, borderB = 0.04,
    },
    {
        id       = 2,
        name     = "LookDruWarBtn_Opener",
        spellId  = RAVAGE_SPELL_ID,
        cdSpell  = POUNCE_SPELL_ID,
        fallback = "Interface\\Icons\\Ability_Druid_SupriseAttack",
        title    = "Опенер (Накинуться / Наскок -> Рана)",
        desc     = "Авто-кот. Из инвиза: Накинуться (со спины) или Наскок (в лоб). В бою: Глубокая рана",
        dpsTip   = "Макс. урон из стелса в PvE (Накинуться) и авто-подстраховка Наскоком + поддержание Раны.",
        borderR  = 0.92, borderG = 0.30, borderB = 0.38,
    },
    {
        id       = 3,
        name     = "LookDruWarBtn_Burst",
        spellId  = TIGERS_FURY_SPELL_ID,
        cdSpell  = SHIFTING_POWER_ID,
        fallback = "Interface\\Icons\\Ability_Mount_JungleTiger",
        title    = "Бурст (+40 Энергии / Перчатки / Тринкеты)",
        desc     = "Авто-кот + Смена облика (Shifting Power) / Тигриное неистовство / Берсерк + Перчатки (10) + Тринкеты (13/14)",
        dpsTip   = "Прожимает все доступные активные бурсты и заливает энергию для серии Полоснуть/Укус.",
        borderR  = 1.0, borderG = 0.72, borderB = 0.22,
    },
    {
        id       = 4,
        name     = "LookDruWarBtn_Powershift",
        spellId  = CAT_FORM_SPELL_ID,
        cdSpell  = SHIFTING_POWER_ID,
        fallback = TEX_CAT_FALLBACK,
        title    = "+40 Энергии (Смена облика / Ре-шифт)",
        desc     = "Вне инвиза: Смена облика (Forever 1.60.1) или !Облик кошки + автоатака",
        dpsTip   = "Заливает +40 энергии через Смену облика (Shifting Power) прямо в форме Кошки.",
        borderR  = 0.38, borderG = 0.78, borderB = 1.0,
        badge    = "+40E",
    },
    {
        id       = 5,
        name     = "LookDruWarBtn_Faerie",
        spellId  = FAERIE_FERAL_SPELL_ID,
        cdSpell  = FAERIE_FERAL_SPELL_ID,
        fallback = "Interface\\Icons\\Spell_Nature_FaerieFire",
        title    = "Волшебный огонь (срез брони / пулл)",
        desc     = "Навешивает Волшебный огонь без случайной траты КП и энергии в Свирепый укус",
        dpsTip   = "Режет броню цели на весь бой и не срывает ротацию Разорвать.",
        borderR  = 0.68, borderG = 0.44, borderB = 0.96,
    },
    {
        id       = 6,
        name     = "LookDruWarBtn_Shred",
        spellId  = SHRED_SPELL_ID,
        cdSpell  = SHRED_SPELL_ID,
        fallback = "Interface\\Icons\\Spell_Shadow_VampiricAura",
        title    = "Ротация: Рана + Увечье -> Полоснуть",
        desc     = "Авто-кот. Серия: (Primal Bite / Увечье) -> Глубокая рана -> 4x Полоснуть",
        dpsTip   = "Держит кровотечение Глубокая рана под бафом Увечья и спамит Полоснуть.",
        borderR  = 0.96, borderG = 0.42, borderB = 0.18,
    },
    {
        id       = 7,
        name     = "LookDruWarBtn_Finisher",
        spellId  = RIP_SPELL_ID,
        cdSpell  = RIP_SPELL_ID,
        fallback = "Interface\\Icons\\Ability_GhoulFrenzy",
        title    = "Финишеры: Разорвать -> Свирепый укус",
        desc     = "Авто-кот. Серия без дублей: (Дикий рёв если есть) -> Разорвать -> Свирепый укус",
        dpsTip   = "Первый финишер — Разорвать на 4-5 КП, второй (пока тикает дот) — Свирепый укус с лишней энергией.",
        borderR  = 0.88, borderG = 0.18, borderB = 0.28,
    },
    {
        id       = 8,
        name     = "LookDruWarBtn_Charge",
        spellId  = FERAL_CHARGE_BEAR_ID,
        cdSpell  = FERAL_CHARGE_BEAR_ID,
        fallback = "Interface\\Icons\\Ability_Hunter_Pet_Bear",
        title    = "Миша: Рывок / Оглушить",
        desc     = "Авто-медведь + Звериная атака (издалека) или Оглушить (в упор)",
        dpsTip   = "Издалека делает рывок в мишке, а вплотную или на КД рывка сразу станит.",
        borderR  = 0.28, borderG = 0.88, borderB = 0.56,
    },
    {
        id       = 9,
        name     = "LookDruWarBtn_BearMangle",
        spellId  = MANGLE_BEAR_SPELL_ID,
        cdSpell  = MANGLE_BEAR_SPELL_ID,
        fallback = "Interface\\Icons\\Ability_Druid_Mangle2",
        title    = "Миша: Primal Bite/Увечье -> Растерзать + Трёпка",
        desc     = "Авто-медведь. Серия: Primal Bite/Увечье -> Растерзать x2 -> Размах + Трёпка",
        dpsTip   = "Максимум соло-урона и агро в медведе; на низких уровнях автоматически бьёт Размахом + Трёпкой.",
        borderR  = 0.24, borderG = 0.82, borderB = 0.48,
    },
    {
        id       = 10,
        name     = "LookDruWarBtn_BearSwipe",
        spellId  = SWIPE_SPELL_ID,
        cdSpell  = SWIPE_SPELL_ID,
        fallback = "Interface\\Icons\\INV_Misc_MonsterClaw_03",
        title    = "Миша: Устраш. рёв -> 6x Размах + Трёпка",
        desc     = "Авто-медведь. Серия: Устрашающий рёв -> 6x Размах + всегда Трёпка",
        dpsTip   = "Не перекастовывает Устрашающий рёв каждые 4 секунды — больше Размахов и AoE-ДПС.",
        borderR  = 0.34, borderG = 0.90, borderB = 0.62,
    },
    {
        id       = 11,
        name     = "LookDruWarBtn_BearTank",
        spellId  = ENRAGE_SPELL_ID,
        cdSpell  = ENRAGE_SPELL_ID,
        fallback = "Interface\\Icons\\Ability_Druid_Enrage",
        title    = "Миша: Ярость + Сейв + Бурст",
        desc     = "Авто-медведь + Исступление + Дубовая кожа + Инстинкты + Смена облика + Тринкеты (без случайного Рыка)",
        dpsTip   = "Чистый бурст ярости и выживаемости без нежелательного таунта босса.",
        borderR  = 0.46, borderG = 0.94, borderB = 0.50,
    },
}

local DEFAULT_BUFF_SPELLS = {
    [1]  = { spellId = MARK_OF_THE_WILD_ID, altId = GIFT_OF_THE_WILD_ID, fallbackName = "Знак дикой природы", fallbackIcon = "Interface\\Icons\\Spell_Nature_Regeneration", title = "Знак дикой природы", desc = "Базовый стат-баф друида (+броня, статы, резисты)." },
    [2]  = { spellId = THORNS_SPELL_ID, fallbackName = "Шипы", fallbackIcon = "Interface\\Icons\\Spell_Nature_Thorns", title = "Шипы", desc = "Отражает урон от атак ближнего боя по союзнику." },
    [3]  = { spellId = BARKSKIN_SPELL_ID, fallbackName = "Дубовая кожа", fallbackIcon = "Interface\\Icons\\Spell_Nature_StoneClawTotem", title = "Дубовая кожа", desc = "Снижает весь получаемый урон на 20% (работает в любой форме)." },
    [4]  = { spellId = DASH_SPELL_ID, fallbackName = "Порыв", fallbackIcon = "Interface\\Icons\\Ability_Druid_Dash", title = "Порыв", desc = "Ускорение бега в облике кошки." },
    [5]  = { spellId = INNERVATE_SPELL_ID, fallbackName = "Озарение", fallbackIcon = "Interface\\Icons\\Spell_Nature_Lightning", title = "Озарение", desc = "Мгновенно восстанавливает ману себе или союзнику." },
    [6]  = { spellId = REBIRTH_SPELL_ID, fallbackName = "Возрождение", fallbackIcon = "Interface\\Icons\\Spell_Nature_Reincarnation", title = "Возрождение", desc = "Боевое воскрешение союзника в бою." },
    [7]  = { spellId = ABOLISH_POISON_ID, altId = CURE_POISON_ID, fallbackName = "Выведение яда", fallbackIcon = "Interface\\Icons\\Spell_Nature_NullifyPoison_02", title = "Выведение / Устранение яда", desc = "Снимает эффекты яда с цели." },
    [8]  = { spellId = REMOVE_CURSE_ID, fallbackName = "Снятие проклятия", fallbackIcon = "Interface\\Icons\\Spell_Holy_RemoveCurse", title = "Снятие проклятия", desc = "Снимает проклятия с дружественной цели." },
    [9]  = { spellId = TRAVEL_FORM_ID, fallbackName = "Походный облик", fallbackIcon = "Interface\\Icons\\Ability_Druid_TravelForm", title = "Походный облик", desc = "Быстрый бег на +40% скорости." },
    [10] = nil,
    [11] = nil,
}

for bi = 1, BUFF_SLOTS do
    local def = DEFAULT_BUFF_SPELLS[bi]
    SLOT_SPECS[#SLOT_SPECS + 1] = {
        id        = BAR_SLOTS + bi,
        buffIndex = bi,
        isBuff    = true,
        name      = "LookDruWarBuffBtn_" .. bi,
        spellId   = def and def.spellId or nil,
        cdSpell   = def and def.spellId or nil,
        fallback  = def and def.fallbackIcon or "Interface\\PaperDoll\\UI-Backpack-EmptySlot",
        title     = def and def.title or ("Слот книги #" .. bi),
        desc      = def and def.desc or "Пустой слот. Перетащите любое заклинание из книги заклинаний.",
        dpsTip    = "ПКМ: назначить клавишу | Перетащить из книги (P): поставить свой скилл | Shift+ПКМ: очистить",
        borderR   = 0.35, borderG = 0.72, borderB = 0.96,
    }
end

local function MakeExtraSlotSpec(slotId, ei)
    local row = math.floor((ei - 1) / SLOTS_PER_ROW) + 1
    local col = ((ei - 1) % SLOTS_PER_ROW) + 1
    return {
        id         = slotId,
        extraIndex = ei,
        extraRow   = row,
        extraCol   = col,
        isExtra    = true,
        name       = "LookDruWarExtraBtn_" .. ei,
        spellId    = nil,
        cdSpell    = nil,
        fallback   = "Interface\\PaperDoll\\UI-Backpack-EmptySlot",
        title      = (row == 1) and ("Своя кнопка #" .. col) or string.format("Доп. панель #%d — кнопка #%d", row, col),
        desc       = "Пустой слот. Перетащите заклинание из книги (P) или соберите серию в Книге-конструкторе.",
        dpsTip     = "ПКМ: клавиша | Shift+ПКМ: очистить | Клик по значку у компаса: Книга-конструктор",
        borderR    = 0.863, borderG = 0.655, borderB = 0.498,
    }
end

for ei = 1, EXTRA_SLOTS do
    SLOT_SPECS[#SLOT_SPECS + 1] = MakeExtraSlotSpec(BAR_SLOTS + BUFF_SLOTS + ei, ei)
end

local STANCE_DEFS = {
    [1] = {
        name     = "LookDruWarStanceBtn_1",
        spellId  = BEAR_FORM_SPELL_ID,
        altId    = DIRE_BEAR_SPELL_ID,
        fallback = "Interface\\Icons\\Ability_Racial_BearForm",
        title    = "Стойка 1: Облик медведя",
        desc     = "Переключение в Облик медведя / лютого медведя из любой формы (повторно — выход).",
        borderR  = 0.28, borderG = 0.85, borderB = 0.52,
    },
    [2] = {
        name     = "LookDruWarStanceBtn_2",
        spellId  = CAT_FORM_SPELL_ID,
        fallback = TEX_CAT_FALLBACK,
        title    = "Стойка 2: Облик кошки",
        desc     = "Переключение в Облик кошки из любой формы (повторно — выход).",
        borderR  = 1.0, borderG = 0.58, borderB = 0.14,
    },
    [3] = {
        name     = "LookDruWarStanceBtn_3",
        spellId  = TRAVEL_FORM_ID,
        altId    = AQUATIC_FORM_ID,
        fallback = "Interface\\Icons\\Ability_Druid_TravelForm",
        title    = "Стойка 3: Походный / Водный",
        desc     = "На суше включает Походный облик, в воде — Водный облик (повторно — выход).",
        borderR  = 0.56, borderG = 0.72, borderB = 1.0,
    },
}

for si = 1, STANCE_SLOTS do
    local sd = STANCE_DEFS[si]
    SLOT_SPECS[#SLOT_SPECS + 1] = {
        id          = BAR_SLOTS + BUFF_SLOTS + EXTRA_SLOTS + si,
        stanceIndex = si,
        isStance    = true,
        name        = sd.name,
        spellId     = sd.spellId,
        cdSpell     = sd.spellId,
        fallback    = sd.fallback,
        title       = sd.title,
        desc        = sd.desc,
        dpsTip      = "ПКМ: назначить горячую клавишу для стойки",
        borderR     = sd.borderR, borderG = sd.borderG, borderB = sd.borderB,
    }
end

for ei = EXTRA_SLOTS + 1, TOTAL_EXTRA_SLOTS do
    SLOT_SPECS[#SLOT_SPECS + 1] = MakeExtraSlotSpec(GetExtraSlotId(ei), ei)
end

local function ResolveStanceSlotInfo(stIdx)
    if stIdx == 1 then
        local useBearId = IsSpellKnownSafe(DIRE_BEAR_SPELL_ID) and DIRE_BEAR_SPELL_ID or BEAR_FORM_SPELL_ID
        local bName = GetSpellNameSafe(useBearId, "Облик медведя")
        local bIcon = GetSpellIconSafe(useBearId, STANCE_DEFS[1].fallback)
        local bearIdx = GetBearFormIndex() or 1
        local macro = string.format("/cancelform [noform:%d,form]\n/cast %s", bearIdx, bName)
        return useBearId, bIcon, macro, bearIdx
    elseif stIdx == 2 then
        local cName = GetSpellNameSafe(CAT_FORM_SPELL_ID, "Облик кошки")
        local cIcon = GetSpellIconSafe(CAT_FORM_SPELL_ID, STANCE_DEFS[2].fallback)
        local catIdx = GetCatFormIndex() or 3
        local macro = string.format("/cancelform [noform:%d,form]\n/cast %s", catIdx, cName)
        return CAT_FORM_SPELL_ID, cIcon, macro, catIdx
    else
        local tKnown = IsSpellKnownSafe(TRAVEL_FORM_ID)
        local aKnown = IsSpellKnownSafe(AQUATIC_FORM_ID)
        local useId = tKnown and TRAVEL_FORM_ID or AQUATIC_FORM_ID
        local tName = GetSpellNameSafe(TRAVEL_FORM_ID, "Походный облик")
        local aName = GetSpellNameSafe(AQUATIC_FORM_ID, "Водный облик")
        local tIcon = GetSpellIconSafe(useId, STANCE_DEFS[3].fallback)
        local tIdx = GetTravelFormIndex()
        local aIdx = GetAquaticFormIndex()
        local macro
        if tKnown and aKnown then
            local keepCond = ""
            if tIdx and aIdx then
                keepCond = string.format("[noform:%d/%d,form]", tIdx, aIdx)
            elseif tIdx then
                keepCond = string.format("[noform:%d,form]", tIdx)
            else
                keepCond = "[noform,form]"
            end
            macro = string.format("/cancelform %s\n/cast [swimming] %s; %s", keepCond, aName, tName)
        else
            local fIdx = tKnown and tIdx or aIdx
            local fName = tKnown and tName or aName
            local keepCond = fIdx and string.format("[noform:%d,form]", fIdx) or "[form]"
            macro = string.format("/cancelform %s\n/cast %s", keepCond, fName)
        end
        return useId, tIcon, macro, tIdx or aIdx
    end
end

local function NormalizeMacroText(text)
    if type(text) ~= "string" then return "" end
    local s = text:gsub("\r\n", "\n"):gsub("\r", "\n")
    return s
end

local function BuildAutoExtraMacro(entry)
    if type(entry) ~= "table" then return "" end
    local castSpells = {}
    local usePreLines = {}
    local seqSteps = {}

    local function PushEntry(sp)
        if type(sp) ~= "table" then return end
        if sp.kind == "item" then
            local slotId = SafeNum(sp.slotId)
            local itemName = SafeStr(sp.name)
            local itemId = SafeNum(sp.itemId or sp.spellId)
            local targetStr = (slotId and slotId > 0) and tostring(slotId) or itemName or (itemId and ("item:" .. tostring(itemId)))
            if targetStr and targetStr ~= "" then
                usePreLines[#usePreLines + 1] = "/use " .. targetStr
                seqSteps[#seqSteps + 1] = targetStr
            end
            return
        end
        local sid = SafeNum(sp.spellId)
        local rawNm = SafeStr(sp.name)
        local _, hName = ResolveHighestSpell(sid, rawNm)
        local nm = hName or rawNm or (sid and GetSpellNameSafe(sid, nil, false))
        if nm and nm ~= "" then
            local clean = CleanSpellName(nm) or nm
            castSpells[#castSpells + 1] = clean
            seqSteps[#seqSteps + 1] = clean
        end
    end

    if type(entry.spells) == "table" then
        for i = 1, 5 do
            PushEntry(entry.spells[i])
        end
    elseif entry.spellId or entry.name or entry.itemId or entry.slotId then
        PushEntry(entry)
    end
    if #seqSteps == 0 then return "" end

    local lines = {}
    if entry.autoForm == "cat" then
        local catIdx = GetCatFormIndex() or 3
        local catName = GetSpellNameSafe(CAT_FORM_SPELL_ID, "Облик кошки")
        lines[#lines + 1] = string.format("/cast [noform:%d] %s", catIdx, catName)
    elseif entry.autoForm == "bear" then
        local bearIdx = GetBearFormIndex() or 1
        local bearName = IsSpellKnownSafe(DIRE_BEAR_SPELL_ID) and GetSpellNameSafe(DIRE_BEAR_SPELL_ID, "Облик лютого медведя") or GetSpellNameSafe(BEAR_FORM_SPELL_ID, "Облик медведя")
        lines[#lines + 1] = string.format("/cast [noform:%d] %s", bearIdx, bearName)
    end

    if #seqSteps == 1 then
        if #usePreLines == 1 then
            lines[#lines + 1] = usePreLines[1]
        else
            lines[#lines + 1] = "/cast " .. castSpells[1]
        end
    elseif entry.mode == "parallel" then
        for i = 1, #usePreLines do
            lines[#lines + 1] = usePreLines[i]
        end
        for i = 1, #castSpells do
            lines[#lines + 1] = "/cast " .. castSpells[i]
        end
    else
        if #usePreLines > 0 and #castSpells == 0 then
            lines[#lines + 1] = "/use " .. table.concat(seqSteps, ", ")
        elseif #usePreLines > 0 then
            for i = 1, #usePreLines do
                lines[#lines + 1] = usePreLines[i]
            end
            if #castSpells == 1 then
                lines[#lines + 1] = "/cast " .. castSpells[1]
            else
                lines[#lines + 1] = "/castsequence reset=combat/target/4 " .. table.concat(castSpells, ", ")
            end
        else
            lines[#lines + 1] = "/castsequence reset=combat/target/4 " .. table.concat(castSpells, ", ")
        end
    end
    return table.concat(lines, "\n")
end

local function BuildCustomExtraMacro(entry)
    if type(entry) ~= "table" then return "" end
    if type(entry.customMacro) == "string" then
        local custom = NormalizeMacroText(entry.customMacro)
        if custom:match("%S") then
            return custom
        end
    end
    return BuildAutoExtraMacro(entry)
end

local function ResolveExtraSlotInfo(extraIdx)
    local db = InitDB()
    local custom = db.extraSlots and db.extraSlots[extraIdx]
    if type(custom) == "table" then
        local macro = BuildCustomExtraMacro(custom)
        if macro ~= "" then
            local firstSp = (type(custom.spells) == "table" and (custom.spells[1] or custom.spells[2] or custom.spells[3] or custom.spells[4] or custom.spells[5])) or custom
            local rawSid = type(firstSp) == "table" and SafeNum(firstSp.spellId) or SafeNum(custom.spellId)
            local rawFirstNm = (type(firstSp) == "table" and SafeStr(firstSp.name)) or SafeStr(custom.name)
            local firstSid, firstName, firstHIcon = ResolveHighestSpell(rawSid, rawFirstNm)
            firstName = firstName or rawFirstNm or (firstSid and GetSpellNameSafe(firstSid, nil, false))
            local icon = custom.icon or firstHIcon or (type(firstSp) == "table" and firstSp.icon) or (firstSid and GetSpellIconSafe(firstSid, TEX_CAT_FALLBACK)) or TEX_CAT_FALLBACK
            local namesList = {}
            if type(custom.spells) == "table" then
                for i = 1, 5 do
                    local sp = custom.spells[i]
                    local sId = type(sp) == "table" and SafeNum(sp.spellId) or nil
                    local sNm = type(sp) == "table" and SafeStr(sp.name) or nil
                    if sId or sNm then
                        local _, hn = ResolveHighestSpell(sId, sNm)
                        local nm = hn or sNm or (sId and GetSpellNameSafe(sId, nil, false))
                        if nm then namesList[#namesList + 1] = nm end
                    end
                end
            elseif firstName then
                namesList[1] = firstName
            end
            local title = (#namesList > 1)
                and string.format("Сборка #%d (%d скилл.)", extraIdx, #namesList)
                or (firstName or (type(custom.customMacro) == "string" and custom.customMacro:match("%S") and ("Свой макрос #" .. extraIdx)) or ("Своя кнопка #" .. extraIdx))
            return firstSid, namesList, icon, title, macro, false
        end
    end
    return nil, {}, "Interface\\PaperDoll\\UI-Backpack-EmptySlot", "Своя кнопка #" .. extraIdx, "", true
end

local function ResolveBuffSlotInfo(buffIdx)
    local db = InitDB()
    local custom = db.buffSlots and db.buffSlots[buffIdx]
    if custom == false then
        return nil, nil, "Interface\\PaperDoll\\UI-Backpack-EmptySlot", "Пустой слот #" .. buffIdx, true
    elseif type(custom) == "table" and (custom.spellId or custom.name) then
        local sid = SafeNum(custom.spellId)
        local rawNm = SafeStr(custom.name)
        local hid, hName, hIcon = ResolveHighestSpell(sid, rawNm)
        local useSid = hid or sid
        local sName = hName or rawNm or (useSid and GetSpellNameSafe(useSid, nil, true))
        local sIcon = hIcon or (useSid and GetSpellIconSafe(useSid, custom.icon or TEX_CAT_FALLBACK)) or custom.icon or TEX_CAT_FALLBACK
        if sName then
            return useSid, CleanSpellName(sName) or sName, sIcon, sName, false
        end
    end
    local def = DEFAULT_BUFF_SPELLS[buffIdx]
    if def then
        local useId = def.spellId
        if def.altId and not IsSpellKnownSafe(useId) and IsSpellKnownSafe(def.altId) then
            useId = def.altId
        end
        local hid, hName, hIcon = ResolveHighestSpell(useId, def.fallbackName)
        useId = hid or useId
        local sName = hName or GetSpellNameSafe(useId, def.fallbackName, false)
        local sIcon = hIcon or GetSpellIconSafe(useId, def.fallbackIcon)
        return useId, sName, sIcon, def.title or sName, false
    end
    return nil, nil, "Interface\\PaperDoll\\UI-Backpack-EmptySlot", "Пустой слот #" .. buffIdx, true
end

local function ExtractCursorSpell()
    if not GetCursorInfo then return nil, nil end
    local ctype, a1, a2, a3, a4 = GetCursorInfo()
    if ctype == "item" then
        local itemId = SafeNum(a1)
        local itemName = SafeStr(a2)
        local itemIcon = nil
        if GetItemInfo and (itemId or itemName) then
            local okI, iName, _, _, _, _, _, _, _, _, iTex = pcall(GetItemInfo, itemId or itemName)
            if okI then
                itemName = SafeStr(iName) or itemName
                if iTex and not IsSecret(iTex) then itemIcon = iTex end
            end
        end
        if not itemIcon and C_Item and C_Item.GetItemIconByID and itemId then
            local okIc, tx = pcall(C_Item.GetItemIconByID, itemId)
            if okIc and not IsSecret(tx) then itemIcon = tx end
        elseif not itemIcon and GetItemIcon and itemId then
            local okIc, tx = pcall(GetItemIcon, itemId)
            if okIc and not IsSecret(tx) then itemIcon = tx end
        end
        if itemName or itemId then
            return itemId, itemName or ("Предмет #" .. tostring(itemId)), itemIcon or "Interface\\Icons\\INV_Misc_Bag_08", "item"
        end
        return nil, nil
    end
    if ctype == "macro" then
        local mIndex = SafeNum(a1)
        local mName, mIcon, mBody = nil, nil, nil
        if mIndex and GetMacroInfo then
            local okM, mn, mic, mb = pcall(GetMacroInfo, mIndex)
            if okM then
                mName = SafeStr(mn)
                if mic and not IsSecret(mic) then mIcon = mic end
                mBody = SafeStr(mb)
            end
        end
        if mName or mBody then
            return mIndex or 0, mName or "Макрос", mIcon or TEX_CAT_FALLBACK, "macro", mBody
        end
        return nil, nil
    end
    if ctype ~= "spell" then return nil, nil end

    local sid = SafeNum(a4) or SafeNum(a3)
    local name = nil
    if not sid and SafeNum(a1) then
        if C_SpellBook and C_SpellBook.GetSpellBookItemInfo then
            local bank = (type(a2) == "number" and a2) or (Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player) or 0
            local okS, sInfo = pcall(C_SpellBook.GetSpellBookItemInfo, a1, bank)
            if okS and type(sInfo) == "table" then
                sid = SafeNum(sInfo.spellID)
            end
            if C_SpellBook.GetSpellBookItemName then
                local okN, n = pcall(C_SpellBook.GetSpellBookItemName, a1, bank)
                if okN then name = SafeStr(n) end
            end
        elseif GetSpellBookItemInfo then
            local bookType = type(a2) == "string" and a2 or "spell"
            local okS, _, sIdRaw = pcall(GetSpellBookItemInfo, a1, bookType)
            if okS then sid = SafeNum(sIdRaw) end
            if GetSpellBookItemName then
                local okN, n = pcall(GetSpellBookItemName, a1, bookType)
                if okN then name = SafeStr(n) end
            end
        end
    end
    if sid and not name then
        name = GetSpellNameSafe(sid, nil, true)
    end
    local hid, hName, hIcon = ResolveHighestSpell(sid, name)
    sid = hid or sid
    name = hName or CleanSpellName(name) or name
    local icon = hIcon or (sid and GetSpellIconSafe(sid, TEX_CAT_FALLBACK)) or TEX_CAT_FALLBACK
    return sid, name, icon, "spell"
end

local function RestoreButtonVisual(b)
    if not b then return end
    if b.pressFlash and b.pressFlash.Hide then
        b.pressFlash:Hide()
    end
    if b.icon and b.icon.SetTexCoord then
        b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    end
    local sp = b._spec
    if b.SetBackdropBorderColor and sp then
        if b._isEmptySlot then
            b:SetBackdropBorderColor(0.28, 0.34, 0.44, 0.55)
        elseif sp.id == 1 and lastStealthVisual then
            b:SetBackdropBorderColor(0.58, 0.32, 0.96, 1.0)
        else
            b:SetBackdropBorderColor(sp.borderR, sp.borderG, sp.borderB, 0.92)
        end
    end
end

local function TriggerButtonFlash(b)
    if not b or not b.pressFlash then return end
    b._flashed = (b._flashed or 0) + 1
    b._flashSeq = (b._flashSeq or 0) + 1
    local seq = b._flashSeq
    b.pressFlash:Show()
    if b.pressFlash.SetAlpha then b.pressFlash:SetAlpha(0.85) end
    if b.icon and b.icon.SetTexCoord then
        b.icon:SetTexCoord(0.11, 0.89, 0.11, 0.89)
    end
    if b.SetBackdropBorderColor then
        b:SetBackdropBorderColor(1.0, 0.96, 0.72, 1.0)
    end
    if b.pressAnimGroup and b.pressAnimGroup.Stop and b.pressAnimGroup.Play then
        b.pressAnimGroup:Stop()
        b.pressAnimGroup:Play()
    elseif C_Timer and C_Timer.After then
        C_Timer.After(0.18, function()
            if b._flashSeq == seq then
                RestoreButtonVisual(b)
            end
        end)
    end
end

local function SaveBarPosition()
    if bar.GetCenter and bar.GetBottom and UIParent and UIParent.GetCenter then
        local okC, cx = pcall(bar.GetCenter, bar)
        local okB, bot = pcall(bar.GetBottom, bar)
        local okU, ux = pcall(UIParent.GetCenter, UIParent)
        cx, bot, ux = okC and SafeNum(cx), okB and SafeNum(bot), okU and SafeNum(ux)
        if cx and bot and ux then
            local db = InitDB()
            db.point = { "BOTTOM", "UIParent", "BOTTOM", math.floor((cx - ux) + 0.5), math.floor(bot + 0.5) }
            bar:ClearAllPoints()
            bar:SetPoint(db.point[1], UIParent, db.point[3], db.point[4], db.point[5])
            return
        end
    end
    local p, _, rp, x, y = bar:GetPoint()
    local sx, sy = SafeNum(x), SafeNum(y)
    if type(p) == "string" and type(rp) == "string" and sx and sy then
        local db = InitDB()
        db.point = { p, "UIParent", rp, sx, sy }
    end
end

local function BeginBarDrag()
    local db = InitDB()
    if db.locked then return false end
    if InCombatLockdown and InCombatLockdown() then
        PrintMsg("Нельзя перемещать панель в бою.")
        return false
    end
    bar._dragging = true
    bar:StartMoving()
    return true
end

local function EndBarDrag()
    if not bar._dragging then return end
    bar._dragging = false
    bar:StopMovingOrSizing()
    SaveBarPosition()
end

bar:SetScript("OnDragStart", function() BeginBarDrag() end)
bar:SetScript("OnDragStop", function() EndBarDrag() end)

local ApplySecureMacro, UpdateCooldownVisuals

local function GetActiveSkin()
    local db = InitDB()
    return PANEL_SKINS[db.skin] or PANEL_SKINS[DEFAULT_DB.skin]
end

local function ApplyPanelSkin()
    local skin = GetActiveSkin()
    -- Outer bar container always remains transparent so world shows cleanly beside narrower stance arch
    if bar.SetBackdropColor then bar:SetBackdropColor(0, 0, 0, 0) end
    if bar.SetBackdropBorderColor then bar:SetBackdropBorderColor(0, 0, 0, 0) end
    if bar.lowerBody then
        if bar.lowerBody.SetBackdropColor then
            bar.lowerBody:SetBackdropColor(skin.barBg[1], skin.barBg[2], skin.barBg[3], skin.barBg[4])
        end
        if bar.lowerBody.SetBackdropBorderColor then
            bar.lowerBody:SetBackdropBorderColor(skin.barEdge[1], skin.barEdge[2], skin.barEdge[3], skin.barEdge[4])
        end
    end
    local function PaintTex(tex, col)
        if not tex or not col then return end
        if tex.SetColorTexture then
            tex:SetColorTexture(col[1], col[2], col[3], col[4])
        elseif tex.SetVertexColor then
            tex:SetVertexColor(col[1], col[2], col[3], col[4])
        end
    end
    if bar.artTex and skin.artTex and bar.artTex.SetTexture then
        bar.artTex:SetTexture(skin.artTex)
        if bar.artTex.SetAlpha then bar.artTex:SetAlpha(skin.artAlpha or 1.0) end
    end
    if bar.stanceHoodTex and skin.hoodTex and bar.stanceHoodTex.SetTexture then
        bar.stanceHoodTex:SetTexture(skin.hoodTex)
        bar.stanceHoodTex:Show()
    end
    if bar.topVines and skin.vinesTex and bar.topVines.SetTexture then
        bar.topVines:SetTexture(skin.vinesTex)
        bar.topVines:Show()
    end
    if bar.stanceBannerTex and skin.bannerTex and bar.stanceBannerTex.SetTexture then
        bar.stanceBannerTex:SetTexture(skin.bannerTex)
        bar.stanceBannerTex:Show()
    end
    if bar.powerEnergyFrame and skin.energyTex and bar.powerEnergyFrame.SetTexture then
        bar.powerEnergyFrame:SetTexture(skin.energyTex)
        bar.powerEnergyFrame:Show()
    end
    if bar.bottomGem and skin.gemTex and bar.bottomGem.SetTexture then
        bar.bottomGem:SetTexture(skin.gemTex)
        bar.bottomGem:Show()
    end
    if bar.cornerLeaves and skin.leafTex then
        for _, lt in pairs(bar.cornerLeaves) do
            if lt and lt.SetTexture then lt:SetTexture(skin.leafTex); lt:Show() end
        end
    end
    if bar.rowTrays and skin.trayTex then
        for _, rt in ipairs({ bar.rowTrays.cat, bar.rowTrays.bear, bar.rowTrays.buff }) do
            if rt and rt.SetTexture then rt:SetTexture(skin.trayTex) end
        end
        if bar.rowTrays.extra then
            for er = 1, TOTAL_EXTRA_BARS do
                local et = bar.rowTrays.extra[er]
                if et and et.SetTexture then et:SetTexture(skin.trayTex) end
            end
        end
    end
    if bar.wingLeft and skin.wingLeft and bar.wingLeft.SetTexture then
        bar.wingLeft:SetTexture(skin.wingLeft)
        bar.wingLeft:Show()
    end
    if bar.wingRight and skin.wingRight and bar.wingRight.SetTexture then
        bar.wingRight:SetTexture(skin.wingRight)
        bar.wingRight:Show()
    end
    if bar.crestTop and skin.crestTop and bar.crestTop.SetTexture then
        bar.crestTop:SetTexture(skin.crestTop)
        bar.crestTop:Show()
    end
    if bar.artScrim and skin.scrim then PaintTex(bar.artScrim, skin.scrim) end
    if bar.rowDivider and skin.barEdge then
        PaintTex(bar.rowDivider, { skin.barEdge[1], skin.barEdge[2], skin.barEdge[3], 0.45 })
    end
    if bar.topGlint and skin.topGlint then PaintTex(bar.topGlint, skin.topGlint) end
    if bar.catHeader.SetTextColor then bar.catHeader:SetTextColor(skin.catTxt[1], skin.catTxt[2], skin.catTxt[3], skin.catTxt[4]) end
    PaintTex(bar.catHeaderLine, skin.catLine)
    if bar.bearHeader.SetTextColor then bar.bearHeader:SetTextColor(skin.bearTxt[1], skin.bearTxt[2], skin.bearTxt[3], skin.bearTxt[4]) end
    PaintTex(bar.bearHeaderLine, skin.bearLine)
    if bar.buffHeader.SetTextColor then bar.buffHeader:SetTextColor(skin.buffTxt[1], skin.buffTxt[2], skin.buffTxt[3], skin.buffTxt[4]) end
    PaintTex(bar.buffHeaderLine, skin.buffLine)
    for er = 1, TOTAL_EXTRA_BARS do
        local eh = bar.extraHeaders and bar.extraHeaders[er]
        local el = bar.extraHeaderLines and bar.extraHeaderLines[er]
        if eh and eh.SetTextColor then eh:SetTextColor(skin.extTxt[1], skin.extTxt[2], skin.extTxt[3], skin.extTxt[4]) end
        PaintTex(el, skin.extLine)
    end
    if bar.stanceHeader.SetTextColor and skin.stanceTxt then bar.stanceHeader:SetTextColor(skin.stanceTxt[1], skin.stanceTxt[2], skin.stanceTxt[3], skin.stanceTxt[4]) end
    PaintTex(bar.stanceHeaderLine, skin.stanceLine)

    for i = 1, #buttons do
        local b = buttons[i]
        if b.SetBackdropColor then
            b:SetBackdropColor(skin.btnBg[1], skin.btnBg[2], skin.btnBg[3], skin.btnBg[4])
        end
        if b._spec and b._spec.isExtra and skin.extBorder then
            b._spec.borderR, b._spec.borderG, b._spec.borderB = skin.extBorder[1], skin.extBorder[2], skin.extBorder[3]
        end
        if b.SetBackdropBorderColor and b._spec then
            if b._isEmptySlot then
                b:SetBackdropBorderColor(0.720, 0.780, 0.920, 0.22)
            elseif b._spec.id == 1 and lastStealthVisual then
                b:SetBackdropBorderColor(0.58, 0.32, 0.96, 1.0)
            else
                b:SetBackdropBorderColor(b._spec.borderR, b._spec.borderG, b._spec.borderB, 0.86)
            end
        end
    end
    if MDM.ApplyUnitFrameSkin then
        MDM.ApplyUnitFrameSkin()
    end
    if MDM.ApplyNameplatesSkin then
        MDM.ApplyNameplatesSkin()
    end
end

local function AssignCustomSlotFromCursor(b)
    if not b or not b._spec or (not b._spec.isBuff and not b._spec.isExtra) then return false end
    local sid, sName, sIcon, cKind, mBody = ExtractCursorSpell()
    if not sid and not sName and not mBody then return false end
    if InCombatLockdown and InCombatLockdown() then
        PrintMsg("Нельзя менять слоты на панели в бою.")
        return true
    end
    local db = InitDB()
    local cleanName = (cKind ~= "item" and cKind ~= "macro" and SafeStr(sName)) and (CleanSpellName(sName) or sName) or sName
    if b._spec.isBuff then
        if cKind == "item" then
            PrintMsg("Строка бафов принимает только заклинания.")
            return true
        end
        if cKind == "macro" then
            local spLine = mBody and (mBody:match("/cast%s+([^\r\n;]+)") or mBody:match("/use%s+([^\r\n;]+)"))
            if spLine then
                spLine = spLine:gsub("%[.-%]%s*", ""):gsub("^%s*(.-)%s*$", "%1")
            end
            local hid, hName, hIcon = ResolveHighestSpell(nil, spLine or cleanName)
            if not hid and not hName then
                PrintMsg("Не удалось извлечь заклинание из макроса для слота бафа.")
                return true
            end
            sid, cleanName, sIcon = hid, hName or spLine, hIcon or sIcon
        end
        db.buffSlots[b._spec.buffIndex] = {
            spellId = sid,
            name    = cleanName,
            icon    = sIcon,
        }
        PrintMsg(string.format("Слот бафов #%d -> «%s»", b._spec.buffIndex, tostring(cleanName or sid)))
    elseif b._spec.isExtra then
        if cKind == "macro" then
            local finalMacro = (type(mBody) == "string" and mBody ~= "") and mBody or ("/cast " .. tostring(cleanName or ""))
            db.extraSlots[b._spec.extraIndex] = {
                icon        = sIcon or TEX_CAT_FALLBACK,
                mode        = "sequence",
                customMacro = finalMacro,
                spells      = {},
            }
            PrintMsg(string.format("Своя панель #%d <- макрос «%s»", b._spec.extraIndex, tostring(cleanName or sid)))
        else
            db.extraSlots[b._spec.extraIndex] = {
                icon   = sIcon,
                mode   = "sequence",
                spells = { {
                    kind    = (cKind == "item") and "item" or nil,
                    itemId  = (cKind == "item") and sid or nil,
                    spellId = (cKind ~= "item") and sid or nil,
                    name    = cleanName,
                    icon    = sIcon,
                } },
            }
            PrintMsg(string.format("Своя панель #%d -> «%s»", b._spec.extraIndex, tostring(cleanName or sid)))
        end
    end
    if ClearCursor then pcall(ClearCursor) end
    if ApplySecureMacro then ApplySecureMacro() end
    if UpdateCooldownVisuals then UpdateCooldownVisuals(true) end
    return true
end

local function ClearCustomSlot(b)
    if not b or not b._spec or (not b._spec.isBuff and not b._spec.isExtra) then return end
    if InCombatLockdown and InCombatLockdown() then
        PrintMsg("Нельзя очищать слот в бою.")
        return
    end
    local db = InitDB()
    if b._spec.isBuff then
        db.buffSlots[b._spec.buffIndex] = false
        PrintMsg(string.format("Слот бафов #%d очищен (/mdmf buffreset — вернуть стандартные бафы).", b._spec.buffIndex))
    else
        db.extraSlots[b._spec.extraIndex] = nil
        PrintMsg(string.format("Слот своей панели #%d очищен.", b._spec.extraIndex))
    end
    if ApplySecureMacro then ApplySecureMacro() end
    if UpdateCooldownVisuals then UpdateCooldownVisuals(true) end
end

local builderFrame, RefreshBuilderUI, SaveExtraBuilderSlot

do
    local function GetBuiltinKey(spec)
        if not spec or spec.isExtra then return nil end
        if spec.isBuff and spec.buffIndex then
            return "buff_" .. tostring(spec.buffIndex)
        elseif spec.isStance and spec.stanceIndex then
            return "stance_" .. tostring(spec.stanceIndex)
        elseif spec.id then
            return "slot_" .. tostring(spec.id)
        end
        return nil
    end

    local function FindButtonBySlotOrKey(target)
        if type(target) == "table" and target._spec then
            return target
        end
        local num = SafeNum(target)
        if num and buttons[num] then
            return buttons[num]
        end
        if type(target) == "string" and target ~= "" then
            local low = target:lower()
            for i = 1, #buttons do
                local b = buttons[i]
                local k = GetBuiltinKey(b and b._spec)
                if k and k:lower() == low then
                    return b
                end
            end
        end
        return nil
    end

    MDM.GetBuiltinKey = GetBuiltinKey

    function MDM.IsBuiltinHidden(target)
        local db = InitDB()
        local hidden = db.hiddenBuiltins
        if type(hidden) ~= "table" or next(hidden) == nil then
            return false
        end
        if type(target) == "string" then
            return hidden[target] == true
        end
        local spec = target
        if type(target) == "table" and target._spec then
            spec = target._spec
        elseif type(target) == "number" then
            spec = SLOT_SPECS[target]
        end
        local k = GetBuiltinKey(spec)
        if not k then return false end
        return hidden[k] == true
    end

    function MDM.GetHiddenBuiltinList()
        local db = InitDB()
        local res = {}
        for i = 1, #buttons do
            local b = buttons[i]
            local sp = b and b._spec
            local k = GetBuiltinKey(sp)
            if k and db.hiddenBuiltins[k] == true then
                table.insert(res, {
                    key    = k,
                    slotId = b._slotId,
                    title  = sp.title or k,
                    hotkey = db.hotkeys[b._slotId],
                    spec   = sp,
                    button = b,
                })
            end
        end
        return res
    end

    function MDM.DeleteBuiltinButton(target)
        local b = FindButtonBySlotOrKey(target)
        if not b or not b._spec then return false end
        if b._spec.isExtra then
            ClearCustomSlot(b)
            return true
        end
        if InCombatLockdown and InCombatLockdown() then
            PrintMsg("Нельзя удалять встроенные кнопки в бою.")
            return false
        end
        local key = GetBuiltinKey(b._spec)
        if not key then return false end
        local db = InitDB()
        db.hiddenBuiltins[key] = true
        b._interruptSpecs = nil
        if b.hintGlow and b.hintGlow.Hide then b.hintGlow:Hide() end
        if ClearOverrideBindings then pcall(ClearOverrideBindings, b) end
        b:Hide()
        if b.delBtn and b.delBtn.Hide then b.delBtn:Hide() end
        if MDM._LayoutBar then MDM._LayoutBar(db.size) end
        ApplyPanelSkin()
        if MDM._ApplyHotkeyBinding then MDM._ApplyHotkeyBinding() end
        if MDM._UpdateHintGlow then MDM._UpdateHintGlow(true) end
        if MDM._RefreshSettingsUI then MDM._RefreshSettingsUI() end
        PrintMsg(string.format("Кнопка «%s» скрыта с панели. Вернуть: /mdmf restore или в Настройках.", tostring(b._spec.title or key)))
        return true
    end

    function MDM.RestoreBuiltinButtons(target)
        if InCombatLockdown and InCombatLockdown() then
            PrintMsg("Нельзя восстанавливать кнопки в бою.")
            return false
        end
        local db = InitDB()
        if target ~= nil and target ~= "" and target ~= "all" then
            local b = FindButtonBySlotOrKey(target)
            local key = (b and GetBuiltinKey(b._spec)) or (type(target) == "string" and target or nil)
            if not key or not db.hiddenBuiltins[key] then
                return false
            end
            db.hiddenBuiltins[key] = nil
            PrintMsg(string.format("Восстановлена кнопка «%s».", tostring((b and b._spec and b._spec.title) or key)))
        else
            local cnt = 0
            for _ in pairs(db.hiddenBuiltins) do cnt = cnt + 1 end
            db.hiddenBuiltins = {}
            PrintMsg("Все скрытые встроенные кнопки (" .. tostring(cnt) .. ") восстановлены.")
        end
        if MDM._LayoutBar then MDM._LayoutBar(db.size) end
        ApplyPanelSkin()
        if ApplySecureMacro then ApplySecureMacro() end
        if MDM._ApplyHotkeyBinding then MDM._ApplyHotkeyBinding() end
        if UpdateCooldownVisuals then UpdateCooldownVisuals(true) end
        if MDM._UpdateHintGlow then MDM._UpdateHintGlow(true) end
        if MDM._RefreshSettingsUI then MDM._RefreshSettingsUI() end
        return true
    end

    local function GetExportMacroName(spec)
        if not spec then return "MDM_Btn" end
        if spec.isExtra and spec.extraIndex then
            return "MDM_E" .. tostring(spec.extraIndex)
        elseif spec.isBuff and spec.buffIndex then
            return "MDM_B" .. tostring(spec.buffIndex)
        elseif spec.isStance and spec.stanceIndex then
            return "MDM_F" .. tostring(spec.stanceIndex)
        end
        return "MDM_S" .. tostring(spec.id or 0)
    end

    local function BuildExportPayloadForButton(b)
        if not b or not b._spec or b._isEmptySlot then return nil end
        local sp = b._spec
        local iconTex = (b.icon and ((b.icon.GetTexture and b.icon:GetTexture()) or b.icon._tex)) or sp.fallback or TEX_CAT_FALLBACK
        local db = InitDB()

        if sp.isBuff then
            local sid, sName, sIcon, _, isEmpty = ResolveBuffSlotInfo(sp.buffIndex)
            if isEmpty or (not sid and not sName) then return nil end
            return {
                kind    = "spell",
                spellId = sid,
                name    = sName or sid,
                icon    = sIcon or iconTex,
                macroName = GetExportMacroName(sp),
                macro   = sName and ("/cast " .. sName) or nil,
            }
        end

        if sp.isExtra then
            local entry = db.extraSlots and db.extraSlots[sp.extraIndex]
            local sid, _, sIcon, _, macro, isEmpty = ResolveExtraSlotInfo(sp.extraIndex)
            if isEmpty or not macro or macro == "" then return nil end
            local spells = type(entry) == "table" and entry.spells or nil
            local hasCustom = type(entry) == "table" and type(entry.customMacro) == "string" and entry.customMacro ~= ""
            local autoForm = type(entry) == "table" and entry.autoForm or "none"
            if not hasCustom and type(spells) == "table" and #spells == 1 and (autoForm == nil or autoForm == "none") then
                local one = spells[1]
                if one.kind == "item" and (one.itemId or sid) then
                    return { kind = "item", itemId = one.itemId or sid, name = one.name, icon = sIcon or iconTex }
                elseif one.kind ~= "mount" and one.kind ~= "slot" and (one.spellId or sid) then
                    return { kind = "spell", spellId = one.spellId or sid, name = one.name, icon = sIcon or iconTex }
                end
            end
            return {
                kind      = "macro",
                spellId   = b._firstSpell or sid,
                icon      = sIcon or iconTex,
                macroName = GetExportMacroName(sp),
                macro     = macro,
            }
        end

        -- Built-in combat slot 1..11 or stance slot 1..3
        local rawMacro = (sp.id == 1) and (b:GetAttribute("downMacro") or b._macroText or "") or (b._macroText or "")
        return {
            kind      = "macro",
            spellId   = b._firstSpell or b._cdSpell or sp.spellId,
            icon      = iconTex,
            macroName = GetExportMacroName(sp),
            macro     = rawMacro,
        }
    end

    local function BuildFitMacroText(b, rawMacro, firstSp)
        local body = (type(rawMacro) == "string") and rawMacro:gsub("\r\n", "\n"):gsub("^%s*(.-)%s*$", "%1") or ""
        if body ~= "" then
            if not body:lower():find("^#showtooltip") then
                local withShow = "#showtooltip\n" .. body
                if #withShow <= 255 then
                    body = withShow
                end
            end
            if #body <= 255 then
                return body
            end
        end
        -- Fallback for >255 byte built-in or complex macros: native proxy macro calling our SecureActionButton
        local spName = firstSp and GetSpellNameSafe(firstSp, nil, true) or nil
        local head = spName and ("#showtooltip " .. spName .. "\n") or "#showtooltip\n"
        local useDn = (GetCVarBool and GetCVarBool("ActionButtonUseKeyDown")) and " 1" or ""
        local proxy = head .. "/click " .. tostring(b._spec.name) .. " LeftButton" .. useDn
        if #proxy > 255 then
            proxy = "#showtooltip\n/click " .. tostring(b._spec.name) .. " LeftButton" .. useDn
        end
        return proxy
    end

    local function ResolveIconArgForCreateMacro(iconVal)
        if type(iconVal) == "number" then return iconVal end
        if type(iconVal) == "string" and iconVal ~= "" then
            local stripped = iconVal:gsub("^Interface\\Icons\\", ""):gsub("^Interface/Icons/", "")
            return stripped ~= "" and stripped or "INV_MISC_QUESTIONMARK"
        end
        return "INV_MISC_QUESTIONMARK"
    end

    local function EnsureAndPickupMacro(b, payload)
        local mName = payload.macroName or GetExportMacroName(b._spec)
        local finalBody = BuildFitMacroText(b, payload.macro, payload.spellId)
        local iconArg = ResolveIconArgForCreateMacro(payload.icon)
        local mIdx = GetMacroIndexByName and SafeNum(GetMacroIndexByName(mName)) or 0
        if mIdx and mIdx > 0 then
            if EditMacro then
                pcall(EditMacro, mIdx, mName, iconArg, finalBody)
            end
        elseif CreateMacro then
            local numAcc, numChar = 0, 0
            if GetNumMacros then
                local okNM, a, c = pcall(GetNumMacros)
                if okNM then
                    numAcc = SafeNum(a) or 0
                    numChar = SafeNum(c) or 0
                end
            end
            local maxChar = SafeNum(_G.MAX_CHARACTER_MACROS) or 18
            local maxAcc  = SafeNum(_G.MAX_ACCOUNT_MACROS) or 120
            local perChar = (numChar < maxChar) and true or false
            if perChar or numAcc < maxAcc then
                local okCM, createdIdx = pcall(CreateMacro, mName, iconArg, finalBody, perChar)
                if okCM and createdIdx then
                    mIdx = SafeNum(createdIdx) or (GetMacroIndexByName and SafeNum(GetMacroIndexByName(mName))) or 0
                end
            else
                PrintMsg("Лимит игровых макросов заполнен — на панель перенесётся базовое заклинание.")
                return false
            end
        end
        if mIdx and mIdx > 0 then
            local db = InitDB()
            db.exportedMacros[b._slotId] = mName
            if PickupMacro then
                local okPM = pcall(PickupMacro, mIdx)
                if not okPM then pcall(PickupMacro, mName) end
                return true
            end
        end
        return false
    end

    function MDM.SyncExportedMacroForButton(b)
        if not b or not b._spec then return end
        if InCombatLockdown and InCombatLockdown() then return end
        local db = InitDB()
        local mName = db.exportedMacros and db.exportedMacros[b._slotId]
        if type(mName) ~= "string" or mName == "" then return end
        if not (GetMacroIndexByName and EditMacro) then return end
        local mIdx = SafeNum(GetMacroIndexByName(mName)) or 0
        if mIdx <= 0 then
            db.exportedMacros[b._slotId] = nil
            return
        end
        local payload = BuildExportPayloadForButton(b)
        if not payload or not payload.macro then return end
        local finalBody = BuildFitMacroText(b, payload.macro, payload.spellId)
        local iconArg = ResolveIconArgForCreateMacro(payload.icon)
        pcall(EditMacro, mIdx, mName, iconArg, finalBody)
    end

    local function PickupSingleSpellOrItem(payload)
        if payload.kind == "item" and payload.itemId then
            if C_Item and C_Item.PickupItem then
                pcall(C_Item.PickupItem, payload.itemId)
                return true
            elseif PickupItem then
                pcall(PickupItem, payload.itemId)
                return true
            end
        end
        local spRef = payload.spellId or payload.name
        if spRef then
            if C_Spell and C_Spell.PickupSpell then
                local ok = pcall(C_Spell.PickupSpell, spRef)
                if ok then return true end
            end
            if PickupSpell then
                local ok = pcall(PickupSpell, spRef)
                if ok then return true end
            end
        end
        return false
    end

    function MDM.StartButtonDrag(b)
        if not b or not b._spec then return false end
        if InCombatLockdown and InCombatLockdown() then
            PrintMsg("Нельзя перетаскивать кнопки в бою.")
            return false
        end
        if b._isEmptySlot then return false end
        local payload = BuildExportPayloadForButton(b)
        if not payload then return false end

        MDM._activeDragBtn = b
        MDM._activeDragPayload = payload
        MDM._activeDragAt = (GetTime and SafeNum(GetTime())) or 0

        if payload.kind == "spell" or payload.kind == "item" then
            if PickupSingleSpellOrItem(payload) then
                return true
            end
        end
        if payload.kind == "macro" or payload.macro then
            if EnsureAndPickupMacro(b, payload) then
                return true
            end
            if PickupSingleSpellOrItem(payload) then
                return true
            end
        end
        MDM._activeDragBtn = nil
        MDM._activeDragPayload = nil
        return false
    end

    function MDM.HandleInternalSlotDrop(dstBtn)
        if not dstBtn or not dstBtn._spec then return false end
        local srcBtn = MDM._activeDragBtn
        if srcBtn then
            MDM._activeDragBtn = nil
            local payload = MDM._activeDragPayload
            MDM._activeDragPayload = nil

            if srcBtn == dstBtn then
                if ClearCursor then pcall(ClearCursor) end
                return true
            end
            if InCombatLockdown and InCombatLockdown() then
                PrintMsg("Нельзя менять слоты на панели в бою.")
                return true
            end

            local db = InitDB()
            local sSpec = srcBtn._spec
            local dSpec = dstBtn._spec

            if sSpec.isExtra and dSpec.isExtra then
                local tmp = db.extraSlots[sSpec.extraIndex]
                db.extraSlots[sSpec.extraIndex] = db.extraSlots[dSpec.extraIndex]
                db.extraSlots[dSpec.extraIndex] = tmp
                PrintMsg(string.format("Слоты своей панели #%d <-> #%d поменяны местами.", sSpec.extraIndex, dSpec.extraIndex))
            elseif dSpec.isExtra then
                local rawMacro = payload and payload.macro or srcBtn._macroText
                local iconTex = (payload and payload.icon) or (srcBtn.icon and srcBtn.icon._tex) or sSpec.fallback or TEX_CAT_FALLBACK
                if (not rawMacro or rawMacro == "") and (srcBtn._firstSpell or srcBtn._cdSpell) then
                    local spN = GetSpellNameSafe(srcBtn._firstSpell or srcBtn._cdSpell, nil, true)
                    if spN then rawMacro = "/cast " .. spN end
                end
                if rawMacro and rawMacro ~= "" then
                    db.extraSlots[dSpec.extraIndex] = {
                        icon        = iconTex,
                        mode        = "sequence",
                        customMacro = rawMacro,
                        spells      = {},
                    }
                    PrintMsg(string.format("Кнопка «%s» скопирована на свою панель #%d.", tostring(sSpec.title or sSpec.id), dSpec.extraIndex))
                end
            elseif dSpec.isBuff then
                local spId = (payload and payload.spellId) or srcBtn._cdSpell or srcBtn._firstSpell
                local spName = spId and GetSpellNameSafe(spId, nil, true) or (payload and payload.name)
                if spId or spName then
                    local hid, hName, hIcon = ResolveHighestSpell(spId, spName)
                    db.buffSlots[dSpec.buffIndex] = {
                        spellId = hid or spId,
                        name    = hName or spName,
                        icon    = hIcon or (payload and payload.icon),
                    }
                    PrintMsg(string.format("Слот бафов #%d -> «%s»", dSpec.buffIndex, tostring(hName or spName or spId)))
                end
            else
                if ClearCursor then pcall(ClearCursor) end
                return false
            end

            if ClearCursor then pcall(ClearCursor) end
            if ApplySecureMacro then ApplySecureMacro() end
            if UpdateCooldownVisuals then UpdateCooldownVisuals(true) end
            if RefreshBuilderUI and builderFrame and builderFrame._selectedExtra == dSpec.extraIndex then
                if MDM.LoadBuilderDraftForSlot then MDM.LoadBuilderDraftForSlot(dSpec.extraIndex) end
                RefreshBuilderUI()
            end
            TriggerButtonFlash(dstBtn)
            return true
        end

        return AssignCustomSlotFromCursor(dstBtn)
    end
end

local function CreateBarSlotButton(spec, index)
    local baseTpl = (spec.id == 1)
        and "SecureActionButtonTemplate,SecureHandlerBaseTemplate"
        or "SecureActionButtonTemplate"
    local bTemplate = BACKDROP_TEMPLATE
        and (baseTpl .. "," .. BACKDROP_TEMPLATE)
        or baseTpl
    local b = CreateFrame("Button", spec.name, bar, bTemplate)
    b._slotId = spec.id
    b._spec = spec
    b:SetSize(DEFAULT_DB.size, DEFAULT_DB.size)
    b:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", BAR_PAD + (index - 1) * (DEFAULT_DB.size + BAR_GAP), BAR_PAD)
    if b.SetFrameLevel and bar.GetFrameLevel then
        b:SetFrameLevel((bar:GetFrameLevel() or 1) + 5)
    end
    b:SetMovable(false)
    b:EnableMouse(true)
    b:RegisterForClicks("AnyDown", "AnyUp")
    b:RegisterForDrag("LeftButton")

    if b.SetBackdrop then
        b:SetBackdrop({
            bgFile   = TEX_WHITE,
            edgeFile = TEX_WHITE,
            tile = false, edgeSize = 1,
            insets = { left = 1, right = 1, top = 1, bottom = 1 },
        })
        b:SetBackdropColor(0.031, 0.039, 0.063, 0.96)
        b:SetBackdropBorderColor(spec.borderR, spec.borderG, spec.borderB, 0.86)
    end

    local icon = b:CreateTexture(nil, "ARTWORK")
    icon:SetPoint("TOPLEFT", 2, -2)
    icon:SetPoint("BOTTOMRIGHT", -2, 2)
    icon:SetTexture(GetSpellIconSafe(spec.spellId, spec.fallback))
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    b.icon = icon

    local oomShade = b:CreateTexture(nil, "ARTWORK", nil, 2)
    oomShade:SetPoint("TOPLEFT", 2, -2)
    oomShade:SetPoint("BOTTOMRIGHT", -2, 2)
    if oomShade.SetColorTexture then
        oomShade:SetColorTexture(0.02, 0.04, 0.14, 0.56)
    else
        oomShade:SetTexture(TEX_WHITE)
        if oomShade.SetVertexColor then oomShade:SetVertexColor(0.02, 0.04, 0.14, 0.56) end
    end
    oomShade:Hide()
    b.oomShade = oomShade

    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetPoint("TOPLEFT", 3, -3)
    hl:SetPoint("BOTTOMRIGHT", -3, 3)
    if hl.SetColorTexture then
        hl:SetColorTexture(1.0, 0.85, 0.40, 0.22)
    else
        hl:SetTexture(TEX_WHITE)
        if hl.SetVertexColor then hl:SetVertexColor(1.0, 0.85, 0.40, 0.22) end
    end
    if hl.SetBlendMode then hl:SetBlendMode("ADD") end

    local flash = b:CreateTexture(nil, "OVERLAY")
    flash:SetPoint("TOPLEFT", 2, -2)
    flash:SetPoint("BOTTOMRIGHT", -2, 2)
    if flash.SetColorTexture then
        flash:SetColorTexture(1.0, 0.94, 0.60, 0.85)
    else
        flash:SetTexture(TEX_WHITE)
        if flash.SetVertexColor then flash:SetVertexColor(1.0, 0.94, 0.60, 0.85) end
    end
    if flash.SetBlendMode then flash:SetBlendMode("ADD") end
    flash:Hide()
    b.pressFlash = flash

    if flash.CreateAnimationGroup then
        local okAg, ag = pcall(flash.CreateAnimationGroup, flash)
        if okAg and ag then
            local okAl, al = pcall(ag.CreateAnimation, ag, "Alpha")
            if okAl and al then
                if al.SetFromAlpha then al:SetFromAlpha(0.85) end
                if al.SetToAlpha then al:SetToAlpha(0) end
                if al.SetDuration then al:SetDuration(0.20) end
                if al.SetSmoothing then al:SetSmoothing("OUT") end
            end
            ag:SetScript("OnFinished", function()
                RestoreButtonVisual(b)
            end)
            b.pressAnimGroup = ag
        end
    end

    local cd = CreateFrame("Cooldown", spec.name .. "Cooldown", b, "CooldownFrameTemplate")
    cd:SetPoint("TOPLEFT", 3, -3)
    cd:SetPoint("BOTTOMRIGHT", -3, 3)
    if cd.EnableMouse then cd:EnableMouse(false) end
    b.cooldown = cd

    local hintGlow = CreateFrame("Frame", spec.name .. "HintGlow", b, BACKDROP_TEMPLATE)
    hintGlow:SetPoint("TOPLEFT", b, "TOPLEFT", -3, 3)
    hintGlow:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 3, -3)
    if hintGlow.SetFrameLevel and b.GetFrameLevel then
        hintGlow:SetFrameLevel(b:GetFrameLevel() + 4)
    end
    if hintGlow.EnableMouse then hintGlow:EnableMouse(false) end
    if hintGlow.SetBackdrop then
        hintGlow:SetBackdrop({
            bgFile   = TEX_WHITE,
            edgeFile = TEX_WHITE,
            tile = false, edgeSize = 3,
            insets = { left = 3, right = 3, top = 3, bottom = 3 },
        })
        hintGlow:SetBackdropColor(0.06, 0.05, 0.08, 0.96)
        hintGlow:SetBackdropBorderColor(1.0, 0.90, 0.22, 1.0)
    end
    local popIcon = hintGlow:CreateTexture(nil, "ARTWORK")
    popIcon:SetPoint("TOPLEFT", 3, -3)
    popIcon:SetPoint("BOTTOMRIGHT", -3, 3)
    popIcon:SetTexture(GetSpellIconSafe(spec.spellId, spec.fallback))
    popIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    hintGlow.popIcon = popIcon

    local popShine = hintGlow:CreateTexture(nil, "OVERLAY")
    popShine:SetPoint("TOPLEFT", 3, -3)
    popShine:SetPoint("BOTTOMRIGHT", -3, 3)
    if popShine.SetColorTexture then
        popShine:SetColorTexture(1.0, 0.92, 0.45, 0.22)
    else
        popShine:SetTexture(TEX_WHITE)
        if popShine.SetVertexColor then popShine:SetVertexColor(1.0, 0.92, 0.45, 0.22) end
    end
    if popShine.SetBlendMode then popShine:SetBlendMode("ADD") end
    hintGlow.popShine = popShine

    local popHk = hintGlow:CreateFontString(nil, "OVERLAY")
    ApplyBarFiraFont(popHk, 10, "bold")
    popHk:SetPoint("TOPRIGHT", hintGlow, "TOPRIGHT", -4, -3)
    popHk:SetJustifyH("RIGHT")
    if popHk.SetTextColor then popHk:SetTextColor(1.0, 0.94, 0.65, 1.0) end
    hintGlow.popHotkey = popHk

    if spec.badge then
        local popBdg = hintGlow:CreateFontString(nil, "OVERLAY")
        ApplyBarFiraFont(popBdg, 9, "bold")
        popBdg:SetPoint("BOTTOMLEFT", hintGlow, "BOTTOMLEFT", 4, 3)
        if popBdg.SetTextColor then popBdg:SetTextColor(0.45, 0.92, 1.0, 1.0) end
        popBdg:SetText(spec.badge)
        hintGlow.popBadge = popBdg
    end

    hintGlow:Hide()
    b.hintGlow = hintGlow

    if spec.id == 1 then
        local glow = b:CreateTexture(nil, "OVERLAY")
        glow:SetPoint("TOPLEFT", 1, -1)
        glow:SetPoint("BOTTOMRIGHT", -1, 1)
        if glow.SetColorTexture then
            glow:SetColorTexture(0.45, 0.20, 0.85, 0.25)
        else
            glow:SetTexture(TEX_WHITE)
            if glow.SetVertexColor then glow:SetVertexColor(0.45, 0.20, 0.85, 0.25) end
        end
        glow:Hide()
        b.stealthGlow = glow
    end

    if spec.badge then
        local bdg = b:CreateFontString(nil, "OVERLAY")
        ApplyBarFiraFont(bdg, 9, "bold")
        bdg:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 3, 2)
        if bdg.SetTextColor then bdg:SetTextColor(0.45, 0.92, 1.0, 1.0) end
        bdg:SetText(spec.badge)
        b.badge = bdg
    end

    local hk = b:CreateFontString(nil, "OVERLAY")
    ApplyBarFiraFont(hk, 9.5, "bold")
    hk:SetPoint("TOPRIGHT", b, "TOPRIGHT", -3, -2)
    hk:SetJustifyH("RIGHT")
    if hk.SetTextColor then hk:SetTextColor(1.0, 0.92, 0.65, 1.0) end
    b.hotkey = hk

    if not spec.isExtra then
        local delB = CreateFrame("Button", nil, b, BACKDROP_TEMPLATE)
        delB:SetSize(13, 13)
        delB:SetPoint("TOPLEFT", b, "TOPLEFT", 1, -1)
        if delB.SetFrameLevel and b.GetFrameLevel then
            delB:SetFrameLevel((b:GetFrameLevel() or 5) + 4)
        end
        if delB.SetBackdrop then
            delB:SetBackdrop({
                bgFile   = TEX_WHITE,
                edgeFile = TEX_WHITE,
                tile = false, edgeSize = 1,
                insets = { left = 0, right = 0, top = 0, bottom = 0 },
            })
            delB:SetBackdropColor(0.55, 0.12, 0.16, 0.92)
            delB:SetBackdropBorderColor(0.95, 0.45, 0.50, 0.95)
        end
        local delTxt = delB:CreateFontString(nil, "OVERLAY")
        ApplyBarFiraFont(delTxt, 9, "bold")
        delTxt:SetPoint("CENTER", 0, 1)
        if delTxt.SetTextColor then delTxt:SetTextColor(1.0, 0.92, 0.92, 1.0) end
        delTxt:SetText("x")
        delB:SetScript("OnClick", function()
            if MDM.DeleteBuiltinButton then MDM.DeleteBuiltinButton(b) end
        end)
        delB:SetScript("OnEnter", function(self)
            if GameTooltip then
                GameTooltip:SetOwner(self, "ANCHOR_TOP")
                GameTooltip:AddLine("Удалить / скрыть кнопку", 1.0, 0.42, 0.46)
                GameTooltip:AddLine("Вернуть: /mdmf restore или в Настройках", 0.85, 0.88, 0.95, true)
                GameTooltip:Show()
            end
        end)
        delB:SetScript("OnLeave", function()
            if GameTooltip then GameTooltip:Hide() end
        end)
        delB:Hide()
        b.delBtn = delB
    end

    b:SetScript("PostClick", function(self, mouseBtn, down)
        if mouseBtn ~= "RightButton" then
            TriggerButtonFlash(self)
            local db = InitDB()
            if db.debug and self._slotId == 1 then
                local fIdx = GetShapeshiftForm and GetShapeshiftForm() or "?"
                local cIdx = GetCatFormIndex()
                local stl = IsStealthed and (IsStealthed() and "yes" or "no") or "?"
                PrintMsg(string.format("[debug] Slot1 down=%s form=%s (catIdx=%s) stealth=%s", tostring(down), tostring(fIdx), tostring(cIdx), tostring(stl)))
            end
        end
    end)

    b:SetScript("OnMouseUp", function(self, mouseBtn)
        if mouseBtn == "RightButton" then
            if bar._dragging then
                EndBarDrag()
                return
            end
            local shiftDown = IsShiftKeyDown and SafeBool(IsShiftKeyDown()) == true
            local altDown = IsAltKeyDown and SafeBool(IsAltKeyDown()) == true
            if altDown then
                if self._spec.isExtra then
                    ClearCustomSlot(self)
                elseif MDM.DeleteBuiltinButton then
                    MDM.DeleteBuiltinButton(self)
                end
                return
            end
            if shiftDown then
                if self._spec.isExtra then
                    ClearCustomSlot(self)
                elseif self._spec.isBuff then
                    local db = InitDB()
                    if db.buffSlots[self._spec.buffIndex] ~= nil then
                        ClearCustomSlot(self)
                    elseif MDM.DeleteBuiltinButton then
                        MDM.DeleteBuiltinButton(self)
                    end
                elseif MDM.DeleteBuiltinButton then
                    MDM.DeleteBuiltinButton(self)
                end
                return
            end
            OpenBindModal(self._slotId)
        elseif mouseBtn == "LeftButton" and MDM._activeDragBtn and MDM._activeDragBtn ~= self then
            if MDM.HandleInternalSlotDrop then
                MDM.HandleInternalSlotDrop(self)
            end
        end
    end)

    b:SetScript("OnReceiveDrag", function(self)
        if MDM.HandleInternalSlotDrop then
            MDM.HandleInternalSlotDrop(self)
        end
    end)

    if spec.isBuff or spec.isExtra then
        b:SetScript("OnMouseDown", function(self, mouseBtn)
            if mouseBtn == "LeftButton" and GetCursorInfo then
                local okC, ctype = pcall(GetCursorInfo)
                if okC and (ctype == "spell" or ctype == "item" or ctype == "macro") then
                    if MDM.HandleInternalSlotDrop then
                        MDM.HandleInternalSlotDrop(self)
                    else
                        AssignCustomSlotFromCursor(self)
                    end
                end
            end
        end)
    end

    b:SetScript("OnDragStart", function(self)
        local db = InitDB()
        local ctrlDown = IsControlKeyDown and SafeBool(IsControlKeyDown()) == true
        if ctrlDown and not db.locked then
            if BeginBarDrag() then
                self._dragging = true
            end
            return
        end
        if MDM.StartButtonDrag and MDM.StartButtonDrag(self) then
            return
        end
        if BeginBarDrag() then
            self._dragging = true
        end
    end)

    b:SetScript("OnDragStop", function(self)
        self._dragging = false
        EndBarDrag()
    end)

    b:SetScript("OnEnter", function(self)
        if not GameTooltip then return end
        local db = InitDB()
        local sp = self._spec
        local bound = db.hotkeys[self._slotId]
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        if sp.isBuff then
            local _, sName, _, dispTitle, isEmpty = ResolveBuffSlotInfo(sp.buffIndex)
            GameTooltip:AddLine("|cffff7d0aMy Druid Macro Forever|r — " .. tostring(dispTitle or sp.title))
            if isEmpty then
                GameTooltip:AddLine("Пустой слот: перетащите сюда заклинание из книги (P).", 0.92, 0.92, 0.92, true)
            else
                GameTooltip:AddLine("ЛКМ / клавиша: /cast " .. tostring(sName), 0.95, 0.95, 0.95, true)
            end
            GameTooltip:AddLine("Перетащите кнопку ЛКМ на любую панель (Blizzard / Bartender4).", 0.55, 0.92, 0.65, true)
            GameTooltip:AddLine("ПКМ: клавиша (" .. (type(bound) == "string" and bound ~= "" and bound or "нет") .. ") | Shift/Alt+ПКМ: очистить / скрыть", 0.55, 0.85, 1.0, true)
        elseif sp.isExtra then
            local _, namesList, _, dispTitle, macro, isEmpty = ResolveExtraSlotInfo(sp.extraIndex)
            GameTooltip:AddLine("|cffff7d0aMy Druid Macro Forever|r — " .. tostring(dispTitle or sp.title))
            if isEmpty then
                GameTooltip:AddLine("Пустой слот: перетащите заклинание из книги (P), макрос или кнопку с панели.", 0.92, 0.92, 0.92, true)
            else
                GameTooltip:AddLine("Скиллы: " .. table.concat(namesList, " -> "), 0.95, 0.95, 0.95, true)
                GameTooltip:AddLine(macro, 0.72, 0.86, 0.96, true)
                GameTooltip:AddLine("ЛКМ-драг: перенести на любую панель (Blizzard / Bartender4 / слот)", 0.55, 0.92, 0.65, true)
            end
            GameTooltip:AddLine("ПКМ: клавиша (" .. (type(bound) == "string" and bound ~= "" and bound or "нет") .. ") | Shift+ПКМ: очистить", 0.55, 0.85, 1.0, true)
        else
            GameTooltip:AddLine("|cffff7d0aMy Druid Macro Forever|r — " .. tostring(sp.title or ""))
            GameTooltip:AddLine(tostring(sp.desc or ""), 0.95, 0.95, 0.95, true)
            GameTooltip:AddLine(tostring(sp.dpsTip or ""), 0.55, 0.92, 0.65, true)
            GameTooltip:AddLine("ЛКМ-драг: перенести на любую панель (Blizzard / Bartender4 / своя)", 0.55, 0.92, 0.65, true)
            GameTooltip:AddLine("ПКМ: клавиша (" .. (type(bound) == "string" and bound ~= "" and bound or "нет") .. ") | Shift/Alt+ПКМ: удалить кнопку", 0.55, 0.85, 1.0, true)
        end
        if db.locked then
            GameTooltip:AddLine("Панель закреплена (/mdmf unlock для перемещения рамки)", 0.65, 0.65, 0.72)
        else
            GameTooltip:AddLine("Панель свободна: перетащите за фон/рамку (или Ctrl+ЛКМ)", 0.75, 0.75, 0.82)
        end
        GameTooltip:Show()
    end)

    b:SetScript("OnLeave", function()
        if GameTooltip then GameTooltip:Hide() end
    end)

    return b
end

for idx = 1, #SLOT_SPECS do
    local created = CreateBarSlotButton(SLOT_SPECS[idx], idx)
    buttons[idx] = created
    if SLOT_SPECS[idx].isExtra and SLOT_SPECS[idx].extraIndex then
        extraButtons[SLOT_SPECS[idx].extraIndex] = created
    end
end
local btn = buttons[1]

local function BuildCatStealthMacros()
    local catName = GetSpellNameSafe(CAT_FORM_SPELL_ID, "Облик кошки")
    local prowlName = GetSpellNameSafe(PROWL_SPELL_ID, "Крадущийся зверь")
    local catIdx = GetCatFormIndex() or 3
    local downMacro = string.format(
        "/cancelform [noform:%d,form,nostealth]\n/cast [noform:%d,nostealth] %s\n/cast [nostealth] %s",
        catIdx, catIdx, catName, prowlName
    )
    local upMacro = string.format(
        "/cast [nostealth] %s",
        prowlName
    )
    return downMacro, upMacro
end

local function ResolveKnownFromList(idList, dynEntry, fallbackName)
    if dynEntry and dynEntry.name then
        return dynEntry.id, dynEntry.name
    end
    if type(idList) == "table" then
        for i = 1, #idList do
            local sid = idList[i]
            if IsSpellKnownSafe(sid) then
                return sid, GetSpellNameSafe(sid, fallbackName, false)
            end
        end
    elseif idList and IsSpellKnownSafe(idList) then
        return idList, GetSpellNameSafe(idList, fallbackName, false)
    end
    return nil, nil
end

local function BuildDPSMacros()
    local catName  = GetSpellNameSafe(CAT_FORM_SPELL_ID, "Облик кошки")
    local catIdx   = GetCatFormIndex() or 3
    local catCond  = string.format("[noform:%d]", catIdx)
    local catStealthCond = string.format("[noform:%d,nostealth]", catIdx)
    local inCatCond = string.format("[form:%d]", catIdx)

    local clawName   = GetSpellNameSafe(CLAW_SPELL_ID, "Цапнуть")
    local rakeKnown  = IsSpellKnownSafe(RAKE_SPELL_ID)
    local rakeName   = rakeKnown and GetSpellNameSafe(RAKE_SPELL_ID, "Глубокая рана") or clawName
    local ravageKnown = IsSpellKnownSafe(RAVAGE_SPELL_ID)
    local pounceKnown = IsSpellKnownSafe(POUNCE_SPELL_ID)
    local ravageName = ravageKnown and GetSpellNameSafe(RAVAGE_SPELL_ID, "Накинуться") or nil
    local pounceName = pounceKnown and GetSpellNameSafe(POUNCE_SPELL_ID, "Наскок") or nil

    -- Slot 2: Opener (PvE max burst Ravage from behind + seamless Pounce fallback in front; Rake out of stealth)
    local opLines = { string.format("/cast %s %s", catCond, catName) }
    if ravageName and pounceName then
        opLines[#opLines + 1] = string.format("/cast [form:%d,stealth] %s", catIdx, ravageName)
        opLines[#opLines + 1] = string.format("/cast [form:%d,stealth] %s", catIdx, pounceName)
        opLines[#opLines + 1] = string.format("/cast [form:%d,nostealth] %s", catIdx, rakeName)
    else
        local stealthHit = ravageName or pounceName or rakeName
        opLines[#opLines + 1] = string.format("/cast [form:%d,stealth] %s; %s %s", catIdx, stealthHit, inCatCond, rakeName)
    end
    opLines[#opLines + 1] = string.format("/startattack [form:%d,nostealth]", catIdx)
    local openerMacro = table.concat(opLines, "\n")

    -- Detect WoW Forever 1.60.1 Shifting Power (+40 Energy)
    local shiftSid, shiftName = ResolveKnownFromList(SHIFTING_POWER_ID, foreverSpells.shiftingPower, "Смена облика")

    -- Slot 3: Burst (Auto Cat -> Shifting Power / Tiger's Fury / Berserk + Gloves 10 + Trinkets 13/14 + /startattack)
    local burstLines = { string.format("/cast %s %s", catStealthCond, catName) }
    if IsSpellKnownSafe(TIGERS_FURY_SPELL_ID) then
        burstLines[#burstLines + 1] = "/cast " .. inCatCond .. " " .. GetSpellNameSafe(TIGERS_FURY_SPELL_ID, "Тигриное неистовство")
    end
    if IsSpellKnownSafe(BERSERK_SPELL_ID) then
        burstLines[#burstLines + 1] = "/cast " .. inCatCond .. " " .. GetSpellNameSafe(BERSERK_SPELL_ID, "Берсерк")
    end
    if shiftName then
        burstLines[#burstLines + 1] = string.format("/cast [form:%d,nostealth] %s", catIdx, shiftName)
    end
    burstLines[#burstLines + 1] = "/use " .. inCatCond .. " 10"
    burstLines[#burstLines + 1] = "/use " .. inCatCond .. " 13"
    burstLines[#burstLines + 1] = "/use " .. inCatCond .. " 14"
    burstLines[#burstLines + 1] = string.format("/startattack [form:%d,nostealth]", catIdx)
    local burstMacro = table.concat(burstLines, "\n")

    -- Slot 4: Energy Injection (Forever 1.60.1 Shifting Power +40E in Cat Form, else Classic !Cat powershift)
    local powershiftMacro
    if shiftName then
        powershiftMacro = string.format(
            "/cast [noform:%d,nostealth] %s\n/cast [form:%d,nostealth] %s\n/startattack [form:%d,nostealth]",
            catIdx, catName, catIdx, shiftName, catIdx
        )
    else
        powershiftMacro = string.format(
            "/cast [nostealth] !%s\n/startattack [form:%d,nostealth]",
            catName, catIdx
        )
    end

    -- Slot 5: Pure Faerie Fire armor debuff & pull (never wastes CP/energy into blind Bite!)
    local biteKnown = IsSpellKnownSafe(FEROCIOUS_BITE_ID)
    local biteName = biteKnown and GetSpellNameSafe(FEROCIOUS_BITE_ID, "Свирепый укус") or clawName
    local ripKnown  = IsSpellKnownSafe(RIP_SPELL_ID)
    local ripName  = ripKnown and GetSpellNameSafe(RIP_SPELL_ID, "Разорвать") or biteName
    local faerieMacro
    if IsSpellKnownSafe(FAERIE_FERAL_SPELL_ID) then
        local ffFeralName = GetSpellNameSafe(FAERIE_FERAL_SPELL_ID, "Волшебный огонь (зверь)", true)
        faerieMacro = string.format(
            "/cast %s %s\n/cast %s %s\n/startattack [form:%d,nostealth]",
            catCond, catName, inCatCond, ffFeralName, catIdx
        )
    elseif IsSpellKnownSafe(FAERIE_SPELL_ID) then
        local ffName = GetSpellNameSafe(FAERIE_SPELL_ID, "Волшебный огонь")
        faerieMacro = string.format("/cast %s\n/startattack [form:%d,nostealth]", ffName, catIdx)
    else
        faerieMacro = string.format(
            "/cast %s %s\n/cast %s %s\n/startattack [form:%d,nostealth]",
            catCond, catName, inCatCond, clawName, catIdx
        )
    end

    -- Slot 6: Main DPS Builder Rotation ((Primal Bite / Mangle) -> Rake bleed -> 4x Shred)
    local shredKnown = IsSpellKnownSafe(SHRED_SPELL_ID)
    local shredName  = shredKnown and GetSpellNameSafe(SHRED_SPELL_ID, "Полоснуть") or clawName
    local pbSid, pbName = ResolveKnownFromList(PRIMAL_BITE_IDS, foreverSpells.primalBite, "Primal Bite")
    local catMangleName = pbName or (IsSpellKnownSafe(MANGLE_CAT_SPELL_ID) and GetSpellNameSafe(MANGLE_CAT_SPELL_ID, "Увечье (кошка)", true) or nil)
    local s6Steps = {}
    if catMangleName then
        s6Steps[#s6Steps + 1] = catMangleName
    end
    if rakeKnown and rakeName ~= catMangleName then
        s6Steps[#s6Steps + 1] = rakeName
    end
    for _ = 1, 4 do
        s6Steps[#s6Steps + 1] = shredName
    end
    local shredMacro = string.format(
        "/cast %s %s\n/castsequence %s reset=target/12 %s\n/startattack [form:%d,nostealth]",
        catCond, catName, inCatCond, table.concat(s6Steps, ", "), catIdx
    )

    -- Slot 7: Clean Finishers without duplicate Rip ((Savage Roar if known) -> Rip -> Ferocious Bite)
    local finSteps = {}
    if IsSpellKnownSafe(SAVAGE_ROAR_SPELL_ID) then
        finSteps[#finSteps + 1] = GetSpellNameSafe(SAVAGE_ROAR_SPELL_ID, "Дикий рев")
    end
    if ripKnown then
        finSteps[#finSteps + 1] = ripName
    end
    if biteKnown and biteName ~= ripName then
        finSteps[#finSteps + 1] = biteName
    end
    if #finSteps == 0 then finSteps[1] = clawName end
    local finisherMacro
    if #finSteps == 1 then
        finisherMacro = string.format(
            "/cast %s %s\n/cast %s %s\n/startattack [form:%d,nostealth]",
            catCond, catName, inCatCond, finSteps[1], catIdx
        )
    else
        finisherMacro = string.format(
            "/cast %s %s\n/castsequence %s reset=target/16 %s\n/startattack [form:%d,nostealth]",
            catCond, catName, inCatCond, table.concat(finSteps, ", "), catIdx
        )
    end

    -- Slot 8 (миша): Bear Form + Bear Feral Charge (at range) or Bash stun (in melee)
    local bearName = IsSpellKnownSafe(DIRE_BEAR_SPELL_ID) and GetSpellNameSafe(DIRE_BEAR_SPELL_ID, "Облик лютого медведя")
        or GetSpellNameSafe(BEAR_FORM_SPELL_ID, "Облик медведя")
    local bearIdx  = GetBearFormIndex() or 1
    local bearCond = string.format("[noform:%d]", bearIdx)
    local inBearCond = string.format("[form:%d]", bearIdx)
    local dashName = IsSpellKnownSafe(DASH_SPELL_ID) and GetSpellNameSafe(DASH_SPELL_ID, "Порыв") or clawName
    local _, foreverChargeName = ResolveKnownFromList({ FERAL_CHARGE_FOREVER_ID, FERAL_CHARGE_BEAR_ID, FERAL_CHARGE_CAT_ID }, foreverSpells.feralCharge, "Звериная атака")
    local bearChargeName = foreverChargeName or dashName
    local bashName = IsSpellKnownSafe(BASH_SPELL_ID) and GetSpellNameSafe(BASH_SPELL_ID, "Оглушить")
        or (IsSpellKnownSafe(MAIM_SPELL_ID) and GetSpellNameSafe(MAIM_SPELL_ID, "Калечение") or (pounceName or rakeName))
    local chargeMacro = string.format(
        "/cast %s %s\n/cast %s %s\n/cast %s %s\n/startattack [form:%d,nostealth]",
        bearCond, bearName, inBearCond, bearChargeName, inBearCond, bashName, bearIdx
    )

    -- Bear Combat Spell Names (supports Forever 1.60.1 Primal Bite / Lacerate + fallback to Swipe instead of Cat Claw!)
    local swipeName    = IsSpellKnownSafe(SWIPE_SPELL_ID) and GetSpellNameSafe(SWIPE_SPELL_ID, "Размах") or nil
    local maulName     = IsSpellKnownSafe(MAUL_SPELL_ID) and GetSpellNameSafe(MAUL_SPELL_ID, "Трепка") or (swipeName or bearName)
    local bearMangleName = pbName or (IsSpellKnownSafe(MANGLE_BEAR_SPELL_ID) and GetSpellNameSafe(MANGLE_BEAR_SPELL_ID, "Увечье (медведь)", true) or nil)
    local _, lacerateName = ResolveKnownFromList(LACERATE_FOREVER_IDS, foreverSpells.lacerate, "Растерзать")
    local enrageName   = IsSpellKnownSafe(ENRAGE_SPELL_ID) and GetSpellNameSafe(ENRAGE_SPELL_ID, "Исступление") or nil
    local demoRoarName = IsSpellKnownSafe(DEMO_ROAR_SPELL_ID) and GetSpellNameSafe(DEMO_ROAR_SPELL_ID, "Устрашающий рев") or (swipeName or maulName)

    -- Slot 9 (миша): Solo Bear - Primal Bite/Mangle -> 2x Lacerate -> Swipe + Maul (no broken Cat Claw!)
    local b9Steps = {}
    if bearMangleName then b9Steps[#b9Steps + 1] = bearMangleName end
    if lacerateName then
        b9Steps[#b9Steps + 1] = lacerateName
        b9Steps[#b9Steps + 1] = lacerateName
    end
    if swipeName and swipeName ~= bearMangleName then
        b9Steps[#b9Steps + 1] = swipeName
    end
    local bearMangleMacro
    if #b9Steps >= 2 then
        bearMangleMacro = string.format(
            "/cast %s %s\n/castsequence %s reset=target/9 %s\n/cast %s %s\n/startattack %s",
            bearCond, bearName, inBearCond, table.concat(b9Steps, ", "), inBearCond, maulName, inBearCond
        )
    elseif #b9Steps == 1 then
        bearMangleMacro = string.format(
            "/cast %s %s\n/cast %s %s\n/cast %s %s\n/startattack %s",
            bearCond, bearName, inBearCond, b9Steps[1], inBearCond, maulName, inBearCond
        )
    else
        bearMangleMacro = string.format(
            "/cast %s %s\n/cast %s %s\n/startattack %s",
            bearCond, bearName, inBearCond, maulName, inBearCond
        )
    end

    -- Slot 10 (миша): AoE Bear - Demo Roar -> 6x Swipe + Maul (no wasted Demo Roar every 4.5s)
    local aoeSwipe = swipeName or maulName
    local bearSwipeMacro = string.format(
        "/cast %s %s\n/castsequence %s reset=combat/25 %s, %s, %s, %s, %s, %s, %s\n/cast %s %s\n/startattack %s",
        bearCond, bearName, inBearCond, demoRoarName, aoeSwipe, aoeSwipe, aoeSwipe, aoeSwipe, aoeSwipe, aoeSwipe, inBearCond, maulName, inBearCond
    )

    -- Slot 11 (миша): Bear Rage + Saves + Shifting Power + Trinkets/Gloves (WITHOUT accidental Growl taunt!)
    local b11Lines = { string.format("/cast %s %s", bearCond, bearName) }
    if enrageName then
        b11Lines[#b11Lines + 1] = string.format("/cast %s %s", inBearCond, enrageName)
    end
    if IsSpellKnownSafe(BARKSKIN_SPELL_ID) then
        b11Lines[#b11Lines + 1] = "/cast " .. GetSpellNameSafe(BARKSKIN_SPELL_ID, "Дубовая кожа")
    end
    if IsSpellKnownSafe(SURVIVAL_INSTINCTS_ID) then
        b11Lines[#b11Lines + 1] = "/cast " .. GetSpellNameSafe(SURVIVAL_INSTINCTS_ID, "Инстинкты выживания")
    end
    if IsSpellKnownSafe(FRENZIED_REGEN_ID) then
        b11Lines[#b11Lines + 1] = string.format("/cast %s %s", inBearCond, GetSpellNameSafe(FRENZIED_REGEN_ID, "Неистовое восстановление"))
    end
    if IsSpellKnownSafe(BERSERK_SPELL_ID) then
        b11Lines[#b11Lines + 1] = string.format("/cast %s %s", inBearCond, GetSpellNameSafe(BERSERK_SPELL_ID, "Берсерк"))
    end
    if shiftName then
        b11Lines[#b11Lines + 1] = string.format("/cast %s %s", inBearCond, shiftName)
    end
    b11Lines[#b11Lines + 1] = string.format("/use %s 10", inBearCond)
    b11Lines[#b11Lines + 1] = string.format("/use %s 13", inBearCond)
    b11Lines[#b11Lines + 1] = string.format("/use %s 14", inBearCond)
    b11Lines[#b11Lines + 1] = string.format("/startattack %s", inBearCond)
    local bearTankMacro = table.concat(b11Lines, "\n")

    local dynamicMeta = {
        shiftSid = shiftSid,
        primalBiteSid = pbSid,
        cdSpells = {
            [2]  = ResolveHighestSpell(ravageKnown and RAVAGE_SPELL_ID or (pounceKnown and POUNCE_SPELL_ID or RAKE_SPELL_ID)),
            [3]  = ResolveHighestSpell(shiftSid or (IsSpellKnownSafe(TIGERS_FURY_SPELL_ID) and TIGERS_FURY_SPELL_ID or BERSERK_SPELL_ID)),
            [4]  = ResolveHighestSpell(shiftSid or CAT_FORM_SPELL_ID),
            [5]  = ResolveHighestSpell(IsSpellKnownSafe(FAERIE_FERAL_SPELL_ID) and FAERIE_FERAL_SPELL_ID or (IsSpellKnownSafe(FAERIE_SPELL_ID) and FAERIE_SPELL_ID or CLAW_SPELL_ID)),
            [6]  = ResolveHighestSpell(pbSid or (IsSpellKnownSafe(SHRED_SPELL_ID) and SHRED_SPELL_ID or RAKE_SPELL_ID)),
            [7]  = ResolveHighestSpell(ripKnown and RIP_SPELL_ID or FEROCIOUS_BITE_ID),
            [8]  = ResolveHighestSpell(IsSpellKnownSafe(FERAL_CHARGE_FOREVER_ID) and FERAL_CHARGE_FOREVER_ID or (IsSpellKnownSafe(FERAL_CHARGE_BEAR_ID) and FERAL_CHARGE_BEAR_ID or BASH_SPELL_ID)),
            [9]  = ResolveHighestSpell(pbSid or (IsSpellKnownSafe(MANGLE_BEAR_SPELL_ID) and MANGLE_BEAR_SPELL_ID or SWIPE_SPELL_ID)),
            [10] = ResolveHighestSpell(SWIPE_SPELL_ID),
            [11] = ResolveHighestSpell(IsSpellKnownSafe(ENRAGE_SPELL_ID) and ENRAGE_SPELL_ID or BARKSKIN_SPELL_ID),
        },
    }

    return {
        [2]  = openerMacro,
        [3]  = burstMacro,
        [4]  = powershiftMacro,
        [5]  = faerieMacro,
        [6]  = shredMacro,
        [7]  = finisherMacro,
        [8]  = chargeMacro,
        [9]  = bearMangleMacro,
        [10] = bearSwipeMacro,
        [11] = bearTankMacro,
    }, dynamicMeta
end

local function ApplyHotkeyBinding()
    local db = InitDB()
    if InCombatLockdown and InCombatLockdown() then
        pendingBindApply = true
        return
    end
    pendingBindApply = false
    for i = 1, #buttons do
        local b = buttons[i]
        local isHidden = MDM.IsBuiltinHidden and MDM.IsBuiltinHidden(b)
        local key = db.hotkeys[i]
        b._appliedHotkey = (not isHidden) and key or nil
        if ClearOverrideBindings then
            pcall(ClearOverrideBindings, b)
        end
        if not isHidden and key and key ~= "" and SetOverrideBindingClick then
            pcall(SetOverrideBindingClick, b, true, key, b._spec.name, "LeftButton")
        end
        b.hotkey:SetText((not isHidden and key and key ~= "") and FormatShortHotkey(key) or "")
    end
end
MDM._ApplyHotkeyBinding = ApplyHotkeyBinding

do
    local INTERRUPT_SPELL_DEFS = {
        { kind = "skull_bash",   label = "Сбить каст (Лобовая атака)",       ids = { 106839, 93985, 80964, 80965 },                        names = { "лобовая атака", "skull bash" },                                     prio = 100 },
        { kind = "solar_beam",   label = "Сбить каст (Солнечный луч)",       ids = { 78675, 97547 },                                         names = { "солнечный луч", "solar beam" },                                     prio = 96, aoe = true },
        { kind = "incap_roar",   label = "Сбить каст (Дезориентирующий рёв)", ids = nil,                                                     names = { "дезориентирующий рев", "дезориентирующий рёв", "incapacitating roar" }, prio = 92, aoe = true },
        { kind = "typhoon",      label = "Сбить каст (Тайфун)",              ids = { 132469, 50516, 61391, 53223, 53225, 53226, 53227, 61384 }, names = { "тайфун", "typhoon" },                                            prio = 90, aoe = true },
        { kind = "maim",         label = "Сбить каст (Калечение)",           ids = { 22570, 49802 },                                         names = { "калечение", "maim" },                                             prio = 88, requiresCat = true, needsCp = true },
        { kind = "mighty_bash",  label = "Сбить каст (Мощное оглушение)",    ids = { 5211 },                                                 names = { "мощное оглушение", "mighty bash" },                                 prio = 87 },
        { kind = "bash",         label = "Сбить каст (Оглушить)",            ids = { 6798, 8983 },                                           names = { "оглушить", "bash" },                                              prio = 84 },
        { kind = "feral_charge", label = "Сбить каст (Звериная атака)",      ids = { 16979, 1238122 },                                       names = { "звериная атака", "звериный рывок", "feral charge" },                  prio = 82 },
        { kind = "pounce",       label = "Сбить каст (Накинуться)",          ids = { 9005, 9823, 9827, 27006, 49803 },                       names = { "накинуться", "pounce" },                                            prio = 82, needsStealth = true },
        { kind = "war_stomp",    label = "Сбить каст (Громовая поступь)",    ids = { 20549 },                                                names = { "громовая поступь", "war stomp" },                                 prio = 76, aoe = true },
        { kind = "cyclone",      label = "Сбить каст (Смерч)",               ids = { 33786 },                                                names = { "смерч", "cyclone" },                                                prio = 58 },
    }
    local INTERRUPT_BY_ID = {}
    local INTERRUPT_BY_NAME = {}
    for _, def in ipairs(INTERRUPT_SPELL_DEFS) do
        if def.ids then
            for _, sid in ipairs(def.ids) do
                INTERRUPT_BY_ID[sid] = def
            end
        end
        if def.names then
            for _, nm in ipairs(def.names) do
                INTERRUPT_BY_NAME[nm] = def
            end
        end
    end

    local function MatchInterruptDef(spellRef)
        if spellRef == nil then return nil, nil, nil end
        if type(spellRef) == "number" then
            local rawNm, rawSub = GetRawSpellNameSubtext and GetRawSpellNameSubtext(spellRef)
            local normNm = rawNm and NormalizeSpellKey(rawNm)
            local normFull = (rawNm and rawSub and rawSub ~= "") and NormalizeSpellKey(rawNm .. "(" .. rawSub .. ")") or normNm
            -- Distinguish Classic 5211 ("Оглушить" vs Retail "Мощное оглушение") & Cat Charge (49376)
            if spellRef == FERAL_CHARGE_CAT_ID or (normFull and (normFull:find("кошк", 1, true) or normFull:find("cat", 1, true))) then
                return nil, nil, nil
            end
            if normNm and INTERRUPT_BY_NAME[normNm] then
                return INTERRUPT_BY_NAME[normNm], spellRef, normNm
            end
            local def = INTERRUPT_BY_ID[spellRef]
            if def then
                return def, spellRef, normNm or (def.names and def.names[1])
            end
            return nil, nil, nil
        elseif type(spellRef) == "string" then
            local norm = NormalizeSpellKey(spellRef)
            if not norm or norm == "" then return nil, nil, nil end
            if norm:find("кошк", 1, true) or norm:find("cat", 1, true) then
                if norm:find("звериная атака", 1, true) or norm:find("feral charge", 1, true) then
                    return nil, nil, nil
                end
            end
            local normYo = norm:gsub("ё", "е")
            -- Normalize Bear Charge subtexts like "Звериная атака (облик медведя)"
            local baseNorm = norm:gsub("%s*%b()", ""):gsub("^%s+", ""):gsub("%s+$", "")
            local def = INTERRUPT_BY_NAME[norm] or INTERRUPT_BY_NAME[normYo] or INTERRUPT_BY_NAME[baseNorm] or INTERRUPT_BY_NAME[baseNorm:gsub("ё", "е")]
            if def then
                local rSid = ResolveHighestSpell(def.ids and def.ids[1], spellRef)
                return def, rSid, baseNorm
            end
        end
        return nil, nil, nil
    end

    local function PushInterruptSpec(list, seen, def, sid, norm, extraOpts)
        if not def then return end
        local key = def.kind .. ":" .. tostring(sid or norm or "")
        local prev = seen[key]
        if prev then
            if extraOpts then
                if extraOpts.supportsTarget then prev.supportsTarget = true end
                if extraOpts.supportsFocus then prev.supportsFocus = true end
                if extraOpts.supportsMouseover then prev.supportsMouseover = true end
                if extraOpts.hasBearShift then prev.hasBearShift = true end
                if extraOpts.hasCatShift then prev.hasCatShift = true end
            end
            return
        end
        local rec = {
            def               = def,
            sid               = sid or (def.ids and def.ids[1]),
            norm              = norm or (def.names and def.names[1]),
            supportsTarget    = (extraOpts and extraOpts.supportsTarget ~= nil) and extraOpts.supportsTarget or true,
            supportsFocus     = extraOpts and extraOpts.supportsFocus or false,
            supportsMouseover = extraOpts and extraOpts.supportsMouseover or false,
            hasBearShift      = extraOpts and extraOpts.hasBearShift or false,
            hasCatShift       = extraOpts and extraOpts.hasCatShift or false,
        }
        seen[key] = rec
        list[#list + 1] = rec
    end

    function MDM.RefreshButtonInterruptSpecs(b)
        if not b then return end
        if b._isEmptySlot then
            b._interruptSpecs = nil
            return
        end
        local list = {}
        local seen = {}

        if b._spec and b._spec.id == 8 then
            local fcDef = INTERRUPT_BY_NAME["звериная атака"]
            local bDef  = INTERRUPT_BY_NAME["оглушить"]
            local fcSid = (foreverSpells.feralCharge and foreverSpells.feralCharge.id)
                or (IsSpellKnownSafe(FERAL_CHARGE_FOREVER_ID) and FERAL_CHARGE_FOREVER_ID)
                or FERAL_CHARGE_BEAR_ID
            PushInterruptSpec(list, seen, fcDef, fcSid, "звериная атака", { hasBearShift = true, supportsTarget = true })
            PushInterruptSpec(list, seen, bDef, BASH_SPELL_ID, "оглушить", { hasBearShift = true, supportsTarget = true })
            b._interruptSpecs = (#list > 0) and list or nil
            return
        elseif b._spec and b._spec.id == 2 then
            local pDef = INTERRUPT_BY_NAME["накинуться"]
            PushInterruptSpec(list, seen, pDef, POUNCE_SPELL_ID, "накинуться", { hasCatShift = true, supportsTarget = true })
            b._interruptSpecs = (#list > 0) and list or nil
            return
        elseif b._spec and not b._spec.isBuff and not b._spec.isExtra and not b._spec.isStance then
            -- Main bar Feral rotation slots 1,3..7,9..11 do not fire interrupts
            b._interruptSpecs = nil
            return
        end

        local macro = type(b._macroText) == "string" and b._macroText or ""
        local mLow = (macro ~= "") and Utf8Lower(macro) or ""
        local hasBearShift = (mLow ~= "") and (mLow:find("облик медвед", 1, true) ~= nil or mLow:find("облик лютого медвед", 1, true) ~= nil or mLow:find("bear form", 1, true) ~= nil)
        local hasCatShift  = (mLow ~= "") and (mLow:find("облик кошк", 1, true) ~= nil or mLow:find("cat form", 1, true) ~= nil)

        if macro ~= "" then
            for line in macro:gmatch("[^\r\n]+") do
                local cmd, rest = line:match("^%s*(/%S+)%s*(.-)%s*$")
                if cmd then
                    cmd = cmd:lower()
                    if cmd == "/cast" or cmd == "/castsequence" then
                        local bySpell = {}
                        for clause in (rest .. ";"):gmatch("([^;]*);") do
                            local cTrim = clause:match("^%s*(.-)%s*$")
                            if cTrim ~= "" then
                                local sp = cTrim:gsub("%b[]", "")
                                if cmd == "/castsequence" then
                                    sp = sp:gsub("^%s*reset=%S+%s*", "")
                                    sp = sp:match("^([^,]+)") or sp
                                end
                                sp = sp:gsub("^%s*!", ""):match("^%s*(.-)%s*$")
                                if sp and sp ~= "" then
                                    local def, sid, norm = MatchInterruptDef(sp)
                                    if def then
                                        local entry = bySpell[sp]
                                        if not entry then
                                            entry = {
                                                def = def, sid = sid, norm = norm,
                                                hasExplicitFocusClause = false,
                                                hasExplicitMouseClause = false,
                                                hasTargetClause = false,
                                            }
                                            bySpell[sp] = entry
                                        end
                                        local brCount = 0
                                        for br in cTrim:gmatch("(%b[])") do
                                            brCount = brCount + 1
                                            local bLow = br:lower()
                                            local isF = (bLow:find("@focus", 1, true) ~= nil or bLow:find("target=focus", 1, true) ~= nil)
                                            local isM = (bLow:find("@mouseover", 1, true) ~= nil or bLow:find("target=mouseover", 1, true) ~= nil)
                                            if isF then entry.hasExplicitFocusClause = true end
                                            if isM then entry.hasExplicitMouseClause = true end
                                            if not isF and not isM then entry.hasTargetClause = true end
                                        end
                                        if brCount == 0 then
                                            entry.hasTargetClause = true
                                        end
                                    end
                                end
                            end
                        end
                        for _, entry in pairs(bySpell) do
                            PushInterruptSpec(list, seen, entry.def, entry.sid, entry.norm, {
                                supportsTarget    = entry.hasTargetClause or (not entry.hasExplicitFocusClause and not entry.hasExplicitMouseClause),
                                supportsFocus     = entry.hasExplicitFocusClause,
                                supportsMouseover = entry.hasExplicitMouseClause,
                                hasBearShift      = hasBearShift,
                                hasCatShift       = hasCatShift,
                            })
                        end
                    end
                end
            end
        end

        if #list == 0 then
            for _, cand in ipairs({ b._firstSpell, b._cdSpell }) do
                if cand ~= nil then
                    local def, sid, norm = MatchInterruptDef(cand)
                    if def then
                        PushInterruptSpec(list, seen, def, sid, norm, {
                            supportsTarget = true,
                            hasBearShift   = hasBearShift,
                            hasCatShift    = hasCatShift,
                        })
                    end
                end
            end
        end

        b._interruptSpecs = (#list > 0) and list or nil
    end
end

ApplySecureMacro = function()
    if InCombatLockdown and InCombatLockdown() then return end

    local useDown = (GetCVarBool and GetCVarBool("ActionButtonUseKeyDown")) and true or false
    local downMacro, upMacro = BuildCatStealthMacros()
    local dpsMacros, dynamicMeta = BuildDPSMacros()

    if btn and btn.SetAttribute then
        btn:SetAttribute("downMacro", downMacro)
        btn:SetAttribute("upMacro", upMacro)
        if btn._lastMacro ~= upMacro or btn._lastDownMacro ~= downMacro then
            btn._lastMacro = upMacro
            btn._lastDownMacro = downMacro
            btn:SetAttribute("type", "macro")
            btn:SetAttribute("type1", "macro")
            btn:SetAttribute("type2", "")
            btn:SetAttribute("macrotext", upMacro)
            btn:SetAttribute("macrotext1", upMacro)
        end
        if SecureHandlerWrapScript and not btn._ldwWrapped then
            btn._ldwWrapped = true
            local okWrap, errWrap = pcall(SecureHandlerWrapScript, btn, "OnClick", btn, [[
                if button == "RightButton" then
                    return
                end
                if down then
                    self:SetAttribute("useOnKeyDown", true)
                    local dm = self:GetAttribute("downMacro")
                    self:SetAttribute("macrotext", dm)
                    self:SetAttribute("macrotext1", dm)
                else
                    self:SetAttribute("useOnKeyDown", false)
                    local um = self:GetAttribute("upMacro")
                    self:SetAttribute("macrotext", um)
                    self:SetAttribute("macrotext1", um)
                end
            ]])
            if not okWrap then
                PrintMsg("|cffff4455Ошибка SecureHandlerWrapScript:|r " .. tostring(errWrap))
            end
        end
    end

    local function ApplyCustomButtonState(b, cdSpell, sIcon, isEmpty, macro, useDown, firstSpell)
        b._cdSpell = cdSpell
        b._macroText = (not isEmpty) and macro or ""
        b._firstSpell = (not isEmpty) and (firstSpell or cdSpell) or nil
        b._isEmptySlot = isEmpty and true or false
        if b.icon and b.icon.SetTexture then
            b.icon:SetTexture(sIcon)
            if b.icon.SetAlpha then
                b.icon:SetAlpha(isEmpty and 0.32 or 1.0)
            end
        end
        if b.SetBackdropBorderColor then
            if isEmpty then
                b:SetBackdropBorderColor(0.720, 0.780, 0.920, 0.22)
            else
                b:SetBackdropBorderColor(b._spec.borderR, b._spec.borderG, b._spec.borderB, 0.86)
            end
        end
        if b.SetAttribute then
            b:SetAttribute("useOnKeyDown", useDown)
            if b._lastMacro ~= macro then
                b._lastMacro = macro
                b:SetAttribute("type", macro ~= "" and "macro" or "")
                b:SetAttribute("type1", macro ~= "" and "macro" or "")
                b:SetAttribute("type2", "")
                b:SetAttribute("macrotext", macro)
                b:SetAttribute("macrotext1", macro)
            end
        end
    end

    if btn then
        btn._macroText = upMacro
        local inCat = (GetShapeshiftForm and GetCatFormIndex and SafeNum(GetShapeshiftForm()) == GetCatFormIndex())
        local catFirst = inCat and (ResolveHighestSpell(PROWL_SPELL_ID, "Крадущийся зверь") or PROWL_SPELL_ID)
            or (ResolveHighestSpell(CAT_FORM_SPELL_ID, "Облик кошки") or CAT_FORM_SPELL_ID)
        btn._firstSpell = catFirst
    end

    for i = 2, #buttons do
        local b = buttons[i]
        if b._spec.isBuff then
            local sid, sName, sIcon, _, isEmpty = ResolveBuffSlotInfo(b._spec.buffIndex)
            local macro = (not isEmpty and sName) and ("/cast " .. sName) or ""
            ApplyCustomButtonState(b, sid, sIcon, isEmpty, macro, useDown, sid or sName)
        elseif b._spec.isExtra then
            local sid, sName, sIcon, _, macro, isEmpty = ResolveExtraSlotInfo(b._spec.extraIndex)
            local firstSp = MDM.ResolveFirstMacroSpell and MDM.ResolveFirstMacroSpell(macro, sid or sName) or (sid or sName)
            ApplyCustomButtonState(b, sid, sIcon, isEmpty, macro, useDown, firstSp)
        elseif b._spec.isStance then
            local sid, sIcon, macro = ResolveStanceSlotInfo(b._spec.stanceIndex)
            ApplyCustomButtonState(b, sid, sIcon, false, macro, useDown, sid)
        else
            local macro = dpsMacros[i]
            b._macroText = macro
            local resolvedCdSid = dynamicMeta and dynamicMeta.cdSpells and dynamicMeta.cdSpells[i]
            if b._spec.id == 4 and dynamicMeta and dynamicMeta.shiftSid then
                b._cdSpell = dynamicMeta.shiftSid
                local shIco = GetSpellIconSafe(dynamicMeta.shiftSid, b._spec.fallback)
                if shIco and b.icon and b.icon.SetTexture then b.icon:SetTexture(shIco) end
            elseif b._spec.id == 3 and dynamicMeta and dynamicMeta.shiftSid and not IsSpellKnownSafe(TIGERS_FURY_SPELL_ID) then
                b._cdSpell = dynamicMeta.shiftSid
                local shIco = GetSpellIconSafe(dynamicMeta.shiftSid, b._spec.fallback)
                if shIco and b.icon and b.icon.SetTexture then b.icon:SetTexture(shIco) end
            else
                b._cdSpell = resolvedCdSid
                local dIco = GetSpellIconSafe(resolvedCdSid or b._spec.spellId, b._spec.fallback)
                if dIco and b.icon and b.icon.SetTexture then b.icon:SetTexture(dIco) end
            end
            b._firstSpell = (MDM.ResolveFirstMacroSpell and MDM.ResolveFirstMacroSpell(macro, b._cdSpell or b._spec.spellId)) or b._cdSpell or b._spec.spellId
            if b.SetAttribute and macro then
                b:SetAttribute("useOnKeyDown", useDown)
                if b._lastMacro ~= macro then
                    b._lastMacro = macro
                    b:SetAttribute("type", "macro")
                    b:SetAttribute("type1", "macro")
                    b:SetAttribute("type2", "")
                    b:SetAttribute("macrotext", macro)
                    b:SetAttribute("macrotext1", macro)
                end
            end
        end
        if MDM.RefreshButtonInterruptSpecs then MDM.RefreshButtonInterruptSpecs(b) end
        if MDM.SyncExportedMacroForButton then MDM.SyncExportedMacroForButton(b) end
    end
    if btn and MDM.RefreshButtonInterruptSpecs then MDM.RefreshButtonInterruptSpecs(btn) end
    if btn and MDM.SyncExportedMacroForButton then MDM.SyncExportedMacroForButton(btn) end
end

local function ClearExistingKeyBindings(key, targetSlot)
    local db = InitDB()
    -- Clear from any other slot on our own LookDruWar bar
    for sIdx = 1, #buttons do
        if sIdx ~= targetSlot and db.hotkeys[sIdx] and db.hotkeys[sIdx]:upper() == key then
            db.hotkeys[sIdx] = nil
            if sIdx == 1 then db.hotkey = nil end
        end
    end

    local didUnbind = false
    if SetBinding then
        -- 1. Check both normal and override binding actions
        if GetBindingAction then
            local okO, actO = pcall(GetBindingAction, key, true)
            actO = okO and SafeStr(actO) or nil
            if actO and actO ~= "NONE" and not IsOurOwnBindingAction(actO) then
                pcall(SetBinding, key, nil)
                didUnbind = true
            end
            local okD, actD = pcall(GetBindingAction, key)
            actD = okD and SafeStr(actD) or nil
            if actD and actD ~= "NONE" and not IsOurOwnBindingAction(actD) then
                pcall(SetBinding, key, nil)
                didUnbind = true
            end
        end

        -- 2. Check standard action/stance bars & Bartender4 click bindings explicitly
        if GetBindingKey then
            for i = 1, #ACTION_BAR_PREFIXES do
                local pfx = ACTION_BAR_PREFIXES[i]
                for slot = 1, pfx[2] do
                    local ok, k1, k2 = pcall(GetBindingKey, pfx[1] .. slot)
                    if ok and ((k1 and k1:upper() == key) or (k2 and k2:upper() == key)) then
                        pcall(SetBinding, key, nil)
                        didUnbind = true
                    end
                end
            end
            for slot = 1, 180 do
                local ok1, k1, k2 = pcall(GetBindingKey, "CLICK BT4Button" .. slot .. ":Keybind")
                if ok1 and ((k1 and k1:upper() == key) or (k2 and k2:upper() == key)) then
                    pcall(SetBinding, key, nil)
                    didUnbind = true
                end
                local ok2, l1, l2 = pcall(GetBindingKey, "CLICK BT4Button" .. slot .. ":LeftButton")
                if ok2 and ((l1 and l1:upper() == key) or (l2 and l2:upper() == key)) then
                    pcall(SetBinding, key, nil)
                    didUnbind = true
                end
            end
        end
    end

    -- 3. Notify live Bartender4 / LibKeyBound buttons if they hold this key
    for p = 1, #BT_OBJECT_PREFIXES do
        local bp, maxS = BT_OBJECT_PREFIXES[p][1], BT_OBJECT_PREFIXES[p][2]
        for slot = 1, maxS do
            local bt = _G[bp .. slot]
            if bt and bt.GetBindings then
                local okB, b1, b2, b3, b4 = pcall(bt.GetBindings, bt)
                if okB and ((type(b1) == "string" and b1:upper() == key)
                    or (type(b2) == "string" and b2:upper() == key)
                    or (type(b3) == "string" and b3:upper() == key)
                    or (type(b4) == "string" and b4:upper() == key)) then
                    if bt.FreeKey then pcall(bt.FreeKey, bt, key) end
                    if SetBinding then pcall(SetBinding, key, nil) end
                    didUnbind = true
                end
            end
        end
    end

    if didUnbind and SaveBindings and GetCurrentBindingSet then
        local okSet, bSet = pcall(GetCurrentBindingSet)
        if okSet and bSet then
            pcall(SaveBindings, bSet)
        end
    end
end

local function TryBindHotkey(rawKey, slotId)
    if InCombatLockdown and InCombatLockdown() then
        return false, "Нельзя назначать клавиши в бою."
    end
    local sid = SafeNum(slotId) or 1
    if sid < 1 or sid > #buttons then sid = 1 end
    if type(rawKey) ~= "string" or rawKey == "" then
        return false, "Укажите клавишу."
    end
    local key = rawKey:upper():gsub("%s+", "")
    local hasConflict, reason = CheckKeyConflict(key, sid)

    ClearExistingKeyBindings(key, sid)

    local db = InitDB()
    db.hotkeys[sid] = key
    if sid == 1 then db.hotkey = key end
    ApplySecureMacro()
    ApplyHotkeyBinding()

    if hasConflict and reason then
        PrintMsg(string.format("|cffffcc44Клавиша %s переназначена|r (ранее: %s) -> на «%s»",
            key, tostring(reason), SLOT_SPECS[sid].title))
    else
        PrintMsg(string.format("|cff66ff88Назначена клавиша %s|r для кнопки «%s»",
            key, SLOT_SPECS[sid].title))
    end
    return true, reason
end

local function ClearHotkey(slotId)
    if InCombatLockdown and InCombatLockdown() then
        PrintMsg("Нельзя снимать бинды в бою.")
        return false
    end
    local sid = SafeNum(slotId) or 1
    local db = InitDB()
    db.hotkeys[sid] = nil
    if sid == 1 then db.hotkey = nil end
    ApplySecureMacro()
    ApplyHotkeyBinding()
    PrintMsg(string.format("Горячая клавиша снята для кнопки «%s».", SLOT_SPECS[sid] and SLOT_SPECS[sid].title or sid))
    return true
end

local function UpdateStanceVisuals()
    local cur = GetShapeshiftForm and SafeNum(GetShapeshiftForm()) or 0
    local bearIdx = GetBearFormIndex()
    local catIdx = GetCatFormIndex()
    local travIdx = GetTravelFormIndex()
    local aquaIdx = GetAquaticFormIndex()
    for i = 1, #buttons do
        local b = buttons[i]
        if b._spec and b._spec.isStance then
            local stIdx = b._spec.stanceIndex
            local isActive = false
            if cur > 0 then
                if stIdx == 1 and bearIdx and cur == bearIdx then isActive = true
                elseif stIdx == 2 and catIdx and cur == catIdx then isActive = true
                elseif stIdx == 3 and ((travIdx and cur == travIdx) or (aquaIdx and cur == aquaIdx)) then isActive = true end
            end
            if b.SetBackdropBorderColor then
                if isActive then
                    b:SetBackdropBorderColor(1.0, 0.90, 0.25, 1.0)
                else
                    b:SetBackdropBorderColor(b._spec.borderR, b._spec.borderG, b._spec.borderB, 0.85)
                end
            end
        end
    end
end

local function UpdateStealthVisual()
    local stealthed = IsStealthed and IsStealthed() and true or false
    if lastStealthVisual == stealthed then return end
    lastStealthVisual = stealthed
    if btn.stealthGlow then
        if stealthed then
            btn.stealthGlow:Show()
            if btn.SetBackdropBorderColor then
                btn:SetBackdropBorderColor(0.68, 0.40, 1.0, 1.0)
            end
        else
            btn.stealthGlow:Hide()
            if btn.SetBackdropBorderColor then
                btn:SetBackdropBorderColor(btn._spec.borderR, btn._spec.borderG, btn._spec.borderB, 0.92)
            end
        end
    end
end

do
    local function EvalMacroConds(condList, curForm, inStealth, inCombat)
        for grp in condList:gmatch("%[([^%]]*)%]") do
            local grpOk = true
            local inner = grp:match("^%s*(.-)%s*$")
            if inner ~= "" then
                for tok in inner:gmatch("[^,]+") do
                    tok = tok:match("^%s*(.-)%s*$"):lower()
                    local val = tok:match("^noform:(.+)$") or tok:match("^nostance:(.+)$")
                    if val then
                        for numStr in val:gmatch("%d+") do
                            if tonumber(numStr) == curForm then grpOk = false; break end
                        end
                    elseif tok == "noform" or tok == "nostance" then
                        if curForm ~= 0 then grpOk = false end
                    elseif tok:match("^form:(.+)$") or tok:match("^stance:(.+)$") then
                        local fStr = tok:match("^form:(.+)$") or tok:match("^stance:(.+)$")
                        local matched = false
                        for numStr in fStr:gmatch("%d+") do
                            if tonumber(numStr) == curForm then matched = true; break end
                        end
                        if not matched then grpOk = false end
                    elseif tok == "form" or tok == "stance" then
                        if curForm == 0 then grpOk = false end
                    elseif tok == "stealth" then
                        if not inStealth then grpOk = false end
                    elseif tok == "nostealth" then
                        if inStealth then grpOk = false end
                    elseif tok == "combat" then
                        if not inCombat then grpOk = false end
                    elseif tok == "nocombat" then
                        if inCombat then grpOk = false end
                    elseif tok == "dead" then
                        grpOk = false
                    end
                    if not grpOk then break end
                end
            end
            if grpOk then return true end
        end
        return false
    end

    function MDM.ResolveFirstMacroSpell(macroText, fallbackSpell)
        if type(macroText) ~= "string" or macroText == "" then return fallbackSpell end
        local curForm = (GetShapeshiftForm and SafeNum(GetShapeshiftForm())) or 0
        local inStealth = (IsStealthed and SafeBool(IsStealthed()) == true) or false
        local inCombat = (UnitAffectingCombat and SafeBool(UnitAffectingCombat("player")) == true) or false
        for line in macroText:gmatch("[^\r\n]+") do
            local cmd, rest = line:match("^%s*(/%S+)%s*(.-)%s*$")
            if cmd then
                cmd = cmd:lower()
                if cmd == "/cast" or cmd == "/castsequence" or cmd == "/castrandom" then
                    for clause in (rest .. ";"):gmatch("([^;]*);") do
                        local cTrim = clause:match("^%s*(.-)%s*$")
                        if cTrim ~= "" then
                            local condBlock = ""
                            for br in cTrim:gmatch("(%b[])") do condBlock = condBlock .. br end
                            local condOk = (condBlock == "") or EvalMacroConds(condBlock, curForm, inStealth, inCombat)
                            if condOk then
                                local sp = cTrim:gsub("%b[]", "")
                                if cmd == "/castsequence" then
                                    sp = sp:gsub("^%s*reset=%S+%s*", "")
                                    sp = sp:match("^([^,]+)") or sp
                                end
                                sp = sp:gsub("^%s*!", ""):match("^%s*(.-)%s*$")
                                if sp and sp ~= "" then
                                    local sid = ResolveHighestSpell(nil, sp)
                                    return sid or sp
                                end
                            end
                        end
                    end
                end
            end
        end
        return fallbackSpell
    end

    function MDM.RefreshButtonFirstSpells()
        local inCat = (GetShapeshiftForm and GetCatFormIndex and SafeNum(GetShapeshiftForm()) == GetCatFormIndex())
        if btn then
            btn._firstSpell = inCat and (ResolveHighestSpell(PROWL_SPELL_ID, "Крадущийся зверь") or PROWL_SPELL_ID)
                or (ResolveHighestSpell(CAT_FORM_SPELL_ID, "Облик кошки") or CAT_FORM_SPELL_ID)
        end
        for i = 2, #buttons do
            local b = buttons[i]
            if b and not b._isEmptySlot and b._macroText and b._macroText ~= "" then
                b._firstSpell = MDM.ResolveFirstMacroSpell(b._macroText, b._cdSpell or b._spec.spellId)
            end
        end
    end

    -- Стоимость заклинания не меняется от тика к тику, а эта функция
    -- вызывается для каждой из 91 кнопки несколько раз в секунду.
    -- Кэшируем извлечённую стоимость: manaCost / hasOtherCost.
    MDM._costCache = MDM._costCache or {}

    function MDM.IsSpellOutOfMana(spellRef)
        if not spellRef then return false end
        local cached = MDM._costCache[spellRef]
        if cached then
            if cached.hasOtherCost then return false end
            if cached.manaCost then
                local curMana = UnitPower and SafeNum(UnitPower("player", 0))
                return curMana ~= nil and curMana < cached.manaCost
            end
            -- кэш «стоимости нет» — сразу к проверке IsSpellUsable ниже
        end
        local sawNonManaCost = false
        local manaCost = nil
        local getCost = (C_Spell and C_Spell.GetSpellPowerCost) or GetSpellPowerCost
        if getCost then
            local okC, costs = pcall(getCost, spellRef)
            if okC and type(costs) == "table" and #costs > 0 then
                for _, ci in ipairs(costs) do
                    if type(ci) == "table" then
                        local pType = SafeNum(ci.type)
                        local cVal = SafeNum(ci.cost) or SafeNum(ci.minCost)
                        if pType == 0 and cVal and cVal > 0 then
                            manaCost = cVal
                        elseif pType ~= nil and cVal and cVal > 0 then
                            sawNonManaCost = true
                        end
                    end
                end
                MDM._costCache[spellRef] = { manaCost = manaCost, hasOtherCost = sawNonManaCost }
                if manaCost then
                    local curMana = UnitPower and SafeNum(UnitPower("player", 0))
                    if curMana ~= nil then
                        return curMana < manaCost
                    end
                end
                if sawNonManaCost then
                    return false
                end
            end
        end

        local okU, usable, noMana
        if C_Spell and C_Spell.IsSpellUsable then
            okU, usable, noMana = pcall(C_Spell.IsSpellUsable, spellRef)
        elseif IsUsableSpell then
            okU, usable, noMana = pcall(IsUsableSpell, spellRef)
        end
        if okU and SafeBool(noMana) == true then
            return true
        end
        return false
    end

    function MDM.UpdateManaVisuals(force)
        -- Перебор всех 91 кнопки с IsSpellOutOfMana на каждой. Вызывается из
        -- UpdateCooldownVisuals (тот троттлится ПОСЛЕ этого вызова), а также
        -- из UNIT_POWER_UPDATE — то есть в бою очень часто. Ограничиваем
        -- 10 Гц: подсветка «нет маны» не требует большей частоты.
        local now = GetTime and SafeNum(GetTime()) or 0
        if not force and now > 0 and (now - (MDM._lastManaAt or 0)) < 0.10 then
            return
        end
        MDM._lastManaAt = now
        for i = 1, #buttons do
            local b = buttons[i]
            if b then
                local oom = (not b._isEmptySlot) and MDM.IsSpellOutOfMana(b._firstSpell or b._cdSpell) or false
                if b._isOOM ~= oom then
                    b._isOOM = oom
                    if b.icon then
                        if b.icon.SetDesaturated then pcall(b.icon.SetDesaturated, b.icon, oom) end
                        if b.icon.SetVertexColor then
                            if oom then
                                b.icon:SetVertexColor(0.32, 0.42, 0.68, 1.0)
                            else
                                b.icon:SetVertexColor(1.0, 1.0, 1.0, 1.0)
                            end
                        end
                    end
                    if b.oomShade then
                        if oom then b.oomShade:Show() else b.oomShade:Hide() end
                    end
                end
            end
        end
    end
end

UpdateCooldownVisuals = function(force)
    -- Гейт троттлинга стоял ПОСЛЕ обновления маны, поэтому «тяжёлый» перебор
    -- кнопок выполнялся даже когда сам кулдаун-проход отбрасывался.
    local now = GetTime and SafeNum(GetTime()) or 0
    if not force and now > 0 and (now - lastCooldownRefreshAt) < 0.08 then
        return
    end
    if MDM.UpdateManaVisuals then MDM.UpdateManaVisuals(force) end
    lastCooldownRefreshAt = now
    for i = 1, #buttons do
        local b = buttons[i]
        local cdId = b._cdSpell or b._spec.cdSpell
        if cdId then
            local start, dur, isSec = GetSpellCooldownSafe(cdId)
            if isSec then
                b._lastCdStart = nil
                b._lastCdDur = nil
                if b.cooldown and b.cooldown.SetCooldown then
                    pcall(b.cooldown.SetCooldown, b.cooldown, start, dur)
                end
            elseif b._lastCdStart ~= start or b._lastCdDur ~= dur then
                b._lastCdStart = start
                b._lastCdDur = dur
                if b.cooldown and b.cooldown.SetCooldown then
                    if start > 0 and dur > 0 then
                        pcall(b.cooldown.SetCooldown, b.cooldown, start, dur)
                    elseif b.cooldown.Clear then
                        pcall(b.cooldown.Clear, b.cooldown)
                    end
                end
            end
        elseif b.cooldown and b.cooldown.Clear and (b._lastCdStart ~= 0 or b._lastCdDur ~= 0) then
            b._lastCdStart = 0
            b._lastCdDur = 0
            pcall(b.cooldown.Clear, b.cooldown)
        end
    end
end

local Advisor = { activeSlot = nil, activeReason = nil, lastEvalAt = -1, lastCastByNorm = {} }
do
    local function SafeTruthy(v)
        if IsSecret(v) then return false end
        return v == true or v == 1
    end
    local function IsSpellReadyNow(sid)
        if not sid then return false end
        local start, dur, isSec = GetSpellCooldownSafe(sid)
        if isSec then return true end
        local now = GetTime and SafeNum(GetTime()) or 0
        if dur <= 0 or start <= 0 then return true end
        local rem = (start + dur) - now
        return rem <= 1.5
    end

    local function FindUnitAuraSafe(unit, filter, idList, nameHint, playerOnly)
        if unit ~= "player" and (not UnitExists or SafeBool(UnitExists(unit)) ~= true) then return false, 0, 0, false end
        local now = GetTime and SafeNum(GetTime()) or 0
        local sawSecret = false
        local hintLow = nameHint and Utf8Lower(nameHint)
        local function MatchId(sid)
            if not sid then return false end
            if type(idList) == "table" then
                for k = 1, #idList do
                    if idList[k] == sid then return true end
                end
            elseif idList == sid then
                return true
            end
            return false
        end
        if C_UnitAuras and C_UnitAuras.GetAuraDataByIndex then
            for i = 1, 40 do
                local ok, aura = pcall(C_UnitAuras.GetAuraDataByIndex, unit, i, filter)
                if not ok or not aura then break end
                if IsSecret(aura) or type(aura) ~= "table" then
                    sawSecret = true
                    break
                end
                local aID = SafeNum(aura.spellId)
                local aName = SafeStr(aura.name)
                local src = SafeStr(aura.sourceUnit)
                local exp = SafeNum(aura.expirationTime)
                local apps = SafeNum(aura.applications) or 0
                if (IsSecret(aura.spellId) or IsSecret(aura.name)) then
                    sawSecret = true
                elseif (not playerOnly or src == "player") and (MatchId(aID) or (hintLow and aName and Utf8Lower(aName):find(hintLow, 1, true))) then
                    local rem = (exp and exp > 0) and math.max(0, exp - now) or 0
                    return true, rem, apps, false
                end
            end
        elseif UnitAura then
            for i = 1, 40 do
                local ok, aName, _, apps, _, _, exp, src, _, _, aID = pcall(UnitAura, unit, i, filter)
                if not ok or not aName then break end
                if IsSecret(aName) or IsSecret(aID) then
                    sawSecret = true
                else
                    local sName = SafeStr(aName)
                    local sId = SafeNum(aID)
                    local sSrc = SafeStr(src)
                    local nExp = SafeNum(exp)
                    local nApps = SafeNum(apps) or 0
                    if (not playerOnly or sSrc == "player") and (MatchId(sId) or (hintLow and sName and Utf8Lower(sName):find(hintLow, 1, true))) then
                        local rem = (nExp and nExp > 0) and math.max(0, nExp - now) or 0
                        return true, rem, nApps, false
                    end
                end
            end
        end
        return false, 0, 0, sawSecret
    end

    local function CheckSpellInRange(spellName, unit)
        local targetUnit = unit or "target"
        if not spellName or not UnitExists or not SafeTruthy(UnitExists(targetUnit)) then return nil end
        if C_Spell and C_Spell.IsSpellInRange then
            local ok, r = pcall(C_Spell.IsSpellInRange, spellName, targetUnit)
            if ok and not IsSecret(r) and r ~= nil then return r == true or r == 1 end
        elseif IsSpellInRange then
            local ok, r = pcall(IsSpellInRange, spellName, targetUnit)
            if ok and not IsSecret(r) and r ~= nil then return r == true or r == 1 end
        end
        return nil
    end

    local INTERRUPT_COL = { 0.14, 0.90, 1.0 }
    local INTERRUPT_FIXED_UNITS = { "focus", "mouseover", "arena1", "arena2", "arena3", "boss1", "boss2", "boss3", "boss4" }
    local INTERRUPT_NP_TOKENS = {}
    for npi = 1, 40 do
        INTERRUPT_NP_TOKENS[npi] = "nameplate" .. npi
    end

    local function IsInterruptSpellKnown(sid, norm)
        if sid and IsSpellKnownSafe(sid) then return true end
        if norm and spellBookScanned and (knownBookNames[norm] or knownBookNames[norm:gsub("ё", "е")]) then return true end
        if sid and not spellBookScanned then return true end
        return false
    end

    local function IsInterruptSpellReady(sid, now)
        if not sid then return false end
        local start, dur, isSec = GetSpellCooldownSafe(sid)
        if isSec then return true end
        if dur <= 0 or start <= 0 then return true end
        if dur <= 1.6 then return true end
        local curNow = now or (GetTime and SafeNum(GetTime())) or 0
        local rem = (start + dur) - curNow
        return rem <= 0.25
    end

    local function IsSpellUsableDirect(spellRef)
        if not spellRef then return true end
        local okU, usable, noMana
        if C_Spell and C_Spell.IsSpellUsable then
            okU, usable, noMana = pcall(C_Spell.IsSpellUsable, spellRef)
        elseif IsUsableSpell then
            okU, usable, noMana = pcall(IsUsableSpell, spellRef)
        end
        if okU and not IsSecret(usable) and usable == false then
            return false
        end
        if okU and not IsSecret(noMana) and SafeTruthy(noMana) then
            return false
        end
        return true
    end

    local function IsCastDirectedAtPlayer(u)
        if UnitIsSpellTarget then
            local okST, st = pcall(UnitIsSpellTarget, u, "player")
            if okST and not IsSecret(st) and st ~= nil then
                return st == true or st == 1
            end
        end
        local ut = (u == "target") and "targettarget" or (u .. "target")
        if UnitExists and UnitIsUnit then
            local okE, ex = pcall(UnitExists, ut)
            if okE and not IsSecret(ex) and (ex == true or ex == 1) then
                local okU, isu = pcall(UnitIsUnit, ut, "player")
                if okU and not IsSecret(isu) and isu ~= nil then
                    return isu == true or isu == 1
                end
            end
        end
        return nil
    end

    local function UnitHasInterruptibleCastAtUs(u, allowUnknownTarget)
        if not u or not UnitExists or not SafeTruthy(UnitExists(u)) then return false end
        if UnitCanAttack and SafeBool(UnitCanAttack("player", u)) ~= true then return false end
        if UnitIsDead and SafeBool(UnitIsDead(u)) == true then return false end

        local hasCast = false
        local unint = false
        if UnitCastingInfo then
            local okC, cname, _, _, _, _, _, _, ni = pcall(UnitCastingInfo, u)
            if okC and cname ~= nil then
                hasCast = true
                if ni ~= nil and not IsSecret(ni) and SafeTruthy(ni) then
                    unint = true
                end
            end
        end
        if not hasCast and UnitChannelInfo then
            local okCh, chname, _, _, _, _, _, ni = pcall(UnitChannelInfo, u)
            if okCh and chname ~= nil then
                hasCast = true
                if ni ~= nil and not IsSecret(ni) and SafeTruthy(ni) then
                    unint = true
                end
            end
        end
        if not hasCast or unint then return false end

        local atUs = IsCastDirectedAtPlayer(u)
        if allowUnknownTarget then
            return atUs ~= false
        end
        return atUs == true
    end

    local function FindInterruptButtonForScope(scopeUnit, now, curForm, bearIdx, catIdx, inBear, inCat, stealthed, cp, energy)
        local bestSlot, bestLabel, bestScore = nil, nil, -1
        local bearFormSid = IsSpellKnownSafe(DIRE_BEAR_SPELL_ID) and DIRE_BEAR_SPELL_ID or BEAR_FORM_SPELL_ID
        local bearShiftOOM = MDM.IsSpellOutOfMana and MDM.IsSpellOutOfMana(bearFormSid) or false

        for i = 1, #buttons do
            local b = buttons[i]
            local specs = b and b._interruptSpecs
            local visible = b and (not b.IsShown or b:IsShown()) and not (MDM.IsBuiltinHidden and MDM.IsBuiltinHidden(b))
            if visible and not b._isEmptySlot and specs then
                for si = 1, #specs do
                    local sp = specs[si]
                    local def = sp.def
                    local scopeOk = false
                    if scopeUnit == "target" then
                        scopeOk = sp.supportsTarget and true or false
                    elseif scopeUnit == "focus" then
                        scopeOk = (sp.supportsFocus or def.aoe) and true or false
                    elseif scopeUnit == "mouseover" then
                        scopeOk = (sp.supportsMouseover or def.aoe) and true or false
                    elseif scopeUnit == "aoe" then
                        scopeOk = def.aoe and true or false
                    end

                    if scopeOk then
                        local gateOk = true
                        if def.needsStealth and not stealthed then gateOk = false end
                        if def.requiresCat and not inCat and not sp.hasCatShift then gateOk = false end
                        if def.needsCp and cp < 1 then gateOk = false end
                        if gateOk and def.kind == "maim" and energy < 35 then gateOk = false end

                        if gateOk then
                            local bestEntry = sp.norm and (highestSpellByNorm[sp.norm] or highestSpellByNorm[sp.norm:gsub("ё", "е")])
                            local qid = (bestEntry and bestEntry.spellId) or sp.sid
                            if IsInterruptSpellKnown(qid, sp.norm) and IsInterruptSpellReady(qid, now) then
                                local usableOk = true
                                if sp.hasBearShift and not inBear then
                                    if bearShiftOOM then usableOk = false end
                                elseif not sp.hasBearShift and not sp.hasCatShift then
                                    if MDM.IsSpellOutOfMana and MDM.IsSpellOutOfMana(qid) then
                                        usableOk = false
                                    elseif not IsSpellUsableDirect((bestEntry and bestEntry.name) or qid) then
                                        usableOk = false
                                    end
                                end
                                if usableOk and scopeUnit ~= "aoe" then
                                    local inR = CheckSpellInRange((bestEntry and bestEntry.name) or qid or sp.norm, scopeUnit)
                                    if inR == false then usableOk = false end
                                end
                                if usableOk then
                                    local score = def.prio
                                    if def.kind == "skull_bash" and (inCat or inBear) then
                                        score = score + 10
                                    elseif def.kind == "cyclone" and scopeUnit == "focus" and sp.supportsFocus then
                                        score = score + 14
                                    elseif (def.kind == "bash" or def.kind == "feral_charge") and inBear then
                                        score = score + 8
                                    elseif sp.hasBearShift and not inBear then
                                        score = score - 6
                                    end
                                    if b._spec and b._spec.id ~= 8 and b._spec.id ~= 2 then
                                        -- Slightly prefer a dedicated interrupt slot when tied
                                        score = score + 2
                                    end
                                    if score > bestScore then
                                        bestScore = score
                                        bestSlot = b._slotId
                                        bestLabel = def.label
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
        return bestSlot, bestLabel
    end

    function Advisor.FindInterruptSlot()
        local db = InitDB()
        if db.interruptGlow == false then return nil end
        if bar.IsShown and not bar:IsShown() then return nil end

        local now = GetTime and SafeNum(GetTime()) or 0
        local curForm = GetShapeshiftForm and SafeNum(GetShapeshiftForm()) or 0
        local bearIdx = GetBearFormIndex()
        local catIdx = GetCatFormIndex()
        local inBear = (bearIdx and curForm == bearIdx) and true or false
        local inCat = (catIdx and curForm == catIdx) and true or false
        local stealthed = (IsStealthed and SafeBool(IsStealthed()) == true) and true or false
        local cp = (GetComboPoints and SafeNum(GetComboPoints("player", "target"))) or (UnitPower and SafeNum(UnitPower("player", 4))) or 0
        local energy = (UnitPower and SafeNum(UnitPower("player", 3))) or 0

        if UnitHasInterruptibleCastAtUs("target", true) then
            local slotId, label = FindInterruptButtonForScope("target", now, curForm, bearIdx, catIdx, inBear, inCat, stealthed, cp, energy)
            if slotId then
                return slotId, label, INTERRUPT_COL, true
            end
        end

        for fi = 1, #INTERRUPT_FIXED_UNITS do
            local u = INTERRUPT_FIXED_UNITS[fi]
            if UnitHasInterruptibleCastAtUs(u, false) then
                local scope = (u == "focus" or u == "mouseover") and u or "aoe"
                local slotId, label = FindInterruptButtonForScope(scope, now, curForm, bearIdx, catIdx, inBear, inCat, stealthed, cp, energy)
                if slotId then
                    return slotId, label, INTERRUPT_COL, true
                end
            end
        end

        if C_NamePlate and C_NamePlate.GetNamePlates then
            local okNP, plates = pcall(C_NamePlate.GetNamePlates)
            if okNP and type(plates) == "table" then
                for pi = 1, #plates do
                    local pl = plates[pi]
                    local pu = type(pl) == "table" and (pl.namePlateUnitToken or (pl.UnitFrame and pl.UnitFrame.unit)) or nil
                    if type(pu) == "string" and UnitHasInterruptibleCastAtUs(pu, false) then
                        local slotId, label = FindInterruptButtonForScope("aoe", now, curForm, bearIdx, catIdx, inBear, inCat, stealthed, cp, energy)
                        if slotId then
                            return slotId, label, INTERRUPT_COL, true
                        end
                    end
                end
            end
        else
            for ni = 1, 12 do
                if UnitHasInterruptibleCastAtUs(INTERRUPT_NP_TOKENS[ni], false) then
                    local slotId, label = FindInterruptButtonForScope("aoe", now, curForm, bearIdx, catIdx, inBear, inCat, stealthed, cp, energy)
                    if slotId then
                        return slotId, label, INTERRUPT_COL, true
                    end
                end
            end
        end

        return nil
    end

    function Advisor.OnCastSucceeded(unit, spellID)
        if unit ~= "player" then return end
        local sid = SafeNum(spellID)
        local now = GetTime and SafeNum(GetTime()) or 0
        if sid and now > 0 then
            local rn = GetSpellNameSafe(sid)
            local norm = NormalizeSpellKey(rn)
            if norm then
                Advisor.lastCastByNorm[norm] = now
                -- Таблица пополняется на каждый каст и раньше росла вечно:
                -- за долгую сессию это тысячи ключей, которые никто не чистит.
                -- Читаются только записи за последние 30 c, остальное — мусор.
                Advisor._castSeq = (Advisor._castSeq or 0) + 1
                if Advisor._castSeq % 64 == 0 then
                    for k, at in pairs(Advisor.lastCastByNorm) do
                        if now - at > 120 then Advisor.lastCastByNorm[k] = nil end
                    end
                end
            end
        end
    end

    local function FilterSlotForVisibleAdvisor(slotId, reason, col, isInt)
        if not slotId then return nil end
        local b = buttons[slotId]
        if b and MDM.IsBuiltinHidden and MDM.IsBuiltinHidden(b) then
            return nil
        end
        return slotId, reason, col, isInt
    end

    local function PickRecommendedSlotInternal()
        local db = InitDB()
        if bar.IsShown and not bar:IsShown() then return nil end

        if db.interruptGlow ~= false then
            local intSlot, intReason, intCol = Advisor.FindInterruptSlot()
            if intSlot then
                return intSlot, intReason, intCol, true
            end
        end

        if not db.hintGlow then return nil end

        local hasTarget = UnitExists and (SafeBool(UnitExists("target")) == true)
            and (not UnitCanAttack or SafeBool(UnitCanAttack("player", "target")) == true)
            and (not UnitIsDead or SafeBool(UnitIsDead("target")) ~= true)
        local inCombat = (UnitAffectingCombat and SafeBool(UnitAffectingCombat("player")) == true) and true or false
        if not hasTarget and not inCombat then
            return nil
        end

        local now = GetTime and SafeNum(GetTime()) or 0
        local curForm = GetShapeshiftForm and SafeNum(GetShapeshiftForm()) or 0
        local bearIdx = GetBearFormIndex()
        local catIdx = GetCatFormIndex()
        local inBear = (bearIdx and curForm == bearIdx) and true or false
        local stealthed = (IsStealthed and SafeBool(IsStealthed()) == true) and true or false

        local energy = (UnitPower and SafeNum(UnitPower("player", 3))) or 0
        local rage = (UnitPower and SafeNum(UnitPower("player", 1))) or 0
        local mana = (UnitPower and SafeNum(UnitPower("player", 0))) or 0
        local cp = (GetComboPoints and SafeNum(GetComboPoints("player", "target"))) or (UnitPower and SafeNum(UnitPower("player", 4))) or 0
        local hpMax = (UnitHealthMax and SafeNum(UnitHealthMax("player"))) or 100
        local hpCur = (UnitHealth and SafeNum(UnitHealth("player"))) or hpMax
        local hpPct = hpMax > 0 and (hpCur / hpMax) or 1
        local tHpMax = hasTarget and ((UnitHealthMax and SafeNum(UnitHealthMax("target"))) or 100) or 100
        local tHpCur = hasTarget and ((UnitHealth and SafeNum(UnitHealth("target"))) or tHpMax) or 100
        local tPct = tHpMax > 0 and (tHpCur / tHpMax) or 1

        -- Bear Form DPS / Threat / Survival Priority (Slots 8..11)
        if inBear then
            local inMelee = CheckSpellInRange(GetSpellNameSafe(MAUL_SPELL_ID, "Трепка"))
            if hasTarget and inMelee == false then
                local fcSid = IsSpellKnownSafe(FERAL_CHARGE_FOREVER_ID) and FERAL_CHARGE_FOREVER_ID or (IsSpellKnownSafe(FERAL_CHARGE_BEAR_ID) and FERAL_CHARGE_BEAR_ID or nil)
                if fcSid and IsSpellReadyNow(fcSid) then
                    return 8, "Рывок в мишке", { 0.35, 0.95, 0.62 }
                end
            end
            if hpPct < 0.42 and ((IsSpellKnownSafe(BARKSKIN_SPELL_ID) and IsSpellReadyNow(BARKSKIN_SPELL_ID))
                or (IsSpellKnownSafe(SURVIVAL_INSTINCTS_ID) and IsSpellReadyNow(SURVIVAL_INSTINCTS_ID))
                or (IsSpellKnownSafe(FRENZIED_REGEN_ID) and IsSpellReadyNow(FRENZIED_REGEN_ID))) then
                return 11, "Сейв мишки!", { 0.30, 1.0, 0.55 }
            end
            if inCombat and rage < 15 and IsSpellKnownSafe(ENRAGE_SPELL_ID) and IsSpellReadyNow(ENRAGE_SPELL_ID) then
                return 11, "Исступление (+ярость)", { 0.40, 0.96, 0.55 }
            end
            if hasTarget then
                local _, lacRem, lacApps, lacSec = FindUnitAuraSafe("target", "HARMFUL", LACERATE_FOREVER_IDS, "растерз", true)
                local hasDemo, _, _, demoSec = FindUnitAuraSafe("target", "HARMFUL", DEMO_ROAR_SPELL_ID, "устраш", false)
                local pbReady = foreverSpells.primalBite and IsSpellReadyNow(foreverSpells.primalBite.id)
                local bmReady = IsSpellKnownSafe(MANGLE_BEAR_SPELL_ID) and IsSpellReadyNow(MANGLE_BEAR_SPELL_ID)
                if not demoSec and not hasDemo and tPct > 0.35 and rage >= 10 and (now - (Advisor.lastCastByNorm["устрашающий рев"] or 0)) > 24 then
                    return 10, "Устрашающий рёв + Размах", { 0.34, 0.95, 0.68 }
                end
                if pbReady or bmReady or (not lacSec and (lacApps < 5 or lacRem < 3.5) and tPct > 0.25 and (foreverSpells.lacerate or IsSpellKnownSafe(LACERATE_SPELL_ID))) then
                    return 9, "Увечье / Растерзать + Трёпка", { 0.35, 1.0, 0.58 }
                end
                return 10, "Размах + Трёпка", { 0.34, 0.92, 0.65 }
            end
            return 9, "Соло-ротация мишки", { 0.35, 0.95, 0.58 }
        end

        -- Cat Form DPS Priority (Slots 2..7)
        if hasTarget and stealthed then
            return 2, "Опенер из стелса!", { 1.0, 0.45, 0.58 }
        end

        -- Priority Finisher Alert (> 3 combo bars, i.e. 4 or 5 CP): blink Finisher slot #7 (Rip / Ferocious Bite)!
        local srKnown = IsSpellKnownSafe(SAVAGE_ROAR_SPELL_ID)
        local hasSR, srRem, _, srSec = FindUnitAuraSafe("player", "HELPFUL", SAVAGE_ROAR_SPELL_ID, "дикий рев", true)
        if cp > 3 then
            return 7, "Финишер: Разорвать / Свирепый укус (" .. tostring(cp) .. "/5 КП!)", { 1.0, 0.30, 0.38 }
        end

        -- Range opener / Pull with Faerie Fire
        local ffKnown = IsSpellKnownSafe(FAERIE_FERAL_SPELL_ID) or IsSpellKnownSafe(FAERIE_SPELL_ID)
        local ffReady = ffKnown and (IsSpellReadyNow(FAERIE_FERAL_SPELL_ID) or IsSpellReadyNow(FAERIE_SPELL_ID))
        if hasTarget and ffKnown and ffReady then
            local hasFF, _, _, ffSec = FindUnitAuraSafe("target", "HARMFUL", { FAERIE_FERAL_SPELL_ID, FAERIE_SPELL_ID }, "волшебный огонь", false)
            local recentFF = (now > 0 and (now - (Advisor.lastCastByNorm["волшебный огонь"] or 0) < 30 or (now - (Advisor.lastCastByNorm["волшебный огонь (зверь)"] or 0) < 30)))
            if not ffSec and not hasFF and not recentFF then
                return 5, "Волшебный огонь (-броня)", { 0.78, 0.52, 1.0 }
            end
        end

        -- Clearcasting (Omen of Clarity): free heavy strike on Slot 6!
        local hasOmen = FindUnitAuraSafe("player", "HELPFUL", { 16870 }, "ясность мысли", true)
        if hasOmen then
            return 6, "Ясность мысли — Полоснуть!", { 0.35, 1.0, 0.65 }
        end

        -- Savage Roar maintenance / execute at 3 CP when Energy suffices
        if cp >= 1 and srKnown and not srSec and (not hasSR or srRem < 2.0) and tPct > 0.35 and energy >= 25 then
            return 7, "Дикий рёв (+урон!)", { 1.0, 0.84, 0.22 }
        end
        if (cp >= 3 and tPct <= 0.30) and energy >= 30 then
            return 7, "Финишер добивания (" .. tostring(cp) .. " КП!)", { 1.0, 0.34, 0.42 }
        end

        -- Forever 1.60.1 Shifting Power / Classic Burst when low on Energy
        local shiftSid = (foreverSpells.shiftingPower and foreverSpells.shiftingPower.id) or (IsSpellKnownSafe(SHIFTING_POWER_ID) and SHIFTING_POWER_ID or nil)
        local tfReady = IsSpellKnownSafe(TIGERS_FURY_SPELL_ID) and IsSpellReadyNow(TIGERS_FURY_SPELL_ID)
        local brkReady = IsSpellKnownSafe(BERSERK_SPELL_ID) and IsSpellReadyNow(BERSERK_SPELL_ID)
        if inCombat and energy <= 45 and (tfReady or brkReady) then
            return 3, "Бурст + энергия!", { 1.0, 0.78, 0.22 }
        end
        if shiftSid and energy < 45 and mana >= 150 and IsSpellReadyNow(shiftSid) then
            return 4, "Смена облика (+40 энергии)", { 0.36, 0.86, 1.0 }
        end

        -- Wait cleanly for Energy regen instead of enlarging an uncastable button
        local inCat = (catIdx and curForm == catIdx) and true or false
        if inCat and energy < 35 then
            return nil
        end

        -- Rake bleed check (if unhidden and target healthy and Shred is NOT holding Primal Bite priority)
        if hasTarget and not stealthed and tPct > 0.25 and IsSpellKnownSafe(RAKE_SPELL_ID) then
            local hasRake, rakeRem, _, rakeSec = FindUnitAuraSafe("target", "HARMFUL", RAKE_SPELL_ID, "глубокая рана", true)
            local recentRake = now > 0 and (now - (Advisor.lastCastByNorm["глубокая рана"] or 0) < 9)
            if not rakeSec and (not hasRake or rakeRem < 1.5) and not recentRake and not (foreverSpells.primalBite and IsSpellReadyNow(foreverSpells.primalBite.id)) then
                return 2, "Обновить Глубокую рану", { 1.0, 0.48, 0.40 }
            end
        end

        -- Primary Builder Spam (Slot 6: Primal Bite / Mangle -> Rake -> Shred)
        return 6, "Основной ДПС (Полоснуть)", { 1.0, 0.76, 0.24 }
    end

    function Advisor.PickRecommendedSlot()
        local slotId, reason, col, isInt = PickRecommendedSlotInternal()
        return FilterSlotForVisibleAdvisor(slotId, reason, col, isInt)
    end

    function MDM.HasReadyInterrupt()
        local now = GetTime and SafeNum(GetTime()) or 0
        for i = 1, #buttons do
            local b = buttons[i]
            local specs = b and b._interruptSpecs
            local visible = b and (not b.IsShown or b:IsShown()) and not (MDM.IsBuiltinHidden and MDM.IsBuiltinHidden(b))
            if visible and not b._isEmptySlot and specs then
                for si = 1, #specs do
                    local sp = specs[si]
                    local bestEntry = sp.norm and (highestSpellByNorm[sp.norm] or highestSpellByNorm[sp.norm:gsub("ё", "е")])
                    local qid = (bestEntry and bestEntry.spellId) or sp.sid
                    if IsInterruptSpellKnown(qid, sp.norm) and IsInterruptSpellReady(qid, now) then
                        return true, sp.def and sp.def.label or nil
                    end
                end
            end
        end
        return false
    end

    function Advisor.UpdateHintGlow(force)
        local now = GetTime and SafeNum(GetTime()) or 0
        local db = InitDB()
        if not db.hintGlow and db.interruptGlow == false then
            Advisor.activeSlot = nil
            Advisor.activeReason = nil
            Advisor.isInterrupt = false
            if not Advisor._hintHiddenAll or force then
                Advisor._hintHiddenAll = true
                Advisor._prevActiveSlot = nil
                Advisor._prevIsInterrupt = false
                for i = 1, #buttons do
                    local g = buttons[i] and buttons[i].hintGlow
                    if g and g.Hide then g:Hide() end
                end
            end
            return
        end
        Advisor._hintHiddenAll = false
        -- 0.25 c вместо 0.10: PickRecommendedSlot перебирает всю ротацию
        -- (UnitAura по баффам, IsSpellReadyNow, CheckSpellInRange). Все
        -- значимые события (каст, смена цели, аура, энергия, CP) и так
        -- вызывают UpdateHintGlow(true) — им пересчёт не нужен.
        if force or Advisor.lastEvalAt < 0 or (now - Advisor.lastEvalAt) >= 0.25 then
            Advisor.lastEvalAt = now
            local slotId, reason, col, isInt = Advisor.PickRecommendedSlot()
            Advisor.activeSlot = slotId
            Advisor.activeReason = reason
            Advisor.activeColor = col
            Advisor.isInterrupt = isInt == true
        end
        if not force and Advisor.activeSlot == Advisor._prevActiveSlot and Advisor.isInterrupt == Advisor._prevIsInterrupt and Advisor._lastPulseAt and (now - Advisor._lastPulseAt) < 0.033 then
            return
        end
        Advisor._lastPulseAt = now

        local isInt = Advisor.isInterrupt == true
        local slotChanged = (Advisor.activeSlot ~= Advisor._prevActiveSlot) or (isInt ~= Advisor._prevIsInterrupt) or force
        if not slotChanged and not Advisor._activeBtn then
            return
        end

        local blinkSpeed = isInt and 12.5 or ((Advisor.activeSlot == 7) and 8.5 or 5.2)
        local wave = math.abs(math.sin(now * blinkSpeed))
        local pulse = isInt and (0.45 + 0.55 * wave) or ((Advisor.activeSlot == 7) and (0.35 + 0.65 * wave) or (0.62 + 0.38 * wave))
        local grow = isInt and (3.5 + 5.0 * wave) or ((Advisor.activeSlot == 7) and (3.0 + 4.5 * wave) or (2.5 + 3.5 * wave))
        local c = Advisor.activeColor or { 1.0, 0.85, 0.25 }

        if slotChanged then
            Advisor._prevActiveSlot = Advisor.activeSlot
            Advisor._prevIsInterrupt = isInt
            Advisor._activeBtn = nil
            for i = 1, #buttons do
                local b = buttons[i]
                local g = b and b.hintGlow
                if g then
                    if Advisor.activeSlot == b._slotId then
                        Advisor._activeBtn = b
                        if g.popIcon and g.popIcon.SetTexture then
                            local tex = (b.icon and ((b.icon.GetTexture and b.icon:GetTexture()) or b.icon._tex)) or GetSpellIconSafe(b._cdSpell or b._spec.spellId, b._spec.fallback)
                            if tex then g.popIcon:SetTexture(tex) end
                        end
                        if g.popHotkey and g.popHotkey.SetText and b.hotkey and b.hotkey.GetText then
                            g.popHotkey:SetText(b.hotkey:GetText() or "")
                        end
                        if isInt then
                            if g.popBadge and g.popBadge.Hide then g.popBadge:Hide() end
                            if not g.intBadge and g.CreateFontString then
                                local ib = g:CreateFontString(nil, "OVERLAY")
                                ApplyBarFiraFont(ib, 8.5, "bold")
                                ib:SetPoint("BOTTOM", g, "BOTTOM", 0, 3)
                                if ib.SetTextColor then ib:SetTextColor(0.28, 0.96, 1.0, 1.0) end
                                if ib.SetShadowOffset then ib:SetShadowOffset(1, -1) end
                                ib:SetText("СБИТЬ!")
                                g.intBadge = ib
                            end
                            if g.intBadge and g.intBadge.Show then g.intBadge:Show() end
                        else
                            if g.intBadge and g.intBadge.Hide then g.intBadge:Hide() end
                            if g.popBadge and g.popBadge.Show then g.popBadge:Show() end
                        end
                        if g.Show then g:Show() end
                    else
                        if g.intBadge and g.intBadge.Hide then g.intBadge:Hide() end
                        if g.Hide then g:Hide() end
                    end
                end
            end
        end

        local ab = Advisor._activeBtn
        local ag = ab and ab.hintGlow
        if ag then
            if ag.ClearAllPoints and ag.SetPoint then
                ag:ClearAllPoints()
                ag:SetPoint("TOPLEFT", ab, "TOPLEFT", -grow, grow)
                ag:SetPoint("BOTTOMRIGHT", ab, "BOTTOMRIGHT", grow, -grow)
            end
            if ag.popShine then
                local sAlpha = isInt and (0.18 + 0.34 * wave) or (0.10 + 0.24 * wave)
                if ag.popShine.SetColorTexture then
                    ag.popShine:SetColorTexture(c[1], c[2], c[3], sAlpha)
                elseif ag.popShine.SetAlpha then
                    ag.popShine:SetAlpha(sAlpha)
                end
            end
            if ag.SetBackdropBorderColor then
                ag:SetBackdropBorderColor(c[1], c[2], c[3], pulse)
            end
            if ag.SetAlpha then ag:SetAlpha(1.0) end
            if ag.Show and not ag:IsShown() then ag:Show() end
        end
    end
end

bar:SetScript("OnUpdate", function()
    -- Раньше здесь каждый кадр вызывались обе функции, и таймеры внутри них
    -- всё равно отбрасывали работу. Дешевле не заходить вовсе: 30 обращений
    -- в секунду вместо 60 убирают заметную часть покадровой нагрузки в
    -- рейде, где и без того много событий.
    local now = (GetTime and SafeNum(GetTime())) or 0
    if now - (bar._hbAt or 0) < 0.03 then return end
    bar._hbAt = now
    Advisor.UpdateHintGlow(false)
    UpdatePowerBar()
end)
MDM._UpdateHintGlow = Advisor.UpdateHintGlow

local LayoutBar, SetAddedExtraBars, EnsureBarTopTools

local function PlaceBarHeaderPair(hdr, line, x, bottomY, s, w, paw)
    local pawSz = math.max(10, math.min(14, math.floor(s * 0.30)))
    local hdrY = bottomY + s + 5
    if hdr then
        local hdrFont = math.max(8.0, math.min(10.0, s * 0.235))
        ApplyBarFiraFont(hdr, hdrFont, "bold")
        if hdr.SetWordWrap then hdr:SetWordWrap(false) end
        hdr:ClearAllPoints()
        local tw = (hdr.GetStringWidth and SafeNum(hdr:GetStringWidth())) or 0
        if paw and tw and tw > 4 then
            local gap = 3
            local grpW = pawSz + gap + tw
            local startOff = math.max(2, math.floor((w - grpW) * 0.5))
            paw:SetSize(pawSz, pawSz)
            paw:ClearAllPoints()
            paw:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", x + startOff, hdrY - 1)
            paw:Show()
            hdr:SetWidth(tw + 8)
            hdr:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", x + startOff + pawSz + gap, hdrY)
        elseif paw then
            paw:SetSize(pawSz, pawSz)
            paw:ClearAllPoints()
            paw:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", x + 4, hdrY - 1)
            paw:Show()
            hdr:SetWidth(w)
            hdr:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", x + pawSz * 0.4, hdrY)
        else
            hdr:SetWidth(w)
            hdr:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", x, hdrY)
        end
        hdr:Show()
    elseif paw then
        paw:Hide()
    end
    if line then
        local a = (line.GetAlpha and SafeNum(line:GetAlpha())) or 0
        line:ClearAllPoints()
        line:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", x, bottomY + s + 3)
        line:SetWidth(w)
        if a > 0.02 then line:Show() else line:Hide() end
    end
end

LayoutBar = function(sz)
    if InCombatLockdown and InCombatLockdown() then
        MDM._pendingLayoutBar = true
        return
    end
    MDM._pendingLayoutBar = false
    local db = InitDB()
    local s = sz or db.size or DEFAULT_DB.size
    local addedBars = ClampAddedBars(db.addedExtraBars)
    local activeExtraRows = 1 + addedBars
    local stepH = s + BAR_ROW_GAP + BAR_TOP_H
    local powerH = 0
    if db.showPowerBar ~= false then
        powerH = PowerHUD.barH + ((db.showTracker ~= false) and PowerHUD.trackerH or 0)
    end

    local visCat, visBear, visBuff, visStance = {}, {}, {}, {}
    for i = 1, #buttons do
        local b = buttons[i]
        local sp = b._spec
        local hidden = MDM.IsBuiltinHidden and MDM.IsBuiltinHidden(b) or false
        if b.delBtn then
            if not hidden and not db.locked and not sp.isExtra then
                b.delBtn:Show()
            else
                b.delBtn:Hide()
            end
        end
        if sp.isStance then
            if not hidden then table.insert(visStance, b) end
        elseif sp.isBuff then
            if not hidden then table.insert(visBuff, b) end
        elseif not sp.isExtra then
            if not hidden then
                if i <= CAT_SLOTS then
                    table.insert(visCat, b)
                else
                    table.insert(visBear, b)
                end
            end
        end
    end

    local combatCount = #visCat + #visBear
    local hasCombatRow = combatCount > 0
    local hasBuffRow = #visBuff > 0
    local numLowerRows = (hasCombatRow and 1 or 0) + (hasBuffRow and 1 or 0) + activeExtraRows
    local hasStanceRow = #visStance > 0
    local numRows = numLowerRows + (hasStanceRow and 1 or 0)

    local maxCols = math.max(SLOTS_PER_ROW, combatCount, #visBuff)
    local rowSpanW = s * maxCols + BAR_GAP * (maxCols - 1)
    local totalW = BAR_PAD * 2 + rowSpanW

    local curY = BAR_PAD
    local combatRowY = curY
    if hasCombatRow then curY = curY + stepH end
    local buffRowY = curY
    if hasBuffRow then curY = curY + stepH end
    local extraBaseY = curY
    local powerY = extraBaseY + stepH * activeExtraRows
    local stanceRowY = powerY + powerH
    local totalH = stanceRowY + (hasStanceRow and (s + BAR_TOP_H) or math.max(26, math.floor(s * 0.62))) + BAR_PAD
    if not hasStanceRow and db.showPowerBar == false then
        totalH = powerY + math.max(24, math.floor(s * 0.56)) + BAR_PAD
    end
    bar:SetSize(totalW, totalH)

    local baseLvl = (bar.GetFrameLevel and SafeNum(bar:GetFrameLevel())) or 1
    if bar.lowerBody and bar.lowerBody.SetFrameLevel then
        bar.lowerBody:SetFrameLevel(baseLvl + 1)
    end
    if bar.artFrame and bar.artFrame.SetFrameLevel then
        bar.artFrame:SetFrameLevel(baseLvl + 1)
    end
    if bar.stanceHood and bar.stanceHood.SetFrameLevel then
        bar.stanceHood:SetFrameLevel(baseLvl + 1)
    end
    if bar.chromeFrame and bar.chromeFrame.SetFrameLevel then
        bar.chromeFrame:SetFrameLevel(baseLvl + 2)
    end

    -- Lower carved wood+bronze frame encloses visible lower rows through top custom bar row
    local lowerTopY = math.max(BAR_PAD + 28, powerY - 2)
    if bar.lowerBody then
        bar.lowerBody:ClearAllPoints()
        bar.lowerBody:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", 0, 0)
        bar.lowerBody:SetSize(totalW, lowerTopY)
    end

    -- Narrower arched wooden-bronze top Stance Hood leaving symmetric sky cutouts at shoulders
    local visStanceCnt = math.max(0, #visStance)
    local stanceSpanW = (visStanceCnt > 0) and (s * visStanceCnt + BAR_GAP * (visStanceCnt - 1)) or 0
    local stanceStartX = (totalW - math.max(stanceSpanW, s * STANCE_SLOTS + BAR_GAP * (STANCE_SLOTS - 1))) / 2
    if visStanceCnt > 0 then
        stanceStartX = (totalW - stanceSpanW) / 2
    end
    local hoodSpanRef = math.max(stanceSpanW, s * 2 + BAR_GAP)
    local hoodW = math.min(totalW - math.max(18, math.floor(s * 0.65)), math.max(hoodSpanRef + 250, math.floor(totalW * 0.76)))
    if hoodW > totalW - 8 or hoodW < hoodSpanRef + 64 then
        hoodW = totalW
    end
    local hoodStartX = math.floor((totalW - hoodW) / 2)
    local hoodBottomY = lowerTopY - 4
    local hoodTopPad = math.max(20, BAR_TOP_H + BAR_PAD - 2)
    local hoodTopTarget = hasStanceRow and (stanceRowY + s + hoodTopPad) or (totalH)
    local hoodH = math.max(54, hoodTopTarget - hoodBottomY)
    if bar.stanceHood then
        bar.stanceHood:SetSize(hoodW, hoodH)
        bar.stanceHood:ClearAllPoints()
        bar.stanceHood:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", hoodStartX, hoodBottomY)
    end

    -- Ornate Bronze Banner Ribbon at peak of Stance Hood + Top Circular Paw Medallion
    if bar.stanceBannerTex then
        local banW = math.max(156, math.min(hoodW - 32, math.max(stanceSpanW + 64, math.floor(hoodW * 0.56))))
        local banH = math.max(22, math.min(32, math.floor(s * 0.66)))
        bar.stanceBannerTex:SetSize(banW, banH)
        bar.stanceBannerTex:ClearAllPoints()
        bar.stanceBannerTex:SetPoint("TOP", bar.stanceHood, "TOP", 0, -math.floor(banH * 0.25))
    end
    if bar.crestTop then
        local crestSz = math.max(44, math.min(64, math.floor(s * 1.24)))
        bar.crestTop:SetSize(crestSz, crestSz)
        bar.crestTop:ClearAllPoints()
        if bar.stanceBannerTex then
            bar.crestTop:SetPoint("BOTTOM", bar.stanceBannerTex, "TOP", 0, -math.floor(crestSz * 0.24))
        else
            bar.crestTop:SetPoint("BOTTOM", bar, "TOP", 0, -math.floor(crestSz * 0.24))
        end
    end

    -- Full-width painted druid branch garland spanning 100% of upper panel horizontal ridge
    if bar.topVines and bar.lowerBody then
        local vh = math.max(30, math.min(50, math.floor(s * 0.96)))
        bar.topVines:SetSize(totalW + 18, vh)
        bar.topVines:ClearAllPoints()
        bar.topVines:SetPoint("CENTER", bar.lowerBody, "TOP", 0, 2)
    end

    -- Hanging Crimson Paw Flag on upper-right interior of Stance Hood
    if bar.crimsonFlag then
        local rightSpace = (hoodStartX + hoodW) - (stanceStartX + stanceSpanW) - 10
        if rightSpace >= 42 then
            local flW = math.max(36, math.min(54, math.floor(rightSpace * 0.58)))
            local flH = math.floor(flW * 1.45)
            bar.crimsonFlag:SetSize(flW, flH)
            bar.crimsonFlag:ClearAllPoints()
            bar.crimsonFlag:SetPoint("TOPRIGHT", bar.stanceHood, "TOPRIGHT", -math.max(14, math.floor(hoodW * 0.05)), -math.max(12, math.floor(s * 0.34)))
            bar.crimsonFlag:Show()
        else
            bar.crimsonFlag:Hide()
        end
    end

    -- Leaf-trimmed Panther (left) & Sabretooth (right) medallions overlapping junction seams
    local wingSz = math.max(76, math.min(126, math.floor(s * 2.52)))
    local seamY = lowerTopY - math.floor(wingSz * 0.14)
    if bar.wingLeft then
        bar.wingLeft:SetSize(wingSz, wingSz)
        bar.wingLeft:ClearAllPoints()
        bar.wingLeft:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", math.max(-math.floor(wingSz * 0.52), hoodStartX - math.floor(wingSz * 0.82)), seamY)
    end
    if bar.wingRight then
        bar.wingRight:SetSize(wingSz, wingSz)
        bar.wingRight:ClearAllPoints()
        bar.wingRight:SetPoint("BOTTOMRIGHT", bar, "BOTTOMLEFT", math.min(totalW + math.floor(wingSz * 0.52), hoodStartX + hoodW + math.floor(wingSz * 0.82)), seamY)
    end

    -- Bottom diamond gem & subtle corner leaf flourishes on lowerBody
    if bar.bottomGem and bar.lowerBody then
        local gW = math.max(44, math.min(68, math.floor(s * 1.35)))
        local gH = math.floor(gW * 0.52)
        bar.bottomGem:SetSize(gW, gH)
        bar.bottomGem:ClearAllPoints()
        bar.bottomGem:SetPoint("CENTER", bar.lowerBody, "BOTTOM", 0, 1)
    end
    if bar.cornerLeaves then
        local lSz = math.max(30, math.min(48, math.floor(s * 0.96)))
        for _, lt in pairs(bar.cornerLeaves) do
            if lt then lt:SetSize(lSz, lSz) end
        end
    end

    if bar.rowDivider then
        if addedBars > 0 then
            local divY = extraBaseY + stepH - math.floor(BAR_ROW_GAP * 0.5)
            bar.rowDivider:ClearAllPoints()
            bar.rowDivider:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", BAR_PAD, divY)
            bar.rowDivider:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", -BAR_PAD, divY)
            bar.rowDivider:Show()
        else
            bar.rowDivider:Hide()
        end
    end

    local pbW = math.max(168, math.min(hoodW - 36, math.min(264, math.floor(rowSpanW * 0.48))))
    local pbX = math.floor((totalW - pbW) / 2)
    if bar.powerBar and bar.cpFrame then
        local pipGap = 4
        local pipW = math.floor((pbW - pipGap * 4) / 5)
        local cpRealW = pipW * 5 + pipGap * 4
        local cpX = math.floor((totalW - cpRealW) / 2)
        bar.powerBar:SetSize(pbW, 14)
        bar.powerBar:ClearAllPoints()
        bar.powerBar:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", pbX, powerY + 2)

        bar.cpFrame:SetSize(cpRealW, 6)
        bar.cpFrame:ClearAllPoints()
        bar.cpFrame:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", cpX, powerY + 18)
        for pi = 1, 5 do
            local pBg = bar.cpPips and bar.cpPips[pi] and bar.cpPips[pi].bg
            if pBg then
                pBg:SetSize(pipW, 5)
                pBg:ClearAllPoints()
                pBg:SetPoint("LEFT", bar.cpFrame, "LEFT", (pi - 1) * (pipW + pipGap), 0)
            end
        end
        if bar.trackerFrame then
            if bar.trackerFrame.SetFrameLevel then bar.trackerFrame:SetFrameLevel(baseLvl + 3) end
            local tSz = math.max(16, math.min(21, math.floor(pbW / 10)))
            if bar.trackerSlots then
                for ti = 1, #bar.trackerSlots do
                    bar.trackerSlots[ti]:SetSize(tSz, tSz)
                end
            end
            bar.trackerFrame:SetSize(pbW, tSz + 1)
            bar.trackerFrame:ClearAllPoints()
            bar.trackerFrame:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", pbX, powerY + 26)
        end
        if bar.powerBar.SetFrameLevel then bar.powerBar:SetFrameLevel(baseLvl + 3) end
        if bar.cpFrame.SetFrameLevel then bar.cpFrame:SetFrameLevel(baseLvl + 3) end
        UpdatePowerBar(true)
    end

    local trayPad = 3
    local function PlaceRowTray(tray, tx, ty, tw)
        if not tray then return end
        tray:ClearAllPoints()
        tray:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", tx - trayPad, ty - trayPad)
        tray:SetSize(tw + trayPad * 2, s + trayPad * 2)
        tray:Show()
    end

    if #visCat > 0 then
        local catSpanW = s * #visCat + BAR_GAP * (#visCat - 1)
        PlaceBarHeaderPair(bar.catHeader, bar.catHeaderLine, BAR_PAD, combatRowY, s, catSpanW, bar.catHeaderPaw)
        PlaceRowTray(bar.rowTrays and bar.rowTrays.cat, BAR_PAD, combatRowY, catSpanW)
    else
        if bar.catHeader then bar.catHeader:Hide() end
        if bar.catHeaderLine then bar.catHeaderLine:Hide() end
        if bar.catHeaderPaw then bar.catHeaderPaw:Hide() end
        if bar.rowTrays and bar.rowTrays.cat then bar.rowTrays.cat:Hide() end
    end

    local bearStartX = (#visCat > 0) and (BAR_PAD + #visCat * (s + BAR_GAP)) or BAR_PAD
    if #visBear > 0 then
        local bearSpanW = s * #visBear + BAR_GAP * (#visBear - 1)
        PlaceBarHeaderPair(bar.bearHeader, bar.bearHeaderLine, bearStartX, combatRowY, s, bearSpanW, bar.bearHeaderPaw)
        PlaceRowTray(bar.rowTrays and bar.rowTrays.bear, bearStartX, combatRowY, bearSpanW)
    else
        if bar.bearHeader then bar.bearHeader:Hide() end
        if bar.bearHeaderLine then bar.bearHeaderLine:Hide() end
        if bar.bearHeaderPaw then bar.bearHeaderPaw:Hide() end
        if bar.rowTrays and bar.rowTrays.bear then bar.rowTrays.bear:Hide() end
    end

    if #visBuff > 0 then
        local buffSpanW = s * #visBuff + BAR_GAP * (#visBuff - 1)
        PlaceBarHeaderPair(bar.buffHeader, bar.buffHeaderLine, BAR_PAD, buffRowY, s, buffSpanW, bar.buffHeaderPaw)
        PlaceRowTray(bar.rowTrays and bar.rowTrays.buff, BAR_PAD, buffRowY, buffSpanW)
    else
        if bar.buffHeader then bar.buffHeader:Hide() end
        if bar.buffHeaderLine then bar.buffHeaderLine:Hide() end
        if bar.buffHeaderPaw then bar.buffHeaderPaw:Hide() end
        if bar.rowTrays and bar.rowTrays.buff then bar.rowTrays.buff:Hide() end
    end

    for er = 1, TOTAL_EXTRA_BARS do
        local eh = bar.extraHeaders and bar.extraHeaders[er]
        local el = bar.extraHeaderLines and bar.extraHeaderLines[er]
        local ep = bar.extraHeaderPaws and bar.extraHeaderPaws[er]
        local et = bar.rowTrays and bar.rowTrays.extra and bar.rowTrays.extra[er]
        if er <= activeExtraRows then
            local rowY = extraBaseY + stepH * (er - 1)
            PlaceBarHeaderPair(eh, el, BAR_PAD, rowY, s, s * SLOTS_PER_ROW + BAR_GAP * (SLOTS_PER_ROW - 1), ep)
            PlaceRowTray(et, BAR_PAD, rowY, s * SLOTS_PER_ROW + BAR_GAP * (SLOTS_PER_ROW - 1))
        else
            if eh then eh:Hide() end
            if el then el:Hide() end
            if ep then ep:Hide() end
            if et then et:Hide() end
        end
    end

    if bar.stanceHeader then
        local hdrFont = math.max(8.5, math.min(11.0, s * 0.25))
        ApplyBarFiraFont(bar.stanceHeader, hdrFont, "bold")
        if bar.stanceHeader.SetWordWrap then bar.stanceHeader:SetWordWrap(false) end
        bar.stanceHeader:ClearAllPoints()
        if bar.stanceBannerTex then
            bar.stanceHeader:SetPoint("CENTER", bar.stanceBannerTex, "CENTER", 0, 1)
            bar.stanceHeader:SetWidth(math.max(120, (bar.stanceBannerTex.GetWidth and SafeNum(bar.stanceBannerTex:GetWidth()) or 180) - 24))
        else
            local stanceHdrW = math.max(stanceSpanW, 150)
            local stanceHdrX = (totalW - stanceHdrW) / 2
            bar.stanceHeader:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", stanceHdrX, stanceRowY + s + 5)
            bar.stanceHeader:SetWidth(stanceHdrW)
        end
        bar.stanceHeader:Show()
    end
    if bar.stanceHeaderLine then bar.stanceHeaderLine:Hide() end

    local catPosMap, bearPosMap, buffPosMap, stancePosMap = {}, {}, {}, {}
    for idx, vb in ipairs(visCat) do catPosMap[vb] = idx end
    for idx, vb in ipairs(visBear) do bearPosMap[vb] = idx end
    for idx, vb in ipairs(visBuff) do buffPosMap[vb] = idx end
    for idx, vb in ipairs(visStance) do stancePosMap[vb] = idx end

    for i = 1, #buttons do
        local b = buttons[i]
        if b.SetFrameLevel then b:SetFrameLevel(baseLvl + 3) end
        b:SetSize(s, s)
        b:ClearAllPoints()
        local isHidden = MDM.IsBuiltinHidden and MDM.IsBuiltinHidden(b) or false
        if isHidden then
            b:Hide()
        elseif b._spec.isStance then
            local col = stancePosMap[b] or b._spec.stanceIndex
            b:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", stanceStartX + (col - 1) * (s + BAR_GAP), stanceRowY)
            b:Show()
        elseif b._spec.isExtra then
            local row = b._spec.extraRow or 1
            local col = b._spec.extraCol or (((b._spec.extraIndex - 1) % SLOTS_PER_ROW) + 1)
            if row <= activeExtraRows then
                local rowY = extraBaseY + stepH * (row - 1)
                b:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", BAR_PAD + (col - 1) * (s + BAR_GAP), rowY)
                b:Show()
            else
                b:Hide()
            end
        elseif b._spec.isBuff then
            local col = buffPosMap[b] or b._spec.buffIndex
            b:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", BAR_PAD + (col - 1) * (s + BAR_GAP), buffRowY)
            b:Show()
        else
            if i <= CAT_SLOTS then
                local col = catPosMap[b] or i
                b:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", BAR_PAD + (col - 1) * (s + BAR_GAP), combatRowY)
            else
                local col = bearPosMap[b] or (i - CAT_SLOTS)
                b:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", bearStartX + (col - 1) * (s + BAR_GAP), combatRowY)
            end
            b:Show()
        end
    end

    if EnsureBarTopTools then
        EnsureBarTopTools(stanceStartX, stanceSpanW, stanceRowY, s, totalW, addedBars, hoodStartX, hoodW, pbX, pbW, powerY)
    end
end
MDM._LayoutBar = LayoutBar

-- ============================================================================
-- Interactive Keybind Capture Modal (/ldw bind [slot] or Right-Click any button)
-- ============================================================================

-- ============================================================================
-- Unified Midnight Obsidian Slate Theme (Matched to My Death Note Forever)
-- ============================================================================

local LDWTheme = {
    PALETTE = {
        bgWindow   = { 0.055, 0.071, 0.102, 0.98 }, -- #0e121a Midnight Obsidian Slate
        bgWell     = { 0.031, 0.039, 0.063, 0.98 }, -- #080a10 Recessed Table Well
        bgTile     = { 0.068, 0.086, 0.125, 0.94 }, -- #111620 Tile Surface
        border     = { 0.720, 0.780, 0.920, 0.16 }, -- Steel Hairline
        amber      = { 0.863, 0.655, 0.498, 1.00 }, -- #dca77f Amber Gold
        crimson    = { 0.788, 0.298, 0.341, 1.00 }, -- #c94c57 Crimson Ruby
        textDim    = { 0.820, 0.855, 0.920, 0.56 },
    },
    VARIANTS = {
        slate = {
            bg  = { 0.078, 0.098, 0.140, 0.94 }, bdr  = { 0.800, 0.850, 0.960, 0.24 },
            hBg = { 0.125, 0.155, 0.220, 0.98 }, hBdr = { 0.880, 0.920, 1.000, 0.46 },
            txt = { 0.960, 0.970, 0.990, 0.94 },
        },
        amber = {
            bg  = { 0.840, 0.630, 0.470, 1.00 }, bdr  = { 0.960, 0.790, 0.650, 1.00 },
            hBg = { 0.920, 0.720, 0.560, 1.00 }, hBdr = { 1.000, 0.880, 0.760, 1.00 },
            txt = { 0.055, 0.071, 0.102, 1.00 },
        },
        bronze = {
            bg  = { 0.160, 0.125, 0.100, 0.95 }, bdr  = { 0.863, 0.655, 0.498, 0.62 },
            hBg = { 0.220, 0.170, 0.130, 0.98 }, hBdr = { 0.940, 0.740, 0.580, 0.90 },
            txt = { 0.960, 0.860, 0.760, 1.00 },
        },
        emerald = {
            bg  = { 0.075, 0.185, 0.130, 0.94 }, bdr  = { 0.220, 0.760, 0.500, 0.65 },
            hBg = { 0.100, 0.240, 0.170, 0.98 }, hBdr = { 0.300, 0.880, 0.620, 0.92 },
            txt = { 0.860, 0.980, 0.920, 1.00 },
        },
        crimson = {
            bg  = { 0.220, 0.082, 0.095, 0.94 }, bdr  = { 0.820, 0.280, 0.320, 0.65 },
            hBg = { 0.300, 0.110, 0.128, 0.98 }, hBdr = { 0.960, 0.400, 0.440, 0.92 },
            txt = { 1.000, 0.910, 0.920, 1.00 },
        },
    },
}

function LDWTheme.ApplyFont(fs, weight, size)
    if not fs then return end
    local path = (weight == "bold") and LDW_UI.fontBold or LDW_UI.fontMed
    local sz = size and math.floor(size + 0.5) or 12
    if fs.SetFont then pcall(fs.SetFont, fs, path, sz, "") end
    if fs.SetShadowOffset then pcall(fs.SetShadowOffset, fs, 0, 0) end
    if fs.SetShadowColor then pcall(fs.SetShadowColor, fs, 0, 0, 0, 0) end
end

function LDWTheme.ApplyBackdrop(frame, bgR, bgG, bgB, bgA, bR, bG, bB, bA, edgeSize)
    if not frame or not frame.SetBackdrop then return end
    frame:SetBackdrop({
        bgFile   = TEX_WHITE,
        edgeFile = TEX_WHITE,
        tile     = false,
        edgeSize = edgeSize or 1,
        insets   = { left = 1, right = 1, top = 1, bottom = 1 },
    })
    if frame.SetBackdropColor then frame:SetBackdropColor(bgR, bgG, bgB, bgA or 0.97) end
    if frame.SetBackdropBorderColor then frame:SetBackdropBorderColor(bR, bG, bB, bA or 0.18) end
end

function LDWTheme.ApplyGlassSkin(frame, cropRightOnly)
    local p = LDWTheme.PALETTE
    LDWTheme.ApplyBackdrop(frame, p.bgWindow[1], p.bgWindow[2], p.bgWindow[3], 1.0, p.border[1], p.border[2], p.border[3], 0.24, 1)
    if frame.CreateTexture then
        if not frame._euiSolidUnderlay then
            local solid = frame:CreateTexture(nil, "BACKGROUND", nil, -8)
            solid:SetPoint("TOPLEFT", 1, -1)
            solid:SetPoint("BOTTOMRIGHT", -1, 1)
            if solid.SetColorTexture then
                solid:SetColorTexture(0.042, 0.054, 0.082, 1.0)
            else
                solid:SetTexture(TEX_WHITE)
                if solid.SetVertexColor then solid:SetVertexColor(0.042, 0.054, 0.082, 1.0) end
            end
            frame._euiSolidUnderlay = solid
        end
        local bg = frame:CreateTexture(nil, "BACKGROUND", nil, 0)
        bg:SetAllPoints(frame)
        bg:SetTexture(LDW_UI.foreverBg)
        if cropRightOnly then
            bg:SetTexCoord(0.2291, 1.0, 0.0, 1.0)
        else
            bg:SetTexCoord(0, 1, 0, 1)
        end
        frame._euiBg = bg
    end
end

function MDM.PrepareDialogWindow(f)
    if not f then return end
    if f.SetToplevel then pcall(f.SetToplevel, f, true) end
    if f.HookScript and not f._mdmRaiseHooked then
        f._mdmRaiseHooked = true
        f:HookScript("OnMouseDown", function(self)
            if self.Raise then pcall(self.Raise, self) end
        end)
        f:HookScript("OnShow", function(self)
            if self.Raise then pcall(self.Raise, self) end
        end)
    end
end

function MDM.CloseOtherDialogs(keepName)
    for _, gName in ipairs({
        "LookDruWarSettingsFrame",
        "LookDruWarBuilderFrame",
        "LookDruWarUFSettingsFrame",
    }) do
        if gName ~= keepName then
            local w = _G[gName]
            if w and w.IsShown and w:IsShown() and w.Hide then
                w:Hide()
            end
        end
    end
end

function LDWTheme.ApplyWellSkin(frame)
    local p = LDWTheme.PALETTE
    LDWTheme.ApplyBackdrop(frame, p.bgWell[1], p.bgWell[2], p.bgWell[3], p.bgWell[4], p.border[1], p.border[2], p.border[3], 0.16, 1)
end

function LDWTheme.CreatePillBtn(parent, opts, onClick, tooltipText)
    opts = opts or {}
    local b = CreateFrame("Button", nil, parent, BACKDROP_TEMPLATE)
    b:SetSize(opts.width or 96, opts.height or 24)
    b._variant = opts.variant or "slate"
    b._fontSize = opts.fontSize or 11
    b._weight = opts.fontWeight or "semibold"
    local fs = b:CreateFontString(nil, "OVERLAY")
    fs:SetPoint("LEFT", 6, 0)
    fs:SetPoint("RIGHT", -6, 0)
    fs:SetJustifyH("CENTER")
    if fs.SetWordWrap then fs:SetWordWrap(false) end
    LDWTheme.ApplyFont(fs, b._weight, b._fontSize)
    fs:SetText(opts.text or "")
    b.label = fs

    if opts.icon and b.CreateTexture then
        local ic = b:CreateTexture(nil, "ARTWORK")
        local iSz = opts.iconSize or math.max(10, (opts.height or 24) - 10)
        ic:SetSize(iSz, iSz)
        ic:SetPoint("CENTER", 0, 0)
        ic:SetTexture(opts.icon)
        b._icon = ic
        if (opts.text or "") == "" then fs:Hide() end
    end

    local function UpdateState(hovered)
        local pal = LDWTheme.VARIANTS[b._variant] or LDWTheme.VARIANTS.slate
        local bg = hovered and pal.hBg or pal.bg
        local bd = hovered and pal.hBdr or pal.bdr
        LDWTheme.ApplyBackdrop(b, bg[1], bg[2], bg[3], bg[4], bd[1], bd[2], bd[3], bd[4], 1)
        if b.label and b.label.SetTextColor then
            b.label:SetTextColor(pal.txt[1], pal.txt[2], pal.txt[3], pal.txt[4])
        end
        if b._icon and b._icon.SetVertexColor then
            b._icon:SetVertexColor(pal.txt[1], pal.txt[2], pal.txt[3], 0.92)
        end
    end
    b.SetVariant = function(self, v) self._variant = v or "slate"; UpdateState(self._hovered) end
    b.SetPillText = function(self, t)
        if self.label then
            self.label:SetText(t or "")
            LDWTheme.ApplyFont(self.label, self._weight, self._fontSize)
        end
    end
    b:SetScript("OnEnter", function(self)
        self._hovered = true; UpdateState(true)
        if tooltipText and GameTooltip then
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:AddLine(tooltipText, 1, 1, 1, true)
            GameTooltip:Show()
        end
    end)
    b:SetScript("OnLeave", function(self)
        self._hovered = false; UpdateState(false)
        if GameTooltip then GameTooltip:Hide() end
    end)
    if onClick then b:SetScript("OnClick", onClick) end
    UpdateState(false)
    return b
end

function LDWTheme.CreateCloseBtn(parent, size, onClick)
    local b = LDWTheme.CreatePillBtn(parent, {
        width = size or 24, height = size or 24, variant = "slate", icon = LDW_UI.close,
        iconSize = math.max(10, math.floor((size or 24) * 0.46)), text = "",
    }, onClick, "Закрыть окно")
    b:HookScript("OnEnter", function(self) self:SetVariant("crimson") end)
    b:HookScript("OnLeave", function(self) self:SetVariant("slate") end)
    return b
end

function LDWTheme.CreateSearchInput(parent, opts)
    opts = opts or {}
    local box = CreateFrame("EditBox", opts.name, parent, BACKDROP_TEMPLATE)
    box:SetSize(opts.width or 170, opts.height or 26)
    box:SetAutoFocus(false)
    box:SetMaxLetters(opts.maxLetters or 40)
    box:SetTextInsets(24, 22, 0, 0)
    LDWTheme.ApplyWellSkin(box)
    LDWTheme.ApplyFont(box, "regular", 11.5)
    if box.SetTextColor then box:SetTextColor(1, 1, 1, 0.96) end
    if box.CreateTexture then
        local ic = box:CreateTexture(nil, "ARTWORK")
        ic:SetSize(12, 12); ic:SetPoint("LEFT", 7, 0); ic:SetTexture(LDW_UI.filter)
        if ic.SetVertexColor then ic:SetVertexColor(1, 1, 1, 0.45) end
    end
    local hint = box:CreateFontString(nil, "OVERLAY")
    hint:SetPoint("LEFT", 24, 0); hint:SetPoint("RIGHT", -22, 0); hint:SetJustifyH("LEFT")
    LDWTheme.ApplyFont(hint, "regular", 11)
    hint:SetTextColor(1, 1, 1, 0.42)
    hint:SetText(opts.placeholder or "Поиск...")
    box._hint = hint
    box:SetScript("OnTextChanged", function(self)
        local t = self:GetText() or ""
        if t ~= "" then hint:Hide() else hint:Show() end
        if opts.onChanged then opts.onChanged(t) end
    end)
    box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    return box
end

local bindModal
OpenBindModal = function(slotId)
    local sid = SafeNum(slotId) or 1
    if sid < 1 or sid > #buttons then sid = 1 end
    if InCombatLockdown and InCombatLockdown() then
        PrintMsg("Нельзя назначать клавишу в бою.")
        return
    end
    if not bindModal then
        local f = CreateFrame("Frame", "LookDruWarBindModal", UIParent, BACKDROP_TEMPLATE)
        f:SetSize(400, 176)
        f:SetPoint("CENTER", UIParent, "CENTER", 0, 80)
        f:SetFrameStrata("FULLSCREEN_DIALOG")
        f:EnableMouse(true)
        if f.EnableKeyboard then f:EnableKeyboard(true) end
        if f.SetPropagateKeyboardInput then pcall(f.SetPropagateKeyboardInput, f, false) end
        LDWTheme.ApplyGlassSkin(f, true)

        local title = f:CreateFontString(nil, "OVERLAY")
        title:SetPoint("TOPLEFT", 16, -14)
        title:SetPoint("TOPRIGHT", -44, -14)
        title:SetJustifyH("LEFT")
        LDWTheme.ApplyFont(title, "bold", 15)
        f.title = title

        local closeB = LDWTheme.CreateCloseBtn(f, 22, function() f:Hide() end)
        closeB:SetPoint("TOPRIGHT", -10, -10)

        local curTxt = f:CreateFontString(nil, "OVERLAY")
        curTxt:SetPoint("TOP", 0, -52)
        LDWTheme.ApplyFont(curTxt, "semibold", 12)
        f.curTxt = curTxt

        local hintTxt = f:CreateFontString(nil, "OVERLAY")
        hintTxt:SetPoint("TOP", curTxt, "BOTTOM", 0, -10)
        hintTxt:SetWidth(360)
        hintTxt:SetJustifyH("CENTER")
        LDWTheme.ApplyFont(hintTxt, "regular", 11)
        hintTxt:SetTextColor(1, 1, 1, 0.65)
        hintTxt:SetText("Нажмите любую клавишу (или Shift/Ctrl/Alt + клавиша)\n|cffdca77fESC — отмена   |   Backspace — очистить|r")

        local errTxt = f:CreateFontString(nil, "OVERLAY")
        errTxt:SetPoint("BOTTOM", 0, 14)
        errTxt:SetWidth(360)
        errTxt:SetJustifyH("CENTER")
        LDWTheme.ApplyFont(errTxt, "semibold", 11)
        errTxt:SetText("")
        f.errTxt = errTxt

        local IGNORED_KEYS = {
            LSHIFT = true, RSHIFT = true, LCTRL = true, RCTRL = true,
            LALT = true, RALT = true, UNKNOWN = true,
        }

        f:SetScript("OnKeyDown", function(self, key)
            if IsSecret(key) or type(key) ~= "string" or IGNORED_KEYS[key] then return end
            if key == "ESCAPE" then
                self:Hide()
                return
            end
            if key == "BACKSPACE" or key == "DELETE" then
                ClearHotkey(self._targetSlot or 1)
                self:Hide()
                return
            end
            local prefix = ""
            if IsAltKeyDown and SafeBool(IsAltKeyDown()) == true then prefix = prefix .. "ALT-" end
            if IsControlKeyDown and SafeBool(IsControlKeyDown()) == true then prefix = prefix .. "CTRL-" end
            if IsShiftKeyDown and SafeBool(IsShiftKeyDown()) == true then prefix = prefix .. "SHIFT-" end
            local fullKey = prefix .. key:upper()
            local ok, err = TryBindHotkey(fullKey, self._targetSlot or 1)
            if ok then
                self:Hide()
            else
                self.errTxt:SetText("|cffff4455" .. (err or "Клавиша занята!") .. "|r")
            end
        end)
        f:Hide()
        bindModal = f
    end

    local db = InitDB()
    bindModal._targetSlot = sid
    bindModal.title:SetText("|cffdca77fMy Druid Macro Forever|r — " .. SLOT_SPECS[sid].title)
    bindModal.curTxt:SetText("Текущая клавиша: |cffdca77f" .. (db.hotkeys[sid] or "Не назначена") .. "|r")
    bindModal.errTxt:SetText("")
    bindModal:Show()
end

-- ============================================================================
-- Settings Panel (3 Panel Skins + Layout Options, Obsidian Slate Theme)
-- ============================================================================

local settingsFrame, minimapBtn
local OpenSettingsFrame, OpenBuilderFrame, RefreshSettingsUI

local function SetPanelSkin(skinId)
    if MDM.SKIN_COMPAT_MAP and MDM.SKIN_COMPAT_MAP[skinId] then
        skinId = MDM.SKIN_COMPAT_MAP[skinId]
    end
    if not PANEL_SKINS[skinId] then return false end
    local db = InitDB()
    db.skin = skinId
    db.ufSkin = "auto"
    ApplyPanelSkin()
    if MDM.ApplyUnitFrameSkin then
        MDM.ApplyUnitFrameSkin()
    end
    -- Тема — общая для сборки: сообщаем движку MyDruidUIForever, чтобы он
    -- перекрасил окна/колодцы/кнопки и разослал тему остальным аддонам.
    -- Без этого смена темы в MDM красила только панель макросов и баффы.
    -- Guard: MDU.ApplySuiteTheme сам вызывает SetPanelSkin — без флага
    -- получился бы бесконечный цикл MDU -> MDM -> MDU.
    if not MDM._applyingTheme then
        if _G.MyDruidUIForeverAPI and _G.MyDruidUIForeverAPI.ApplyTheme then
            MDM._applyingTheme = true
            pcall(_G.MyDruidUIForeverAPI.ApplyTheme, skinId)
            MDM._applyingTheme = nil
        elseif _G.MyBuffsForeverAPI and _G.MyBuffsForeverAPI.ApplyThemePreset then
            pcall(_G.MyBuffsForeverAPI.ApplyThemePreset, skinId)
        end
    end
    if RefreshSettingsUI then RefreshSettingsUI() end
    PrintMsg("Выбран скин панели: |cffdca77f" .. PANEL_SKINS[skinId].name .. "|r")
    return true
end

SetAddedExtraBars = function(count)
    if InCombatLockdown and InCombatLockdown() then
        PrintMsg("Нельзя добавлять или убирать панели в бою.")
        return false
    end
    local db = InitDB()
    local nextVal = ClampAddedBars(count)
    db.addedExtraBars = nextVal
    LayoutBar(db.size)
    ApplyPanelSkin()
    ApplySecureMacro()
    UpdateCooldownVisuals(true)
    if builderFrame then
        local maxBars = 1 + nextVal
        if (builderFrame._selectedExtraBar or 1) > maxBars then
            builderFrame._selectedExtraBar = maxBars
        end
        if RefreshBuilderUI then RefreshBuilderUI() end
    end
    if RefreshSettingsUI then RefreshSettingsUI() end
    return true
end

EnsureBarTopTools = function(stanceStartX, stanceSpanW, stanceRowY, s, totalW, addedBars, hoodStartX, hoodW, pbX, pbW, powerY)
    if not LDWTheme or not LDWTheme.CreatePillBtn then return end
    if not bar._topToolsReady then
        bar._topToolsReady = true
        local bookPill = LDWTheme.CreatePillBtn(bar, {
            width = 58, height = 20, text = "Книга", variant = "amber", fontSize = 10,
        }, function()
            OpenBuilderFrame()
        end, "Открыть Книгу заклинаний и сборок (/ldw book)")
        local gearPill = LDWTheme.CreatePillBtn(bar, {
            width = 58, height = 20, text = "Настр.", variant = "slate", fontSize = 10,
        }, function()
            OpenSettingsFrame()
        end, "Настройки панели (/ldw config)")

        local panelsLbl = bar:CreateFontString(nil, "OVERLAY")
        ApplyBarFiraFont(panelsLbl, 9.0, "bold")
        panelsLbl:SetTextColor(0.96, 0.84, 0.60, 0.94)
        panelsLbl:SetJustifyH("RIGHT")

        local minusPill = LDWTheme.CreatePillBtn(bar, {
            width = 18, height = 18, text = "-", variant = "slate", fontSize = 11,
        }, function()
            local db2 = InitDB()
            SetAddedExtraBars((db2.addedExtraBars or 0) - 1)
        end, "Убрать верхнюю пустую панель")

        local plusPill = LDWTheme.CreatePillBtn(bar, {
            width = 18, height = 18, text = "+", variant = "amber", fontSize = 11,
        }, function()
            local db2 = InitDB()
            SetAddedExtraBars((db2.addedExtraBars or 0) + 1)
        end, "Добавить ещё одну пустую панель сверху (до 5)")

        bar.bookPill = bookPill
        bar.gearPill = gearPill
        bar.panelsLbl = panelsLbl
        bar.panelsMinusPill = minusPill
        bar.panelsPlusPill = plusPill
    end

    local baseLvl = (bar.GetFrameLevel and SafeNum(bar:GetFrameLevel())) or 1
    for _, wdg in ipairs({ bar.bookPill, bar.gearPill, bar.panelsMinusPill, bar.panelsPlusPill }) do
        if wdg and wdg.SetFrameLevel then wdg:SetFrameLevel(baseLvl + 3) end
    end

    local hX = hoodStartX or 0
    local hW = hoodW or totalW
    local hPad = math.min(16, math.max(10, math.floor(s * 0.34)))
    local hoodLeftIn = hX + hPad
    local hoodRightIn = hX + hW - hPad
    local leftAvail = stanceStartX - hoodLeftIn - 6
    local bookY = stanceRowY + math.max(12, math.floor(s * 0.62))

    if leftAvail >= 110 then
        local bw = math.min(58, math.max(48, math.floor((leftAvail - 4) / 2)))
        bar.bookPill:SetSize(bw, 20); bar.bookPill:SetPillText("Книга")
        bar.gearPill:SetSize(bw, 20); bar.gearPill:SetPillText("Настр.")
        bar.bookPill:ClearAllPoints(); bar.bookPill:SetPoint("LEFT", bar, "BOTTOMLEFT", hoodLeftIn, bookY); bar.bookPill:Show()
        bar.gearPill:ClearAllPoints(); bar.gearPill:SetPoint("LEFT", bar.bookPill, "RIGHT", 4, 0); bar.gearPill:Show()
    elseif leftAvail >= 70 then
        local bw = math.min(46, math.max(32, math.floor((leftAvail - 4) / 2)))
        bar.bookPill:SetSize(bw, 19); bar.bookPill:SetPillText("Кн.")
        bar.gearPill:SetSize(bw, 19); bar.gearPill:SetPillText("Наст.")
        bar.bookPill:ClearAllPoints(); bar.bookPill:SetPoint("LEFT", bar, "BOTTOMLEFT", hoodLeftIn, bookY); bar.bookPill:Show()
        bar.gearPill:ClearAllPoints(); bar.gearPill:SetPoint("LEFT", bar.bookPill, "RIGHT", 3, 0); bar.gearPill:Show()
    elseif leftAvail >= 40 then
        bar.bookPill:SetSize(20, 18); bar.bookPill:SetPillText("К")
        bar.gearPill:SetSize(20, 18); bar.gearPill:SetPillText("Н")
        bar.bookPill:ClearAllPoints(); bar.bookPill:SetPoint("LEFT", bar, "BOTTOMLEFT", hoodLeftIn, bookY); bar.bookPill:Show()
        bar.gearPill:ClearAllPoints(); bar.gearPill:SetPoint("LEFT", bar.bookPill, "RIGHT", 3, 0); bar.gearPill:Show()
    else
        bar.bookPill:Hide()
        bar.gearPill:Hide()
    end

    -- Place extra-row +/- toggle cleanly inside bottom-right of stanceHood below hanging crimson banner
    local pEnd = (pbX and pbW) and (pbX + pbW + 10) or (stanceStartX + stanceSpanW + 8)
    local rightAvail = hoodRightIn - pEnd
    local toolsRightY = (powerY or (stanceRowY - 30)) + 10
    if rightAvail >= 82 then
        bar.panelsPlusPill:SetSize(18, 18); bar.panelsMinusPill:SetSize(18, 18)
        bar.panelsPlusPill:ClearAllPoints(); bar.panelsPlusPill:SetPoint("RIGHT", bar, "BOTTOMLEFT", hoodRightIn, toolsRightY); bar.panelsPlusPill:Show()
        bar.panelsMinusPill:ClearAllPoints(); bar.panelsMinusPill:SetPoint("RIGHT", bar.panelsPlusPill, "LEFT", -3, 0); bar.panelsMinusPill:Show()
        bar.panelsLbl:ClearAllPoints(); bar.panelsLbl:SetPoint("RIGHT", bar.panelsMinusPill, "LEFT", -4, 0)
        bar.panelsLbl:SetText("Доп: " .. tostring(addedBars or 0) .. "/5"); bar.panelsLbl:Show()
    elseif rightAvail >= 58 then
        bar.panelsPlusPill:SetSize(17, 17); bar.panelsMinusPill:SetSize(17, 17)
        bar.panelsPlusPill:ClearAllPoints(); bar.panelsPlusPill:SetPoint("RIGHT", bar, "BOTTOMLEFT", hoodRightIn, toolsRightY); bar.panelsPlusPill:Show()
        bar.panelsMinusPill:ClearAllPoints(); bar.panelsMinusPill:SetPoint("RIGHT", bar.panelsPlusPill, "LEFT", -2, 0); bar.panelsMinusPill:Show()
        bar.panelsLbl:ClearAllPoints(); bar.panelsLbl:SetPoint("RIGHT", bar.panelsMinusPill, "LEFT", -3, 0)
        bar.panelsLbl:SetText(tostring(addedBars or 0) .. "/5"); bar.panelsLbl:Show()
    elseif rightAvail >= 36 then
        bar.panelsLbl:Hide()
        bar.panelsPlusPill:SetSize(16, 16); bar.panelsMinusPill:SetSize(16, 16)
        bar.panelsPlusPill:ClearAllPoints(); bar.panelsPlusPill:SetPoint("RIGHT", bar, "BOTTOMLEFT", hoodRightIn, toolsRightY); bar.panelsPlusPill:Show()
        bar.panelsMinusPill:ClearAllPoints(); bar.panelsMinusPill:SetPoint("RIGHT", bar.panelsPlusPill, "LEFT", -2, 0); bar.panelsMinusPill:Show()
    else
        bar.panelsLbl:Hide()
        bar.panelsMinusPill:Hide()
        bar.panelsPlusPill:Hide()
    end
end

local function CreateActionPill(parent, w, h, text, onClick, variantOrBg)
    local variant = (type(variantOrBg) == "string") and variantOrBg or "slate"
    return LDWTheme.CreatePillBtn(parent, {
        width = w, height = h, text = text, variant = variant, fontSize = 11,
    }, onClick)
end

RefreshSettingsUI = function()
    if not settingsFrame then return end
    local db = InitDB()
    for i = 1, #PANEL_SKIN_ORDER do
        local sid = PANEL_SKIN_ORDER[i]
        local card = settingsFrame.skinCards[i]
        local active = (db.skin == sid)
        if card and card.SetBackdropBorderColor then
            if active then
                card:SetBackdropBorderColor(0.863, 0.655, 0.498, 1.0)
                if card.SetBackdropColor then card:SetBackdropColor(0.863, 0.655, 0.498, 0.14) end
            else
                card:SetBackdropBorderColor(0.720, 0.780, 0.920, 0.16)
                if card.SetBackdropColor then card:SetBackdropColor(0.031, 0.039, 0.063, 0.98) end
            end
        end
        if card and card.statusTxt then
            card.statusTxt:SetText(active and "|cff4ade80Активен|r" or "|cff8c96a8Выбрать|r")
        end
    end
    local added = ClampAddedBars(db.addedExtraBars)
    if settingsFrame.extraBarsTxt then
        settingsFrame.extraBarsTxt:SetText("Доп. пустые панели сверху: |cffdca77f+" .. tostring(added) .. " из 5|r |cff8c96a8(над 3-й строкой)|r")
    end
    if settingsFrame.extraBarBtns then
        for bi = 0, MAX_ADDED_BARS do
            local pb = settingsFrame.extraBarBtns[bi]
            if pb and pb.SetVariant then
                pb:SetVariant((bi == added) and "amber" or "slate")
            end
        end
    end
    if settingsFrame.sizeTxt then
        settingsFrame.sizeTxt:SetText("Размер кнопок: |cffdca77f" .. tostring(db.size) .. " px|r")
    end
    if settingsFrame.bookScaleTxt then
        local pct = math.floor((db.bookScale or 1.0) * 100 + 0.5)
        settingsFrame.bookScaleTxt:SetText("Масштаб книги: |cffdca77f" .. tostring(pct) .. "%|r")
    end
    if settingsFrame.lockBtn then
        settingsFrame.lockBtn:SetPillText(db.locked and "Позиция: Закреплена" or "Позиция: Свободна")
        settingsFrame.lockBtn:SetVariant(db.locked and "bronze" or "slate")
    end
    if settingsFrame.visBtn then
        local shown = (bar.IsShown and bar:IsShown())
        settingsFrame.visBtn:SetPillText(shown and "Панель: Показана" or "Панель: Скрыта")
        settingsFrame.visBtn:SetVariant(shown and "slate" or "crimson")
    end
    if settingsFrame.hintBtn then
        settingsFrame.hintBtn:SetPillText(db.hintGlow and "ДПС-хинт: Вкл" or "ДПС-хинт: Выкл")
        settingsFrame.hintBtn:SetVariant(db.hintGlow and "amber" or "slate")
    end
    if settingsFrame.powerBarBtn then
        local on = (db.showPowerBar ~= false)
        settingsFrame.powerBarBtn:SetPillText(on and "Энергия: Вкл" or "Энергия: Выкл")
        settingsFrame.powerBarBtn:SetVariant(on and "amber" or "slate")
    end
    if settingsFrame.trackerBtn then
        local tOn = (db.showTracker ~= false)
        settingsFrame.trackerBtn:SetPillText(tOn and "Трекер: Вкл" or "Трекер: Выкл")
        settingsFrame.trackerBtn:SetVariant(tOn and "amber" or "slate")
    end
    if settingsFrame.ufBtn then
        local ufOn = (db.showUnitFrames ~= false)
        settingsFrame.ufBtn:SetPillText(ufOn and "Портреты: Вкл" or "Портреты: Выкл")
        settingsFrame.ufBtn:SetVariant(ufOn and "amber" or "slate")
    end
    if settingsFrame.interruptBtn then
        local intOn = (db.interruptGlow ~= false)
        settingsFrame.interruptBtn:SetPillText(intOn and "Сбитие каста: Вкл" or "Сбитие каста: Выкл")
        settingsFrame.interruptBtn:SetVariant(intOn and "amber" or "slate")
    end
    if settingsFrame.npBtn then
        local npOn = (db.showNameplates ~= false)
        settingsFrame.npBtn:SetPillText(npOn and "Плейты врагов: Вкл" or "Плейты врагов: Выкл")
        settingsFrame.npBtn:SetVariant(npOn and "amber" or "slate")
    end
    if settingsFrame.restoreBuiltinsBtn then
        local hidList = MDM.GetHiddenBuiltinList and MDM.GetHiddenBuiltinList() or {}
        local hCnt = #hidList
        settingsFrame.restoreBuiltinsBtn:SetPillText(hCnt > 0 and ("Вернуть кнопки (" .. tostring(hCnt) .. ")") or "Кнопки: Все на месте")
        settingsFrame.restoreBuiltinsBtn:SetVariant(hCnt > 0 and "emerald" or "slate")
    end
    if settingsFrame.blizzBtn then
        local hBlizz = (db.hideBlizzardBars ~= false)
        settingsFrame.blizzBtn:SetPillText(hBlizz and "Панели Blizz: Скрыты" or "Панели Blizz: Вкл")
        settingsFrame.blizzBtn:SetVariant(hBlizz and "amber" or "slate")
    end
end
MDM._RefreshSettingsUI = RefreshSettingsUI

OpenSettingsFrame = function()
    if not settingsFrame then
        local sDb = InitDB()
        local f = CreateFrame("Frame", "LookDruWarSettingsFrame", UIParent, BACKDROP_TEMPLATE)
        f:SetSize(SETTINGS_WIN_W, SETTINGS_WIN_H)
        local sPt = type(sDb.settingsPoint) == "table" and type(sDb.settingsPoint[1]) == "string" and sDb.settingsPoint or nil
        if sPt then
            f:SetPoint(sPt[1], _G[sPt[2]] or UIParent, sPt[3] or sPt[1], SafeNum(sPt[4]) or 0, SafeNum(sPt[5]) or 0)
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
                InitDB().settingsPoint = { p, "UIParent", rp, math.floor((SafeNum(x) or 0) + 0.5), math.floor((SafeNum(y) or 0) + 0.5) }
            end
        end)
        LDWTheme.ApplyGlassSkin(f, true)
        MDM.PrepareDialogWindow(f)

        local title = f:CreateFontString(nil, "OVERLAY")
        title:SetPoint("TOPLEFT", 16, -14)
        LDWTheme.ApplyFont(title, "bold", 17)
        title:SetText("|cffffffffНастройки панели|r")

        local subTitle = f:CreateFontString(nil, "OVERLAY")
        subTitle:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -2)
        LDWTheme.ApplyFont(subTitle, "regular", 11)
        subTitle:SetTextColor(1, 1, 1, 0.53)
        subTitle:SetText("Скины панели, дополнительные ряды и масштаб")

        local closeBtn = LDWTheme.CreateCloseBtn(f, 24, function() f:Hide() end)
        closeBtn:SetPoint("TOPRIGHT", -12, -12)

        local skinHdr = f:CreateFontString(nil, "OVERLAY")
        skinHdr:SetPoint("TOPLEFT", 16, -62)
        LDWTheme.ApplyFont(skinHdr, "bold", 11)
        skinHdr:SetTextColor(1, 1, 1, 0.56)
        local skinCount = #PANEL_SKIN_ORDER
        local skM10, skM100 = skinCount % 10, skinCount % 100
        local skWord = "ВАРИАНТОВ"
        if skM10 == 1 and skM100 ~= 11 then
            skWord = "ВАРИАНТ"
        elseif skM10 >= 2 and skM10 <= 4 and (skM100 < 12 or skM100 > 14) then
            skWord = "ВАРИАНТА"
        end
        skinHdr:SetText("РАСТРОВЫЙ СКИН ПАНЕЛИ (" .. tostring(skinCount) .. " " .. skWord .. ")")

        -- Сетка 3 x 3: девять тем умещаются выше первого нижнего контрола (-306),
        -- иначе карточки наезжают на кнопки размера/масштаба и перехватывают их клики.
        local SKIN_COLS, SKIN_CARD_W, SKIN_CARD_H = 3, 116, 62
        local SKIN_GAP_X, SKIN_GAP_Y, SKIN_TOP = 8, 8, -82
        f.skinCards = {}
        for i = 1, skinCount do
            local sid = PANEL_SKIN_ORDER[i]
            local skin = PANEL_SKINS[sid]
            local col = (i - 1) % SKIN_COLS
            local row = math.floor((i - 1) / SKIN_COLS)
            local card = CreateFrame("Button", nil, f, BACKDROP_TEMPLATE)
            card:SetSize(SKIN_CARD_W, SKIN_CARD_H)
            card:SetPoint("TOPLEFT", 16 + col * (SKIN_CARD_W + SKIN_GAP_X), SKIN_TOP - row * (SKIN_CARD_H + SKIN_GAP_Y))
            LDWTheme.ApplyWellSkin(card)

            local thumbFrame = CreateFrame("Frame", nil, card, BACKDROP_TEMPLATE)
            thumbFrame:SetSize(SKIN_CARD_W - 12, 24)
            thumbFrame:SetPoint("TOPLEFT", 6, -6)
            LDWTheme.ApplyBackdrop(thumbFrame, skin.barBg[1], skin.barBg[2], skin.barBg[3], 0.96, skin.barEdge[1], skin.barEdge[2], skin.barEdge[3], 0.72, 1)

            local sw1 = thumbFrame:CreateTexture(nil, "ARTWORK")
            sw1:SetPoint("TOPLEFT", 2, -2)
            sw1:SetPoint("BOTTOMRIGHT", -2, 2)
            if skin.artTex then
                sw1:SetTexture(skin.artTex)
            elseif sw1.SetColorTexture then
                sw1:SetColorTexture(skin.barEdge[1], skin.barEdge[2], skin.barEdge[3], 1)
            end
            card.previewTex = sw1

            local cName = card:CreateFontString(nil, "OVERLAY")
            cName:SetPoint("TOPLEFT", 6, -34)
            cName:SetWidth(SKIN_CARD_W - 12)
            cName:SetJustifyH("LEFT")
            if cName.SetWordWrap then cName:SetWordWrap(false) end
            LDWTheme.ApplyFont(cName, "bold", 9.2)
            cName:SetText("|cffffffff" .. skin.name .. "|r")
            card.nameTxt = cName

            local st = card:CreateFontString(nil, "OVERLAY")
            st:SetPoint("BOTTOMLEFT", 6, 6)
            st:SetWidth(SKIN_CARD_W - 12)
            st:SetJustifyH("LEFT")
            LDWTheme.ApplyFont(st, "semibold", 8.2)
            card.statusTxt = st

            card:SetScript("OnClick", function() SetPanelSkin(sid) end)
            if GameTooltip then
                card:SetScript("OnEnter", function(self)
                    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                    GameTooltip:AddLine(tostring(skin.name or sid), 1, 0.86, 0.42)
                    if skin.desc then
                        GameTooltip:AddLine(tostring(skin.desc), 0.92, 0.92, 0.92, true)
                    end
                    GameTooltip:Show()
                end)
                card:SetScript("OnLeave", function()
                    if GameTooltip then GameTooltip:Hide() end
                end)
            end
            f.skinCards[i] = card
        end

        local extraBarsTxt = f:CreateFontString(nil, "OVERLAY")
        extraBarsTxt:SetPoint("TOPLEFT", 16, -306)
        LDWTheme.ApplyFont(extraBarsTxt, "semibold", 11.5)
        f.extraBarsTxt = extraBarsTxt

        f.extraBarBtns = {}
        for bi = 0, MAX_ADDED_BARS do
            local label = (bi == 0) and "0" or ("+" .. tostring(bi))
            local pb = CreateActionPill(f, 56, 24, label, function()
                SetAddedExtraBars(bi)
            end, "slate")
            pb:SetPoint("TOPLEFT", 16 + bi * 61.5, -326)
            f.extraBarBtns[bi] = pb
        end

        local sizeTxt = f:CreateFontString(nil, "OVERLAY")
        sizeTxt:SetPoint("TOPLEFT", 16, -362)
        LDWTheme.ApplyFont(sizeTxt, "semibold", 11.5)
        f.sizeTxt = sizeTxt

        local presets = { 36, 42, 48, 56 }
        for pi = 1, #presets do
            local szVal = presets[pi]
            local sb = CreateActionPill(f, 86, 24, szVal .. " px", function()
                if InCombatLockdown and InCombatLockdown() then
                    PrintMsg("Нельзя менять размер в бою.")
                    return
                end
                local db = InitDB()
                db.size = szVal
                LayoutBar(db.size)
                RefreshSettingsUI()
            end, "slate")
            sb:SetPoint("TOPLEFT", 16 + (pi - 1) * 92.5, -382)
        end

        local bookScaleTxt = f:CreateFontString(nil, "OVERLAY")
        bookScaleTxt:SetPoint("TOPLEFT", 16, -418)
        LDWTheme.ApplyFont(bookScaleTxt, "semibold", 11.5)
        f.bookScaleTxt = bookScaleTxt

        local bookScalePresets = { 0.80, 0.90, 1.00, 1.15, 1.30 }
        for si = 1, #bookScalePresets do
            local scVal = bookScalePresets[si]
            local labelPct = tostring(math.floor(scVal * 100 + 0.5)) .. "%"
            local sBtn = CreateActionPill(f, 68, 24, labelPct, function()
                local db = InitDB()
                db.bookScale = scVal
                if builderFrame and builderFrame.SetScale then builderFrame:SetScale(scVal) end
                if RefreshBuilderUI then RefreshBuilderUI() end
                RefreshSettingsUI()
            end, "slate")
            sBtn:SetPoint("TOPLEFT", 16 + (si - 1) * 74, -438)
        end

        local lockBtn = CreateActionPill(f, 178, 26, "Позиция", function()
            local db = InitDB()
            db.locked = not db.locked
            if not (InCombatLockdown and InCombatLockdown()) then
                LayoutBar(db.size)
            end
            RefreshSettingsUI()
        end, "slate")
        lockBtn:SetPoint("TOPLEFT", 16, -474)
        f.lockBtn = lockBtn

        local visBtn = CreateActionPill(f, 178, 26, "Панель", function()
            if InCombatLockdown and InCombatLockdown() then
                PrintMsg("Нельзя скрыть/показать в бою.")
                return
            end
            local db = InitDB()
            if bar.IsShown and bar:IsShown() then
                db.forceShow = false
                bar:Hide()
            else
                db.forceShow = true
                bar:Show()
            end
            RefreshSettingsUI()
        end, "slate")
        visBtn:SetPoint("TOPLEFT", 202, -474)
        f.visBtn = visBtn

        local hintBtn = CreateActionPill(f, 118, 26, "ДПС-хинт: Вкл", function()
            local db = InitDB()
            db.hintGlow = not db.hintGlow
            Advisor.UpdateHintGlow(true)
            RefreshSettingsUI()
        end, "amber")
        hintBtn:SetPoint("TOPLEFT", 16, -506)
        f.hintBtn = hintBtn

        local powerBarBtn = CreateActionPill(f, 118, 26, "Энергия: Вкл", function()
            if InCombatLockdown and InCombatLockdown() then
                PrintMsg("Нельзя менять высоту панели в бою.")
                return
            end
            local db = InitDB()
            db.showPowerBar = (db.showPowerBar == false)
            LayoutBar(db.size)
            RefreshSettingsUI()
        end, "amber")
        powerBarBtn:SetPoint("TOPLEFT", 139, -506)
        f.powerBarBtn = powerBarBtn

        local trackerBtn = CreateActionPill(f, 118, 26, "Трекер: Вкл", function()
            if InCombatLockdown and InCombatLockdown() then
                PrintMsg("Нельзя менять высоту панели в бою.")
                return
            end
            local db = InitDB()
            db.showTracker = (db.showTracker == false)
            LayoutBar(db.size)
            RefreshSettingsUI()
        end, "amber")
        trackerBtn:SetPoint("TOPLEFT", 262, -506)
        f.trackerBtn = trackerBtn

        local ufBtn = CreateActionPill(f, 178, 26, "Портреты: Вкл", function()
            if InCombatLockdown and InCombatLockdown() then
                PrintMsg("Нельзя менять рамки портретов в бою.")
                return
            end
            local db = InitDB()
            if MDM.SetUnitFramesEnabled then
                MDM.SetUnitFramesEnabled(db.showUnitFrames == false)
            end
            RefreshSettingsUI()
        end, "amber")
        ufBtn:SetPoint("TOPLEFT", 16, -538)
        f.ufBtn = ufBtn

        local ufConfigBtn = CreateActionPill(f, 178, 26, "Настройка портретов...", function()
            if MDM.OpenUFSettingsFrame then
                MDM.OpenUFSettingsFrame()
            end
        end, "bronze")
        ufConfigBtn:SetPoint("TOPLEFT", 202, -538)
        f.ufConfigBtn = ufConfigBtn

        local interruptBtn = CreateActionPill(f, 178, 26, "Сбитие каста: Вкл", function()
            local db = InitDB()
            db.interruptGlow = (db.interruptGlow == false)
            Advisor.UpdateHintGlow(true)
            RefreshSettingsUI()
        end, "amber")
        interruptBtn:SetPoint("TOPLEFT", 16, -570)
        f.interruptBtn = interruptBtn

        local npBtn = CreateActionPill(f, 178, 26, "Плейты врагов: Вкл", function()
            if InCombatLockdown and InCombatLockdown() then
                PrintMsg("Нельзя переключать плейты врагов в бою.")
                return
            end
            local db = InitDB()
            if MDM.SetNameplatesEnabled then
                MDM.SetNameplatesEnabled(db.showNameplates == false)
            else
                db.showNameplates = (db.showNameplates == false)
            end
            RefreshSettingsUI()
        end, "amber")
        npBtn:SetPoint("TOPLEFT", 202, -570)
        f.npBtn = npBtn

        local restoreBuiltinsBtn = CreateActionPill(f, 178, 24, "Кнопки: Все на месте", function()
            if MDM.RestoreBuiltinButtons then
                MDM.RestoreBuiltinButtons()
            end
        end, "slate")
        restoreBuiltinsBtn:SetPoint("TOPLEFT", 16, -602)
        f.restoreBuiltinsBtn = restoreBuiltinsBtn

        local blizzBtn = CreateActionPill(f, 178, 24, "Панели Blizz: Скрыты", function()
            if InCombatLockdown and InCombatLockdown() then
                PrintMsg("Нельзя переключать панели Blizzard в бою.")
                return
            end
            local db = InitDB()
            if MDM.SetHideBlizzardBars then
                MDM.SetHideBlizzardBars(db.hideBlizzardBars == false)
            else
                db.hideBlizzardBars = (db.hideBlizzardBars == false)
            end
            RefreshSettingsUI()
        end, "amber")
        blizzBtn:SetPoint("TOPLEFT", 202, -602)
        f.blizzBtn = blizzBtn

        local openBookBtn = CreateActionPill(f, 364, 28, "Открыть Книгу заклинаний и сборок", function()
            OpenBuilderFrame()
        end, "bronze")
        openBookBtn:SetPoint("TOPLEFT", 16, -634)

        local resetPosBtn = CreateActionPill(f, 117, 24, "Сброс поз.", function()
            if InCombatLockdown and InCombatLockdown() then return end
            local db = InitDB()
            db.size = DEFAULT_DB.size
            db.point = { DEFAULT_DB.point[1], DEFAULT_DB.point[2], DEFAULT_DB.point[3], DEFAULT_DB.point[4], DEFAULT_DB.point[5] }
            LayoutBar(db.size)
            bar:ClearAllPoints()
            bar:SetPoint(db.point[1], UIParent, db.point[3], db.point[4], db.point[5])
            RefreshSettingsUI()
        end, "crimson")
        resetPosBtn:SetPoint("BOTTOMLEFT", 16, 12)

        local resetBuffBtn = CreateActionPill(f, 117, 24, "Сброс бафов", function()
            if InCombatLockdown and InCombatLockdown() then return end
            local db = InitDB()
            db.buffSlots = {}
            ApplySecureMacro()
            UpdateCooldownVisuals(true)
            PrintMsg("Строка бафов сброшена.")
        end, "crimson")
        resetBuffBtn:SetPoint("LEFT", resetPosBtn, "RIGHT", 6, 0)

        local footerCloseBtn = CreateActionPill(f, 117, 24, "Закрыть", function() f:Hide() end, "slate")
        footerCloseBtn:SetPoint("BOTTOMRIGHT", -16, 12)

        if _G.UISpecialFrames and type(_G.UISpecialFrames) == "table" then
            table.insert(_G.UISpecialFrames, "LookDruWarSettingsFrame")
        end
        f:Hide()
        settingsFrame = f
    end

    if settingsFrame.SetScale and UIParent and UIParent.GetHeight then
        local screenH = SafeNum(UIParent:GetHeight()) or 900
        local wantH = SafeNum(settingsFrame.GetHeight and settingsFrame:GetHeight()) or SETTINGS_WIN_H
        if screenH > 0 and wantH > screenH * 0.90 then
            settingsFrame:SetScale(math.max(0.72, (screenH * 0.90) / wantH))
        else
            settingsFrame:SetScale(1.0)
        end
    end
    MDM.CloseOtherDialogs("LookDruWarSettingsFrame")
    RefreshSettingsUI()
    settingsFrame:Show()
    if settingsFrame.Raise then pcall(settingsFrame.Raise, settingsFrame) end
end

-- ============================================================================
-- Modals for Templates, Spec Profiles, and Import/Export Codec (Zero Extra Top-Level Locals)
-- ============================================================================
do
    local tmplMenu, profileModal, codecModal

    MDM.OpenTemplateMenu = function(anchor)
        if not tmplMenu then
            local m = CreateFrame("Frame", "LookDruWarTemplateMenu", UIParent, BACKDROP_TEMPLATE)
            local list = MDM.Templates or {}
            m:SetSize(320, 44 + #list * 34)
            m:SetFrameStrata("FULLSCREEN_DIALOG")
            m:SetClampedToScreen(true)
            m:EnableMouse(true)
            LDWTheme.ApplyGlassSkin(m, true)

            local hdr = m:CreateFontString(nil, "OVERLAY")
            hdr:SetPoint("TOPLEFT", 14, -12)
            LDWTheme.ApplyFont(hdr, "bold", 12)
            hdr:SetText("|cffdca77fГОТОВЫЕ ШАБЛОНЫ МАКРОСОВ|r")

            local closeB = LDWTheme.CreateCloseBtn(m, 20, function() m:Hide() end)
            closeB:SetPoint("TOPRIGHT", -10, -9)

            m.rows = {}
            for ti = 1, #list do
                local t = list[ti]
                local rb = CreateFrame("Button", nil, m, BACKDROP_TEMPLATE)
                rb:SetSize(296, 30)
                rb:SetPoint("TOPLEFT", 12, -34 - (ti - 1) * 34)
                LDWTheme.ApplyBackdrop(rb, 0.055, 0.071, 0.102, 0.96, 0.720, 0.780, 0.920, 0.16, 1)

                local ic = rb:CreateTexture(nil, "ARTWORK")
                ic:SetSize(22, 22); ic:SetPoint("LEFT", 5, 0)
                ic:SetTexture(t.icon or TEX_CAT_FALLBACK)
                if ic.SetTexCoord then ic:SetTexCoord(0.08, 0.92, 0.08, 0.92) end

                local lbl = rb:CreateFontString(nil, "OVERLAY")
                lbl:SetPoint("LEFT", ic, "RIGHT", 8, 0)
                lbl:SetPoint("RIGHT", -6, 0)
                lbl:SetJustifyH("LEFT")
                if lbl.SetWordWrap then lbl:SetWordWrap(false) end
                LDWTheme.ApplyFont(lbl, "semibold", 11)
                lbl:SetText("|cffffffff" .. tostring(t.title or t.name or "Шаблон") .. "|r")

                rb:SetScript("OnEnter", function(self)
                    LDWTheme.ApplyBackdrop(self, 0.11, 0.14, 0.20, 0.98, 0.863, 0.655, 0.498, 0.85, 1)
                    if GameTooltip then
                        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                        GameTooltip:AddLine(t.title or t.name or "Шаблон", 0.86, 0.65, 0.50)
                        if t.desc then GameTooltip:AddLine(t.desc, 1, 1, 1, true) end
                        GameTooltip:AddLine(" ")
                        GameTooltip:AddLine(t.macro or "", 0.65, 0.85, 1.0, true)
                        GameTooltip:Show()
                    end
                end)
                rb:SetScript("OnLeave", function(self)
                    LDWTheme.ApplyBackdrop(self, 0.055, 0.071, 0.102, 0.96, 0.720, 0.780, 0.920, 0.16, 1)
                    if GameTooltip then GameTooltip:Hide() end
                end)
                rb:SetScript("OnClick", function()
                    if builderFrame and builderFrame._draft then
                        builderFrame._draft.customMacro = t.macro
                        if not builderFrame._draft.icon and t.icon then
                            builderFrame._draft.icon = t.icon
                        end
                        if builderFrame.macroEditBox and builderFrame.macroEditBox.ClearFocus then
                            builderFrame.macroEditBox:ClearFocus()
                        end
                        if RefreshBuilderUI then RefreshBuilderUI() end
                    end
                    m:Hide()
                end)
                m.rows[ti] = rb
            end
            if _G.UISpecialFrames and type(_G.UISpecialFrames) == "table" then
                table.insert(_G.UISpecialFrames, "LookDruWarTemplateMenu")
            end
            m:Hide()
            tmplMenu = m
        end
        if tmplMenu:IsShown() then
            tmplMenu:Hide()
            return
        end
        tmplMenu:ClearAllPoints()
        if anchor then
            tmplMenu:SetPoint("BOTTOMLEFT", anchor, "TOPLEFT", 0, 6)
        else
            tmplMenu:SetPoint("CENTER", UIParent, "CENTER", 0, 20)
        end
        tmplMenu:Show()
    end

    local function RefreshProfileModalUI()
        if not profileModal then return end
        local db = InitDB()
        local active = db.activeProfile or "Универсальный"
        local seen, ordered = {}, {}
        for _, pn in ipairs(MDM.profileNames or {}) do
            seen[pn] = true; table.insert(ordered, pn)
        end
        if type(db.profiles) == "table" then
            local extra = {}
            for k in pairs(db.profiles) do
                if not seen[k] then table.insert(extra, k) end
            end
            table.sort(extra)
            for _, k in ipairs(extra) do table.insert(ordered, k) end
        end
        if not seen[active] then table.insert(ordered, 1, active) end

        if profileModal.activeTxt then
            profileModal.activeTxt:SetText("Активный профиль: |cffdca77f" .. active .. "|r")
        end
        for ri = 1, #(profileModal.rows or {}) do
            local rb = profileModal.rows[ri]
            local pname = ordered[ri]
            rb._profileName = pname
            if pname then
                local isAct = (pname == active)
                rb.lbl:SetText((isAct and "|cff4ade80> |r|cffffffff" or "|cffcbd5e1") .. pname .. "|r")
                local specInfo = ""
                if type(db.specProfiles) == "table" then
                    for spIdx, spProf in pairs(db.specProfiles) do
                        if spProf == pname then
                            specInfo = "|cffdca77f[Спек #" .. tostring(spIdx) .. "]|r"
                            break
                        end
                    end
                end
                rb.tagTxt:SetText(isAct and "|cff4ade80Активен|r" or specInfo)
                if isAct then
                    LDWTheme.ApplyBackdrop(rb, 0.14, 0.12, 0.08, 0.96, 0.863, 0.655, 0.498, 0.95, 1)
                else
                    LDWTheme.ApplyBackdrop(rb, 0.055, 0.071, 0.102, 0.96, 0.720, 0.780, 0.920, 0.16, 1)
                end
                rb:Show()
            else
                rb:Hide()
            end
        end
        if profileModal.autoSpecBtn then
            profileModal.autoSpecBtn:SetPillText(db.autoSpecProfile and "Авто-смена по спеку: Вкл" or "Авто-смена по спеку: Выкл")
            profileModal.autoSpecBtn:SetVariant(db.autoSpecProfile and "amber" or "slate")
        end
        if profileModal.bindSpecBtn then
            local curSpec = (MDM.GetCurrentSpecIndex and MDM.GetCurrentSpecIndex()) or 1
            profileModal.bindSpecBtn:SetPillText("Привязать Спек #" .. tostring(curSpec) .. " к текущему")
        end
    end

    MDM.OpenProfileModal = function()
        if not profileModal then
            local m = CreateFrame("Frame", "LookDruWarProfileModal", UIParent, BACKDROP_TEMPLATE)
            m:SetSize(412, 412)
            m:SetPoint("CENTER", UIParent, "CENTER", 0, 20)
            m:SetFrameStrata("FULLSCREEN_DIALOG")
            m:SetClampedToScreen(true)
            m:EnableMouse(true); m:SetMovable(true); m:RegisterForDrag("LeftButton")
            m:SetScript("OnDragStart", function(self) self:StartMoving() end)
            m:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
            LDWTheme.ApplyGlassSkin(m, true)

            local title = m:CreateFontString(nil, "OVERLAY")
            title:SetPoint("TOPLEFT", 16, -14)
            LDWTheme.ApplyFont(title, "bold", 15)
            title:SetText("|cffffffffПрофили и специализации|r")

            local closeB = LDWTheme.CreateCloseBtn(m, 22, function() m:Hide() end)
            closeB:SetPoint("TOPRIGHT", -12, -12)

            local activeTxt = m:CreateFontString(nil, "OVERLAY")
            activeTxt:SetPoint("TOPLEFT", 16, -38)
            LDWTheme.ApplyFont(activeTxt, "regular", 11)
            activeTxt:SetTextColor(1, 1, 1, 0.75)
            m.activeTxt = activeTxt

            m.rows = {}
            for ri = 1, 8 do
                local rb = CreateFrame("Button", nil, m, BACKDROP_TEMPLATE)
                rb:SetSize(380, 28)
                rb:SetPoint("TOPLEFT", 16, -62 - (ri - 1) * 31)
                LDWTheme.ApplyBackdrop(rb, 0.055, 0.071, 0.102, 0.96, 0.720, 0.780, 0.920, 0.16, 1)

                local lbl = rb:CreateFontString(nil, "OVERLAY")
                lbl:SetPoint("LEFT", 10, 0); lbl:SetJustifyH("LEFT")
                LDWTheme.ApplyFont(lbl, "semibold", 11.5)
                rb.lbl = lbl

                local tagTxt = rb:CreateFontString(nil, "OVERLAY")
                tagTxt:SetPoint("RIGHT", -10, 0); tagTxt:SetJustifyH("RIGHT")
                LDWTheme.ApplyFont(tagTxt, "medium", 10.5)
                rb.tagTxt = tagTxt

                rb:SetScript("OnClick", function(self)
                    if self._profileName and MDM.SwitchProfile then
                        MDM.SwitchProfile(self._profileName)
                        RefreshProfileModalUI()
                    end
                end)
                m.rows[ri] = rb
            end

            local nameInput = LDWTheme.CreateSearchInput(m, {
                name = "LookDruWarProfileNameInput",
                width = 256, height = 26,
                placeholder = "Новый профиль...",
            })
            nameInput:SetPoint("BOTTOMLEFT", 16, 78)

            local createBtn = LDWTheme.CreatePillBtn(m, { width = 116, height = 26, text = "Создать / Копия", variant = "bronze", fontSize = 10.5 }, function()
                local txt = (nameInput.GetText and nameInput:GetText()) or ""
                txt = txt:match("^%s*(.-)%s*$") or ""
                if txt == "" then
                    PrintMsg("Введите название нового профиля.")
                    return
                end
                if MDM.SaveCurrentToProfile then MDM.SaveCurrentToProfile() end
                if MDM.SwitchProfile then MDM.SwitchProfile(txt) end
                if nameInput.SetText then nameInput:SetText("") end
                if nameInput.ClearFocus then nameInput:ClearFocus() end
                RefreshProfileModalUI()
            end)
            createBtn:SetPoint("LEFT", nameInput, "RIGHT", 8, 0)

            local autoSpecBtn = LDWTheme.CreatePillBtn(m, { width = 186, height = 26, text = "Авто-смена по спеку: Выкл", variant = "slate", fontSize = 10 }, function()
                local db = InitDB()
                db.autoSpecProfile = not db.autoSpecProfile
                RefreshProfileModalUI()
            end)
            autoSpecBtn:SetPoint("BOTTOMLEFT", 16, 44)
            m.autoSpecBtn = autoSpecBtn

            local bindSpecBtn = LDWTheme.CreatePillBtn(m, { width = 186, height = 26, text = "Привязать Спек #1", variant = "amber", fontSize = 10 }, function()
                local db = InitDB()
                db.specProfiles = db.specProfiles or {}
                local curSpec = (MDM.GetCurrentSpecIndex and MDM.GetCurrentSpecIndex()) or 1
                db.specProfiles[curSpec] = db.activeProfile or "Универсальный"
                PrintMsg(string.format("Спек #%d привязан к профилю \"%s\".", curSpec, db.specProfiles[curSpec]))
                RefreshProfileModalUI()
            end)
            bindSpecBtn:SetPoint("LEFT", autoSpecBtn, "RIGHT", 8, 0)
            m.bindSpecBtn = bindSpecBtn

            local closeFoot = LDWTheme.CreatePillBtn(m, { width = 110, height = 24, text = "Закрыть", variant = "slate", fontSize = 10.5 }, function() m:Hide() end)
            closeFoot:SetPoint("BOTTOMRIGHT", -16, 12)

            if _G.UISpecialFrames and type(_G.UISpecialFrames) == "table" then
                table.insert(_G.UISpecialFrames, "LookDruWarProfileModal")
            end
            m:Hide()
            profileModal = m
        end
        RefreshProfileModalUI()
        profileModal:Show()
    end

    MDM.OpenCodecModal = function(initialText)
        if not codecModal then
            local m = CreateFrame("Frame", "LookDruWarCodecModal", UIParent, BACKDROP_TEMPLATE)
            m:SetSize(446, 290)
            m:SetPoint("CENTER", UIParent, "CENTER", 0, 20)
            m:SetFrameStrata("FULLSCREEN_DIALOG")
            m:SetClampedToScreen(true)
            m:EnableMouse(true); m:SetMovable(true); m:RegisterForDrag("LeftButton")
            m:SetScript("OnDragStart", function(self) self:StartMoving() end)
            m:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
            LDWTheme.ApplyGlassSkin(m, true)

            local title = m:CreateFontString(nil, "OVERLAY")
            title:SetPoint("TOPLEFT", 16, -14)
            LDWTheme.ApplyFont(title, "bold", 15)
            title:SetText("|cffffffffЭкспорт / Импорт сборки (MDMF1)|r")

            local closeB = LDWTheme.CreateCloseBtn(m, 22, function() m:Hide() end)
            closeB:SetPoint("TOPRIGHT", -12, -12)

            local sub = m:CreateFontString(nil, "OVERLAY")
            sub:SetPoint("TOPLEFT", 16, -38)
            sub:SetPoint("TOPRIGHT", -16, -38)
            sub:SetJustifyH("LEFT")
            LDWTheme.ApplyFont(sub, "regular", 10.5)
            sub:SetTextColor(1, 1, 1, 0.72)
            sub:SetText("Скопируйте код MDMF1 (Ctrl+C) или вставьте чужой (Ctrl+V) в выбранный слот.")

            local box = CreateFrame("Frame", nil, m, BACKDROP_TEMPLATE)
            box:SetPoint("TOPLEFT", 16, -62)
            box:SetPoint("BOTTOMRIGHT", -16, 52)
            LDWTheme.ApplyWellSkin(box)

            local eb = CreateFrame("EditBox", "LookDruWarCodecEditBox", box)
            eb:SetPoint("TOPLEFT", 10, -10)
            eb:SetPoint("BOTTOMRIGHT", -10, 10)
            if eb.SetMultiLine then eb:SetMultiLine(true) end
            if eb.SetAutoFocus then eb:SetAutoFocus(false) end
            if eb.SetMaxLetters then eb:SetMaxLetters(2048) end
            LDWTheme.ApplyFont(eb, "medium", 11)
            if eb.SetTextColor then eb:SetTextColor(0.95, 0.97, 1.0, 1.0) end
            eb:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
            m.editBox = eb

            local expBtn = LDWTheme.CreatePillBtn(m, { width = 132, height = 28, text = "Экспорт слота", variant = "bronze", fontSize = 11 }, function()
                local draft = builderFrame and builderFrame._draft
                if not draft then
                    local slotIdx = (builderFrame and builderFrame._selectedExtra) or 1
                    draft = InitDB().extraSlots[slotIdx] or { spells = {}, mode = "sequence", autoForm = "none" }
                end
                local code = MDM.ExportDraft and MDM.ExportDraft(draft) or ""
                eb:SetText(code)
                if eb.SetFocus then eb:SetFocus() end
                if eb.HighlightText then eb:HighlightText() end
            end)
            expBtn:SetPoint("BOTTOMLEFT", 16, 14)

            local impBtn = LDWTheme.CreatePillBtn(m, { width = 152, height = 28, text = "Импорт в слот", variant = "amber", fontSize = 11 }, function()
                local raw = (eb.GetText and eb:GetText()) or ""
                local imported, err = MDM.ImportDraft and MDM.ImportDraft(raw)
                if not imported then
                    PrintMsg("Ошибка импорта: " .. tostring(err or "неверный код"))
                    return
                end
                if builderFrame then
                    builderFrame._draft = imported
                    builderFrame._activeSquare = 1
                    if builderFrame.macroEditBox and builderFrame.macroEditBox.ClearFocus then
                        builderFrame.macroEditBox:ClearFocus()
                    end
                    if RefreshBuilderUI then RefreshBuilderUI() end
                else
                    SaveExtraBuilderSlot(1, imported)
                end
                PrintMsg("Сборка импортирована в черновик! Нажмите 'Сохранить' для записи на панель.")
                m:Hide()
            end)
            impBtn:SetPoint("LEFT", expBtn, "RIGHT", 8, 0)

            local closeFoot = LDWTheme.CreatePillBtn(m, { width = 104, height = 28, text = "Закрыть", variant = "slate", fontSize = 11 }, function() m:Hide() end)
            closeFoot:SetPoint("BOTTOMRIGHT", -16, 14)

            if _G.UISpecialFrames and type(_G.UISpecialFrames) == "table" then
                table.insert(_G.UISpecialFrames, "LookDruWarCodecModal")
            end
            m:Hide()
            codecModal = m
        end
        local textToShow = initialText
        if not textToShow and MDM.ExportDraft then
            local draft = builderFrame and builderFrame._draft
            if not draft then
                local slotIdx = (builderFrame and builderFrame._selectedExtra) or 1
                draft = InitDB().extraSlots[slotIdx] or { spells = {}, mode = "sequence", autoForm = "none" }
            end
            textToShow = MDM.ExportDraft(draft) or ""
        end
        if codecModal.editBox then
            codecModal.editBox:SetText(textToShow or "")
            if codecModal.editBox.HighlightText then codecModal.editBox:HighlightText() end
        end
        codecModal:Show()
    end
end

-- ============================================================================
-- Spellbook-Styled Macro Book Constructor (Icon + up to 5 Spells in a Row)
-- ============================================================================

local BUILDER_ICON_CHOICES = {
    "Interface\\Icons\\Ability_Druid_CatForm",
    "Interface\\Icons\\Ability_Druid_SupriseAttack",
    "Interface\\Icons\\Ability_Druid_KingoftheJungle",
    "Interface\\Icons\\Ability_Druid_FerociousBite",
    "Interface\\Icons\\Ability_Druid_Disembowel",
    "Interface\\Icons\\Ability_Druid_Rake",
    "Interface\\Icons\\Ability_Druid_Berserk",
    "Interface\\Icons\\Ability_Racial_BearForm",
    "Interface\\Icons\\Ability_Druid_Mangle2",
    "Interface\\Icons\\Ability_Druid_Lacerate",
    "Interface\\Icons\\Ability_Druid_ChallangingRoar",
    "Interface\\Icons\\Spell_Nature_Regeneration",
    "Interface\\Icons\\Spell_Nature_Thorns",
    "Interface\\Icons\\Spell_Nature_StoneClawTotem",
    "Interface\\Icons\\Spell_Nature_Lightning",
    "Interface\\Icons\\Spell_Nature_Reincarnation",
    "Interface\\Icons\\Ability_Druid_Dash",
    "Interface\\Icons\\Ability_Druid_TravelForm",
}

-- ============================================================================
-- MDM Modules: Items/Trinkets/Mounts, Templates, Export/Import Codec, Profiles
-- ============================================================================
do
    -- 1. Items, Equipped Trinkets & Mounts Scanner
    function MDM.ScanItemsAndMounts()
        local list = {}
        local seen = {}
        local equipSlots = {
            { id = 13, prefix = "[Тринкет 1] ", fallbackIcon = "Interface\\Icons\\INV_Jewelry_Talisman_07" },
            { id = 14, prefix = "[Тринкет 2] ", fallbackIcon = "Interface\\Icons\\INV_Jewelry_Talisman_08" },
            { id = 10, prefix = "[Перчатки] ",  fallbackIcon = "Interface\\Icons\\INV_Gauntlets_04" },
            { id = 6,  prefix = "[Пояс] ",      fallbackIcon = "Interface\\Icons\\INV_Belt_04" },
            { id = 15, prefix = "[Плащ] ",      fallbackIcon = "Interface\\Icons\\INV_Misc_Cape_18" },
        }
        for _, es in ipairs(equipSlots) do
            local itemId = GetInventoryItemID and SafeNum(GetInventoryItemID("player", es.id)) or nil
            if itemId then
                local iName, iTex = nil, nil
                if GetItemInfo then
                    local okI, n, _, _, _, _, _, _, _, _, tx = pcall(GetItemInfo, itemId)
                    if okI then
                        iName = SafeStr(n)
                        if tx and not IsSecret(tx) then iTex = tx end
                    end
                end
                if not iTex and GetInventoryItemTexture then
                    local okTx, tx = pcall(GetInventoryItemTexture, "player", es.id)
                    if okTx and not IsSecret(tx) then iTex = tx end
                end
                list[#list + 1] = {
                    kind   = "item",
                    itemId = itemId,
                    slotId = es.id,
                    name   = es.prefix .. (iName or ("Слот #" .. es.id)),
                    rawName = iName or ("Слот #" .. es.id),
                    icon   = iTex or es.fallbackIcon,
                }
            end
        end

        local getNumSlots = (C_Container and C_Container.GetContainerNumSlots) or GetContainerNumSlots
        local getItemInfo = (C_Container and C_Container.GetContainerItemInfo) or nil
        if getNumSlots then
            for bag = 0, 4 do
                local okS, nSlots = pcall(getNumSlots, bag)
                nSlots = okS and SafeNum(nSlots) or 0
                for sl = 1, nSlots do
                    local itemId, iconTex, itemName = nil, nil, nil
                    if getItemInfo then
                        local okB, info = pcall(getItemInfo, bag, sl)
                        if okB and type(info) == "table" then
                            itemId = SafeNum(info.itemID)
                            if info.iconFileID and not IsSecret(info.iconFileID) then iconTex = info.iconFileID end
                        end
                    elseif GetContainerItemID and GetContainerItemInfo then
                        local okId, iid = pcall(GetContainerItemID, bag, sl)
                        itemId = okId and SafeNum(iid) or nil
                        local okTx, tx = pcall(GetContainerItemInfo, bag, sl)
                        if okTx and not IsSecret(tx) then iconTex = tx end
                    end
                    if itemId and not seen[itemId] then
                        local hasUse = false
                        if GetItemSpell then
                            local okSp, spN = pcall(GetItemSpell, itemId)
                            if okSp and SafeStr(spN) then hasUse = true end
                        end
                        if hasUse then
                            seen[itemId] = true
                            if GetItemInfo then
                                local okN, n, _, _, _, _, _, _, _, _, tx = pcall(GetItemInfo, itemId)
                                if okN then
                                    itemName = SafeStr(n)
                                    if not iconTex and tx and not IsSecret(tx) then iconTex = tx end
                                end
                            end
                            list[#list + 1] = {
                                kind   = "item",
                                itemId = itemId,
                                name   = itemName or ("Предмет #" .. itemId),
                                rawName = itemName,
                                icon   = iconTex or "Interface\\Icons\\INV_Potion_54",
                            }
                        end
                    end
                end
            end
        end

        if C_MountJournal and C_MountJournal.GetMountIDs and C_MountJournal.GetMountInfoByID then
            local okM, ids = pcall(C_MountJournal.GetMountIDs)
            if okM and type(ids) == "table" then
                local addedM = 0
                for _, mid in ipairs(ids) do
                    local okInfo, mName, spellId, icon, _, _, _, _, _, _, _, isCollected = pcall(C_MountJournal.GetMountInfoByID, mid)
                    if okInfo and SafeBool(isCollected) == true and SafeStr(mName) and SafeNum(spellId) then
                        local sN = SafeStr(mName)
                        if not seen["m:" .. sN] then
                            seen["m:" .. sN] = true
                            list[#list + 1] = {
                                kind    = "spell",
                                spellId = SafeNum(spellId),
                                name    = "[Маунт] " .. sN,
                                rawName = sN,
                                icon    = (icon and not IsSecret(icon)) and icon or "Interface\\Icons\\Ability_Mount_RidingHorse",
                            }
                            addedM = addedM + 1
                            if addedM >= 16 then break end
                        end
                    end
                end
            end
        end
        MDM.itemList = list
        return list
    end

    -- 2. Built-in 1-click Druid Macro Templates
    MDM.Templates = {
        {
            name = "Powershift (Сброс замедлений)",
            icon = "Interface\\Icons\\Ability_Druid_CatForm",
            macro = "/cast !Облик кошки",
        },
        {
            name = "@mouseover Возрождение (БР)",
            icon = "Interface\\Icons\\Spell_Nature_Reincarnation",
            macro = "#showtooltip Возрождение\n/cast [@mouseover,help,dead][help,dead] Возрождение",
        },
        {
            name = "@mouseover Озарение",
            icon = "Interface\\Icons\\Spell_Nature_Lightning",
            macro = "#showtooltip Озарение\n/cast [@mouseover,help,nodead][@player] Озарение",
        },
        {
            name = "@mouseover Снятие порчи / яда",
            icon = "Interface\\Icons\\Spell_Nature_NullifyPoison_02",
            macro = "#showtooltip Выведение яда\n/cast [@mouseover,help,nodead][@player] Выведение яда",
        },
        {
            name = "@focus Смерч",
            icon = "Interface\\Icons\\Spell_Nature_EarthBind",
            macro = "#showtooltip Смерч\n/cast [@focus,harm,nodead][harm] Смерч",
        },
        {
            name = "Бурст: Тринкеты + Тигриное + Берсерк",
            icon = "Interface\\Icons\\Ability_Druid_Berserk",
            macro = "/use 13\n/use 14\n/cast Тигриное неистовство\n/cast Берсерк",
        },
        {
            name = "Сейв: Дубовая кожа + Инстинкты",
            icon = "Interface\\Icons\\Spell_Nature_StoneClawTotem",
            macro = "/cast Дубовая кожа\n/cast Инстинкты выживания",
        },
        {
            name = "Умный маунт / Походный облик",
            icon = "Interface\\Icons\\Ability_Druid_TravelForm",
            macro = "#showtooltip Походный облик\n/cast [swimming] Водный облик; [combat] Походный облик; [flyable] Облик стремительной птицы; Походный облик",
        },
    }

    -- 3. Self-contained Pure Lua 5.1 Base64 + Build Codec (MDMF1:...)
    local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
    local B64_REV = {}
    for i = 1, 64 do B64_REV[B64:sub(i, i)] = i - 1 end

    local function B64Encode(data)
        local out = {}
        local n = #data
        for i = 1, n, 3 do
            local b1 = data:byte(i) or 0
            local b2 = data:byte(i + 1) or 0
            local b3 = data:byte(i + 2) or 0
            local v = b1 * 65536 + b2 * 256 + b3
            local c1 = math.floor(v / 262144) % 64 + 1
            local c2 = math.floor(v / 4096) % 64 + 1
            local c3 = math.floor(v / 64) % 64 + 1
            local c4 = v % 64 + 1
            out[#out + 1] = B64:sub(c1, c1)
            out[#out + 1] = B64:sub(c2, c2)
            out[#out + 1] = (i + 1 <= n) and B64:sub(c3, c3) or "="
            out[#out + 1] = (i + 2 <= n) and B64:sub(c4, c4) or "="
        end
        return table.concat(out)
    end

    local function B64Decode(str)
        str = str:gsub("[^%w%+/=]", "")
        local out = {}
        for i = 1, #str, 4 do
            local a = B64_REV[str:sub(i, i)]
            local b = B64_REV[str:sub(i + 1, i + 1)]
            if not a or not b then break end
            local cCh = str:sub(i + 2, i + 2)
            local dCh = str:sub(i + 3, i + 3)
            local c = B64_REV[cCh] or 0
            local d = B64_REV[dCh] or 0
            local v = a * 262144 + b * 4096 + c * 64 + d
            out[#out + 1] = string.char(math.floor(v / 65536) % 256)
            if cCh ~= "=" and B64_REV[cCh] then
                out[#out + 1] = string.char(math.floor(v / 256) % 256)
            end
            if dCh ~= "=" and B64_REV[dCh] then
                out[#out + 1] = string.char(v % 256)
            end
        end
        return table.concat(out)
    end

    local function EscField(v)
        return (tostring(v or "")):gsub("%%", "%%25"):gsub("|", "%%7C"):gsub("\n", "%%0A"):gsub("\r", "")
    end
    local function UnescField(v)
        return (tostring(v or "")):gsub("%%0A", "\n"):gsub("%%7C", "|"):gsub("%%25", "%%")
    end

    function MDM.ExportDraft(draft)
        if type(draft) ~= "table" then return "" end
        local parts = {
            "v1",
            EscField(draft.mode == "parallel" and "P" or "S"),
            EscField((draft.autoForm == "cat" or draft.autoForm == "bear") and draft.autoForm or "none"),
            EscField(draft.icon or ""),
            EscField(draft.customMacro or ""),
        }
        for i = 1, 5 do
            local sp = draft.spells and draft.spells[i]
            if type(sp) == "table" and (sp.spellId or sp.itemId or sp.slotId or sp.name) then
                parts[#parts + 1] = string.format("%d:%s:%d:%d:%d:%s:%s",
                    i,
                    EscField(sp.kind or "spell"),
                    SafeNum(sp.spellId) or 0,
                    SafeNum(sp.itemId) or 0,
                    SafeNum(sp.slotId) or 0,
                    EscField(sp.name or ""),
                    EscField(sp.icon or "")
                )
            end
        end
        return "MDMF1:" .. B64Encode(table.concat(parts, "|"))
    end

    function MDM.ImportDraft(rawStr)
        if type(rawStr) ~= "string" then return nil, "Пустая строка." end
        local trimmed = rawStr:gsub("^%s+", ""):gsub("%s+$", "")
        local payload = trimmed:match("^MDMF1:(.+)$")
        if not payload then return nil, "Строка должна начинаться с MDMF1:" end
        local decoded = B64Decode(payload)
        if not decoded or not decoded:match("^v1|") then
            return nil, "Неверный или повреждённый код сборки."
        end
        local fields = {}
        local start = 1
        while true do
            local p = decoded:find("|", start, true)
            if not p then
                fields[#fields + 1] = decoded:sub(start)
                break
            end
            fields[#fields + 1] = decoded:sub(start, p - 1)
            start = p + 1
        end
        local mode = (fields[2] == "P") and "parallel" or "sequence"
        local autoForm = (fields[3] == "cat" or fields[3] == "bear") and fields[3] or "none"
        local icon = UnescField(fields[4])
        if icon == "" then icon = nil elseif tonumber(icon) then icon = tonumber(icon) end
        local customMacro = UnescField(fields[5])
        if customMacro == "" then customMacro = nil end

        local draft = { icon = icon, mode = mode, autoForm = autoForm, customMacro = customMacro, spells = {} }
        for fi = 6, #fields do
            local idxS, kindS, sidS, iidS, slotS, nmS, icS = fields[fi]:match("^(%d+):([^:]*):(%d+):(%d+):(%d+):([^:]*):(.*)$")
            local sq = tonumber(idxS)
            if sq and sq >= 1 and sq <= 5 then
                local spIcon = UnescField(icS)
                if spIcon == "" then spIcon = nil elseif tonumber(spIcon) then spIcon = tonumber(spIcon) end
                draft.spells[sq] = {
                    kind    = (kindS == "item") and "item" or "spell",
                    spellId = (tonumber(sidS) and tonumber(sidS) > 0) and tonumber(sidS) or nil,
                    itemId  = (tonumber(iidS) and tonumber(iidS) > 0) and tonumber(iidS) or nil,
                    slotId  = (tonumber(slotS) and tonumber(slotS) > 0) and tonumber(slotS) or nil,
                    name    = UnescField(nmS),
                    icon    = spIcon,
                }
            end
        end
        return draft
    end

    -- 4. Profiles & Spec Auto-Switch
    local function DeepCopySimple(tbl)
        if type(tbl) ~= "table" then return tbl end
        local res = {}
        for k, v in pairs(tbl) do
            res[k] = (type(v) == "table") and DeepCopySimple(v) or v
        end
        return res
    end

    function MDM.SaveCurrentToProfile(profileName)
        local db = InitDB()
        local nm = profileName or db.activeProfile or DEFAULT_DB.activeProfile
        db.profiles[nm] = {
            extraSlots     = DeepCopySimple(db.extraSlots),
            buffSlots      = DeepCopySimple(db.buffSlots),
            hiddenBuiltins = DeepCopySimple(db.hiddenBuiltins or {}),
            addedExtraBars = ClampAddedBars(db.addedExtraBars),
            showPowerBar   = (db.showPowerBar ~= false),
            showTracker    = (db.showTracker ~= false),
            skin           = db.skin,
        }
    end

    function MDM.SwitchProfile(targetName)
        if type(targetName) ~= "string" or targetName == "" then return false end
        if InCombatLockdown and InCombatLockdown() then
            PrintMsg("Нельзя переключать профиль в бою.")
            return false
        end
        local db = InitDB()
        if db.activeProfile == targetName and type(db.profiles[targetName]) == "table" then
            MDM.SaveCurrentToProfile(targetName)
            return true
        end
        MDM.SaveCurrentToProfile(db.activeProfile)
        db.activeProfile = targetName
        local saved = db.profiles[targetName]
        if type(saved) == "table" then
            db.extraSlots = DeepCopySimple(saved.extraSlots or {})
            db.buffSlots = DeepCopySimple(saved.buffSlots or {})
            db.hiddenBuiltins = DeepCopySimple(saved.hiddenBuiltins or {})
            db.addedExtraBars = ClampAddedBars(saved.addedExtraBars or 0)
            if type(saved.showPowerBar) == "boolean" then db.showPowerBar = saved.showPowerBar end
            if type(saved.showTracker) == "boolean" then db.showTracker = saved.showTracker end
            if type(saved.skin) == "string" then
                local mapped = (MDM.SKIN_COMPAT_MAP and MDM.SKIN_COMPAT_MAP[saved.skin]) or saved.skin
                if PANEL_SKINS[mapped] then db.skin = mapped end
            end
        else
            db.extraSlots = {}
            db.buffSlots = {}
            db.hiddenBuiltins = {}
            MDM.SaveCurrentToProfile(targetName)
        end
        if LayoutBar then LayoutBar(db.size) end
        ApplyPanelSkin()
        if ApplySecureMacro then ApplySecureMacro() end
        if ApplyHotkeyBinding then ApplyHotkeyBinding() end
        if UpdateCooldownVisuals then UpdateCooldownVisuals(true) end
        if RefreshSettingsUI then RefreshSettingsUI() end
        if RefreshBuilderUI then
            if builderFrame and MDM.LoadBuilderDraftForSlot then
                MDM.LoadBuilderDraftForSlot(builderFrame._selectedExtra or 1)
            end
            RefreshBuilderUI()
        end
        PrintMsg("Активирован профиль: |cffdca77f" .. targetName .. "|r")
        return true
    end

    function MDM.GetCurrentSpecIndex()
        if GetSpecialization then
            local ok, s = pcall(GetSpecialization)
            if ok and SafeNum(s) then return SafeNum(s) end
        end
        if GetActiveTalentGroup then
            local ok, g = pcall(GetActiveTalentGroup)
            if ok and SafeNum(g) then return SafeNum(g) end
        end
        return nil
    end

    function MDM.TryAutoSwitchBySpec()
        local db = InitDB()
        if not db.autoSpecProfile then return end
        local specIdx = MDM.GetCurrentSpecIndex()
        local target = specIdx and db.specProfiles and db.specProfiles[specIdx]
        if type(target) == "string" and target ~= "" and target ~= db.activeProfile then
            MDM.SwitchProfile(target)
        end
    end
end

SaveExtraBuilderSlot = function(extraIdx, buildData)
    local idx = SafeNum(extraIdx) or 1
    if idx < 1 or idx > TOTAL_EXTRA_SLOTS then idx = 1 end
    if InCombatLockdown and InCombatLockdown() then
        PrintMsg("Нельзя сохранять кнопки конструктора в бою.")
        return false
    end
    local db = InitDB()
    local cleanSpells = {}
    if type(buildData) == "table" and type(buildData.spells) == "table" then
        for i = 1, 5 do
            local sp = buildData.spells[i]
            if type(sp) == "table" and (sp.spellId or sp.itemId or sp.slotId or sp.name) then
                if sp.kind == "item" then
                    cleanSpells[#cleanSpells + 1] = {
                        kind   = "item",
                        itemId = SafeNum(sp.itemId or sp.spellId),
                        slotId = SafeNum(sp.slotId),
                        name   = SafeStr(sp.name) or ("Предмет #" .. tostring(sp.itemId or sp.slotId or i)),
                        icon   = sp.icon or "Interface\\Icons\\INV_Misc_Bag_08",
                    }
                else
                    local rawSid = SafeNum(sp.spellId)
                    local rawNm = SafeStr(sp.name)
                    local hid, hName, hIcon = ResolveHighestSpell(rawSid, rawNm)
                    local useSid = hid or rawSid
                    local cleanName = hName or CleanSpellName(rawNm) or (useSid and GetSpellNameSafe(useSid, nil, false)) or rawNm
                    cleanSpells[#cleanSpells + 1] = {
                        kind    = "spell",
                        spellId = useSid,
                        name    = cleanName,
                        icon    = hIcon or sp.icon or (useSid and GetSpellIconSafe(useSid, TEX_CAT_FALLBACK)) or TEX_CAT_FALLBACK,
                    }
                end
            end
        end
    end
    local useMode = (type(buildData) == "table" and buildData.mode == "parallel") and "parallel" or "sequence"
    local useAutoForm = (type(buildData) == "table" and (buildData.autoForm == "cat" or buildData.autoForm == "bear")) and buildData.autoForm or "none"
    local rawCustom = type(buildData) == "table" and type(buildData.customMacro) == "string" and NormalizeMacroText(buildData.customMacro) or nil
    if rawCustom then
        rawCustom = rawCustom:gsub("^%s+", ""):gsub("%s+$", "")
        if rawCustom == "" then rawCustom = nil end
    end
    local autoText = BuildAutoExtraMacro({ spells = cleanSpells, mode = useMode, autoForm = useAutoForm })
    if rawCustom and rawCustom == autoText then
        rawCustom = nil
    end

    if #cleanSpells == 0 and not rawCustom then
        db.extraSlots[idx] = nil
    else
        local chosenIcon = (type(buildData) == "table" and buildData.icon) or (cleanSpells[1] and cleanSpells[1].icon) or TEX_CAT_FALLBACK
        db.extraSlots[idx] = {
            icon        = chosenIcon,
            mode        = useMode,
            autoForm    = useAutoForm,
            customMacro = rawCustom,
            spells      = cleanSpells,
        }
    end
    if MDM.SaveCurrentToProfile then MDM.SaveCurrentToProfile(db.activeProfile) end
    ApplySecureMacro()
    UpdateCooldownVisuals(true)
    if RefreshBuilderUI then RefreshBuilderUI() end
    return true
end

local function UpgradeDBSpellRanks()
    local db = InitDB()
    local changed = false
    if type(db.buffSlots) == "table" then
        for idx = 1, BUFF_SLOTS do
            local entry = db.buffSlots[idx]
            if type(entry) == "table" and (entry.spellId or entry.name) then
                local hid, hName, hIcon = ResolveHighestSpell(SafeNum(entry.spellId), SafeStr(entry.name))
                if hid and hid ~= entry.spellId then
                    entry.spellId = hid
                    changed = true
                end
                if hName and hName ~= entry.name then
                    entry.name = hName
                    changed = true
                end
                if hIcon and hIcon ~= entry.icon then
                    entry.icon = hIcon
                    changed = true
                end
            end
        end
    end
    if type(db.extraSlots) == "table" then
        for idx = 1, TOTAL_EXTRA_SLOTS do
            local entry = db.extraSlots[idx]
            if type(entry) == "table" then
                if type(entry.spells) == "table" then
                    for s = 1, #entry.spells do
                        local sp = entry.spells[s]
                        if type(sp) == "table" and (sp.spellId or sp.name) then
                            local oldIcon = sp.icon
                            local hid, hName, hIcon = ResolveHighestSpell(SafeNum(sp.spellId), SafeStr(sp.name))
                            if hid and hid ~= sp.spellId then
                                sp.spellId = hid
                                changed = true
                            end
                            if hName and hName ~= sp.name then
                                sp.name = hName
                                changed = true
                            end
                            if hIcon and hIcon ~= sp.icon then
                                sp.icon = hIcon
                                if s == 1 and (not entry.icon or entry.icon == oldIcon) then
                                    entry.icon = hIcon
                                end
                                changed = true
                            end
                        end
                    end
                elseif entry.spellId or entry.name then
                    local hid, hName, hIcon = ResolveHighestSpell(SafeNum(entry.spellId), SafeStr(entry.name))
                    if hid and hid ~= entry.spellId then entry.spellId = hid; changed = true end
                    if hName and hName ~= entry.name then entry.name = hName; changed = true end
                    if hIcon and hIcon ~= entry.icon then entry.icon = hIcon; changed = true end
                end
            end
        end
    end
    if builderFrame and builderFrame._draft and type(builderFrame._draft.spells) == "table" then
        for s = 1, 5 do
            local sp = builderFrame._draft.spells[s]
            if type(sp) == "table" and (sp.spellId or sp.name) then
                local hid, hName, hIcon = ResolveHighestSpell(SafeNum(sp.spellId), SafeStr(sp.name))
                if hid then sp.spellId = hid end
                if hName then sp.name = hName end
                if hIcon then sp.icon = hIcon end
            end
        end
    end
    return changed
end

local function LoadBuilderDraftForSlot(extraIdx)
    if not builderFrame then return end
    local idx = SafeNum(extraIdx) or 1
    if idx < 1 or idx > TOTAL_EXTRA_SLOTS then idx = 1 end
    local db = InitDB()
    builderFrame._selectedExtra = idx
    builderFrame._selectedExtraBar = math.ceil(idx / SLOTS_PER_ROW)
    builderFrame._activeSquare = 1
    local saved = db.extraSlots and db.extraSlots[idx]
    local draft = { icon = nil, mode = "sequence", autoForm = "none", customMacro = nil, spells = {} }
    if type(saved) == "table" then
        draft.icon = saved.icon
        draft.mode = (saved.mode == "parallel") and "parallel" or "sequence"
        draft.autoForm = (saved.autoForm == "cat" or saved.autoForm == "bear") and saved.autoForm or "none"
        draft.customMacro = (type(saved.customMacro) == "string" and saved.customMacro:match("%S")) and NormalizeMacroText(saved.customMacro) or nil
        if type(saved.spells) == "table" then
            for i = 1, 5 do
                local sp = saved.spells[i]
                if type(sp) == "table" then
                    if sp.kind == "item" then
                        draft.spells[i] = {
                            kind   = "item",
                            itemId = sp.itemId or sp.spellId,
                            slotId = sp.slotId,
                            name   = sp.name,
                            icon   = sp.icon,
                        }
                    else
                        local hid, hName, hIcon = ResolveHighestSpell(SafeNum(sp.spellId), SafeStr(sp.name))
                        draft.spells[i] = {
                            kind    = "spell",
                            spellId = hid or sp.spellId,
                            name    = hName or sp.name,
                            icon    = hIcon or sp.icon,
                        }
                    end
                end
            end
        elseif saved.spellId or saved.name then
            local hid, hName, hIcon = ResolveHighestSpell(SafeNum(saved.spellId), SafeStr(saved.name))
            draft.spells[1] = { spellId = hid or saved.spellId, name = hName or saved.name, icon = hIcon or saved.icon }
        end
    end
    builderFrame._draft = draft
end
MDM.LoadBuilderDraftForSlot = LoadBuilderDraftForSlot

local function AddSpellToBuilderDraft(sid, sName, sIcon, squareIndex, entryMeta)
    if not builderFrame then return end
    local draft = builderFrame._draft or { icon = nil, mode = "sequence", autoForm = "none", spells = {} }
    local isItem = (type(entryMeta) == "table" and entryMeta.kind == "item")
    local newEntry
    local icon
    if isItem then
        local cleanNm = SafeStr(entryMeta.rawName) or SafeStr(sName)
        if not cleanNm and not sid and not entryMeta.slotId then return end
        icon = sIcon or (entryMeta and entryMeta.icon) or "Interface\\Icons\\INV_Misc_Bag_08"
        newEntry = {
            kind   = "item",
            itemId = SafeNum(entryMeta.itemId or sid),
            slotId = SafeNum(entryMeta.slotId),
            name   = cleanNm or ("Предмет #" .. tostring(sid or entryMeta.slotId)),
            icon   = icon,
        }
    else
        local hid, hName, hIcon = ResolveHighestSpell(SafeNum(sid), SafeStr(entryMeta and entryMeta.rawName or sName))
        local useSid = hid or SafeNum(sid)
        local cleanName = hName or CleanSpellName(sName) or (useSid and GetSpellNameSafe(useSid, nil, false)) or sName
        if not cleanName then return end
        icon = hIcon or sIcon or (useSid and GetSpellIconSafe(useSid, TEX_CAT_FALLBACK)) or TEX_CAT_FALLBACK
        newEntry = { kind = "spell", spellId = useSid, name = cleanName, icon = icon }
    end
    local targetSq = squareIndex
    if not targetSq then
        for i = 1, 5 do
            if not draft.spells[i] then
                targetSq = i
                break
            end
        end
        targetSq = targetSq or builderFrame._activeSquare or 1
    end
    draft.spells[targetSq] = newEntry
    if not draft.icon then
        draft.icon = icon
    end
    builderFrame._activeSquare = (targetSq < 5) and (targetSq + 1) or 5
    builderFrame._draft = draft
    if RefreshBuilderUI then RefreshBuilderUI() end
end

local dragCursorFrame = nil
local activeDragPayload = nil

local function IsPointInFrame(frame, ux, uy)
    if not frame or (frame.IsShown and not frame:IsShown()) then return false end
    if not frame.GetLeft or not frame.GetRight or not frame.GetBottom or not frame.GetTop then return false end
    local l, r, b, t = frame:GetLeft(), frame:GetRight(), frame:GetBottom(), frame:GetTop()
    if not l or not r or not b or not t then return false end
    local fScale = (frame.GetEffectiveScale and frame:GetEffectiveScale()) or 1
    local uScale = (UIParent.GetEffectiveScale and UIParent:GetEffectiveScale()) or 1
    if uScale > 0 and fScale > 0 then
        local ratio = fScale / uScale
        l, r, b, t = l * ratio, r * ratio, b * ratio, t * ratio
    end
    return ux >= l and ux <= r and uy >= b and uy <= t
end

local function SetDropHighlights(active)
    if builderFrame and builderFrame.squares then
        for sq = 1, 5 do
            local box = builderFrame.squares[sq]
            if box and box.SetBackdropBorderColor then
                if active then
                    box:SetBackdropBorderColor(0.35, 0.95, 0.48, 1.0)
                elseif sq == (builderFrame._activeSquare or 1) then
                    box:SetBackdropBorderColor(0.98, 0.78, 0.18, 1.0)
                else
                    box:SetBackdropBorderColor(0.46, 0.30, 0.14, 0.95)
                end
            end
        end
    end
    local allowBarBuff = activeDragPayload and activeDragPayload.kind == "spell"
    for i = 1, #buttons do
        local b = buttons[i]
        if b and (b._spec.isExtra or (allowBarBuff and b._spec.isBuff)) then
            if b.SetBackdropBorderColor then
                if active then
                    b:SetBackdropBorderColor(0.40, 1.0, 0.55, 1.0)
                elseif b._isEmptySlot then
                    b:SetBackdropBorderColor(0.28, 0.34, 0.44, 0.55)
                else
                    b:SetBackdropBorderColor(b._spec.borderR, b._spec.borderG, b._spec.borderB, 0.92)
                end
            end
        end
    end
end

local function DropBuilderDragOnFrame(target, payload)
    local p = payload or activeDragPayload
    if not p or not target then return false end
    if InCombatLockdown and InCombatLockdown() then
        PrintMsg("Нельзя перетаскивать заклинания на панель в бою.")
        return false
    end

    if builderFrame and builderFrame.squares then
        for sq = 1, 5 do
            if target == builderFrame.squares[sq] and (p.kind == "spell" or p.kind == "item") then
                if p.fromSq and p.fromSq ~= sq and builderFrame._draft and builderFrame._draft.spells then
                    local old = builderFrame._draft.spells[sq]
                    builderFrame._draft.spells[sq] = builderFrame._draft.spells[p.fromSq]
                    builderFrame._draft.spells[p.fromSq] = old
                    builderFrame._activeSquare = sq
                    if RefreshBuilderUI then RefreshBuilderUI() end
                else
                    AddSpellToBuilderDraft(p.spellId or p.itemId, p.name, p.icon, sq, p)
                end
                return true
            end
        end
    end

    if builderFrame and target == builderFrame.previewBtn and p.icon then
        builderFrame._draft.icon = p.icon
        if RefreshBuilderUI then RefreshBuilderUI() end
        return true
    end

    if target._spec and target._spec.isExtra then
        local exIdx = target._spec.extraIndex
        if p.kind == "build" and type(p.draft) == "table" then
            if SaveExtraBuilderSlot(exIdx, p.draft) then
                if builderFrame then LoadBuilderDraftForSlot(exIdx) end
                if RefreshBuilderUI then RefreshBuilderUI() end
                TriggerButtonFlash(target)
                PrintMsg(string.format("Сборка перенесена в слот верхней панели #%d!", exIdx))
                return true
            end
        elseif p.kind == "spell" or p.kind == "item" then
            SaveExtraBuilderSlot(exIdx, {
                icon   = p.icon,
                mode   = "sequence",
                spells = { {
                    kind    = p.kind,
                    spellId = p.spellId,
                    itemId  = p.itemId,
                    slotId  = p.slotId,
                    name    = p.rawName or p.name,
                    icon    = p.icon,
                } },
            })
            TriggerButtonFlash(target)
            PrintMsg(string.format("Своя панель #%d -> «%s»", exIdx, tostring(p.name or p.spellId or p.itemId)))
            return true
        end
    elseif target._spec and target._spec.isBuff and p.kind == "spell" then
        local db = InitDB()
        db.buffSlots[target._spec.buffIndex] = {
            spellId = p.spellId,
            name    = p.name,
            icon    = p.icon,
        }
        ApplySecureMacro()
        UpdateCooldownVisuals(true)
        TriggerButtonFlash(target)
        PrintMsg(string.format("Слот бафов #%d -> «%s»", target._spec.buffIndex, tostring(p.name or p.spellId)))
        return true
    end
    return false
end

local function FindDropTargetAtCursor(ux, uy)
    if builderFrame and builderFrame:IsShown() then
        if builderFrame.squares then
            for sq = 1, 5 do
                if IsPointInFrame(builderFrame.squares[sq], ux, uy) then
                    return builderFrame.squares[sq]
                end
            end
        end
        if IsPointInFrame(builderFrame.previewBtn, ux, uy) then
            return builderFrame.previewBtn
        end
    end
    for i = 1, #buttons do
        local b = buttons[i]
        if (b._spec.isExtra or b._spec.isBuff) and IsPointInFrame(b, ux, uy) then
            return b
        end
    end
    return nil
end

local function StopBuilderDrag(doDrop)
    local p = activeDragPayload
    activeDragPayload = nil
    if dragCursorFrame then
        dragCursorFrame:SetScript("OnUpdate", nil)
        dragCursorFrame:Hide()
    end
    SetDropHighlights(false)
    if doDrop and p and GetCursorPosition then
        local cx, cy = GetCursorPosition()
        cx, cy = SafeNum(cx), SafeNum(cy)
        local uScale = SafeNum(UIParent.GetEffectiveScale and UIParent:GetEffectiveScale()) or 1
        if cx and cy and uScale > 0 then
            local target = FindDropTargetAtCursor(cx / uScale, cy / uScale)
            if target then
                DropBuilderDragOnFrame(target, p)
            end
        end
    end
end

local function StartBuilderDrag(payload)
    if type(payload) ~= "table" then return end
    activeDragPayload = payload
    if not dragCursorFrame then
        local df = CreateFrame("Frame", "LookDruWarDragCursor", UIParent, BACKDROP_TEMPLATE)
        df:SetSize(38, 38)
        df:SetFrameStrata("TOOLTIP")
        df:SetFrameLevel(99)
        LDWTheme.ApplyBackdrop(df, 0.055, 0.071, 0.102, 0.96, 0.863, 0.655, 0.498, 1.0, 1)
        local ic = df:CreateTexture(nil, "ARTWORK")
        ic:SetPoint("TOPLEFT", 3, -3)
        ic:SetPoint("BOTTOMRIGHT", -3, 3)
        ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        df.icon = ic
        local lbl = df:CreateFontString(nil, "OVERLAY")
        lbl:SetPoint("TOP", df, "BOTTOM", 0, -3)
        LDWTheme.ApplyFont(lbl, "semibold", 11)
        if lbl.SetTextColor then lbl:SetTextColor(0.863, 0.655, 0.498, 1.0) end
        df.lbl = lbl
        dragCursorFrame = df
    end
    dragCursorFrame.icon:SetTexture(payload.icon or TEX_CAT_FALLBACK)
    dragCursorFrame.lbl:SetText(payload.name or "")
    dragCursorFrame:Show()
    SetDropHighlights(true)
    dragCursorFrame:SetScript("OnUpdate", function(self)
        if IsMouseButtonDown and SafeBool(IsMouseButtonDown("LeftButton")) == false then
            StopBuilderDrag(true)
            return
        end
        if GetCursorPosition then
            local cx, cy = GetCursorPosition()
            cx, cy = SafeNum(cx), SafeNum(cy)
            local uScale = SafeNum(UIParent.GetEffectiveScale and UIParent:GetEffectiveScale()) or 1
            if cx and cy and uScale > 0 then
                self:ClearAllPoints()
                self:SetPoint("CENTER", UIParent, "BOTTOMLEFT", cx / uScale, cy / uScale)
            end
        end
    end)
end

local FERAL_CATEGORY_IDS = {
    [768] = true, [5215] = true, [9005] = true, [6785] = true, [1822] = true,
    [1082] = true, [5217] = true, [50334] = true, [16857] = true, [22568] = true,
    [1079] = true, [5221] = true, [33876] = true, [52610] = true, [49376] = true,
    [16979] = true, [5487] = true, [9634] = true, [5211] = true, [22570] = true,
    [1850] = true, [22812] = true, [22842] = true, [61336] = true, [6807] = true,
    [779] = true, [33878] = true, [33745] = true, [5229] = true, [99] = true,
    [6795] = true, [783] = true, [1066] = true, [40120] = true, [33943] = true,
    [1322605] = true, [407995] = true, [1238069] = true, [1238070] = true,
    [1328617] = true, [1328616] = true, [414644] = true, [1235826] = true, [1235827] = true,
    [1238122] = true, [770] = true,
}

local function IsFeralCategorySpell(entry)
    if not entry then return false end
    if entry.spellId and FERAL_CATEGORY_IDS[entry.spellId] then return true end
    local low = NormalizeSpellKey(entry.name)
    if not low then return false end
    for _, pat in ipairs({
        "кош", "медвед", "звер", "поход", "водн", "облик", "крадущ", "порыв",
        "увечь", "полос", "наскок", "накинут", "разорв", "рана", "укус", "дикий рев",
        "тигрин", "берсерк", "трепк", "размах", "растерз", "исступл", "рык", "инстинкт",
        "калеч", "оглуш", "огонь %(звер", "cat", "bear", "prowl", "shred", "rip", "rake", "ferocious",
    }) do
        if low:find(pat) then return true end
    end
    return false
end

local function GetFilteredSpellBook(category, searchText)
    local q = SafeStr(searchText)
    local qLow = q and Utf8Lower(q:gsub("^%s+", ""):gsub("%s+$", "")) or nil
    if qLow == "" then qLow = nil end
    local res = {}
    if category == "items" then
        local items = MDM.itemList or {}
        for i = 1, #items do
            local e = items[i]
            if not qLow then
                res[#res + 1] = e
            else
                local nLow = e.name and Utf8Lower(e.name)
                if nLow and nLow:find(qLow, 1, true) then
                    res[#res + 1] = e
                end
            end
        end
        return res
    end
    for i = 1, #spellBookList do
        local e = spellBookList[i]
        local catOk = (not category or category == "all")
        if not catOk then
            local isFeral = IsFeralCategorySpell(e)
            catOk = (category == "feral" and isFeral) or (category == "utility" and not isFeral)
        end
        if catOk then
            if not qLow then
                res[#res + 1] = e
            else
                local nLow = e.name and Utf8Lower(e.name)
                if nLow and nLow:find(qLow, 1, true) then
                    res[#res + 1] = e
                end
            end
        end
    end
    return res
end

local function SetBuilderScale(newScale)
    local db = InitDB()
    local s = tonumber(newScale) or db.bookScale or 1.0
    if s > 2.5 then s = s / 100 end
    if s < 0.70 then s = 0.70 elseif s > 1.40 then s = 1.40 end
    s = math.floor(s * 100 + 0.5) / 100
    db.bookScale = s
    if builderFrame then
        if builderFrame.SetScale then pcall(builderFrame.SetScale, builderFrame, s) end
        if builderFrame.scaleValBtn and builderFrame.scaleValBtn.label then
            builderFrame.scaleValBtn.label:SetText(tostring(math.floor(s * 100 + 0.5)) .. "%")
        end
    end
    if settingsFrame then RefreshSettingsUI() end
    return s
end

local function UpdateMacroStatusDisplay(f, draft, macroText)
    if not f then return end
    local text = NormalizeMacroText(macroText or "")
    local autoText = BuildAutoExtraMacro(draft or {})
    local isCustom = type(draft and draft.customMacro) == "string"
        and NormalizeMacroText(draft.customMacro):match("%S") ~= nil
        and NormalizeMacroText(draft.customMacro) ~= autoText

    local mLen = #text
    local lenColor = (mLen > 255) and "|cffff6b6b" or "|cffdca77f"
    if f.macroLenTxt then
        f.macroLenTxt:SetText(lenColor .. mLen .. "|r |cff8c96a8/ 255|r")
    end
    if f.macroModeBadge then
        if isCustom then
            f.macroModeBadge:SetText("|cff4ade80[Свой макрос]|r |cff8c96a8— сохранится как есть|r")
        elseif mLen > 0 then
            f.macroModeBadge:SetText("|cffdca77f[Авто]|r |cff8c96a8— можно дописывать вручную|r")
        else
            f.macroModeBadge:SetText("|cff8c96a8Кликните сюда, чтобы написать макрос вручную|r")
        end
    end
    if f.resetMacroBtn then
        if f.resetMacroBtn.SetVariant then
            f.resetMacroBtn:SetVariant(isCustom and "amber" or "slate")
        end
        if f.resetMacroBtn.SetAlpha then
            f.resetMacroBtn:SetAlpha(isCustom and 1.0 or 0.55)
        end
    end
end

local function LayoutBuilderFrame(f)
    if not f or not f.buildWell or not f.spellWell or not f.slotWell then return end
    local w = SafeNum(f.GetWidth and f:GetWidth()) or 980
    local h = SafeNum(f.GetHeight and f:GetHeight()) or 640
    if w < 860 then w = 860 elseif w > 1260 then w = 1260 end
    if h < 568 then h = 568 elseif h > 840 then h = 840 end

    -- Match baked-in vertical divider on mdnf-bg-forever.png (at ~22.91% of width)
    local sidebarW = math.floor(w * 0.2291 + 0.5)
    local sbPad = math.max(10, math.min(14, math.floor(sidebarW * 0.055)))
    local sbInnerW = math.max(150, sidebarW - 2 * sbPad)
    if f.sb then f.sb:SetWidth(sidebarW) end

    local navCount = f.navTabs and #f.navTabs or 3
    if f.navTabs then
        for ni = 1, navCount do
            local nb = f.navTabs[ni]
            if nb then
                nb:SetSize(sbInnerW, 28)
                nb:ClearAllPoints()
                nb:SetPoint("TOPLEFT", f.sb, "TOPLEFT", sbPad, -76 - (ni - 1) * 30)
            end
        end
    end
    local navBottomY = -76 - navCount * 30 - 6
    if f.navProfile then
        f.navProfile:SetSize(sbInnerW, 28)
        f.navProfile:ClearAllPoints()
        f.navProfile:SetPoint("TOPLEFT", f.sb, "TOPLEFT", sbPad, navBottomY)
        navBottomY = navBottomY - 30
    end
    if f.navSettings then
        f.navSettings:SetSize(sbInnerW, 28)
        f.navSettings:ClearAllPoints()
        f.navSettings:SetPoint("TOPLEFT", f.sb, "TOPLEFT", sbPad, navBottomY)
        navBottomY = navBottomY - 34
    end
    if f.searchBox then
        f.searchBox:SetSize(sbInnerW, 28)
        f.searchBox:ClearAllPoints()
        f.searchBox:SetPoint("TOPLEFT", f.sb, "TOPLEFT", sbPad, navBottomY)
        navBottomY = navBottomY - 36
    end
    if f.statsCard then
        local statsH = math.min(170, math.max(132, h + navBottomY - 36))
        f.statsCard:SetSize(sbInnerW, statsH)
        f.statsCard:ClearAllPoints()
        f.statsCard:SetPoint("TOP", f.sb, "TOP", 0, navBottomY)
        if f.statLabels and f.statVals then
            local lblSz = (sbInnerW < 185) and 11.5 or 13.0
            local valSz = (sbInnerW < 185) and 14.5 or 16.5
            for si = 1, #f.statLabels do
                LDWTheme.ApplyFont(f.statLabels[si], "semibold", lblSz)
                LDWTheme.ApplyFont(f.statVals[si], "bold", valSz)
            end
        end
    end

    local rightX = sidebarW + 14
    local workW = w - rightX - 14
    local wellGap = 10
    local availColsW = workW - wellGap
    local leftW = math.max(332, math.min(460, math.floor(availColsW * 0.49)))
    local spellW = availColsW - leftW
    local wellH = math.max(360, h - 138 - 44)

    if f.hdrTitle and f.scaleMinusBtn then
        f.hdrTitle:ClearAllPoints()
        f.hdrTitle:SetPoint("TOPLEFT", f, "TOPLEFT", rightX, -12)
        f.hdrTitle:SetPoint("RIGHT", f.scaleMinusBtn, "LEFT", -10, 0)
    end
    if f.hdrSub and f.hdrTitle and f.scaleMinusBtn then
        f.hdrSub:ClearAllPoints()
        f.hdrSub:SetPoint("TOPLEFT", f.hdrTitle, "BOTTOMLEFT", 0, -2)
        f.hdrSub:SetPoint("RIGHT", f.scaleMinusBtn, "LEFT", -10, 0)
    end

    f.slotWell:ClearAllPoints()
    f.slotWell:SetPoint("TOPLEFT", f, "TOPLEFT", rightX, -76)
    f.slotWell:SetPoint("TOPRIGHT", f, "TOPRIGHT", -14, -76)

    f.buildWell:ClearAllPoints()
    f.buildWell:SetPoint("TOPLEFT", f.slotWell, "BOTTOMLEFT", 0, -8)
    f.buildWell:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", rightX, 44)
    f.buildWell:SetWidth(leftW)

    -- 1. Distribute #1..#11 upper bar slots evenly inside slotWell after row controls
    local stripLeft = 158
    local stripRightPad = 12
    local stripW = math.max(300, workW - stripLeft - stripRightPad)
    local slotGap = math.max(4, math.min(8, math.floor(stripW * 0.012)))
    local slotSize = math.max(26, math.min(38, math.floor((stripW - (SLOTS_PER_ROW - 1) * slotGap) / SLOTS_PER_ROW)))
    local totalSlotsW = SLOTS_PER_ROW * slotSize + (SLOTS_PER_ROW - 1) * slotGap
    local startSlotX = stripLeft + math.max(0, math.floor((stripW - totalSlotsW) / 2))
    for i = 1, SLOTS_PER_ROW do
        local sbBtn = f.slotButtons and f.slotButtons[i]
        if sbBtn then
            sbBtn:SetSize(slotSize, slotSize)
            sbBtn:ClearAllPoints()
            sbBtn:SetPoint("LEFT", f.slotWell, "LEFT", startSlotX + (i - 1) * (slotSize + slotGap), 0)
        end
    end

    -- 2. Left buildWell interior: Sequence, Icons, Mode Pills, Macro Box, Footer Buttons
    local inW = leftW - 24
    local sqGap = 6
    local arrowW = 14
    local sqSize = math.max(32, math.min(44, math.floor((inW - 44 - arrowW - 8 - 4 * sqGap) / 5)))
    local icoMinGap = 5
    local icoSize = math.max(23, math.min(34, math.floor((inW - 8 * icoMinGap) / 9)))

    -- Adapt vertical heights on shorter windows so Macro EditBox always keeps comfortable height
    local maxIconsAndSqH = math.max(76, wellH - 310)
    if (sqSize + 2 + 2 * icoSize) > maxIconsAndSqH then
        local scale = maxIconsAndSqH / (sqSize + 2 + 2 * icoSize)
        sqSize = math.max(32, math.floor(sqSize * scale))
        icoSize = math.max(23, math.floor(icoSize * scale))
    end

    local prevSize = math.min(46, sqSize + 2)
    if f.previewBtn then
        f.previewBtn:SetSize(prevSize, prevSize)
        f.previewBtn:ClearAllPoints()
        f.previewBtn:SetPoint("TOPLEFT", f.buildWell, "TOPLEFT", 12, -31)
    end
    if f.chainArrowTxt and f.previewBtn then
        f.chainArrowTxt:ClearAllPoints()
        f.chainArrowTxt:SetPoint("LEFT", f.previewBtn, "RIGHT", 4, 0)
    end
    local sqStartX = 12 + prevSize + arrowW + 6
    local actualSqGap = math.max(4, math.min(10, math.floor((inW - prevSize - arrowW - 6 - 5 * sqSize) / 4)))
    for sq = 1, 5 do
        local box = f.squares and f.squares[sq]
        if box then
            box:SetSize(sqSize, sqSize)
            box:ClearAllPoints()
            box:SetPoint("TOPLEFT", f.buildWell, "TOPLEFT", sqStartX + (sq - 1) * (sqSize + actualSqGap), -31 - math.floor((prevSize - sqSize) / 2))
        end
    end

    -- Section 2: Preset Icons (9 columns x 2 rows)
    local sec2Y = -31 - prevSize - 12
    if f.sec2Lbl then
        f.sec2Lbl:ClearAllPoints()
        f.sec2Lbl:SetPoint("TOPLEFT", f.buildWell, "TOPLEFT", 12, sec2Y)
    end
    if f.autoIcoBtn then
        f.autoIcoBtn:ClearAllPoints()
        f.autoIcoBtn:SetPoint("TOPRIGHT", f.buildWell, "TOPRIGHT", -12, sec2Y + 2)
    end

    local icoGap = math.max(4, math.floor((inW - 9 * icoSize) / 8))
    local icoGridW = 9 * icoSize + 8 * icoGap
    local icoStartX = 12 + math.max(0, math.floor((inW - icoGridW) / 2))
    local icoStartY = sec2Y - 22
    local iconList = f.iconButtons or {}
    for ii = 1, #iconList do
        local ib = iconList[ii]
        local col = (ii - 1) % 9
        local row = math.floor((ii - 1) / 9)
        ib:SetSize(icoSize, icoSize)
        ib:ClearAllPoints()
        ib:SetPoint("TOPLEFT", f.buildWell, "TOPLEFT", icoStartX + col * (icoSize + icoGap), icoStartY - row * (icoSize + 6))
    end

    -- Mode & Form pills row cleanly below row 2 of icons
    local modeY = icoStartY - 2 * icoSize - 14
    local pillGap = 6
    local pillAvail = inW - 2 * pillGap
    local w1 = math.floor(pillAvail * 0.37)
    local w2 = math.floor(pillAvail * 0.27)
    local w3 = pillAvail - w1 - w2
    if f.modeSeqBtn and f.modeAllBtn and f.formBtn then
        f.modeSeqBtn:SetSize(w1, 24)
        f.modeSeqBtn:ClearAllPoints()
        f.modeSeqBtn:SetPoint("TOPLEFT", f.buildWell, "TOPLEFT", 12, modeY)
        f.modeSeqBtn:SetPillText(w1 < 104 and "Серия" or "Серия (по клику)")

        f.modeAllBtn:SetSize(w2, 24)
        f.modeAllBtn:ClearAllPoints()
        f.modeAllBtn:SetPoint("LEFT", f.modeSeqBtn, "RIGHT", pillGap, 0)

        f.formBtn:SetSize(w3, 24)
        f.formBtn:ClearAllPoints()
        f.formBtn:SetPoint("LEFT", f.modeAllBtn, "RIGHT", pillGap, 0)
    end

    -- Section 3: Editable Macro Header + Templates + Box + Action Footer
    local sec3Y = modeY - 34
    local bindW = math.max(88, math.min(116, math.floor(inW * 0.30)))
    if f.bindSlotBtn then
        f.bindSlotBtn:SetSize(bindW, 20)
        f.bindSlotBtn:ClearAllPoints()
        f.bindSlotBtn:SetPoint("TOPRIGHT", f.buildWell, "TOPRIGHT", -12, sec3Y + 2)
    end
    if f.resetMacroBtn and f.bindSlotBtn then
        f.resetMacroBtn:SetSize(44, 20)
        f.resetMacroBtn:ClearAllPoints()
        f.resetMacroBtn:SetPoint("RIGHT", f.bindSlotBtn, "LEFT", -4, 0)
    end
    if f.tmplBtn and f.resetMacroBtn then
        f.tmplBtn:SetSize(68, 20)
        f.tmplBtn:ClearAllPoints()
        f.tmplBtn:SetPoint("RIGHT", f.resetMacroBtn, "LEFT", -4, 0)
    end
    if f.sec3Lbl then
        f.sec3Lbl:ClearAllPoints()
        f.sec3Lbl:SetPoint("TOPLEFT", f.buildWell, "TOPLEFT", 12, sec3Y)
        if f.tmplBtn then
            f.sec3Lbl:SetPoint("RIGHT", f.tmplBtn, "LEFT", -6, 0)
        elseif f.resetMacroBtn then
            f.sec3Lbl:SetPoint("RIGHT", f.resetMacroBtn, "LEFT", -6, 0)
        end
    end

    if f.prevBox then
        f.prevBox:ClearAllPoints()
        f.prevBox:SetPoint("TOPLEFT", f.buildWell, "TOPLEFT", 12, sec3Y - 22)
        f.prevBox:SetPoint("BOTTOMRIGHT", f.buildWell, "BOTTOMRIGHT", -12, 48)
        local scrollW = math.max(200, inW - 28)
        local scrollH = math.max(64, wellH - (math.abs(sec3Y) + 22 + 48 + 29))
        if f.macroEditBox then
            f.macroEditBox:SetSize(scrollW, scrollH)
        end
    end

    local actGap = 6
    local actAvail = inW - 2 * actGap
    local sw = math.floor(actAvail * 0.41)
    local cw = math.floor(actAvail * 0.31)
    local rw = actAvail - sw - cw
    if f.saveBtn and f.copyBtn and f.clearBtn then
        f.saveBtn:SetSize(sw, 28)
        f.saveBtn:ClearAllPoints()
        f.saveBtn:SetPoint("BOTTOMLEFT", f.buildWell, "BOTTOMLEFT", 12, 12)

        f.copyBtn:SetSize(cw, 28)
        f.copyBtn:ClearAllPoints()
        f.copyBtn:SetPoint("LEFT", f.saveBtn, "RIGHT", actGap, 0)

        f.clearBtn:SetSize(rw, 28)
        f.clearBtn:ClearAllPoints()
        f.clearBtn:SetPoint("LEFT", f.copyBtn, "RIGHT", actGap, 0)
    end

    -- 3. Right spellWell interior: Adaptive columns & rows strictly above 42px footer
    local cols = (spellW >= 540) and 3 or 2
    local gapX = 8
    local gapY = 6
    local cellH = 38
    local availGridH = math.max(180, wellH - 34 - 48)
    local visRows = math.max(4, math.min(12, math.floor((availGridH + gapY) / (cellH + gapY))))
    local perPage = math.min(#(f.bookCells or {}), cols * visRows)
    f._perPage = perPage

    local cellW = math.max(120, math.floor((spellW - 20 - (cols - 1) * gapX) / cols))
    local fontSz = (cellW < 150) and 10.5 or 11
    for bi = 1, #(f.bookCells or {}) do
        local cell = f.bookCells[bi]
        if bi <= perPage then
            local col = (bi - 1) % cols
            local row = math.floor((bi - 1) / cols)
            cell:SetSize(cellW, cellH)
            cell:ClearAllPoints()
            cell:SetPoint("TOPLEFT", f.spellWell, "TOPLEFT", 10 + col * (cellW + gapX), -34 - row * (cellH + gapY))
            if cell.nameTxt then
                LDWTheme.ApplyFont(cell.nameTxt, "semibold", fontSz)
            end
        else
            cell:Hide()
        end
    end

    -- 4. Bottom Footer Buttons aligned to work panel edges
    if f.footProfBtn then
        f.footProfBtn:ClearAllPoints()
        f.footProfBtn:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", rightX, 9)
        f.footProfBtn:SetWidth(math.max(150, math.min(220, math.floor(workW * 0.30))))
    end
    if f.footCodecBtn and f.footProfBtn then
        f.footCodecBtn:ClearAllPoints()
        f.footCodecBtn:SetPoint("LEFT", f.footProfBtn, "RIGHT", 8, 0)
        f.footCodecBtn:SetWidth(math.max(126, math.min(162, math.floor(workW * 0.22))))
    end
    if f.footCloseBtn then
        f.footCloseBtn:ClearAllPoints()
        f.footCloseBtn:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -14, 9)
    end
end

RefreshBuilderUI = function()
    if not builderFrame then return end
    local f = builderFrame
    LayoutBuilderFrame(f)
    local db = InitDB()
    local draft = f._draft or { spells = {}, mode = "sequence", autoForm = "none" }
    local addedBars = ClampAddedBars(db.addedExtraBars)
    local activeBars = 1 + addedBars
    local activeExtraCount = activeBars * SLOTS_PER_ROW
    local sel = f._selectedExtra or 1
    if sel < 1 or sel > TOTAL_EXTRA_SLOTS then sel = 1 end
    local selectedBar = f._selectedExtraBar or math.ceil(sel / SLOTS_PER_ROW)
    if selectedBar < 1 then selectedBar = 1 elseif selectedBar > activeBars then selectedBar = activeBars end
    f._selectedExtraBar = selectedBar

    if f.slotBarTxt then
        if activeBars > 1 then
            f.slotBarTxt:SetText("ПАНЕЛЬ " .. tostring(selectedBar) .. "/" .. tostring(activeBars))
        else
            f.slotBarTxt:SetText("ПАНЕЛЬ 1")
        end
    end
    if f.prevBarBtn and f.prevBarBtn.SetAlpha then f.prevBarBtn:SetAlpha(selectedBar > 1 and 1.0 or 0.38) end
    if f.nextBarBtn and f.nextBarBtn.SetAlpha then f.nextBarBtn:SetAlpha(selectedBar < activeBars and 1.0 or 0.38) end
    if f.remBarBtn and f.remBarBtn.SetAlpha then f.remBarBtn:SetAlpha(addedBars > 0 and 1.0 or 0.38) end
    if f.addBarBtn and f.addBarBtn.SetAlpha then f.addBarBtn:SetAlpha(addedBars < MAX_ADDED_BARS and 1.0 or 0.38) end

    local scPct = math.floor((db.bookScale or 1.0) * 100 + 0.5)
    if f.scaleValBtn then
        f.scaleValBtn:SetPillText(tostring(scPct) .. "%")
    end

    local configuredBuilds = 0
    for ei = 1, TOTAL_EXTRA_SLOTS do
        if type(db.extraSlots) == "table" and type(db.extraSlots[ei]) == "table" then
            configuredBuilds = configuredBuilds + 1
        end
    end
    for i = 1, SLOTS_PER_ROW do
        local sb = f.slotButtons[i]
        local exIdx = (selectedBar - 1) * SLOTS_PER_ROW + i
        if sb then
            sb._extraIdx = exIdx
            local _, _, sIcon, _, _, isEmpty = ResolveExtraSlotInfo(exIdx)
            if sIcon and sb.icon then sb.icon:SetTexture(sIcon) end
            if sb.icon then sb.icon:SetAlpha(isEmpty and 0.35 or 1.0) end
            if sb.SetBackdropBorderColor then
                if exIdx == sel then
                    sb:SetBackdropBorderColor(0.863, 0.655, 0.498, 1.0)
                    if sb.SetBackdropColor then sb:SetBackdropColor(0.863, 0.655, 0.498, 0.16) end
                elseif not isEmpty then
                    sb:SetBackdropBorderColor(0.720, 0.780, 0.920, 0.36)
                    if sb.SetBackdropColor then sb:SetBackdropColor(0.068, 0.086, 0.125, 0.95) end
                else
                    sb:SetBackdropBorderColor(0.720, 0.780, 0.920, 0.16)
                    if sb.SetBackdropColor then sb:SetBackdropColor(0.031, 0.039, 0.063, 0.96) end
                end
            end
        end
    end

    local btnIcon = draft.icon
    if not btnIcon then
        for sq = 1, 5 do
            if draft.spells and draft.spells[sq] and draft.spells[sq].icon then
                btnIcon = draft.spells[sq].icon
                break
            end
        end
    end
    f.previewBtn.icon:SetTexture(btnIcon or "Interface\\PaperDoll\\UI-Backpack-EmptySlot")

    for sq = 1, 5 do
        local box = f.squares[sq]
        local sp = draft.spells and draft.spells[sq]
        if sp then
            box.icon:SetTexture(sp.icon or TEX_CAT_FALLBACK)
            box.icon:SetAlpha(1.0)
            box.numTxt:SetText("")
        else
            box.icon:SetTexture("Interface\\PaperDoll\\UI-Backpack-EmptySlot")
            box.icon:SetAlpha(0.32)
            box.numTxt:SetText(tostring(sq))
        end
        if box.SetBackdropBorderColor then
            if sq == (f._activeSquare or 1) then
                box:SetBackdropBorderColor(0.863, 0.655, 0.498, 1.0)
                if box.SetBackdropColor then box:SetBackdropColor(0.863, 0.655, 0.498, 0.12) end
            else
                box:SetBackdropBorderColor(0.720, 0.780, 0.920, 0.22)
                if box.SetBackdropColor then box:SetBackdropColor(0.055, 0.071, 0.102, 0.95) end
            end
        end
    end

    local isSeq = (draft.mode ~= "parallel")
    if f.modeSeqBtn and f.modeSeqBtn.SetVariant then
        f.modeSeqBtn:SetVariant(isSeq and "amber" or "slate")
        f.modeAllBtn:SetVariant((not isSeq) and "amber" or "slate")
    end

    local formText = "Форма: Любая"
    if draft.autoForm == "cat" then formText = "Форма: Кот"
    elseif draft.autoForm == "bear" then formText = "Форма: Медведь" end
    if f.formBtn then
        f.formBtn:SetPillText(formText)
        f.formBtn:SetVariant((draft.autoForm and draft.autoForm ~= "none") and "bronze" or "slate")
    end

    local slotHotkey = db.hotkeys[GetExtraSlotId(sel)]
    if f.bindSlotBtn then
        local colNum = ((sel - 1) % SLOTS_PER_ROW) + 1
        local rowNum = math.floor((sel - 1) / SLOTS_PER_ROW) + 1
        local tag = (rowNum > 1) and string.format("П%d.%d", rowNum, colNum) or ("#" .. tostring(sel))
        f.bindSlotBtn:SetPillText("Бинд " .. tag .. ": " .. ((slotHotkey and slotHotkey ~= "") and FormatShortHotkey(slotHotkey) or "нет"))
        f.bindSlotBtn:SetVariant((slotHotkey and slotHotkey ~= "") and "bronze" or "slate")
    end

    local displayMacro = ""
    if type(draft.customMacro) == "string" then
        displayMacro = NormalizeMacroText(draft.customMacro)
    else
        displayMacro = BuildAutoExtraMacro(draft)
    end
    if f.macroEditBox and (not f.macroEditBox.HasFocus or not f.macroEditBox:HasFocus()) then
        if (f.macroEditBox:GetText() or "") ~= displayMacro then
            f._syncingMacroEdit = true
            f.macroEditBox:SetText(displayMacro)
            f._syncingMacroEdit = false
        end
    end
    UpdateMacroStatusDisplay(f, draft, displayMacro)

    local activeCat = f._bookCategory or "all"
    if activeCat == "items" and MDM.ScanItemsAndMounts then
        MDM.ScanItemsAndMounts()
    end
    if f.navTabs then
        for _, nb in ipairs(f.navTabs) do
            nb:SetActive(nb._cat == activeCat, nb._hovered)
        end
    end
    local profName = db.activeProfile or "Универсальный"
    if f.navProfile and f.navProfile.label then
        f.navProfile.label:SetText("Профиль: " .. profName)
    end
    if f.footProfBtn then
        f.footProfBtn:SetPillText("Профиль: " .. profName)
    end
    if f.spellHdr then
        if activeCat == "items" then
            f.spellHdr:SetText("ПРЕДМЕТЫ, ТРИНКЕТЫ И МАУНТЫ (КЛИК / ПЕРЕТАСКИВАНИЕ)")
        else
            f.spellHdr:SetText("МОИ ЗАКЛИНАНИЯ (КЛИК ИЛИ ПЕРЕТАСКИВАНИЕ)")
        end
    end

    local list = GetFilteredSpellBook(activeCat, f._searchQuery)
    local perPage = f._perPage or 16
    local totalSpells = #list
    local totalPages = math.max(1, math.ceil(totalSpells / perPage))
    local page = f._bookPage or 1
    if page < 1 then page = 1 elseif page > totalPages then page = totalPages end
    f._bookPage = page
    f.pageTxt:SetText(string.format("Стр. |cffdca77f%d|r из %d | найдено: %d", page, totalPages, totalSpells))
    if f.prevPgBtn and f.prevPgBtn.SetAlpha then f.prevPgBtn:SetAlpha(page > 1 and 1.0 or 0.42) end
    if f.nextPgBtn and f.nextPgBtn.SetAlpha then f.nextPgBtn:SetAlpha(page < totalPages and 1.0 or 0.42) end

    if f.statSpellsVal then f.statSpellsVal:SetText("|cffffffff" .. tostring(#spellBookList) .. "|r") end
    if f.statBuildsVal then f.statBuildsVal:SetText("|cffdca77f" .. tostring(configuredBuilds) .. " / " .. tostring(activeExtraCount) .. "|r") end
    if f.statSlotVal then
        local colNum = ((sel - 1) % SLOTS_PER_ROW) + 1
        local rowNum = math.floor((sel - 1) / SLOTS_PER_ROW) + 1
        f.statSlotVal:SetText("|cff4ade80" .. ((rowNum > 1) and ("П" .. rowNum .. "." .. colNum) or ("#" .. sel)) .. "|r")
    end

    local startIdx = (page - 1) * perPage + 1
    for bi = 1, #(f.bookCells or {}) do
        local cell = f.bookCells[bi]
        if cell then
            local entry = (bi <= perPage) and list[startIdx + bi - 1] or nil
            cell._spellEntry = entry
            if entry then
                cell.icon:SetTexture(entry.icon or TEX_CAT_FALLBACK)
                if entry.kind == "item" and entry.slotTag then
                    cell.nameTxt:SetText("|cffdca77f" .. tostring(entry.slotTag) .. "|r |cffffffff" .. (entry.name or "") .. "|r")
                else
                    cell.nameTxt:SetText("|cffffffff" .. (entry.name or "") .. "|r")
                end
                cell:Show()
            else
                cell:Hide()
            end
        end
    end
end

local function BuildSidebarNavBtn(parent, iconPath, labelText, onClick)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(176, 30)
    local hl = b:CreateTexture(nil, "BACKGROUND")
    hl:SetAllPoints()
    hl:SetTexture(LDW_UI.fadeRight)
    if hl.SetVertexColor then hl:SetVertexColor(0.863, 0.655, 0.498, 0.24) end
    hl:Hide()
    b.hl = hl

    local barInd = b:CreateTexture(nil, "ARTWORK")
    barInd:SetPoint("TOPLEFT", 0, -4); barInd:SetPoint("BOTTOMLEFT", 0, 4); barInd:SetWidth(2.5)
    if barInd.SetColorTexture then barInd:SetColorTexture(0.863, 0.655, 0.498, 1) else barInd:SetTexture(TEX_WHITE) end
    barInd:Hide()
    b.barInd = barInd

    local ic = b:CreateTexture(nil, "ARTWORK")
    ic:SetSize(14, 14); ic:SetPoint("LEFT", 10, 0); ic:SetTexture(iconPath)
    b.ic = ic

    local lbl = b:CreateFontString(nil, "OVERLAY")
    lbl:SetPoint("LEFT", ic, "RIGHT", 8, 0); lbl:SetPoint("RIGHT", b, "RIGHT", -6, 0); lbl:SetJustifyH("LEFT")
    if lbl.SetWordWrap then lbl:SetWordWrap(false) end
    LDWTheme.ApplyFont(lbl, "semibold", 12)
    lbl:SetText(labelText)
    b.label = lbl

    b.SetActive = function(self, active, hovered)
        self._active = active
        if active then
            self.hl:Show()
            if self.hl.SetVertexColor then self.hl:SetVertexColor(0.863, 0.655, 0.498, 0.24) end
            self.barInd:Show()
            self.label:SetTextColor(1, 1, 1, 1)
            if self.ic.SetVertexColor then self.ic:SetVertexColor(0.863, 0.655, 0.498, 1) end
        elseif hovered then
            self.hl:Show()
            if self.hl.SetVertexColor then self.hl:SetVertexColor(1, 1, 1, 0.08) end
            self.barInd:Hide()
            self.label:SetTextColor(1, 1, 1, 0.92)
            if self.ic.SetVertexColor then self.ic:SetVertexColor(1, 1, 1, 0.85) end
        else
            self.hl:Hide()
            self.barInd:Hide()
            self.label:SetTextColor(1, 1, 1, 0.66)
            if self.ic.SetVertexColor then self.ic:SetVertexColor(1, 1, 1, 0.60) end
        end
    end
    b:SetScript("OnEnter", function(self) self._hovered = true; self:SetActive(self._active, true) end)
    b:SetScript("OnLeave", function(self) self._hovered = false; self:SetActive(self._active, false) end)
    if onClick then b:SetScript("OnClick", onClick) end
    b:SetActive(false, false)
    return b
end

local function CreateSectionLabel(parent, x, y, text)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    fs:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    LDWTheme.ApplyFont(fs, "bold", 11)
    fs:SetTextColor(0.863, 0.655, 0.498, 0.92)
    fs:SetText(text)
    return fs
end

OpenBuilderFrame = function(slotExtraIdx)
    ScanPlayerSpellbook()
    if MDM.ScanItemsAndMounts then MDM.ScanItemsAndMounts() end
    if not builderFrame then
        local initDb = InitDB()
        local f = CreateFrame("Frame", "LookDruWarBuilderFrame", UIParent, BACKDROP_TEMPLATE)
        f:SetSize(initDb.bookW or 980, initDb.bookH or 640)
        local bPt = type(initDb.builderPoint) == "table" and type(initDb.builderPoint[1]) == "string" and initDb.builderPoint or nil
        if bPt then
            f:SetPoint(bPt[1], _G[bPt[2]] or UIParent, bPt[3] or bPt[1], SafeNum(bPt[4]) or 0, SafeNum(bPt[5]) or 0)
        else
            f:SetPoint("CENTER", UIParent, "CENTER", 0, 20)
        end
        f:SetFrameStrata("DIALOG")
        f:SetClampedToScreen(true)
        f:EnableMouse(true)
        f:SetMovable(true)
        if f.SetResizable then pcall(f.SetResizable, f, true) end
        if f.SetResizeBounds then
            pcall(f.SetResizeBounds, f, 860, 568, 1260, 840)
        elseif f.SetMinResize and f.SetMaxResize then
            pcall(f.SetMinResize, f, 860, 568)
            pcall(f.SetMaxResize, f, 1260, 840)
        end
        f:RegisterForDrag("LeftButton")
        f:SetScript("OnDragStart", function(self) self:StartMoving() end)
        f:SetScript("OnDragStop", function(self)
            self:StopMovingOrSizing()
            local p, _, rp, x, y = self:GetPoint()
            if type(p) == "string" and type(rp) == "string" then
                InitDB().builderPoint = { p, "UIParent", rp, math.floor((SafeNum(x) or 0) + 0.5), math.floor((SafeNum(y) or 0) + 0.5) }
            end
        end)
        f:SetScript("OnSizeChanged", function(self)
            LayoutBuilderFrame(self)
            RefreshBuilderUI()
        end)
        LDWTheme.ApplyGlassSkin(f, false)
        MDM.PrepareDialogWindow(f)

        -- Left Sidebar (width dynamically matched to mdnf-bg-forever.png divider at 22.91%)
        local sb = CreateFrame("Frame", nil, f)
        sb:SetPoint("TOPLEFT", 0, 0)
        sb:SetPoint("BOTTOMLEFT", 0, 0)
        sb:SetWidth(224)
        f.sb = sb

        local crestFrame = CreateFrame("Frame", "LookDruWarBuilderCrest", sb)
        crestFrame:SetSize(40, 40)
        crestFrame:SetPoint("TOPLEFT", 14, -13)
        local crest = crestFrame:CreateTexture(nil, "ARTWORK")
        crest:SetAllPoints()
        crest:SetTexture("Interface\\Icons\\INV_Misc_Book_09")
        if crest.SetTexCoord then crest:SetTexCoord(0.06, 0.94, 0.06, 0.94) end
        if crestFrame.CreateMaskTexture and crest.AddMaskTexture then
            local cMask = crestFrame:CreateMaskTexture()
            cMask:SetTexture(LDW_UI.circleMask)
            cMask:SetAllPoints(crest)
            pcall(crest.AddMaskTexture, crest, cMask)
        end

        local sbT1 = sb:CreateFontString(nil, "OVERLAY")
        sbT1:SetPoint("TOPLEFT", crestFrame, "TOPRIGHT", 10, -4)
        sbT1:SetPoint("RIGHT", sb, "RIGHT", -6, 0)
        sbT1:SetJustifyH("LEFT")
        if sbT1.SetWordWrap then sbT1:SetWordWrap(false) end
        LDWTheme.ApplyFont(sbT1, "bold", 11.5)
        sbT1:SetText("|cffffffffMY DRUID MACRO|r")
        f.sbT1 = sbT1

        local sbT2 = sb:CreateFontString(nil, "OVERLAY")
        sbT2:SetPoint("TOPLEFT", sbT1, "BOTTOMLEFT", 0, -2)
        sbT2:SetPoint("RIGHT", sb, "RIGHT", -6, 0)
        sbT2:SetJustifyH("LEFT")
        if sbT2.SetWordWrap then sbT2:SetWordWrap(false) end
        LDWTheme.ApplyFont(sbT2, "semibold", 10.5)
        sbT2:SetText("|cffdca77fFOREVER | v1.0.2|r")
        f.sbT2 = sbT2

        f.navTabs = {}
        local navDefs = {
            { cat = "all",     icon = LDW_UI.list,     label = "Все заклинания" },
            { cat = "feral",   icon = LDW_UI.list,     label = "Зверь и формы" },
            { cat = "utility", icon = LDW_UI.list,     label = "Бафы и прочее" },
            { cat = "items",   icon = LDW_UI.info,     label = "Предметы и сумки" },
        }
        for ni = 1, #navDefs do
            local nd = navDefs[ni]
            local nb = BuildSidebarNavBtn(sb, nd.icon, nd.label, function()
                f._bookCategory = nd.cat
                f._bookPage = 1
                RefreshBuilderUI()
            end)
            nb:SetPoint("TOPLEFT", sb, "TOPLEFT", 12, -76 - (ni - 1) * 30)
            nb._cat = nd.cat
            f.navTabs[ni] = nb
        end

        local navProfile = BuildSidebarNavBtn(sb, LDW_UI.edit or LDW_UI.list, "Профиль сборок", function()
            if MDM.OpenProfileModal then MDM.OpenProfileModal() end
        end)
        navProfile:SetPoint("TOPLEFT", sb, "TOPLEFT", 12, -202)
        f.navProfile = navProfile

        local navSettings = BuildSidebarNavBtn(sb, LDW_UI.settings, "Настройки панели", function()
            OpenSettingsFrame()
        end)
        navSettings:SetPoint("TOPLEFT", sb, "TOPLEFT", 12, -232)
        f.navSettings = navSettings

        local searchBox = LDWTheme.CreateSearchInput(sb, {
            name = "LookDruWarSpellSearchBox",
            width = 198, height = 28,
            placeholder = "Поиск скиллов / предметов...",
            onChanged = function(txt)
                f._searchQuery = txt
                f._bookPage = 1
                RefreshBuilderUI()
            end,
        })
        searchBox:SetPoint("TOPLEFT", sb, "TOPLEFT", 12, -266)
        f.searchBox = searchBox

        -- Centered Sidebar Stats Card (Matched to My Death Note Forever)
        local statsCard = CreateFrame("Frame", nil, sb, BACKDROP_TEMPLATE)
        statsCard:SetSize(198, 166)
        statsCard:SetPoint("TOP", sb, "TOP", 0, -302)
        LDWTheme.ApplyWellSkin(statsCard)
        f.statsCard = statsCard

        local stHdr = statsCard:CreateFontString(nil, "OVERLAY")
        stHdr:SetPoint("TOP", statsCard, "TOP", 0, -10)
        LDWTheme.ApplyFont(stHdr, "bold", 15)
        stHdr:SetTextColor(1, 1, 1, 0.72)
        stHdr:SetText("СТАТИСТИКА")

        local stDiv = statsCard:CreateTexture(nil, "ARTWORK")
        stDiv:SetPoint("TOPLEFT", 12, -34); stDiv:SetPoint("TOPRIGHT", -12, -34); stDiv:SetHeight(1)
        if stDiv.SetColorTexture then stDiv:SetColorTexture(1, 1, 1, 0.10) else stDiv:SetTexture(TEX_WHITE) end

        f.statLabels = {}
        f.statVals = {}
        local function AddSBStat(idx, labelTxt)
            local row = CreateFrame("Frame", nil, statsCard)
            row:SetPoint("TOPLEFT", 8, -42 - (idx - 1) * 40)
            row:SetPoint("TOPRIGHT", -8, -42 - (idx - 1) * 40)
            row:SetHeight(36)
            local rbg = row:CreateTexture(nil, "BACKGROUND")
            rbg:SetAllPoints()
            if rbg.SetColorTexture then rbg:SetColorTexture(1, 1, 1, (idx % 2 == 0) and 0.035 or 0) end
            local val = row:CreateFontString(nil, "OVERLAY")
            val:SetPoint("RIGHT", -8, 0); val:SetJustifyH("RIGHT"); LDWTheme.ApplyFont(val, "bold", 16.5)
            local lbl = row:CreateFontString(nil, "OVERLAY")
            lbl:SetPoint("LEFT", 8, 0); lbl:SetPoint("RIGHT", val, "LEFT", -4, 0); lbl:SetJustifyH("LEFT")
            if lbl.SetWordWrap then lbl:SetWordWrap(false) end
            LDWTheme.ApplyFont(lbl, "semibold", 13); lbl:SetTextColor(1, 1, 1, 0.78); lbl:SetText(labelTxt)
            f.statLabels[idx] = lbl
            f.statVals[idx] = val
            return val
        end
        f.statSpellsVal = AddSBStat(1, "Скиллов")
        f.statBuildsVal = AddSBStat(2, "Сборок")
        f.statSlotVal   = AddSBStat(3, "Слот")

        local verFS = sb:CreateFontString(nil, "OVERLAY")
        verFS:SetPoint("BOTTOMLEFT", sb, "BOTTOMLEFT", 14, 12)
        LDWTheme.ApplyFont(verFS, "regular", 10.5)
        verFS:SetTextColor(1, 1, 1, 0.42)
        verFS:SetText("v1.0.1 Forever")

        -- Right Work Panel Header
        local rightX = 238
        local closeBtn = LDWTheme.CreateCloseBtn(f, 26, function() f:Hide() end)
        closeBtn:SetPoint("TOPRIGHT", -12, -12)

        local scalePlusBtn = LDWTheme.CreatePillBtn(f, { width = 24, height = 24, text = "+", variant = "slate" }, function()
            local db = InitDB(); SetBuilderScale((db.bookScale or 1.0) + 0.05)
        end)
        scalePlusBtn:SetPoint("RIGHT", closeBtn, "LEFT", -8, 0)

        local scaleValBtn = LDWTheme.CreatePillBtn(f, { width = 50, height = 24, text = "100%", variant = "bronze" }, function()
            SetBuilderScale(1.0)
        end, "Сбросить масштаб до 100%")
        scaleValBtn:SetPoint("RIGHT", scalePlusBtn, "LEFT", -3, 0)
        f.scaleValBtn = scaleValBtn

        local scaleMinusBtn = LDWTheme.CreatePillBtn(f, { width = 24, height = 24, text = "-", variant = "slate" }, function()
            local db = InitDB(); SetBuilderScale((db.bookScale or 1.0) - 0.05)
        end)
        scaleMinusBtn:SetPoint("RIGHT", scaleValBtn, "LEFT", -3, 0)
        f.scaleMinusBtn = scaleMinusBtn

        local hdrTitle = f:CreateFontString(nil, "OVERLAY")
        hdrTitle:SetPoint("TOPLEFT", f, "TOPLEFT", rightX, -12)
        hdrTitle:SetPoint("RIGHT", scaleMinusBtn, "LEFT", -10, 0)
        hdrTitle:SetJustifyH("LEFT")
        if hdrTitle.SetWordWrap then hdrTitle:SetWordWrap(false) end
        LDWTheme.ApplyFont(hdrTitle, "bold", 20)
        hdrTitle:SetText("|cffffffffКнига заклинаний и сборок|r")
        f.hdrTitle = hdrTitle

        local hdrSub = f:CreateFontString(nil, "OVERLAY")
        hdrSub:SetPoint("TOPLEFT", hdrTitle, "BOTTOMLEFT", 0, -2)
        hdrSub:SetPoint("RIGHT", scaleMinusBtn, "LEFT", -10, 0)
        hdrSub:SetJustifyH("LEFT")
        if hdrSub.SetWordWrap then hdrSub:SetWordWrap(false) end
        LDWTheme.ApplyFont(hdrSub, "regular", 11)
        hdrSub:SetTextColor(1, 1, 1, 0.53)
        hdrSub:SetText("Перетаскивайте скиллы или предметы в цепочку 1..5, на панель или пишите макрос")
        f.hdrSub = hdrSub

        -- Section 1: Upper Bar Slot Selector (#1..#11 + Bar Row Switcher & + / - Panels)
        local slotWell = CreateFrame("Frame", nil, f, BACKDROP_TEMPLATE)
        slotWell:SetPoint("TOPLEFT", f, "TOPLEFT", rightX, -76)
        slotWell:SetPoint("TOPRIGHT", f, "TOPRIGHT", -14, -76)
        slotWell:SetHeight(54)
        LDWTheme.ApplyWellSkin(slotWell)
        f.slotWell = slotWell

        local slotBarTxt = slotWell:CreateFontString(nil, "OVERLAY")
        slotBarTxt:SetPoint("TOPLEFT", 12, -8)
        LDWTheme.ApplyFont(slotBarTxt, "bold", 11)
        slotBarTxt:SetTextColor(0.863, 0.655, 0.498, 0.95)
        slotBarTxt:SetText("ПАНЕЛЬ 1")
        f.slotBarTxt = slotBarTxt

        local prevBarBtn = LDWTheme.CreatePillBtn(slotWell, { width = 26, height = 20, text = "<", variant = "slate", fontSize = 10.5 }, function()
            local db2 = InitDB()
            local maxB = 1 + ClampAddedBars(db2.addedExtraBars)
            local curB = f._selectedExtraBar or 1
            if curB > 1 then
                f._selectedExtraBar = curB - 1
                LoadBuilderDraftForSlot((f._selectedExtraBar - 1) * SLOTS_PER_ROW + 1)
                RefreshBuilderUI()
            end
        end, "Предыдущая верхняя панель")
        prevBarBtn:SetPoint("BOTTOMLEFT", slotWell, "BOTTOMLEFT", 12, 8)
        f.prevBarBtn = prevBarBtn

        local nextBarBtn = LDWTheme.CreatePillBtn(slotWell, { width = 26, height = 20, text = ">", variant = "slate", fontSize = 10.5 }, function()
            local db2 = InitDB()
            local maxB = 1 + ClampAddedBars(db2.addedExtraBars)
            local curB = f._selectedExtraBar or 1
            if curB < maxB then
                f._selectedExtraBar = curB + 1
                LoadBuilderDraftForSlot((f._selectedExtraBar - 1) * SLOTS_PER_ROW + 1)
                RefreshBuilderUI()
            end
        end, "Следующая верхняя панель")
        nextBarBtn:SetPoint("LEFT", prevBarBtn, "RIGHT", 4, 0)
        f.nextBarBtn = nextBarBtn

        local remBarBtn = LDWTheme.CreatePillBtn(slotWell, { width = 30, height = 20, text = "-П", variant = "slate", fontSize = 9.5 }, function()
            local db2 = InitDB()
            SetAddedExtraBars((db2.addedExtraBars or 0) - 1)
        end, "Убрать 1 верхнюю пустую панель")
        remBarBtn:SetPoint("LEFT", nextBarBtn, "RIGHT", 8, 0)
        f.remBarBtn = remBarBtn

        local addBarBtn = LDWTheme.CreatePillBtn(slotWell, { width = 34, height = 20, text = "+П", variant = "amber", fontSize = 9.5 }, function()
            local db2 = InitDB()
            local curA = ClampAddedBars(db2.addedExtraBars)
            if curA < MAX_ADDED_BARS and SetAddedExtraBars(curA + 1) then
                f._selectedExtraBar = 1 + curA + 1
                LoadBuilderDraftForSlot((f._selectedExtraBar - 1) * SLOTS_PER_ROW + 1)
                RefreshBuilderUI()
            end
        end, "Добавить пустую панель сверху (до 5)")
        addBarBtn:SetPoint("LEFT", remBarBtn, "RIGHT", 4, 0)
        f.addBarBtn = addBarBtn

        f.slotButtons = {}
        for i = 1, SLOTS_PER_ROW do
            local sbBtn = CreateFrame("Button", nil, slotWell, BACKDROP_TEMPLATE)
            sbBtn:SetSize(34, 34)
            sbBtn:SetPoint("LEFT", slotWell, "LEFT", 204 + (i - 1) * 40, 0)
            LDWTheme.ApplyWellSkin(sbBtn)
            local ic = sbBtn:CreateTexture(nil, "ARTWORK")
            ic:SetPoint("TOPLEFT", 3, -3); ic:SetPoint("BOTTOMRIGHT", -3, 3)
            ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            sbBtn.icon = ic
            local shl = sbBtn:CreateTexture(nil, "HIGHLIGHT")
            shl:SetAllPoints()
            if shl.SetColorTexture then shl:SetColorTexture(1, 1, 1, 0.14) end
            local nTxt = sbBtn:CreateFontString(nil, "OVERLAY")
            nTxt:SetPoint("BOTTOMRIGHT", -2, 2); LDWTheme.ApplyFont(nTxt, "bold", 9.5)
            nTxt:SetText("|cffdca77f" .. tostring(i) .. "|r")
            sbBtn.numTxt = nTxt
            sbBtn:SetScript("OnClick", function(self)
                local targetIdx = self._extraIdx or (((f._selectedExtraBar or 1) - 1) * SLOTS_PER_ROW + i)
                LoadBuilderDraftForSlot(targetIdx)
                RefreshBuilderUI()
            end)
            f.slotButtons[i] = sbBtn
        end

        -- Section 2: Left Builder Well (Sequence + Icon + Editable Macro)
        local buildWell = CreateFrame("Frame", nil, f, BACKDROP_TEMPLATE)
        buildWell:SetPoint("TOPLEFT", slotWell, "BOTTOMLEFT", 0, -8)
        buildWell:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", rightX, 44)
        buildWell:SetWidth(360)
        LDWTheme.ApplyWellSkin(buildWell)
        f.buildWell = buildWell

        CreateSectionLabel(buildWell, 12, -10, "1. ЦЕПОЧКА СКИЛЛОВ (ДО 5)")

        local previewBtn = CreateFrame("Button", "LookDruWarBuilderIconPreview", buildWell, BACKDROP_TEMPLATE)
        previewBtn:SetSize(44, 44)
        previewBtn:SetPoint("TOPLEFT", 12, -31)
        previewBtn:RegisterForDrag("LeftButton")
        LDWTheme.ApplyBackdrop(previewBtn, 0.068, 0.086, 0.125, 0.96, 0.863, 0.655, 0.498, 1.0, 1)
        local pIcon = previewBtn:CreateTexture(nil, "ARTWORK")
        pIcon:SetPoint("TOPLEFT", 3, -3); pIcon:SetPoint("BOTTOMRIGHT", -3, 3)
        pIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        previewBtn.icon = pIcon
        previewBtn:SetScript("OnReceiveDrag", function()
            local _, _, sIcon = ExtractCursorSpell()
            if sIcon then f._draft.icon = sIcon; if ClearCursor then pcall(ClearCursor) end; RefreshBuilderUI() end
        end)
        previewBtn:SetScript("OnMouseDown", function(_, mb)
            if mb == "LeftButton" and GetCursorInfo then
                local okC, ctype = pcall(GetCursorInfo)
                if okC and (ctype == "spell" or ctype == "item") then
                    local _, _, sIcon = ExtractCursorSpell()
                    if sIcon then f._draft.icon = sIcon; if ClearCursor then pcall(ClearCursor) end; RefreshBuilderUI() end
                end
            end
        end)
        previewBtn:SetScript("OnDragStart", function()
            local d = f._draft
            if d and (d.spells or (type(d.customMacro) == "string" and d.customMacro:match("%S"))) then
                local firstSp = d.spells and (d.spells[1] or d.spells[2] or d.spells[3] or d.spells[4] or d.spells[5])
                StartBuilderDrag({ kind = "build", name = (firstSp and firstSp.name) or "Сборка", icon = d.icon or (firstSp and firstSp.icon) or TEX_CAT_FALLBACK, draft = d })
            end
        end)
        previewBtn:SetScript("OnDragStop", function() StopBuilderDrag(true) end)
        previewBtn:SetScript("OnMouseUp", function() if activeDragPayload then StopBuilderDrag(true) end end)
        previewBtn:SetScript("OnEnter", function(self)
            if not GameTooltip then return end
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:AddLine("Готовая кнопка сборки", 1, 1, 1)
            GameTooltip:AddLine("Зажмите ЛКМ и перетащите на любой слот верхней панели.", 0.45, 0.95, 0.55, true)
            GameTooltip:Show()
        end)
        previewBtn:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
        f.previewBtn = previewBtn

        local chainArrow = buildWell:CreateFontString(nil, "OVERLAY")
        LDWTheme.ApplyFont(chainArrow, "bold", 14)
        chainArrow:SetTextColor(0.863, 0.655, 0.498, 0.72)
        chainArrow:SetText(">")
        chainArrow:SetPoint("LEFT", previewBtn, "RIGHT", 4, 0)
        f.chainArrowTxt = chainArrow

        f.squares = {}
        for sq = 1, 5 do
            local box = CreateFrame("Button", "LookDruWarBuilderSq_" .. sq, buildWell, BACKDROP_TEMPLATE)
            box:SetSize(40, 40)
            box:SetPoint("TOPLEFT", 72 + (sq - 1) * 48, -32)
            box:RegisterForClicks("LeftButtonUp", "RightButtonUp")
            box:RegisterForDrag("LeftButton")
            LDWTheme.ApplyWellSkin(box)
            local bIcon = box:CreateTexture(nil, "ARTWORK")
            bIcon:SetPoint("TOPLEFT", 3, -3); bIcon:SetPoint("BOTTOMRIGHT", -3, 3)
            bIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            box.icon = bIcon
            local bNum = box:CreateFontString(nil, "OVERLAY")
            bNum:SetPoint("CENTER"); LDWTheme.ApplyFont(bNum, "bold", 12)
            bNum:SetTextColor(1, 1, 1, 0.45)
            bNum:SetText(tostring(sq))
            box.numTxt = bNum
            box:SetScript("OnClick", function(_, mouseBtn)
                if mouseBtn == "RightButton" then
                    if f._draft and f._draft.spells then f._draft.spells[sq] = nil; f._activeSquare = sq; RefreshBuilderUI() end
                else
                    f._activeSquare = sq; RefreshBuilderUI()
                end
            end)
            box:SetScript("OnReceiveDrag", function()
                local sid, sName, sIcon = ExtractCursorSpell()
                if sid or sName then AddSpellToBuilderDraft(sid, sName, sIcon, sq); if ClearCursor then pcall(ClearCursor) end end
            end)
            box:SetScript("OnMouseDown", function(_, mb)
                if mb == "LeftButton" and GetCursorInfo then
                    local okC, ctype = pcall(GetCursorInfo)
                    if okC and ctype == "spell" then
                        local sid, sName, sIcon = ExtractCursorSpell()
                        if sid or sName then AddSpellToBuilderDraft(sid, sName, sIcon, sq); if ClearCursor then pcall(ClearCursor) end end
                    end
                end
            end)
            box:SetScript("OnDragStart", function()
                local sp = f._draft and f._draft.spells and f._draft.spells[sq]
                if sp then StartBuilderDrag({ kind = "spell", fromSq = sq, spellId = sp.spellId, name = sp.name, icon = sp.icon }) end
            end)
            box:SetScript("OnDragStop", function() StopBuilderDrag(true) end)
            box:SetScript("OnMouseUp", function() if activeDragPayload then StopBuilderDrag(true) end end)
            box:SetScript("OnEnter", function(self)
                if not GameTooltip then return end
                local sp = f._draft and f._draft.spells and f._draft.spells[sq]
                GameTooltip:SetOwner(self, "ANCHOR_TOP")
                if sp then
                    GameTooltip:AddLine("Квадрат #" .. sq .. ": " .. tostring(sp.name), 1, 1, 1)
                    GameTooltip:AddLine("ПКМ: удалить из слота", 1, 0.45, 0.45)
                else
                    GameTooltip:AddLine("Квадрат #" .. sq .. " (пусто)", 0.8, 0.8, 0.8)
                end
                GameTooltip:Show()
            end)
            box:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
            f.squares[sq] = box
        end

        f.sec2Lbl = CreateSectionLabel(buildWell, 12, -88, "2. ИКОНКА КНОПКИ")
        local autoIcoBtn = LDWTheme.CreatePillBtn(buildWell, { width = 114, height = 20, text = "Авто (1-й скилл)", variant = "slate", fontSize = 10 }, function()
            if f._draft then f._draft.icon = nil; RefreshBuilderUI() end
        end)
        autoIcoBtn:SetPoint("TOPRIGHT", -12, -86)
        f.autoIcoBtn = autoIcoBtn

        f.iconButtons = {}
        for ii = 1, #BUILDER_ICON_CHOICES do
            local tex = BUILDER_ICON_CHOICES[ii]
            local col = (ii - 1) % 9
            local row = math.floor((ii - 1) / 9)
            local ib = CreateFrame("Button", nil, buildWell, BACKDROP_TEMPLATE)
            ib:SetSize(30, 30)
            ib:SetPoint("TOPLEFT", 12 + col * 36, -110 - row * 36)
            LDWTheme.ApplyBackdrop(ib, 0.055, 0.071, 0.102, 0.96, 0.720, 0.780, 0.920, 0.18, 1)
            local it = ib:CreateTexture(nil, "ARTWORK")
            it:SetPoint("TOPLEFT", 2, -2); it:SetPoint("BOTTOMRIGHT", -2, 2); it:SetTexture(tex); it:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            ib:SetScript("OnClick", function() f._draft.icon = tex; RefreshBuilderUI() end)
            f.iconButtons[ii] = ib
        end

        local modeSeqBtn = LDWTheme.CreatePillBtn(buildWell, { width = 116, height = 24, text = "Серия (по клику)", variant = "amber", fontSize = 10.5 }, function()
            if f._draft then f._draft.mode = "sequence"; RefreshBuilderUI() end
        end)
        modeSeqBtn:SetPoint("TOPLEFT", 12, -190)
        f.modeSeqBtn = modeSeqBtn

        local modeAllBtn = LDWTheme.CreatePillBtn(buildWell, { width = 88, height = 24, text = "Всё сразу", variant = "slate", fontSize = 10.5 }, function()
            if f._draft then f._draft.mode = "parallel"; RefreshBuilderUI() end
        end)
        modeAllBtn:SetPoint("LEFT", modeSeqBtn, "RIGHT", 6, 0)
        f.modeAllBtn = modeAllBtn

        local formBtn = LDWTheme.CreatePillBtn(buildWell, { width = 116, height = 24, text = "Форма: Любая", variant = "slate", fontSize = 10.5 }, function()
            if not f._draft then return end
            if f._draft.autoForm == "none" then f._draft.autoForm = "cat"
            elseif f._draft.autoForm == "cat" then f._draft.autoForm = "bear"
            else f._draft.autoForm = "none" end
            RefreshBuilderUI()
        end)
        formBtn:SetPoint("LEFT", modeAllBtn, "RIGHT", 6, 0)
        f.formBtn = formBtn

        f.sec3Lbl = CreateSectionLabel(buildWell, 12, -224, "3. МАКРОС КНОПКИ")
        if f.sec3Lbl.SetWordWrap then f.sec3Lbl:SetWordWrap(false) end
        f.sec3Lbl:SetJustifyH("LEFT")
        local bindSlotBtn = LDWTheme.CreatePillBtn(buildWell, { width = 114, height = 20, text = "Бинд #1: нет", variant = "slate", fontSize = 10 }, function()
            OpenBindModal(GetExtraSlotId(f._selectedExtra or 1))
        end)
        bindSlotBtn:SetPoint("TOPRIGHT", -12, -222)
        f.bindSlotBtn = bindSlotBtn

        local resetMacroBtn = LDWTheme.CreatePillBtn(buildWell, { width = 44, height = 20, text = "Авто", variant = "slate", fontSize = 10 }, function()
            if f._draft then
                f._draft.customMacro = nil
                if f.macroEditBox and f.macroEditBox.ClearFocus then f.macroEditBox:ClearFocus() end
                RefreshBuilderUI()
            end
        end, "Сбросить ручные правки и собрать макрос заново из квадратов 1..5")
        resetMacroBtn:SetPoint("RIGHT", bindSlotBtn, "LEFT", -4, 0)
        f.resetMacroBtn = resetMacroBtn

        local tmplBtn = LDWTheme.CreatePillBtn(buildWell, { width = 68, height = 20, text = "Шаблоны", variant = "amber", fontSize = 10 }, function(btnSelf)
            if MDM.OpenTemplateMenu then MDM.OpenTemplateMenu(btnSelf) end
        end, "Вставить готовый шаблон макроса друида")
        tmplBtn:SetPoint("RIGHT", resetMacroBtn, "LEFT", -4, 0)
        f.tmplBtn = tmplBtn
        f.sec3Lbl:SetPoint("RIGHT", tmplBtn, "LEFT", -6, 0)

        local prevBox = CreateFrame("Frame", "LookDruWarBuilderMacroBox", buildWell, BACKDROP_TEMPLATE)
        prevBox:SetPoint("TOPLEFT", 12, -246)
        prevBox:SetPoint("BOTTOMRIGHT", -12, 48)
        LDWTheme.ApplyBackdrop(prevBox, 0.022, 0.028, 0.045, 0.98, 0.720, 0.780, 0.920, 0.20, 1)
        f.prevBox = prevBox

        local macroScroll = CreateFrame("ScrollFrame", "LookDruWarBuilderMacroScroll", prevBox)
        macroScroll:SetPoint("TOPLEFT", 8, -7)
        macroScroll:SetPoint("BOTTOMRIGHT", -8, 22)
        if macroScroll.EnableMouseWheel then macroScroll:EnableMouseWheel(true) end

        local macroEdit = CreateFrame("EditBox", "LookDruWarBuilderMacroEditBox", macroScroll)
        macroEdit:SetSize(300, 110)
        if macroEdit.SetMultiLine then macroEdit:SetMultiLine(true) end
        if macroEdit.SetAutoFocus then macroEdit:SetAutoFocus(false) end
        if macroEdit.SetMaxLetters then macroEdit:SetMaxLetters(1023) end
        if macroEdit.SetTextInsets then macroEdit:SetTextInsets(2, 2, 2, 2) end
        LDWTheme.ApplyFont(macroEdit, "medium", 11.5)
        if macroEdit.SetTextColor then macroEdit:SetTextColor(0.95, 0.97, 1.0, 1.0) end
        if macroScroll.SetScrollChild then macroScroll:SetScrollChild(macroEdit) end

        if macroScroll.SetScript then
            macroScroll:SetScript("OnMouseDown", function()
                if macroEdit.SetFocus then macroEdit:SetFocus() end
            end)
            macroScroll:SetScript("OnMouseWheel", function(self, delta)
                if self.GetVerticalScroll and self.SetVerticalScroll then
                    local cur = SafeNum(self:GetVerticalScroll()) or 0
                    local step = 18
                    local nextVal = math.max(0, cur - delta * step)
                    self:SetVerticalScroll(nextVal)
                end
            end)
        end
        prevBox:SetScript("OnMouseDown", function()
            if macroEdit.SetFocus then macroEdit:SetFocus() end
        end)

        macroEdit:SetScript("OnEscapePressed", function(self)
            if self.ClearFocus then self:ClearFocus() end
        end)
        macroEdit:SetScript("OnEditFocusGained", function()
            LDWTheme.ApplyBackdrop(prevBox, 0.022, 0.028, 0.045, 0.98, 0.863, 0.655, 0.498, 0.72, 1)
        end)
        macroEdit:SetScript("OnEditFocusLost", function()
            LDWTheme.ApplyBackdrop(prevBox, 0.022, 0.028, 0.045, 0.98, 0.720, 0.780, 0.920, 0.20, 1)
        end)
        macroEdit:SetScript("OnTextChanged", function(self)
            if f._syncingMacroEdit then return end
            local txt = NormalizeMacroText(self:GetText() or "")
            if f._draft then
                local autoText = BuildAutoExtraMacro(f._draft)
                if txt == autoText then
                    f._draft.customMacro = nil
                else
                    f._draft.customMacro = txt
                end
                UpdateMacroStatusDisplay(f, f._draft, txt)
            end
        end)
        f.macroEditBox = macroEdit
        f.macroPreview = macroEdit

        local statusDiv = prevBox:CreateTexture(nil, "ARTWORK")
        statusDiv:SetPoint("BOTTOMLEFT", 6, 20)
        statusDiv:SetPoint("BOTTOMRIGHT", -6, 20)
        statusDiv:SetHeight(1)
        if statusDiv.SetColorTexture then statusDiv:SetColorTexture(1, 1, 1, 0.08) else statusDiv:SetTexture(TEX_WHITE) end

        local macroLenTxt = prevBox:CreateFontString(nil, "OVERLAY")
        macroLenTxt:SetPoint("BOTTOMRIGHT", -8, 5)
        macroLenTxt:SetJustifyH("RIGHT")
        LDWTheme.ApplyFont(macroLenTxt, "semibold", 10)
        f.macroLenTxt = macroLenTxt

        local macroModeBadge = prevBox:CreateFontString(nil, "OVERLAY")
        macroModeBadge:SetPoint("BOTTOMLEFT", 8, 5)
        macroModeBadge:SetPoint("RIGHT", macroLenTxt, "LEFT", -6, 0)
        macroModeBadge:SetJustifyH("LEFT")
        if macroModeBadge.SetWordWrap then macroModeBadge:SetWordWrap(false) end
        LDWTheme.ApplyFont(macroModeBadge, "medium", 9.5)
        f.macroModeBadge = macroModeBadge

        local saveBtn = LDWTheme.CreatePillBtn(buildWell, { width = 132, height = 28, text = "Сохранить", variant = "amber", fontSize = 11.5 }, function()
            local idx = f._selectedExtra or 1
            if f.macroEditBox and f.macroEditBox.HasFocus and f.macroEditBox:HasFocus() and f.macroEditBox.ClearFocus then
                f.macroEditBox:ClearFocus()
            end
            if SaveExtraBuilderSlot(idx, f._draft) then
                TriggerButtonFlash(extraButtons[idx])
                local rowNum = math.floor((idx - 1) / SLOTS_PER_ROW) + 1
                local colNum = ((idx - 1) % SLOTS_PER_ROW) + 1
                PrintMsg(string.format("Кнопка панели #%d (слот #%d) сохранена!", rowNum, colNum))
            end
        end)
        saveBtn:SetPoint("BOTTOMLEFT", 12, 12)
        f.saveBtn = saveBtn

        local copyBtn = LDWTheme.CreatePillBtn(buildWell, { width = 98, height = 28, text = "В пустой", variant = "slate", fontSize = 11 }, function()
            local db2 = InitDB()
            local maxSlots = GetActiveExtraSlotsCount()
            local freeIdx = nil
            for ei = 1, maxSlots do
                if not db2.extraSlots[ei] then freeIdx = ei; break end
            end
            if not freeIdx then PrintMsg(string.format("Все %d активных слотов заняты!", maxSlots)); return end
            if SaveExtraBuilderSlot(freeIdx, f._draft) then
                LoadBuilderDraftForSlot(freeIdx)
                TriggerButtonFlash(extraButtons[freeIdx])
                RefreshBuilderUI()
                PrintMsg(string.format("Сборка скопирована в свободный слот #%d.", freeIdx))
            end
        end, "Сохранить эту сборку в следующий пустой слот")
        copyBtn:SetPoint("LEFT", saveBtn, "RIGHT", 6, 0)
        f.copyBtn = copyBtn

        local clearBtn = LDWTheme.CreatePillBtn(buildWell, { width = 84, height = 28, text = "Сброс", variant = "crimson", fontSize = 11 }, function()
            local idx = f._selectedExtra or 1
            f._draft = { icon = nil, mode = "sequence", autoForm = "none", customMacro = nil, spells = {} }
            f._activeSquare = 1
            if f.macroEditBox and f.macroEditBox.ClearFocus then f.macroEditBox:ClearFocus() end
            SaveExtraBuilderSlot(idx, f._draft)
        end)
        clearBtn:SetPoint("LEFT", copyBtn, "RIGHT", 6, 0)
        f.clearBtn = clearBtn

        -- Section 3: Right Spellbook Well (Dark Midnight Slate Tiles + Dedicated Pagination Footer)
        local spellWell = CreateFrame("Frame", nil, f, BACKDROP_TEMPLATE)
        spellWell:SetPoint("TOPLEFT", buildWell, "TOPRIGHT", 10, 0)
        spellWell:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -14, 44)
        LDWTheme.ApplyWellSkin(spellWell)
        f.spellWell = spellWell

        local spellHdr = CreateSectionLabel(spellWell, 12, -10, "МОИ ЗАКЛИНАНИЯ (КЛИК ИЛИ ПЕРЕТАСКИВАНИЕ)")
        spellHdr:SetPoint("RIGHT", spellWell, "RIGHT", -12, 0)
        spellHdr:SetJustifyH("LEFT")
        if spellHdr.SetWordWrap then spellHdr:SetWordWrap(false) end
        f.spellHdr = spellHdr

        f.bookCells = {}
        for bi = 1, 36 do
            local col = (bi - 1) % 2
            local row = math.floor((bi - 1) / 2)
            local cell = CreateFrame("Button", nil, spellWell, BACKDROP_TEMPLATE)
            cell:SetSize(166, 38)
            cell:SetPoint("TOPLEFT", 10 + col * 174, -34 - row * 44)
            cell:RegisterForDrag("LeftButton")
            LDWTheme.ApplyBackdrop(cell, 0.055, 0.071, 0.102, 0.94, 0.720, 0.780, 0.920, 0.14, 1)

            local socket = cell:CreateTexture(nil, "BORDER")
            socket:SetSize(28, 28); socket:SetPoint("LEFT", 5, 0)
            if socket.SetColorTexture then socket:SetColorTexture(0.02, 0.03, 0.05, 0.98) else socket:SetTexture(TEX_WHITE) end

            local cIco = cell:CreateTexture(nil, "ARTWORK")
            cIco:SetSize(26, 26); cIco:SetPoint("CENTER", socket, "CENTER", 0, 0)
            cIco:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            cell.icon = cIco

            local cTxt = cell:CreateFontString(nil, "OVERLAY")
            cTxt:SetPoint("LEFT", socket, "RIGHT", 7, 0); cTxt:SetPoint("RIGHT", -5, 0); cTxt:SetJustifyH("LEFT")
            if cTxt.SetWordWrap then cTxt:SetWordWrap(false) end
            LDWTheme.ApplyFont(cTxt, "semibold", 11)
            cell.nameTxt = cTxt

            cell:SetScript("OnClick", function(self)
                if self._spellEntry then
                    AddSpellToBuilderDraft(self._spellEntry.spellId, self._spellEntry.name, self._spellEntry.icon, nil, self._spellEntry)
                end
            end)
            cell:SetScript("OnDragStart", function(self)
                if self._spellEntry then
                    local e = self._spellEntry
                    StartBuilderDrag({
                        kind = e.kind or "spell",
                        spellId = e.spellId,
                        itemId = e.itemId,
                        slotId = e.slotId,
                        equipSlot = e.equipSlot,
                        name = e.name,
                        icon = e.icon,
                    })
                end
            end)
            cell:SetScript("OnDragStop", function() StopBuilderDrag(true) end)
            cell:SetScript("OnMouseUp", function() if activeDragPayload then StopBuilderDrag(true) end end)
            cell:SetScript("OnEnter", function(self)
                LDWTheme.ApplyBackdrop(self, 0.105, 0.132, 0.185, 0.98, 0.863, 0.655, 0.498, 0.88, 1)
                if GameTooltip and self._spellEntry then
                    local e = self._spellEntry
                    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                    if e.kind == "item" then
                        if e.slotId and GameTooltip.SetInventoryItem then
                            pcall(GameTooltip.SetInventoryItem, GameTooltip, "player", e.slotId)
                        elseif e.itemId and GameTooltip.SetItemByID then
                            pcall(GameTooltip.SetItemByID, GameTooltip, e.itemId)
                        else
                            GameTooltip:AddLine(e.name or "")
                        end
                    elseif e.spellId and GameTooltip.SetSpellByID then
                        pcall(GameTooltip.SetSpellByID, GameTooltip, e.spellId)
                    else
                        GameTooltip:AddLine(e.name or "")
                    end
                    GameTooltip:AddLine(" ")
                    GameTooltip:AddLine("Клик: добавить в квадрат #" .. tostring(f._activeSquare or 1), 0.86, 0.65, 0.50)
                    GameTooltip:AddLine("Зажать ЛКМ: перетащить на панель или в квадрат", 0.45, 0.95, 0.55)
                    GameTooltip:Show()
                end
            end)
            cell:SetScript("OnLeave", function(self)
                LDWTheme.ApplyBackdrop(self, 0.055, 0.071, 0.102, 0.94, 0.720, 0.780, 0.920, 0.14, 1)
                if GameTooltip then GameTooltip:Hide() end
            end)
            f.bookCells[bi] = cell
        end

        local footDiv = spellWell:CreateTexture(nil, "ARTWORK")
        footDiv:SetPoint("BOTTOMLEFT", 10, 42)
        footDiv:SetPoint("BOTTOMRIGHT", -10, 42)
        footDiv:SetHeight(1)
        if footDiv.SetColorTexture then footDiv:SetColorTexture(1, 1, 1, 0.09) else footDiv:SetTexture(TEX_WHITE) end

        local nextPg = LDWTheme.CreatePillBtn(spellWell, { width = 72, height = 26, text = "След. ->", variant = "slate", fontSize = 10.5 }, function()
            f._bookPage = (f._bookPage or 1) + 1; RefreshBuilderUI()
        end)
        local prevPg = LDWTheme.CreatePillBtn(spellWell, { width = 72, height = 26, text = "<- Пред.", variant = "slate", fontSize = 10.5 }, function()
            f._bookPage = math.max(1, (f._bookPage or 1) - 1); RefreshBuilderUI()
        end)
        nextPg:SetPoint("BOTTOMRIGHT", -10, 8)
        prevPg:SetPoint("RIGHT", nextPg, "LEFT", -6, 0)
        f.prevPgBtn = prevPg
        f.nextPgBtn = nextPg

        local pageTxt = spellWell:CreateFontString(nil, "OVERLAY")
        pageTxt:SetPoint("BOTTOMLEFT", 12, 15)
        pageTxt:SetPoint("RIGHT", prevPg, "LEFT", -8, 0)
        pageTxt:SetJustifyH("LEFT")
        if pageTxt.SetWordWrap then pageTxt:SetWordWrap(false) end
        LDWTheme.ApplyFont(pageTxt, "regular", 10.5)
        pageTxt:SetTextColor(1, 1, 1, 0.65)
        f.pageTxt = pageTxt

        -- Bottom Footer Bar
        local footProfBtn = LDWTheme.CreatePillBtn(f, { width = 186, height = 26, text = "Профиль: Универсальный", variant = "bronze", fontSize = 10.5 }, function()
            if MDM.OpenProfileModal then MDM.OpenProfileModal() end
        end, "Переключить или создать профиль сборок (PvE / PvP / Медведь)")
        footProfBtn:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", rightX, 9)
        f.footProfBtn = footProfBtn

        local footCodecBtn = LDWTheme.CreatePillBtn(f, { width = 148, height = 26, text = "Экспорт / Импорт", variant = "amber", fontSize = 10.5 }, function()
            if MDM.OpenCodecModal then MDM.OpenCodecModal() end
        end, "Экспортировать или импортировать сборку слота кодом MDMF1")
        footCodecBtn:SetPoint("LEFT", footProfBtn, "RIGHT", 8, 0)
        f.footCodecBtn = footCodecBtn

        local footClose = LDWTheme.CreatePillBtn(f, { width = 104, height = 26, text = "Закрыть", variant = "slate", fontSize = 11 }, function() f:Hide() end)
        footClose:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -14, 9)
        f.footCloseBtn = footClose

        local resizeGrip = CreateFrame("Button", "LookDruWarBuilderResizeGrip", f)
        resizeGrip:SetSize(16, 16)
        resizeGrip:SetPoint("BOTTOMRIGHT", -4, 4)
        local gripTex = resizeGrip:CreateTexture(nil, "OVERLAY")
        gripTex:SetAllPoints(); gripTex:SetTexture(LDW_UI.resize)
        if gripTex.SetVertexColor then gripTex:SetVertexColor(1, 1, 1, 0.50) end
        resizeGrip:SetScript("OnMouseDown", function(self, mb)
            if mb ~= "LeftButton" or not GetCursorPosition then return end
            local cx, cy = GetCursorPosition()
            cx, cy = SafeNum(cx), SafeNum(cy)
            local startLeft = SafeNum(f.GetLeft and f:GetLeft())
            local startTop = SafeNum(f.GetTop and f:GetTop())
            local startW = SafeNum(f.GetWidth and f:GetWidth()) or 980
            local startH = SafeNum(f.GetHeight and f:GetHeight()) or 640
            local fScale = SafeNum(f.GetEffectiveScale and f:GetEffectiveScale()) or 1
            if cx and cy and startLeft and startTop and f.ClearAllPoints and f.SetPoint then
                f:ClearAllPoints()
                f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", startLeft, startTop)
                self._resizing = { startX = cx, startY = cy, startW = startW, startH = startH, fScale = fScale }
                self:SetScript("OnUpdate", function(g, elapsed)
                    if not g._resizing then return end
                    if IsMouseButtonDown and SafeBool(IsMouseButtonDown("LeftButton")) == false then
                        g._resizing = nil; g:SetScript("OnUpdate", nil)
                        pcall(LayoutBuilderFrame, f); pcall(RefreshBuilderUI)
                        return
                    end
                    -- тяжёлый relayout/refresh — не чаще 20 раз в секунду и только при реальном изменении размера
                    g._acc = (g._acc or 0) + (elapsed or 0)
                    if g._acc < 0.05 then return end
                    g._acc = 0
                    local curX, curY = GetCursorPosition()
                    curX, curY = SafeNum(curX), SafeNum(curY)
                    if curX and curY then
                        local dx = (curX - g._resizing.startX) / g._resizing.fScale
                        local dy = (g._resizing.startY - curY) / g._resizing.fScale
                        local nw = math.max(860, math.min(1260, math.floor(g._resizing.startW + dx + 0.5)))
                        local nh = math.max(568, math.min(840, math.floor(g._resizing.startH + dy + 0.5)))
                        if nw == g._lastNW and nh == g._lastNH then return end
                        g._lastNW, g._lastNH = nw, nh
                        local db2 = InitDB()
                        db2.bookW, db2.bookH = nw, nh
                        -- Только SetSize: пересборку делает OnSizeChanged (иначе layout/refresh
                        -- выполнялись дважды за одно изменение размера).
                        f:SetSize(nw, nh)
                    end
                end)
            end
        end)
        resizeGrip:SetScript("OnDoubleClick", function()
            local db2 = InitDB()
            db2.bookW, db2.bookH = DEFAULT_DB.bookW, DEFAULT_DB.bookH
            f:SetSize(db2.bookW, db2.bookH)
            LayoutBuilderFrame(f)
            RefreshBuilderUI()
        end)
        resizeGrip:SetScript("OnMouseUp", function(self) self._resizing = nil; self:SetScript("OnUpdate", nil) end)
        resizeGrip:SetScript("OnEnter", function(self)
            if not GameTooltip then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:AddLine("Размер окна книги (тяните угол)")
            GameTooltip:AddLine("Двойной клик: сбросить к 980x640", 0.86, 0.65, 0.50)
            GameTooltip:Show()
        end)
        resizeGrip:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)

        if _G.UISpecialFrames and type(_G.UISpecialFrames) == "table" then
            table.insert(_G.UISpecialFrames, "LookDruWarBuilderFrame")
        end
        f:Hide()
        builderFrame = f
    end

    MDM.CloseOtherDialogs("LookDruWarBuilderFrame")
    local db = InitDB()
    builderFrame:SetSize(db.bookW or DEFAULT_DB.bookW, db.bookH or DEFAULT_DB.bookH)
    SetBuilderScale(db.bookScale or 1.0)
    LoadBuilderDraftForSlot(SafeNum(slotExtraIdx) or builderFrame._selectedExtra or 1)
    LayoutBuilderFrame(builderFrame)
    RefreshBuilderUI()
    builderFrame:Show()
    if builderFrame.Raise then pcall(builderFrame.Raise, builderFrame) end
end

-- ============================================================================
-- Minimap / Compass Settings & Builder Button (LookDruWarMinimapBtn)
-- ============================================================================

local function UpdateMinimapButtonPosition()
    if not minimapBtn then return end
    local db = InitDB()
    local angle = math.rad(db.minimapAngle or DEFAULT_DB.minimapAngle)
    local radius = 80
    local x = math.cos(angle) * radius
    local y = math.sin(angle) * radius
    minimapBtn:ClearAllPoints()
    if _G.Minimap then
        minimapBtn:SetPoint("CENTER", _G.Minimap, "CENTER", x, y)
    else
        minimapBtn:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -30, -140)
    end
    if db.minimapShown then
        minimapBtn:Show()
    else
        minimapBtn:Hide()
    end
end

local function EnsureMinimapButton()
    if minimapBtn then
        UpdateMinimapButtonPosition()
        return minimapBtn
    end
    local parentFrame = _G.Minimap or UIParent
    local mb = CreateFrame("Button", "LookDruWarMinimapBtn", parentFrame)
    mb:SetSize(32, 32)
    mb:SetFrameStrata("MEDIUM")
    mb:SetFrameLevel(8)
    mb:EnableMouse(true)
    mb:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    mb:RegisterForDrag("LeftButton")

    local bg = mb:CreateTexture(nil, "BACKGROUND")
    bg:SetSize(22, 22)
    bg:SetPoint("CENTER", 0, 0)
    bg:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
    if bg.SetVertexColor then bg:SetVertexColor(0.08, 0.05, 0.12, 0.9) end

    local icon = mb:CreateTexture(nil, "ARTWORK")
    icon:SetSize(20, 20)
    icon:SetPoint("CENTER", 0, 0)
    icon:SetTexture(TEX_CAT_FALLBACK)
    if icon.SetTexCoord then icon:SetTexCoord(0.08, 0.92, 0.08, 0.92) end
    mb.icon = icon

    local border = mb:CreateTexture(nil, "OVERLAY")
    border:SetSize(54, 54)
    border:SetPoint("TOPLEFT", 0, 0)
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")

    mb:SetScript("OnClick", function(self, mouseBtn)
        if self._dragging or self._justDragged then return end
        if mouseBtn == "RightButton" then
            if settingsFrame and settingsFrame.IsShown and settingsFrame:IsShown() then
                settingsFrame:Hide()
            else
                OpenSettingsFrame()
            end
        else
            if builderFrame and builderFrame.IsShown and builderFrame:IsShown() then
                builderFrame:Hide()
            else
                OpenBuilderFrame()
            end
        end
    end)

    mb:SetScript("OnDragStart", function(self)
        self._dragging = true
        self._justDragged = true
        self:SetScript("OnUpdate", function()
            if not _G.Minimap or not GetCursorPosition or not _G.Minimap.GetCenter then return end
            local mx, my = _G.Minimap:GetCenter()
            local cx, cy = GetCursorPosition()
            cx, cy = SafeNum(cx), SafeNum(cy)
            mx, my = SafeNum(mx), SafeNum(my)
            local scale = SafeNum(_G.Minimap.GetEffectiveScale and _G.Minimap:GetEffectiveScale()) or 1
            if mx and my and cx and cy and scale > 0 then
                cx, cy = cx / scale, cy / scale
                local deg = math.deg(math.atan2(cy - my, cx - mx))
                local db = InitDB()
                db.minimapAngle = deg
                UpdateMinimapButtonPosition()
            end
        end)
    end)

    mb:SetScript("OnDragStop", function(self)
        self._dragging = false
        self:SetScript("OnUpdate", nil)
        if C_Timer and C_Timer.After then
            C_Timer.After(0.08, function() self._justDragged = false end)
        else
            self._justDragged = false
        end
    end)

    mb:SetScript("OnEnter", function(self)
        if not GameTooltip then return end
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:AddLine("|cffff7d0aMy Druid Macro Forever|r")
        GameTooltip:AddLine("ЛКМ: Открыть Книгу-конструктор кнопок", 0.95, 0.95, 0.95)
        GameTooltip:AddLine("ПКМ: Настройки панели (3 растровых скина, доп. панели, бар энергии)", 0.55, 0.85, 1.0)
        GameTooltip:AddLine("Зажать ЛКМ: перетащить вокруг компаса", 0.65, 0.92, 0.65)
        GameTooltip:Show()
    end)
    mb:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)

    minimapBtn = mb
    UpdateMinimapButtonPosition()
    return mb
end

-- ============================================================================
-- Events & Slash Commands
-- ============================================================================

-- Expose shared addon namespace and helpers cleanly for modular UnitFrames.lua
MDM._ufCtx = {
    InitDB            = InitDB,
    GetActiveSkin     = GetActiveSkin,
    PANEL_SKINS       = PANEL_SKINS,
    PANEL_SKIN_ORDER  = PANEL_SKIN_ORDER,
    LDWTheme          = LDWTheme,
    PrintMsg          = PrintMsg,
    ApplyBarFiraFont  = ApplyBarFiraFont,
    SafeNum           = SafeNum,
    SafeStr           = SafeStr,
    SafeBool          = SafeBool,
    IsSecret          = IsSecret,
    TEX_WHITE         = TEX_WHITE,
    TEX_CAT_FALLBACK  = TEX_CAT_FALLBACK,
    BACKDROP_TEMPLATE = BACKDROP_TEMPLATE,
    LDW_UI            = LDW_UI,
    DEFAULT_DB        = DEFAULT_DB,
}
do
    local ns = select(2, ...)
    if type(ns) == "table" then ns.MDM = MDM end
end

local ev = CreateFrame("Frame")
-- ============================================================================
-- Default Blizzard ActionBars Suppressor (WoW Forever 1.60.1 / Midnight 16001)
-- Hides standard Blizzard action bars cleanly out of combat using HideBase/Hide
-- without breaking EditMode snaps, vehicles (OverrideActionBar), or MicroMenu.
-- ============================================================================
do
    local BLIZZ_BAR_NAMES = {
        "MainActionBar",
        "MainMenuBar",
        "MainMenuBarArtFrame",
        "MultiBarBottomLeft",
        "MultiBarBottomRight",
        "MultiBarRight",
        "MultiBarLeft",
        "MultiBar5",
        "MultiBar6",
        "MultiBar7",
        "StanceBar",
        "StanceBarFrame",
        "ShapeshiftBarFrame",
    }
    local suppressedBlizz = {} -- [frame] = { wasShown = bool, alpha = num }

    local function HideSingleBlizzBar(f)
        if not f or type(f) ~= "table" then return end
        if f.IsForbidden then
            local okF, forb = pcall(f.IsForbidden, f)
            if okF and SafeBool(forb) == true then return end
        end
        if not suppressedBlizz[f] then
            suppressedBlizz[f] = {
                wasShown = (f.IsShown and SafeBool(f:IsShown()) == true) or false,
                alpha    = (f.GetAlpha and SafeNum(f:GetAlpha())) or 1,
            }
        end
        if not f._mdmBlizzBarHooked then
            f._mdmBlizzBarHooked = true
            local onBlizzShow = function(self)
                local d = InitDB()
                local cls = UnitClass and select(2, UnitClass("player")) or nil
                local mdmActive = (not cls) or (cls == "DRUID") or (d.forceShow == true)
                if d.hideBlizzardBars ~= false and mdmActive and not (InCombatLockdown and InCombatLockdown()) then
                    if not self._mdmInHideHook then
                        self._mdmInHideHook = true
                        local h = self.HideBase or self.Hide
                        if h then pcall(h, self) end
                        if self.SetAlpha then pcall(self.SetAlpha, self, 0) end
                        if self.EnableMouse then pcall(self.EnableMouse, self, false) end
                        self._mdmInHideHook = nil
                    end
                elseif d.hideBlizzardBars ~= false and mdmActive and self.SetAlpha then
                    pcall(self.SetAlpha, self, 0)
                end
            end
            if hooksecurefunc and f.Show then
                pcall(hooksecurefunc, f, "Show", onBlizzShow)
            end
            if f.HookScript then
                pcall(f.HookScript, f, "OnShow", onBlizzShow)
            end
        end
        if f.SetAlpha then pcall(f.SetAlpha, f, 0) end
        if f.EnableMouse then pcall(f.EnableMouse, f, false) end
        local hideFn = f.HideBase or f.Hide
        if hideFn then pcall(hideFn, f) end
    end

    local function RestoreSingleBlizzBar(f)
        if not f or type(f) ~= "table" then return end
        local st = suppressedBlizz[f]
        if not st then return end
        if f.SetAlpha then pcall(f.SetAlpha, f, st.alpha or 1) end
        if f.EnableMouse then pcall(f.EnableMouse, f, true) end
        if st.wasShown and f.Show then
            pcall(f.Show, f)
        end
        suppressedBlizz[f] = nil
    end

    MDM.SyncBlizzardBars = function(forceHide)
        local db = InitDB()
        local cls = UnitClass and select(2, UnitClass("player")) or nil
        local mdmActive = (not cls) or (cls == "DRUID") or (db.forceShow == true)
        local wantHide = mdmActive and ((forceHide ~= nil) and (forceHide == true) or (db.hideBlizzardBars ~= false))
        if InCombatLockdown and InCombatLockdown() then
            MDM._pendingBlizzBarSync = true
            return false
        end
        MDM._pendingBlizzBarSync = false
        for _, gName in ipairs(BLIZZ_BAR_NAMES) do
            local f = _G[gName]
            if f then
                if wantHide then
                    HideSingleBlizzBar(f)
                else
                    RestoreSingleBlizzBar(f)
                end
            end
        end
        return true
    end

    MDM.SetHideBlizzardBars = function(hide)
        if InCombatLockdown and InCombatLockdown() then
            PrintMsg("Нельзя переключать панели Blizzard в бою.")
            return false
        end
        local db = InitDB()
        db.hideBlizzardBars = (hide == true)
        MDM.SyncBlizzardBars(db.hideBlizzardBars)
        return true
    end
end

for _, evName in ipairs({
    "PLAYER_LOGIN",
    "PLAYER_ENTERING_WORLD",
    "SPELLS_CHANGED",
    "LEARNED_SPELL_IN_TAB",
    "PLAYER_LEVEL_UP",
    "UPDATE_SHAPESHIFT_FORMS",
    "UPDATE_SHAPESHIFT_FORM",
    "UPDATE_STEALTH",
    "SPELL_UPDATE_COOLDOWN",
    "UPDATE_BINDINGS",
    "CVAR_UPDATE",
    "PLAYER_REGEN_ENABLED",
    "PLAYER_REGEN_DISABLED",
    "PLAYER_TARGET_CHANGED",
    "UNIT_POWER_UPDATE",
    "UNIT_POWER_FREQUENT",
    "UNIT_DISPLAYPOWER",
    "UNIT_COMBO_POINTS",
    "UNIT_AURA",
    "UNIT_SPELLCAST_SUCCEEDED",
    "PLAYER_SPECIALIZATION_CHANGED",
    "ACTIVE_TALENT_GROUP_CHANGED",
    "BAG_UPDATE_DELAYED",
    "PLAYER_EQUIPMENT_CHANGED",
    "UNIT_HEALTH",
    "UNIT_MAXHEALTH",
    "UNIT_PORTRAIT_UPDATE",
    "UNIT_NAME_UPDATE",
    "UNIT_LEVEL",
    "UNIT_CLASSIFICATION_CHANGED",
    "PLAYER_UPDATE_RESTING",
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
    "PLAYER_FOCUS_CHANGED",
    "UNIT_TARGET",
    "EDIT_MODE_LAYOUTS_UPDATED",
}) do
    if ev.RegisterEvent then
        pcall(ev.RegisterEvent, ev, evName)
    end
end

ev:SetScript("OnEvent", function(_, event, arg1, arg2, arg3)
    if event == "PLAYER_LOGIN" or event == "PLAYER_ENTERING_WORLD" then
        ScanPlayerSpellbook()
        if MDM.ScanItemsAndMounts then MDM.ScanItemsAndMounts() end
        UpgradeDBSpellRanks()
        local db = InitDB()
        EnsureMinimapButton()
        if not (InCombatLockdown and InCombatLockdown()) then
            LayoutBar(db.size)
            ApplyPanelSkin()
            bar:ClearAllPoints()
            local pt = db.point
            bar:SetPoint(pt[1], _G[pt[2]] or UIParent, pt[3], pt[4], pt[5])
            ApplySecureMacro()
            for i = 1, #buttons do
                if db.hotkeys[i] and db.hotkeys[i] ~= "" then
                    ClearExistingKeyBindings(db.hotkeys[i]:upper(), i)
                end
            end
            ApplyHotkeyBinding()
            local cls = nil
            if UnitClass then
                local _, c = UnitClass("player")
                cls = c
            end
            if cls and cls ~= "DRUID" and not db.forceShow then
                bar:Hide()
            else
                bar:Show()
            end
            if MDM.InitUnitFrames then
                MDM.InitUnitFrames()
            end
            if MDM.InitNameplates then
                MDM.InitNameplates()
            end
            if MDM.SyncBlizzardBars then
                MDM.SyncBlizzardBars()
            end
            if C_Timer and C_Timer.After and not ev._delayedUFCheck then
                ev._delayedUFCheck = true
                C_Timer.After(0.5, function()
                    ev._delayedUFCheck = false
                    local dbNow = InitDB()
                    if dbNow.showUnitFrames ~= false and MDM.SyncReplacedUnitFrames then
                        MDM.SyncReplacedUnitFrames(true)
                        if MDM.UpdateUnitFrames then MDM.UpdateUnitFrames() end
                    end
                    if dbNow.hideBlizzardBars ~= false and MDM.SyncBlizzardBars and not (InCombatLockdown and InCombatLockdown()) then
                        MDM.SyncBlizzardBars()
                    end
                end)
            end
            if C_Timer and C_Timer.After and not ev._delayedFormRefresh then
                ev._delayedFormRefresh = true
                C_Timer.After(0.5, function()
                    ev._delayedFormRefresh = false
                    if not (InCombatLockdown and InCombatLockdown()) then
                        ScanPlayerSpellbook()
                        UpgradeDBSpellRanks()
                        ApplySecureMacro()
                        UpdateCooldownVisuals(true)
                        if RefreshBuilderUI then RefreshBuilderUI() end
                    end
                end)
            end
        else
            MDM._pendingLayoutBar = true
            pendingBindApply = true
            MDM._pendingUFInit = true
            MDM._pendingBlizzBarSync = true
            if MDM.InitNameplates then MDM.InitNameplates() end
        end
        for i = 1, #buttons do
            local b = buttons[i]
            if not b._spec.isBuff and not b._spec.isExtra and not b._spec.isStance then
                b.icon:SetTexture(GetSpellIconSafe(b._cdSpell or b._spec.spellId, b._spec.fallback))
            end
        end
        UpdateStealthVisual()
        UpdateStanceVisuals()
        UpdateCooldownVisuals(true)
        if MDM.UpdateUnitFrames then MDM.UpdateUnitFrames() end
    elseif event == "SPELLS_CHANGED" or event == "LEARNED_SPELL_IN_TAB" or event == "PLAYER_LEVEL_UP" or event == "UPDATE_SHAPESHIFT_FORMS" or (event == "CVAR_UPDATE" and arg1 == "ActionButtonUseKeyDown") then
        if InCombatLockdown and InCombatLockdown() then
            MDM._pendingMacroApply = true
            return
        end
        -- Стоимость заклинаний могла измениться (новый ранг, спей, уровень)
        if MDM._costCache then wipe(MDM._costCache) end
        ScanPlayerSpellbook()
        UpgradeDBSpellRanks()
        ApplySecureMacro()
        UpdateStanceVisuals()
        UpdateCooldownVisuals(true)
        if RefreshBuilderUI then RefreshBuilderUI() end
        if event == "PLAYER_LEVEL_UP" and MDM.UpdateUnitFrame then MDM.UpdateUnitFrame("player") end
    elseif event == "UPDATE_SHAPESHIFT_FORM" then
        UpdateStanceVisuals()
        if MDM.RefreshButtonFirstSpells then MDM.RefreshButtonFirstSpells() end
        if MDM.UpdateManaVisuals then MDM.UpdateManaVisuals() end
        if MDM.UpdateUnitFrame then MDM.UpdateUnitFrame("player") end
        if MDM.RefreshNameplatesInterrupt then MDM.RefreshNameplatesInterrupt() end
        Advisor.UpdateHintGlow(true)
    elseif event == "UPDATE_BINDINGS" then
        ApplyHotkeyBinding()
    elseif event == "PLAYER_REGEN_ENABLED" then
        if MDM._pendingSpecSwitch and MDM.TryAutoSwitchBySpec then
            MDM._pendingSpecSwitch = false
            MDM.TryAutoSwitchBySpec()
        end
        if MDM._pendingUFInit and MDM.InitUnitFrames then
            MDM._pendingUFInit = false
            MDM.InitUnitFrames()
        end
        if MDM._pendingBlizzBarSync and MDM.SyncBlizzardBars then
            MDM.SyncBlizzardBars()
        end
        if MDM._pendingLayoutBar then
            local db = InitDB()
            LayoutBar(db.size)
            ApplyPanelSkin()
            bar:ClearAllPoints()
            local pt = db.point
            bar:SetPoint(pt[1], _G[pt[2]] or UIParent, pt[3], pt[4], pt[5])
        end
        if pendingBindApply then
            ApplyHotkeyBinding()
        end
        MDM._pendingMacroApply = false
        ScanPlayerSpellbook()
        UpgradeDBSpellRanks()
        ApplySecureMacro()
        UpdateCooldownVisuals(true)
        Advisor.UpdateHintGlow(true)
        if MDM.InitNameplates then MDM.InitNameplates() end
        if MDM.RefreshNameplatesInterrupt then MDM.RefreshNameplatesInterrupt() end
        if RefreshBuilderUI then RefreshBuilderUI() end
    elseif event == "PLAYER_REGEN_DISABLED" or event == "PLAYER_TARGET_CHANGED" then
        Advisor.UpdateHintGlow(true)
        UpdatePowerBar(true)
        if MDM.UpdateUnitFrame then
            if event == "PLAYER_TARGET_CHANGED" then
                MDM.UpdateUnitFrame("target")
                if MDM.UpdateUnitAuras then MDM.UpdateUnitAuras("target") end
                if MDM.UpdateUnitCastbar then MDM.UpdateUnitCastbar("target") end
            else
                MDM.UpdateUnitFrame("player")
            end
        end
    elseif event == "UNIT_SPELLCAST_START" or event == "UNIT_SPELLCAST_STOP" or event == "UNIT_SPELLCAST_FAILED" or event == "UNIT_SPELLCAST_INTERRUPTED" or event == "UNIT_SPELLCAST_DELAYED" or event == "UNIT_SPELLCAST_CHANNEL_START" or event == "UNIT_SPELLCAST_CHANNEL_UPDATE" or event == "UNIT_SPELLCAST_CHANNEL_STOP" or event == "UNIT_SPELLCAST_INTERRUPTIBLE" or event == "UNIT_SPELLCAST_NOT_INTERRUPTIBLE" then
        local u = SafeStr(arg1)
        if (u == "player" or u == "target") and MDM.UpdateUnitCastbar then
            MDM.UpdateUnitCastbar(u)
        end
        if u ~= "player" then
            Advisor.UpdateHintGlow(true)
        end
    elseif event == "PLAYER_FOCUS_CHANGED" or event == "UNIT_TARGET" then
        local u = (event == "UNIT_TARGET") and SafeStr(arg1) or "focus"
        if event == "PLAYER_FOCUS_CHANGED" or u == "target" or u == "focus" or (u and u:find("nameplate", 1, true)) then
            Advisor.UpdateHintGlow(true)
        end
    elseif event == "UNIT_HEALTH" or event == "UNIT_MAXHEALTH" or event == "UNIT_PORTRAIT_UPDATE" or event == "UNIT_NAME_UPDATE" or event == "UNIT_LEVEL" or event == "UNIT_CLASSIFICATION_CHANGED" then
        local u = SafeStr(arg1)
        if (u == "player" or u == "target") and MDM.UpdateUnitFrame then
            MDM.UpdateUnitFrame(u)
        end
    elseif event == "PLAYER_UPDATE_RESTING" or event == "RAID_TARGET_UPDATE" then
        if MDM.UpdateUnitFrames then MDM.UpdateUnitFrames() end
    elseif event == "UNIT_POWER_FREQUENT" then
        local u = SafeStr(arg1)
        local pTok = SafeStr(arg2)
        if u == "player" then
            if pTok == "ENERGY" and UnitPower then
                local cur = SafeNum(UnitPower("player", 3)) or 0
                local delta = cur - PowerHUD.lastEnergy
                if (delta >= 19 and delta <= 21) or (cur == 100 and PowerHUD.lastEnergy >= 80 and delta > 0) then
                    PowerHUD.lastTick = (GetTime and SafeNum(GetTime())) or PowerHUD.lastTick
                end
                PowerHUD.lastEnergy = cur
            end
            if pTok == "MANA" or pTok == nil or pTok == "" then
                if MDM.UpdateManaVisuals then MDM.UpdateManaVisuals() end
            end
            UpdatePowerBar(true)
        end
        if (u == "player" or u == "target") and MDM.UpdateUnitFrame then
            MDM.UpdateUnitFrame(u)
        end
    elseif event == "UNIT_DISPLAYPOWER" then
        local u = SafeStr(arg1)
        if u == "player" then
            if MDM.UpdateManaVisuals then MDM.UpdateManaVisuals() end
            UpdatePowerBar(true)
        end
        if (u == "player" or u == "target") and MDM.UpdateUnitFrame then
            MDM.UpdateUnitFrame(u)
        end
    elseif event == "UNIT_COMBO_POINTS" then
        UpdatePowerBar(true)
        Advisor.UpdateHintGlow(true)
    elseif event == "UNIT_POWER_UPDATE" or event == "UNIT_AURA" then
        local u = SafeStr(arg1)
        if u == "player" or u == "target" then
            if event == "UNIT_POWER_UPDATE" and u == "player" and MDM.UpdateManaVisuals then
                MDM.UpdateManaVisuals()
            end
            if event == "UNIT_POWER_UPDATE" and MDM.UpdateUnitFrame then
                MDM.UpdateUnitFrame(u)
            end
            if event == "UNIT_AURA" and MDM.UpdateUnitAuras then
                MDM.UpdateUnitAuras(u)
            end
            Advisor.UpdateHintGlow(false)
            UpdatePowerBar(true)
        end
    elseif event == "PLAYER_SPECIALIZATION_CHANGED" or event == "ACTIVE_TALENT_GROUP_CHANGED" then
        if InCombatLockdown and InCombatLockdown() then
            MDM._pendingSpecSwitch = true
            return
        end
        if MDM._costCache then wipe(MDM._costCache) end
        if MDM.TryAutoSwitchBySpec then MDM.TryAutoSwitchBySpec() end
        ScanPlayerSpellbook()
        ApplySecureMacro()
        UpdateCooldownVisuals(true)
        UpdatePowerBar(true)
        if RefreshBuilderUI then RefreshBuilderUI() end
    elseif event == "BAG_UPDATE_DELAYED" or event == "PLAYER_EQUIPMENT_CHANGED" then
        if MDM.ScanItemsAndMounts then MDM.ScanItemsAndMounts() end
        if builderFrame and builderFrame:IsShown() and builderFrame._bookCategory == "items" and RefreshBuilderUI then
            RefreshBuilderUI()
        end
    elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
        local u = SafeStr(arg1)
        local sid = SafeNum(arg3)
        if u == "player" then
            Advisor.OnCastSucceeded(u, sid)
            Advisor.UpdateHintGlow(true)
        end
    elseif event == "UPDATE_STEALTH" then
        UpdateStealthVisual()
        if MDM.RefreshButtonFirstSpells then MDM.RefreshButtonFirstSpells() end
        if MDM.UpdateManaVisuals then MDM.UpdateManaVisuals() end
        Advisor.UpdateHintGlow(true)
    elseif event == "SPELL_UPDATE_COOLDOWN" then
        UpdateCooldownVisuals(false)
        Advisor.UpdateHintGlow(Advisor.isInterrupt == true)
        if MDM.RefreshNameplatesInterrupt then MDM.RefreshNameplatesInterrupt() end
    elseif event == "EDIT_MODE_LAYOUTS_UPDATED" then
        if MDM.SyncBlizzardBars then MDM.SyncBlizzardBars() end
    end
end)

_G.MyDruidMacroForeverAPI = {
    CheckKeyConflict     = CheckKeyConflict,
    TryBindHotkey        = TryBindHotkey,
    ClearHotkey          = ClearHotkey,
    OpenBindModal        = OpenBindModal,
    GetButtons           = function() return buttons end,
    SetPanelSkin         = SetPanelSkin,
    GetPanelSkins        = function() return PANEL_SKINS, PANEL_SKIN_ORDER end,
    SetAddedExtraBars    = SetAddedExtraBars,
    GetAddedExtraBars    = function() return ClampAddedBars(InitDB().addedExtraBars) end,
    UpdatePowerBar       = UpdatePowerBar,
    OpenSettingsFrame    = OpenSettingsFrame,
    OpenBuilderFrame     = OpenBuilderFrame,
    SaveExtraBuilderSlot = SaveExtraBuilderSlot,
    AddSpellToBuilder    = AddSpellToBuilderDraft,
    EnsureMinimapButton  = EnsureMinimapButton,
    StartBuilderDrag     = StartBuilderDrag,
    StopBuilderDrag      = StopBuilderDrag,
    DropBuilderDragOnFrame = DropBuilderDragOnFrame,
    SetBuilderScale      = SetBuilderScale,
    GetBuilderScale      = function() return InitDB().bookScale or 1.0 end,
    ResolveHighestSpell  = ResolveHighestSpell,
    UpgradeDBSpellRanks  = UpgradeDBSpellRanks,
    GetRecommendedSlot   = function() return Advisor.PickRecommendedSlot() end,
    UpdateHintGlow       = function(f) return Advisor.UpdateHintGlow(f) end,
    ScanItemsAndMounts   = function() return MDM.ScanItemsAndMounts and MDM.ScanItemsAndMounts() or {} end,
    ExportDraft          = function(d) return MDM.ExportDraft and MDM.ExportDraft(d) end,
    ImportDraft          = function(s) return MDM.ImportDraft and MDM.ImportDraft(s) end,
    SwitchProfile        = function(n) return MDM.SwitchProfile and MDM.SwitchProfile(n) end,
    TryAutoSwitchBySpec  = function() return MDM.TryAutoSwitchBySpec and MDM.TryAutoSwitchBySpec() end,
    GetTemplates         = function() return MDM.Templates end,
    OpenTemplateMenu     = function(a) return MDM.OpenTemplateMenu and MDM.OpenTemplateMenu(a) end,
    OpenProfileModal     = function() return MDM.OpenProfileModal and MDM.OpenProfileModal() end,
    OpenCodecModal       = function(t) return MDM.OpenCodecModal and MDM.OpenCodecModal(t) end,
    UpdateManaVisuals    = function() return MDM.UpdateManaVisuals and MDM.UpdateManaVisuals() end,
    ResolveFirstMacroSpell = function(m, idx) return MDM.ResolveFirstMacroSpell and MDM.ResolveFirstMacroSpell(m, idx) end,
    IsSpellOutOfMana     = function(sp) return MDM.IsSpellOutOfMana and MDM.IsSpellOutOfMana(sp) end,
    UpdateUnitFrames     = function() return MDM.UpdateUnitFrames and MDM.UpdateUnitFrames() end,
    SetUnitFramesEnabled = function(e) return MDM.SetUnitFramesEnabled and MDM.SetUnitFramesEnabled(e) end,
    GetUnitFrames        = function() return MDM.playerUF, MDM.targetUF end,
    OpenUFSettingsFrame  = function() return MDM.OpenUFSettingsFrame and MDM.OpenUFSettingsFrame() end,
    SetUFSkin            = function(s) return MDM.SetUFSkin and MDM.SetUFSkin(s) end,
    SetUFSize            = function(sc, w) return MDM.SetUFSize and MDM.SetUFSize(sc, w) end,
    SyncBlizzardBars     = function(f) return MDM.SyncBlizzardBars and MDM.SyncBlizzardBars(f) end,
    SetHideBlizzardBars  = function(h) return MDM.SetHideBlizzardBars and MDM.SetHideBlizzardBars(h) end,
    SetUFLocked          = function(l) return MDM.SetUFLocked and MDM.SetUFLocked(l) end,
    SetUFMoverMode       = function(m) return MDM.SetUFMoverMode and MDM.SetUFMoverMode(m) end,
    GetUFSkins           = function() if MDM.GetUFSkins then return MDM.GetUFSkins() end end,
    DeleteBuiltinButton  = function(t) return MDM.DeleteBuiltinButton and MDM.DeleteBuiltinButton(t) end,
    RestoreBuiltinButtons = function(t) return MDM.RestoreBuiltinButtons and MDM.RestoreBuiltinButtons(t) end,
    GetHiddenBuiltinList = function() return MDM.GetHiddenBuiltinList and MDM.GetHiddenBuiltinList() or {} end,
    IsBuiltinHidden      = function(t) return MDM.IsBuiltinHidden and MDM.IsBuiltinHidden(t) or false end,
    StartButtonDrag      = function(b) return MDM.StartButtonDrag and MDM.StartButtonDrag(b) end,
    HandleInternalSlotDrop = function(b) return MDM.HandleInternalSlotDrop and MDM.HandleInternalSlotDrop(b) end,
    InitNameplates       = function() return MDM.InitNameplates and MDM.InitNameplates() end,
    SetNameplatesEnabled = function(e) return MDM.SetNameplatesEnabled and MDM.SetNameplatesEnabled(e) end,
    UpdateNameplates     = function() return MDM.UpdateNameplates and MDM.UpdateNameplates() end,
    GetNameplates        = function() return MDM.GetNameplates and MDM.GetNameplates() end,
    SetExtraBarsLocked   = function(l) return _G.MyBuffsForeverAPI and _G.MyBuffsForeverAPI.SetExtraBarsLocked and _G.MyBuffsForeverAPI.SetExtraBarsLocked(l) end,
    SetExtraBarsEnabled  = function(e) return _G.MyBuffsForeverAPI and _G.MyBuffsForeverAPI.SetExtraBarsEnabled and _G.MyBuffsForeverAPI.SetExtraBarsEnabled(e) end,
    ResetExtraBarsPos    = function() return _G.MyBuffsForeverAPI and _G.MyBuffsForeverAPI.ResetExtraBarsPos and _G.MyBuffsForeverAPI.ResetExtraBarsPos() end,
    GetExtraBarFrames    = function() if _G.MyBuffsForeverAPI and _G.MyBuffsForeverAPI.GetExtraBarFrames then return _G.MyBuffsForeverAPI.GetExtraBarFrames() end end,
}
_G.LookDruWarAPI = _G.MyDruidMacroForeverAPI

SLASH_LOOKDRUWAR1 = "/mdmf"
SLASH_LOOKDRUWAR2 = "/druidmacro"
SLASH_LOOKDRUWAR3 = "/ldw"
SLASH_LOOKDRUWAR4 = "/lookdruwar"
SlashCmdList["LOOKDRUWAR"] = function(raw)
    local cmd, arg = "", ""
    if type(raw) == "string" then
        cmd, arg = raw:match("^%s*(%S+)%s*(.-)%s*$")
        cmd = cmd and cmd:lower() or ""
        arg = arg or ""
    end
    local db = InitDB()
    if cmd == "bind" then
        local slotArg, keyArg = arg:match("^(%d+)%s+(.+)$")
        if slotArg and keyArg then
            TryBindHotkey(keyArg, tonumber(slotArg))
        elseif arg:match("^%d+$") then
            OpenBindModal(tonumber(arg))
        elseif arg ~= "" then
            TryBindHotkey(arg, 1)
        else
            OpenBindModal(1)
        end
    elseif cmd == "unbind" then
        ClearHotkey(tonumber(arg) or 1)
    elseif cmd == "size" then
        if InCombatLockdown and InCombatLockdown() then
            PrintMsg("Нельзя менять размер панели в бою.")
            return
        end
        local sz = tonumber(arg)
        if sz and sz >= 28 and sz <= 72 then
            db.size = math.floor(sz)
            LayoutBar(db.size)
            PrintMsg("Размер кнопок панели установлен: " .. db.size .. "px")
        else
            PrintMsg("Укажите размер от 28 до 72, например: /ldw size 48")
        end
    elseif cmd == "panels" or cmd == "bars" or cmd == "rows" then
        local cnt = tonumber(arg)
        if cnt ~= nil then
            SetAddedExtraBars(cnt)
            PrintMsg("Дополнительных пустых панелей сверху: +" .. tostring(ClampAddedBars(cnt)))
        else
            PrintMsg("Укажите число от 0 до 5, например: /ldw panels 2")
        end
    elseif cmd == "skin" then
        local sIdx = tonumber(arg)
        local sid = sIdx and PANEL_SKIN_ORDER[sIdx] or arg
        if not SetPanelSkin(sid) then
            PrintMsg("Доступные скины: /mdmf skin 1 (Когтистый Хищник), 2 (Изумрудный Сон), 3 (Страж Луны)")
        end
    elseif cmd == "builder" or cmd == "book" then
        OpenBuilderFrame(tonumber(arg))
    elseif cmd == "bookscale" or cmd == "bscale" then
        local v = tonumber(arg)
        if v then
            local applied = SetBuilderScale(v)
            PrintMsg(string.format("Масштаб книги-конструктора: %d%%", math.floor(applied * 100 + 0.5)))
        else
            PrintMsg("Укажите масштаб от 70 до 140 (или 0.7..1.4), например: /ldw bookscale 90")
        end
    elseif cmd == "settings" or cmd == "config" then
        OpenSettingsFrame()
    elseif cmd == "minimap" then
        db.minimapShown = not db.minimapShown
        EnsureMinimapButton()
        PrintMsg("Кнопка у компаса: " .. (db.minimapShown and "показана" or "скрыта"))
    elseif cmd == "lock" then
        db.locked = true
        if not (InCombatLockdown and InCombatLockdown()) then LayoutBar(db.size) end
        if RefreshSettingsUI then RefreshSettingsUI() end
        PrintMsg("Панель закреплена.")
    elseif cmd == "unlock" then
        db.locked = false
        if not (InCombatLockdown and InCombatLockdown()) then LayoutBar(db.size) end
        if RefreshSettingsUI then RefreshSettingsUI() end
        PrintMsg("Панель разблокирована для перетаскивания (на кнопках доступен значок удаления [x]).")
    elseif cmd == "show" then
        if InCombatLockdown and InCombatLockdown() then
            PrintMsg("Нельзя показать/скрыть в бою.")
            return
        end
        db.forceShow = true
        bar:Show()
        PrintMsg("Панель показана.")
    elseif cmd == "hide" then
        if InCombatLockdown and InCombatLockdown() then
            PrintMsg("Нельзя показать/скрыть в бою.")
            return
        end
        db.forceShow = false
        bar:Hide()
        PrintMsg("Панель скрыта.")
    elseif cmd == "hint" or cmd == "glow" then
        db.hintGlow = not db.hintGlow
        Advisor.UpdateHintGlow(true)
        if RefreshSettingsUI then RefreshSettingsUI() end
        PrintMsg("Мерцание-подсказка ДПС: " .. (db.hintGlow and "включена" or "выключена"))
    elseif cmd == "interrupt" or cmd == "kick" or cmd == "sbit" then
        db.interruptGlow = not db.interruptGlow
        Advisor.UpdateHintGlow(true)
        if RefreshSettingsUI then RefreshSettingsUI() end
        PrintMsg("Мерцание кнопки сбития каста: " .. (db.interruptGlow and "включено" or "выключено"))
    elseif cmd == "energy" or cmd == "power" then
        if InCombatLockdown and InCombatLockdown() then
            PrintMsg("Нельзя менять высоту панели в бою.")
            return
        end
        db.showPowerBar = (db.showPowerBar == false)
        LayoutBar(db.size)
        if RefreshSettingsUI then RefreshSettingsUI() end
        PrintMsg("Бар энергии под стойками: " .. (db.showPowerBar and "включён" or "скрыт"))
    elseif cmd == "tracker" or cmd == "dots" then
        if InCombatLockdown and InCombatLockdown() then
            PrintMsg("Нельзя менять высоту панели в бою.")
            return
        end
        db.showTracker = (db.showTracker == false)
        LayoutBar(db.size)
        if RefreshSettingsUI then RefreshSettingsUI() end
        PrintMsg("Трекер DoT и Ясности под стойками: " .. (db.showTracker and "включён" or "скрыт"))
    elseif cmd == "uf" or cmd == "frames" or cmd == "portraits" then
        if InCombatLockdown and InCombatLockdown() then
            PrintMsg("Нельзя переключать рамки портретов в бою.")
            return
        end
        if MDM.SetUnitFramesEnabled then
            MDM.SetUnitFramesEnabled(db.showUnitFrames == false)
        end
        if RefreshSettingsUI then RefreshSettingsUI() end
        if MDM.RefreshUFSettingsUI then MDM.RefreshUFSettingsUI() end
        PrintMsg("Рамки портретов игрока и цели: " .. (db.showUnitFrames and "включены" or "скрыты"))
    elseif cmd == "ufconfig" or cmd == "ufset" then
        if MDM.OpenUFSettingsFrame then MDM.OpenUFSettingsFrame() end
    elseif cmd == "uflock" then
        if MDM.SetUFLocked then
            MDM.SetUFLocked(not (db.ufLocked == true))
            PrintMsg("Рамки портретов: " .. (db.ufLocked and "закреплены" or "разблокированы для перетаскивания"))
        end
    elseif cmd == "ufmover" then
        if MDM.SetUFMoverMode then
            MDM.SetUFMoverMode(not (MDM.ufMoverActive == true))
        end
    elseif cmd == "ufdebug" then
        local tUF = MDM.targetUF
        local pUF = MDM.playerUF
        local ex = UnitExists and SafeBool(UnitExists("target"))
        local cA = UnitCanAttack and UnitCanAttack("player", "target")
        local nGA = (C_UnitAuras and C_UnitAuras.GetAuraDataByIndex and select(1, pcall(C_UnitAuras.GetAuraDataByIndex, "target", 1, "HARMFUL"))) and "ok" or "nil"
        local nGP = (C_UnitAuras and C_UnitAuras.GetAuraDataByIndex and select(1, pcall(C_UnitAuras.GetAuraDataByIndex, "target", 1, "HARMFUL|PLAYER"))) and "ok" or "nil"
        local okGU, nGU = false, nil
        if C_UnitAuras and C_UnitAuras.GetUnitAuras then
            okGU, nGU = pcall(C_UnitAuras.GetUnitAuras, "target", "HARMFUL")
        end
        local guCnt = (okGU and type(nGU) == "table" and not IsSecret(nGU) and (not canaccesstable or canaccesstable(nGU))) and #nGU or tostring(IsSecret(nGU) and "<secret>" or "nil")
        local secA = (C_Secrets and C_Secrets.ShouldAurasBeSecret and select(2, pcall(C_Secrets.ShouldAurasBeSecret))) or false
        PrintMsg(string.format("UFDebug: target=%s canAtk=%s sec=%s myEng=%s myHost=%s slot1=%s GUA=%s GAI=%s GAP=%s",
            tostring(ex), tostring(IsSecret(cA) and "<secret>" or cA),
            tostring(secA),
            tostring(tUF and tUF.myDebuffEngine ~= nil),
            tostring(tUF and tUF.myDebuffHost and tUF.myDebuffHost:IsShown()),
            tostring(tUF and tUF.myDebuffSlots and tUF.myDebuffSlots[1] and tUF.myDebuffSlots[1]:IsShown()),
            tostring(guCnt), nGA, nGP))
    elseif cmd == "ufskin" then
        if MDM.SetUFSkin then MDM.SetUFSkin(arg) end
    elseif cmd == "ufsize" or cmd == "ufscale" then
        local v = tonumber(arg)
        if v and MDM.SetUFSize then
            if v > 3 then v = v / 100 end
            MDM.SetUFSize(v, nil)
            PrintMsg(string.format("Масштаб портретов: %d%%", math.floor((db.ufScale or 1.0) * 100 + 0.5)))
        end
    elseif cmd == "profile" or cmd == "prof" then
        if arg ~= "" and MDM.SwitchProfile then
            MDM.SwitchProfile(arg)
        elseif MDM.OpenProfileModal then
            MDM.OpenProfileModal()
        end
    elseif cmd == "export" then
        local slotIdx = tonumber(arg) or (builderFrame and builderFrame._selectedExtra) or 1
        local d = (builderFrame and builderFrame._draft) or db.extraSlots[slotIdx]
        local code = (MDM.ExportDraft and d) and MDM.ExportDraft(d) or nil
        if code then
            if MDM.OpenCodecModal then MDM.OpenCodecModal(code) end
            PrintMsg("Код слота #" .. tostring(slotIdx) .. ": " .. code)
        else
            PrintMsg("Слот #" .. tostring(slotIdx) .. " пуст.")
        end
    elseif cmd == "import" then
        if arg ~= "" and MDM.ImportDraft then
            local imp, err = MDM.ImportDraft(arg)
            if imp then
                local slotIdx = (builderFrame and builderFrame._selectedExtra) or 1
                if SaveExtraBuilderSlot(slotIdx, imp) then
                    PrintMsg("Импортировано в слот #" .. tostring(slotIdx) .. ".")
                end
            else
                PrintMsg("Ошибка импорта: " .. tostring(err))
            end
        elseif MDM.OpenCodecModal then
            MDM.OpenCodecModal("")
        end
    elseif cmd == "debug" then
        db.debug = not db.debug
        local cIdx = GetCatFormIndex()
        local bIdx = GetBearFormIndex()
        local useDn = (GetCVarBool and GetCVarBool("ActionButtonUseKeyDown")) and true or false
        local catN = GetSpellNameSafe(CAT_FORM_SPELL_ID, "?")
        local prwN = GetSpellNameSafe(PROWL_SPELL_ID, "?")
        PrintMsg(string.format("Debug=%s | catIdx=%s | bearIdx=%s | useKeyDown=%s | bind1=%s | cat='%s' prowl='%s'",
            tostring(db.debug), tostring(cIdx), tostring(bIdx), tostring(useDn), tostring(db.hotkeys[1]), tostring(catN), tostring(prwN)))
    elseif cmd == "restore" or cmd == "unhide" then
        if MDM.RestoreBuiltinButtons then
            MDM.RestoreBuiltinButtons(arg ~= "" and arg or nil)
        end
    elseif cmd == "delete" or cmd == "remove" or cmd == "hidebtn" then
        if arg == "" then
            PrintMsg("Укажите номер слота или ключ (например: /mdmf delete 11 или Shift+ПКМ по кнопке).")
        elseif MDM.DeleteBuiltinButton then
            MDM.DeleteBuiltinButton(arg)
        end
    elseif cmd == "blizz" or cmd == "blizzbars" then
        local cur = (db.hideBlizzardBars ~= false)
        if MDM.SetHideBlizzardBars and MDM.SetHideBlizzardBars(not cur) then
            if RefreshSettingsUI then RefreshSettingsUI() end
            PrintMsg("Стандартные панели Blizzard: " .. (db.hideBlizzardBars ~= false and "скрыты (MyDruidMacroForever по умолчанию)" or "включены"))
        end
    elseif cmd == "extrabars" or cmd == "barskin" or cmd == "bags" or cmd == "barslock" or cmd == "lockbags" or cmd == "barsreset" then
        if _G.SlashCmdList and _G.SlashCmdList["MYBUFFSFOREVER"] then
            local sub = (cmd == "bags" or cmd == "barskin") and "extrabars" or (cmd == "lockbags" and "barslock" or cmd)
            _G.SlashCmdList["MYBUFFSFOREVER"](sub)
        else
            PrintMsg("Настройки сумок, микроменю и опыта перенесены в аддон My Buffs Forever (/mybuffs).")
        end
    elseif cmd == "np" or cmd == "nameplates" or cmd == "plates" then
        if InCombatLockdown and InCombatLockdown() then
            PrintMsg("Нельзя переключать плейты врагов в бою.")
            return
        end
        local on = (db.showNameplates == false)
        if MDM.SetNameplatesEnabled then
            MDM.SetNameplatesEnabled(on)
        else
            db.showNameplates = on
        end
        if RefreshSettingsUI then RefreshSettingsUI() end
        PrintMsg("Фирменные полоски над врагами (NamePlates): " .. (db.showNameplates ~= false and "включены" or "выключены"))
    elseif cmd == "npskin" then
        if arg ~= "" then
            db.npSkin = arg
            if MDM.ApplyNameplatesSkin then MDM.ApplyNameplatesSkin() end
            PrintMsg("Скин полосок врагов: " .. tostring(db.npSkin))
        else
            PrintMsg("Укажите скин: /mdmf npskin auto | feral_cat | emerald_dream | moon_guardian")
        end
    elseif cmd == "npscale" then
        local v = tonumber(arg)
        if v then
            if v > 3 then v = v / 100 end
            db.npScale = math.max(0.70, math.min(1.60, v))
            if MDM.UpdateNameplates then MDM.UpdateNameplates() end
            PrintMsg(string.format("Масштаб полосок врагов: %d%%", math.floor(db.npScale * 100 + 0.5)))
        end
    elseif cmd == "buffreset" then
        if InCombatLockdown and InCombatLockdown() then
            PrintMsg("Нельзя сбросить бафы в бою.")
            return
        end
        db.buffSlots = {}
        ApplySecureMacro()
        UpdateCooldownVisuals(true)
        PrintMsg("Строка бафов сброшена к стандартному набору.")
    elseif cmd == "extrareset" then
        if InCombatLockdown and InCombatLockdown() then
            PrintMsg("Нельзя сбросить свою панель в бою.")
            return
        end
        db.extraSlots = {}
        ApplySecureMacro()
        UpdateCooldownVisuals(true)
        if RefreshBuilderUI then RefreshBuilderUI() end
        PrintMsg("Верхняя своя панель очищена.")
    elseif cmd == "reset" then
        if InCombatLockdown and InCombatLockdown() then
            PrintMsg("Нельзя сбросить позицию в бою.")
            return
        end
        db.size = DEFAULT_DB.size
        db.point = { DEFAULT_DB.point[1], DEFAULT_DB.point[2], DEFAULT_DB.point[3], DEFAULT_DB.point[4], DEFAULT_DB.point[5] }
        LayoutBar(db.size)
        bar:ClearAllPoints()
        bar:SetPoint(db.point[1], UIParent, db.point[3], db.point[4], db.point[5])
        PrintMsg("Позиция и размер панели сброшены.")
    else
        PrintMsg("Команды (/mdmf): book | np | restore | delete <слот> | panels <0..5> | profile | tracker | energy | interrupt | hint | config | skin <1..3> | bind [слот] | reset")
    end
end
