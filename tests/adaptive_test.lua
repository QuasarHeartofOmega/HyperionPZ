-- HyperionPZ adaptive state machine tests
local H = dofile("tests/harness.lua")
local check, PZ, store = H.check, H.PZ, H.store
local state = PZ.adaptiveState

PZ.ensureLoaded()
PZ.cfg.adaptive = true
PZ.applyPreset("balance")
PZ.adaptiveReset()

local function has(reasons, key)
    for _, r in ipairs(reasons) do if r == key then return true end end
    return false
end

-- trigger detection
H.setZombies(30, 10)
H.climate.storm = true; H.climate.rain = 0.8; H.climate.fog = 0.7
H.player.vehicle = { getSpeed = function(self) return 40 end }
PZ._measuredFPS = 20
local reasons = PZ.adaptiveTriggers()
check(has(reasons, "r_horde"), "horde trigger (30 zombies within 35 tiles)")
check(has(reasons, "r_storm"), "storm trigger")
check(has(reasons, "r_rain"), "rain trigger")
check(has(reasons, "r_fog"), "fog trigger")
check(has(reasons, "r_drive"), "driving trigger")
check(has(reasons, "r_fps"), "low FPS trigger")

H.setZombies(30, 100)
check(not has(PZ.adaptiveTriggers(), "r_horde"), "far zombies are not a nearby horde")
H.setZombies(0, 0)
H.climate.storm = false; H.climate.rain = 0; H.climate.fog = 0
H.player.vehicle = nil
PZ._measuredFPS = 60
check(#PZ.adaptiveTriggers() == 0, "calm when no triggers")

-- uncapped uses absolute threshold 60
store.uncapped = true
PZ._measuredFPS = 55
check(has(PZ.adaptiveTriggers(), "r_fps"), "uncapped: 55 < 60 triggers")
PZ._measuredFPS = 65
check(not has(PZ.adaptiveTriggers(), "r_fps"), "uncapped: 65 >= 60 calm")
store.uncapped = false
PZ._measuredFPS = 60

-- hysteresis engage
PZ.adaptiveReset()
PZ.applyPreset("balance")
store.lightingFps = 15
state.reasons = { "r_fps" }
PZ.adaptiveEvaluate(true, 100)
check(state.engaged == false, "no engage on first loaded check")
PZ.adaptiveEvaluate(true, 101)
check(state.engaged == true, "engaged after 2 loaded checks")
check(store.lightingFps == 5, "adaptive lowered lightingFps")
check(store.corpseShadows == false, "adaptive disabled corpse shadows")
check(state.saved.lightingFps == 15, "user value saved for restore")
check(PZ.cfg.adaptiveSaved.lightingFps == 15, "adaptiveSaved persisted on engage")

-- disengage after 6 calm checks (cooldown respected)
for t = 102, 106 do PZ.adaptiveEvaluate(false, t) end
check(state.engaged == true, "still engaged before 6 calm checks")
PZ.adaptiveEvaluate(false, 107)
check(state.engaged == false, "disengaged after 6 calm checks")
check(store.lightingFps == 15, "user value restored")
check(store.corpseShadows == true, "corpse shadows restored")
check(next(PZ.cfg.adaptiveSaved) == nil, "adaptiveSaved cleared on disengage")

-- targeted storm / rain actions
PZ.adaptiveReset()
PZ.applyPreset("balance")
PZ.adaptiveEngage({ "r_storm", "r_rain" })
check(store.noLightning == true, "storm targets lightning flashes")
check(store.precipitation == 2, "rain targets precipitation rendering")
check(state.saved.noLightning == 0 and state.saved.precipitation == 1, "targeted originals saved")
PZ.adaptiveDisengage()
check(store.noLightning == false and store.precipitation == 1, "targeted values restored")

-- never raises above user's value
PZ.adaptiveReset()
store.lightingFps = 5
state.reasons = { "r_fps" }
PZ.adaptiveEvaluate(true, 200)
PZ.adaptiveEvaluate(true, 201)
check(state.engaged == true, "engaged again")
check(store.lightingFps == 5, "already-cheap value untouched")
check(state.saved.lightingFps == nil, "nothing saved for already-cheap value")

-- user edit while engaged becomes the new restore target
PZ.setCustom("lightingFps", 10)
check(store.lightingFps == 5, "cheap value re-applied after user edit")
PZ.adaptiveDisengage()
check(store.lightingFps == 10, "user's new value restored, not the old one")

-- two-stage escalation on prolonged low FPS
PZ.adaptiveReset()
PZ.applyPreset("balance")
PZ._measuredFPS = 20
H.setZombies(0, 0)
for t = 1000, 1021 do
    PZ._adaptiveNowOverride = t
    PZ.adaptiveTick()
end
check(state.engaged == true and state.stage == 2, "escalated to stage 2 after 20s low FPS")
check(store.puddles == 1, "stage 2: puddles untouched (restart-coupled, no longer managed)")
check(store.waterQuality == 2, "stage 2: water low")
check(store.fogQuality == 2, "stage 2: fog legacy")
check(PZ.getValue(PZ.settingsById.zoomLimit) == 125, "stage 2: far zoom clamped to 125")
check(PZ.cfg.adaptiveStage == 2, "stage persisted")

-- staged return: stage 2 -> stage 1 -> full restore
PZ._measuredFPS = 60
for t = 1022, 1026 do
    PZ._adaptiveNowOverride = t
    PZ.adaptiveTick()
end
check(state.stage == 1, "de-escalated to stage 1 after calm")
check(store.waterQuality == 1, "stage 1 restores water toward user value")
check(store.fogQuality == 1, "stage 1 restores fog toward user value")
check(PZ.getValue(PZ.settingsById.zoomLimit) == 0, "zoom clamp released (limiter off)")
PZ._adaptiveNowOverride = 1027
PZ.adaptiveTick()
check(state.engaged == false, "fully disengaged after calm streak")
check(store.puddles == 1 and store.lightingFps == 15, "user values fully restored")
PZ._adaptiveNowOverride = nil

-- interrupted adaptive restored on next game start
PZ.adaptiveReset()
PZ.applyPreset("balance")
state.reasons = { "r_fps" }
PZ.adaptiveEvaluate(true, 2000)
PZ.adaptiveEvaluate(true, 2001)
check(state.engaged == true and PZ.cfg.adaptiveSaved.lightingFps == 15, "engaged + persisted")
-- simulate game restart: config reloaded from ini, state fresh
PZ.saveConfig(true)
PZ.cfg = nil
state.engaged = false
state.saved = {}
PZ.ensureLoaded()
check(PZ.cfg.adaptiveSaved.lightingFps == 15, "adaptiveSaved survived restart via ini")
local n = PZ.adaptiveRestoreInterrupted()
check(n > 0 and store.lightingFps == 15, "restoreInterrupted returns user values")
check(next(PZ.cfg.adaptiveSaved) == nil, "adaptiveSaved cleared after restore")

-- reset clears state
PZ.adaptiveReset()
check(state.engaged == false and state.loadStreak == 0, "reset clears state")

H.finish()
