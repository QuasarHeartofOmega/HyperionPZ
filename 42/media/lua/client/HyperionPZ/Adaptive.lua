-- HyperionPZ: adaptive mode (experimental)
-- Watches load triggers (storm, horde nearby, rain, fog, driving, low FPS) and
-- temporarily lowers expensive runtime settings in two escalation stages,
-- restoring the user's values stage by stage when the load drops.
HyperionPZ = HyperionPZ or {}
local PZ = HyperionPZ

-- ========================================================================
-- 💖 Для Саши — чтобы даже в самые тяжёлые моменты игра не подвела
-- ========================================================================

-- Build 42's Kahlua2 may expose the base `next` as nil, and calling a nil
-- global is the "Object tried to call nil" error that used to abort UI:render.
-- pairs() is used all over this mod and is always present, so use it instead.
local function tableNonEmpty(t)
    if type(t) ~= "table" then return false end
    for _ in pairs(t) do return true end
    return false
end

-- ========================================================================
-- v1.3.0: PREEMPTIVE SCALING (Solution 4) [E]
-- ========================================================================
-- Instead of waiting for FPS to actually drop, proactively downgrade settings
-- when the player enters a known "heavy" zone (e.g. city center) OR a weather
-- event is detected that precedes FPS degradation (thunderstorm/heavy rain).
-- Restores settings gradually when conditions normalize.
PZ.preemptiveEnabled = false

local PREEMPTIVE_CONFIG = {
    -- Louisville center coordinates (tile-based). Map is roughly 0-1000 x 0-700.
    -- Central Muldraugh/Milton area. Adjust per map layout.
    heavyZones = {
        { name = "louisville_center", cx = 500, cy = 350, radius = 60 },
        { name = "west_ridge_junction", cx = 250, cy = 200, radius = 35 },
    },
    -- Weather levels that trigger preemptive action
    weatherTriggers = {
        { event = "Thunderstorm", action = "downgrade", priority = 2 },
        { event = "HeavyRain", action = "downgrade", priority = 1 },
        { event = "DenseFog", action = "downgrade", priority = 1 },
    },
    -- Settings to apply in preemptive mode (same targets as adaptive cheap)
    preemptiveValues = {
        lightingFps = 5,
        puddles = 3,         -- PUD_NONE
        waterQuality = 2,
        reflections = 0,
        corpseShadows = 0,
        windEffects = 0,
        precipitation = 2,   -- never (during storm)
    },
    -- Hysteresis: stay downgraded for N seconds after leaving heavy zone
    COOLDOWN_SECONDS = 15,
    -- Restore gradually: one setting every N seconds
    RESTORE_INTERVAL = 2,
}

local preemptiveState = {
    active = false,
    zoneTriggered = false,
    weatherTriggered = false,
    savedBeforePreemptive = nil,
    lastTrigger = 0,
    lastRestore = 0,
    restoreQueue = {},
    _disabled = false,
}
PZ.preemptiveState = preemptiveState

local function inHeavyZone(px, py)
    for _, zone in ipairs(PREEMPTIVE_CONFIG.heavyZones) do
        local dx, dy = px - zone.cx, py - zone.cy
        if dx * dx + dy * dy <= zone.radius * zone.radius then
            return zone.name
        end
    end
    return nil
end

local function getWeatherTrigger()
    if type(getClimateManager) ~= "function" then return nil end
    local ok, cm = pcall(getClimateManager)
    if not ok or cm == nil then return nil end
    -- Check thunderstorm first (higher priority)
    local stormM = cm.getIsThunderStorming
    if stormM ~= nil then
        local ok2, v = pcall(stormM, cm)
        if ok2 and v == true then return "Thunderstorm" end
    end
    -- Check heavy rain intensity
    local rainM = cm.getPrecipitationIntensity
    if rainM ~= nil then
        local ok2, v = pcall(rainM, cm)
        if ok2 and type(v) == "number" and v > 0.75 then return "HeavyRain" end
    end
    -- Check fog
    local fogM = cm.getFogIntensity
    if fogM ~= nil then
        local ok2, v = pcall(fogM, cm)
        if ok2 and type(v) == "number" and v > 0.65 then return "DenseFog" end
    end
    return nil
