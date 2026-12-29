-- HyperionPZ: measured FPS (EMA) + frame-time percentiles (histogram).
-- getPerformance():getFramerate() is the CAP, not measured FPS, so we count frames.
-- v1.7.0: the EMA window uses the millisecond clock (getTimestamp). os.time has
-- 1 s granularity, so the old 0.5 s window actually sampled once per second.
HyperionPZ = HyperionPZ or {}
local PZ = HyperionPZ

-- ---------------- EMA (ms clock, 500 ms window) ----------------
local frames = 0
local windowStart = 0
local ema = nil
local ALPHA = 0.2
local WINDOW_MS = 500

-- ---------------- frame-time histogram (milliseconds) ----------------
-- Fixed 1 ms buckets: O(1) per frame, O(NB) once per second, zero allocation.
-- No table.sort in the hot path (expensive on Kahlua). Bucket NB is overflow.
local NB = 121
local hist = {}
for i = 1, NB do hist[i] = 0 end
local n, worst, lastMs, lastReport = 0, 0, 0, 0
local stats = { p50ms = 0, p95ms = 0, p99ms = 0, low1 = 0, worstMs = 0, samples = 0 }
local msFn = nil

local msFnDirect = nil
local function nowMs()
    if PZ._frameClockOverride then return PZ._frameClockOverride() end
    if msFnDirect then return msFnDirect() end
    if msFn == nil then
        if type(getTimestamp) == "function" then msFn = getTimestamp else msFn = false end
    end
    if msFn then
        local ok, v = pcall(msFn)
        if ok and type(v) == "number" then
            msFnDirect = msFn
            return v
        end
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
    local suspect = false
    if PZ.getValue and PZ.settingsById and PZ.settingsById.uiFbo then
        if PZ.getValue(PZ.settingsById.uiFbo) == 1 then
            local cap = PZ.getValue(PZ.settingsById.uiFps) or 0
            if cap > 0 and ema and math.abs(ema - cap) <= 2
                and (stats.p99ms - stats.p50ms) <= 4 then
                suspect = true
            end
        end
    end
    stats.uiClockSuspect = suspect
    if suspect and not PZ._suspectWarned then
        PZ._suspectWarned = true
        print("[HyperionPZ] FPS meter may be reading the UI render clock (uiFbo). If adaptive over-triggers, set adaptiveFpsTrigger=0 in HyperionPZ.ini")
    end
    PZ._frameStats = stats
end

-- v1.8.1: multi-source frame counting. OnPreUIDraw alone proved unreliable
-- (builds where the event never fires leave the meter dead). The first source
-- to fire wins and is the only one counted; world render (OnPostDraw) reflects
-- true world FPS and is immune to UI FBO throttling. Same-ms dedupe.
local frameSource = nil
local lastFrameMs = -1
local function onFrame(source)
    local t = nowMs()
    if frameSource == nil then
        frameSource = source
        print("[HyperionPZ] frame source: " .. source)
    elseif source ~= frameSource then
        return
    end
    if t == lastFrameMs then return end
    lastFrameMs = t
    frames = frames + 1
    if windowStart == 0 then windowStart = t end
    local dt = t - windowStart
    if dt >= WINDOW_MS then
        local fps = frames * 1000 / dt
        frames = 0
        windowStart = t
        if ema == nil then ema = fps else ema = ema + ALPHA * (fps - ema) end
        PZ._measuredFPS = ema
        PZ._measuredFrameMs = 1000 / math.max(ema, 0.1)
    end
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

local function regFrame(name)
    if Events and Events[name] then
        Events[name].Add(function() onFrame(name) end)
    end
end
regFrame("OnPostDraw")
regFrame("OnPreUIDraw")
regFrame("OnPostUIDraw")

local watchdogT0 = nil
if Events and Events.OnTick then
    Events.OnTick.Add(function()
        if frameSource ~= nil or PZ._noFrameWarned then return end
        local now = os.time()
        if watchdogT0 == nil then watchdogT0 = now return end
        if now - watchdogT0 >= 5 then
            PZ._noFrameWarned = true
            print("[HyperionPZ] no render frame events firing; FPS meter unavailable on this build")
        end
    end)
end

function PZ.getMeasuredFPS() return PZ._measuredFPS end
function PZ.getMeasuredFrameTime() return PZ._measuredFrameMs end
function PZ.getFrameStats() return PZ._frameStats end

-- v1.7.0: clear the histogram between benchmark phases. The stats table is
-- reused in place; callers must copy fields before keeping a snapshot.
function PZ.resetFrameStats()
    for i = 1, NB do hist[i] = 0 end
    n, worst = 0, 0
    lastMs = 0
    stats.p50ms = 0 stats.p95ms = 0 stats.p99ms = 0
    stats.low1 = 0 stats.worstMs = 0 stats.samples = 0
    stats.uiClockSuspect = false
    PZ._frameStats = stats
end
