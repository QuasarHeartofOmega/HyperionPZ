-- HyperionPZ smoke test with stubbed game API
local failures = 0
local function check(cond, msg)
    if cond then print("PASS: " .. msg) else failures = failures + 1; print("FAIL: " .. msg) end
end

-- ==== stubs ====
local store = {}
local core = {}
local defaults = {
    lightingFps = 15, skybox = 1, reflections = true, fogQuality = 0,
    corpseShadows = true, bloodDecals = 10, noLightning = false,
    waterQuality = 0, puddles = 0, puddlesQuality = 0, precipitation = 0,
    windEffects = true, doorEffects = true, containerOutline = true, items3d = true,
    tieredUpdates = true, ragdolls = 20, physicsHit = true,
    compression = true, texture2x = true, maxTex = 256, maxVehTex = 512,
    mipmaps = true, simpleClothing = 0, simpleWeapon = false,
    uiFbo = true, uiFps = 20, fpsCap = 60, uncapped = false, vsync = false,
}
for k, v in pairs(defaults) do store[k] = v end

function core:getScreenWidth() return 1920 end
function core:getScreenHeight() return 1080 end
function core:getOptionLanguageName() return "Russian" end
function core:getKey(name) if name == "HyperionPZ" then return 66 end return 0 end
function core:SaveOptions() core.saved = (core.saved or 0) + 1 end
function getCore() return core end

local files = {}
function getFileReader(name, create)
    local content = files[name] or ""
    local lines = {}
    for l in string.gmatch(content, "[^\n]+") do table.insert(lines, l) end
    local i = 0
    return {
        readLine = function(self) i = i + 1; return lines[i] end,
        close = function(self) end,
    }
end
function getFileWriter(name, create, append)
    local buf = {}
    return {
        write = function(self, s) table.insert(buf, s) end,
        close = function(self) files[name] = table.concat(buf) end,
    }
end

local realRequire = require
function require(name)
    if name == "zombie/core/Core" or name == "zombie.core.Core" then
        return {
            iPerfSkybox_Static = 0, iPerfSkybox_Medium = 1, iPerfSkybox_High = 2,
            iPerfPuddles_All = 0, iPerfPuddles_GroundWithRuts = 1,
            iPerfPuddles_GroundOnly = 2, iPerfPuddles_None = 3,
        }
    end
    return realRequire(name)
end

local eventCbs = {}
local function mkEvent() return { Add = function(cb) table.insert(eventCbs, cb) end } end
Events = { OnKeyPressed = mkEvent(), OnGameBoot = mkEvent(), OnGameStart = mkEvent() }
keyBinding = {}
Keyboard = { KEY_F8 = 66 }
MainScreen = { create = function(self) self.created = true end }
ISButton = {}
function ISButton:new(x, y, w, h, title, target, fn)
    local o = { onclick = fn }
    setmetatable(o, { __index = ISButton })
    return o
end
function ISButton:initialise() end
function ISButton:instantiate() end
function ISButton:setTitle(t) self.title = t end

-- ISPanel stub
ISPanel = {}
function ISPanel:derive(name)
    local cls = {}
    cls.__name = name
    setmetatable(cls, { __index = ISPanel })
    return cls
end
function ISPanel:new(x, y, w, h)
    local o = { x = x, y = y, width = w, height = h, visible = true }
    setmetatable(o, { __index = ISPanel })
    return o
end
function ISPanel:initialise() if self.create then self:create() end end
function ISPanel:render() end
function ISPanel:getWidth() return self.width end
function ISPanel:getHeight() return self.height end
function ISPanel:getAbsoluteX() return self.x end
function ISPanel:getAbsoluteY() return self.y end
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
function ISPanel:addChild(c) end

UIFont = { Small = 1, Medium = 2, Large = 3 }
function getTextManager()
    return {
        MeasureStringX = function(self, font, text) return string.len(text) * 7 end,
        getFontHeight = function(self, font) return 14 end,
    }
end
local mouseX, mouseY = 0, 0
function getMouseX() return mouseX end
function getMouseY() return mouseY end

-- ==== load mod files ====
local base = "42/media/lua/client/HyperionPZ/"
for _, f in ipairs({ "Strings.lua", "Core.lua", "UI.lua", "Hooks.lua" }) do
    local chunk = assert(loadfile(base .. f))
    chunk()
end
local PZ = HyperionPZ

-- attach getters/setters based on definitions (like the real Core)
for _, def in ipairs(PZ.settings) do
    core[def.get] = function(self) return store[def.id] end
    core[def.set] = function(self, v) store[def.id] = v end
end

-- ==== tests ====
PZ.ensureLoaded()
check(PZ.getLang() == "ru", "language auto-detected as ru")
check(PZ.t("preset_ultraperf") == "Ультра-производительность", "RU strings resolve")

