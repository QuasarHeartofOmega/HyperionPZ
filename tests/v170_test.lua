-- v1.7.0: preemptive removal, roof wiring, drift guard, zoom clamp, stats horde,
-- RU fallback (escaped UTF-8 == JSON), ASCII source, bench machine, LOD gate.
dofile("tests/harness.lua")
local H = HyperionTest
local PZ = H.PZ

-- preemptive fully removed
H.check(PZ.settingsById.preemptiveScaling == nil, "preemptiveScaling setting removed")
H.check(PZ.preemptiveDowngrade == nil, "preemptiveDowngrade removed")
H.check(PZ.preemptiveState == nil, "preemptiveState removed")
H.check(PZ.internalDefaults.preemptiveScaling == nil, "internal default removed")
for name, p in pairs(PZ.presets) do
    H.check(p.preemptiveScaling == nil, "preset " .. name .. " has no preemptiveScaling")
end

-- newRoofHiding wired
local roof = PZ.settingsById.newRoofHiding
H.check(roof ~= nil and roof.get == "getNewRoofHiding", "newRoofHiding setting exists")
H.check(PZ.presets.ultraperf.newRoofHiding == 0, "ultraperf disables roof hiding")
H.check(PZ.presets.perf.newRoofHiding == 0, "perf disables roof hiding")

