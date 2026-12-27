-- HyperionPZ: settings engine, presets, persistence
HyperionPZ = HyperionPZ or {}
local PZ = HyperionPZ

PZ.version = "1.1.0"
PZ.configFile = "HyperionPZ.ini"

local okCore, JavaCore = pcall(require, "zombie/core/Core")
if not okCore or not JavaCore then
    okCore, JavaCore = pcall(require, "zombie.core.Core")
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

-- kind: "bool" (0/1) or "int" (one of values)
-- restart: change only takes effect after game restart
PZ.groups = { "lighting", "world", "zombies", "textures", "system" }

PZ.settings = {
    { id = "lightingFps", group = "lighting", kind = "int",
      get = "getOptionLightingFps", set = "setOptionLightingFps",
      values = { 5, 10, 15, 20, 30, 60 }, labels = { "5", "10", "15", "20", "30", "60" } },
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
      labels = { "all", "groundRuts", "groundOnly", "off" } },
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
      get = "getOption3dGroundItem", set = "setOption3dGroundItem" },

    { id = "tieredUpdates", group = "zombies", kind = "bool",
      get = "getOptionTieredZombieUpdates", set = "setOptionTieredZombieUpdates" },
    { id = "ragdolls", group = "zombies", kind = "int", experimental = true,
      get = "getOptionMaxActiveRagdolls", set = "setOptionMaxActiveRagdolls",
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
      get = "getOptionUiFbo", set = "setOptionUiFbo" },
    { id = "uiFps", group = "system", kind = "int",
      get = "getOptionUiRenderFps", set = "setOptionUiRenderFps",
      values = { 10, 15, 20, 25, 30 }, labels = { "10", "15", "20", "25", "30" } },
    { id = "fpsCap", group = "system", kind = "int",
      get = "getOptionLockFps", set = "setOptionLockFps",
      values = { 30, 45, 60, 75, 90, 120, 165, 240, 244 },
      labels = { "30", "45", "60", "75", "90", "120", "165", "240", "244" } },
    { id = "uncapped", group = "system", kind = "bool",
      get = "getOptionUncappedFps", set = "setOptionUncappedFps" },
    { id = "vsync", group = "system", kind = "bool",
      get = "getOptionVsync", set = "setOptionVsync" },
}

PZ.settingsById = {}
for _, def in ipairs(PZ.settings) do PZ.settingsById[def.id] = def end

PZ.presetOrder = { "ultraperf", "perf", "balance", "quality", "ultraquality" }

PZ.presets = {
    ultraperf = {
        lightingFps = 5, skybox = SKY_STATIC, reflections = 0, fogQuality = 2,
        corpseShadows = 0, bloodDecals = 2, noLightning = 1,
        waterQuality = 2, puddles = PUD_NONE, puddlesQuality = 2, precipitation = 1,
        windEffects = 0, doorEffects = 0, containerOutline = 1, items3d = 0,
        tieredUpdates = 1, ragdolls = 0, physicsHit = 0,
        compression = 1, texture2x = 0, maxTex = 256, maxVehTex = 256,
        mipmaps = 1, simpleClothing = 2, simpleWeapon = 1, highResPlacedItems = 0,
        searchModeEffect = 3,
        uiFbo = 1, uiFps = 15, fpsCap = 60, uncapped = 0, vsync = 0,
    },
    perf = {
        lightingFps = 10, skybox = SKY_STATIC, reflections = 0, fogQuality = 1,
        corpseShadows = 0, bloodDecals = 4, noLightning = 1,
        waterQuality = 1, puddles = PUD_GROUND, puddlesQuality = 2, precipitation = 1,
        windEffects = 0, doorEffects = 1, containerOutline = 1, items3d = 0,
        tieredUpdates = 1, ragdolls = 10, physicsHit = 0,
        compression = 1, texture2x = 0, maxTex = 256, maxVehTex = 512,
        mipmaps = 1, simpleClothing = 1, simpleWeapon = 1, highResPlacedItems = 0,
        searchModeEffect = 3,
        uiFbo = 1, uiFps = 20, fpsCap = 60, uncapped = 0, vsync = 0,
    },
    balance = {
        lightingFps = 15, skybox = SKY_MEDIUM, reflections = 0, fogQuality = 1,
        corpseShadows = 1, bloodDecals = 6, noLightning = 0,
        waterQuality = 1, puddles = PUD_RUTS, puddlesQuality = 1, precipitation = 0,
        windEffects = 1, doorEffects = 1, containerOutline = 1, items3d = 1,
        tieredUpdates = 1, ragdolls = 20, physicsHit = 1,
        compression = 1, texture2x = 0, maxTex = 512, maxVehTex = 512,
        mipmaps = 1, simpleClothing = 0, simpleWeapon = 0, highResPlacedItems = 1,
        searchModeEffect = 0,
        uiFbo = 1, uiFps = 20, fpsCap = 60, uncapped = 0, vsync = 0,
    },
    quality = {
        lightingFps = 20, skybox = SKY_HIGH, reflections = 1, fogQuality = 0,
        corpseShadows = 1, bloodDecals = 8, noLightning = 0,
        waterQuality = 0, puddles = PUD_ALL, puddlesQuality = 0, precipitation = 0,
        windEffects = 1, doorEffects = 1, containerOutline = 1, items3d = 1,
        tieredUpdates = 1, ragdolls = 50, physicsHit = 1,
        compression = 1, texture2x = 1, maxTex = 1024, maxVehTex = 1024,
        mipmaps = 1, simpleClothing = 0, simpleWeapon = 0, highResPlacedItems = 1,
        searchModeEffect = 0,
        uiFbo = 1, uiFps = 25, fpsCap = 120, uncapped = 0, vsync = 0,
    },
    ultraquality = {
        lightingFps = 30, skybox = SKY_HIGH, reflections = 1, fogQuality = 0,
        corpseShadows = 1, bloodDecals = 10, noLightning = 0,
        waterQuality = 0, puddles = PUD_ALL, puddlesQuality = 0, precipitation = 0,
        windEffects = 1, doorEffects = 1, containerOutline = 1, items3d = 1,
        tieredUpdates = 1, ragdolls = 100, physicsHit = 1,
        compression = 1, texture2x = 1, maxTex = 2048, maxVehTex = 2048,
        mipmaps = 1, simpleClothing = 0, simpleWeapon = 0, highResPlacedItems = 1,
        searchModeEffect = 0,
        uiFbo = 1, uiFps = 30, fpsCap = 244, uncapped = 0, vsync = 0,
    },
}

