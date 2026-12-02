local addonName, MBF = ...

local Utils = {}
MBF.Utils = Utils

local type = type
local pairs = pairs
local tostring = tostring
local math_floor = math.floor
local string_format = string.format

local hasIsSecretValue = type(issecretvalue) == "function"
local hasIsSecretTable = type(issecrettable) == "function"

--- Returns true if the value is a WoW Secret Value.
function Utils.IsSecret(val)
    if hasIsSecretValue then
        return issecretvalue(val)
    end
    return false
end

--- Returns true if the table is a WoW Secret Table.
function Utils.IsSecretTable(tbl)
    if hasIsSecretTable then
        return issecrettable(tbl)
    end
    return false
end

--- Returns val if it is readable (not nil and not secret), otherwise fallback.
function Utils.SafeValue(val, fallback)
    if val == nil or Utils.IsSecret(val) then
        return fallback
    end
    return val
end

--- Formats a remaining duration in seconds into a compact display string.
--- Returns "" if seconds is nil, secret, or <= 0.
function Utils.FormatTime(seconds)
    if seconds == nil or Utils.IsSecret(seconds) then
        return ""
    end
    if seconds <= 0 then
        return ""
    end
    if seconds >= 3600 then
        return string_format("%dh", math_floor(seconds / 3600 + 0.5))
    elseif seconds >= 60 then
        return string_format("%dm", math_floor(seconds / 60 + 0.5))
    elseif seconds >= 5 then
        return string_format("%ds", math_floor(seconds + 0.5))
    else
        return string_format("%.1fs", seconds)
    end
end

--- Clamps a number between minVal and maxVal.
function Utils.Clamp(val, minVal, maxVal)
    if val < minVal then
        return minVal
    elseif val > maxVal then
        return maxVal
    end
    return val
end

--- Creates a deep copy of a table (safe for non-secret config tables).
function Utils.DeepCopy(src)
    if type(src) ~= "table" then
        return src
    end
    local copy = {}
    for k, v in pairs(src) do
        if type(v) == "table" then
            copy[k] = Utils.DeepCopy(v)
        else
            copy[k] = v
        end
    end
    return copy
end

--- Recursively fills missing keys in target from defaults without overwriting existing settings.
function Utils.MergeDefaults(target, defaults)
    if type(target) ~= "table" then
        return Utils.DeepCopy(defaults)
    end
    for k, v in pairs(defaults) do
        if type(v) == "table" then
            if type(target[k]) ~= "table" then
                target[k] = Utils.DeepCopy(v)
            else
                Utils.MergeDefaults(target[k], v)
            end
        elseif target[k] == nil then
            target[k] = v
        end
    end
    return target
end

function Utils.Print(msg)
    if DEFAULT_CHAT_FRAME then
        DEFAULT_CHAT_FRAME:AddMessage("|cff4fc3f7[My Buffs Forever]|r " .. tostring(msg))
    end
end

function Utils.Debug(msg)
    if MBF.debugMode then
        Utils.Print("|cffaaaaaa[DEBUG]|r " .. tostring(msg))
    end
end

function Utils.ReportError(context, err)
    Utils.Print("|cffff5252[Error - " .. tostring(context) .. "]|r " .. tostring(err))
end

--- Calls fn(...) via pcall and reports any runtime error with context.
function Utils.SafeCall(context, fn, ...)
    if type(fn) ~= "function" then
        return false
    end
    local ok, err = pcall(fn, ...)
    if not ok then
        Utils.ReportError(context, err)
        return false
    end
    return true
end
