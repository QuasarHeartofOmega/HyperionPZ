-- HyperionPZ: settings engine, presets, persistence
HyperionPZ = HyperionPZ or {}

-- ========================================================================
-- 💖 Для Саши — чтобы даже в самые тяжёлые моменты игра не подвела
-- ========================================================================
local PZ = HyperionPZ

PZ.version = "1.8.1"
PZ.configFile = "HyperionPZ.ini"

-- Never hand a nil value to pcall(): on Kahlua2 (Build 42) BaseLib.pcall raises
-- "Object tried to call nil in pcall" as a java.lang.RuntimeException BEFORE it
-- can protect anything, and KahluaThread dumps a full stack trace to console.txt.
local okCore, JavaCore = false, nil
if type(require) == "function" then
    okCore, JavaCore = pcall(require, "zombie/core/Core")
    if not okCore or not JavaCore then
        okCore, JavaCore = pcall(require, "zombie.core.Core")
    end
end
if not okCore then JavaCore = nil end

local function const(name, fallback)
    if JavaCore then
        local ok, v = pcall(function() return JavaCore[name] end)
        if ok and type(v) == "number" then return v end
    end
    return fallback
end

local SKY_STATIC = const("iPerfSkybox_Static", 2)
local SKY_MEDIUM = const("iPerfSkybox_Medium", 1)
local SKY_HIGH = const("iPerfSkybox_High", 0)
local PUD_ALL = const("iPerfPuddles_All", 0)
local PUD_RUTS = const("iPerfPuddles_GroundWithRuts", 1)
local PUD_GROUND = const("iPerfPuddles_GroundOnly", 2)
local PUD_NONE = const("iPerfPuddles_None", 3)

-- kind: "bool" (0/1), "int" (one of values) or "zoom" (special string-array option)
-- src: "core" = getCore(), "perf" = getPerformance()
-- restart: change only takes effect after game restart
-- restartFrom: restart only needed when moving away from that value
PZ.groups = { "lighting", "world", "zombies", "textures", "system", "performance", "animations" }

PZ.settings = {
    { id = "lightingFps", group = "lighting", kind = "int", src = "perf",
      get = "getLightingFPS", set = "setLightingFPS",
      values = { 5, 10, 15, 20, 25, 30, 45, 60 },
      labels = { "5", "10", "15", "20", "25", "30", "45", "60" } },
    { id = "skybox", group = "lighting", kind = "int", restart = true,
      get = "getPerfSkybox", set = "setPerfSkybox",
      values = { SKY_STATIC, SKY_MEDIUM, SKY_HIGH }, labels = { "staticSky", "medium", "high" } },
    { id = "reflections", group = "lighting", kind = "bool", restart = true,
      get = "getPerfReflections", set = "setPerfReflections" },
    { id = "fogQuality", group = "lighting", kind = "int", src = "perf",
      get = "getFogQuality", set = "setFogQuality",
      values = { 0, 1, 2 }, labels = { "high", "medium", "legacy" } },
    { id = "corpseShadows", group = "lighting", kind = "bool",
      get = "getOptionCorpseShadows", set = "setOptionCorpseShadows" },
    { id = "bloodDecals", group = "lighting", kind = "int",
      get = "getOptionBloodDecals", set = "setOptionBloodDecals",
      values = { 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10 },
      labels = { "0%", "10%", "20%", "30%", "40%", "50%", "60%", "70%", "80%", "90%", "100%" } },
    { id = "noLightning", group = "lighting", kind = "bool",
      get = "getOptionDisableLightningDuringStorms", set = "setOptionDisableLightningDuringStorms" },
    { id = "searchModeEffect", group = "lighting", kind = "int",
      get = "getOptionSearchModeOverlayEffect", set = "setOptionSearchModeOverlayEffect",
      values = { 1, 2, 3, 4 }, labels = { "blurDesat", "blurOnly", "desatOnly", "noEffect" } },

    { id = "waterQuality", group = "world", kind = "int", src = "perf",
      get = "getWaterQuality", set = "setWaterQuality",
      values = { 0, 1, 2 }, labels = { "high", "medium", "low" } },
    { id = "puddles", group = "world", kind = "int", restart = true, restartFrom = PUD_NONE,
      get = "getPerfPuddles", set = "setPerfPuddles",
      values = { PUD_ALL, PUD_RUTS, PUD_GROUND, PUD_NONE },
      labels = { "all", "groundRuts", "groundOnly", "noPuddles" } },
    { id = "puddlesQuality", group = "world", kind = "int", src = "perf",
      get = "getPuddlesQuality", set = "setPuddlesQuality",
      values = { 0, 1, 2 }, labels = { "high", "medium", "low" } },
    { id = "precipitation", group = "world", kind = "int",
      get = "getOptionRenderPrecipitation", set = "setOptionRenderPrecipitation",
      values = { 1, 2, 3 }, labels = { "always", "outdoors", "never" } },
    { id = "windEffects", group = "world", kind = "bool",
      get = "getOptionDoWindSpriteEffects", set = "setOptionDoWindSpriteEffects" },
    { id = "doorEffects", group = "world", kind = "bool",
      get = "getOptionDoDoorSpriteEffects", set = "setOptionDoDoorSpriteEffects" },
    { id = "containerOutline", group = "world", kind = "bool",
      get = "getOptionDoContainerOutline", set = "setOptionDoContainerOutline" },
    { id = "items3d", group = "world", kind = "bool",
      get = "isOption3DGroundItem", set = "setOption3DGroundItem" },
    { id = "newRoofHiding", group = "world", kind = "bool", src = "perf",
      get = "getNewRoofHiding", set = "setNewRoofHiding" },

    { id = "tieredUpdates", group = "zombies", kind = "bool",
      get = "getOptionTieredZombieUpdates", set = "setOptionTieredZombieUpdates" },
    -- ragdolls live on zombie.core.Core (getCore), NOT on PerformanceSettings
    { id = "ragdolls", group = "zombies", kind = "int", src = "core",
      get = "getMaxActiveRagdolls", set = "setMaxActiveRagdolls",
      values = { 5, 10, 15, 20, 25, 30, 45, 60 }, labels = { "5", "10", "15", "20", "25", "30", "45", "60" } },
    { id = "physicsHit", group = "zombies", kind = "bool",
      get = "getOptionUsePhysicsHitReaction", set = "setOptionUsePhysicsHitReaction" },

    { id = "compression", group = "textures", kind = "bool", restart = true,
      get = "getOptionTextureCompression", set = "setOptionTextureCompression" },
    { id = "maxTex", group = "textures", kind = "int", restart = true, texSize = true,
      get = "getOptionMaxTextureSize", set = "setOptionMaxTextureSize",
      values = { 256, 512, 1024, 2048 }, labels = { "256", "512", "1024", "2048" } },
    { id = "maxVehTex", group = "textures", kind = "int", restart = true, texSize = true,
      get = "getOptionMaxVehicleTextureSize", set = "setOptionMaxVehicleTextureSize",
      values = { 256, 512, 1024, 2048 }, labels = { "256", "512", "1024", "2048" } },
    { id = "mipmaps", group = "textures", kind = "bool",
      get = "getOptionModelTextureMipmaps", set = "setOptionModelTextureMipmaps" },
    { id = "simpleClothing", group = "textures", kind = "int",
      get = "getOptionSimpleClothingTextures", set = "setOptionSimpleClothingTextures",
      values = { 1, 2, 3 }, labels = { "off", "zombiesOnly", "playersZombies" } },
    { id = "simpleWeapon", group = "textures", kind = "bool",
      get = "getOptionSimpleWeaponTextures", set = "setOptionSimpleWeaponTextures" },
    { id = "highResPlacedItems", group = "textures", kind = "bool",
      get = "getOptionHighResPlacedItems", set = "setOptionHighResPlacedItems" },

    { id = "uiFbo", group = "system", kind = "bool",
      get = "getOptionUIFBO", set = "setOptionUIFBO" },
    { id = "uiFps", group = "system", kind = "int",
      get = "getOptionUIRenderFPS", set = "setOptionUIRenderFPS",
      values = { 10, 15, 20, 25, 30 }, labels = { "10", "15", "20", "25", "30" } },
    { id = "fpsCap", group = "system", kind = "int", src = "perf",
      get = "getFramerate", set = "setFramerate",
      values = { 24, 30, 45, 55, 60, 75, 90, 95, 120, 165, 240, 244 },
      labels = { "24", "30", "45", "55", "60", "75", "90", "95", "120", "165", "240", "244" } },
    { id = "uncapped", group = "system", kind = "bool", src = "perf",
      get = "isFramerateUncapped", set = "setFramerateUncapped" },
    { id = "vsync", group = "system", kind = "bool",
      get = "getOptionVSync", set = "setOptionVSync" },
    { id = "zoomLimit", group = "system", kind = "zoom",
      get = "getOptionZoomLevels2x", set = "setOptionZoomLevels2x",
      values = { 0, 100, 125, 150, 175, 200, 225 },
      labels = { "off", "100%", "125%", "150%", "175%", "200%", "225%" } },

    -- v1.3.0: internal performance features (src = "internal" -- stored in cfg, not engine)
    { id = "entityCulling", group = "performance", kind = "bool", src = "internal", experimental = true,
      get = "getInternal", set = "setInternal" },
    { id = "uiThrottle", group = "performance", kind = "bool", src = "internal",
      get = "getInternal", set = "setInternal" },
    { id = "cullDistance", group = "performance", kind = "int", src = "internal", experimental = true,
      get = "getInternal", set = "setInternal",
      values = { 60, 70, 80, 90, 100 },
      labels = { "60", "70", "80", "90", "100" } },
    -- v1.7.0: animation LOD via public static fields of PerformanceSettings.
    -- Experimental, opt-in, restart-flagged until live reads are proven in game.
    -- Availability is gated by the boot-time write probe (PZ.probeStaticWrites).
    { id = "animFramerate", group = "animations", kind = "int", src = "lod", restart = true, experimental = true,
      field = "baseStaticAnimFramerate", values = { 5, 10, 15, 20, 30 }, labels = { "5", "10", "15", "20", "30" } },
    { id = "animSkip", group = "animations", kind = "int", src = "lod", restart = true, experimental = true,
      field = "animationSkip", values = { 0, 1, 2, 3 }, labels = { "0", "1", "2", "3" } },
    { id = "animInterp", group = "animations", kind = "bool", src = "lod", restart = true, experimental = true,
      field = "interpolateAnims" },
}

