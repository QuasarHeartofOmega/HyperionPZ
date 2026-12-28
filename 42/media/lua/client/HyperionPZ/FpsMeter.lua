-- HyperionPZ: measured FPS via OnPreUIDraw frame counting + EMA smoothing.
-- getPerformance():getFramerate() is the CAP, not measured FPS, so we count frames.
HyperionPZ = HyperionPZ or {}
local PZ = HyperionPZ

local frames = 0
local windowStart = 0
local ema = nil
local ALPHA = 0.2
-- Wall clock only: standard Lua os.clock() is CPU time (would distort FPS),
-- and Kahlua's os.clock semantics are undocumented, so we do not rely on it.
-- os.time() has 1 s resolution; with WINDOW 0.5 the first sample fires at dt=1.
-- Tests inject PZ._fpsClockOverride for sub-second sampling.
local defaultClock = os.time
local WINDOW = 0.5

local function onPreUIDraw()
    frames = frames + 1
    local clock = PZ._fpsClockOverride or defaultClock
    local now = clock()
    if windowStart == 0 then windowStart = now end
    local dt = now - windowStart
    if dt >= WINDOW then
        local fps = frames / dt
        frames = 0
        windowStart = now
        if ema == nil then ema = fps else ema = ema + ALPHA * (fps - ema) end
        PZ._measuredFPS = ema
        PZ._measuredFrameMs = 1000 / math.max(ema, 0.1)
    end
end

if Events and Events.OnPreUIDraw then
    Events.OnPreUIDraw.Add(onPreUIDraw)
end

function PZ.getMeasuredFPS()
    return PZ._measuredFPS
end

function PZ.getMeasuredFrameTime()
    return PZ._measuredFrameMs
end
