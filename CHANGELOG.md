# Changelog

## 1.2.1

### Fixed
- **Console-spam / empty settings window (Build 42).** `PZ.available()` probed a
  getter by *calling* it (`obj[def.get](obj)`). On B42's Kahlua2, invoking a
  member that does not exist throws a `java.lang.RuntimeException`
  ("Object tried to call nil") that `KahluaThread.flushErrorMessage` logs with a
  full stack trace **even inside `pcall`**. Because the probe runs once per
  setting on every render frame, a single renamed/removed engine API flooded
  `console.txt` (492 tracebacks in one session) and aborted the `UI:render`
  pcall early — so the settings list and right column never drew ("нет строк
  настроек / всё серое"). The 1.2.0 change swapped indexing for a method call,
  which is what introduced the spam; it is now reverted to the proven, silent
  pattern used by `getValue`/`setValue`: index the member, return `false` when
  it is `nil`, and only then call it inside `pcall`.
- Hardened the same call-nil-on-pcall pattern in `Adaptive.lua` (FPS probing,
  `getZombieList`, climate `getIsThunderStorming`/`getPrecipitationIntensity`/
  `getFogIntensity`, and `getPlayer():getVehicle()` when the player is absent)
  via a `callIf` helper that never invokes a missing member — previously these
  could spam the console every tick when adaptive mode was enabled on a build
  where any of those APIs had been renamed.
- `PZ.getValue`/`PZ.setValue` on a setting whose accessor is missing are now
  also covered by a regression test that asserts **zero** swallowed exceptions.

### Tests
- `tests/harness.lua` now counts every exception a `pcall` catches (`H.caught`),
  modelling Kahlua's "log even when caught" behaviour that plain Lua 5.1 hides.
  `smoke_test.lua` asserts `available()`/`getValue()`/`setValue()` on a removed
  engine method leave `H.caught` unchanged — this reproduces the shipped bug and
  prevents it from returning (verified: the old probe fails the new assertion).

## 1.2.0

### Fixed
- Settings rows missing / greyed out in the F8 menu: `PZ.available()` now probes
  getters with a `pcall` **method call** instead of indexing `getCore()[def.get]`
  (unreliable on Build 42's Kahlua2).
- Corrected B42 method names: `getOptionUIFBO`, `getOptionUIRenderFPS`,
  `getOptionVSync`, `isOption3DGroundItem`/`setOption3DGroundItem`,
  `getMaxActiveRagdolls`/`setMaxActiveRagdolls`.
- FPS cap now uses `getPerformance():getFramerate()/setFramerate()` (the reliable
  B42 API) instead of the boolean `getOptionLockFps`.
- Load-order bug: Core.lua no longer overwrites Adaptive.lua's
  `adaptiveReset`/`onUserChanged` (files load alphabetically).
- UI is built only after `ensureLoaded()`; scroll list uses `setScrollHeight`,
  `initialise`/`instantiate`/`addChild`, correct row y-increments and stencil bounds.
- Main menu button: duplicate guard (`if self.hyperionBtn then return end`),
  position derived from existing vanilla buttons instead of hardcoded pixels.
- Cyrillic moved out of `.lua` into `Translate/RU/IG_UI_RU.txt` (+ EN), UTF-8
  without BOM, keys `IGUI_HyperionPZ_*`; `PZ.t()` uses `getTextOrNull` with an
  ASCII EN fallback. Window language now follows the game language.

### Added
- `FpsMeter.lua`: measured FPS via `OnPreUIDraw` frame counting + EMA; live
  FPS/frametime in the window header. `readFPS()` falls back to it and re-probes
  `getPerformance()` every ~5 s.
- FPS trigger uses an absolute threshold of 60 when FPS is uncapped.
- Adaptive: targeted triggers (storm -> disable lightning, rain -> reduce
  precipitation), `waterQuality`/`puddlesQuality` managed, second escalation
  stage on prolonged low FPS (puddles -> None, water -> low) with staged return
  and hysteresis; "horde nearby" = 30+ zombies within 35 tiles.
- `adaptiveSaved` persisted in `HyperionPZ.ini` on engage/disengage/user change;
  `PZ.adaptiveRestoreInterrupted()` runs on `OnGameStart` before `applySaved`.
- New settings: lighting quality (B42 `PerformanceSettings`), far zoom limiter,
  24 FPS cap value. 34 settings total.
- UI: available-settings counter, changed-row highlight + per-row reset (R),
  "temporarily lowered by adaptive" marker [A], restart banner, preset diff
  preview before applying.
- MIT license, `version` in mod.info, CI (luacheck + smoke + adaptive state
  machine + preset/translation integrity tests), GitHub Release ZIP.

## 1.1.0
- Adaptive mode (experimental), 32 settings, RU/EN strings.

## 1.0.0
- Initial release: 5 presets, settings menu, auto-apply, restore.
