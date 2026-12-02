--[[============================================================================
    MyDruidUIForever — «Раскладка аддонов» (Layout / Mover mode)
    ----------------------------------------------------------------------------
    Полноэкранный режим настройки позиций всей сборки MY Forever:
      • верхняя панель-плитки: Выйти, Сетка, Привязка, Подложки, Фильтр,
        Координаты, Верхняя панель, Сохранить, «+»;
      • колодец «КНОПКИ АДДОНОВ» — плитки всех подвижных элементов;
      • список элементов с кнопками «Центр», «Сброс» и переключателем фиксации;
      • поверх каждой панели — рамка: зелёная = свободна, красная = закреплена,
        круг слева сверху — фиксация, уголок справа снизу — размер.
    Открытие: /mdu layout • /mdu move • вкладка «РАСКЛАДКА».
============================================================================]]
local addonName, MDU = ...

local Theme = MDU.Theme
local TEX_WHITE = Theme.TEX_WHITE
local BDT = Theme.BACKDROP_TEMPLATE  -- BackdropTemplate mixin name (or nil on old clients)

local ACC   = { 0.133, 0.847, 0.647 }   -- изумрудный акцент референса
local ACC2  = { 0.420, 0.980, 0.820 }
local GOLD  = { 0.863, 0.655, 0.498 }
local OKC   = { 0.290, 0.880, 0.580 }
local LKC   = { 0.960, 0.420, 0.460 }
local DIM   = { 0.760, 0.820, 0.840, 0.62 }
local CHROME_BG = { 0.031, 0.043, 0.049, 0.97 }
local WELL_BG   = { 0.020, 0.028, 0.033, 0.96 }
local ROW_BG    = { 0.047, 0.062, 0.070, 0.92 }
local HAIR      = { 0.600, 0.760, 0.820, 0.16 }

local Layout = {}
MDU.Layout = Layout

local Elements, ById = {}, {}
local Overlays = {}
local Rows = {}
local order = 0
local win

Layout.active = false
Layout.frame = nil
Layout.snap = true
Layout.grid = false
Layout.dim = false
Layout.coords = false
Layout.filter = "all"     -- all | free | locked
Layout.selected = nil
Layout.showTop = true
Layout.extended = false

--===========================================================================
-- базовые утилиты
--===========================================================================
local function InCombat() return InCombatLockdown and InCombatLockdown() and true or false end
local function Round(v) return math.floor((v or 0) + 0.5) end
local function Clamp(v, lo, hi)
    if lo and v < lo then v = lo end
    if hi and v > hi then v = hi end
    return v
end
local function UIScale()
    local s = UIParent and UIParent.GetEffectiveScale and UIParent:GetEffectiveScale()
    return (s and s > 0) and s or 1
end
local function Num(v)
    if v == nil or type(v) ~= "number" then return nil end
    return v
end
-- Размеры экрана в физических пикселях
local function ScreenWH()
    local sw = GetScreenWidth and GetScreenWidth()
    local sh = GetScreenHeight and GetScreenHeight()
    if not sw or not sh then
        local ui = UIScale()
        sw = ((UIParent and UIParent.GetWidth and UIParent:GetWidth()) or 1024) * ui
        sh = ((UIParent and UIParent.GetHeight and UIParent:GetHeight()) or 768) * ui
    end
    return sw, sh
end
-- Центр фрейма в физических пикселях
local function FrameScreenCenter(f)
    if not f or not f.GetCenter then return nil end
    local cx, cy = f:GetCenter()
    if not cx or not cy then return nil end
    local ew = (f.GetEffectiveScale and f:GetEffectiveScale()) or 1
    if ew <= 0 then ew = 1 end
    return cx * ew, cy * ew, ew
end
-- Размер фрейма на экране в пикселях
local function FrameScreenSize(f)
    local ew = (f and f.GetEffectiveScale and f:GetEffectiveScale()) or 1
    if ew <= 0 then ew = 1 end
    local w = (f and f.GetWidth and f:GetWidth()) or 10
    local h = (f and f.GetHeight and f:GetHeight()) or 10
    return w * ew, h * ew, ew
end

local function Tip(owner, lines)
    if not GameTooltip then return end
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    for i, l in ipairs(lines) do
        if i == 1 then GameTooltip:AddLine(l, ACC2[1], ACC2[2], ACC2[3])
        else GameTooltip:AddLine(l, 0.86, 0.90, 0.92, true) end
    end
    GameTooltip:Show()
end
local function HideTip() if GameTooltip then GameTooltip:Hide() end end

local function Skin(frame, bg, edge, edgeA, edgeSize)
    if not frame then return end
    bg = bg or WELL_BG
    edge = edge or HAIR
    Theme.ApplyBackdrop(frame, bg[1], bg[2], bg[3], bg[4] or 0.96,
        edge[1], edge[2], edge[3], edgeA or 0.18, edgeSize or 1)
end

local function Label(parent, text, size, color, weight)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    Theme.ApplyFont(fs, weight or "regular", size or 10.5)
    local c = color or { 0.93, 0.96, 0.96, 1 }
    fs:SetTextColor(c[1], c[2], c[3], c[4] or 1)
    fs:SetText(text or "")
    return fs
end

local function AccentOf()
    local th = MDU.GetSuiteTheme and MDU.GetSuiteTheme()
    return th and th.accent or ACC
end

--===========================================================================
-- РЕЕСТР ЭЛЕМЕНТОВ
--===========================================================================
function Layout.Register(def)
    if type(def) ~= "table" or type(def.id) ~= "string" or def.id == "" then return nil end
    local e = ById[def.id]
    if e then
        for k, v in pairs(def) do e[k] = v end
        return e
    end
    order = order + 1
    e = def
    e._order = order
    e.canScale = (def.canScale ~= false)
    e.minScale = def.minScale or 0.6
    e.maxScale = def.maxScale or 1.8
    ById[e.id] = e
    Elements[#Elements + 1] = e
    return e
end

function Layout.Get(id) return ById[id] end
function Layout.GetAll() return Elements end

function Layout.ResolveFrame(e)
    if not e then return nil end
    if type(e.getFrame) == "function" then
        local ok, f = pcall(e.getFrame)
        if ok and f and f.GetWidth then return f end
    end
    if e.frame and e.frame.GetWidth then return e.frame end
    if e.frameName then
        local f = _G[e.frameName]
        if f and f.GetWidth then return f end
    end
    if e.frameName1 and e.frameName2 then
        local a, b = _G[e.frameName1], _G[e.frameName2]
        return (a and a.GetWidth) and a or ((b and b.GetWidth) and b or nil)
    end
    return nil
end

function Layout.GetAnchor(e)
    local f = Layout.ResolveFrame(e)
    if not f or not f.GetPoint then return nil end
    local point, _, relPoint, x, y = f:GetPoint(1)
    if type(point) ~= "string" then return nil end
    return { point = point, relativePoint = relPoint or point, x = Num(x) or 0, y = Num(y) or 0 }
end

function Layout.SaveEntry(e)
    if not e then return false end
    local a = Layout.GetAnchor(e)
    if not a then return false end
    if type(e.onSave) == "function" then
        local ok, res = pcall(e.onSave, a)
        return (ok and res) and true or false
    end
    return false
end

function Layout.IsLocked(e)
    if not e then return true end
    if type(e.isLocked) == "function" then
        local ok, v = pcall(e.isLocked)
        if ok and v ~= nil then return v == true end
    end
    return e.locked == true
end

function Layout.SetLocked(e, locked)
    if not e then return end
    e.locked = locked and true or false
    if type(e.onLock) == "function" then pcall(e.onLock, e.locked) end
    Layout.RefreshRow(e.id)
end

function Layout.ResetEntry(e)
    if not e or type(e.onReset) ~= "function" then return false end
    if InCombat() then return false end
    local ok = pcall(e.onReset)
    return ok
end

--===========================================================================
-- РЕГИСТРАЦИЯ: все подвижные панели сборки
--===========================================================================
local function mbfCfg(key)
    local db = _G.MyBuffsForeverDB
    return db and db.panels and db.panels[key] or nil
end

local function mbfRefresh()
    if _G.MyBuffsForeverAPI and _G.MyBuffsForeverAPI.RefreshAll then
        pcall(_G.MyBuffsForeverAPI.RefreshAll)
    elseif _G.MyBuffsForever and _G.MyBuffsForever.Fire then
        pcall(_G.MyBuffsForever.Fire, _G.MyBuffsForever, "REFRESH_ALL")
    end
end

local function mdmfDB() return _G.MyDruidMacroForeverDB end

local function mdnfSettings()
    local db = _G.MyDeathNoteForeverDB
    return db and db.settings or nil
end

local function isPanelLocked(key)
    local c = mbfCfg(key)
    return c and (c.locked == true) or false
end

local function setPanelLocked(key, locked)
    local c = mbfCfg(key)
    if c then c.locked = locked end
    mbfRefresh()
end

local function savePanel(key, a)
    local c = mbfCfg(key)
    if c then
        c.point, c.relativePoint = a.point, a.relativePoint
        c.x, c.y = Round(a.x), Round(a.y)
    end
    mbfRefresh()
    return true
end

local function resetPanel(key)
    local c = mbfCfg(key)
    if c then c.point, c.relativePoint, c.x, c.y = nil, nil, nil, nil end
    if _G.MyBuffsForeverAPI and _G.MyBuffsForeverAPI.ResetPositions then
        pcall(_G.MyBuffsForeverAPI.ResetPositions)
    end
    mbfRefresh()
end

local function RegisterBuffs()
    for _, d in ipairs({
        { key = "playerBuffs",   label = "Баффы игрока",   cn = "баффы" },
        { key = "playerDebuffs", label = "Дебаффы игрока", cn = "дебаффы" },
        { key = "targetBuffs",   label = "Баффы цели",     cn = "баффы цели" },
        { key = "targetDebuffs", label = "Дебаффы цели",   cn = "дебаффы цели" },
    }) do
        local f = _G["MyBuffsForever_" .. d.key]
        if f then
            Layout.Register({
                id = "mbf:" .. d.key, addon = "MyBuffsForever", short = "Buffs",
                label = d.label, kind = "aura", frame = f,
                canScale = true, minScale = 0.75, maxScale = 1.6,
                onScale = function(sc)
                    local cfg = mbfCfg(d.key)
                    if cfg then cfg.scale = sc end
                    mbfRefresh()
                end,
                isLocked = function() return isPanelLocked(d.key) end,
                onLock = function(l) setPanelLocked(d.key, l) end,
                onSave = function(a) return savePanel(d.key, a) end,
                onReset = function() resetPanel(d.key) end,
            })
        end
    end
    for _, d in ipairs({
        { key = "bagsPoint",  name = "MyBuffsForeverBagsHolder",  label = "Сумки",          id = "mbf:bags" },
        { key = "microPoint", name = "MyBuffsForeverMicroHolder", label = "Системное меню", id = "mbf:micro" },
        { key = "xpPoint",    name = "MyBuffsForeverXPBar",       label = "Полоса опыта",   id = "mbf:xp" },
    }) do
        local f = _G[d.name]
        if f then
            Layout.Register({
                id = d.id, addon = "MyBuffsForever", short = "Buffs",
                label = d.label, kind = "bar", frame = f, canScale = false,
                isLocked = function()
                    local db = _G.MyBuffsForeverDB
                    return db and db.extraBars and (db.extraBars.locked == true) or false
                end,
                onLock = function(l)
                    local db = _G.MyBuffsForeverDB
                    if not (db and db.extraBars) then return end
                    if _G.MyBuffsForeverAPI and _G.MyBuffsForeverAPI.SetExtraBarsLocked then
                        pcall(_G.MyBuffsForeverAPI.SetExtraBarsLocked, l)
                    else
                        db.extraBars.locked = l
                    end
                end,
                onSave = function(a)
                    local db = _G.MyBuffsForeverDB
                    if db and db.extraBars then
                        db.extraBars[d.key] = { a.point, "UIParent", a.relativePoint, Round(a.x), Round(a.y) }
                    end
                    mbfRefresh()
                    return true
                end,
                onReset = function()
                    if _G.MyBuffsForeverAPI and _G.MyBuffsForeverAPI.ResetExtraBarsPos then
                        pcall(_G.MyBuffsForeverAPI.ResetExtraBarsPos)
                    end
                    mbfRefresh()
                end,
            })
        end
    end
end

local function RegisterMacro()
    if _G.LookDruWarBar then
        Layout.Register({
            id = "mdmf:bar", addon = "MyDruidMacroForever", short = "Macro",
            label = "Боевая панель", kind = "bar", frame = _G.LookDruWarBar,
            canScale = true, minScale = 0.7, maxScale = 1.4,
            isLocked = function()
                local db = mdmfDB()
                return db and (db.locked == true) or false
            end,
            onLock = function(l)
                local db = mdmfDB()
                if db then db.locked = l end
            end,
            onSave = function(a)
                local db = mdmfDB()
                local f2 = _G.LookDruWarBar
                if db and f2 then
                    local bottom = (f2.GetBottom and f2:GetBottom()) or 34
                    local cx, cy = f2:GetCenter()
                    local ux, uy = UIParent:GetCenter()
                    local dx = Round((cx or ux or 0) - (ux or 0))
                    db.point = { "BOTTOM", "UIParent", "BOTTOM", dx, Round(bottom) }
                    if f2.ClearAllPoints and not InCombat() then
                        f2:ClearAllPoints()
                        f2:SetPoint("BOTTOM", UIParent, "BOTTOM", dx, Round(bottom))
                    end
                end
                return true
            end,
            onReset = function()
                local db = mdmfDB()
                if db then db.point = { "BOTTOM", "UIParent", "BOTTOM", 0, 34 } end
                local f = _G.LookDruWarBar
                if f then
                    f:ClearAllPoints()
                    f:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 34)
                end
            end,
        })
    end
    for _, uf in ipairs({
        { name = "LookDruWarPlayerUF", id = "mdmf:ufPlayer", label = "Рамка игрока",
          field = "playerUFPoint", dx = -445, dy = -80, short = "панель игрока" },
        { name = "LookDruWarTargetUF", id = "mdmf:ufTarget", label = "Рамка цели",
          field = "targetUFPoint", dx = 445, dy = -80, short = "панель цели" },
    }) do
        local f = _G[uf.name]
        if f then
            Layout.Register({
                id = uf.id, addon = "MyDruidMacroForever", short = "Macro",
                label = uf.label, kind = "unit", frame = f,
                canScale = true, minScale = 0.75, maxScale = 1.45,
                isLocked = function()
                    local db = mdmfDB()
                    return db and (db.ufLocked == true) or false
                end,
                onLock = function(l)
                    local db = mdmfDB()
                    if db then db.ufLocked = l end
                    if _G.MyDruidMacroForeverAPI and _G.MyDruidMacroForeverAPI.SetUFLocked then
                        pcall(_G.MyDruidMacroForeverAPI.SetUFLocked, l)
                    end
                end,
                onSave = function(a)
                    local db = mdmfDB()
                    if db then
                        db[uf.field] = { "CENTER", "UIParent", "CENTER", Round(a.x), Round(a.y) }
                    end
                    return true
                end,
                onReset = function()
                    local db = mdmfDB()
                    if db then db[uf.field] = { "CENTER", "UIParent", "CENTER", uf.dx, uf.dy } end
                    if f.ClearAllPoints then
                        f:ClearAllPoints()
                        f:SetPoint("CENTER", UIParent, "CENTER", uf.dx, uf.dy)
                    end
                end,
            })
        end
    end