PZ.cfg = nil

-- Adaptive mode hooks (implemented in Adaptive.lua, safe no-ops otherwise)
function PZ.adaptiveReset() end
function PZ.onUserChanged(id, value) end

function PZ.detectLang()
    local ok, name = pcall(function() return getCore():getOptionLanguageName() end)
    if ok and type(name) == "string" and string.find(string.lower(name), "russian") then
        return "ru"
    end
    return "en"
end

function PZ.getLang()
    if PZ.cfg and PZ.cfg.lang then return PZ.cfg.lang end
    return PZ.detectLang()
end

function PZ.t(key)
    local lang = PZ.getLang()
    local tbl = PZ.L and PZ.L[lang]
    if tbl and tbl[key] then return tbl[key] end
    if PZ.L and PZ.L.en[key] then return PZ.L.en[key] end
    return key
end

function PZ.available(def)
    local core = getCore()
    return core[def.get] ~= nil and core[def.set] ~= nil
end

function PZ.getValue(def)
    if not PZ.available(def) then return nil end
    local core = getCore()
    local ok, v = pcall(core[def.get], core)
    if not ok then return nil end
    if def.kind == "bool" then
        if v == true or v == 1 then return 1 end
        return 0
    end
    if type(v) == "number" then return math.floor(v + 0.5) end
    return tonumber(v)
end

function PZ.setValue(def, value)
    if not PZ.available(def) then return false end
    local core = getCore()
    local arg = value
    if def.kind == "bool" then arg = (value == 1) end
    local ok = pcall(core[def.set], core, arg)
    return ok
end

function PZ.saveOptions()
    local core = getCore()
    if core.SaveOptions then
        pcall(core.SaveOptions, core)
    elseif core.saveOptions then
        pcall(core.saveOptions, core)
    end
end

function PZ.ensureLoaded()
    if PZ.cfg then return end
    PZ.cfg = { autoApply = true, adaptive = false, lang = nil, preset = nil, custom = {}, orig = {} }
    local reader = getFileReader(PZ.configFile, true)
    if not reader then return end
    local line = reader:readLine()
    while line do
        local k, v = string.match(line, "^([^=]+)=(.*)$")
        if k and v then
            if k == "autoApply" then
                PZ.cfg.autoApply = (v == "1")
            elseif k == "adaptive" then
                PZ.cfg.adaptive = (v == "1")
            elseif k == "lang" then
                if v == "ru" or v == "en" then PZ.cfg.lang = v end
            elseif k == "preset" then
                if v ~= "" and v ~= "custom" then PZ.cfg.preset = v end
            elseif string.find(k, "^custom%.") then
                PZ.cfg.custom[string.sub(k, 8)] = tonumber(v)
            elseif string.find(k, "^orig%.") then
                PZ.cfg.orig[string.sub(k, 6)] = tonumber(v)
            end
        end
        line = reader:readLine()
    end
    reader:close()
end

function PZ.saveConfig()
    if not PZ.cfg then return end
    local writer = getFileWriter(PZ.configFile, true, false)
    if not writer then return end
    writer:write("autoApply=" .. (PZ.cfg.autoApply and "1" or "0") .. "\n")
    writer:write("adaptive=" .. (PZ.cfg.adaptive and "1" or "0") .. "\n")
    if PZ.cfg.lang then writer:write("lang=" .. PZ.cfg.lang .. "\n") end
    writer:write("preset=" .. (PZ.cfg.preset or "") .. "\n")
    for id, v in pairs(PZ.cfg.custom) do
        if v ~= nil then writer:write("custom." .. id .. "=" .. tostring(v) .. "\n") end
    end
    for id, v in pairs(PZ.cfg.orig) do
        if v ~= nil then writer:write("orig." .. id .. "=" .. tostring(v) .. "\n") end
    end
    writer:close()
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
                if def.restart and old ~= v then restartNeeded = true end
            end
        end
    end
    PZ.saveOptions()
    return applied, restartNeeded
end

-- returns appliedCount, restartNeeded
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
        PZ.onUserChanged(id, value)
    end
    return ok, (def.restart and old ~= value) or false
end

function PZ.restoreOriginals()
    PZ.ensureLoaded()
    PZ.adaptiveReset()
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
