-- HyperionPZ diagnostic for the animation-LOD experiment.
-- Question: can Kahlua2 WRITE public static fields of PerformanceSettings?
-- The mod probes this at OnGameBoot (PZ.probeStaticWrites); this script gives
-- a per-field report. Run IN GAME (debug console / dofile), never in CI.
-- Every write is restored. Gate: write=true AND after~=before -> LOD usable.
local function probeClass(className, fields)
    local ok, cls = pcall(require, className)
    if not ok or cls == nil then
        ok, cls = pcall(require, (className:gsub("/", ".")))
    end
    if not ok or cls == nil then
        print("[HyperionPZ][probe] require failed: " .. className)
        return
    end
    for _, name in ipairs(fields) do
        local before = cls[name]
        local tb = type(before)
        if tb ~= "number" and tb ~= "boolean" then
            print(("[HyperionPZ][probe] %s.%s: unreadable (%s)"):format(className, name, tb))
        else
            local target
            if tb == "boolean" then target = not before else target = before + 1 end
            local okW = pcall(function() cls[name] = target end)
            local after = cls[name]
            pcall(function() cls[name] = before end)
            print(("[HyperionPZ][probe] %s.%s: write=%s before=%s after=%s restored=%s"):format(
                className, name, tostring(okW), tostring(before), tostring(after), tostring(cls[name])))
        end
    end
end

probeClass("zombie/core/PerformanceSettings", {
    "baseStaticAnimFramerate",
    "animationSkip",
    "interpolateAnims",
    "numberZombiesBlended",
    "zombieAnimationSpeedFalloffCount",
    "zombieBonusFullspeedFalloff",
})

-- lightingQuality was removed in 1.4.1 as "dead B41"; B42 javadoc still lists
-- getLightingQuality/setLightingQuality. Re-probe before deciding to re-add.
local okP, perf = pcall(getPerformance)
if okP and perf ~= nil then
    local g = perf.getLightingQuality
    print("[HyperionPZ][probe] getLightingQuality present: " .. tostring(g ~= nil))
    if g ~= nil then
        local okG, v = pcall(g, perf)
        print("[HyperionPZ][probe] lightingQuality value: " .. tostring(okG and v))
    end
else
    print("[HyperionPZ][probe] getPerformance unavailable")
end
print("[HyperionPZ][probe] done - see console.txt")