end

local function RegisterQuest()
    local f = _G.MyDruidQuestForeverTracker
    if not f then return end
    Layout.Register({
        id = "mdq:tracker", addon = "MyDruidQuestForever", short = "Quest",
        label = "Трекер заданий", kind = "tracker", frame = f,
        canScale = true, minScale = 0.7, maxScale = 1.5,
        isLocked = function()
            local db = _G.MyDruidQuestForeverDB
            return db and (db.locked == true) or false
        end,
        onLock = function(l)
            local db = _G.MyDruidQuestForeverDB
            if db then db.locked = l end
            if _G.MyDruidQuestForeverAPI and _G.MyDruidQuestForeverAPI.Refresh then
                pcall(_G.MyDruidQuestForeverAPI.Refresh)
            end
        end,
        onSave = function(a)
            local db = _G.MyDruidQuestForeverDB
            if db then
                db.point = { a.point, "UIParent", a.relativePoint, Round(a.x), Round(a.y) }
                db._userMoved = true
            end
            if _G.MyDruidQuestForeverAPI and _G.MyDruidQuestForeverAPI.Refresh then
                pcall(_G.MyDruidQuestForeverAPI.Refresh)
            end
            return true
        end,
        onReset = function()
            local db = _G.MyDruidQuestForeverDB
            if db then
                db.point = { "TOPRIGHT", "Minimap", "BOTTOMRIGHT", 0, -28 }
                db._userMoved = false
            end
            if f.ClearAllPoints and _G.Minimap then
                f:ClearAllPoints()
                f:SetPoint("TOPRIGHT", _G.Minimap, "BOTTOMRIGHT", 0, -28)
            end
            if _G.MyDruidQuestForeverAPI and _G.MyDruidQuestForeverAPI.Refresh then
                pcall(_G.MyDruidQuestForeverAPI.Refresh)
            end
        end,
    })
end

local function RegisterText()
    for _, d in ipairs({
        { name = "MyDruidBattleTextIncoming", key = "inPoint",  label = "Текст: входящий",  id = "mdbt:in" },
        { name = "MyDruidBattleTextOutgoing", key = "outPoint", label = "Текст: исходящий", id = "mdbt:out" },
    }) do
        local f = _G[d.name]
        if f then
            Layout.Register({
                id = d.id, addon = "MyDruidBattleTextForever", short = "Text",
                label = d.label, kind = "text", frame = f,
                canScale = true, minScale = 0.7, maxScale = 1.6,
                isLocked = function()
                    local db = _G.MyDruidBattleTextForeverDB
                    return db and (db.locked == true) or false
                end,
                onLock = function(l)
                    local db = _G.MyDruidBattleTextForeverDB
                    if db then db.locked = l end
                    if _G.MyDruidBattleTextForeverAPI and _G.MyDruidBattleTextForeverAPI.RefreshLanes then
                        pcall(_G.MyDruidBattleTextForeverAPI.RefreshLanes)
                    end
                end,
                onSave = function(a)
                    local db = _G.MyDruidBattleTextForeverDB
                    if db then
                        db[d.key] = { a.point, "UIParent", a.relativePoint, Round(a.x), Round(a.y) }
                    end
                    if _G.MyDruidBattleTextForeverAPI and _G.MyDruidBattleTextForeverAPI.RefreshLanes then
                        pcall(_G.MyDruidBattleTextForeverAPI.RefreshLanes)
                    end
                    return true
                end,
                onReset = function()
                    if _G.MyDruidBattleTextForeverAPI and _G.MyDruidBattleTextForeverAPI.ResetPositions then
                        pcall(_G.MyDruidBattleTextForeverAPI.ResetPositions)
                    end
                end,
            })
        end
    end
end

local function RegisterMap()
    local f = _G.Minimap
    if not f then return end
    Layout.Register({
        id = "mdmap:minimap", addon = "MyDruidMapForever", short = "Map",
        label = "Миникарта", kind = "minimap", frame = f,
        canScale = true, minScale = 0.8, maxScale = 1.3,
        noCombatDrag = true,
        isLocked = function()
            local db = _G.MyDruidMapForeverDB
            return db and (db.locked == true) or false
        end,
        onLock = function(l)
            local db = _G.MyDruidMapForeverDB
            if db then db.locked = l end
            if _G.MyDruidMapForeverAPI and _G.MyDruidMapForeverAPI.SetLocked then
                pcall(_G.MyDruidMapForeverAPI.SetLocked, l)
            end
        end,
        onSave = function(a)
            local db = _G.MyDruidMapForeverDB
            if db then db.point = { a.point, "UIParent", a.relativePoint, Round(a.x), Round(a.y) } end
            -- сразу переставляем миникарту: иначе до вызова RefreshMap она остаётся на месте
            local mm = _G.Minimap
            if mm and mm.ClearAllPoints and mm.SetPoint and not InCombat() then
                mm:ClearAllPoints()
                mm:SetPoint(a.point, UIParent, a.relativePoint, Round(a.x), Round(a.y))
            end
            if _G.MyDruidMapForeverAPI and _G.MyDruidMapForeverAPI.RefreshMap then
                pcall(_G.MyDruidMapForeverAPI.RefreshMap)
            end
            return true
        end,
        onReset = function()
            if _G.MyDruidMapForeverAPI and _G.MyDruidMapForeverAPI.ResetPosition then
                pcall(_G.MyDruidMapForeverAPI.ResetPosition)
            end
        end,
    })
end

