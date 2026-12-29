-- HyperionPZ: measured FPS (EMA, legacy) + frame-time percentiles (histogram).
-- getPerformance():getFramerate() is the CAP, not measured FPS, so we count frames.
HyperionPZ = HyperionPZ or {}
local PZ = HyperionPZ

-- ---------------- legacy EMA (unchanged semantics, seconds) ----------------
local frames = 0
local windowStart = 0
local ema = nil
local ALPHA = 0.2
local defaultClock = os.time
local WINDOW = 0.5

-- ---------------- frame-time histogram (milliseconds) ----------------
-- Fixed 1 ms buckets: O(1) per frame, O(NB) once per second, zero allocation.
-- No table.sort in the hot path (expensive on Kahlua). Bucket NB is overflow.
local NB = 121
local hist = {}
for i = 1, NB do hist[i] = 0 end
local n, worst, lastMs, lastReport = 0, 0, 0, 0
local stats = { p50ms = 0, p95ms = 0, p99ms = 0, low1 = 0, worstMs = 0, samples = 0 }
local msFn = nil

local function nowMs()
    if PZ._frameClockOverride then return PZ._frameClockOverride() end
    if msFn == nil then
        if type(getTimestamp) == "function" then msFn = getTimestamp else msFn = false end
    end
    if msFn then
        local ok, v = pcall(msFn)
        if ok and type(v) == "number" then return v end
    end
    return os.time() * 1000
end

local function pct(p)
    local target, acc = n * p, 0
    for i = 1, NB do
        acc = acc + hist[i]
        if acc >= target then return i - 1 end
    end
    return NB - 1
end

-- mean frame time of the worst 1% of frames -> FPS
local function low1()
    local need, acc, wsum = n * 0.01, 0, 0
    if need < 1 then need = 1 end
    for i = NB, 1, -1 do
        local c = hist[i]
        if c > 0 then
            local take = c
            if acc + take > need then take = need - acc end
            if take <= 0 then break end
            acc = acc + take
            wsum = wsum + take * (i - 1)
            if acc >= need then break end
        end
    end
    if acc <= 0 or wsum <= 0 then return 0 end
    return 1000 / (wsum / acc)
end

local function report()
    stats.p50ms = pct(0.50)
    stats.p95ms = pct(0.95)
    stats.p99ms = pct(0.99)
    stats.low1 = low1()
    stats.worstMs = worst
    stats.samples = n
    for i = 1, NB do hist[i] = 0 end
    n, worst = 0, 0
    PZ._frameStats = stats
end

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

    local t = nowMs()
    if lastMs == 0 then lastMs = t lastReport = t return end
    local d = t - lastMs
    lastMs = t
    if d < 0 then return end
    local b = d - d % 1
    if b > NB - 2 then b = NB - 1 end
    hist[b + 1] = hist[b + 1] + 1
    n = n + 1
    if d > worst then worst = d end
    if t - lastReport >= 1000 then lastReport = t report() end
end

if Events and Events.OnPreUIDraw then
    Events.OnPreUIDraw.Add(onPreUIDraw)
end

function PZ.getMeasuredFPS() return PZ._measuredFPS end
function PZ.getMeasuredFrameTime() return PZ._measuredFrameMs end
function PZ.getFrameStats() return PZ._frameStats end