-- drift guard (the 38-vs-36 bug must never recur)
do
    local f = assert(io.open("42/mod.info", "rb"))
    local info = f:read("*a") f:close()
    local n = tonumber(string.match(info, "(%d+) settings"))
    H.check(n == #PZ.settings, "mod.info count == #settings (" .. tostring(n) .. "/" .. #PZ.settings .. ")")
end

-- RU fallback: escaped strings must byte-equal the JSON, source pure ASCII
do
    local f = assert(io.open("42/media/lua/client/HyperionPZ/Strings.lua", "rb"))
    local src = f:read("*a") f:close()
    local ascii = true
    for i = 1, #src do if src:byte(i) >= 128 then ascii = false break end end
    H.check(ascii, "Strings.lua source is pure ASCII")
    H.check(PZ.L.ru ~= PZ.L.en, "ru is no longer an alias of en")
    local mismatch = 0
    for k, v in pairs(H.trans.RU) do
        local bare = k:gsub("^IGUI_HyperionPZ_", "")
        if PZ.L.ru[bare] ~= v then mismatch = mismatch + 1 end
    end
    H.check(mismatch == 0, "RU fallback byte-equals JSON (" .. mismatch .. " mismatches)")
    -- fallback path: getText returns the key -> PZ.t must yield Russian
    local realGetText = _G.getText
    _G.getText = function(k) return k end
    PZ.invalidateLang()
    H.core.language = "Russian"
    H.check(PZ.t("title") == H.trans.RU["IGUI_HyperionPZ_title"], "PZ.t falls back to RU when engine has no translation")
    _G.getText = realGetText
    PZ.invalidateLang()
end

-- zoom clamp: engage -> stage 2 clamps to 125, de-escalation restores strings
PZ.ensureLoaded()
PZ.cfg.adaptive = true
local ORIG_ZOOM = "50;75;125;150;175;200"
H.check(PZ.getValue(PZ.settingsById.zoomLimit) == 200, "zoom starts at max 200")
local realGetFrameStats = PZ.getFrameStats
PZ.getFrameStats = function() return { low1 = 10, p95ms = 100 } end
PZ.adaptiveEngage({ "r_fps" })
H.check(PZ.adaptiveState.stage == 1, "engaged at stage 1")
H.check(PZ.getValue(PZ.settingsById.zoomLimit) == 200, "stage 1 does not clamp zoom")
PZ._adaptiveNowOverride = 1000
PZ.adaptiveTick()
PZ._adaptiveNowOverride = 1021
PZ.adaptiveTick()
H.check(PZ.adaptiveState.stage == 2, "escalated to stage 2")
H.check(PZ.getValue(PZ.settingsById.zoomLimit) == 125, "zoom clamped to 125 at stage 2")
H.check(PZ.cfg.adaptiveSaved.zoomLimit == 200, "original zoom persisted")
PZ.getFrameStats = function() return { low1 = 100, p95ms = 10 } end
PZ._adaptiveNowOverride = 1022 PZ.adaptiveTick()
PZ._adaptiveNowOverride = 1023 PZ.adaptiveTick()
PZ._adaptiveNowOverride = 1024 PZ.adaptiveTick()
PZ._adaptiveNowOverride = 1025 PZ.adaptiveTick()
PZ._adaptiveNowOverride = 1026 PZ.adaptiveTick()
H.check(PZ.adaptiveState.stage == 1, "de-escalated to stage 1")
H.check(H.store.zoom2x == ORIG_ZOOM, "engine zoom strings restored")
H.check(PZ.adaptiveState.saved.zoomLimit == nil, "zoom save slot cleared")
PZ.adaptiveReset()
PZ._adaptiveNowOverride = nil

-- stats-first horde
local realGetPlayer = _G.getPlayer
_G.getPlayer = function()
    return {
        getX = function() return 1000 end,
        getY = function() return 1000 end,
        getVehicle = function() return nil end,
        getStats = function()
            return {
                getNumChasingZombies = function() return 12 end,
                getNumVeryCloseZombies = function() return 0 end,
            }
        end,
    }
end
PZ._player = nil
H.setZombies(0, 0)
local function hasHorde()
    for _, r in ipairs(PZ.adaptiveTriggers()) do
        if r == "r_horde" then return true end
    end
    return false
end
H.check(hasHorde(), "stats chasing >= 10 triggers horde with empty zombie list")
_G.getPlayer = realGetPlayer
PZ._player = nil
H.setZombies(30, 10)
H.check(hasHorde(), "radius scan fallback triggers horde")
H.setZombies(0, 0)

-- bench machine (os.time patched)
PZ.getFrameStats = realGetFrameStats
local realTime = os.time
local T = 5000
os.time = function() return T end -- luacheck: ignore 122
H.check(PZ.benchStart("perf") == true, "bench starts")
H.check(PZ.bench.phase == "baseline", "bench baseline phase")
T = 5020 PZ.benchTick()
H.check(PZ.bench.phase == "settle", "bench applied preset after baseline")
H.check(PZ.cfg.preset == "perf", "bench preset applied")
T = 5025 PZ.benchTick()
H.check(PZ.bench.phase == "measure", "bench measure phase")
T = 5045 PZ.benchTick()
H.check(PZ.bench.phase == "done", "bench done")
H.check(PZ.bench.report ~= nil and #PZ.bench.report >= 3, "bench report built")
H.check(H.files["HyperionPZ_bench.log"] ~= nil, "bench log written")
PZ.bench.phase = "idle" PZ.bench.report = nil
os.time = realTime -- luacheck: ignore 122

-- LOD gate: harness require has no PerformanceSettings -> unavailable, no crash
PZ.probeStaticWrites()
H.check(PZ._staticWriteOk == false, "LOD gate closed when class unreachable")
H.check(PZ.available(PZ.settingsById.animFramerate) == false, "LOD row unavailable")
H.check(PZ.getValue(PZ.settingsById.animFramerate) == nil, "LOD getValue nil when gated")
-- simulate a write-capable class
PZ._lodClass = { baseStaticAnimFramerate = 30, animationSkip = 0, interpolateAnims = true }
PZ._staticWriteOk = true
PZ.invalidateAvailability()
H.check(PZ.available(PZ.settingsById.animFramerate) == true, "LOD row available when writes OK")
H.check(PZ.setValue(PZ.settingsById.animFramerate, 10) == true, "LOD setValue roundtrip")
H.check(PZ.getValue(PZ.settingsById.animFramerate) == 10, "LOD read-back")
H.check(PZ.setValue(PZ.settingsById.animInterp, 0) == true, "LOD bool write")
H.check(PZ.getValue(PZ.settingsById.animInterp) == 0, "LOD bool read-back")
PZ._lodClass = nil PZ._staticWriteOk = false
PZ.invalidateAvailability()

H.finish()
