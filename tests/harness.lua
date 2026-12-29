-- HyperionPZ test harness: stubbed game API + mod loader (real file order)
local H = {}
_G.HyperionTest = H

H.failures = 0

-- Kahlua behaves unlike stock Lua: a java.lang.RuntimeException raised by
-- calling a nil member is STILL dumped as a full stack trace to the console by
-- KahluaThread.flushErrorMessage even when the call is wrapped in pcall. Plain
-- Lua 5.1 swallows it silently, so the original bug (492 traces/scene in
-- console.txt) passed CI unnoticed. Count every exception that pcall catches so
-- a regression test can assert the probe NEVER triggers one: H.caught must stay
-- 0 across availability/getValue/setValue on missing engine members.
H.caught = 0
do
    local realPcall = _G.pcall
    local unpack = table.unpack or unpack -- luacheck: ignore 143
    _G.pcall = function(...)
        local r = { realPcall(...) }
        if not r[1] then H.caught = H.caught + 1 end
        return unpack(r)
    end
end
function H.check(cond, msg)
    if cond then print("PASS: " .. msg)
    else H.failures = H.failures + 1; print("FAIL: " .. msg) end
end
function H.finish()
    print(H.failures == 0 and "ALL TESTS PASSED" or ("FAILURES: " .. H.failures))
    if H.failures > 0 then os.exit(1) end
end

H.store = {
    lightingFps = 15, skybox = 1, reflections = true, fogQuality = 0,
    corpseShadows = true, bloodDecals = 10, noLightning = false,
    waterQuality = 0, puddles = 0, puddlesQuality = 0, precipitation = 1,
    windEffects = true, doorEffects = true, containerOutline = true, items3d = true, newRoofHiding = true,
    tieredUpdates = true, ragdolls = 20, physicsHit = true,
    compression = true, maxTex = 1, maxVehTex = 2,
    mipmaps = true, simpleClothing = 1, simpleWeapon = false, highResPlacedItems = true,
    searchModeEffect = 1,
    uiFbo = true, uiFps = 20, fpsCap = 60, uncapped = false, vsync = false,
    zoom2x = "50;75;125;150;175;200",
}
H.core = { saved = 0, language = "Russian" }
H.perf = {}
local core, perf, store = H.core, H.perf, H.store

function core:getScreenWidth() return 1920 end
function core:getScreenHeight() return 1080 end
function core:getOptionLanguageName() return self.language end
function core:getKey(name) if name == "HyperionPZ" then return 66 end return 0 end
function core:saveOptions() self.saved = self.saved + 1 end
function core:getOptionZoomLevels2x() return store.zoom2x end
function core:setOptionZoomLevels2x(s) store.zoom2x = s end
function core:zoomLevelsChanged() self.zoomChanged = (self.zoomChanged or 0) + 1 end
function getCore() return core end
function getPerformance() return perf end
function perf:getFramerate() return store.fpsCap end
function perf:setFramerate(v) store.fpsCap = v end

-- Build 42.23: the engine's Translator only reads IG_UI_<LANG>.json (flat
-- {"KEY": "value"} objects, UTF-8). The legacy .txt tables are ignored in game
-- (presets_test asserts they stay in sync with the JSON copies).
local function readFile(path)
    local f = assert(io.open(path, "rb"))
    local data = f:read("*a")
    f:close()
    return data
end
local function parseFlatJson(src)
    local out, n = {}, 0
    for k, v in src:gmatch('"([^"\\]+)"%s*:%s*"([^"\\]*)"') do
        assert(out[k] == nil, "duplicate JSON key " .. k)
        out[k] = v
        n = n + 1
    end
    assert(n > 0, "no JSON entries parsed")
    return out
end
H.trans = {
    RU = parseFlatJson(readFile("42/media/lua/shared/Translate/RU/IG_UI_RU.json")),
    EN = parseFlatJson(readFile("42/media/lua/shared/Translate/EN/IG_UI_EN.json")),
}
local function transLookup(key)
    local lang = (core.language == "Russian") and "RU" or "EN"
    return H.trans[lang][key]
end

function getTextOrNull(key)
    return transLookup(key)
end

-- Build 42: getTextOrNull is gone from the Kahlua base library, so the mod
-- reads every string through getText(), which returns the key itself when the
-- translation table has no entry for it.
function getText(key)
    local txt = transLookup(key)
    if txt == nil or txt == "" then return key end
    return txt
end

H.files = {}

-- Build 42 per-mod storage: Zomboid/mod_storage/<ModID>/ (the ONLY persistence
-- API since 1.2.3 -- the legacy getFileReader/getFileWriter globals are not
-- stubbed on purpose, so any leftover call fails the tests). reader() returns
-- nil when the file does not exist, exactly like ModStorage does in the game.
function getModStorage()
    return {
        reader = function(self, name)
            local content = H.files[name]
            if content == nil then return nil end
            local lines = {}
            for l in string.gmatch(content, "[^\n]+") do table.insert(lines, l) end
            local i = 0
            return {
                readLine = function(s) i = i + 1; return lines[i] end,
                close = function(s) end,
            }
        end,
        writer = function(self, name)
            local buf = {}
            return {
                write = function(s, str) table.insert(buf, str) end,
                close = function(s) H.files[name] = table.concat(buf) end,
            }
        end,
        appender = function(self, name)
            local buf = { H.files[name] or "" }
            return {
                write = function(s, str) table.insert(buf, str) end,
                close = function(s) H.files[name] = table.concat(buf) end,
            }
        end,
    }
end

