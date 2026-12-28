-- HyperionPZ: settings engine, presets, persistence
HyperionPZ = HyperionPZ or {}
local PZ = HyperionPZ

PZ.version = "1.3.2"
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

local SKY_STATIC = const("iPerfSkybox_Static", 0)
local SKY_MEDIUM = const("iPerfSkybox_Medium", 1)
local SKY_HIGH = const("iPerfSkybox_High", 2)
local PUD_ALL = const("iPerfPuddles_All", 0)
local PUD_RUTS = const("iPerfPuddles_GroundWithRuts", 1)
local PUD_GROUND = const("iPerfPuddles_GroundOnly", 2)
local PUD_NONE = const("iPerfPuddles_None", 3)

-- kind: "bool" (0/1), "int" (one of values) or "zoom" (special string-array option)
-- src: "core" = getCore(), "perf" = getPerformance()
-- restart: change only takes effect after game restart
PZ.groups = { "lighting", "world", "zombies", "textures", "system", "performance" }

PZ.settings = {
    { id = "lightingFps", group = "lighting", kind = "int",
      get = "getOptionLightingFps", set = "setOptionLightingFps",
      values = { 5, 10, 15, 20, 25, 30, 45, 60 },
      labels = { "5", "10", "15", "20", "25", "30", "45", "60" } },
    { id = "lightingQuality", group = "lighting", kind = "int", src = "perf", experimental = true,
      get = "getLightingQuality", set = "setLightingQuality",
      values = { 0, 1, 2, 3 }, labels = { "high", "medium", "low", "lowest" } },
    { id = "skybox", group = "lighting", kind = "int",
      get = "getPerfSkybox", set = "setPerfSkybox",
      values = { SKY_STATIC, SKY_MEDIUM, SKY_HIGH }, labels = { "staticSky", "medium", "high" } },
    { id = "reflections", group = "lighting", kind = "bool",
      get = "getPerfReflections", set = "setPerfReflections" },
    { id = "fogQuality", group = "lighting", kind = "int",
      get = "getOptionFogQuality", set = "setOptionFogQuality",
      values = { 0, 1, 2 }, labels = { "high", "medium", "legacy" } },
    { id = "corpseShadows", group = "lighting", kind = "bool",
      get = "getOptionCorpseShadows", set = "setOptionCorpseShadows" },
    { id = "bloodDecals", group = "lighting", kind = "int",
      get = "getOptionBloodDecals", set = "setOptionBloodDecals",
      values = { 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10 },
      labels = { "0%", "10%", "20%", "30%", "40%", "50%", "60%", "70%", "80%", "90%", "100%" } },
    { id = "noLightning", group = "lighting", kind = "bool",
      get = "getOptionDisableLightningDuringStorms", set = "setOptionDisableLightningDuringStorms" },
    { id = "searchModeEffect", group = "lighting", kind = "int", experimental = true,
      get = "getOptionSearchModeOverlayEffect", set = "setOptionSearchModeOverlayEffect",
      values = { 0, 1, 2, 3 }, labels = { "blurDesat", "blurOnly", "desatOnly", "noEffect" } },

    { id = "waterQuality", group = "world", kind = "int",
      get = "getOptionWaterQuality", set = "setOptionWaterQuality",
      values = { 0, 1, 2 }, labels = { "high", "medium", "low" } },
    { id = "puddles", group = "world", kind = "int",
      get = "getPerfPuddles", set = "setPerfPuddles",
      values = { PUD_ALL, PUD_RUTS, PUD_GROUND, PUD_NONE },
      labels = { "all", "groundRuts", "groundOnly", "noPuddles" } },
    { id = "puddlesQuality", group = "world", kind = "int",
      get = "getOptionPuddlesQuality", set = "setOptionPuddlesQuality",
      values = { 0, 1, 2 }, labels = { "high", "medium", "low" } },
    { id = "precipitation", group = "world", kind = "int",
      get = "getOptionRenderPrecipitation", set = "setOptionRenderPrecipitation",
      values = { 0, 1, 2 }, labels = { "always", "outdoors", "never" } },
    { id = "windEffects", group = "world", kind = "bool",
      get = "getOptionDoWindSpriteEffects", set = "setOptionDoWindSpriteEffects" },
    { id = "doorEffects", group = "world", kind = "bool",
      get = "getOptionDoDoorSpriteEffects", set = "setOptionDoDoorSpriteEffects" },
    { id = "containerOutline", group = "world", kind = "bool",
      get = "getOptionDoContainerOutline", set = "setOptionDoContainerOutline" },
    { id = "items3d", group = "world", kind = "bool",
      get = "isOption3DGroundItem", set = "setOption3DGroundItem" },

    { id = "tieredUpdates", group = "zombies", kind = "bool",
      get = "getOptionTieredZombieUpdates", set = "setOptionTieredZombieUpdates" },
    { id = "ragdolls", group = "zombies", kind = "int", experimental = true,
      get = "getMaxActiveRagdolls", set = "setMaxActiveRagdolls",
      values = { 0, 10, 20, 50, 100 }, labels = { "0", "10", "20", "50", "100" } },
    { id = "physicsHit", group = "zombies", kind = "bool", experimental = true,
      get = "getOptionUsePhysicsHitReaction", set = "setOptionUsePhysicsHitReaction" },

    { id = "compression", group = "textures", kind = "bool", restart = true,
      get = "getOptionTextureCompression", set = "setOptionTextureCompression" },
    { id = "texture2x", group = "textures", kind = "bool", restart = true,
      get = "getOptionTexture2x", set = "setOptionTexture2x" },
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
      values = { 0, 1, 2 }, labels = { "off", "zombiesOnly", "playersZombies" } },
    { id = "simpleWeapon", group = "textures", kind = "bool",
      get = "getOptionSimpleWeaponTextures", set = "setOptionSimpleWeaponTextures" },
    { id = "highResPlacedItems", group = "textures", kind = "bool", experimental = true,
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
    { id = "uncapped", group = "system", kind = "bool",
      get = "getOptionUncappedFps", set = "setOptionUncappedFps" },
    { id = "vsync", group = "system", kind = "bool",
      get = "getOptionVSync", set = "setOptionVSync" },
    { id = "zoomLimit", group = "system", kind = "zoom", experimental = true,
      get = "getOptionZoomLevels1x", set = "setOptionZoomLevels1x",
      values = { 0, 100, 125, 150, 175, 200 },
      labels = { "off", "100%", "125%", "150%", "175%", "200%" } },

    -- v1.3.0: internal performance features (src = "internal" -- stored in cfg, not engine)
    { id = "smartGC", group = "performance", kind = "bool", src = "internal",
      get = "getInternal", set = "setInternal" },
    { id = "entityCulling", group = "performance", kind = "bool", src = "internal", experimental = true,
      get = "getInternal", set = "setInternal" },
    { id = "uiThrottle", group = "performance", kind = "bool", src = "internal",
      get = "getInternal", set = "setInternal" },
    { id = "preemptiveScaling", group = "performance", kind = "bool", src = "internal", experimental = true,
      get = "getInternal", set = "setInternal" },
    { id = "cullDistance", group = "performance", kind = "int", src = "internal", experimental = true,
      get = "getInternal", set = "setInternal",
      values = { 25, 30, 35, 40, 50, 60 },
      labels = { "25", "30", "35", "40", "50", "60" } },
}