local function RegisterChat()
    local f = _G.ChatFrame1
    if not f then return end
    Layout.Register({
        id = "mdc:chat", addon = "MyDruidChatForever", short = "Chat",
        label = "Окно чата", kind = "chat", frame = f, canScale = false,
        noCombatDrag = true,
        isLocked = function()
            local db = _G.MyDruidChatForeverDB
            return db and (db.locked == true) or false
        end,
        onLock = function(l)
            local db = _G.MyDruidChatForeverDB
            if db then db.locked = l end
            if _G.MyDruidChatForeverAPI and _G.MyDruidChatForeverAPI.Refresh then
                pcall(_G.MyDruidChatForeverAPI.Refresh)
            end
        end,
        onSave = function(a)
            local db = _G.MyDruidChatForeverDB
            if db then
                db.chatPoint = { a.point, "UIParent", a.relativePoint, Round(a.x), Round(a.y) }
            end
            return true
        end,
        onReset = function()
            local db = _G.MyDruidChatForeverDB
            if db then db.chatPoint = nil; db.chatSize = nil end
            local cf = _G.ChatFrame1
            if cf and cf.ClearAllPoints and not InCombat() then
                cf:ClearAllPoints()
                cf:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 32, 32)
            end
            if _G.MyDruidChatForeverAPI and _G.MyDruidChatForeverAPI.Refresh then
                pcall(_G.MyDruidChatForeverAPI.Refresh)
            end
        end,
    })
end

local function RegisterDeathNote()
    local rf = _G.MyDeathNoteForeverRadarFrame
    if rf then
        Layout.Register({
            id = "mdnf:radar", addon = "MyDeathNoteForever", short = "DeathNote",
            label = "Радар угроз", kind = "radar", frame = rf,
            canScale = true, minScale = 0.75, maxScale = 1.45,
            isLocked = function()
                local s = mdnfSettings()
                return s and (s.radarLocked == true) or false
            end,
            onLock = function(l)
                local s = mdnfSettings()
                if s then s.radarLocked = l end
            end,
            onSave = function(a)
                local s = mdnfSettings()
                if s then s.radarPoint = { a.point, "UIParent", a.relativePoint, Round(a.x), Round(a.y) } end
                return true
            end,
            onReset = function()
                local s = mdnfSettings()
                if s then s.radarPoint = nil end
                if rf.ClearAllPoints and not InCombat() then
                    rf:ClearAllPoints()
                    rf:SetPoint("CENTER", UIParent, "CENTER", -320, 120)
                end
            end,
        })
    end
    local mf = _G.MyDeathNoteForeverFrame
    if mf then
        Layout.Register({
            id = "mdnf:main", addon = "MyDeathNoteForever", short = "DeathNote",
            label = "Книга врагов", kind = "window", frame = mf,
            canScale = true, minScale = 0.7, maxScale = 1.3,
            isLocked = function() return false end,
            onSave = function(a)
                local s = mdnfSettings()
                if s then s.point = { a.point, "UIParent", a.relativePoint, Round(a.x), Round(a.y) } end
                return true
            end,
            onReset = function()
                local s = mdnfSettings()
                if s then s.point = { "CENTER", "UIParent", "CENTER", 0, 20 } end
                if mf.ClearAllPoints and not InCombat() then
                    mf:ClearAllPoints()
                    mf:SetPoint("CENTER", UIParent, "CENTER", 0, 20)
                end
            end,
        })
    end
end

function Layout.SyncRegistered()
    RegisterBuffs()
    RegisterMacro()
    RegisterQuest()
    RegisterText()
    RegisterMap()
    RegisterChat()
    RegisterDeathNote()
end

--===========================================================================
-- Оверлеи-рамки
--===========================================================================
-- Некоторые фреймы защищены (Blizzard-юниты, чат) — их нельзя трогать в бою.
local function isProtected(e)
    if e and e.noCombatDrag then return true end
    return false
end

local function elVisible(e)
    local f = Layout.ResolveFrame(e)
    if not f or not f.IsShown or not f:IsShown() then return false end
    if Layout.filter == "free" and Layout.IsLocked(e) then return false end
    if Layout.filter == "locked" and not Layout.IsLocked(e) then return false end
    return true
end

local function CreateOverlay(e)
    local ov = CreateFrame("Frame", nil, UIParent, BDT)
    ov:SetFrameStrata("HIGH")
    Theme.ApplyBackdrop(ov, 0, 0, 0, 0, OKC[1], OKC[2], OKC[3], 0.9, 1)
    ov:EnableMouse(true)
    ov:SetMovable(true)
    ov:RegisterForDrag("LeftButton")

    ov:SetScript("OnDragStart", function(self)
        if InCombat() then return end
        if Layout.IsLocked(e) or isProtected(e) then return end
        local f = Layout.ResolveFrame(e)
        if not f then return end
        self._f = f
        local sx, sy = GetCursorPosition()
        local cx, cy = FrameScreenCenter(f)
        self._gx = (cx or sx or 0) - (sx or 0)
        self._gy = (cy or sy or 0) - (sy or 0)
        self._drag = true
        Layout.selected = e.id
    end)
    ov:SetScript("OnDragStop", function(self)
        if not self._drag then return end
        self._drag = false
        Layout.SaveEntry(e)
        Layout.RefreshRow(e.id)
        self._f = nil
    end)
    ov:SetScript("OnMouseUp", function(self)
        if self._drag then
            self._drag = false
            Layout.SaveEntry(e)
            Layout.RefreshRow(e.id)
            self._f = nil
        end
    end)
    ov:SetScript("OnMouseDown", function()
        Layout.selected = e.id
        Layout.RefreshRows()
    end)
    ov:SetScript("OnUpdate", function(self)
        if not self._drag or not self._f then return end
        local f = self._f
        local sx, sy = GetCursorPosition()
        if not sx or not sy then return end
        local sw, sh = ScreenWH()
        local w, h, ew = FrameScreenSize(f)
        local cx = sx + (self._gx or 0)
        local cy = sy + (self._gy or 0)
        if Layout.snap then
            -- шаг сетки тоже в пикселях экрана
            cx, cy = Round(cx / 8) * 8, Round(cy / 8) * 8
        end
        local halfW, halfH = w * 0.5, h * 0.5
        cx = Clamp(cx, math.min(halfW, sw - halfW), math.max(sw - halfW, halfW))
        cy = Clamp(cy, math.min(halfH, sh - halfH), math.max(sh - halfH, halfH))
        -- смещение от центра UIParent, переведённое в локальные единицы фрейма
        local ocx = (cx - sw * 0.5) / ew
        local ocy = (cy - sh * 0.5) / ew
        pcall(f.ClearAllPoints, f)
        pcall(f.SetPoint, f, "CENTER", UIParent, "CENTER", Round(ocx), Round(ocy))
    end)

    -- уголок изменения размера
    local grip = CreateFrame("Button", nil, ov)
    grip:SetSize(20, 20)
    grip:SetPoint("BOTTOMRIGHT", ov, "BOTTOMRIGHT", 10, -10)
    local gTex = grip:CreateTexture(nil, "ARTWORK")
    gTex:SetAllPoints()
    gTex:SetTexture(MDU.MEDIA.resize or TEX_WHITE)
    gTex:SetVertexColor(ACC[1], ACC[2], ACC[3], 0.95)
    grip:SetScript("OnMouseDown", function()
        local f = Layout.ResolveFrame(e)
        if not f or not e.canScale or InCombat() then return end
        ov._sf = f
        ov._s0 = Num(f.GetScale and f:GetScale()) or 1
        ov._w0 = (f:GetWidth() or 1) * ov._s0      -- ширина на экране до ресайза
        -- масштаб родителя: ширину на экране = GetWidth() * scale * parentScale
        local par = f.GetParent and f:GetParent()
        ov._sw0 = (par and par.GetEffectiveScale and par:GetEffectiveScale()) or UIScale()
        local sx = GetCursorPosition()
        ov._x0 = sx or 0
        ov._sizing = true
    end)
    grip:SetScript("OnMouseUp", function()
        if ov._sizing then
            ov._sizing = false
            if e.onScale and ov._cur then pcall(e.onScale, ov._cur) end
            Layout.SaveEntry(e)
        end
    end)
    grip:SetScript("OnUpdate", function()
        if not ov._sizing or not ov._sf then return end
        local f = ov._sf
        local sx = GetCursorPosition()
        if not sx then return end
        local dx = sx - (ov._x0 or 0)                 -- в пикселях экрана
        local wantW = math.max(24, (ov._w0 or 24) + dx)  -- желаемая ширина на экране
        local base = ((f.GetWidth and f:GetWidth()) or 1)
        if base <= 0 then return end
        local parScale = ov._sw0 or UIScale()
        if parScale <= 0 then parScale = 1 end
        local ns = wantW / (base * parScale)
        ns = Clamp(ns, e.minScale or 0.6, e.maxScale or 1.8)
        ov._cur = ns
        if f.SetScale then pcall(f.SetScale, f, ns) end
        if e.onScale then pcall(e.onScale, ns) end
    end)
    grip:Hide()
    grip:SetScript("OnEnter", function(self) Tip(self, { "Размер", "Тяните уголок вправо/влево" }) end)
    grip:SetScript("OnLeave", HideTip)
    ov._grip = grip

    -- круг фиксации
    local lock = CreateFrame("Button", nil, ov)
    lock:SetSize(18, 18)
    lock:SetPoint("TOPLEFT", ov, "TOPLEFT", -9, 9)
    local lbg = lock:CreateTexture(nil, "BACKGROUND")
    lbg:SetAllPoints()
    lbg:SetTexture(TEX_WHITE)
    lbg:SetVertexColor(0.02, 0.03, 0.035, 0.96)
    local lic = lock:CreateTexture(nil, "ARTWORK")
    lic:SetPoint("TOPLEFT", 4, -4)
    lic:SetPoint("BOTTOMRIGHT", -4, 4)
    lic:SetTexture(TEX_WHITE)
    ov._lic = lic
    lock:SetScript("OnClick", function()
        Layout.SetLocked(e, not Layout.IsLocked(e))
        Layout.RefreshRows()
    end)
    lock:SetScript("OnEnter", function(self)
        Tip(self, { Layout.IsLocked(e) and "Элемент закреплён" or "Элемент свободен",
                    "Нажмите, чтобы переключить фиксацию" })
    end)
    lock:SetScript("OnLeave", HideTip)
    ov._lock = lock

    local tag = ov:CreateFontString(nil, "OVERLAY")
    Theme.ApplyFont(tag, "bold", 9.5)
    tag:SetPoint("BOTTOMLEFT", ov, "TOPLEFT", 2, 4)
    ov._tag = tag

    local meta = ov:CreateFontString(nil, "OVERLAY")
    Theme.ApplyFont(meta, "regular", 9)
    meta:SetPoint("BOTTOMRIGHT", ov, "BOTTOMRIGHT", 0, 4)
    ov._meta = meta

    Overlays[e.id] = ov
    return ov
end