local TEX_PX = { [1] = 256, [2] = 512, [3] = 1024, [4] = 2048 }
local TEX_TIER = { [256] = 1, [512] = 2, [1024] = 3, [2048] = 4 }

PZ.settingsById = {}
for _, def in ipairs(PZ.settings) do PZ.settingsById[def.id] = def end

PZ.presetOrder = { "ultraperf", "perf", "balance", "quality", "ultraquality" }

PZ.presets = {
    ultraperf = {
        lightingFps = 5, skybox = SKY_STATIC, reflections = 0, fogQuality = 2,
        corpseShadows = 0, bloodDecals = 2, noLightning = 1,
        waterQuality = 2, puddles = PUD_NONE, puddlesQuality = 2, precipitation = 2,
        windEffects = 0, doorEffects = 0, containerOutline = 1, items3d = 0, newRoofHiding = 0,
        tieredUpdates = 1, ragdolls = 5, physicsHit = 0,
        compression = 1, maxTex = 512, maxVehTex = 256,
        mipmaps = 1, simpleClothing = 3, simpleWeapon = 1, highResPlacedItems = 0,
        searchModeEffect = 4,
        uiFbo = 1, uiFps = 15, fpsCap = 60, uncapped = 0, vsync = 0, zoomLimit = 0, entityCulling = 0, uiThrottle = 1, cullDistance = 60,
    },
    perf = {
        lightingFps = 10, skybox = SKY_STATIC, reflections = 0, fogQuality = 1,
        corpseShadows = 0, bloodDecals = 4, noLightning = 1,
        waterQuality = 1, puddles = PUD_GROUND, puddlesQuality = 2, precipitation = 2,
        windEffects = 0, doorEffects = 1, containerOutline = 1, items3d = 0, newRoofHiding = 0,
        tieredUpdates = 1, ragdolls = 10, physicsHit = 0,
        compression = 1, maxTex = 512, maxVehTex = 512,
        mipmaps = 1, simpleClothing = 2, simpleWeapon = 1, highResPlacedItems = 0,
        searchModeEffect = 4,
        uiFbo = 1, uiFps = 20, fpsCap = 60, uncapped = 0, vsync = 0, zoomLimit = 0, entityCulling = 0, uiThrottle = 1, cullDistance = 60,
    },
    balance = {
        lightingFps = 15, skybox = SKY_MEDIUM, reflections = 0, fogQuality = 1,
        corpseShadows = 1, bloodDecals = 6, noLightning = 0,
        waterQuality = 1, puddles = PUD_RUTS, puddlesQuality = 1, precipitation = 1,
        windEffects = 1, doorEffects = 1, containerOutline = 1, items3d = 1,
        tieredUpdates = 1, ragdolls = 20, physicsHit = 1,
        compression = 1, maxTex = 512, maxVehTex = 512,
        mipmaps = 1, simpleClothing = 1, simpleWeapon = 0, highResPlacedItems = 1,
        searchModeEffect = 1,
        uiFbo = 1, uiFps = 20, fpsCap = 60, uncapped = 0, vsync = 0, zoomLimit = 0, entityCulling = 0, uiThrottle = 1, cullDistance = 60,
    },
    quality = {
        lightingFps = 20, skybox = SKY_HIGH, reflections = 1, fogQuality = 0,
        corpseShadows = 1, bloodDecals = 8, noLightning = 0,
        waterQuality = 0, puddles = PUD_ALL, puddlesQuality = 0, precipitation = 1,
        windEffects = 1, doorEffects = 1, containerOutline = 1, items3d = 1,
        tieredUpdates = 1, ragdolls = 45, physicsHit = 1,
        compression = 1, maxTex = 1024, maxVehTex = 1024,
        mipmaps = 1, simpleClothing = 1, simpleWeapon = 0, highResPlacedItems = 1,
        searchModeEffect = 1,
        uiFbo = 1, uiFps = 25, fpsCap = 120, uncapped = 0, vsync = 0, zoomLimit = 0, entityCulling = 0, uiThrottle = 1, cullDistance = 60,
    },
    ultraquality = {
        lightingFps = 30, skybox = SKY_HIGH, reflections = 1, fogQuality = 0,
        corpseShadows = 1, bloodDecals = 10, noLightning = 0,
        waterQuality = 0, puddles = PUD_ALL, puddlesQuality = 0, precipitation = 1,
        windEffects = 1, doorEffects = 1, containerOutline = 1, items3d = 1,
        tieredUpdates = 1, ragdolls = 60, physicsHit = 1,
        compression = 1, maxTex = 2048, maxVehTex = 2048,
        mipmaps = 1, simpleClothing = 1, simpleWeapon = 0, highResPlacedItems = 1,
        searchModeEffect = 1,
        uiFbo = 1, uiFps = 30, fpsCap = 244, uncapped = 0, vsync = 0, zoomLimit = 0, entityCulling = 0, uiThrottle = 1, cullDistance = 60,
    },
}

PZ.cfg = nil
PZ.pendingRestart = {}

-- Internal state for performance features (persisted as cfg.internal.*)
PZ.internalDefaults = {
    entityCulling = 0,
    uiThrottle = 1,
    cullDistance = 60,
}

function PZ:getInternal(id)
    PZ.ensureLoaded()
    if PZ.cfg.internal and PZ.cfg.internal[id] ~= nil then
        return PZ.cfg.internal[id]
    end
    return PZ.internalDefaults[id] or 0
end

function PZ:setInternal(id, value)
    PZ.ensureLoaded()
    if not PZ.cfg.internal then PZ.cfg.internal = {} end
    PZ.cfg.internal[id] = value
    PZ._cfgDirty = true
    PZ.saveConfig()
    -- Sync runtime state
    if id == "entityCulling" then PZ.cullingState.enabled = (value == 1); PZ.cullingState._disabled = false end
    if id == "cullDistance" then PZ.cullingState.CULL_DISTANCE = math.max(60, tonumber(value) or 60) end
    if id == "uiThrottle" then PZ.uiThrottleEnabled = (value == 1) end
    return true
