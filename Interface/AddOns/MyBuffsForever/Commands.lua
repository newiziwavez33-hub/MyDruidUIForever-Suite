local _, MBF = ...

local Utils = MBF.Utils
local Commands = {}
MBF.Commands = Commands

function Commands:SetUnlocked(unlocked)
    MBF.isUnlocked = unlocked
    if MBF.db and MBF.db.panels then
        for _, cfg in pairs(MBF.db.panels) do
            cfg.locked = not unlocked
        end
    end
    MBF:Fire("REFRESH_ALL")
    Utils.Print(unlocked and MBF.L.PANELS_UNLOCKED or MBF.L.PANELS_LOCKED)
end

function Commands:TogglePreview()
    MBF.isPreview = not MBF.isPreview
    MBF:Fire("REFRESH_ALL")
    Utils.Print(MBF.isPreview and MBF.L.PREVIEW_ON or MBF.L.PREVIEW_OFF)
end

SLASH_MYBUFFSFOREVER1 = "/mybuffs"
SlashCmdList["MYBUFFSFOREVER"] = function(msg)
    local cmd = (msg or ""):match("^%s*(%S*)%s*$") or ""
    cmd = string.lower(cmd)

    if cmd == "" or cmd == "config" then
        if MBF.Settings and MBF.Settings.Toggle then
            MBF.Settings:Toggle()
        end
    elseif cmd == "unlock" then
        Commands:SetUnlocked(true)
    elseif cmd == "lock" then
        Commands:SetUnlocked(false)
    elseif cmd == "reset" then
        if MBF.Profiles then
            MBF.Profiles:ResetPositions()
        end
    elseif cmd == "preview" then
        Commands:TogglePreview()
    elseif cmd == "extrabars" or cmd == "bags" then
        if MBF.ExtraBars and MBF.db and MBF.db.extraBars then
            local nextState = (MBF.db.extraBars.enabled == false)
            if MBF.ExtraBars:SetEnabled(nextState) then
                Utils.Print(nextState and MBF.L.EXTRABARS_ON or MBF.L.EXTRABARS_OFF)
            end
        end
    elseif cmd == "barslock" or cmd == "lockbags" then
        if MBF.ExtraBars and MBF.db and MBF.db.extraBars then
            local nextLock = not (MBF.db.extraBars.locked == true)
            MBF.ExtraBars:SetLocked(nextLock)
            Utils.Print(nextLock and MBF.L.EXTRABARS_LOCKED or MBF.L.EXTRABARS_UNLOCKED)
        end
    elseif cmd == "barsreset" then
        if MBF.ExtraBars then
            MBF.ExtraBars:ResetPositions()
        end
    elseif cmd == "version" then
        Utils.Print(string.format(MBF.L.VERSION_MSG, tostring(MBF.version)))
    else
        Utils.Print(MBF.L.CMD_HELP)
    end
end
