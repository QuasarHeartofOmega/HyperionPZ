-- HyperionPZ: settings engine, presets, persistence
HyperionPZ = HyperionPZ or {}
local PZ = HyperionPZ

PZ.version = "1.2.4"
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
PZ.groups = { "lighting", "world", "zombies", "textures", "system" }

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
    { id = "maxTex", group = "textures", kind = "int", restart = true,
      get = "getOptionMaxTextureSize", set = "setOptionMaxTextureSize",
      values = { 256, 512, 1024, 2048 }, labels = { "256", "512", "1024", "2048" } },
    { id = "maxVehTex", group = "textures", kind = "int", restart = true,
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
    },
}

PZ.cfg = nil
PZ.pendingRestart = {}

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
function PZ.t(key)
    local fullKey = "IGUI_HyperionPZ_" .. key
    if type(getText) == "function" then
        local ok, txt = pcall(getText, fullKey)
        if ok and type(txt) == "string" and txt ~= "" and txt ~= fullKey then
            return txt
        end
    end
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
    local obj = accessorObj(def)
    if not obj then return false end
    local m = obj[def.get]
    if m == nil then return false end
    return pcall(m, obj)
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
    local obj = accessorObj(def)
    if not obj then return nil end
    local m = obj[def.get]
    if m == nil then return nil end
    local ok, v = pcall(m, obj)
    if not ok then return nil end
    if def.kind == "bool" then
        if v == true or v == 1 then return 1 end
        return 0
    end
    if type(v) == "number" then return math.floor(v + 0.5) end
    return tonumber(v)
end

function PZ.setValue(def, value)
    if def.kind == "zoom" then return PZ.setZoomLimit(value) end
    local obj = accessorObj(def)
    if not obj then return false end
    if not def.set then return false end
    local m = obj[def.set]
    if m == nil then return false end
    local arg = value
    if def.kind == "bool" then arg = (value == 1) end
    local ok = pcall(m, obj, arg)
    return ok
end

function PZ.saveOptions()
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
            end
        end
        line = reader:readLine()
    end
    if reader.close ~= nil then pcall(reader.close, reader) end
end

function PZ.saveConfig()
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
    if changed then PZ.saveConfig() end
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
