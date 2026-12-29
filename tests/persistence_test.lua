-- HyperionPZ persistence regression suite (v1.3.3).
-- Guards the save-starvation bug: engine saveOptions() flushes must not clear
-- the config dirty flag or reset the config debounce timer, and a periodic
-- OnTick flush must guarantee eventual persistence.
local H = dofile("tests/harness.lua")
local PZ = H.PZ
local t = 1000
os.time = function() return t end -- luacheck: ignore 122

PZ.ensureLoaded()
PZ.applyPreset("ultraperf")
t = t + 20
PZ.setCustom("lightingFps", 15)
t = t + 20
PZ.saveOptions()          -- engine flush used to clear the shared dirty flag
H.fire("OnTick")          -- periodic flush must persist the config now
PZ.cfg = nil
PZ.ensureLoaded()
H.check(PZ.cfg.custom.lightingFps == 15, "custom survives engine flush + OnTick flush")

-- forced flush persists immediately, bypassing the debounce window
PZ.setCustom("fpsCap", 24)
PZ.saveConfig(true)
PZ.cfg = nil
PZ.ensureLoaded()
H.check(PZ.cfg.custom.fpsCap == 24, "forced flush persists immediately")

-- unknown ids from old configs are dropped on load; known ids kept
H.files["HyperionPZ.ini"] = "custom.smartGC=1\ncustom.fpsCap=60\norig.lightingFps=15\ninternal.bogus=1\n"
PZ.cfg = nil
PZ.ensureLoaded()
H.check(PZ.cfg.custom.smartGC == nil, "unknown custom id filtered on load")
H.check(PZ.cfg.custom.fpsCap == 60, "known custom id kept on load")
H.check(PZ.cfg.orig.lightingFps == 15, "known orig id kept on load")
H.check(PZ.cfg.internal.bogus == nil, "unknown internal id filtered on load")
H.files["HyperionPZ.ini"] = "internal.entityCulling=1\ninternal.cullDistance=65\n"
PZ.cfg = nil
PZ.ensureLoaded()
H.check(PZ.cfg.internal.entityCulling == 1, "known internal id parsed without leading dot")
H.check(PZ.cfg.internal.cullDistance == 65, "internal cullDistance parsed correctly")

-- main-menu enter forces a flush of pending changes
PZ.setCustom("waterQuality", 2)
H.fire("OnMainMenuEnter")
PZ.cfg = nil
PZ.ensureLoaded()
H.check(PZ.cfg.custom.waterQuality == 2, "OnMainMenuEnter forces pending config write")

-- v1.5.0: adaptiveFpsMetric roundtrip (valid values kept, invalid rejected)
PZ.cfg.adaptiveFpsMetric = "p95"
PZ._cfgDirty = true
PZ.saveConfig(true)
PZ.cfg = nil
PZ.ensureLoaded()
H.check(PZ.cfg.adaptiveFpsMetric == "p95", "adaptiveFpsMetric survives save/load")
H.files["HyperionPZ.ini"] = "adaptiveFpsMetric=bogus\n"
PZ.cfg = nil
PZ.ensureLoaded()
H.check(PZ.cfg.adaptiveFpsMetric == "low1", "invalid adaptiveFpsMetric falls back to low1")

-- v1.7.0: stats-horde thresholds roundtrip
PZ.cfg.adaptiveChasingCount = 12
PZ.cfg.adaptiveCloseCount = 25
PZ._cfgDirty = true
PZ.saveConfig(true)
PZ.cfg = nil
PZ.ensureLoaded()
H.check(PZ.cfg.adaptiveChasingCount == 12, "adaptiveChasingCount survives save/load")
H.check(PZ.cfg.adaptiveCloseCount == 25, "adaptiveCloseCount survives save/load")

H.finish()