check(#keyBinding == 1 and keyBinding[1].key == 66, "F8 keybinding registered")

-- preset apply
local applied, restart = PZ.applyPreset("ultraperf")
check(applied == #PZ.settings, "all 30 settings applied (" .. tostring(applied) .. ")")
check(store.lightingFps == 5, "ultraperf lightingFps=5")
check(store.skybox == 0, "ultraperf static sky")
check(store.puddles == 3, "ultraperf puddles none")
check(store.ragdolls == 0, "ultraperf ragdolls 0")
check(store.vsync == false, "ultraperf vsync off (bool type)")
check(store.reflections == false, "ultraperf reflections off")
check(store.texture2x == false and restart == true, "restart flag for texture2x")
check(PZ.cfg.orig.lightingFps == 15, "originals snapshot taken before apply")
check(core.saved and core.saved > 0, "SaveOptions called")

-- custom change
local ok = PZ.setCustom("lightingFps", 15)
check(ok and store.lightingFps == 15, "custom value applied")
check(PZ.cfg.preset == nil and PZ.cfg.custom.lightingFps == 15, "custom profile recorded")

-- cycling
local def = PZ.settingsById.fpsCap
check(PZ.cycleValue(def, 244, 1) == 30, "int cycle wraps forward")
check(PZ.cycleValue(def, 30, -1) == 244, "int cycle wraps backward")
check(PZ.cycleValue(PZ.settingsById.vsync, 0, 1) == 1, "bool toggle")

-- value labels
check(PZ.valueLabel(PZ.settingsById.waterQuality, 2) == "Низкое", "enum label localized")
check(PZ.valueLabel(PZ.settingsById.bloodDecals, 2) == "20%", "blood percent label")

-- persistence roundtrip
PZ.saveConfig()
PZ.cfg = nil
PZ.ensureLoaded()
check(PZ.cfg.custom.lightingFps == 15, "custom persisted")
check(PZ.cfg.orig.lightingFps == 15, "originals persisted")
check(PZ.cfg.autoApply == true, "autoApply persisted")

-- restore
PZ.restoreOriginals()
check(store.lightingFps == 15 and store.vsync == false and store.texture2x == true,
    "restore returns original values")

-- auto-apply path
PZ.applyPreset("balance")
PZ.applySaved()
check(store.lightingFps == 15 and store.skybox == 1, "applySaved re-applies preset")

-- UI open/render/click
PZ.openUI()
local ui = PZ.ui
check(ui ~= nil and ui:getIsVisible(), "UI opened")
mouseX, mouseY = ui:getAbsoluteX() + 100, ui:getAbsoluteY() + 100
ui:render()
check(#ui.regions > 20, "UI regions built (" .. tostring(#ui.regions) .. ")")

-- click ultra-quality preset button (first preset row y=82..118, x=14..250)
ui:clickRegion(100, 90, 1)
check(PZ.cfg.preset == "ultraperf", "preset button click applies preset")

-- click a setting row: find its region
local target
for _, r in ipairs(ui.regions) do
    if r.kind == "setting" and r.id == "lightingFps" then target = r end
end
check(target ~= nil, "lightingFps row visible")
if target then
    local before = store.lightingFps
    ui:clickRegion(target.x + 10, target.y + 5, 1)
    check(store.lightingFps ~= before, "setting row click cycles value")
end

-- scroll
ui:onMouseWheel(-5)
check(ui.scroll > 0, "mouse wheel scrolls")
ui:onMouseWheel(100)
check(ui.scroll == 0, "scroll clamped at top")

-- close via toggle
PZ.toggleUI()
check(not ui:getIsVisible(), "toggle closes UI")

-- hotkey callback
local pressed = false
for _, cb in ipairs(eventCbs) do end
-- find OnKeyPressed callback: it is first registered
-- simulate by calling all callbacks with key 66 (only key handler reacts)
PZ.closeUI()
for _, cb in ipairs(eventCbs) do
    local okc = pcall(cb, 66)
end
check(PZ.ui and PZ.ui:getIsVisible(), "F8 hotkey opens UI")

-- MainScreen hook
local ms = setmetatable({}, { __index = MainScreen })
ms.getHeight = function(self) return 1080 end
ms.addChild = function(self, c) self.child = c end
MainScreen.create(ms)
check(ms.created and ms.hyperionBtn ~= nil, "main menu button injected")
ms.hyperionBtn.onclick()
check(PZ.ui:getIsVisible(), "main menu button opens UI")

-- unavailable option resilience
core.getOptionMaxActiveRagdolls = nil
check(PZ.available(PZ.settingsById.ragdolls) == false, "missing getter detected")
local ok2 = PZ.setValue(PZ.settingsById.ragdolls, 10)
check(ok2 == false, "setValue safe on missing option")
local n = PZ.applyPreset("perf")
check(n == #PZ.settings - 1, "preset skips unavailable option")

print(failures == 0 and "ALL TESTS PASSED" or ("FAILURES: " .. failures))
if failures > 0 then os.exit(1) end
