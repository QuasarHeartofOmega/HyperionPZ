-- HyperionPZ v1.4.0 regression suite:
-- settings mapping hardening, accessor routing/fallback, A-Life compatibility,
-- zero-stutter pooling, config-driven adaptive thresholds, debugMode logging.
local H = dofile("tests/harness.lua")
local check, PZ, store = H.check, H.PZ, H.store

check(PZ.version == "1.7.0", "PZ.version bumped to 1.7.0")

-- ------------------------------------------- v1.4.2: language + zoom + restart
PZ.ensureLoaded()
check(PZ.uiLanguage() == "ru", "uiLanguage follows getOptionLanguageName (Build 42)")

local zoomOrigStore = store.zoom2x
store.zoom2x = ""
PZ.cfg.zoomOrig1x, PZ.cfg.zoomOrig2x = nil, nil
check(PZ.getZoomLimit() == 0, "empty zoomLevels2x = engine defaults = no limit")
check(PZ.setZoomLimit(150) == true and store.zoom2x == "150;125;100;75;50;25",
    "zoom limiter expands engine defaults before filtering")
check(PZ.getZoomLimit() == 150, "zoom limit readable after filtering defaults")
check(PZ.setZoomLimit(0) == true and store.zoom2x == "",
    "zoom limit off restores the empty (default) string")
PZ.cfg.zoomOrig1x, PZ.cfg.zoomOrig2x = nil, nil
store.zoom2x = zoomOrigStore

PZ.pendingRestart = {}
store.puddles = 3
PZ.setCustom("puddles", 1)
check(PZ.pendingRestart.puddles == true, "puddles: leaving None flags a restart")
PZ.pendingRestart = {}
store.puddles = 0
PZ.setCustom("puddles", 1)
check(PZ.pendingRestart.puddles == nil, "puddles: All -> GroundWithRuts needs no restart")
PZ.pendingRestart = {}
store.skybox = 1
PZ.setCustom("skybox", 0)
check(PZ.pendingRestart.skybox == true, "skybox change flags a restart")
PZ.pendingRestart = {}
store.reflections = true
PZ.setCustom("reflections", 0)
check(PZ.pendingRestart.reflections == true, "reflections change flags a restart")

-- ------------------------------------------------ accessor fallback + logs
-- A nil accessor object must fall back to the other confirmed engine object
-- (positive routing checked both ways) and never raise a Kahlua nil-call
-- exception (H.caught delta zero).
local caught = H.caught
local savedGetPerformance = getPerformance
local savedGetCore = getCore

PZ._resetAccessorCaches()
getPerformance = nil
H.core.getFogQuality = function(self) return 1 end
check(PZ.getValue(PZ.settingsById.fogQuality) == 1,
    "fogQuality falls back to getCore() when getPerformance() unavailable")
H.core.getFogQuality = nil
check(PZ.getValue(PZ.settingsById.fogQuality) == nil,
    "fogQuality: fallback object without member -> nil, logged not silent")
check(PZ.setValue(PZ.settingsById.fogQuality, 2) == false,
    "fogQuality: setValue refuses without setter, no silent Java call")
getPerformance = savedGetPerformance

PZ._resetAccessorCaches()
getCore = nil
H.perf.getMaxActiveRagdolls = function(self) return 50 end
check(PZ.getValue(PZ.settingsById.ragdolls) == 50,
    "ragdolls falls back to getPerformance() when getCore() unavailable")
H.perf.getMaxActiveRagdolls = nil
check(PZ.getValue(PZ.settingsById.ragdolls) == nil,
    "ragdolls: fallback object without member -> nil, logged not silent")
getCore = savedGetCore
PZ._resetAccessorCaches()
check(H.caught == caught, "accessor fallback never invokes a nil function")