end

function PZ.preemptiveDowngrade()
    if not PZ.preemptiveEnabled or preemptiveState._disabled then return end
    if type(getPlayer) ~= "function" then return end

    local ok, err = pcall(function()
        local player = getPlayer()
        if player == nil then return end
        local px, py = player:getX(), player:getY()
        local now = os.time()

        -- Evaluate conditions
        local zoneName = inHeavyZone(px, py)
        local weatherEvent = getWeatherTrigger()

        preemptiveState.zoneTriggered = (zoneName ~= nil)
        preemptiveState.weatherTriggered = (weatherEvent ~= nil)

        local shouldActivate = preemptiveState.zoneTriggered or preemptiveState.weatherTriggered

        if shouldActivate and not preemptiveState.active then
            -- PREEMPTIVE DOWNGRADE: act BEFORE the FPS drops
            preemptiveState.active = true
            preemptiveState.lastTrigger = now
            preemptiveState.savedBeforePreemptive = {}

            for id, cheap in pairs(PREEMPTIVE_CONFIG.preemptiveValues) do
                local def = PZ.settingsById[id]
                if def and PZ.available(def) then
                    local current = PZ.getValue(def)
                    if current ~= nil and current ~= cheap then
                        preemptiveState.savedBeforePreemptive[id] = current
                        PZ.setValue(def, cheap)
                    end
                end
            end
            PZ.saveOptions()
            print("[HyperionPZ] Preemptive downgrade activated"
                .. (zoneName and " (zone: " .. zoneName .. ")" or "")
                .. (weatherEvent and " (weather: " .. weatherEvent .. ")" or ""))

        elseif not shouldActivate and preemptiveState.active then
            -- Cooldown: don't restore immediately, wait for stability
            if now - preemptiveState.lastTrigger < PREEMPTIVE_CONFIG.COOLDOWN_SECONDS then
                return
            end
            -- Gradually restore saved settings
            if now - preemptiveState.lastRestore < PREEMPTIVE_CONFIG.RESTORE_INTERVAL then
                return
            end
            preemptiveState.lastRestore = now

            if preemptiveState.savedBeforePreemptive then
                for id, original in pairs(preemptiveState.savedBeforePreemptive) do
                    local def = PZ.settingsById[id]
                    if def and PZ.available(def) then
                        PZ.setValue(def, original)
                        preemptiveState.savedBeforePreemptive[id] = nil
                        PZ.saveOptions()
                        return  -- restore one setting per interval (smooth)
                    end
                end
            end
            -- All restored
            if not tableNonEmpty(preemptiveState.savedBeforePreemptive or {}) then
                preemptiveState.active = false
                preemptiveState.savedBeforePreemptive = nil
                print("[HyperionPZ] Preemptive settings restored")
            end
        end
    end)

    if not ok then
        preemptiveState._disabled = true
        print("[HyperionPZ] Preemptive scaling disabled due to error: " .. tostring(err))
    end
end

local HORDE_RADIUS = 35      -- tiles around the player (30-40 per design)
local HORDE_COUNT = 30       -- zombies inside the radius = "horde nearby"
local RAIN_LEVEL = 0.6
local FOG_LEVEL = 0.6
local DRIVE_SPEED = 20
local FPS_FACTOR = 0.7
local FPS_UNCAPPED = 60      -- absolute threshold when FPS is uncapped
local ENGAGE_CHECKS = 2
local DISENGAGE_CHECKS = 6
local SWITCH_COOLDOWN = 5
local ESCALATE_AFTER = 20    -- seconds of continuous low FPS -> stage 2
local DEESCALATE_CHECKS = 4  -- calm checks before stage 2 -> stage 1
local STAGE_COOLDOWN = 5
local TARGET_RESTORE_CHECKS = 3