local function PaintOverlay(e)
    local ov = Overlays[e.id] or CreateOverlay(e)
    local f = Layout.ResolveFrame(e)
    if not f or not Layout.active or not elVisible(e) then
        ov:Hide()
        return
    end

    local ui = UIScale()
    local scx, scy, ew = FrameScreenCenter(f)
    if not scx then ov:Hide() return end
    local sw, sh = ScreenWH()
    local w, h = FrameScreenSize(f)
    -- оверлей живёт в координатах UIParent (его скейл = ui)
    -- Перестановка якорей — самая дорогая часть: 10 раз в секунду на каждый
    -- элемент это заметная работа. Двигаем только при реальном смещении.
    local newW = math.max(16, w / ui)
    local newH = math.max(16, h / ui)
    local newX = (scx - sw * 0.5) / ui
    local newY = (scy - sh * 0.5) / ui
    if ov._gw ~= newW or ov._gh ~= newH then
        ov._gw, ov._gh = newW, newH
        ov:SetSize(newW, newH)
    end
    if ov._gx ~= newX or ov._gy ~= newY then
        ov._gx, ov._gy = newX, newY
        ov:ClearAllPoints()
        ov:SetPoint("CENTER", UIParent, "CENTER", newX, newY)
    end
    if not ov:IsShown() then ov:Show() end

    local locked = Layout.IsLocked(e)
    local sel = (Layout.selected == e.id)
    if locked then
        ov:SetBackdropBorderColor(LKC[1], LKC[2], LKC[3], sel and 1 or 0.7)
        ov._tag:SetTextColor(LKC[1], LKC[2], LKC[3], 1)
        ov._lic:SetVertexColor(LKC[1], LKC[2], LKC[3], 1)
    else
        ov:SetBackdropBorderColor(OKC[1], OKC[2], OKC[3], sel and 1 or 0.9)
        ov._tag:SetTextColor(OKC[1], OKC[2], OKC[3], 1)
        ov._lic:SetVertexColor(OKC[1], OKC[2], OKC[3], 1)
    end
    if sel then
        local a = 0.72 + 0.28 * math.abs(math.sin((GetTime and GetTime() or 0) * 3))
        ov:SetBackdropBorderColor((locked and LKC or OKC)[1], (locked and LKC or OKC)[2], (locked and LKC or OKC)[3], a)
    end

    local wKey = Round((f.GetWidth and f:GetWidth() or 0) * 4) .. "x" .. Round((f.GetHeight and f:GetHeight() or 0) * 4)
    local scKey = Round((Num(f.GetScale and f:GetScale()) or 1) * 100)
    local key = wKey .. "@" .. scKey .. (locked and "L" or "F") .. (sel and "S" or "")
    if ov._key ~= key then
        ov._key = key
        ov._tag:SetText(e.label or e.id)
        ov._meta:SetText(string.format("%d×%d · %d%%", Round(f:GetWidth() or 0), Round(f:GetHeight() or 0), scKey))
        local acc = AccentOf()
        ov._meta:SetTextColor(acc[1], acc[2], acc[3], 0.9)
    end

    if locked then
        if ov._mouseOn ~= false then ov._mouseOn = false; if ov.EnableMouse then pcall(ov.EnableMouse, ov, false) end end
        if ov._gripShown ~= false then ov._gripShown = false; ov._grip:Hide() end
    else
        if ov._mouseOn ~= true then ov._mouseOn = true; if ov.EnableMouse then pcall(ov.EnableMouse, ov, true) end end
        local wantGrip = e.canScale and true or false
        if ov._gripShown ~= wantGrip then ov._gripShown = wantGrip; if wantGrip then ov._grip:Show() else ov._grip:Hide() end end
    end
end

local ticker
local lastCount = 0
local function TickerOnUpdate(_, el)
    local self = ticker
    self.t = (self.t or 0) + el
    self.sync = (self.sync or 0) + el
    if self.sync >= 1.0 then
        self.sync = 0
        Layout.SyncRegistered()
        if #Elements ~= lastCount then
            lastCount = #Elements
            if Layout.active and win then
                Layout.RebuildList()
            end
        end
    end
    -- Позиции панелей руками не двигаются чаще, чем раз в 0.2 c, а каждое
    -- PaintOverlay переставляет якоря. 5 Гц вместо 10 достаточно, чтобы
    -- перетаскивание оставалось плавным (драг идёт своим OnUpdate).
    if self.t >= 0.20 then
        self.t = 0
        for i = 1, #Elements do PaintOverlay(Elements[i]) end
        if Layout.coords then Layout.UpdateCoords() end
    end
end

local function StartTicker()
    if not ticker then
        ticker = CreateFrame("Frame")
        ticker:SetScript("OnUpdate", TickerOnUpdate)
    end
    ticker.t = 0
    ticker:Show()
end

local function StopTicker()
    if ticker then ticker:Hide() end
end

function Layout.RefreshOverlays()
    Layout.SyncRegistered()
    for _, e in ipairs(Elements) do PaintOverlay(e) end
end

--===========================================================================
-- Сетка, затемнение, координаты
--===========================================================================
local gridFrame
local function BuildGrid()
    if gridFrame then
        gridFrame:Show()
        return
    end
    gridFrame = CreateFrame("Frame", nil, UIParent)
    gridFrame:SetFrameStrata("BACKGROUND")
    gridFrame:SetAllPoints(UIParent)
    local w = (UIParent.GetWidth and UIParent:GetWidth()) or 1920
    local h = (UIParent.GetHeight and UIParent:GetHeight()) or 1080
    local step = 32
    local i = 0
    while i * step <= w do
        local x = i * step
        local ln = gridFrame:CreateTexture(nil, "BACKGROUND")
        ln:SetTexture(TEX_WHITE)
        ln:SetSize(1, h)
        ln:SetPoint("TOPLEFT", x, 0)
        local a = (x % 128 == 0) and 0.10 or 0.045
        ln:SetVertexColor(ACC[1], ACC[2], ACC[3], a)
        i = i + 1
    end
    i = 0
    while i * step <= h do
        local y = -i * step
        local ln = gridFrame:CreateTexture(nil, "BACKGROUND")
        ln:SetTexture(TEX_WHITE)
        ln:SetSize(w, 1)
        ln:SetPoint("TOPLEFT", 0, y)
        local a = (math.abs(i * step) % 128 == 0) and 0.10 or 0.045
        ln:SetVertexColor(ACC[1], ACC[2], ACC[3], a)
        i = i + 1
    end
    -- центр экрана
    local cx = gridFrame:CreateTexture(nil, "BACKGROUND")
    cx:SetTexture(TEX_WHITE)
    cx:SetSize(1, h)
    cx:SetPoint("CENTER", 0, 0)
    cx:SetVertexColor(ACC2[1], ACC2[2], ACC2[3], 0.28)
    local cy = gridFrame:CreateTexture(nil, "BACKGROUND")
    cy:SetTexture(TEX_WHITE)
    cy:SetSize(w, 1)
    cy:SetPoint("CENTER", 0, 0)
    cy:SetVertexColor(ACC2[1], ACC2[2], ACC2[3], 0.28)

    gridFrame:SetScript("OnUpdate", function(self, el)
        self.t = (self.t or 0) + el
        if self.t < 0.4 then return end
        self.t = 0
        local uw = (UIParent.GetWidth and UIParent:GetWidth()) or 1920
        local uh = (UIParent.GetHeight and UIParent:GetHeight()) or 1080
        if math.abs(uw - (self._w or 0)) > 1 or math.abs(uh - (self._h or 0)) > 1 then
            self:Hide()
            gridFrame = nil
            self:SetScript("OnUpdate", nil)
        end
    end)
    gridFrame._w, gridFrame._h = w, h
end

local dimFrame
local function SetDim(on)
    if on and not dimFrame then
        dimFrame = CreateFrame("Frame", nil, UIParent)
        dimFrame:SetFrameStrata("BACKGROUND")
        dimFrame:SetAllPoints(UIParent)
        local bg = dimFrame:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints()
        bg:SetTexture(TEX_WHITE)
        bg:SetVertexColor(0.005, 0.012, 0.016, 0.55)
    end
    if dimFrame then
        if on then dimFrame:Show() else dimFrame:Hide() end
    end
end

local coordChip
local function BuildCoords()
    if coordChip then return coordChip end
    coordChip = CreateFrame("Frame", nil, win or UIParent, BDT)
    coordChip:SetSize(228, 22)
    Skin(coordChip, CHROME_BG, ACC, 0.55, 1)
    local fs = Label(coordChip, "", 9.5, ACC2, "bold")
    fs:SetPoint("CENTER")
    coordChip.fs = fs
    coordChip:Hide()
    return coordChip
end

function Layout.UpdateCoords()
    if not Layout.coords then
        if coordChip then coordChip:Hide() end
        return
    end
    local chip = BuildCoords()
    if win then
        chip:ClearAllPoints()
        chip:SetPoint("BOTTOM", win, "TOP", 0, 8)
    end
    local ui = UIScale()
    local sx, sy = GetCursorPosition()
    local x, y = (sx or 0) / ui, (sy or 0) / ui
    local uw = (UIParent.GetWidth and UIParent:GetWidth()) or 0
    local uh = (UIParent.GetHeight and UIParent:GetHeight()) or 0
    chip.fs:SetText(string.format("X %d  Y %d   ·   %d×%d", Round(x), Round(y), Round(uw), Round(uh)))
    chip:Show()
end

--===========================================================================
-- Верхние плитки
--===========================================================================
local tiles = {}

local function GlyphGrid(f)
    for i = 0, 1 do
        for j = 0, 1 do
            local t = f:CreateTexture(nil, "ARTWORK")
            t:SetSize(4, 4)
            t:SetPoint("CENTER", f, "CENTER", (i == 0) and -3 or 3, (j == 0) and 3 or -3)
            t:SetTexture(TEX_WHITE)
            t:SetVertexColor(ACC2[1], ACC2[2], ACC2[3], 0.95)
        end
    end
end

local function GlyphSnap(f)
    local base = f:CreateTexture(nil, "ARTWORK")
    base:SetSize(10, 1)
    base:SetPoint("CENTER", 0, -4)
    base:SetTexture(TEX_WHITE)
    base:SetVertexColor(ACC2[1], ACC2[2], ACC2[3], 0.95)
    for i = 0, 2 do
        local v = f:CreateTexture(nil, "ARTWORK")
        v:SetSize(1, (i == 1) and 10 or 6)
        v:SetPoint("BOTTOM", base, "BOTTOM", (i - 1) * 4, 0)
        v:SetTexture(TEX_WHITE)
        v:SetVertexColor(ACC2[1], ACC2[2], ACC2[3], 0.95)
    end
end

