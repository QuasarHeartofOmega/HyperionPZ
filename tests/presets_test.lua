-- HyperionPZ preset & translation integrity tests
local H = dofile("tests/harness.lua")
local check, PZ = H.check, H.PZ

-- settings structure
local groups = {}
for _, g in ipairs(PZ.groups) do groups[g] = true end
check(#PZ.settings == 39, "39 settings")
for _, def in ipairs(PZ.settings) do
    check(groups[def.group] == true, "valid group for " .. def.id)
    check(PZ.settingsById[def.id] == def, "settingsById has " .. def.id)
    if def.kind ~= "bool" then
        check(#def.values == #def.labels, "labels match values for " .. def.id)
    end
end

-- preset integrity: every preset covers every setting with a valid value
for _, name in ipairs(PZ.presetOrder) do
    local preset = PZ.presets[name]
    for _, def in ipairs(PZ.settings) do
        local v = preset[def.id]
        check(v ~= nil, name .. " defines " .. def.id)
        if def.kind == "bool" then
            check(v == 0 or v == 1, name .. "." .. def.id .. " is bool 0/1")
        else
            local found = false
            for _, allowed in ipairs(def.values) do if allowed == v then found = true end end
            check(found, name .. "." .. def.id .. " value allowed")
        end
    end
end

-- translation keys present in BOTH languages
local extra = { "title","subtitle","presets","settings","restore","autoApply","adaptive","adaptiveDesc",
    "adaptiveActive","adaptiveWatch","adaptiveOff","adaptiveStage2","availableCount","fpsLabel",
    "changedTip","adaptiveMarkTip","restartBanner","previewTitle","previewApply","previewCancel",
    "previewMore","previewEmpty","langNote","settingReset","rowResetTip","expNote","expTip",
    "restartNote","restartTip","unavailable","current","custom","none","appliedPreset","restored",
    "saved","on","off","scrollHint","r_storm","r_horde","r_rain","r_fog","r_drive","r_fps",
    "high","medium","low","lowest","legacy","all","groundRuts","groundOnly","noPuddles",
    "always","outdoors","never","staticSky","zombiesOnly","playersZombies",
    "blurDesat","blurOnly","desatOnly","noEffect" }
local function hasKey(lang, key)
    return H.trans[lang]["IGUI_HyperionPZ_" .. key] ~= nil
end
for _, def in ipairs(PZ.settings) do
    for _, lang in ipairs({ "RU", "EN" }) do
        check(hasKey(lang, "s_" .. def.id), lang .. " caption s_" .. def.id)
        check(hasKey(lang, "t_" .. def.id), lang .. " tooltip t_" .. def.id)
    end
end
for _, g in ipairs(PZ.groups) do
    check(hasKey("RU", "group_" .. g) and hasKey("EN", "group_" .. g), "group_" .. g .. " both langs")
end
for _, p in ipairs(PZ.presetOrder) do
    check(hasKey("RU", "preset_" .. p) and hasKey("EN", "preset_" .. p), "preset_" .. p .. " both langs")
    check(hasKey("RU", "preset_" .. p .. "_desc") and hasKey("EN", "preset_" .. p .. "_desc"), "preset desc " .. p)
end
for _, k in ipairs(extra) do
    check(hasKey("RU", k) and hasKey("EN", k), "UI key " .. k .. " both langs")
end

-- encoding rules: no Cyrillic in .lua, UTF-8 without BOM in Translate files
local function readFile(path)
    local f = assert(io.open(path, "rb"))
    local data = f:read("*a")
    f:close()
    return data
end
local function hasNonAscii(data)
    for i = 1, #data do if data:byte(i) > 127 then return true end end
    return false
end
local luaFiles = { "Adaptive.lua","Core.lua","FpsMeter.lua","Hooks.lua","Strings.lua","UI.lua" }
for _, f in ipairs(luaFiles) do
    local data = readFile("42/media/lua/client/HyperionPZ/" .. f)
    check(not hasNonAscii(data), "no non-ASCII bytes in " .. f)
end
for _, lang in ipairs({ "RU", "EN" }) do
    local path = "42/media/lua/shared/Translate/" .. lang .. "/IG_UI_" .. lang .. ".txt"
    local data = readFile(path)
    check(data:byte(1) ~= 0xEF or data:byte(2) ~= 0xBB or data:byte(3) ~= 0xBF, lang .. " file has no BOM")
    for k, _ in pairs(H.trans[lang]) do
        check(string.find(k, "^IGUI_HyperionPZ_") == 1, lang .. " key prefix " .. k)
    end
end
check(hasNonAscii(readFile("42/media/lua/shared/Translate/RU/IG_UI_RU.txt")), "RU file contains Cyrillic")
check(not hasNonAscii(readFile("42/media/lua/shared/Translate/EN/IG_UI_EN.txt")), "EN file is ASCII")

-- diff helper
check(type(PZ.presetDiff("ultraperf")) == "table", "presetDiff returns table")
check(PZ.availableCount() == 39, "availableCount 39")

H.finish()