-- ------------------------------------------------------- texture mapping
-- B42 getters may return a 0..4 tier index OR raw pixels; getValue must
-- normalize to pixels, setValue must convert pixels back to a tier index.
local rawTex = nil
H.core.getOptionMaxTextureSize = function(self) return rawTex end
H.core.setOptionMaxTextureSize = function(self, v) rawTex = v end
local def = PZ.settingsById.maxTex
rawTex = 1
check(PZ.getValue(def) == 256, "maxTex tier 1 -> 256 px")
rawTex = 3
check(PZ.getValue(def) == 1024, "maxTex tier 3 -> 1024 px")
rawTex = 4
check(PZ.getValue(def) == 2048, "maxTex tier 4 -> 2048 px")
rawTex = 0
check(PZ.getValue(def) == nil, "maxTex legacy tier 0 rejected")
rawTex = 2048
check(PZ.getValue(def) == nil, "maxTex raw pixel value rejected (B42.23 stores tiers)")
rawTex = "3"
check(PZ.getValue(def) == 1024, "maxTex numeric string coerced (hard type check)")
check(PZ.setValue(def, 512) == true and rawTex == 2, "maxTex 512 px -> tier 2")
check(PZ.setValue(def, 2048) == true and rawTex == 4, "maxTex 2048 px -> tier 4")
check(PZ.setValue(def, "1024") == true and rawTex == 3, "maxTex string pixels coerced")
check(PZ.setValue(def, 3) == false, "maxTex raw tier no longer accepted")
check(PZ.setValue(def, "abc") == false, "maxTex non-numeric refused")
check(PZ.setValue(def, 100) == false, "maxTex out-of-range value refused")
check(PZ.setValue(def, 4096) == false, "maxTex above-top value refused")

local rawVeh = 1
H.core.getOptionMaxVehicleTextureSize = function(self) return rawVeh end
H.core.setOptionMaxVehicleTextureSize = function(self, v) rawVeh = v end
check(PZ.getValue(PZ.settingsById.maxVehTex) == 256, "maxVehTex tier 1 -> 256 px")
check(PZ.setValue(PZ.settingsById.maxVehTex, 2048) == true and rawVeh == 4,
    "maxVehTex 2048 px -> tier 4")

-- ------------------------------------------------------------- routing
-- ragdolls live on Core, fogQuality on PerformanceSettings.
check(H.core.getMaxActiveRagdolls ~= nil and H.perf.getMaxActiveRagdolls == nil,
    "ragdolls accessors exist on Core only")
check(H.perf.getFogQuality ~= nil and H.core.getFogQuality == nil,
    "fogQuality accessors exist on PerformanceSettings only")
check(PZ.setValue(PZ.settingsById.ragdolls, 10) == true and store.ragdolls == 10,
    "ragdolls applied through getCore()")
check(PZ.setValue(PZ.settingsById.fogQuality, 2) == true and store.fogQuality == 2,
    "fogQuality applied through getPerformance()")

-- ------------------------------------------------- zero-stutter pooling
PZ.ensureLoaded()
local r1 = PZ.adaptiveTriggers()
local r2 = PZ.adaptiveTriggers()
check(r1 == r2, "adaptiveTriggers reuses one pooled reasons table")

-- ------------------------------------------- config-driven thresholds
PZ.cfg.adaptiveHordeCount = 5
H.setZombies(5, 10)
local function has(reasons, key)
    for _, r in ipairs(reasons) do if r == key then return true end end
    return false
end
check(has(PZ.adaptiveTriggers(), "r_horde"), "horde threshold read from config (5)")
PZ.cfg.adaptiveHordeCount = 30
check(not has(PZ.adaptiveTriggers(), "r_horde"), "default horde threshold restored (30)")
H.setZombies(0, 0)

store.uncapped = true
PZ._measuredFPS = 55
PZ.cfg.adaptiveFpsUncapped = 50
check(not has(PZ.adaptiveTriggers(), "r_fps"), "uncapped FPS threshold read from config (50)")
PZ.cfg.adaptiveFpsUncapped = 60
check(has(PZ.adaptiveTriggers(), "r_fps"), "uncapped FPS threshold 60 triggers at 55")
store.uncapped = false
PZ._measuredFPS = nil

-- ---------------------------------------------------- A-Life detection
local modList = { "SomeMod", { getName = function(self) return "Project A-LIFE" end }, "Another" }
getActivatedMods = function()
    return {
        size = function(self) return #modList end,
        get = function(self, i) return modList[i + 1] end,
    }
end
PZ.detectALife()
check(PZ.hasALife == true, "A-LIFE detected via object entry getName()")
modList = { "ProjectA-Life" }
PZ.detectALife()
check(PZ.hasALife == true, "A-LIFE detected via string mod id")
modList = { { getId = function(self) return "ALife" end } }
PZ.detectALife()
check(PZ.hasALife == true, "A-LIFE detected via getId() fallback")
modList = { "SuperMod", "OtherMod" }
PZ.detectALife()
check(PZ.hasALife == false, "no false positive without A-LIFE")
modList = { "ProjectA-LIFE" }
H.fire("OnGameBoot")
check(PZ.hasALife == true, "OnGameBoot wires detection")