local function GlyphShade(f)
    local t = f:CreateTexture(nil, "ARTWORK")
    t:SetSize(12, 9)
    t:SetPoint("CENTER", 0, 1)
    t:SetTexture(TEX_WHITE)
    t:SetVertexColor(ACC[1] * 0.55, ACC[2] * 0.55, ACC[3] * 0.55, 0.55)
    local t2 = f:CreateTexture(nil, "ARTWORK")
    t2:SetSize(8, 5)
    t2:SetPoint("CENTER", 0, 1)
    t2:SetTexture(TEX_WHITE)
    t2:SetVertexColor(ACC2[1], ACC2[2], ACC2[3], 0.55)
end

local function GlyphFilter(f)
    for i = 0, 2 do
        local b = f:CreateTexture(nil, "ARTWORK")
        b:SetSize(11 - i * 3, 1.5)
        b:SetPoint("CENTER", 0, 4 - i * 3.5)
        b:SetTexture(TEX_WHITE)
        b:SetVertexColor(ACC2[1], ACC2[2], ACC2[3], 0.95 - i * 0.18)
    end
end

local function GlyphCross(f)
    local h = f:CreateTexture(nil, "ARTWORK")
    h:SetSize(12, 1)
    h:SetPoint("CENTER")
    h:SetTexture(TEX_WHITE)
    h:SetVertexColor(ACC2[1], ACC2[2], ACC2[3], 0.95)
    local v = f:CreateTexture(nil, "ARTWORK")
    v:SetSize(1, 12)
    v:SetPoint("CENTER")
    v:SetTexture(TEX_WHITE)
    v:SetVertexColor(ACC2[1], ACC2[2], ACC2[3], 0.95)
    local d = f:CreateTexture(nil, "ARTWORK")
    d:SetSize(3, 3)
    d:SetPoint("CENTER")
    d:SetTexture(TEX_WHITE)
    d:SetVertexColor(0.02, 0.05, 0.04, 1)
end

local function GlyphTop(f)
    local bar = f:CreateTexture(nil, "ARTWORK")
    bar:SetSize(13, 4)
    bar:SetPoint("CENTER", 0, 3)
    bar:SetTexture(TEX_WHITE)
    bar:SetVertexColor(ACC2[1], ACC2[2], ACC2[3], 0.95)
    local sq = f:CreateTexture(nil, "ARTWORK")
    sq:SetSize(5, 5)
    sq:SetPoint("CENTER", -4, -4)
    sq:SetTexture(TEX_WHITE)
    sq:SetVertexColor(ACC2[1], ACC2[2], ACC2[3], 0.85)
    local sq2 = f:CreateTexture(nil, "ARTWORK")
    sq2:SetSize(5, 5)
    sq2:SetPoint("CENTER", 4, -4)
    sq2:SetTexture(TEX_WHITE)
    sq2:SetVertexColor(ACC2[1], ACC2[2], ACC2[3], 0.55)
end

local function GlyphSave(f)
    local box = f:CreateTexture(nil, "ARTWORK")
    box:SetSize(12, 12)
    box:SetPoint("CENTER")
    box:SetTexture(TEX_WHITE)
    box:SetVertexColor(ACC[1], ACC[2], ACC[3], 0.95)
    local hole = f:CreateTexture(nil, "ARTWORK")
    hole:SetSize(6, 5)
    hole:SetPoint("CENTER", 0, 1)
    hole:SetTexture(TEX_WHITE)
    hole:SetVertexColor(0.02, 0.05, 0.045, 1)
end

local function GlyphExit(f)
    local a = f:CreateTexture(nil, "ARTWORK")
    a:SetSize(11, 1.5)
    a:SetPoint("CENTER")
    a:SetTexture(TEX_WHITE)
    a:SetVertexColor(ACC2[1], ACC2[2], ACC2[3], 0.95)
    if a.SetRotation then a:SetRotation(math.rad(45)) end
    local b = f:CreateTexture(nil, "ARTWORK")
    b:SetSize(11, 1.5)
    b:SetPoint("CENTER")
    b:SetTexture(TEX_WHITE)
    b:SetVertexColor(ACC2[1], ACC2[2], ACC2[3], 0.95)
    if b.SetRotation then b:SetRotation(math.rad(-45)) end
end

local function GlyphPlus(f)
    local h = f:CreateTexture(nil, "ARTWORK")
    h:SetSize(11, 1.5)
    h:SetPoint("CENTER")
    h:SetTexture(TEX_WHITE)
    h:SetVertexColor(ACC2[1], ACC2[2], ACC2[3], 0.95)
    local v = f:CreateTexture(nil, "ARTWORK")
    v:SetSize(1.5, 11)
    v:SetPoint("CENTER")
    v:SetTexture(TEX_WHITE)
    v:SetVertexColor(ACC2[1], ACC2[2], ACC2[3], 0.95)
end