end

-- Adaptive hooks (Adaptive.lua loads BEFORE Core.lua alphabetically): never overwrite.
PZ.adaptiveReset = PZ.adaptiveReset or function() end
PZ.onUserChanged = PZ.onUserChanged or function(id, value) end
PZ.adaptiveRestoreInterrupted = PZ.adaptiveRestoreInterrupted or function() return 0 end

-- v1.4.0 zero-stutter: getCore()/getPerformance() are process-lifetime
-- singletons (zombie.core.Core / zombie.core.PerformanceSettings). Resolve them
-- once and reuse; hot paths (UI render, PZ.t, adaptive/culling ticks) must
-- never call the globals per frame. The cache refills lazily when nil.
local _coreCache = nil
local _perfCache = nil

local function coreObj()
    if _coreCache ~= nil then return _coreCache end
    if type(getCore) ~= "function" then return nil end
    local ok, core = pcall(getCore)
    if ok and core ~= nil then _coreCache = core return core end
    return nil
end

local function perfObj()
    if _perfCache ~= nil then return _perfCache end
    if type(getPerformance) ~= "function" then return nil end
    local ok, perf = pcall(getPerformance)
    if ok and perf ~= nil then _perfCache = perf return perf end
    return nil
end

function PZ.perfRef()
    return perfObj()
end

-- Player/cell are session objects: cached at OnGameStart, refreshed once per
-- second from the OnTick gate (covers respawn), filled lazily when nil.
function PZ.playerRef()
    if PZ._player ~= nil then return PZ._player end
    if type(getPlayer) ~= "function" then return nil end
    local ok, p = pcall(getPlayer)
    if ok and p ~= nil then PZ._player = p return p end
    return nil
end

function PZ.cellRef()
    if PZ._cell ~= nil then return PZ._cell end
    if type(getCell) ~= "function" then return nil end
    local ok, c = pcall(getCell)
    if ok and c ~= nil then PZ._cell = c return c end
    return nil
end

function PZ.refreshSessionRefs()
    if type(getPlayer) == "function" then
        local ok, p = pcall(getPlayer)
        if ok and p ~= nil then PZ._player = p else PZ._player = nil end
    end
    if type(getCell) == "function" then
        local ok, c = pcall(getCell)
        if ok and c ~= nil then PZ._cell = c else PZ._cell = nil end
    end
end

-- One clear console line per problem (available() probes run every UI frame;
-- an unguarded print here would spam console.txt exactly like the old
-- nil-call traces did). Never a silent refusal.
local _accessWarned = {}

local _availCache = {}
local _availGen = 0

function PZ.invalidateAvailability()
    _availGen = _availGen + 1
end

local function warnOnce(key, msg)
    if _accessWarned[key] then return end
    _accessWarned[key] = true
    print("[HyperionPZ] " .. msg)
end

local _langDetect = nil
PZ._lodClass = nil
PZ._staticWriteOk = false

local function isRussian(lv)
    return lv == "ru" or string.find(lv, "russian", 1, true) ~= nil
end

-- Test hook (harness swaps engine globals between scenarios): drop the
-- singleton caches so the next access re-resolves them.
function PZ._resetAccessorCaches()
    _coreCache = nil
    _perfCache = nil
    _availGen = _availGen + 1
    _langDetect = nil
    PZ._langCache = nil
end

function PZ.detectLang()
    if _langDetect ~= nil then return _langDetect end
    local lang = "en"
    local core = coreObj()
    if core ~= nil then
        local m = core.getOptionLanguageName
        if m ~= nil then
            local ok, name = pcall(m, core)
            if ok and type(name) == "string" and isRussian(string.lower(name)) then
                lang = "ru"
            end
        end
    end
    _langDetect = lang
    return lang
end

function PZ.invalidateLang()
    _langDetect = nil
    PZ._langCache = nil
end

function PZ.getLang()
    return PZ.detectLang()
end

-- Localization: getTextOrNull does NOT work in Build 42 (it is gone from the
-- Kahlua base library), so it must never be called -- doing so is what made the
-- settings window show raw IGUI_HyperionPZ_... keys. Translate through
-- getText(), and treat "returns the key itself" as "no translation" (PZ does
-- that when the table has no entry for the key). Then fall back to the ASCII
-- English strings in Strings.lua, and only then to the raw key.
-- Every engine function is existence-checked BEFORE pcall(): pcall(nil, ...) is
-- exactly the "Object tried to call nil in pcall" crash from console.txt.
-- Game language probe: on some B42 setups the engine never loads the mod's
-- Translate files, so getText() returns the raw key and the bundled fallback
-- must follow the game language itself instead of always showing English.
function PZ.uiLanguage()
    if PZ._langCache then return PZ._langCache end
    local lang = "en"
    if type(getCore) == "function" then
        local ok, core = pcall(getCore)
        if ok and core ~= nil then
            -- Build 42 has no Core.getOptionLanguage(); the engine exposes
            -- Core.getOptionLanguageName() ("Russian", "English", ...).
            local m = core.getOptionLanguageName
            if m ~= nil then
                local ok2, v = pcall(m, core)
                if ok2 and type(v) == "string" and v ~= "" then
                    local lv = string.lower(v)
                    if isRussian(lv) then
                        lang = "ru"
                    else
                        lang = string.sub(lv, 1, 2)
                    end
                end
            end
        end
    end
    if not (PZ.L and PZ.L[lang]) then lang = "en" end
    PZ._langCache = lang
    return lang
end


-- v1.4.0: when the declared accessor object is unavailable, fall back to the
-- other confirmed engine object (Core <-> PerformanceSettings) instead of
-- silently refusing; log the fallback once per setting. Lighting quality is
-- read/written through getPerformance(), ragdolls through getCore().
local function accessorObj(def)
    if def.src == "internal" then
        PZ.ensureLoaded()
        return PZ
    end
    if def.src == "perf" then
        local obj = perfObj()
        if obj ~= nil then return obj end
        obj = coreObj()
        if obj ~= nil then
            warnOnce(def.id .. ":fallback", "getPerformance() unavailable for '" .. def.id
                .. "'; falling back to getCore()")
            return obj
        end
        warnOnce(def.id .. ":noobj", "no accessor for '" .. def.id
            .. "': getPerformance() and getCore() unavailable")
        return nil
    end
    local obj = coreObj()
    if obj ~= nil then return obj end
    obj = perfObj()
    if obj ~= nil then
        warnOnce(def.id .. ":fallback", "getCore() unavailable for '" .. def.id
            .. "'; falling back to getPerformance()")
        return obj
    end
    warnOnce(def.id .. ":noobj", "no accessor for '" .. def.id
        .. "': getCore() and getPerformance() unavailable")
    return nil
end