-- cost(v): higher = more expensive. cheap: value applied under load.
-- stage2: deeper cut applied on prolonged low FPS.
local MANAGED = {
    { id = "lightingFps",    cheap = 5, cost = function(v) return v end },
    { id = "puddles",        cheap = 2, cost = function(v) return -v end, stage2 = 3 },
    { id = "puddlesQuality", cheap = 1, cost = function(v) return -v end },
    { id = "waterQuality",   cheap = 1, cost = function(v) return -v end, stage2 = 2 },
    { id = "reflections",    cheap = 0, cost = function(v) return v end },
    { id = "corpseShadows",  cheap = 0, cost = function(v) return v end },
    { id = "windEffects",    cheap = 0, cost = function(v) return v end },
}

-- targeted actions: applied only while their specific reason is active
local TARGETED = {
    r_storm = { id = "noLightning",   cheap = 1, cost = function(v) return -v end },
    r_rain  = { id = "precipitation", cheap = 1, cost = function(v) return -v end },
}

local state = {
    engaged = false, stage = 0, saved = {}, reasons = {},
    loadStreak = 0, calmStreak = 0, lastSwitch = 0, lastStageSwitch = 0,
    lastCheck = 0, fpsLowSince = 0, fpsCalmStreak = 0, targetCalm = {},
}
PZ.adaptiveState = state

local function safe(fn)
    local ok, v = pcall(fn)
    if ok then return v end
    return nil
end

-- Kahlua-safe method call: only invoke a member when it actually exists. B42's
-- Kahlua2 logs a full stack trace for a "call nil" Java exception even when the
-- call is wrapped in pcall, so probing renamed/removed engine APIs must never
-- index-then-call blindly.
local function callIf(obj, name)
    if obj == nil or obj[name] == nil then return nil end
    local ok, v = pcall(obj[name], obj)
    if ok then return v end
    return nil
end

local function hasReason(reasons, key)
    for _, r in ipairs(reasons) do if r == key then return true end end
    return false
end

-- ---- FPS reading: probe getPerformance() every ~5s, fallback to FpsMeter ----
local fpsGetter = nil
local lastProbe = 0

local function readFPS()
    local now = os.time()
    if not fpsGetter and now - lastProbe >= 5 then
        lastProbe = now
        local perf = safe(function() return getPerformance() end)
        if perf then
            -- NB: getFramerate() is the cap, NOT measured FPS - do not use it here.
            -- Index each candidate and skip nil: invoking a missing member raises a
            -- Java exception that Kahlua logs even inside pcall (console spam).
            for _, name in ipairs({ "getFPS", "getAverageFPS", "getMeasuredFPS" }) do
                local v = callIf(perf, name)
                if type(v) == "number" and v > 0 then
                    fpsGetter = name
                    break
                end
            end
        end
    end
    if fpsGetter then
        local perf = safe(function() return getPerformance() end)
        local v = perf and callIf(perf, fpsGetter)
        if type(v) == "number" and v > 0 then return v end
    end
    if PZ.getMeasuredFPS then return PZ.getMeasuredFPS() end
    return nil
end

-- ---- triggers ----
local function hordeNear()
    local player = safe(function() return getPlayer() end)
    local cell = safe(function() return getCell() end)
    if not player or not cell then return false end
    local list = callIf(cell, "getZombieList")
    if not list then return false end
    local px, py = player:getX(), player:getY()
    local r2 = HORDE_RADIUS * HORDE_RADIUS
    local n = 0
    local ok = pcall(function()
        for i = 0, list:size() - 1 do
            local z = list:get(i)
            local dx, dy = z:getX() - px, z:getY() - py
            if dx * dx + dy * dy <= r2 then
                n = n + 1
                if n >= HORDE_COUNT then return end
            end
        end
    end)
    return ok and n >= HORDE_COUNT
end