-- one-time chat notice
local chatLines = {}
ISChat = { addLineInChat = function(msg, channel) table.insert(chatLines, msg) end }
H.fire("OnGameStart")
check(#chatLines == 1 and string.find(chatLines[1], "Project A%-LIFE") ~= nil,
    "A-LIFE chat notice sent once on game start")
check(string.find(chatLines[1], "^%[HyperionPZ%]") == 1, "chat notice prefixed [HyperionPZ]")
H.fire("OnGameStart")
check(#chatLines == 1, "chat notice is one-time")

-- ------------------------------------------- A-Life priority logic culling
local t = 5000
os.time = function() return t end -- luacheck: ignore 122
local flags = {}
local worldZombies = {
    { getX = function(self) return 1100 end, getY = function(self) return 1000 end,
      getZ = function(self) return 0 end,
      setUpdateOnlyWhenVisible = function(self, v) flags.far = v end },
    { getX = function(self) return 1010 end, getY = function(self) return 1000 end,
      getZ = function(self) return 0 end,
      setUpdateOnlyWhenVisible = function(self, v) flags.near = v end },
}
getCell = function()
    return {
        getZombieList = function(self)
            return {
                size = function(self) return #worldZombies end,
                get = function(self, i) return worldZombies[i + 1] end,
            }
        end,
        raycastLOS = function(self, ...) return false end,
    }
end
getSoundManager = function()
    return { getSoundEmitters = function(self)
        return { size = function(self) return 0 end, get = function(self, i) return nil end }
    end }
end
PZ._cell = nil
PZ._player = nil
PZ.cullingState.enabled = true
PZ.cullingState._disabled = false
PZ.cullingState.lastTick = 0
PZ.hasALife = true

caught = H.caught
PZ.entityCullingTick()                     -- t=5000, phase 2 -> suppressed
check(flags.far == true, "A-Life: far zombie suppressed in off-phase")
check(flags.near == false, "A-Life: near zombie explicitly released")
t = 5001
PZ.entityCullingTick()                     -- phase 0 -> active window
check(flags.far == false, "A-Life: far zombie updates in 1s active window")
t = 5002
PZ.entityCullingTick()                     -- phase 1 -> suppressed
check(flags.far == true, "A-Life: duty cycle returns to suppression")
t = 5004
PZ.entityCullingTick()                     -- phase 0 -> active again
check(flags.far == false, "A-Life: never permanently disabled (x3 interval)")
check(H.caught == caught, "culling duty cycle raises no Kahlua exception")

-- aggressive mode unchanged when A-LIFE absent (v1.3.4 behavior)
PZ.hasALife = false
t = 5007
PZ.entityCullingTick()
check(flags.far == true, "aggressive culling suppresses far zombie")
t = 5008
PZ.entityCullingTick()
check(PZ.cullingState.lastTick == 5008, "aggressive culling keeps 1s interval")
check(flags.far == true, "aggressive suppression stays permanent")

-- ------------------------------------------------------- debugMode log
local ts = 0
getTimestamp = function() ts = ts + 1 return ts end
PZ.cfg.debugMode = true
PZ.cfg.adaptive = true
PZ._adaptiveNowOverride = 6000
PZ.adaptiveTick()
t = 6000
PZ.entityCullingTick()
PZ.debugClose()
local log = H.files["HyperionPZ_debug.log"]
check(log ~= nil and string.find(log, "adaptiveTick") ~= nil,
    "debugMode logs adaptiveTick timing to HyperionPZ_debug.log")
check(string.find(log, "entityCullingTick") ~= nil,
    "debugMode logs entityCullingTick timing")
check(string.find(log, "ms") ~= nil, "debug log lines carry millisecond timings")
PZ._adaptiveNowOverride = nil
PZ.cfg.adaptive = false

-- ------------------------------------------- new config keys roundtrip
PZ.cfg.debugMode = false
PZ.cfg.adaptiveHordeCount = 42
PZ.cfg.adaptiveFpsFactor = 0.5
PZ.saveConfig(true)
PZ.cfg = nil
PZ.ensureLoaded()
check(PZ.cfg.debugMode == false, "debugMode persisted (off)")
check(PZ.cfg.adaptiveHordeCount == 42, "adaptiveHordeCount persisted")
check(PZ.cfg.adaptiveFpsFactor == 0.5, "adaptiveFpsFactor persisted")
check(PZ.cfg.adaptiveHordeRadius == 35 and PZ.cfg.adaptiveEscalateAfter == 20,
    "remaining adaptive thresholds keep defaults")

H.finish()