local function Tile(parent, key, line1, line2, glyph, onClick, tipLines)
    local t = CreateFrame("Frame", nil, parent, BDT)
    t:SetSize(70, 32)
    Skin(t, CHROME_BG, HAIR, 0.14, 1)
    t:EnableMouse(true)
    t._key = key
    t._on = false

    local gl = CreateFrame("Frame", nil, t)
    gl:SetSize(16, 16)
    gl:SetPoint("LEFT", 4, 1)
    glyph(gl)
    t._glyph = gl

    local l1 = Label(t, line1, 7.8, { 0.95, 0.97, 0.97, 1 }, "bold")
    l1:SetPoint("TOPLEFT", gl, "TOPRIGHT", 2, 2)
    l1:SetPoint("RIGHT", -2, 0)
    l1:SetJustifyH("LEFT")
    if l1.SetWordWrap then l1:SetWordWrap(false) end
    local l2 = Label(t, line2 or "", 7.2, DIM, "regular")
    l2:SetPoint("BOTTOMLEFT", l1, "BOTTOMLEFT", 0, -8)
    l2:SetPoint("RIGHT", -2, 0)
    l2:SetJustifyH("LEFT")
    if l2.SetWordWrap then l2:SetWordWrap(false) end
    t.l1, t.l2 = l1, l2

    function t.SetOnState(self, on)
        self._on = on and true or false
        if self._on then
            Skin(self, { ACC[1] * 0.16, ACC[2] * 0.16, ACC[3] * 0.16, 0.98 }, ACC, 0.85, 1)
            self.l1:SetTextColor(ACC2[1], ACC2[2], ACC2[3], 1)
        else
            Skin(self, CHROME_BG, HAIR, 0.14, 1)
            self.l1:SetTextColor(0.95, 0.97, 0.97, 1)
        end
    end

    t:SetScript("OnEnter", function(self)
        if not self._on then Skin(self, { 0.06, 0.09, 0.10, 0.98 }, ACC, 0.35, 1) end
        if tipLines then Tip(self, tipLines) end
    end)
    t:SetScript("OnLeave", function(self)
        self:SetOnState(self._on)
        HideTip()
    end)
    t:SetScript("OnMouseDown", onClick)
    t:SetScript("OnMouseUp", function() end)
    tiles[#tiles + 1] = t
    return t
end

--===========================================================================
-- Окно
--===========================================================================
local function BuildBrand(parent)
    local f = CreateFrame("Frame", nil, parent)
    f:SetSize(30, 30)
    local outer = f:CreateTexture(nil, "ARTWORK")
    outer:SetAllPoints()
    outer:SetTexture(MDU.MEDIA.circleMask or TEX_WHITE)
    outer:SetVertexColor(ACC[1], ACC[2], ACC[3], 0.95)
    local inner = f:CreateTexture(nil, "ARTWORK", nil, 1)
    inner:SetPoint("CENTER")
    inner:SetSize(22, 22)
    inner:SetTexture(MDU.MEDIA.circleMask or TEX_WHITE)
    inner:SetVertexColor(0.018, 0.028, 0.03, 1)
    local bar = f:CreateTexture(nil, "ARTWORK", nil, 2)
    bar:SetSize(10, 2)
    bar:SetPoint("CENTER")
    bar:SetTexture(TEX_WHITE)
    bar:SetVertexColor(ACC2[1], ACC2[2], ACC2[3], 1)
    local dot = f:CreateTexture(nil, "ARTWORK", nil, 2)
    dot:SetSize(2, 2)
    dot:SetPoint("CENTER", 0, 5)
    dot:SetTexture(TEX_WHITE)
    dot:SetVertexColor(ACC2[1], ACC2[2], ACC2[3], 1)
    return f
end

local function BuildWindow()
    if win then return win end

    local f = CreateFrame("Frame", "MyDruidUIForeverLayoutFrame", UIParent, BDT)
    f:SetSize(742, 584)
    f:SetPoint("CENTER", UIParent, "CENTER", 0, 8)
    f:SetFrameStrata("DIALOG")
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    if f.SetResizable then pcall(f.SetResizable, f, true) end
    if f.SetResizeBounds then
        pcall(f.SetResizeBounds, f, 560, 440, 1100, 820)
    elseif f.SetMinResize and f.SetMaxResize then
        pcall(f.SetMinResize, f, 560, 440)
        pcall(f.SetMaxResize, f, 1100, 820)
    end
    f:SetScript("OnSizeChanged", function() if Layout.Relayout then Layout.Relayout() end end)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", function(self)
        if InCombat() then return end
        self:StartMoving()
    end)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    Skin(f, { 0.014, 0.021, 0.024, 0.985 }, ACC, 0.42, 1)

    -- золотая линия сверху и снизу (как в референсе)
    local topLine = f:CreateTexture(nil, "BORDER")
    topLine:SetPoint("TOPLEFT", 1, -1)
    topLine:SetPoint("TOPRIGHT", -1, -1)
    topLine:SetHeight(1)
    topLine:SetTexture(TEX_WHITE)
    topLine:SetVertexColor(ACC[1], ACC[2], ACC[3], 0.65)
    local botLine = f:CreateTexture(nil, "BORDER")
    botLine:SetPoint("BOTTOMLEFT", 1, 1)
    botLine:SetPoint("BOTTOMRIGHT", -1, 1)
    botLine:SetHeight(1)
    botLine:SetTexture(TEX_WHITE)
    botLine:SetVertexColor(GOLD[1], GOLD[2], GOLD[3], 0.35)

    if type(_G.UISpecialFrames) == "table" then
        table.insert(_G.UISpecialFrames, "MyDruidUIForeverLayoutFrame")
    end

    -- верхняя строка: чип счётчика, бренд, подсказка, закрыть
    local capLbl = Label(f, "РАСКЛАДКА АДДОНОВ", 13, GOLD, "bold")
    capLbl:SetPoint("TOPLEFT", 14, -11)
    local capSub = Label(f, "MY FOREVER · настройка позиций всех панелей", 8.4, DIM, "regular")
    capSub:SetPoint("TOPLEFT", capLbl, "BOTTOMLEFT", 0, -1)
    f._capLbl, f._capSub = capLbl, capSub

    local wgrip = CreateFrame("Button", nil, f)
    wgrip:SetSize(16, 16)
    wgrip:SetPoint("BOTTOMRIGHT", -3, 3)
    local wgt = wgrip:CreateTexture(nil, "OVERLAY")
    wgt:SetAllPoints()
    wgt:SetTexture(MDU.MEDIA.resize or TEX_WHITE)
    wgt:SetVertexColor(ACC[1], ACC[2], ACC[3], 0.75)
    wgrip:SetScript("OnMouseDown", function() if f.StartSizing then f:StartSizing("BOTTOMRIGHT") end end)
    wgrip:SetScript("OnMouseUp", function()
        if f.StopMovingOrSizing then f:StopMovingOrSizing() end
        Layout.Relayout()
    end)

    local brand = BuildBrand(f)
    brand:SetPoint("TOP", 0, -5)
    f._brand = brand

    local fpsChip = CreateFrame("Frame", nil, f, BDT)
    fpsChip:SetSize(150, 18)
    fpsChip:SetPoint("TOPRIGHT", -40, -10)
    Skin(fpsChip, { 0.05, 0.07, 0.075, 0.96 }, HAIR, 0.12, 1)
    local fpsLbl = Label(fpsChip, "", 8.2, ACC2, "bold")
    fpsLbl:SetPoint("LEFT", 7, 0)
    fpsLbl:SetPoint("RIGHT", -7, 0)
    fpsLbl:SetJustifyH("LEFT")
    f._fpsLbl = fpsLbl

    local closeBtn = Theme.CreateCloseBtn(f, 22, function() Layout.Leave() end)
    closeBtn:SetPoint("TOPRIGHT", -10, -8)
    f._closeBtn = closeBtn

    -- контейнер плиток
    local topBar = CreateFrame("Frame", nil, f)
    topBar:SetPoint("TOPLEFT", 12, -34)
    topBar:SetPoint("TOPRIGHT", -12, -34)
    topBar:SetHeight(36)
    f._topBar = topBar

    local exitT = Tile(topBar, "exit", "Выйти", "Закрыть", GlyphExit, function()
        Layout.Leave()
    end, { "Выйти из режима раскладки", "Все позиции уже сохранены" })

    local gridT = Tile(topBar, "grid", "Сетка", "32 px", GlyphGrid, function(self)
        Layout.grid = not Layout.grid
        if Layout.grid then BuildGrid() elseif gridFrame then gridFrame:Hide() end
        self:SetOnState(Layout.grid)
        self.l2:SetText(Layout.grid and "Вкл" or "32 px")
    end, { "Сетка экрана", "32 px, крупные линии каждые 128 px" })

    local snapT = Tile(topBar, "snap", "Привязка", "8 px", GlyphSnap, function(self)
        Layout.snap = not Layout.snap
        self:SetOnState(Layout.snap)
        self.l2:SetText(Layout.snap and "8 px" or "Выкл")
    end, { "Привязка к сетке 8 px", "Движение шагом 8 пикселей" })

    local dimT = Tile(topBar, "dim", "Подложки", "Тёмные", GlyphShade, function(self)
        Layout.dim = not Layout.dim
        SetDim(Layout.dim)
        self:SetOnState(Layout.dim)
    end, { "Тёмная подложка", "Затемняет мир под панелями" })

    local filtT = Tile(topBar, "filter", "Фильтр", "Все", GlyphFilter, function(self)
        if Layout.filter == "all" then Layout.filter = "free"
        elseif Layout.filter == "free" then Layout.filter = "locked"
        else Layout.filter = "all" end
        self.l2:SetText(Layout.filter == "all" and "Все" or (Layout.filter == "free" and "Свободные" or "Закреплённые"))
        self:SetOnState(Layout.filter ~= "all")
        Layout.RefreshRows()
    end, { "Фильтр элементов", "Все → свободные → закреплённые" })

    local coordT = Tile(topBar, "coords", "Координаты", "Выкл", GlyphCross, function(self)
        Layout.coords = not Layout.coords
        self:SetOnState(Layout.coords)
        self.l2:SetText(Layout.coords and "Вкл" or "Выкл")
        Layout.UpdateCoords()
    end, { "Координаты курсора", "Показывает X/Y и размер экрана" })

    local topT = Tile(topBar, "topbar", "Верхняя", "панель", GlyphTop, function(self)
        Layout.showTop = not Layout.showTop
        self:SetOnState(not Layout.showTop)
        Layout.Relayout()
    end, { "Верхняя панель", "Свернуть/развернуть ряд плиток" })

    local saveT = Tile(topBar, "save", "Сохранить", "Позиции", GlyphSave, function(self)
        Layout.SaveAll()
        self:SetOnState(true)
        if C_Timer and C_Timer.After then
            C_Timer.After(0.9, function() if self then self:SetOnState(false) end end)
        end
    end, { "Сохранить раскладку", "Записывает позиции во все профили аддонов" })

    local plusT = Tile(topBar, "plus", "+", "Сводка", GlyphPlus, function(self)
        Layout.extended = not Layout.extended
        self:SetOnState(Layout.extended)
        Layout.Relayout()
        Layout.RefreshRows()
    end, { "Сводка", "Показать статистику и подсказки" })

    local orderTiles = { "exit", "grid", "snap", "dim", "filter", "coords", "topbar", "save", "plus" }
    f._tiles = { exit = exitT, grid = gridT, snap = snapT, dim = dimT, filter = filtT,
                 coords = coordT, topbar = topT, save = saveT, plus = plusT }
    f._tileOrder = orderTiles
    snapT:SetOnState(true)

    -- левый колодец: список элементов
    local listWell = CreateFrame("Frame", nil, f, BDT)
    Skin(listWell, WELL_BG, HAIR, 0.12, 1)
    f._listWell = listWell

    local listTitle = Label(listWell, "ЭЛЕМЕНТЫ РАСКЛАДКИ", 9, GOLD, "bold")
    listTitle:SetPoint("TOPLEFT", 10, -7)
    f._listTitle = listTitle
    local listCount = Label(listWell, "", 8.4, DIM, "regular")
    listCount:SetPoint("TOPRIGHT", -10, -7)
    listCount:SetJustifyH("RIGHT")
    f._listCount = listCount

    local sf = CreateFrame("ScrollFrame", nil, listWell)
    sf:SetPoint("TOPLEFT", 6, -22)
    sf:SetPoint("BOTTOMRIGHT", -6, 6)
    if sf.SetClipsChildren then pcall(sf.SetClipsChildren, sf, true) end
    sf:EnableMouseWheel(true)
    local child = CreateFrame("Frame", nil, sf)
    child:SetSize(430, 300)
    sf:SetScrollChild(child)
    sf:SetScript("OnMouseWheel", function(self, delta)
        local cur = self:GetVerticalScroll() or 0
        local maxS = (child:GetHeight() or 0) - (self:GetHeight() or 0)
        self:SetVerticalScroll(Clamp(cur - delta * 54, 0, math.max(0, maxS)))
    end)
    f._scroll = sf
    f._child = child
    f._rows = {}

    -- правый колодец: «КНОПКИ АДДОНОВ»
    local gridWell = CreateFrame("Frame", nil, f, BDT)
    Skin(gridWell, WELL_BG, HAIR, 0.12, 1)
    f._gridWell = gridWell

    local gwTitle = Label(gridWell, "КНОПКИ АДДОНОВ", 9, GOLD, "bold")
    gwTitle:SetPoint("TOPLEFT", 10, -7)
    local gwHint = Label(gridWell, "ЛКМ — выбрать · ПКМ — фиксация", 7.6, DIM, "regular")
    gwHint:SetPoint("TOPLEFT", gwTitle, "BOTTOMLEFT", 0, -3)

    local gsf = CreateFrame("ScrollFrame", nil, gridWell)
    gsf:SetPoint("TOPLEFT", 6, -34)
    gsf:SetPoint("BOTTOMRIGHT", -6, 6)
    if gsf.SetClipsChildren then pcall(gsf.SetClipsChildren, gsf, true) end
    gsf:EnableMouseWheel(true)
    local gchild = CreateFrame("Frame", nil, gsf)
    gchild:SetSize(214, 300)
    gsf:SetScrollChild(gchild)
    gsf:SetScript("OnMouseWheel", function(self, delta)
        local cur = self:GetVerticalScroll() or 0
        local maxS = (gchild:GetHeight() or 0) - (self:GetHeight() or 0)
        self:SetVerticalScroll(Clamp(cur - delta * 42, 0, math.max(0, maxS)))
    end)
    f._gridScroll = gsf
    f._gridChild = gchild
    f._gridTiles = {}

    -- сводка (расширенная)
    local statWell = CreateFrame("Frame", nil, f, BDT)
    Skin(statWell, { 0.024, 0.033, 0.037, 0.96 }, GOLD, 0.28, 1)
    statWell:Hide()
    f._statWell = statWell
    local statLbl = Label(statWell, "", 8.6, { 0.88, 0.92, 0.92, 0.92 }, "regular")
    statLbl:SetPoint("TOPLEFT", 10, -8)
    statLbl:SetPoint("BOTTOMRIGHT", -10, 8)
    statLbl:SetJustifyH("LEFT")
    statLbl:SetJustifyV("TOP")
    if statLbl.SetWordWrap then statLbl:SetWordWrap(true) end
    statWell.lbl = statLbl

    -- нижние золотые пилюли
    local showBtn = Theme.CreatePillBtn(f, { width = 106, height = 24, text = "Показать все", variant = "slate", fontSize = 10 }, function()
        Layout.ShowAll()
    end)
    local lockBtn = Theme.CreatePillBtn(f, { width = 106, height = 24, text = "Закрепить всё", variant = "emerald", fontSize = 10 }, function()
        Layout.LockAll(true)
    end)
    local unlockBtn = Theme.CreatePillBtn(f, { width = 116, height = 24, text = "Снять фиксацию", variant = "bronze", fontSize = 10 }, function()
        Layout.LockAll(false)
    end)
    local resetBtn = Theme.CreatePillBtn(f, { width = 104, height = 24, text = "Сбросить всё", variant = "crimson", fontSize = 10 }, function()
        Layout.ResetAll()
    end)
    local resetAllBtn = Theme.CreatePillBtn(f, { width = 94, height = 24, text = "Вид по умолч.", variant = "slate", fontSize = 9.5 }, function()
        Layout.DefaultLayout()
    end)
    f._footerBtns = { showBtn, lockBtn, unlockBtn, resetBtn, resetAllBtn }
    for _, b in ipairs(f._footerBtns) do
        local st = b:CreateTexture(nil, "OVERLAY")
        st:SetSize(3, 12)
        st:SetPoint("LEFT", 6, 0)
        st:SetTexture(TEX_WHITE)
        st:SetVertexColor(GOLD[1], GOLD[2], GOLD[3], 0.75)
    end

    local hint = Label(f, "Тяните панели · уголок — размер · круг — фиксация · правый клик по рамке — меню", 8.4, DIM, "regular")
    hint:SetJustifyH("RIGHT")
    f._hint = hint

    f:SetScript("OnShow", function()
        Layout.Relayout()
    end)
    f:SetScript("OnHide", function()
        Layout.active = false
        StopTicker()
        for _, ov in pairs(Overlays) do ov:Hide() end
        if gridFrame then gridFrame:Hide() end
        SetDim(false)
        if coordChip then coordChip:Hide() end
    end)

    win = f
    Layout.frame = f
    return f
