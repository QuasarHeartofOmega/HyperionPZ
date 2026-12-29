-- luacheck: ignore 121 122
-- v1.8.1: benchmark driver/menu-guard/cancel + FPS source lock and dedupe.
local H = dofile("tests/harness.lua")
local check, PZ = H.check, H.PZ

local savedGetPlayer = getPlayer
getPlayer = function() return nil end
PZ._player = nil
local ok, why = PZ.benchStart("perf")
check(ok == false and why == "needGame", "benchStart refuses without a loaded game")
getPlayer = savedGetPlayer
PZ._player = nil

local realTime = os.time
local fake = 100000
os.time = function() return fake end
check(PZ.benchStart("perf") == true, "benchStart in game")
fake = fake + 21 PZ.benchTick()
check(PZ.bench.phase == "settle", "baseline -> settle")
fake = fake + 6 PZ.benchTick()
check(PZ.bench.phase == "measure", "settle -> measure")
fake = fake + 21 PZ.benchTick()
check(PZ.bench.phase == "done" and PZ.bench.report ~= nil, "measure -> done with report")
PZ.bench.phase = "idle" PZ.bench.report = nil
os.time = realTime

local t = 5000
PZ._frameClockOverride = function() return t end
for i = 1, 70 do t = t + 16; H.fire("OnPreUIDraw") end
check(PZ.getMeasuredFPS() ~= nil, "EMA alive via first live source")
local s = PZ.getFrameStats()
check(s ~= nil and s.samples > 0, "histogram reports samples")
local before = s.samples
H.fire("OnPreUIDraw")
t = t + 16
H.fire("OnPostDraw")
H.fire("OnPostUIDraw")
check(PZ.getFrameStats().samples == before, "same-ms dedupe + foreign sources ignored after lock")
PZ._frameClockOverride = nil
check(H.caught == 0, "no nil-call exceptions")
H.finish()
