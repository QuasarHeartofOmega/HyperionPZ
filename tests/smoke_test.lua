-- HyperionPZ smoke test (stubbed game API, real translation files)
local H = dofile("tests/harness.lua")
local check, PZ, store = H.check, H.PZ, H.store

PZ.ensureLoaded()
check(PZ.getLang() == "ru", "language auto-detected as ru")
check(PZ.t("preset_ultraperf") == "Ультра-производительность", "RU strings resolve via getText")
check(#keyBinding == 1 and keyBinding[1].key == 66, "F8 keybinding registered once")
check(#PZ.settings == 39, "39 settings defined")
check(PZ.availableCount() == 36, "36 of 39 settings available (3 LOD rows gated off)")

-- preset apply
local applied, restart = PZ.applyPreset("ultraperf")
check(applied == 36, "all 36 settings applied (" .. tostring(applied) .. ")")
check(store.lightingFps == 5, "ultraperf lightingFps=5")
check(store.skybox == 2, "ultraperf static sky (B42.23 enum)")
check(store.puddles == 3, "ultraperf puddles none")
check(store.ragdolls == 5, "ultraperf ragdolls 5")
check(store.vsync == false, "ultraperf vsync off (bool)")
check(store.fpsCap == 60, "ultraperf fpsCap via PerformanceSettings")
check(restart == true, "restart flag raised by restart-only texture options")
check(PZ.pendingRestart.maxVehTex == true, "pendingRestart tracked")
check(PZ.pendingRestart.skybox == true, "skybox restart flagged like vanilla MainOptions")
check(PZ.cfg.orig.lightingFps == 15, "originals snapshot before apply")
check(H.core.saved > 0, "saveOptions called")

-- custom change
local ok = PZ.setCustom("lightingFps", 15)
check(ok and store.lightingFps == 15, "custom value applied")
check(PZ.cfg.preset == nil and PZ.cfg.custom.lightingFps == 15, "custom profile recorded")

-- cycling (24 fps cap present)
local def = PZ.settingsById.fpsCap
check(PZ.cycleValue(def, 244, 1) == 24, "int cycle wraps forward to 24")
check(PZ.cycleValue(def, 24, -1) == 244, "int cycle wraps backward")
check(PZ.cycleValue(PZ.settingsById.vsync, 0, 1) == 1, "bool toggle")
PZ.setCustom("fpsCap", 24)
check(store.fpsCap == 24, "24 fps cap applied")

-- value labels
check(PZ.valueLabel(PZ.settingsById.waterQuality, 2) == "Низкое", "enum label localized RU")
check(PZ.valueLabel(PZ.settingsById.bloodDecals, 2) == "20%", "blood percent label")
check(PZ.valueLabel(PZ.settingsById.puddles, 3) == "Нет", "puddles none label RU")

-- zoom limiter
local origZoom = store.zoom2x
PZ.setCustom("zoomLimit", 150)
check(not string.find(store.zoom2x, "175") and not string.find(store.zoom2x, "200"), "far zoom steps removed")
check(PZ.getZoomLimit() == 150, "zoom limit readable")
PZ.setCustom("zoomLimit", 0)
check(store.zoom2x == origZoom, "zoom limit off restores original steps")

-- persistence roundtrip
PZ.saveConfig(true)
PZ.cfg = nil
PZ.ensureLoaded()
check(PZ.cfg.custom.lightingFps == 15, "custom persisted")
check(PZ.cfg.orig.lightingFps == 15, "originals persisted")
check(PZ.cfg.autoApply == true, "autoApply persisted")

-- restore
PZ.restoreOriginals()
check(store.lightingFps == 15 and store.vsync == false and store.maxVehTex == 2, "restore returns originals")

-- auto-apply path
PZ.applyPreset("balance")
PZ.applySaved()
check(store.lightingFps == 15 and store.skybox == 1, "applySaved re-applies preset")

-- UI open / render
PZ.openUI()
local ui = PZ.ui
check(ui ~= nil and ui:getIsVisible(), "UI opened")
check(ui.list ~= nil and #ui.list.rows > 30, "scroll list rows built (" .. tostring(#ui.list.rows) .. ")")
check(ui.list.contentH > 0, "setScrollHeight computed content height")
H.mouseX, H.mouseY = ui:getAbsoluteX() + 100, ui:getAbsoluteY() + 100
ui:render()
check(#ui.regions > 5 and #ui.list.regions > 10, "UI regions built (visible rows only)")

-- preset click opens diff preview, not immediate apply
local before = PZ.cfg.preset
ui:clickRegion(100, 90, 1)
check(ui.preview ~= nil and ui.preview.name == "ultraperf", "preset click opens preview")
check(PZ.cfg.preset == before, "preset not applied before confirmation")
ui:render()
local applyR
for _, r in ipairs(ui.regions) do if r.kind == "previewApply" then applyR = r end end
check(applyR ~= nil, "preview Apply button present")
ui:clickRegion(applyR.x + 5, applyR.y + 5, 1)
check(PZ.cfg.preset == "ultraperf" and ui.preview == nil, "preview Apply applies preset")

-- setting row click cycles value
ui:render()
local target
for _, r in ipairs(ui.list.regions) do
    if r.kind == "setting" and r.id == "lightingFps" then target = r end
end
check(target ~= nil, "lightingFps row present")
if target then
    local b = store.lightingFps
    ui.list:clickRegion(target.x + 10, target.y + 5, 1)
    check(store.lightingFps ~= b, "setting row click cycles value")
end

-- per-row reset
PZ.setCustom("lightingFps", 10)
ui:refreshVals()
ui:render()
local resetR
for _, r in ipairs(ui.list.regions) do
    if r.kind == "reset" and r.id == "lightingFps" then resetR = r end
end
check(resetR ~= nil, "changed row shows reset button")
if resetR then
    ui.list:clickRegion(resetR.x + 2, resetR.y + 5, 1)
    check(store.lightingFps == PZ.cfg.orig.lightingFps, "row reset restores original")
end

-- scroll
ui.list:onMouseWheel(5)
check(ui.list.scroll > 0, "mouse wheel scrolls")
ui.list:onMouseWheel(-100)
check(ui.list.scroll == 0, "scroll clamped at top")

-- toggle + hotkey
PZ.toggleUI()
check(not ui:getIsVisible(), "toggle closes UI")
PZ.closeUI()
H.fire("OnKeyPressed", 66)
check(PZ.ui and PZ.ui:getIsVisible(), "F8 hotkey opens UI")

-- v1.5.1: MP fallback - named binding unregistered (getKey -> 0), raw F8 still works
PZ.closeUI()
local savedGetKey = H.core.getKey
H.core.getKey = function() return 0 end
H.fire("OnKeyPressed", 66)
check(PZ.ui and PZ.ui:getIsVisible(), "F8 fallback opens UI when named binding unregistered")
H.core.getKey = savedGetKey

-- MainScreen button: no duplicates
local ms = setmetatable({}, { __index = MainScreen })
MainScreen.create(ms)
MainScreen.create(ms)
local n = 0
for _, c in ipairs(ms.children or {}) do if c.title == "HyperionPZ" then n = n + 1 end end
check(ms.hyperionBtn ~= nil and n == 1, "main menu button injected once")
ms.hyperionBtn.onclick()
check(PZ.ui:getIsVisible(), "main menu button opens UI")

-- unavailable option resilience
local savedGetter = H.core.getMaxActiveRagdolls
local savedSetter = H.core.setMaxActiveRagdolls
H.core.getMaxActiveRagdolls = nil
H.core.setMaxActiveRagdolls = nil
-- v1.5.0: availability is session-stable; simulate an API-set change by
-- bumping the cache generation (same reset hook v140_test uses).
PZ._resetAccessorCaches()
-- Regression guard for console.txt (Build 42): a probe that index-then-CALLS a
-- missing getter raises a "call nil" exception that Kahlua logs every render
-- frame. In this harness every pcall that swallows an exception bumps H.caught,
-- so the delta must be ZERO: available()/getValue()/setValue() must detect a
-- missing member WITHOUT ever invoking a nil value.
local caughtBefore = H.caught
check(PZ.available(PZ.settingsById.ragdolls) == false, "missing getter detected by probe")
check(PZ.getValue(PZ.settingsById.ragdolls) == nil, "getValue safe on missing option")
check(PZ.setValue(PZ.settingsById.ragdolls, 10) == false, "setValue safe on missing option")
local n2 = PZ.applyPreset("perf")
check(n2 == 35, "preset skips unavailable option")
check(H.caught == caughtBefore, "no nil method invoked (Kahlua console-spam guard)")
H.core.getMaxActiveRagdolls = savedGetter
H.core.setMaxActiveRagdolls = savedSetter
PZ._resetAccessorCaches()

-- FpsMeter via OnPreUIDraw + EMA
local t = 0
PZ._frameClockOverride = function() return t end
for i = 1, 30 do t = t + 20; H.fire("OnPreUIDraw") end
check(PZ.getMeasuredFPS() ~= nil and PZ.getMeasuredFPS() > 0, "FpsMeter measures FPS via OnPreUIDraw")
check(PZ.getMeasuredFrameTime() ~= nil, "FpsMeter frametime available")

-- adaptive status localized
PZ.cfg.adaptive = true
check(string.find(PZ.adaptiveStatusText(), "Адаптив") ~= nil, "adaptive status localized RU")

-- EN fallback path
H.core.language = "English"
PZ.invalidateLang()
check(PZ.t("preset_ultraperf") == "Ultra Performance", "EN translation resolves")
check(PZ.valueLabel(PZ.settingsById.waterQuality, 2) == "Low", "EN enum label")
H.core.language = "Russian"

H.finish()
