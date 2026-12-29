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
        if def.src == "lod" then
            -- v1.7.0: animation LOD is opt-in only, never in presets
            check(v == nil, name .. " keeps opt-in " .. def.id .. " out of presets")
        elseif def.id == "newRoofHiding" and name ~= "ultraperf" and name ~= "perf" then
            check(v == nil, name .. " leaves newRoofHiding at the user value")
        else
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
end

-- translation keys present in BOTH languages
local extra = { "title","subtitle","presets","settings","restore","autoApply","adaptive","adaptiveDesc",
    "adaptiveActive","adaptiveWatch","adaptiveOff","adaptiveStage2","alifeDetected","availableCount","fpsLabel",
    "changedTip","adaptiveMarkTip","restartBanner","previewTitle","previewApply","previewCancel",
    "previewMore","previewEmpty","langNote","settingReset","rowResetTip","expNote","expTip",
    "restartNote","restartTip","unavailable","current","custom","none","appliedPreset","restored",
    "saved","on","off","scrollHint","r_storm","r_horde","r_rain","r_fog","r_drive","r_fps",
    "high","medium","low","lowest","legacy","all","groundRuts","groundOnly","noPuddles",
    "always","outdoors","never","staticSky","zombiesOnly","playersZombies",
    "blurDesat","blurOnly","desatOnly","noEffect",
    "bench","benchRunning","benchKeep","benchRevert","benchHint" }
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
-- Encoding policy (updated 1.4.3): Lua files must be valid UTF-8. Code (outside
-- comments) must stay ASCII and Strings.lua must be pure ASCII: Build 42's Lua
-- compiler turns every non-ASCII character of a source string literal into its
-- low byte, so Cyrillic may live only in the JSON translation tables.
-- Dedication comments may use UTF-8.
local function stripComments(data)
    data = data:gsub("%-%-%[%[.-%]%]", "")
    data = data:gsub("%-%-[^\n]*", "")
    return data
end
local function validUtf8(data)
    local i = 1
    while i <= #data do
        local b = data:byte(i)
        if b < 0x80 then i = i + 1
        elseif b >= 0xC2 and b <= 0xDF then
            if i+1 > #data then return false end
            local b2 = data:byte(i+1); if b2<0x80 or b2>0xBF then return false end; i = i + 2
        elseif b >= 0xE0 and b <= 0xEF then
            if i+2 > #data then return false end
            local b2,b3 = data:byte(i+1),data:byte(i+2)
            if b2<0x80 or b2>0xBF or b3<0x80 or b3>0xBF then return false end
            if b==0xE0 and b2<0xA0 then return false end
            if b==0xED and b2>0x9F then return false end
            i = i + 3
        elseif b >= 0xF0 and b <= 0xF4 then
            if i+3 > #data then return false end
            local b2,b3,b4 = data:byte(i+1),data:byte(i+2),data:byte(i+3)
            if b2<0x80 or b2>0xBF or b3<0x80 or b3>0xBF or b4<0x80 or b4>0xBF then return false end
            if b==0xF0 and b2<0x90 then return false end
            if b==0xF4 and b2>0x8F then return false end
            i = i + 4
        else return false end
    end
    return true
end
for _, f in ipairs(luaFiles) do
    local data = readFile("42/media/lua/client/HyperionPZ/" .. f)
    check(validUtf8(data), f .. " is valid UTF-8")
    check(not hasNonAscii(stripComments(data)), "no non-ASCII code in " .. f)
    if f == "Strings.lua" then
        check(not hasNonAscii(data), "Strings.lua is pure ASCII (B42 lexer mangles non-ASCII literals)")
    end
end
-- Build 42.23's Translator reads ONLY IG_UI_<LANG>.json; the legacy .txt tables
-- are ignored by the engine and kept for older 42.x builds, so both copies of
-- every string must stay identical.
for _, lang in ipairs({ "RU", "EN" }) do
    for _, ext in ipairs({ "json", "txt" }) do
        local path = "42/media/lua/shared/Translate/" .. lang .. "/IG_UI_" .. lang .. "." .. ext
        local data = readFile(path)
        check(data:byte(1) ~= 0xEF or data:byte(2) ~= 0xBB or data:byte(3) ~= 0xBF, lang .. " " .. ext .. " has no BOM")
    end
    for k, _ in pairs(H.trans[lang]) do
        check(string.find(k, "^IGUI_HyperionPZ_") == 1, lang .. " key prefix " .. k)
    end
    assert(loadfile("42/media/lua/shared/Translate/" .. lang .. "/IG_UI_" .. lang .. ".txt"))()
end
for _, pair in ipairs({ { "RU", IG_UI_RU }, { "EN", IG_UI_EN } }) do
    local lang, txt = pair[1], pair[2]
    local n, bad = 0, 0
    for k, v in pairs(txt) do
        n = n + 1
        if H.trans[lang][k] ~= v then bad = bad + 1 end
    end
    for k in pairs(H.trans[lang]) do
        if txt[k] == nil then bad = bad + 1 end
    end
    check(n == 167 and bad == 0, lang .. " .json matches .txt (" .. n .. " keys, " .. bad .. " diffs)")
end
check(hasNonAscii(readFile("42/media/lua/shared/Translate/RU/IG_UI_RU.json")), "RU json contains Cyrillic")
check(not hasNonAscii(readFile("42/media/lua/shared/Translate/EN/IG_UI_EN.json")), "EN json is ASCII")
check(PZ.L.ru ~= PZ.L.en, "ru fallback is real Russian (v1.7.0), not an en alias")

-- diff helper
check(type(PZ.presetDiff("ultraperf")) == "table", "presetDiff returns table")
check(PZ.availableCount() == 36, "availableCount 36")

H.finish()
