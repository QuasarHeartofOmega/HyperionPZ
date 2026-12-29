-- HyperionPZ: Kahlua2 nil-call guards.
-- Regression for console.txt:
--   "Object tried to call nil in pcall"  at UI.lua render (every frame)
-- and for the preset buttons that stopped responding because render aborted
-- before it could rebuild self.regions.
local H = dofile("tests/harness.lua")
local check, PZ = H.check, H.PZ
-- v1.7.0: Strings.lua is generated with \ddd UTF-8 byte escapes, so the
-- bundled fallback follows the game language (Russian here) while the source
-- stays pure ASCII.
local fallbackExpect = "Ультра-производительность"

-- ---------------------------------------------------------------- file I/O
-- The legacy getFileReader/getFileWriter globals are not stubbed: 1.2.3 must
-- persist through getModStorage() alone (Build 42 deprecation warning).
check(rawget(_G, "getFileReader") == nil and rawget(_G, "getFileWriter") == nil,
    "legacy getFileReader/getFileWriter are not provided by the harness")
check(type(getModStorage) == "function", "Build 42 getModStorage() is available")
PZ.ensureLoaded()
PZ.setCustom("waterQuality", 2)
PZ.saveConfig(true)
PZ.cfg = nil
PZ.ensureLoaded()
check(PZ.cfg.custom.waterQuality == 2, "config roundtrip via getModStorage only")

-- ------------------------------------------------------------ localization
-- Build 42: getTextOrNull is gone from the Kahlua base library. PZ.t must not
-- touch it (pcall(nil, ...) is the exact "Object tried to call nil in pcall"
-- crash) and must resolve the string through getText() instead.
local savedGetTextOrNull = getTextOrNull
local savedGetText = getText
getTextOrNull = nil
local caught = H.caught
local ok, txt = pcall(PZ.t, "preset_ultraperf")
check(ok, "PZ.t does not throw when getTextOrNull is missing")
check(txt == "Ультра-производительность", "PZ.t resolves the string through getText()")

-- getText() returning the key itself means "no translation" (that is what PZ
-- does for a missing table entry): fall back to Strings.lua English.
getText = function(key) return key end
ok, txt = pcall(PZ.t, "preset_ultraperf")
check(ok and txt == fallbackExpect, "key-only getText() result still falls back")

-- ... and so does an empty result.
getText = function() return "" end
ok, txt = pcall(PZ.t, "preset_ultraperf")
check(ok and txt == fallbackExpect, "empty getText() result still falls back")

-- With both globals gone the raw key is the only thing left.
getText = nil
ok, txt = pcall(PZ.t, "preset_ultraperf")
check(ok and txt == fallbackExpect, "PZ.t falls back when both are missing")
check(H.caught == caught, "PZ.t never invokes a nil engine function")
getText = savedGetText
getTextOrNull = savedGetTextOrNull

-- ------------------------------------------------------- UI render / presets
PZ.openUI()
local ui = PZ.ui
check(ui ~= nil, "UI opened")

-- A TextManager object that exposes NEITHER MeasureStringX NOR getFontHeight:
-- on Build 42 the old tm:MeasureStringX()/tm:getFontHeight() calls died here and
-- the rest of render (presets, checkboxes, list rows) never ran.
local savedGetTextManager = getTextManager
getTextManager = function() return {} end
H.mouseX, H.mouseY = ui:getAbsoluteX() + 100, ui:getAbsoluteY() + 90
caught = H.caught
ui:render()
check(H.caught == caught, "render makes no failing call with a bare TextManager")
check(#ui.regions >= 9, "all 9 regions registered: 5 presets + close/adaptive/auto/restore")
check(#ui.list.regions > 10, "settings rows built with a bare TextManager")

check(ui:clickRegion(100, 90, 1) == true, "preset click is handled")
check(ui.preview ~= nil and ui.preview.name == "ultraperf",
    "preset button opens the diff preview")
ui:render()
local applyR
for _, r in ipairs(ui.regions) do
    if r.kind == "previewApply" then applyR = r end
end
check(applyR ~= nil, "preview Apply button region built")
if applyR then
    ui:clickRegion(applyR.x + 5, applyR.y + 5, 1)
    check(PZ.cfg.preset == "ultraperf", "preset applies from the preview")
end

-- getTextManager() itself returning nil must be just as harmless.
ui:closePreview()
getTextManager = function() return nil end
caught = H.caught
ui:render()
check(H.caught == caught, "render safe when getTextManager() returns nil")
check(#ui.regions > 5, "click regions built with a nil TextManager")

-- ... and a build that does not define the global at all.
getTextManager = nil
caught = H.caught
ui:render()
check(H.caught == caught, "render safe when getTextManager is missing")

getTextManager = savedGetTextManager
ui:render()
check(#ui.regions > 5, "render recovers once the real TextManager is back")

H.finish()
