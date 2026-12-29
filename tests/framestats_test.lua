-- Standalone: frame-time percentiles must expose hitches that the EMA hides.
local failures = 0
local function check(cond, msg)
    if not cond then failures = failures + 1 print("FAIL: " .. msg) end
end

HyperionPZ = {}
local drawFn
Events = { OnPreUIDraw = { Add = function(f) drawFn = f end } }

local ms = 1000
HyperionPZ._frameClockOverride = function() return ms end
HyperionPZ._fpsClockOverride = function() return ms / 1000 end

dofile("42/media/lua/client/HyperionPZ/FpsMeter.lua")
check(type(drawFn) == "function", "OnPreUIDraw hook registered")

local function frame(delta) ms = ms + delta drawFn() end

frame(0)                        -- prime lastMs
for _ = 1, 98 do frame(10) end  -- 980 ms of smooth 100 fps
frame(400)                      -- single 400 ms hitch -> forces report

local s = HyperionPZ.getFrameStats()
check(s ~= nil, "frame stats produced")
if s then
    check(s.worstMs >= 400, "worst frame captured, got " .. tostring(s.worstMs))
    check(s.p99ms >= 100, "p99 reflects hitch, got " .. tostring(s.p99ms))
    check(s.low1 > 0 and s.low1 < 20, "1% low collapses, got " .. tostring(s.low1))
end
local avg = HyperionPZ.getMeasuredFPS()
check(avg ~= nil and avg > 40, "EMA still healthy - the blind spot, got " .. tostring(avg))

if failures > 0 then error("framestats_test: " .. failures .. " failure(s)") end
print("framestats_test: OK")