local addonName, MBF = ...

local Utils = MBF.Utils

MBF.name = addonName
MBF.version = "0.2.0"
MBF.dbVersion = 5
MBF.debugMode = false
MBF.isUnlocked = false
MBF.isPreview = false
MBF.DEFAULT_FONT = (MBF.MEDIA and MBF.MEDIA.fontBold) or STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"

MBF.apiCaps = {
    hasCUnitAuras = false,
    hasGetAuraDataByIndex = false,
    hasGetAuraDataByInstanceID = false,
    hasGetAuraDuration = false,
    hasIsAuraFilteredOut = false,
    hasIsSecretValue = false,
}

local function MakeDefaultPanel(point, relPoint, x, y, growDirection)
    return {
        enabled = true,
        locked = true,
        point = point,
        relativePoint = relPoint,
        x = x,
        y = y,
        displayMode = "icon", -- "icon", "bar", "compact"
        iconSize = 32,
        barWidth = 180,
        barHeight = 20,
        spacing = 4,
        maxAuras = 16,
        perRow = 8,
        growDirection = growDirection or "RIGHT", -- "RIGHT", "LEFT", "UP", "DOWN"
        alpha = 1.0,
        sortByRemaining = true,
        filterMode = "ALL", -- "ALL", "PLAYER", "OTHERS"
        showEmptyState = false,
        highlightOwn = true,
    }
end

MBF.DEFAULTS = {
    dbVersion = 5,
    activeProfile = "Default",
    general = {
        enabled = true,
        displayMode = "icon",
        scale = 1.0,
        hideBlizzardBuffs = true,
    },
    minimap = {
        hide = false,
        angle = 225,
    },
    panels = {
        playerBuffs   = MakeDefaultPanel("TOPRIGHT", "TOPRIGHT", -248, -26, "LEFT"),
        playerDebuffs = MakeDefaultPanel("TOPRIGHT", "TOPRIGHT", -248, -108, "LEFT"),
        targetBuffs   = MakeDefaultPanel("TOPLEFT", "CENTER", 312, -132, "RIGHT"),
        targetDebuffs = MakeDefaultPanel("BOTTOMLEFT", "CENTER", 312, -26, "RIGHT"),
    },
    appearance = {
        themePreset = "obsidian",
        font = MBF.DEFAULT_FONT,
        fontSize = 11,
        bgColor = { r = 0.042, g = 0.054, b = 0.082, a = 0.94 },
        borderColor = { r = 0.863, g = 0.655, b = 0.498, a = 1.0 },
        buffColor = { r = 0.28, g = 0.72, b = 0.96, a = 1.0 },
        debuffColor = { r = 0.86, g = 0.24, b = 0.28, a = 1.0 },
        ownColor = { r = 0.26, g = 0.88, b = 0.48, a = 1.0 },
        importantColor = { r = 1.0, g = 0.82, b = 0.20, a = 1.0 },
        dangerousColor = { r = 0.95, g = 0.15, b = 0.15, a = 1.0 },
        warningColor = { r = 1.0, g = 0.55, b = 0.10, a = 1.0 },
        urgentColor = { r = 1.0, g = 0.20, b = 0.20, a = 1.0 },
    },
    timers = {
        thresholdLong = 30,
        thresholdMedium = 10,
        thresholdShort = 5,
    },
    filters = {
        whitelist = {},
        blacklist = {},
        important = {},
        dangerous = {},
        useWhitelist = false,
    },
    extraBars = {
        enabled = true,
        locked = false,
        showBags = true,
        showMicro = true,
        showXP = true,
        hideEmptyReagent = true,
        bagsPoint = nil,
        microPoint = nil,
        xpPoint = nil,
    },
    settingsPoint = nil,
    settingsSize = nil,
    profiles = {},
}

-- Internal event bus for addon modules
local callbacks = {}