PZ.settingsById = {}
for _, def in ipairs(PZ.settings) do PZ.settingsById[def.id] = def end

PZ.presetOrder = { "ultraperf", "perf", "balance", "quality", "ultraquality" }

PZ.presets = {
    ultraperf = {
        lightingFps = 5, lightingQuality = 3, skybox = SKY_STATIC, reflections = 0, fogQuality = 2,
        corpseShadows = 0, bloodDecals = 2, noLightning = 1,
        waterQuality = 2, puddles = PUD_NONE, puddlesQuality = 2, precipitation = 1,
        windEffects = 0, doorEffects = 0, containerOutline = 1, items3d = 0,
        tieredUpdates = 1, ragdolls = 0, physicsHit = 0,
        compression = 1, texture2x = 0, maxTex = 256, maxVehTex = 256,
        mipmaps = 1, simpleClothing = 2, simpleWeapon = 1, highResPlacedItems = 0,
        searchModeEffect = 3,
        uiFbo = 1, uiFps = 15, fpsCap = 60, uncapped = 0, vsync = 0, zoomLimit = 0,
        smartGC = 1, entityCulling = 1, uiThrottle = 1, preemptiveScaling = 1, cullDistance = 40,
    },
    perf = {
        lightingFps = 10, lightingQuality = 2, skybox = SKY_STATIC, reflections = 0, fogQuality = 1,
        corpseShadows = 0, bloodDecals = 4, noLightning = 1,
        waterQuality = 1, puddles = PUD_GROUND, puddlesQuality = 2, precipitation = 1,
        windEffects = 0, doorEffects = 1, containerOutline = 1, items3d = 0,
        tieredUpdates = 1, ragdolls = 10, physicsHit = 0,
        compression = 1, texture2x = 0, maxTex = 256, maxVehTex = 512,
        mipmaps = 1, simpleClothing = 1, simpleWeapon = 1, highResPlacedItems = 0,
        searchModeEffect = 3,
        uiFbo = 1, uiFps = 20, fpsCap = 60, uncapped = 0, vsync = 0, zoomLimit = 0,
        smartGC = 1, entityCulling = 1, uiThrottle = 1, preemptiveScaling = 1, cullDistance = 40,
    },
    balance = {
        lightingFps = 15, lightingQuality = 1, skybox = SKY_MEDIUM, reflections = 0, fogQuality = 1,
        corpseShadows = 1, bloodDecals = 6, noLightning = 0,
        waterQuality = 1, puddles = PUD_RUTS, puddlesQuality = 1, precipitation = 0,
        windEffects = 1, doorEffects = 1, containerOutline = 1, items3d = 1,
        tieredUpdates = 1, ragdolls = 20, physicsHit = 1,
        compression = 1, texture2x = 0, maxTex = 512, maxVehTex = 512,
        mipmaps = 1, simpleClothing = 0, simpleWeapon = 0, highResPlacedItems = 1,
        searchModeEffect = 0,
        uiFbo = 1, uiFps = 20, fpsCap = 60, uncapped = 0, vsync = 0, zoomLimit = 0,
        smartGC = 1, entityCulling = 0, uiThrottle = 1, preemptiveScaling = 1, cullDistance = 40,
    },
    quality = {
        lightingFps = 20, lightingQuality = 0, skybox = SKY_HIGH, reflections = 1, fogQuality = 0,
        corpseShadows = 1, bloodDecals = 8, noLightning = 0,
        waterQuality = 0, puddles = PUD_ALL, puddlesQuality = 0, precipitation = 0,
        windEffects = 1, doorEffects = 1, containerOutline = 1, items3d = 1,
        tieredUpdates = 1, ragdolls = 50, physicsHit = 1,
        compression = 1, texture2x = 1, maxTex = 1024, maxVehTex = 1024,
        mipmaps = 1, simpleClothing = 0, simpleWeapon = 0, highResPlacedItems = 1,
        searchModeEffect = 0,
        uiFbo = 1, uiFps = 25, fpsCap = 120, uncapped = 0, vsync = 0, zoomLimit = 0,
        smartGC = 1, entityCulling = 0, uiThrottle = 1, preemptiveScaling = 0, cullDistance = 40,
    },
    ultraquality = {
        lightingFps = 30, lightingQuality = 0, skybox = SKY_HIGH, reflections = 1, fogQuality = 0,
        corpseShadows = 1, bloodDecals = 10, noLightning = 0,
        waterQuality = 0, puddles = PUD_ALL, puddlesQuality = 0, precipitation = 0,
        windEffects = 1, doorEffects = 1, containerOutline = 1, items3d = 1,
        tieredUpdates = 1, ragdolls = 100, physicsHit = 1,
        compression = 1, texture2x = 1, maxTex = 2048, maxVehTex = 2048,
        mipmaps = 1, simpleClothing = 0, simpleWeapon = 0, highResPlacedItems = 1,
        searchModeEffect = 0,
        uiFbo = 1, uiFps = 30, fpsCap = 244, uncapped = 0, vsync = 0, zoomLimit = 0,
        smartGC = 1, entityCulling = 0, uiThrottle = 1, preemptiveScaling = 0, cullDistance = 40,
    },
}