function PZ.adaptiveTriggers()
    local reasons = {}
    if hordeNear() then table.insert(reasons, "r_horde") end

    local cm = safe(function() return getClimateManager() end)
    if cm then
        if callIf(cm, "getIsThunderStorming") == true then
            table.insert(reasons, "r_storm")
        end
        local rain = callIf(cm, "getPrecipitationIntensity")
        if type(rain) == "number" and rain > RAIN_LEVEL then
            table.insert(reasons, "r_rain")
        end
        local fog = callIf(cm, "getFogIntensity")
        if type(fog) == "number" and fog > FOG_LEVEL then
            table.insert(reasons, "r_fog")
        end
    end

    local p = safe(function() return getPlayer() end)
    local vehicle = p and callIf(p, "getVehicle")
    if vehicle then
        local speed = callIf(vehicle, "getSpeed")
        if type(speed) ~= "number" or speed > DRIVE_SPEED then
            table.insert(reasons, "r_drive")
        end
    end

    local fps = readFPS()
    if fps then
        local threshold
        if PZ.getValue(PZ.settingsById.uncapped) == 1 then
            threshold = FPS_UNCAPPED
        else
            local cap = PZ.getValue(PZ.settingsById.fpsCap) or 60
            if cap <= 0 then cap = 60 end
            threshold = cap * FPS_FACTOR
        end
        if fps < threshold then table.insert(reasons, "r_fps") end
    end
    return reasons
end

-- ---- persistence of the interrupted-adaptive snapshot ----
local function persist()
    PZ.ensureLoaded()
    local copy = {}
    for id, v in pairs(state.saved) do copy[id] = v end
    PZ.cfg.adaptiveSaved = copy
    PZ.cfg.adaptiveStage = state.stage
    PZ._optsDirty = true
    PZ.saveConfig()
end

function PZ.adaptiveRestoreInterrupted()
    PZ.ensureLoaded()
    local saved = PZ.cfg.adaptiveSaved
    if not saved or not tableNonEmpty(saved) then return 0 end
    local n = 0
    for id, v in pairs(saved) do
        local def = PZ.settingsById[id]
        if def and PZ.available(def) and PZ.setValue(def, v) then n = n + 1 end
    end
    PZ.cfg.adaptiveSaved = {}
    PZ.cfg.adaptiveStage = 0
    PZ._optsDirty = true
    PZ.saveConfig()
    PZ.saveOptions()
    return n
end

-- ---- applying / restoring managed settings ----
local function applyManaged(stage)
    local changed = false
    for _, m in ipairs(MANAGED) do
        local def = PZ.settingsById[m.id]
        if def and PZ.available(def) then
            local cur = PZ.getValue(def)
            if cur ~= nil then
                local cheap = (stage == 2 and m.stage2) or m.cheap
                if m.cost(cur) > m.cost(cheap) then
                    if state.saved[m.id] == nil then state.saved[m.id] = cur end
                    if PZ.setValue(def, cheap) then changed = true end
                elseif stage == 1 and m.stage2 and state.saved[m.id] ~= nil then
                    -- de-escalation: move back toward the user's value, but not
                    -- above the stage-1 cheap value
                    local saved = state.saved[m.id]
                    if m.cost(saved) <= m.cost(m.cheap) then
                        if PZ.setValue(def, saved) then changed = true end
                        state.saved[m.id] = nil
                    elseif cur ~= m.cheap then
                        if PZ.setValue(def, m.cheap) then changed = true end
                    end
                end
            end
        end
    end
    if changed then PZ.saveOptions() end
    return changed
end