function MBF:RegisterCallback(eventName, owner, fn)
    if not callbacks[eventName] then
        callbacks[eventName] = {}
    end
    callbacks[eventName][owner] = fn
end

function MBF:UnregisterCallback(eventName, owner)
    if callbacks[eventName] then
        callbacks[eventName][owner] = nil
    end
end

function MBF:Fire(eventName, ...)
    local list = callbacks[eventName]
    if not list then
        return
    end
    for owner, fn in pairs(list) do
        Utils.SafeCall("Callback:" .. tostring(eventName), fn, owner, ...)
    end
end

function MBF:ProbeAPICapabilities()
    local caps = self.apiCaps
    caps.hasCUnitAuras = type(C_UnitAuras) == "table"
    caps.hasGetAuraDataByIndex = caps.hasCUnitAuras and type(C_UnitAuras.GetAuraDataByIndex) == "function"
    caps.hasGetAuraDataByInstanceID = caps.hasCUnitAuras and type(C_UnitAuras.GetAuraDataByAuraInstanceID) == "function"
    caps.hasGetAuraDuration = caps.hasCUnitAuras and type(C_UnitAuras.GetAuraDuration) == "function"
    caps.hasIsAuraFilteredOut = caps.hasCUnitAuras and type(C_UnitAuras.IsAuraFilteredOutByInstanceID) == "function"
    caps.hasIsSecretValue = type(issecretvalue) == "function"
    caps.hasShouldAurasBeSecret = type(C_Secrets) == "table" and type(C_Secrets.ShouldAurasBeSecret) == "function"
    caps.hasCanAccessTable = type(canaccesstable) == "function"

    if not caps.hasGetAuraDataByIndex then
        Utils.ReportError("API", "C_UnitAuras.GetAuraDataByIndex is unavailable in this client.")
    end
end

local function MigrateDB(db)
    if type(db) ~= "table" then
        return Utils.DeepCopy(MBF.DEFAULTS)
    end

    local version = tonumber(db.dbVersion) or 0
    if version < 1 then
        db.dbVersion = 1
    end
    if version < 2 then
        if db.appearance and db.appearance.font == "Fonts\\FRIZQT__.TTF" then
            db.appearance.font = MBF.DEFAULT_FONT
        end
        db.dbVersion = 2
    end
    if version < 3 then
        if db.appearance then
            if not db.appearance.font or db.appearance.font:find("FRIZQT", 1, true) then
                db.appearance.font = MBF.DEFAULT_FONT
            end
            if not db.appearance.themePreset then
                db.appearance.themePreset = "obsidian"
            end
            if db.appearance.bgColor and db.appearance.bgColor.r == 0.07 and db.appearance.bgColor.g == 0.08 then
                db.appearance.bgColor = Utils.DeepCopy(MBF.DEFAULTS.appearance.bgColor)
                db.appearance.borderColor = Utils.DeepCopy(MBF.DEFAULTS.appearance.borderColor)
            end
        end
        if db.panels then
            local tb = db.panels.targetBuffs
            local td = db.panels.targetDebuffs
            if tb and tb.point == "TOPLEFT" and tb.x == 120 and tb.y == -60 then
                tb.point, tb.relativePoint, tb.x, tb.y = "TOPLEFT", "CENTER", 312, -132
            end
            if td and td.point == "TOPLEFT" and td.x == 120 and td.y == -130 then
                td.point, td.relativePoint, td.x, td.y = "BOTTOMLEFT", "CENTER", 312, -26
            end
        end
        db.dbVersion = 3
    end
    if version < 4 then
        if db.panels then
            local pb = db.panels.playerBuffs
            local pd = db.panels.playerDebuffs
            if pb and pb.point == "TOPRIGHT" and pb.x == -220 and pb.y == -20 then
                pb.x, pb.y = -248, -26
            end
            if pd and pd.point == "TOPRIGHT" and pd.x == -220 and pd.y == -90 then
                pd.x, pd.y = -248, -108
            end
            for _, p in pairs(db.panels) do
                if type(p) == "table" and not p.perRow then p.perRow = 8 end
            end
        end
        db.dbVersion = 4
    end
    if version < 5 then
        db.dbVersion = 5
    end

    Utils.MergeDefaults(db, MBF.DEFAULTS)
    db.dbVersion = MBF.dbVersion
    return db