end

--===========================================================================
-- Раскладка окна
--===========================================================================
function Layout.Relayout()
    local f = win
    if not f then return end
    local W = (f.GetWidth and f:GetWidth()) or 742
    local H = (f.GetHeight and f:GetHeight()) or 584
    local left, right = 12, 12
    local innerW = W - left - right
    local headH = 40

    -- заголовок: бренд по центру, чип — справа
    if f._brand then
        f._brand:ClearAllPoints()
        f._brand:SetPoint("TOP", f, "TOP", 0, -4)
    end
    if f._capSub then
        f._capSub:SetPoint("TOPLEFT", f, "TOPLEFT", 14, -30)
    end
    if f._fpsLbl and f._fpsLbl:GetParent() then
        f._fpsLbl:GetParent():ClearAllPoints()
        f._fpsLbl:GetParent():SetPoint("TOPRIGHT", f, "TOPRIGHT", -40, -10)
    end

    -- ряд плиток
    local topBar = f._topBar
    local keys = f._tileOrder or {}
    local tilesTbl = f._tiles or {}
    local tilesH = 0
    if topBar then
        if Layout.showTop and #keys > 0 then
            local gap = 4
            local tw = math.floor((innerW - gap * (#keys - 1)) / #keys)
            tw = math.max(52, math.min(86, tw))
            local total = #keys * tw + gap * (#keys - 1)
            local x = math.max(0, math.floor((innerW - total) * 0.5))
            for _, k in ipairs(keys) do
                local t = tilesTbl[k]
                if t then
                    t:SetSize(tw, 34)
                    t:ClearAllPoints()
                    t:SetPoint("TOPLEFT", topBar, "TOPLEFT", x, 0)
                    x = x + tw + gap
                end
            end
            topBar:ClearAllPoints()
            topBar:SetPoint("TOPLEFT", f, "TOPLEFT", left, -headH)
            topBar:SetWidth(innerW)
            topBar:SetHeight(34)
            topBar:Show()
            tilesH = 44
        else
            topBar:Hide()
            tilesH = 6
        end
    end

    local footerH = 42
    local statH = 0
    if Layout.extended and f._statWell then statH = 60 end

    local bodyTop = -(headH + tilesH)
    local bodyBottom = footerH + statH
    local gridW = math.max(206, math.min(240, math.floor(innerW * 0.30)))
    local listW = innerW - gridW - 8

    if f._listWell then
        f._listWell:ClearAllPoints()
        f._listWell:SetPoint("TOPLEFT", f, "TOPLEFT", left, bodyTop)
        f._listWell:SetPoint("BOTTOMRIGHT", f, "BOTTOMLEFT", left + listW, bodyBottom)
    end
    if f._gridWell then
        f._gridWell:ClearAllPoints()
        f._gridWell:SetPoint("TOPRIGHT", f, "TOPRIGHT", -right, bodyTop)
        f._gridWell:SetPoint("BOTTOMLEFT", f, "BOTTOMRIGHT", -(right + gridW), bodyBottom)
    end
    if f._statWell then
        if Layout.extended then
            f._statWell:ClearAllPoints()
            f._statWell:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", left, footerH)
            f._statWell:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -right, footerH)
            f._statWell:SetHeight(52)
            f._statWell:Show()
        else
            f._statWell:Hide()
        end
    end

    -- футер: кнопки слева, подсказка справа
    local bx = left
    for _, b in ipairs(f._footerBtns or {}) do
        b:ClearAllPoints()
        b:SetPoint("BOTTOMLEFT", bx, 10)
        bx = bx + (b:GetWidth() or 100) + 5
    end
    if f._hint then
        f._hint:ClearAllPoints()
        f._hint:SetPoint("BOTTOMRIGHT", -right, 15)
        f._hint:SetWidth(math.max(80, W - bx - right - 14))
        if f._hint:GetWidth() < 150 then
            f._hint:SetText("")
        else
            f._hint:SetText("Тяните панели · уголок — размер · круг — фиксация")
        end
    end

    Layout.ReflowRows()
    Layout.ReflowGrid()
end

function Layout.ReflowRows()
    local f = win
    if not f or not f._rows then return end
    local y = -4
    for _, row in ipairs(f._rows) do
        if row:IsShown() then
            row:ClearAllPoints()
            row:SetPoint("TOPLEFT", 4, y)
            row:SetPoint("TOPRIGHT", -4, y)
            y = y - ((row:GetHeight() or 34) + 4)
        end
    end
    f._child:SetHeight(math.max(140, -y + 8))
end

function Layout.ReflowGrid()
    local f = win
    if not f or not f._gridTiles then return end
    local colW = 100
    local gap = 4
    local y = -2
    local n = #f._gridTiles
    for i, t in ipairs(f._gridTiles) do
        local col = (i - 1) % 2
        local row = math.floor((i - 1) / 2)
        t:ClearAllPoints()
        t:SetPoint("TOPLEFT", col * (colW + gap), -(row * 34) + y)
        t:SetWidth(colW)
    end
    local rows = math.ceil(n / 2)
    local gw = (f._gridScroll and f._gridScroll:GetWidth()) or 210
    f._gridChild:SetWidth(math.max(120, gw - 2))
    f._gridChild:SetHeight(math.max(120, rows * 34 + 8))
end

--===========================================================================
-- Строки списка
--===========================================================================
function Layout.RefreshRow(id)
    local row = Rows[id]
    if not row then return end
    local e = ById[id]
    if not e then return end
    local locked = Layout.IsLocked(e)
    local sel = (Layout.selected == e.id)
    -- Скин строки и пилюля «закреплено/свободно» меняются только при смене
    -- состояния: RefreshRows() вызывается на каждое движение и не должен
    -- каждый раз пересобирать бэкдроп десятков строк.
    local stateKey = (locked and "L" or "F") .. (sel and "S" or "")
    if row._stateKey ~= stateKey then
        row._stateKey = stateKey
        row.lock:SetPillText(locked and "Закреплён" or "Свободно")
        row.lock:SetVariant(locked and "crimson" or "emerald")
        if sel then
            Skin(row, { ACC[1] * 0.13, ACC[2] * 0.15, ACC[3] * 0.14, 0.96 }, ACC, 0.75, 1)
        else
            Skin(row, ROW_BG, HAIR, 0.10, 1)
        end
    end
    if sel then row.selBar:Show() else row.selBar:Hide() end
    if row.SetShown then
        -- SetShown отсутствует в старых сборках клиента — используем Show/Hide
        if elVisible(e) then row:Show() else row:Hide() end
    else
        if elVisible(e) then row:Show() else row:Hide() end
    end
end

function Layout.RefreshRows()
    local free, lockedN = 0, 0
    for _, e in ipairs(Elements) do
        if Layout.IsLocked(e) then lockedN = lockedN + 1 else free = free + 1 end
    end
    for id in pairs(Rows) do Layout.RefreshRow(id) end
    if win then
        if win._listCount then
            win._listCount:SetText(string.format("свободно %d · закреплено %d", free, lockedN))
        end
        if win._statWell and win._statWell.lbl then
            local uw = (UIParent.GetWidth and UIParent:GetWidth()) or 0
            local uh = (UIParent.GetHeight and UIParent:GetHeight()) or 0
            win._statWell.lbl:SetText(string.format(
                "Элементов: %d   ·   свободно: %d   ·   закреплено: %d\nЭкран: %d×%d   ·   привязка: %s   ·   сетка: %s   ·   фильтр: %s",
                #Elements, free, lockedN, Round(uw), Round(uh),
                Layout.snap and "8 px" or "выкл", Layout.grid and "32 px" or "выкл",
                Layout.filter == "all" and "все" or (Layout.filter == "free" and "свободные" or "закреплённые")))
        end
        Layout.ReflowRows()
    end
end

local function MakeRow(e)
    local f = win
    local row = CreateFrame("Frame", nil, f._child, BDT)
    Skin(row, ROW_BG, HAIR, 0.10, 1)
    row:SetHeight(34)

    local selBar = row:CreateTexture(nil, "ARTWORK")
    selBar:SetSize(3, 22)
    selBar:SetPoint("LEFT", 1, 0)
    selBar:SetTexture(TEX_WHITE)
    selBar:SetVertexColor(ACC[1], ACC[2], ACC[3], 0.95)
    selBar:Hide()
    row.selBar = selBar

    local dot = row:CreateTexture(nil, "ARTWORK")
    dot:SetSize(7, 7)
    dot:SetPoint("LEFT", 10, 0)
    dot:SetTexture(TEX_WHITE)
    local acc = AccentOf()
    dot:SetVertexColor(acc[1], acc[2], acc[3], 0.9)

    local nm = Label(row, e.label or e.id, 9.6, { 0.95, 0.97, 0.97, 1 }, "bold")
    nm:SetPoint("TOPLEFT", 22, -5)
    nm:SetPoint("RIGHT", -186, 0)
    nm:SetJustifyH("LEFT")
    if nm.SetWordWrap then nm:SetWordWrap(false) end

    local sub = Label(row, (e.addon or "") .. " · " .. (e.kind or "panel"), 7.6, DIM, "regular")
    sub:SetPoint("BOTTOMLEFT", 22, 5)
    sub:SetPoint("RIGHT", -186, 0)
    sub:SetJustifyH("LEFT")
    if sub.SetWordWrap then sub:SetWordWrap(false) end

    local lock = Theme.CreatePillBtn(row, { width = 70, height = 20, text = "Свободно", variant = "emerald", fontSize = 8.6 }, function()
        Layout.SetLocked(e, not Layout.IsLocked(e))
        Layout.RefreshRows()
    end)
    lock:SetPoint("RIGHT", -6, 0)

    local reset = Theme.CreatePillBtn(row, { width = 50, height = 20, text = "Сброс", variant = "crimson", fontSize = 8.6 }, function()
        Layout.ResetEntry(e)
        Layout.RefreshRows()
    end)
    reset:SetPoint("RIGHT", lock, "LEFT", -4, 0)

    local center = Theme.CreatePillBtn(row, { width = 50, height = 20, text = "Центр", variant = "slate", fontSize = 8.6 }, function()
        local fr = Layout.ResolveFrame(e)
        if not fr or InCombat() then return end
        fr:ClearAllPoints()
        fr:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
        Layout.SaveEntry(e)
        Layout.selected = e.id
        Layout.RefreshRows()
    end)
    center:SetPoint("RIGHT", reset, "LEFT", -4, 0)

    row.lock = lock
    row.nameLbl = nm
    row:SetScript("OnMouseDown", function()
        Layout.selected = e.id
        Layout.RefreshRows()
    end)
    Rows[e.id] = row
    f._rows[#f._rows + 1] = row
    return row
end

function Layout.RebuildList()
    local f = win
    if not f then return end
    Layout.SyncRegistered()

    -- спрятать строки удалённых элементов
    local alive = {}
    for _, e in ipairs(Elements) do alive[e.id] = true end
    for id, row in pairs(Rows) do
        if not alive[id] then
            row:Hide()
            Rows[id] = nil
        end
    end

    for _, e in ipairs(Elements) do
        if not Rows[e.id] then MakeRow(e) end
    end

    -- упорядочить строки по реестру
    local ordered = {}
    for _, e in ipairs(Elements) do
        local r = Rows[e.id]
        if r then ordered[#ordered + 1] = r end
    end
    f._rows = ordered

    -- плитки «кнопок аддонов» (переиспользуем уже созданные)
    local tileMap = f._gridTileById or {}
    f._gridTileById = tileMap
    for id, t in pairs(tileMap) do
        if not alive[id] then t:Hide() end
    end
    f._gridTiles = {}
    for _, e in ipairs(Elements) do
        local tile = tileMap[e.id]
        if not tile then
            tile = CreateFrame("Frame", nil, f._gridChild, BDT)
            tile:SetHeight(30)
            Skin(tile, ROW_BG, HAIR, 0.10, 1)
            tile:EnableMouse(true)
            tileMap[e.id] = tile
        end
        tile:Show()
        tile:ClearAllPoints()

        if tile._built and tile.l1 then
            tile.l1:SetText(e.label or e.id)
            tile.l2:SetText(e.short or "")
        end
        if not tile._built then
        tile._built = true
        local dot = tile:CreateTexture(nil, "ARTWORK")
        dot:SetSize(8, 8)
        dot:SetPoint("LEFT", 7, 1)
        dot:SetTexture(TEX_WHITE)
        local acc = AccentOf()
        dot:SetVertexColor(acc[1], acc[2], acc[3], 0.92)
        tile._dot = dot

        local l1 = Label(tile, e.label or e.id, 8.0, { 0.94, 0.96, 0.96, 1 }, "bold")
        l1:SetPoint("TOPLEFT", dot, "TOPRIGHT", 4, 3)
        l1:SetPoint("RIGHT", -4, 0)
        l1:SetJustifyH("LEFT")
        if l1.SetWordWrap then l1:SetWordWrap(false) end

        local l2 = Label(tile, e.short or "", 7.0, DIM, "regular")
        l2:SetPoint("BOTTOMLEFT", dot, "BOTTOMRIGHT", 4, -1)
        l2:SetPoint("RIGHT", -4, 0)
        l2:SetJustifyH("LEFT")
        if l2.SetWordWrap then l2:SetWordWrap(false) end

        local lockMark = tile:CreateTexture(nil, "ARTWORK")
        lockMark:SetSize(4, 4)
        lockMark:SetPoint("TOPRIGHT", -4, -4)
        lockMark:SetTexture(TEX_WHITE)
        tile._lockMark = lockMark

        tile._eid = e.id
        tile:SetScript("OnMouseDown", function(self)
            local el = ById[self._eid]
            if not el then return end
            Layout.selected = el.id
            Layout.RefreshRows()
            Layout.RefreshOverlays()
        end)
        tile:SetScript("OnMouseUp", function(self, button)
            local el = ById[self._eid]
            if button == "RightButton" and el then
                Layout.SetLocked(el, not Layout.IsLocked(el))
                Layout.RefreshRows()
            end
        end)
        tile:SetScript("OnEnter", function(self)
            Skin(self, { ACC[1] * 0.12, ACC[2] * 0.14, ACC[3] * 0.13, 0.96 }, ACC, 0.45, 1)
            local el = ById[self._eid]
            if el then
                Tip(self, { el.label or el.id, el.addon or "", "ЛКМ — выбрать · ПКМ — фиксация" })
            end
        end)
        tile:SetScript("OnLeave", function(self)
            Skin(self, ROW_BG, HAIR, 0.10, 1)
            HideTip()
        end)
        end

        f._gridTiles[#f._gridTiles + 1] = tile
    end

    Layout.RefreshRows()
    Layout.ReflowRows()
    Layout.ReflowGrid()
end

--===========================================================================
-- Публичные действия
--===========================================================================
function Layout.SaveAll()
    local n = 0
    for _, e in ipairs(Elements) do
        if Layout.SaveEntry(e) then n = n + 1 end
    end
    if MDU.PrintMsg then
        MDU.PrintMsg(string.format("Раскладка сохранена: %d элемент(ов).", n))
    end
    if PlaySound and SOUNDKIT and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON then
        pcall(PlaySound, SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON)
    end
    return n
end

function Layout.LockAll(locked)
    if InCombat() then
        if MDU.PrintMsg then MDU.PrintMsg("Нельзя менять фиксацию в бою.") end
        return
    end
    for _, e in ipairs(Elements) do Layout.SetLocked(e, locked) end
    Layout.RefreshRows()
    if MDU.PrintMsg then
        MDU.PrintMsg(locked and "Все элементы закреплены." or "Все элементы свободны.")
    end
end

function Layout.ResetAll()
    if InCombat() then
        if MDU.PrintMsg then MDU.PrintMsg("Нельзя сбрасывать позиции в бою.") end
        return
    end
    for _, e in ipairs(Elements) do Layout.ResetEntry(e) end
    Layout.RefreshRows()
    Layout.RefreshOverlays()
    if MDU.PrintMsg then MDU.PrintMsg("Позиции элементов сброшены.") end
end

function Layout.DefaultLayout()
    Layout.ResetAll()
    Layout.filter = "all"
    Layout.snap = true
    Layout.grid = false
    Layout.dim = false
    Layout.coords = false
    if gridFrame then gridFrame:Hide() end
    SetDim(false)
    if coordChip then coordChip:Hide() end
    if win and win._tiles then
        win._tiles.grid:SetOnState(false)
        win._tiles.dim:SetOnState(false)
        win._tiles.coords:SetOnState(false)
        win._tiles.filter:SetOnState(false)
        win._tiles.filter.l2:SetText("Все")
        win._tiles.snap:SetOnState(true)
        win._tiles.snap.l2:SetText("8 px")
    end
    Layout.RefreshRows()
end

function Layout.ShowAll()
    for _, e in ipairs(Elements) do
        local f = Layout.ResolveFrame(e)
        if f and not f:IsShown() and e.kind ~= "chat" then
            pcall(f.Show, f)
        end
    end
    local mdb = _G.MyDruidMacroForeverDB
    if mdb and mdb.showUnitFrames == false then mdb.showUnitFrames = true end
    if _G.MyDruidMacroForeverAPI and _G.MyDruidMacroForeverAPI.UpdateUnitFrames then
        pcall(_G.MyDruidMacroForeverAPI.UpdateUnitFrames)
    end
    Layout.RefreshRows()
    Layout.RefreshOverlays()
end

function Layout.Enter()
    Layout.active = true
    if MDU.mainFrame and MDU.mainFrame:IsShown() then pcall(MDU.mainFrame.Hide, MDU.mainFrame) end
    BuildWindow()
    Layout.SyncRegistered()
    lastCount = #Elements
    win:Show()
    Layout.RebuildList()
    Layout.Relayout()
    StartTicker()
    for _, e in ipairs(Elements) do
        local f = Layout.ResolveFrame(e)
        if f and f.SetMovable then pcall(f.SetMovable, f, true) end
    end
    Layout.RefreshOverlays()
    Layout.UpdateCoords()
    Layout.StartHeaderTicker()
end

function Layout.StartHeaderTicker()
    if not win or not win._fpsLbl then return end
    if win._hdrTicker then win._hdrTicker:Show() return end
    local tk = CreateFrame("Frame", nil, win)
    win._hdrTicker = tk
    tk:SetScript("OnUpdate", function(self, el)
        self.t = (self.t or 0) + el
        if self.t < 1 then return end
        self.t = 0
        local free, lockedN = 0, 0
        for _, e in ipairs(Elements) do
            if Layout.IsLocked(e) then lockedN = lockedN + 1 else free = free + 1 end
        end
        local fps = (GetFramerate and math.floor((GetFramerate() or 0) + 0.5)) or 0
        if win._fpsLbl then
            win._fpsLbl:SetText(string.format("FPS %d  ·  свободно %d  ·  закреплено %d", fps, free, lockedN))
        end
    end)
end

function Layout.Leave()
    Layout.active = false
    if win then win:Hide() end
    StopTicker()
    for _, ov in pairs(Overlays) do ov:Hide() end
    if gridFrame then gridFrame:Hide() end
    SetDim(false)
    if coordChip then coordChip:Hide() end
end

function Layout.Toggle()
    if Layout.active then
        Layout.Leave()
        if MDU.PrintMsg then MDU.PrintMsg("Раскладка закрыта. Позиции сохранены.") end
    else
        if InCombat() then
            if MDU.PrintMsg then MDU.PrintMsg("Раскладку нельзя открыть в бою.") end
            return
        end
        Layout.Enter()
        if MDU.PrintMsg then
            MDU.PrintMsg("Раскладка открыта: тяните панели, круг — фиксация, уголок — размер.")
        end
    end
end

MDU.LayoutAPI = {
    Toggle      = function() return Layout.Toggle() end,
    Show        = function()
        if Layout.active then
            if win and not win:IsShown() then win:Show() end
            Layout.RefreshRows(); Layout.RefreshOverlays()
            return true
        end
        return Layout.Enter()
    end,
    Hide        = function() return Layout.Leave() end,
    ShowAll     = function() return Layout.ShowAll() end,
    LockAll     = function() return Layout.LockAll(true) end,
    UnlockAll   = function() return Layout.LockAll(false) end,
    ResetAll    = function() return Layout.ResetAll() end,
    SaveAll     = function() return Layout.SaveAll() end,
    SetGrid     = function(on) Layout.grid = on == true; if Layout.grid then BuildGrid() elseif gridFrame then gridFrame:Hide() end end,
    IsActive    = function() return Layout.active end,
    GetElements = function() return Elements end,
    GetElement  = function(id) return ById[id] end,
}
