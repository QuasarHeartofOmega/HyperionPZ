-- HyperionPZ: adaptive mode (experimental)
-- Watches load triggers (storm, horde, rain, fog, driving, low FPS) and temporarily
-- lowers expensive runtime settings, restoring the user's values when load drops.
HyperionPZ = HyperionPZ or {}
local PZ = HyperionPZ

local HORDE_COUNT = 80
local RAIN_LEVEL = 0.6
local FOG_LEVEL = 0.6
local DRIVE_SPEED = 20
local FPS_FACTOR = 0.7
local ENGAGE_CHECKS = 2
local DISENGAGE_CHECKS = 6
local SWITCH_COOLDOWN = 5

-- cost(v): higher = more expensive. cheap: value applied under load.
local MANAGED = {
    { id = "lightingFps", cheap = 5, cost = function(v) return v end },
    { id = "puddles", cheap = 2, cost = function(v) return -v end },
    { id = "reflections", cheap = 0, cost = function(v) return v end },
    { id = "corpseShadows", cheap = 0, cost = function(v) return v end },
    { id = "windEffects", cheap = 0, cost = function(v) return v end },
}

local state = {
    engaged = false,
    saved = {},
    reasons = {},
    loadStreak = 0,
    calmStreak = 0,
    lastSwitch = 0,
    lastCheck = 0,
}
PZ.adaptiveState = state

local function safe(fn)
    local ok, v = pcall(fn)
    if ok then return v end
    return nil
end

local fpsGetter = nil
local fpsProbed = false

local function readFPS()
    if not fpsProbed then
        fpsProbed = true
        local perf = safe(function() return getPerformance() end)
        if perf then
            for _, name in ipairs({ "getFPS", "getAverageFPS", "getFramerate" }) do
                if perf[name] then
                    local v = safe(function() return perf[name](perf) end)
                    if type(v) == "number" and v > 0 then
                        fpsGetter = name
                        break
                    end
                end
            end
        end
    end
    if not fpsGetter then return nil end
    local perf = safe(function() return getPerformance() end)
    if not perf then return nil end
    local v = safe(function() return perf[fpsGetter](perf) end)
    if type(v) == "number" and v > 0 then return v end
    return nil
end

-- returns reasons table (list of localization keys), empty when calm
function PZ.adaptiveTriggers()
    local reasons = {}

    local n = safe(function() return getCell():getZombieList():size() end)
    if type(n) == "number" and n >= HORDE_COUNT then
        table.insert(reasons, "r_horde")
    end

    local cm = safe(function() return getClimateManager() end)
    if cm then
        if safe(function() return cm:getIsThunderStorming() end) == true then
            table.insert(reasons, "r_storm")
        end
        local rain = safe(function() return cm:getPrecipitationIntensity() end)
        if type(rain) == "number" and rain > RAIN_LEVEL then
            table.insert(reasons, "r_rain")
        end
        local fog = safe(function() return cm:getFogIntensity() end)
        if type(fog) == "number" and fog > FOG_LEVEL then
            table.insert(reasons, "r_fog")
        end
    end

    local vehicle = safe(function() return getPlayer():getVehicle() end)
    if vehicle then
        local speed = safe(function() return vehicle:getSpeed() end)
        if type(speed) ~= "number" or speed > DRIVE_SPEED then
            table.insert(reasons, "r_drive")
        end
    end

    local fps = readFPS()
    if fps then
        local cap = PZ.getValue(PZ.settingsById.fpsCap) or 60
        if cap <= 0 then cap = 60 end
        if fps < cap * FPS_FACTOR then
            table.insert(reasons, "r_fps")
        end
    end

    return reasons
end

local function applyManaged(cheap)
    local changed = false
    for _, m in ipairs(MANAGED) do
        local def = PZ.settingsById[m.id]
        if def and PZ.available(def) then
            local cur = PZ.getValue(def)
            if cur ~= nil then
                if cheap then
                    if m.cost(cur) > m.cost(m.cheap) then
                        state.saved[m.id] = cur
                        if PZ.setValue(def, m.cheap) then changed = true end
                    end
                else
                    local saved = state.saved[m.id]
                    if saved ~= nil and saved ~= cur then
                        if PZ.setValue(def, saved) then changed = true end
                    end
                end
            end
        end
    end
    if changed then PZ.saveOptions() end
    return changed
end

function PZ.adaptiveEngage(reasons)
    if state.engaged then
        state.reasons = reasons or state.reasons
        return
    end
    state.reasons = reasons or {}
    applyManaged(true)
    state.engaged = true
end

function PZ.adaptiveDisengage()
    if not state.engaged then return end
    applyManaged(false)
    state.saved = {}
    state.engaged = false
    state.reasons = {}
end

function PZ.adaptiveReset()
    PZ.adaptiveDisengage()
    state.loadStreak = 0
    state.calmStreak = 0
    state.lastSwitch = 0
    state.lastCheck = 0
end

-- hysteresis: engage after ENGAGE_CHECKS loaded checks, disengage after
-- DISENGAGE_CHECKS calm checks, at most one switch per SWITCH_COOLDOWN seconds
function PZ.adaptiveEvaluate(loaded, now)
    if loaded then
        state.loadStreak = state.loadStreak + 1
        state.calmStreak = 0
    else
        state.calmStreak = state.calmStreak + 1
        state.loadStreak = 0
    end
    if now - state.lastSwitch < SWITCH_COOLDOWN then return end
    if not state.engaged and state.loadStreak >= ENGAGE_CHECKS then
        PZ.adaptiveEngage(state.reasons)
        state.lastSwitch = now
    elseif state.engaged and state.calmStreak >= DISENGAGE_CHECKS then
        PZ.adaptiveDisengage()
        state.lastSwitch = now
    end
end

function PZ.adaptiveTick()
    PZ.ensureLoaded()
    if not PZ.cfg.adaptive then return end
    if not getPlayer or not getPlayer() then return end
    local now = os.time()
    if now == state.lastCheck then return end
    state.lastCheck = now
    local reasons = PZ.adaptiveTriggers()
    state.reasons = reasons
    PZ.adaptiveEvaluate(#reasons > 0, now)
end

-- user manually changed a managed setting while engaged: keep the new value
-- as the restore target and re-apply the cheap value if it is still cheaper
function PZ.onUserChanged(id, value)
    if not state.engaged then return end
    for _, m in ipairs(MANAGED) do
        if m.id == id then
            state.saved[id] = value
            local def = PZ.settingsById[id]
            if def and m.cost(value) > m.cost(m.cheap) then
                PZ.setValue(def, m.cheap)
                PZ.saveOptions()
            end
            return
        end
    end
end

function PZ.adaptiveStatusText()
    PZ.ensureLoaded()
    if not PZ.cfg.adaptive then return PZ.t("adaptiveOff") end
    if state.engaged then
        local parts = {}
        for _, r in ipairs(state.reasons) do
            table.insert(parts, PZ.t(r))
        end
        local txt = PZ.t("adaptiveActive")
        if #parts > 0 then txt = txt .. " (" .. table.concat(parts, ", ") .. ")" end
        return txt
    end
    return PZ.t("adaptiveWatch")
end