end

local function TryMigrateExtraBarsFromMDM(db)
    if type(db) ~= "table" or db.extraBarsMigratedFromMDM then
        return
    end
    local src = _G.MyDruidMacroForeverDB or _G.LookDruWarDB
    if type(src) ~= "table" then
        return
    end
    db.extraBarsMigratedFromMDM = true
    if type(db.extraBars) ~= "table" then
        db.extraBars = Utils.DeepCopy(MBF.DEFAULTS.extraBars)
    end
    if src.skinExtraBars ~= nil then db.extraBars.enabled = (src.skinExtraBars ~= false) end
    if src.extraBarsLocked ~= nil then db.extraBars.locked = (src.extraBarsLocked == true) end
    if db.extraBars.bagsPoint == nil and type(src.bagsPoint) == "table" then
        db.extraBars.bagsPoint = Utils.DeepCopy(src.bagsPoint)
    end
    if db.extraBars.microPoint == nil and type(src.microPoint) == "table" then
        db.extraBars.microPoint = Utils.DeepCopy(src.microPoint)
    end
    if db.extraBars.xpPoint == nil and type(src.xpPoint) == "table" then
        db.extraBars.xpPoint = Utils.DeepCopy(src.xpPoint)
    end
end

function MBF:InitDB()
    if type(MyBuffsForeverDB) ~= "table" then
        MyBuffsForeverDB = Utils.DeepCopy(MBF.DEFAULTS)
    else
        MyBuffsForeverDB = MigrateDB(MyBuffsForeverDB)
    end
    self.db = MyBuffsForeverDB

    if type(MyBuffsForeverCharDB) ~= "table" then
        MyBuffsForeverCharDB = {}
    end
    self.charDb = MyBuffsForeverCharDB
end

local function ApplyBlizzardFrameState(frame, shouldHide)
    if not frame then
        return
    end
    if not frame._mbfHooked then
        frame._mbfHooked = true
        hooksecurefunc(frame, "Show", function(self)
            if MBF.db and MBF.db.general.enabled and MBF.db.general.hideBlizzardBuffs then
                if not InCombatLockdown() then
                    self:Hide()
                end
            end
        end)
    end
    if not InCombatLockdown() then
        if shouldHide then
            frame:Hide()
        else
            frame:Show()
        end
    end
end

function MBF:UpdateBlizzardBuffFrames()
    if not self.db then
        return
    end
    local shouldHide = (self.db.general.enabled == true) and (self.db.general.hideBlizzardBuffs == true)
    ApplyBlizzardFrameState(BuffFrame, shouldHide)
    ApplyBlizzardFrameState(DebuffFrame, shouldHide)
end

-- Central WoW event frame
local eventFrame = CreateFrame("Frame", "MyBuffsForeverEventFrame")
MBF.eventFrame = eventFrame

local isInitialized = false