local realRequire = require
function require(name) -- luacheck: ignore 121
    if name == "zombie/core/Core" or name == "zombie.core.Core" then
        return {
            iPerfSkybox_Static = 2, iPerfSkybox_Medium = 1, iPerfSkybox_High = 0,
            iPerfPuddles_All = 0, iPerfPuddles_GroundWithRuts = 1,
            iPerfPuddles_GroundOnly = 2, iPerfPuddles_None = 3,
        }
    end
    return realRequire(name)
end

H.events = {}
local function mkEvent(name)
    H.events[name] = {}
    return { Add = function(cb) table.insert(H.events[name], cb) end }
end
Events = {}
for _, n in ipairs({ "OnKeyPressed", "OnGameBoot", "OnGameStart", "OnTick",
                     "OnMainMenuEnter", "OnPreUIDraw", "OnPostUIDraw", "OnPostDraw" }) do
    Events[n] = mkEvent(n)
end
function H.fire(name, ...)
    for _, cb in ipairs(H.events[name] or {}) do cb(...) end
end

keyBinding = {}
Keyboard = { KEY_F8 = 66 }

ISButton = {}
function ISButton:new(x, y, w, h, title, target, fn)
    local o = { x = x, y = y, width = w, height = h, title = title, onclick = fn }
    setmetatable(o, { __index = ISButton })
    return o
end
function ISButton:initialise() end
function ISButton:instantiate() end
function ISButton:setTitle(t) self.title = t end
function ISButton:getTitle() return self.title end
function ISButton:getHeight() return self.height end
function ISButton:getY() return self.y end

MainScreen = { create = function(self) self.created = true end }
function MainScreen:getHeight() return 1080 end
function MainScreen:getChildren()
    return { size = function() return #(self.children or {}) end,
             get = function(_, i) return self.children[i + 1] end }
end
function MainScreen:addChild(c) self.children = self.children or {}; table.insert(self.children, c) end

ISPanel = {}
function ISPanel:derive(name)
    local cls = { __name = name }
    setmetatable(cls, { __index = ISPanel })
    return cls
end
function ISPanel:new(x, y, w, h)
    local o = { x = x, y = y, width = w, height = h, visible = true, children = {} }
    setmetatable(o, { __index = ISPanel })
    return o
end
function ISPanel:initialise() if self.create then self:create() end end
function ISPanel:instantiate() end
function ISPanel:render() end
function ISPanel:getWidth() return self.width end
function ISPanel:getHeight() return self.height end
function ISPanel:getAbsoluteX() return self.x + (self.parent and self.parent:getAbsoluteX() or 0) end
function ISPanel:getAbsoluteY() return self.y + (self.parent and self.parent:getAbsoluteY() or 0) end
function ISPanel:setAnchorLeft(v) end
function ISPanel:setAnchorTop(v) end
function ISPanel:setStencilRect(x, y, w, h) end
function ISPanel:clearStencilRect() end
function ISPanel:drawRect(...) end
function ISPanel:drawRectBorder(...) end
function ISPanel:drawText(...) end
function ISPanel:drawTextCentre(...) end
function ISPanel:setVisible(v) self.visible = v end
function ISPanel:getIsVisible() return self.visible end
function ISPanel:addToUIManager() end
function ISPanel:removeFromUIManager() end
function ISPanel:bringToTop() end
function ISPanel:addChild(c) c.parent = self; table.insert(self.children, c) end
function ISPanel:getChildren() return self.children end

UIFont = { Small = 1, Medium = 2, Large = 3 }
function getTextManager()
    return {
        MeasureStringX = function(self, font, text) return string.len(text) * 7 end,
        getFontHeight = function(self, font) return 14 end,
    }
end
H.mouseX, H.mouseY = 0, 0
function getMouseX() return H.mouseX end
function getMouseY() return H.mouseY end

H.zombies = {}
H.climate = { storm = false, rain = 0, fog = 0 }
H.player = { x = 1000, y = 1000, vehicle = nil }
function getCell()
    return { getZombieList = function(self)
        return {
            size = function(self) return #H.zombies end,
            get = function(self, i) return H.zombies[i + 1] end,
        }
    end }
end
function getClimateManager()
    return {
        getIsThunderStorming = function(self) return H.climate.storm end,
        getPrecipitationIntensity = function(self) return H.climate.rain end,
        getFogIntensity = function(self) return H.climate.fog end,
    }
end
-- v1.8.0: virtualization API mock (existence-only; functional mocks live in v180_test)
VirtualZombieManager = { instance = {
    removeZombieFromWorld = function(self, z) return true end,
    addToReusable = function(self, z) end,
    reusableZombiesSize = function(self) return 0 end,
} }
function addVirtualZombie(x, y) end
function isClient() return false end

function getPlayer()
    return {
        getX = function(self) return H.player.x end,
        getY = function(self) return H.player.y end,
        getVehicle = function(self) return H.player.vehicle end,
    }
end
function H.setZombies(n, dist)
    H.zombies = {}
    for i = 1, n do
        table.insert(H.zombies, {
            getX = function(self) return H.player.x + dist end,
            getY = function(self) return H.player.y end,
        })
    end
end

-- load mod in the REAL alphabetical order
local base = "42/media/lua/client/HyperionPZ/"
for _, f in ipairs({ "Adaptive.lua", "Core.lua", "FpsMeter.lua", "Hooks.lua", "Strings.lua", "UI.lua" }) do
    assert(loadfile(base .. f))()
end
H.PZ = HyperionPZ

for _, def in ipairs(H.PZ.settings) do
    if def.kind ~= "zoom" and def.get then
        local obj = (def.src == "perf") and perf or core
        obj[def.get] = function(self) return store[def.id] end
        obj[def.set] = function(self, v) store[def.id] = v end
    end
end

return H