local function applyTargeted(reasons)
    local changed = false
    for reason, t in pairs(TARGETED) do
        local def = PZ.settingsById[t.id]
        if def and PZ.available(def) then
            local cur = PZ.getValue(def)
            if hasReason(reasons, reason) then
                state.targetCalm[t.id] = 0
                if cur ~= nil and t.cost(cur) > t.cost(t.cheap) then
                    if state.saved[t.id] == nil then state.saved[t.id] = cur end
                    if PZ.setValue(def, t.cheap) then changed = true end
                end
            elseif state.saved[t.id] ~= nil then
                local calm = (state.targetCalm[t.id] or 0) + 1
                state.targetCalm[t.id] = calm
                if calm >= TARGET_RESTORE_CHECKS then
                    if PZ.setValue(def, state.saved[t.id]) then changed = true end
                    state.saved[t.id] = nil
                    state.targetCalm[t.id] = nil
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
    state.stage = 1
    applyManaged(1)
    applyTargeted(state.reasons)
    state.engaged = true
    persist()
end

function PZ.adaptiveDisengage()
    if not state.engaged then return end
    local changed = false
    for id, v in pairs(state.saved) do
        local def = PZ.settingsById[id]
        if def and PZ.available(def) and PZ.setValue(def, v) then changed = true end
    end
    if changed then PZ.saveOptions() end
    state.saved = {}
    state.targetCalm = {}
    state.engaged = false
    state.stage = 0
    state.reasons = {}
    state.fpsLowSince = 0
    state.fpsCalmStreak = 0
    persist()
end

function PZ.adaptiveReset()
    PZ.adaptiveDisengage()
    state.loadStreak = 0
    state.calmStreak = 0
    state.lastSwitch = 0
    state.lastStageSwitch = 0
    state.lastCheck = 0
    state.fpsLowSince = 0
    state.fpsCalmStreak = 0
    state.targetCalm = {}
    persist()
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
    local now = PZ._adaptiveNowOverride or os.time()
    if now == state.lastCheck then return end
    state.lastCheck = now
    local reasons = PZ.adaptiveTriggers()
    state.reasons = reasons
    PZ.adaptiveEvaluate(#reasons > 0, now)

    if state.engaged then
        local hasFps = hasReason(reasons, "r_fps")
        if hasFps then
            state.fpsCalmStreak = 0
            if state.fpsLowSince == 0 then state.fpsLowSince = now end
            if state.stage == 1 and now - state.fpsLowSince >= ESCALATE_AFTER
                and now - state.lastStageSwitch >= STAGE_COOLDOWN then
                state.stage = 2
                applyManaged(2)
                state.lastStageSwitch = now
                persist()
            end
        else
            state.fpsLowSince = 0
            if state.stage == 2 then
                state.fpsCalmStreak = state.fpsCalmStreak + 1
                if state.fpsCalmStreak >= DEESCALATE_CHECKS
                    and now - state.lastStageSwitch >= STAGE_COOLDOWN then
                    state.stage = 1
                    applyManaged(1)
                    state.lastStageSwitch = now
                    state.fpsCalmStreak = 0
                    persist()
                end
            end
        end
        if applyTargeted(reasons) then persist() end
    end
end

-- user manually changed a managed setting while engaged: keep the new value
-- as the restore target and re-apply the cheap value if it is still cheaper
function PZ.onUserChanged(id, value)
    if not state.engaged then return end
    for _, m in ipairs(MANAGED) do
        if m.id == id then
            state.saved[id] = value
            local cheap = (state.stage == 2 and m.stage2) or m.cheap
            local def = PZ.settingsById[id]
            if def and m.cost(value) > m.cost(cheap) then
                PZ.setValue(def, cheap)
                PZ.saveOptions()
            end
            persist()
            return
        end
    end
    for reason, t in pairs(TARGETED) do
        if t.id == id then
            state.saved[id] = value
            if hasReason(state.reasons, reason) then
                local def = PZ.settingsById[id]
                if def and t.cost(value) > t.cost(t.cheap) then
                    PZ.setValue(def, t.cheap)
                    PZ.saveOptions()
                end
            end
            persist()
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
        if state.stage == 2 then txt = txt .. " [" .. PZ.t("adaptiveStage2") .. "]" end
        if #parts > 0 then txt = txt .. " (" .. table.concat(parts, ", ") .. ")" end
        return txt
    end
    return PZ.t("adaptiveWatch")
end