-- Availability probe: INDEX the getter and check it for nil BEFORE calling it.
-- On Build 42's Kahlua2, invoking a member that does not exist
-- (obj[def.get](obj)) raises a java.lang.RuntimeException ("Object tried to
-- call nil") that KahluaThread.flushErrorMessage logs with a full stack trace
-- EVEN when the call is wrapped in pcall. Because PZ.available() runs once per
-- setting on every UI render frame, that produced hundreds of console stack
-- traces and aborted the render pcall early (the settings list and right
-- column never drew). Indexing a missing member returns nil without throwing
-- (the same proven pattern PZ.getValue/PZ.setValue rely on), so checking for
-- nil first never triggers the exception. Mirrors getValue exactly.
-- Availability is session-stable: the engine API set does not change while the
-- game runs. Probe once per generation instead of once per setting per frame.
-- Index the member BEFORE calling it (Kahlua2 nil-call guard, unchanged).
function PZ.available(def)
    if def.src == "lod" then
        return PZ._staticWriteOk == true and PZ._lodClass ~= nil and PZ._lodClass[def.field] ~= nil
    end
    if not def.get then return false end
    if def.src == "internal" then
        if def.id == "entityCulling" or def.id == "cullDistance" then
            if PZ.cullingState and PZ.cullingState._vzmProbed ~= true then PZ.probeVirtualize() end
            return PZ.cullingState ~= nil and PZ.cullingState._apiOk == true
        end
        return true
    end
    local c = _availCache[def.id]
    if c ~= nil and c.gen == _availGen then return c.v end
    local v = false
    local obj = accessorObj(def)
    if obj then
        local m = obj[def.get]
        if m ~= nil then
            local ok = pcall(m, obj)
            v = ok
        end
    end
    if c == nil then c = {} _availCache[def.id] = c end
    c.gen = _availGen
    c.v = v
    return v
end

-- ---- far zoom limiter (string-array option "50;75;125;150;...") ----
local function readZoomStrings()
    local core = coreObj()
    if core == nil then return "", "" end
    local m = core.getOptionZoomLevels2x
    local s = ""
    if m ~= nil then
        local ok, val = pcall(m, core)
        if ok and type(val) == "string" then s = val end
    end
    return s, s
end

-- Empty zoomLevels2x means "all engine levels enabled" (25..250 percents,
-- MultiTextureFBO2.zoomLevelsDefault in Build 42).
local ZOOM_DEFAULT = "250;225;200;175;150;125;100;75;50;25"

local function maxZoomLevel(s)
    if s == "" then return 250 end
    local m = 0
    for num in string.gmatch(s, "%d+") do
        local v = tonumber(num)
        if v and v > m then m = v end
    end
    return m
end

local function filterZoom(s, limit)
    local out = {}
    for num in string.gmatch(s, "%d+") do
        local v = tonumber(num)
        if v and v <= limit then table.insert(out, tostring(v)) end
    end
    return table.concat(out, ";")
end

function PZ.getZoomLimit()
    PZ.ensureLoaded()
    local s1, s2 = readZoomStrings()
    if PZ.cfg.zoomOrig1x and s1 == PZ.cfg.zoomOrig1x and s2 == PZ.cfg.zoomOrig2x then return 0 end
    local m = math.max(maxZoomLevel(s1), maxZoomLevel(s2))
    if m >= 250 then return 0 end  -- full engine range = limiter off
    for _, v in ipairs(PZ.settingsById.zoomLimit.values) do
        if v == m then return v end
    end
    return 0
end

function PZ.setZoomLimit(value)
    PZ.ensureLoaded()
    local core = coreObj()
    if core == nil then return false end

    local mGet = core.getOptionZoomLevels2x
    if mGet == nil then return false end
    
    if not PZ.cfg.zoomOrig1x then
        local s1, s2 = readZoomStrings()
        PZ.cfg.zoomOrig1x, PZ.cfg.zoomOrig2x = s1, s2
    end
    local s1, s2 = PZ.cfg.zoomOrig1x, PZ.cfg.zoomOrig2x or ""
    if value ~= 0 then
        local base = s1
        if base == "" then base = ZOOM_DEFAULT end
        s1 = filterZoom(base, value)
        s2 = s1
    end
    
    local mSet = core.setOptionZoomLevels2x
    local mChanged = core.zoomLevelsChanged
    
    local ok = true
    if mSet ~= nil then
        ok = pcall(mSet, core, s1)
    end
    if mChanged ~= nil then
        pcall(mChanged, core)
    end
    return ok
end

function PZ.getValue(def)
    if def.kind == "zoom" then return PZ.getZoomLimit() end
    if def.src == "lod" then
        if not PZ.available(def) then return nil end
        local v = PZ._lodClass[def.field]
        if def.kind == "bool" then return (v == true or v == 1) and 1 or 0 end
        if type(v) ~= "number" then return nil end
        return math.floor(v + 0.5)
    end
    if def.src == "internal" then
        PZ.ensureLoaded()
        local v = PZ.cfg.internal and PZ.cfg.internal[def.id] or PZ.internalDefaults[def.id] or 0
        if def.kind == "bool" then return (v == 1) and 1 or 0 end
        return v
    end
    local obj = accessorObj(def)
    if not obj then return nil end
    local m = obj[def.get]
    if m == nil then
        warnOnce(def.id .. ":get", "getter '" .. def.get .. "' missing for '" .. def.id .. "'")
        return nil
    end
    local ok, v = pcall(m, obj)
    if not ok then return nil end
    if def.kind == "bool" then
        if v == true or v == 1 then return 1 end
        return 0
    end
    -- Hard type check: Java may hand back a number or a numeric string.
    v = tonumber(v)
    if v == nil then return nil end
    -- B42 stores texture size as a 1..4 tier index (1->256, 2->512, 3->1024,
    -- 4->2048). Values outside the table must not reach the UI.
    if def.texSize then
        v = TEX_PX[v]
        if v == nil then return nil end
    end
    return math.floor(v + 0.5)
end

function PZ.setValue(def, value)
    if def.kind == "zoom" then
        local ok = PZ.setZoomLimit(value)
        if ok then PZ._optsDirty = true end
        return ok
    end
    if def.src == "lod" then
        if not PZ.available(def) then return false end
        local arg = value
        if def.kind == "bool" then
            arg = (value == 1)
        else
            arg = tonumber(value)
            if arg == nil then return false end
        end
        local ok = pcall(function() PZ._lodClass[def.field] = arg end)
        if not ok then return false end
        local back = PZ.getValue(def)
        if back ~= nil and back ~= value then return false end
        PZ._optsDirty = true
        return true
    end
    if def.src == "internal" then
        return PZ:setInternal(def.id, value)
    end
    local obj = accessorObj(def)
    if not obj then return false end
    if not def.set then return false end
    local m = obj[def.set]
    if m == nil then
        warnOnce(def.id .. ":set", "setter '" .. def.set .. "' missing for '" .. def.id .. "'")
        return false
    end
    local requested = value
    local arg = value
    if def.kind == "bool" then
        arg = (value == 1)
        requested = arg and 1 or 0
    else
        -- Hard type check before any Java call: refuse non-numeric input.
        arg = tonumber(value)
        if arg == nil then
            warnOnce(def.id .. ":type", "non-numeric value for '" .. def.id .. "': " .. tostring(value))
            return false
        end
        requested = arg
        if def.texSize then
            -- Pixels -> 1..4 tier index; anything else is rejected, never
            -- clamped into a wrong tier silently.
            arg = TEX_TIER[arg]
            if arg == nil then return false end
        end
    end
    local ok = pcall(m, obj, arg)
    if not ok then return false end
    local back = PZ.getValue(def)
    if back ~= nil and back ~= requested then return false end
    PZ._optsDirty = true
    return true
end

PZ._optsDirty = false      -- engine options pending saveOptions()
PZ._cfgDirty = false       -- HyperionPZ.ini pending saveConfig()
PZ._lastOptFlush = 0
PZ._lastCfgFlush = 0
local FLUSH_INTERVAL = 15  -- seconds; separate timers so engine flushes cannot starve config writes

function PZ.saveOptions(force)
    if not PZ._optsDirty then return end
    local now = os.time()
    if not force and (now - PZ._lastOptFlush) < FLUSH_INTERVAL then return end
    local core = coreObj()
    if core == nil then return end
    local m = core.saveOptions
    if m ~= nil then
        pcall(m, core)
        PZ._optsDirty = false
        PZ._lastOptFlush = now
    end
end

-- Eventual-persistence guarantee: called from OnTick (1 s gate) and forced on
-- return to the main menu. Engine flushes can no longer starve config writes.
function PZ.flushDirty(force)
    if PZ._cfgDirty then PZ.saveConfig(force) end
    if PZ._optsDirty then PZ.saveOptions(force) end
end

-- ---- config file I/O (Build 42 ModStorage ONLY) ----
-- Build 42 reports getFileReader()/getFileWriter() as deprecated:
--   "mod HyperionPZ calls getFileReader at Core.lua:NNN;
--    use getModStorage():reader(name) instead"
-- so the legacy globals are gone from this file completely. Per-mod files now
-- live in Zomboid/mod_storage/HyperionPZ/ and are reached only through
-- getModStorage(). Every member is indexed before it is called, because on
-- Kahlua2 invoking a missing member (or passing nil to pcall) raises
-- "Object tried to call nil" and spams console.txt with a stack trace.
local function modStorage()
    if type(getModStorage) ~= "function" then return nil end
    local ok, st = pcall(getModStorage)
    if ok and st ~= nil then return st end
    return nil
end

local function storageCall(st, method, ...)
    if st == nil then return nil end
    local m = st[method]
    if m == nil then return nil end
    local ok, v = pcall(m, st, ...)
    if ok then return v end
    return nil
end

-- Returns a reader (readLine/close) or nil when there is nothing to read.
function PZ.configReader()
    local st = modStorage()
    if st == nil then return nil end
    if st.reader == nil then return nil end
    -- exists() may be missing on some builds; storageCall then returns nil and
    -- reader() below decides on its own whether the file is there.
    if storageCall(st, "exists", PZ.configFile) == false then return nil end
    return storageCall(st, "reader", PZ.configFile)
end

-- Returns a writer (write/close) or nil. append=false truncates the file.
function PZ.configWriter(append)
    local st = modStorage()
    if st == nil then return nil end
    local method = append and "appender" or "writer"
    if st[method] == nil then return nil end
    return storageCall(st, method, PZ.configFile)
end

-- ---- v1.4.0 debug diagnostics ----
-- debugMode=true in HyperionPZ.ini logs adaptiveTick/entityCullingTick timing
-- (getTimestamp, ms) to Zomboid/mod_storage/HyperionPZ/HyperionPZ_debug.log.
-- The writer is opened once per session and closed on return to the main
-- menu; every member is indexed before it is called (Kahlua2 nil-call guard).
-- With debugMode=false none of this runs: zero overhead in normal play.
PZ.debugFile = "HyperionPZ_debug.log"
local _debugWriter = nil
local _debugFailed = false

function PZ.debugNow()
    if type(getTimestamp) == "function" then
        local ok, v = pcall(getTimestamp)
        if ok and type(v) == "number" then return v end
    end
    return os.time() * 1000
end

function PZ.debugLog(tag, ms)
    if _debugFailed then return end
    if not (PZ.cfg and PZ.cfg.debugMode) then return end
    if _debugWriter == nil then
        local st = modStorage()
        local w = nil
        if st ~= nil then
            w = storageCall(st, "writer", PZ.debugFile)
            if w == nil then w = storageCall(st, "appender", PZ.debugFile) end
        end
        if w == nil or w.write == nil then
            _debugFailed = true
            print("[HyperionPZ] debugMode: no ModStorage writer for " .. PZ.debugFile)
            return
        end
        _debugWriter = w
    end
    pcall(_debugWriter.write, _debugWriter,
        string.format("%s %s %.2f ms\n", tostring(PZ.debugNow()), tag, ms))
    if _debugWriter.flush ~= nil then pcall(_debugWriter.flush, _debugWriter) end
end

function PZ.debugClose()
    if _debugWriter ~= nil then
        if _debugWriter.close ~= nil then pcall(_debugWriter.close, _debugWriter) end
        _debugWriter = nil
    end
end

function PZ.ensureLoaded()
    if PZ.cfg then return end
    PZ.cfg = {
        autoApply = true, adaptive = false, preset = nil, custom = {}, orig = {},
        adaptiveSaved = {}, adaptiveStage = 0, zoomOrig1x = nil, zoomOrig2x = nil,
        internal = {},
        -- v1.4.0: adaptive thresholds are config-driven, not hardcoded
        debugMode = false,
        adaptiveHordeCount = 30, adaptiveHordeRadius = 35,
        adaptiveFpsFactor = 0.7, adaptiveFpsUncapped = 60,
        adaptiveEscalateAfter = 20,
        adaptiveFpsMetric = "low1",
        adaptiveChasingCount = 10, adaptiveCloseCount = 20,
        virtualizeAbove = 650, virtualizeFloor = 550, alifeAllowVirtualize = 0, adaptiveFpsTrigger = 1,
    }
    local reader = PZ.configReader()
    if not reader then return end
    if reader.readLine == nil then
        if reader.close ~= nil then pcall(reader.close, reader) end
        return
    end
    local line = reader:readLine()
    while line do
        local k, v = string.match(line, "^([^=]+)=(.*)$")
        if k and v then
            if k == "autoApply" then
                PZ.cfg.autoApply = (v == "1")
            elseif k == "adaptive" then
                PZ.cfg.adaptive = (v == "1")
            elseif k == "preset" then
                if v ~= "" and v ~= "custom" then PZ.cfg.preset = v end
            elseif k == "adaptiveStage" then
                PZ.cfg.adaptiveStage = tonumber(v) or 0
            elseif k == "debugMode" then
                PZ.cfg.debugMode = (v == "1")
            elseif k == "adaptiveHordeCount" then
                PZ.cfg.adaptiveHordeCount = tonumber(v) or 30
            elseif k == "adaptiveHordeRadius" then
                PZ.cfg.adaptiveHordeRadius = tonumber(v) or 35
            elseif k == "adaptiveFpsFactor" then
                PZ.cfg.adaptiveFpsFactor = tonumber(v) or 0.7
            elseif k == "adaptiveFpsUncapped" then
                PZ.cfg.adaptiveFpsUncapped = tonumber(v) or 60
            elseif k == "adaptiveEscalateAfter" then
                PZ.cfg.adaptiveEscalateAfter = tonumber(v) or 20
            elseif k == "adaptiveFpsMetric" then
                if v == "avg" or v == "p95" or v == "low1" then PZ.cfg.adaptiveFpsMetric = v end
            elseif k == "adaptiveChasingCount" then
                PZ.cfg.adaptiveChasingCount = tonumber(v) or 10
            elseif k == "adaptiveCloseCount" then
                PZ.cfg.adaptiveCloseCount = tonumber(v) or 20
            elseif k == "virtualizeAbove" then
                PZ.cfg.virtualizeAbove = tonumber(v) or 650
            elseif k == "virtualizeFloor" then
                PZ.cfg.virtualizeFloor = tonumber(v) or 550
            elseif k == "alifeAllowVirtualize" then
                PZ.cfg.alifeAllowVirtualize = tonumber(v) or 0
            elseif k == "adaptiveFpsTrigger" then
                PZ.cfg.adaptiveFpsTrigger = tonumber(v) or 1
            elseif k == "zoomOrig1x" then
                PZ.cfg.zoomOrig1x = v
            elseif k == "zoomOrig2x" then
                PZ.cfg.zoomOrig2x = v
            elseif string.find(k, "^custom%.") then
                local id = string.sub(k, 8)
                if PZ.settingsById[id] then PZ.cfg.custom[id] = tonumber(v) end
            elseif string.find(k, "^orig%.") then
                local id = string.sub(k, 6)
                if PZ.settingsById[id] then PZ.cfg.orig[id] = tonumber(v) end
            elseif string.find(k, "^adaptiveSaved%.") then
                local id = string.sub(k, 15)
                if PZ.settingsById[id] then PZ.cfg.adaptiveSaved[id] = tonumber(v) end
            elseif string.find(k, "^internal%.") then
                local id = string.sub(k, 10)
                if PZ.internalDefaults[id] ~= nil then PZ.cfg.internal[id] = tonumber(v) end
            end
        end
        line = reader:readLine()
    end
    if PZ.cfg.internal.cullDistance ~= nil and PZ.cfg.internal.cullDistance < 60 then
        PZ.cfg.internal.cullDistance = 60
    end
    if reader.close ~= nil then pcall(reader.close, reader) end
end

function PZ.saveConfig(force)
    if not PZ._cfgDirty then return end
    local now = os.time()
    if not force and (now - PZ._lastCfgFlush) < FLUSH_INTERVAL then
        return -- debounce; the OnTick flush guarantees an eventual write
    end
    if not PZ.cfg then return end
    local writer = PZ.configWriter(false)
    if not writer or writer.write == nil then
        if writer and writer.close ~= nil then pcall(writer.close, writer) end
        return
    end
    local w = function(s) pcall(writer.write, writer, s) end
    w("autoApply=" .. (PZ.cfg.autoApply and "1" or "0") .. "\n")
    w("adaptive=" .. (PZ.cfg.adaptive and "1" or "0") .. "\n")
    w("preset=" .. (PZ.cfg.preset or "") .. "\n")
    w("adaptiveStage=" .. tostring(PZ.cfg.adaptiveStage or 0) .. "\n")
    w("debugMode=" .. (PZ.cfg.debugMode and "1" or "0") .. "\n")
    w("adaptiveHordeCount=" .. tostring(PZ.cfg.adaptiveHordeCount or 30) .. "\n")
    w("adaptiveHordeRadius=" .. tostring(PZ.cfg.adaptiveHordeRadius or 35) .. "\n")
    w("adaptiveFpsFactor=" .. tostring(PZ.cfg.adaptiveFpsFactor or 0.7) .. "\n")
    w("adaptiveFpsUncapped=" .. tostring(PZ.cfg.adaptiveFpsUncapped or 60) .. "\n")
    w("adaptiveEscalateAfter=" .. tostring(PZ.cfg.adaptiveEscalateAfter or 20) .. "\n")
    w("adaptiveFpsMetric=" .. tostring(PZ.cfg.adaptiveFpsMetric or "low1") .. "\n")
    w("adaptiveChasingCount=" .. tostring(PZ.cfg.adaptiveChasingCount or 10) .. "\n")
    w("adaptiveCloseCount=" .. tostring(PZ.cfg.adaptiveCloseCount or 20) .. "\n")
    w("virtualizeAbove=" .. tostring(PZ.cfg.virtualizeAbove or 650) .. "\n")
    w("virtualizeFloor=" .. tostring(PZ.cfg.virtualizeFloor or 550) .. "\n")
    w("alifeAllowVirtualize=" .. tostring(PZ.cfg.alifeAllowVirtualize or 0) .. "\n")
    w("adaptiveFpsTrigger=" .. tostring(PZ.cfg.adaptiveFpsTrigger or 1) .. "\n")
    if PZ.cfg.zoomOrig1x then
        w("zoomOrig1x=" .. PZ.cfg.zoomOrig1x .. "\n")
        w("zoomOrig2x=" .. (PZ.cfg.zoomOrig2x or "") .. "\n")
    end
    for id, v in pairs(PZ.cfg.custom) do
        if v ~= nil then w("custom." .. id .. "=" .. tostring(v) .. "\n") end
    end
    for id, v in pairs(PZ.cfg.orig) do
        if v ~= nil then w("orig." .. id .. "=" .. tostring(v) .. "\n") end
    end
    for id, v in pairs(PZ.cfg.adaptiveSaved) do
        if v ~= nil then w("adaptiveSaved." .. id .. "=" .. tostring(v) .. "\n") end
    end
    if PZ.cfg.internal then
        for id, v in pairs(PZ.cfg.internal) do
            if v ~= nil then w("internal." .. id .. "=" .. tostring(v) .. "\n") end
        end
    end
    if writer.close ~= nil then pcall(writer.close, writer) end
    -- v1.4.0: never clear _optsDirty here -- engine options have their own
    -- flush path; clearing it starved saveOptions() whenever a config write
    -- happened first (settings silently not persisted).
    PZ._cfgDirty = false
    PZ._lastCfgFlush = now
end

function PZ.snapshotOriginals()
    PZ.ensureLoaded()
    local changed = false
    for _, def in ipairs(PZ.settings) do
        if PZ.cfg.orig[def.id] == nil then
            local v = PZ.getValue(def)
            if v ~= nil then
                PZ.cfg.orig[def.id] = v
                changed = true
            end
        end
    end
    if not PZ.cfg.zoomOrig1x then
        local s1, s2 = readZoomStrings()
        PZ.cfg.zoomOrig1x, PZ.cfg.zoomOrig2x = s1, s2
        changed = true
    end
    if changed then PZ._cfgDirty = true PZ.saveConfig() end
end

-- Mirrors vanilla MainOptions.lua restartRequired(): skybox/reflections and the
-- texture options need a restart whenever they change; puddles only when the
-- value at load was "None" (restartFrom).
local function restartFlag(def, old, new)
    if not def.restart or old == new then return false end
    if def.restartFrom ~= nil and old ~= def.restartFrom then return false end
    return true
end

local function applyValueTable(tbl)
    local restartNeeded = false
    local applied = 0
    for _, def in ipairs(PZ.settings) do
        local v = tbl[def.id]
        if v ~= nil and PZ.available(def) then
            local old = PZ.getValue(def)
            if PZ.setValue(def, v) then
                applied = applied + 1
                if restartFlag(def, old, v) then
                    restartNeeded = true
                    PZ.pendingRestart[def.id] = true
                end
            end
        end
    end
    PZ.saveOptions()
    return applied, restartNeeded
end

function PZ.applyPreset(name)
    local preset = PZ.presets[name]
    if not preset then return 0, false end
    PZ.adaptiveReset()
    PZ.snapshotOriginals()
    local applied, restartNeeded = applyValueTable(preset)
    PZ.cfg.preset = name
    PZ.cfg.custom = {}
    PZ._cfgDirty = true
    PZ.saveConfig()
    return applied, restartNeeded
end

function PZ.setCustom(id, value)
    local def = PZ.settingsById[id]
    if not def then return false end
    PZ.snapshotOriginals()
    local old = PZ.getValue(def)
    local ok = PZ.setValue(def, value)
    if ok then
        PZ.saveOptions()
        PZ.cfg.preset = nil
        PZ.cfg.custom[id] = value
        PZ._cfgDirty = true
        PZ.saveConfig()
        if restartFlag(def, old, value) then PZ.pendingRestart[id] = true end
        PZ.onUserChanged(id, value)
    end
    return ok, restartFlag(def, old, value)
end

function PZ.resetSetting(id)
    PZ.ensureLoaded()
    local def = PZ.settingsById[id]
    if not def then return false end
    local orig = PZ.cfg.orig[id]
    if orig == nil then return false end
    local old = PZ.getValue(def)
    local ok = PZ.setValue(def, orig)
    if ok then
        PZ.saveOptions()
        PZ.cfg.custom[id] = nil
        if PZ.cfg.preset and PZ.presets[PZ.cfg.preset] and PZ.presets[PZ.cfg.preset][id] ~= orig then
            PZ.cfg.preset = nil
        end
        PZ._cfgDirty = true
        PZ.saveConfig()
        if restartFlag(def, old, orig) then PZ.pendingRestart[id] = true end
        PZ.onUserChanged(id, orig)
    end
    return ok, restartFlag(def, old, orig)
end

function PZ.restoreOriginals()
    PZ.ensureLoaded()
    PZ.adaptiveReset()
    if PZ.cfg.zoomOrig1x then PZ.setZoomLimit(0) end
    local applied = applyValueTable(PZ.cfg.orig)
    PZ.cfg.preset = nil
    PZ.cfg.custom = {}
    PZ._cfgDirty = true
    PZ.saveConfig()
    return applied
end

function PZ.applySaved()
    PZ.ensureLoaded()
    PZ.adaptiveReset()
    if not PZ.cfg.autoApply then return end
    if PZ.cfg.preset and PZ.presets[PZ.cfg.preset] then
        applyValueTable(PZ.presets[PZ.cfg.preset])
    else
        if next(PZ.cfg.custom) ~= nil then applyValueTable(PZ.cfg.custom) end
    end
end

function PZ.presetDiff(name)
    local preset = PZ.presets[name]
    local diff = {}
    if not preset then return diff end
    for _, def in ipairs(PZ.settings) do
        local to = preset[def.id]
        if to ~= nil and PZ.available(def) then
            local from = PZ.getValue(def)
            if from ~= to then table.insert(diff, { id = def.id, from = from, to = to }) end
        end
    end
    return diff
end

function PZ.availableCount()
    local n = 0
    for _, def in ipairs(PZ.settings) do
        if PZ.available(def) then n = n + 1 end
    end
    return n
end

function PZ.valueLabel(def, value)
    if value == nil then return "?" end
    if def.kind == "bool" then
        return PZ.t(value == 1 and "on" or "off")
    end
    for i, v in ipairs(def.values) do
        if v == value then
            local lbl = def.labels[i]
            if tonumber(lbl) then return lbl end
            return PZ.t(lbl)
        end
    end
    return tostring(value)
end

function PZ.cycleValue(def, current, dir)
    if def.kind == "bool" then
        return (current == 1) and 0 or 1
    end
    local n = #def.values
    local idx = 1
    for i, v in ipairs(def.values) do
        if v == current then idx = i break end
    end
    idx = idx + dir
    if idx < 1 then idx = n end
    if idx > n then idx = 1 end
    return def.values[idx]
end

-- ========================================================================
-- v1.3.0: TEXT CACHE (Solution 2 - Core.lua side)
-- ========================================================================
-- Cache PZ.t(key) results so that repeated lookups for the same key during
-- a single render pass (or across frames where the language does not change)
-- do not re-invoke getText() / string operations every frame.
-- The cache is invalidated when the language changes OR when the getText
-- function reference changes (important for test harnesses and mods that
-- replace getText).
local _textCache = {}
local _textCacheLang = nil
local _textCacheGetText = nil  -- store reference to detect replacement

local _cachedGetText = nil
local _cachedGetTextGen = 0
function PZ.t(key)
    local lang = PZ.detectLang()
    if lang ~= _textCacheLang then
        _textCache = {}
        _textCacheLang = lang
        _cachedGetText = rawget(_G, "getText")
        _cachedGetTextGen = _cachedGetTextGen + 1
    end
    local cached = _textCache[key]
    if cached ~= nil then return cached end
    local fullKey = "IGUI_HyperionPZ_" .. key
    local result = nil
    if type(_cachedGetText) == "function" then
        local ok, txt = pcall(_cachedGetText, fullKey)
        if ok and type(txt) == "string" and txt ~= "" and txt ~= fullKey then result = txt end
    end
    if not result then
        local L = PZ.L and PZ.L[PZ.uiLanguage()]
        if L and L[key] ~= nil then result = L[key]
        elseif PZ.L and PZ.L.en and PZ.L.en[key] ~= nil then result = PZ.L.en[key]
        else result = key end
    end
    _textCache[key] = result
    return result
end

-- ========================================================================
-- v1.8.0: HORDE VIRTUALIZATION (replaces the dead entity culling).
-- The old culling relied on IsoCell.raycastLOS and
-- IsoZombie.setUpdateOnlyWhenVisible, which are absent from the public
-- B42.23 API: it was a protected no-op. Ported from Horde Optimizer
-- (validated on B42.20.2): removeZombieFromWorld -> addToReusable ->
-- addVirtualZombie(x,y). Far, scene-culled, idle zombies move into the
-- engine virtual population. SP only; auto-paused with Project A-LIFE.
-- Zero-stutter rules: index-before-pcall, pooled candidates, cached
-- session refs, no per-tick closures, tick-based scheduling.
-- ========================================================================
PZ.cullingState = {
    enabled = false,
    CULL_DISTANCE = 60,
    ACTIVATE_ABOVE = 650,
    HARD_FLOOR = 550,
    PER_BATCH = 3,
    MAX_SCAN = 180,
    START_AFTER_TICKS = 240,
    culled = 0,
    failures = 0,
    _disabled = false,
    _tick = 0,
    _nextBatch = 0,
    _cursor = 0,
    _apiOk = false,
    _vzmProbed = false,
    _vzm = nil,
    _blockedNotified = false,
}

function PZ.virtualizeReset()
    local st = PZ.cullingState
    st._tick = 0
    st._nextBatch = 0
    st._cursor = 0
    st._disabled = false
    st._blockedNotified = false
end

local function vcall(obj, name)
    if obj == nil or obj[name] == nil then return nil end
    local ok, v = pcall(obj[name], obj)
    if ok then return v end
    return nil
end

function PZ.probeVirtualize()
    local st = PZ.cullingState
    st._vzmProbed = true
    st._apiOk = false
    st._vzm = nil
    if VirtualZombieManager == nil or VirtualZombieManager.instance == nil then
        print("[HyperionPZ] virtualization unavailable: VirtualZombieManager.instance missing")
        return
    end
    if type(addVirtualZombie) ~= "function" then
        print("[HyperionPZ] virtualization unavailable: addVirtualZombie missing")
        return
    end
    local vzm = VirtualZombieManager.instance
    if vzm.removeZombieFromWorld == nil or vzm.addToReusable == nil
        or vzm.reusableZombiesSize == nil then
        print("[HyperionPZ] virtualization unavailable: VirtualZombieManager methods missing")
        return
    end
    st._apiOk = true
    st._vzm = vzm
    print("[HyperionPZ] virtualization API probe: OK")
end

local function vDisable(reason)
    local st = PZ.cullingState
    if st._disabled then return end
    st._disabled = true
    print("[HyperionPZ] virtualization disabled for safety: " .. tostring(reason)
        .. " (virtualized=" .. tostring(st.culled)
        .. " failures=" .. tostring(st.failures) .. ")")
end

local function vBatchInterval(realCount)
    if realCount >= 1100 then return 45 end
    if realCount >= 850 then return 60 end
    return 90
end

-- Safety gate: a missing guard method means "cannot verify" -> NOT a candidate.
local function vSafeCandidate(z, px, py, pz, minDistSq)
    if z == nil then return false end
    if z.getX == nil or z.getY == nil or z.getZ == nil then return false end
    if z.isSceneCulled == nil or z.getTarget == nil or z.getThumpTarget == nil
        or z.isOnFloor == nil or z.getEatBodyTarget == nil then return false end
    local zx = vcall(z, "getX")
    local zy = vcall(z, "getY")
    local zz = vcall(z, "getZ")
    if type(zx) ~= "number" or type(zy) ~= "number" or type(zz) ~= "number" then return false end
    if zz ~= pz then return false end
    local dx, dy = zx - px, zy - py
    if dx * dx + dy * dy < minDistSq then return false end
    if vcall(z, "isSceneCulled") ~= true then return false end
    if vcall(z, "getTarget") ~= nil then return false end
    if vcall(z, "getThumpTarget") ~= nil then return false end
    if vcall(z, "isOnFloor") == true then return false end
    if vcall(z, "getEatBodyTarget") ~= nil then return false end
    return true
end

local _vCandidates = {}

-- Returns ok, fatal. Structural deltas are validated exactly like the
-- reference implementation: real list must shrink by 1, pool must grow by 1.
local function vProcessOne(vzm, list, z, px, py, pz, minDistSq)
    if not vSafeCandidate(z, px, py, pz, minDistSq) then return false, false end
    local zx = vcall(z, "getX")
    local zy = vcall(z, "getY")
    if type(zx) ~= "number" or type(zy) ~= "number" then return false, false end
    local x, y = math.floor(zx), math.floor(zy)
    local realBefore = vcall(list, "size")
    if type(realBefore) ~= "number" then return false, true end
    local poolBefore = vcall(vzm, "reusableZombiesSize")
    local ok, removed = pcall(vzm.removeZombieFromWorld, vzm, z)
    if not ok then return false, true end
    if removed ~= true then return false, false end
    local realAfter = vcall(list, "size")
    if type(realAfter) ~= "number" or realAfter ~= realBefore - 1 then return false, true end
    local ok2 = pcall(vzm.addToReusable, vzm, z)
    if not ok2 then return false, true end
    local poolAfter = vcall(vzm, "reusableZombiesSize")
    if type(poolBefore) == "number" and type(poolAfter) == "number"
        and poolAfter ~= poolBefore + 1 then return false, true end
    local ok3 = pcall(addVirtualZombie, x, y)
    if not ok3 then return false, true end
    return true, false
end

function PZ.entityCullingTick()
    local st = PZ.cullingState
    if not st.enabled or st._disabled then return end
    if PZ.hasALife and not (PZ.cfg and PZ.cfg.alifeAllowVirtualize == 1) then
        if not st._blockedNotified then
            st._blockedNotified = true
            print("[HyperionPZ] virtualization paused: Project A-LIFE active (alifeAllowVirtualize=1 in HyperionPZ.ini overrides)")
        end
        return
    end
    if type(isClient) == "function" then
        local okC, c = pcall(isClient)
        if okC and c == true then return end -- SP only: never mutate population on MP clients
    end
    st._tick = st._tick + 1
    if st._tick < st.START_AFTER_TICKS then return end
    if st._nextBatch == 0 then st._nextBatch = st._tick end
    if st._tick < st._nextBatch then return end
    if not st._apiOk then return end
    local player = PZ.playerRef()
    local cell = PZ.cellRef()
    if player == nil or cell == nil then return end
    local list = vcall(cell, "getZombieList")
    if list == nil then return end
    local realNow = vcall(list, "size")
    if type(realNow) ~= "number" then return end
    local above = (PZ.cfg and PZ.cfg.virtualizeAbove) or st.ACTIVATE_ABOVE
    local floor = (PZ.cfg and PZ.cfg.virtualizeFloor) or st.HARD_FLOOR
    if realNow <= above then st._nextBatch = st._tick + 90 return end
    local wanted = math.min(st.PER_BATCH, math.max(0, realNow - floor))
    if wanted <= 0 then st._nextBatch = st._tick + 90 return end
    local px, py = player:getX(), player:getY()
    local pz = vcall(player, "getZ") or 0
    local minDistSq = st.CULL_DISTANCE * st.CULL_DISTANCE
    local getM = list.get
    if getM == nil then return end
    for k in pairs(_vCandidates) do _vCandidates[k] = nil end
    local n, scanned, idx = 0, 0, st._cursor
    local scanLimit = math.min(st.MAX_SCAN, realNow)
    while scanned < scanLimit and n < wanted do
        if idx >= realNow then idx = 0 end
        local okG, z = pcall(getM, list, idx)
        if okG and z ~= nil and vSafeCandidate(z, px, py, pz, minDistSq) then
            n = n + 1
            _vCandidates[n] = z
        end
        idx = idx + 1
        scanned = scanned + 1
    end
    st._cursor = idx % math.max(realNow, 1)
    if n == 0 then st._nextBatch = st._tick + vBatchInterval(realNow) return end
    local vzm = st._vzm
    for i = 1, n do
        local currentReal = vcall(list, "size")
        if type(currentReal) ~= "number" or currentReal <= floor then break end
        local ok, fatal = vProcessOne(vzm, list, _vCandidates[i], px, py, pz, minDistSq)
        if ok then
            st.culled = st.culled + 1
        else
            st.failures = st.failures + 1
            if fatal then vDisable("structural check failed") return end
        end
    end
    local realAfter = vcall(list, "size") or realNow
    st._nextBatch = st._tick + vBatchInterval(realAfter)
end

-- ========================================================================
-- v1.7.0: preset benchmark. baseline 20s -> apply -> settle 5s -> measure 20s
-- -> report. Driven by the OnTick 1 Hz gate. Stats table is reused in place,
-- so snapshots copy fields. Report goes to ModStorage appender + UI info bar.
-- ========================================================================
PZ.bench = { phase = "idle", t0 = 0, preset = nil, prevPreset = nil, before = nil, after = nil, report = nil }
local BENCH_BASELINE = 20
local BENCH_SETTLE = 5
local BENCH_MEASURE = 20

local function copyStats(s)
    if not s then return nil end
    return { p50ms = s.p50ms, p95ms = s.p95ms, p99ms = s.p99ms,
             low1 = s.low1, worstMs = s.worstMs, samples = s.samples }
end

function PZ.benchStart(name)
    if PZ.bench.phase ~= "idle" then return false end
    if not PZ.presets[name] then return false end
    -- v1.8.1: benchmark measures in-game rendering; refuse in the main menu
    -- instead of hanging forever (OnTick does not fire outside a loaded game).
    if PZ.playerRef == nil or PZ.playerRef() == nil then return false, "needGame" end
    PZ.bench.phase = "baseline"
    PZ.bench.t0 = os.time()
    PZ.bench.preset = name
    PZ.bench.prevPreset = PZ.cfg and PZ.cfg.preset or nil
    PZ.bench.before = nil
    PZ.bench.after = nil
    PZ.bench.report = nil
    if PZ.resetFrameStats then PZ.resetFrameStats() end
    return true
end

local function cmVal(cm, name)
    local m = cm[name]
    if m == nil then return nil end
    local ok, v = pcall(m, cm)
    if ok then return v end
    return nil
end

function PZ.benchReport()
    local b = PZ.bench
    local lines = {}
    local function fmt(tag, s)
        if not s then return tag .. ": no samples" end
        return string.format("%s: p50 %dms p95 %dms p99 %dms 1%%low %.1f worst %dms n=%d",
            tag, s.p50ms, s.p95ms, s.p99ms, s.low1, s.worstMs, s.samples)
    end
    lines[#lines + 1] = "preset=" .. tostring(b.preset)
    lines[#lines + 1] = fmt("before", b.before)
    lines[#lines + 1] = fmt("after ", b.after)
    if b.before and b.after and b.before.p95ms > 0 and b.after.p95ms > 0 then
        lines[#lines + 1] = string.format("p95 delta: %+.1f%%",
            (b.after.p95ms - b.before.p95ms) * 100 / b.before.p95ms)
    end
    if type(getClimateManager) == "function" then
        local okC, cm = pcall(getClimateManager)
        if okC and cm ~= nil then
            lines[#lines + 1] = string.format("climate: storm=%s rain=%s fog=%s",
                tostring(cmVal(cm, "getIsThunderStorming")),
                tostring(cmVal(cm, "getPrecipitationIntensity")),
                tostring(cmVal(cm, "getFogIntensity")))
        end
    end
    return lines
end

function PZ.benchWriteLog(lines)
    local st = modStorage()
    if st == nil or st.appender == nil then return end
    local ok, w = pcall(st.appender, st, "HyperionPZ_bench.log")
    if not ok or w == nil or w.write == nil then return end
    local stamp = tostring(os.time())
    if type(os.date) == "function" then
        local okD, d = pcall(os.date, "%Y-%m-%d %H:%M:%S")
        if okD and type(d) == "string" then stamp = d end
    end
    pcall(w.write, w, "-- " .. stamp .. "\n")
    for _, l in ipairs(lines) do pcall(w.write, w, l .. "\n") end
    if w.close ~= nil then pcall(w.close, w) end
end

function PZ.benchTick()
    local b = PZ.bench
    if b.phase == "idle" then return end
    local now = os.time()
    if b.phase == "baseline" and now - b.t0 >= BENCH_BASELINE then
        b.before = copyStats(PZ.getFrameStats and PZ.getFrameStats())
        PZ.applyPreset(b.preset)
        if PZ.resetFrameStats then PZ.resetFrameStats() end
        b.phase = "settle" b.t0 = now
    elseif b.phase == "settle" and now - b.t0 >= BENCH_SETTLE then
        if PZ.resetFrameStats then PZ.resetFrameStats() end
        b.phase = "measure" b.t0 = now
    elseif b.phase == "measure" and now - b.t0 >= BENCH_MEASURE then
        b.after = copyStats(PZ.getFrameStats and PZ.getFrameStats())
        b.phase = "done"
        b.report = PZ.benchReport()
        PZ.benchWriteLog(b.report)
    end
end

-- ========================================================================
-- v1.7.0: boot-time probe. Can Kahlua2 WRITE public static fields?
-- Reads are proven (Core constants). Writes are not. Probe one field, restore
-- it always. If writes are silent no-ops or throw, LOD rows stay unavailable.
-- ========================================================================
function PZ.probeStaticWrites()
    PZ._staticWriteOk = false
    PZ._lodClass = nil
    if type(require) ~= "function" then return end
    local ok, cls = pcall(require, "zombie/core/PerformanceSettings")
    if not ok or cls == nil then
        ok, cls = pcall(require, "zombie.core.PerformanceSettings")
    end
    if not ok or cls == nil then
        print("[HyperionPZ] LOD probe: PerformanceSettings class not reachable")
        return
    end
    PZ._lodClass = cls
    local f = "baseStaticAnimFramerate"
    local before = cls[f]
    if type(before) ~= "number" then
        print("[HyperionPZ] LOD probe: field unreadable (" .. type(before) .. ")")
        return
    end
    local okW = pcall(function() cls[f] = before + 1 end)
    local after = cls[f]
    pcall(function() cls[f] = before end)
    PZ._staticWriteOk = okW and after ~= before
    print("[HyperionPZ] LOD probe: static writes " .. (PZ._staticWriteOk and "OK" or "BLOCKED"))
end