PZ.cfg = nil
PZ.pendingRestart = {}

-- Internal state for performance features (persisted as cfg.internal.*)
PZ.internalDefaults = {
    smartGC = 1,
    entityCulling = 0,
    uiThrottle = 1,
    preemptiveScaling = 0,
    cullDistance = 40,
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
    PZ._optsDirty = true
    PZ.saveConfig()
    -- Sync runtime state
    if id == "smartGC" then PZ.gcState.enabled = (value == 1) end
    if id == "entityCulling" then PZ.cullingState.enabled = (value == 1); PZ.cullingState._disabled = false end
    if id == "cullDistance" then PZ.cullingState.CULL_DISTANCE = tonumber(value) or 40 end
    if id == "uiThrottle" then PZ.uiThrottleEnabled = (value == 1) end
    if id == "preemptiveScaling" then PZ.preemptiveEnabled = (value == 1) end
    return true
end

-- Adaptive hooks (Adaptive.lua loads BEFORE Core.lua alphabetically): never overwrite.
PZ.adaptiveReset = PZ.adaptiveReset or function() end
PZ.onUserChanged = PZ.onUserChanged or function(id, value) end
PZ.adaptiveRestoreInterrupted = PZ.adaptiveRestoreInterrupted or function() return 0 end

local function coreObj()
    if type(getCore) ~= "function" then return nil end
    local ok, core = pcall(getCore)
    if ok and core ~= nil then return core end
    return nil
end

function PZ.detectLang()
    local core = coreObj()
    if core == nil then return "en" end
    local m = core.getOptionLanguageName
    if m == nil then return "en" end
    local ok, name = pcall(m, core)
    if ok and type(name) == "string" and string.find(string.lower(name), "russian") then
        return "ru"
    end
    return "en"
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
            local m = core.getOptionLanguage
            if m ~= nil then
                local ok2, v = pcall(m, core)
                if ok2 and type(v) == "string" and v ~= "" then
                    lang = string.lower(string.sub(v, 1, 2))
                end
            end
        end
    end
    if not (PZ.L and PZ.L[lang]) then lang = "en" end
    PZ._langCache = lang
    return lang
end

function PZ.t(key)
    local fullKey = "IGUI_HyperionPZ_" .. key
    if type(getText) == "function" then
        local ok, txt = pcall(getText, fullKey)
        if ok and type(txt) == "string" and txt ~= "" and txt ~= fullKey then
            return txt
        end
    end
    local L = PZ.L and PZ.L[PZ.uiLanguage()]
    if L and L[key] then return L[key] end
    if PZ.L and PZ.L.en and PZ.L.en[key] then
        return PZ.L.en[key]
    end
    return key
end

local function accessorObj(def)
    if def.src == "perf" then
        if type(getPerformance) ~= "function" then return nil end
        local ok, perf = pcall(getPerformance)
        if ok and perf ~= nil then return perf end
        return nil
    end
    if def.src == "internal" then
        PZ.ensureLoaded()
        return PZ
    end
    return coreObj()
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
function PZ.available(def)
    if not def.get then return false end
    if def.src == "internal" then return true end
    local obj = accessorObj(def)
    if not obj then return false end
    local m = obj[def.get]
    if m == nil then return false end
    local ok, result = pcall(function() return pcall(m, obj) end)
    if not ok then return false end
    return result
end

-- ---- far zoom limiter (string-array option "50;75;125;150;...") ----
local function readZoomStrings()
    local core = coreObj()
    if core == nil then return "", "" end
    local m1 = core.getOptionZoomLevels1x
    local m2 = core.getOptionZoomLevels2x
    local s1, s2 = "", ""
    if m1 ~= nil then
        local ok, val = pcall(m1, core)
        if ok and type(val) == "string" then s1 = val end
    end
    if m2 ~= nil then
        local ok, val = pcall(m2, core)
        if ok and type(val) == "string" then s2 = val end
    end
    return s1, s2
end

local function maxZoomLevel(s)
    local m = 100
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
    for _, v in ipairs(PZ.settingsById.zoomLimit.values) do
        if v == m then return v end
    end
    return 0
end

function PZ.setZoomLimit(value)
    PZ.ensureLoaded()
    local core = coreObj()
    if core == nil then return false end

    local mGet = core.getOptionZoomLevels1x
    if mGet == nil then return false end
    
    if not PZ.cfg.zoomOrig1x then
        local s1, s2 = readZoomStrings()
        PZ.cfg.zoomOrig1x, PZ.cfg.zoomOrig2x = s1, s2
    end
    local s1, s2 = PZ.cfg.zoomOrig1x, PZ.cfg.zoomOrig2x or ""
    if value ~= 0 then
        s1, s2 = filterZoom(s1, value), filterZoom(s2, value)
    end
    
    local mSet1 = core.setOptionZoomLevels1x
    local mSet2 = core.setOptionZoomLevels2x
    local mChanged = core.zoomLevelsChanged
    
    local ok1 = true
    if mSet1 ~= nil then
        ok1 = pcall(mSet1, core, s1)
    end
    local ok2 = true
    if mSet2 ~= nil then
        ok2 = pcall(mSet2, core, s2)
    end
    if mChanged ~= nil then
        pcall(mChanged, core)
    end
    return ok1 and ok2
end

function PZ.getValue(def)
    if def.kind == "zoom" then return PZ.getZoomLimit() end
    if def.src == "internal" then
        PZ.ensureLoaded()
        local v = PZ.cfg.internal and PZ.cfg.internal[def.id] or PZ.internalDefaults[def.id] or 0
        if def.kind == "bool" then return (v == 1) and 1 or 0 end
        return v
    end
    local obj = accessorObj(def)
    if not obj then return nil end
    local m = obj[def.get]
    if m == nil then return nil end
    local ok, v = pcall(m, obj)
    if not ok then return nil end
    -- B42 stores texture size as a 0..4 tier index (256 * 2^index); older
    -- builds returned the raw size. Only map values that look like an index.
    if def.texSize and type(v) == "number" and v >= 0 and v <= 4 then
        v = 256 * (2 ^ v)
    end
    if def.kind == "bool" then
        if v == true or v == 1 then return 1 end
        return 0
    end
    if type(v) == "number" then return math.floor(v + 0.5) end
    return tonumber(v)
end

function PZ.setValue(def, value)
    if def.kind == "zoom" then
        local ok = PZ.setZoomLimit(value)
        if ok then PZ._optsDirty = true end
        return ok
    end
    if def.src == "internal" then
        local ok = PZ:setInternal(def.id, value)
        if ok then PZ._optsDirty = true end
        return ok
    end
    local obj = accessorObj(def)
    if not obj then return false end
    if not def.set then return false end
    local m = obj[def.set]
    if m == nil then return false end
    local arg = value
    if def.kind == "bool" then arg = (value == 1) end
    if def.texSize and type(value) == "number" and value >= 256 then
        arg = math.min(4, math.max(0, math.floor(math.log(value / 256) / math.log(2) + 0.5)))
    end
    local ok = pcall(m, obj, arg)
    if ok then PZ._optsDirty = true end
    return ok
end

PZ._optsDirty = false
PZ._lastFlushTime = 0

function PZ.saveOptions()
    if not PZ._optsDirty then return end
    local now = os.time()
    if PZ._lastFlushTime and (now - PZ._lastFlushTime) < 15 then
        return -- откладываем синхронную запись на HDD
    end
    PZ._lastFlushTime = now
    PZ._optsDirty = false
    local core = coreObj()
    if core == nil then return end
    local m = core.saveOptions
    if m == nil then m = core.SaveOptions end
    if m ~= nil then pcall(m, core) end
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

function PZ.ensureLoaded()
    if PZ.cfg then return end
    PZ.cfg = {
        autoApply = true, adaptive = false, preset = nil, custom = {}, orig = {},
        adaptiveSaved = {}, adaptiveStage = 0, zoomOrig1x = nil, zoomOrig2x = nil,
        internal = {},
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
            elseif k == "zoomOrig1x" then
                PZ.cfg.zoomOrig1x = v
            elseif k == "zoomOrig2x" then
                PZ.cfg.zoomOrig2x = v
            elseif string.find(k, "^custom%.") then
                PZ.cfg.custom[string.sub(k, 8)] = tonumber(v)
            elseif string.find(k, "^orig%.") then
                PZ.cfg.orig[string.sub(k, 6)] = tonumber(v)
            elseif string.find(k, "^adaptiveSaved%.") then
                PZ.cfg.adaptiveSaved[string.sub(k, 15)] = tonumber(v)
            elseif string.find(k, "^internal%.") then
                PZ.cfg.internal[string.sub(k, 9)] = tonumber(v)
            end
        end
        line = reader:readLine()
    end
    if reader.close ~= nil then pcall(reader.close, reader) end
end

function PZ.saveConfig()
    if not PZ._optsDirty then return end
    local now = os.time()
    if PZ._lastFlushTime and (now - PZ._lastFlushTime) < 15 then
        return -- откладываем синхронную запись на HDD
    end
    PZ._lastFlushTime = now
    PZ._optsDirty = false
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
    if changed then PZ._optsDirty = true PZ.saveConfig() end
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
                if def.restart and old ~= v then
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
    PZ._optsDirty = true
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
        PZ._optsDirty = true
        PZ.saveConfig()
        if def.restart and old ~= value then PZ.pendingRestart[id] = true end
        PZ.onUserChanged(id, value)
    end
    return ok, (def.restart and old ~= value) or false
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
        PZ._optsDirty = true
        PZ.saveConfig()
        if def.restart and old ~= orig then PZ.pendingRestart[id] = true end
        PZ.onUserChanged(id, orig)
    end
    return ok, (def.restart and old ~= orig) or false
end

function PZ.restoreOriginals()
    PZ.ensureLoaded()
    PZ.adaptiveReset()
    if PZ.cfg.zoomOrig1x then PZ.setZoomLimit(0) end
    local applied = applyValueTable(PZ.cfg.orig)
    PZ.cfg.preset = nil
    PZ.cfg.custom = {}
    PZ._optsDirty = true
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
        local hasCustom = false
        for _, _ in pairs(PZ.cfg.custom) do hasCustom = true break end
        if hasCustom then applyValueTable(PZ.cfg.custom) end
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

function PZ.t(key)
    local lang = PZ.detectLang()
    local currentGetText = rawget(_G, "getText")
    -- Invalidate cache when language changes or getText was replaced
    if lang ~= _textCacheLang or currentGetText ~= _textCacheGetText then
        _textCache = {}
        _textCacheLang = lang
        _textCacheGetText = currentGetText
    end
    local cached = _textCache[key]
    if cached ~= nil then return cached end

    local fullKey = "IGUI_HyperionPZ_" .. key
    local result = nil
    if type(getText) == "function" then
        local ok, txt = pcall(getText, fullKey)
        if ok and type(txt) == "string" and txt ~= "" and txt ~= fullKey then
            result = txt
        end
    end
    if not result then
        if PZ.L and PZ.L.en and PZ.L.en[key] then
            result = PZ.L.en[key]
        else
            result = key
        end
    end
    _textCache[key] = result
    return result
end

-- ========================================================================
-- v1.3.0: SMART GARBAGE COLLECTOR (Solution 1)
-- ========================================================================
-- Collects Lua garbage only during "safe" moments: game is paused, inventory/
-- menus are open, or the player has been idle (speed == 0) for >= 2 seconds.
-- Runs on a tick timer (every ~3 seconds) to avoid overhead from OnTick spam.
PZ.gcState = {
    enabled = true,
    idleSince = nil,        -- timestamp when speed first hit 0
    lastRun = 0,            -- last time GC ran (seconds)
    runInterval = 10,       -- seconds between GC attempts
    stepBudget = 100,       -- collectgarbage("step", N) budget
    idleThreshold = 5,      -- seconds of zero-speed before we consider idle
}

local function isInventoryOpen()
    if type(getPlayerInv) ~= "function" then return false end
    local ok, inv = pcall(getPlayerInv)
    if not ok or inv == nil then return false end
    local m = inv.isVisible
    if m == nil then return false end
    local ok2, v = pcall(m, inv)
    return ok2 and v == true
end

local function isAnyMenuOpen()
    -- Check if any HyperionPZ window or main pause menu is showing
    if PZ.ui and PZ.ui:getIsVisible() then return true end
    if type(getCore) == "function" then
        local ok, core = pcall(getCore)
        if ok and core then
            local m = core.isGuiManagerVisible
            if m ~= nil then
                local ok2, v = pcall(m, core)
                if ok2 and v == true then return true end
            end
        end
    end
    return false
end

local function safe_getPlayer()
    if type(getPlayer) ~= "function" then return nil end
    local ok, p = pcall(getPlayer)
    if ok and p ~= nil then return p end
    return nil
end

function PZ.smartGC()
    if not PZ.gcState.enabled then return end
    if type(collectgarbage) ~= "function" then return end

    local now = os.time()
    if now - PZ.gcState.lastRun < PZ.gcState.runInterval then return end

    local core = coreObj()
    if core == nil then return end

    -- Condition 1: Game is paused
    local paused = false
    local m = core.isPaused
    if m ~= nil then
        local ok, v = pcall(m, core)
        if ok then paused = (v == true) end
    end

    -- Condition 2: Inventory or menu is open
    local menuOpen = isInventoryOpen() or isAnyMenuOpen()

    -- Condition 3: Player idle (speed == 0) for >= idleThreshold seconds
    local idleOk = false
    local player = safe_getPlayer()
    if player then
        local speed = 0
        local sm = player.getSpeed
        if sm ~= nil then
            local ok, v = pcall(sm, player)
            if ok and type(v) == "number" then speed = v end
        end
        if speed == 0 then
            if PZ.gcState.idleSince == nil then
                PZ.gcState.idleSince = now
            elseif now - PZ.gcState.idleSince >= PZ.gcState.idleThreshold then
                idleOk = true
            end
        else
            PZ.gcState.idleSince = nil
        end
    end

    if paused or menuOpen or idleOk then
        PZ.gcState.lastRun = now
        -- Use "step" for incremental collection during menu/inventory (less jarring)
        -- and full "collect" when the game is paused (user won't notice)
        if paused then
            pcall(collectgarbage, "collect")
        else
            pcall(collectgarbage, "step", PZ.gcState.stepBudget)
        end
    end
end

-- ========================================================================
-- v1.3.0: EXPERIMENTAL ENTITY CULLING (Solution 3)
-- ========================================================================
-- When enabled, periodically scans the zombie list and skips AI/animation
-- update ticks for zombies that meet ALL of:
--   * distance to player > CULL_DISTANCE (tiles)
--   * not in direct line-of-sight (simple LOS raycast via cell)
--   * no recent sound event within audio range
-- Protection: entirely wrapped in pcall. If any API call fails the feature
-- silently disables itself and the vanilla path runs uninterrupted.
PZ.cullingState = {
    enabled = false,
    CULL_DISTANCE = 40,
    AUDIO_RANGE = 20,
    LOS_CHECK = true,
    lastTick = 0,
    tickInterval = 3,       -- evaluate culling every N seconds (CPU budget)
    culled = 0,             -- count of currently culled entities (for debug)
    _disabled = false,      -- set true on first pcall failure to prevent retry
}

local function zombieDistanceToPlayer(z, px, py)
    local zm = z.getX
    if zm == nil then return math.huge end
    local ok, zx = pcall(zm, z)
    if not ok or type(zx) ~= "number" then return math.huge end
    local m2 = z.getY
    if m2 == nil then return math.huge end
    local ok2, zy = pcall(m2, z)
    if not ok2 or type(zy) ~= "number" then return math.huge end
    local dx, dy = zx - px, zy - py
    return math.sqrt(dx * dx + dy * dy)
end

local function hasLOS(cell, px, py, pz, zx, zy, zz)
    -- Try to use cell.raycastLOS (Build 42 exposes it on IsoCell)
    local m = cell.raycastLOS
    if m == nil then
        -- Fallback: if there is no LOS function, assume visible (safe default)
        return true
    end
    local ok, v = pcall(m, cell, px, py, pz, zx, zy, zz)
    if ok and type(v) == "boolean" then return v end
    -- If the call fails or returns unexpected type, assume visible
    return true
end

-- Snapshot active sound emitter positions ONCE per culling tick. Returns nil
-- when the API is unavailable (callers must then keep zombies active), or an
-- array (possibly empty) of {x, y} positions.
local function soundEmitterPositions()
    if type(getSoundManager) ~= "function" then return nil end
    local ok, sm = pcall(getSoundManager)
    if not ok or sm == nil then return nil end
    local m = sm.getSoundEmitters
    if m == nil then return nil end
    local ok2, emitters = pcall(m, sm)
    if not ok2 or emitters == nil then return nil end
    local sizeM = emitters.size
    if sizeM == nil then return nil end
    local ok3, count = pcall(sizeM, emitters)
    if not ok3 or type(count) ~= "number" then return nil end
    local getM = emitters.get
    if getM == nil then return nil end
    local out = {}
    for i = 0, count - 1 do
        local ok4, emitter = pcall(getM, emitters, i)
        if ok4 and emitter ~= nil then
            local exM = emitter.getX
            local eyM = emitter.getY
            if exM ~= nil and eyM ~= nil then
                local ok5, ex = pcall(exM, emitter)
                local ok6, ey = pcall(eyM, emitter)
                if ok5 and ok6 and type(ex) == "number" and type(ey) == "number" then
                    table.insert(out, { x = ex, y = ey })
                end
            end
        end
    end
    return out
end

function PZ.entityCullingTick()
    if not PZ.cullingState.enabled or PZ.cullingState._disabled then return end
    if type(getPlayer) ~= "function" or type(getCell) ~= "function" then return end

    local now = os.time()
    if now - PZ.cullingState.lastTick < PZ.cullingState.tickInterval then return end
    PZ.cullingState.lastTick = now

    local ok, err = pcall(function()
        local player = getPlayer()
        if player == nil then return end
        local cell = getCell()
        if cell == nil then return end
        local px, py = player:getX(), player:getY()
        local pz = player:getZ() or 0
        local getZM = cell.getZombieList
        if getZM == nil then return end
        local ok2, list = pcall(getZM, cell)
        if not ok2 or list == nil then return end
        local sizeM = list.size
        if sizeM == nil then return end
        local ok3, count = pcall(sizeM, list)
        if not ok3 or type(count) ~= "number" then return end

        if count == 0 then
            PZ.cullingState.culled = 0
            return
        end
        local batchSize = 8
        local processed = 0
        local cursor = PZ._cullCursor or 0
        local culledCount = 0
        local emitters = soundEmitterPositions()
        local audioR2 = PZ.cullingState.AUDIO_RANGE * PZ.cullingState.AUDIO_RANGE
        while processed < batchSize and processed < count do
            local idx = cursor % count
            local getM = list.get
            if getM == nil then break end
            local ok4, zombie = pcall(getM, list, idx)
            local shouldCull = false

            if ok4 and zombie ~= nil then
                local dist = zombieDistanceToPlayer(zombie, px, py)
                if dist > PZ.cullingState.CULL_DISTANCE then
                    shouldCull = true

                    -- Check line of sight
                    if PZ.cullingState.LOS_CHECK then
                        local zm = zombie.getX
                        local zm2 = zombie.getY
                        local zm3 = zombie.getZ
                        if zm ~= nil and zm2 ~= nil then
                            local okZx, zx = pcall(zm, zombie)
                            local okZy, zy = pcall(zm2, zombie)
                            local zz = 0
                            if zm3 ~= nil then
                                local okZz, v = pcall(zm3, zombie)
                                if okZz and type(v) == "number" then zz = v end
                            end
                            if okZx and okZy and type(zx) == "number" and type(zy) == "number" then
                                if hasLOS(cell, px, py, pz, zx, zy, zz) then
                                    shouldCull = false
                                elseif emitters == nil then
                                    shouldCull = false
                                else
                                    for _, e in ipairs(emitters) do
                                        local dx, dy = e.x - zx, e.y - zy
                                        if dx * dx + dy * dy <= audioR2 then
                                            shouldCull = false
                                            break
                                        end
                                    end
                                end
                            end
                        end
                    end
                end
            end

            if shouldCull then
                -- Cull: set the zombie to "inactive" state via update suppression
                -- Use setUpdateOnlyWhenVisible if available (Build 42 internal), or fall
                -- back to a meta-flag that Hooks.lua checks before calling zombie:update()
                local suppressM = zombie.setUpdateOnlyWhenVisible
                if suppressM ~= nil then
                    pcall(suppressM, zombie, true)
                else
                    zombie.__hyperionCulled = true
                end
                culledCount = culledCount + 1
            end
            cursor = cursor + 1
            processed = processed + 1
        end
        PZ._cullCursor = cursor % count
        PZ.cullingState.culled = culledCount
    end)
    if not ok then
        -- Feature disabled on any error to protect vanilla game behavior
        PZ.cullingState._disabled = true
        print("[HyperionPZ] Entity culling disabled due to error: " .. tostring(err))
    end
end

function PZ.isEntityCulled(zombie)
    if not PZ.cullingState.enabled or PZ.cullingState._disabled then return false end
    return zombie ~= nil and zombie.__hyperionCulled == true
end