eventFrame:SetScript("OnEvent", function(_, event, ...)
    if event == "ADDON_LOADED" then
        local loadedAddon = ...
        if loadedAddon == addonName and not isInitialized then
            isInitialized = true
            MBF:InitDB()
            MBF:Fire("DB_READY", MBF.db)
        end
    elseif event == "PLAYER_LOGIN" then
        if not isInitialized then
            isInitialized = true
            MBF:InitDB()
            MBF:Fire("DB_READY", MBF.db)
        end
        TryMigrateExtraBarsFromMDM(MBF.db)
        MBF:ProbeAPICapabilities()
        MBF:UpdateBlizzardBuffFrames()
        MBF:Fire("ADDON_READY")
        Utils.Print(string.format(MBF.L.LOADED_MSG, tostring(MBF.version)))
    elseif event == "PLAYER_ENTERING_WORLD" then
        if MBF.AuraScanner then
            MBF.AuraScanner:ScanUnit("player")
            MBF.AuraScanner:ScanUnit("target")
        end
        MBF:Fire("WORLD_ENTERED")
    elseif event == "UNIT_AURA" then
        local unit, updateInfo = ...
        if unit == "player" or unit == "target" then
            if MBF.AuraScanner then
                MBF.AuraScanner:HandleUnitAura(unit, updateInfo)
            end
        end
    elseif event == "PLAYER_TARGET_CHANGED" or event == "PLAYER_REGEN_DISABLED" or event == "PLAYER_REGEN_ENABLED" then
        if MBF.AuraScanner then
            if event ~= "PLAYER_TARGET_CHANGED" then
                MBF.AuraScanner:ScanUnit("player")
            end
            MBF.AuraScanner:ScanUnit("target")
        end
        if event == "PLAYER_TARGET_CHANGED" then
            MBF:Fire("TARGET_CHANGED")
        end
    end
end)

eventFrame:RegisterEvent("ADDON_LOADED")
eventFrame:RegisterEvent("PLAYER_LOGIN")
eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
eventFrame:RegisterEvent("UNIT_AURA")
eventFrame:RegisterEvent("PLAYER_TARGET_CHANGED")
eventFrame:RegisterEvent("PLAYER_REGEN_DISABLED")
eventFrame:RegisterEvent("PLAYER_REGEN_ENABLED")

_G.MyBuffsForeverAPI = {
    ToggleSettings      = function() return MBF.Settings and MBF.Settings.Toggle and MBF.Settings:Toggle() end,
    SetUnlocked         = function(u) return MBF.Commands and MBF.Commands.SetUnlocked and MBF.Commands:SetUnlocked(u) end,
    TogglePreview       = function() return MBF.Commands and MBF.Commands.TogglePreview and MBF.Commands:TogglePreview() end,
    ResetPositions      = function() return MBF.Profiles and MBF.Profiles.ResetPositions and MBF.Profiles:ResetPositions() end,
    ApplyThemePreset    = function(id) return MBF.Theme and MBF.Theme.ApplyPreset and MBF.Theme.ApplyPreset(id) end,
    SetExtraBarsLocked  = function(l) return MBF.ExtraBars and MBF.ExtraBars.SetLocked and MBF.ExtraBars:SetLocked(l) end,
    SetExtraBarsEnabled = function(e) return MBF.ExtraBars and MBF.ExtraBars.SetEnabled and MBF.ExtraBars:SetEnabled(e) end,
    ResetExtraBarsPos   = function() return MBF.ExtraBars and MBF.ExtraBars.ResetPositions and MBF.ExtraBars:ResetPositions() end,
    GetExtraBarFrames   = function() if MBF.ExtraBars and MBF.ExtraBars.GetFrames then return MBF.ExtraBars:GetFrames() end end,
    RefreshAll          = function() MBF:Fire("REFRESH_ALL"); return true end,
    GetPanels           = function()
        return {
            playerBuffs   = MBF.PlayerBuffs,
            playerDebuffs = MBF.PlayerDebuffs,
            targetBuffs   = MBF.TargetBuffs,
            targetDebuffs = MBF.TargetDebuffs,
        }
    end,
    ApplyPanelPoint     = function(key)
        local p = ({ playerBuffs = MBF.PlayerBuffs, playerDebuffs = MBF.PlayerDebuffs,
                     targetBuffs = MBF.TargetBuffs, targetDebuffs = MBF.TargetDebuffs })[key]
        if p and p.Refresh then
            return p:Refresh()
        end
        MBF:Fire("REFRESH_ALL")
        return true
    end,
}
