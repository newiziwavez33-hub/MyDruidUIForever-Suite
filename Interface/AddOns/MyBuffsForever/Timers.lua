local _, MBF = ...

local Utils = MBF.Utils
local Timers = {}
MBF.Timers = Timers

local pairs = pairs
local GetTime = GetTime
local next = next

-- Active timed items keyed by widget frame: activeItems[widget] = auraEntry
local activeItems = {}
local timerFrame = CreateFrame("Frame", "MyBuffsForeverTimerFrame")
local elapsedAccum = 0
local FAST_INTERVAL = 0.1
local NORMAL_INTERVAL = 0.25
local currentInterval = NORMAL_INTERVAL
local isRunning = false

local function GetThresholdColor(remaining)
    local db = MBF.db
    if not db then
        return nil
    end
    local timersCfg = db.timers
    local app = db.appearance
    if remaining <= timersCfg.thresholdShort then
        return app.urgentColor
    elseif remaining <= timersCfg.thresholdMedium then
        return app.warningColor
    elseif remaining <= timersCfg.thresholdLong then
        return app.warningColor
    end
    return nil
end

local function UpdateWidgetTimer(widget, entry, now)
    if not widget or not entry then
        return false
    end

    local expiration = entry.expirationTime
    local duration = entry.duration

    -- If secret or unknown duration (0), do not compute in Lua
    if Utils.IsSecret(expiration) or Utils.IsSecret(duration) then
        if widget.timerText then
            widget.timerText:SetText("")
        end
        return false
    end

    if not duration or duration <= 0 or not expiration or expiration <= 0 then
        if widget.timerText then
            widget.timerText:SetText("")
        end
        if widget.bar and not entry.durationObject then
            widget.bar:SetMinMaxValues(0, 1)
            widget.bar:SetValue(1)
        end
        return false
    end

    local remaining = expiration - now
    if remaining <= 0 then
        if widget.timerText then
            widget.timerText:SetText("0.0s")
        end
        if widget.bar and not entry.durationObject then
            widget.bar:SetValue(0)
        end
        return false
    end

    -- Иконок в рейде может быть несколько десятков, и таймер тикает 4–10 раз
    -- в секунду. Текст меняется только когда меняется отображаемое значение,
    -- поэтому пишем его лишь при реальном изменении строки/цвета.
    if widget.timerText then
        local text = Utils.FormatTime(remaining)
        local warnColor = GetThresholdColor(remaining)
        local cr, cg, cb = 1, 1, 1
        if warnColor then cr, cg, cb = warnColor.r, warnColor.g, warnColor.b end
        local colKey = cr .. ":" .. cg .. ":" .. cb
        if widget._timerText ~= text then
            widget._timerText = text
            widget.timerText:SetText(text)
        end
        if widget._timerCol ~= colKey then
            widget._timerCol = colKey
            widget.timerText:SetTextColor(cr, cg, cb, 1)
        end
    end

    if widget.bar then
        local isSec = Utils.IsSecret(entry.duration) or Utils.IsSecret(entry.expirationTime)
        if not entry.durationObject or not isSec then
            widget.bar:SetMinMaxValues(0, duration)
            widget.bar:SetValue(remaining)
        end
    end

    if widget.UpdateThresholdColor then
        -- Пороговая рамка/подсветка тоже пересчитывается только при смене порога
        local band = (remaining <= MBF.db.timers.thresholdShort and 1)
                  or (remaining <= MBF.db.timers.thresholdMedium and 2)
                  or (remaining <= MBF.db.timers.thresholdLong and 3) or 4
        if widget._thrBand ~= band then
            widget._thrBand = band
            local c = GetThresholdColor(remaining)
            -- Выход из «предупреждающего» диапазона возвращает базовый цвет
            -- бара/рамки, а он хранится в самом виджете — поэтому при band=4
            -- просто передаём nil, виджет подставит baseBarColor.
            widget:UpdateThresholdColor(remaining, c)
        end
    end

    return true
end

local function OnUpdate(_, elapsed)
    elapsedAccum = elapsedAccum + elapsed
    if elapsedAccum < currentInterval then
        return
    end
    elapsedAccum = 0

    local now = GetTime()
    local anyActive = false
    local anyUrgent = false
    for widget, entry in pairs(activeItems) do
        if widget:IsShown() and UpdateWidgetTimer(widget, entry, now) then
            anyActive = true
            local exp = entry.expirationTime
            if exp and not Utils.IsSecret(exp) and (exp - now) <= 5.5 then
                anyUrgent = true
            end
        else
            activeItems[widget] = nil
        end
    end

    currentInterval = anyUrgent and FAST_INTERVAL or NORMAL_INTERVAL

    if not anyActive then
        timerFrame:SetScript("OnUpdate", nil)
        isRunning = false
    end
end

function Timers:Register(widget, entry)
    if not widget or not entry then
        return
    end
    if not UpdateWidgetTimer(widget, entry, GetTime()) then
        activeItems[widget] = nil
        return
    end
    activeItems[widget] = entry

    if not isRunning then
        isRunning = true
        elapsedAccum = 0
        timerFrame:SetScript("OnUpdate", OnUpdate)
    end
end

function Timers:Unregister(widget)
    if not widget then
        return
    end
    activeItems[widget] = nil
    if not next(activeItems) and isRunning then
        timerFrame:SetScript("OnUpdate", nil)
        isRunning = false
    end
end

function Timers:ClearAll()
    for widget in pairs(activeItems) do
        activeItems[widget] = nil
    end
    if isRunning then
        timerFrame:SetScript("OnUpdate", nil)
        isRunning = false
    end
end
