# Changelog

## 1.8.1

### Fixed
- **Benchmark could run forever.** benchTick was driven only by OnTick, which does
  not fire in the main menu: starting a benchmark there hung in "baseline" with no
  escape. The window render now also drives benchTick (1 s gate, pcall-guarded);
  benchStart refuses without a loaded game ("Load a save first"); the running
  button is now a Cancel control; returning to the main menu resets the bench.
- **FPS meter dead on builds where OnPreUIDraw never fires.** The meter now
  registers on OnPostDraw / OnPreUIDraw / OnPostUIDraw; the first source to fire
  wins and is the only one counted (world render is immune to UI FBO throttling),
  with same-millisecond dedupe. A one-time console line reports the live source;
  a 5 s watchdog prints an honest "meter unavailable" if no source fires.
- Stale A-Life console message and culling comment updated to virtualization wording.

### Added
- benchNeedGame translation key (RU/EN, JSON+TXT); tests/v181_test.lua; CI runs it.

## 1.8.0

### Fixed
- **Entity culling was a protected no-op on B42.23.** IsoCell.raycastLOS and IsoZombie.setUpdateOnlyWhenVisible do not exist in the public API; the LOS fallback marked every zombie visible, so nothing was ever culled. Replaced with real horde virtualization (Horde Optimizer method): removeZombieFromWorld -> addToReusable -> addVirtualZombie, with structural delta validation and fatal-disable on any inconsistency.
- **mod.info and workshop.txt field sets were swapped**: mod.info carried
  title/tags/visibility (workshop fields) and no `name`/`poster`; workshop.txt
  carried name/id/poster/url. Builds still ran because the game falls back to the
  folder name for the mod ID, but metadata was misread and the ModStorage folder
  depended on the folder name (renaming it lost the config). Both files restored
  to their correct formats; `id=HyperionPZ` is now explicit and deterministic.
  Note: an empty `id` in workshop.txt is normal until the first Steam upload.
- **Stale UI tooltips**: adaptiveDesc described pre-1.5.0 behavior (reflections/puddles, stage 2 puddles off); t_ragdolls advertised a nonexistent 0 value; t_uiThrottle overclaimed full-redraw skipping. All synced with actual code.
- PZ.version now matches mod.info (was 1.7.0 vs 1.7.1).

### Added
- **Horde virtualization [E]** (opt-in, SP only): 60+ tiles, same Z, scene-culled, no target/thump/floor/eat-body; activates above 650 real zombies, hard floor 550, batch 3, scan 180, tick-based cooldowns 45/60/90. Boot-time API probe; rows show "unavailable" when the engine lacks VirtualZombieManager. Auto-paused with Project A-LIFE (ini override alifeAllowVirtualize=1). Never runs on MP clients.
- Ini keys: virtualizeAbove, virtualizeFloor, alifeAllowVirtualize, adaptiveFpsTrigger.
- FPS meter UI-clock suspect diagnostic (stats.uiClockSuspect + one-time console warning); adaptiveFpsTrigger=0 escape hatch.
- tests/v180_test.lua; harness virtualization mock; CI runs v180_test.

### Changed
- cullDistance values now 60..100 (default 60); legacy values below 60 are clamped on load and on set. Presets updated to 60.

### Removed
- Dead culling machinery: raycastLOS probe, setUpdateOnlyWhenVisible writes, sound-emitter snapshot pool, A-Life duty-cycle fields.

## 1.7.1

### Fixed
- Critical string generator bug: Fixed tools/gen_strings.lua escape logic to properly handle quotes and slashes.
- Translation sync: Added missing v1.7.0 keys to legacy .txt translation files.

### Optimized
- FpsMeter: Eliminated per-frame pcall overhead in nowMs() by caching direct function reference.
- Core (PZ.t): Eliminated per-frame rawget overhead by caching getText reference.
- Adaptive: Eliminated per-second pcall(getClimateManager) overhead by caching the reference.

## 1.7.0

### Fixed
- **Russian UI showed English even with the game in Russian.** Since 1.4.3 the bundled
  fallback was `PZ.L.ru = PZ.L.en` (ASCII alias), so whenever the engine did not load the
  mod's JSON translations every label fell back to English. Strings.lua is now GENERATED
  from the Translate JSON (tools/gen_strings.lua) with RU values as \ddd UTF-8 byte
  escapes: source stays pure ASCII (1.4.3 rule), runtime strings are real Russian.
  Language probe also accepts "ru" exactly.
- **EMA FPS window used os.time (1 s granularity)**, so the 0.5 s window actually sampled
  once per second. Now on the millisecond clock: true 500 ms window.
  PZ._fpsClockOverride removed; tests use PZ._frameClockOverride (ms).
- **Metadata count drift**: mod.info/workshop.txt said 38 settings. A drift-guard test
  parses mod.info and compares with #PZ.settings (now 39).

### Added
- **Adaptive stage 2 clamps far zoom to 125%.** Runtime-safe (zoomLevelsChanged applies
  live). Rides the existing adaptiveSaved snapshot: restored on de-escalation, disengage
  and interrupted-session restore; manual user changes during stage 2 update the restore
  target. Far zoom multiplies rendered tiles - the strongest safe lever adaptive had left.
- **Engine-stats horde trigger.** getNumChasingZombies() >= 10 (adaptiveChasingCount) or
  getNumVeryCloseZombies() >= 20 (adaptiveCloseCount) replaces the per-second O(N) zombie
  scan on the fast path; radius scan kept as fallback.
- **New roof hiding option** (PerformanceSettings), disabled in ultraperf/perf presets.
- **fogQuality managed by adaptive** (stage 1 medium, stage 2 legacy); **bloodDecals
  targeted on horde** (20%, restored after 3 calm checks).
- **Benchmark mode.** Header button: 20 s baseline -> apply preset -> 5 s settle -> 20 s
  measure -> p50/p95/p99/1% low before/after report in the info bar and in
  Zomboid/mod_storage/HyperionPZ/HyperionPZ_bench.log. Keep / Revert after the run.
- **Animation LOD group [E]** (baseStaticAnimFramerate, animationSkip, interpolateAnims)
  via public static fields, gated by a boot-time write probe (PZ.probeStaticWrites):
  rows are unavailable when the engine blocks static writes. Opt-in, restart-flagged,
  never in presets. docs/probe_statics.lua gives a per-field in-game report.
- tests/v170_test.lua; tools/gen_strings.lua.

### Removed
- **preemptiveScaling leftovers** (retired in 1.5.0): settings entry, internal default,
  preset keys, Hooks gates, Adaptive stub/state, translation keys.

### Changed
- README synced (adaptive stages, zoom, metric, bench, LOD, RU note, 39 settings).
  CI runs framestats_test and v170_test.

## 1.5.1

### Fixed
- **F8 did nothing on multiplayer servers.** The hotkey handler only matched the named
  binding via `getCore():getKey("HyperionPZ")`. In MP, mods load after the key system is
  initialized, so the binding can be unregistered (`getKey` returns 0) and F8 was silently
  ignored. The handler now falls back to the default F8 key code when the named binding is
  unavailable; a registered rebinding still takes priority. Note: the mod must still be in
  the server's mod list (`Mods=` + `WorkshopItems=`) to load in MP at all.

## 1.5.0

### Fixed
- **Adaptive managed restart-coupled options.** `reflections` and `puddles` were driven by
  adaptive through `setValue`, bypassing `pendingRestart`: the UI showed the new value and
  the `[A]` marker while the renderer kept the old setting until the next launch. MANAGED is
  now runtime-safe only (lightingFps, puddlesQuality, waterQuality, corpseShadows, windEffects).
- **Two state machines writing the same settings.** Preemptive scaling retired: its hardcoded
  heavy zones never matched real B42 world coordinates, and its weather trigger duplicated
  adaptive TARGETED while silently restoring values adaptive still needed lowered.
- **Entity culling never released distant zombies without A-Life.** The `false` write was
  gated behind `elseif aLife`. Now symmetric.
- **Culling throughput.** 8 zombies / 3 s (2.7/s, ~112 s per pass at 300 zombies) -> 32 / 1 s.
  Distance check uses squared distance (no `math.sqrt`).

### Performance
- **Availability memoized per session.** `available()` ran a closure + two `pcall` + a Java
  getter for every setting on every UI render frame (~50 Java calls and ~50 allocations per
  frame). Now cached per generation, invalidated on boot/game start.
- **Language probe cached.** `PZ.t()` called `detectLang()` (Java + `string.lower` +
  `string.find`) before every cache lookup.
- **Row tooltips built only for the hovered row** (was 4-6 concatenations per visible row per frame).
- Removed per-click debug `print` calls.

### Added
- **Frame-time percentiles**: p50/p95/p99, 1% low, worst frame via a fixed 1 ms histogram
  (O(1) per frame, no sorting, zero allocation). Shown in the window header.
- **`adaptiveFpsMetric`** config key (`low1` default, `p95`, `avg`). The adaptive FPS trigger
  now uses 1% low instead of the ~4.5 s EMA, which hid a 400 ms hitch as a 1.4 FPS dip.
- `tests/framestats_test.lua`.

### Changed
- Presets ultraperf/perf: `maxTex` 256 -> 512 (256 produced flat unshaded vehicles),
  `entityCulling` now opt-in (0), `preemptiveScaling` 0 in all presets.

## 1.4.3

### Fixed
- **Russian UI showed garbage on Build 42.23** (`?B8<870B>@ ?@>872>485L=AB8`). The engine's
  Translator only reads `media/lua/shared/Translate/<LANG>/IG_UI_<LANG>.json`; the legacy
  `.txt` tables are ignored, so `getText()` returned raw keys and every label fell back to
  `Strings.lua`, where Build 42's Lua compiler turns each non-ASCII character of a string
  literal into its low byte (`cp & 0xFF`). Added `IG_UI_RU.json` / `IG_UI_EN.json` (same 154
  keys; the `.txt` copies stay in sync for older 42.x builds) and removed the Cyrillic `ru`
  table from `Strings.lua` - the fallback is now ASCII English for every language (`PZ.L.ru`
  aliases `PZ.L.en`, so `uiLanguage()` still reports Russian).

## 1.4.2

### Fixed
- **Language fallback reads the right getter.** `uiLanguage()` now uses `Core.getOptionLanguageName()` (Build 42 removed `getOptionLanguage`), so bundled RU strings work when the engine did not load the mod's Translate files.
- **Zoom limiter on default levels.** An empty `zoomLevels2x` means "all engine levels" (25..250 percents): the limiter now expands those defaults before filtering instead of silently writing back nothing; empty is reported as "off" rather than 100%, and 225% was added to the selectable caps.
- **Restart banner matches vanilla.** `skybox`, `reflections` and `puddles` now raise the restart notice like `MainOptions.lua` (puddles only when leaving "None").
- **Removed dead B41 fallbacks** (`Core.getOptionLanguage`, `Core.SaveOptions`).

## 1.4.1

### Fixed
- **Build 42.23 compatibility.** `lightingFps`/`fogQuality`/`waterQuality`/`puddlesQuality`/`uncapped` now call the PerformanceSettings accessors (`getLightingFPS`, `getFogQuality`, `getWaterQuality`, `getPuddlesQuality`, `isFramerateUncapped`); zoom is written through `zoomLevels2x`.
- **1-based value ranges.** `maxTex`/`maxVehTex` are tiers 1..4 (256..2048 px), `ragdolls` is 5..60, `precipitation`/`simpleClothing`/`searchModeEffect` are 1-based.
- **Removed dead B41 options** `lightingQuality` and `texture2x`.
- **Read-back validation.** `setValue` re-reads the option, so values the engine silently drops no longer report false success.

## 1.4.0

### Fixed
- **Settings application hardened (lighting / ragdolls / textures).**
  `maxTex`/`maxVehTex` now normalize both engine representations with hard
  type checks: `getValue` converts a 0..4 tier index to pixels
  (`256 * 2^index`) and accepts raw pixel values; `setValue` converts pixels
  back to a tier index (`log2(value / 256)`), accepts an index directly and
  refuses non-numeric or out-of-range input instead of passing it to Java.
  Ragdolls are explicitly routed through `getCore()`
  (`getMaxActiveRagdolls`/`setMaxActiveRagdolls`), lighting quality through
  `getPerformance()` (`getLightingQuality`/`setLightingQuality`).
- **No more silent accessor refusals.** When `getCore()`/`getPerformance()`
  is unavailable, the other confirmed engine object is tried as a fallback
  and one clear line is printed to `console.txt` (once per setting — no
  per-frame spam). Missing getters/setters are logged the same way.
- **Engine options could be lost on exit.** `saveConfig()` cleared
  `_optsDirty`, so a config flush starved `saveOptions()` whenever both were
  pending; the flags are now fully independent.

### Added
- **Project A-LIFE compatibility.** Detected once at `OnGameBoot`
  (`getActivatedMods`; string ids and `getName()`/`getId()` objects,
  Kahlua-safe). With A-LIFE active, aggressive entity culling is replaced by
  priority logic culling: distant zombies are never fully disabled — they
  get a 1 s update window every 3 s (pathfinding interval x3), while
  visible/audible/near zombies are always released. Without A-LIFE the
  v1.3.4 aggressive culling is unchanged. A one-time chat notice informs the
  user (chat API -> halo text -> console fallback).
- **Config-driven adaptive thresholds.** `adaptiveHordeCount` (30),
  `adaptiveHordeRadius` (35), `adaptiveFpsFactor` (0.7),
  `adaptiveFpsUncapped` (60) and `adaptiveEscalateAfter` (20 s) are read from
  `HyperionPZ.ini`; the two-stage machine and hysteresis are unchanged.
- **`debugMode` flag (default off).** When enabled, `adaptiveTick` and
  `entityCullingTick` execution times (`getTimestamp`, ms) are logged to
  `Zomboid/mod_storage/HyperionPZ/HyperionPZ_debug.log` via
  `getModStorage():writer()`; the writer is closed on return to the main
  menu. Zero overhead when off.
- Tests: `tests/v140_test.lua` (texture mapping, accessor routing/fallback,
  A-Life duty cycle, one-time notice, pooling identity, config thresholds,
  debug log, ini roundtrip); CI runs it; `alifeDetected` key added to the
  RU/EN integrity checks.

### Changed
- **Zero-stutter pass.** `getCore()`/`getPerformance()` singletons are
  cached (no per-frame global calls); player/cell are cached at
  `OnGameStart` and refreshed at 1 Hz (respawn-safe). The adaptive reasons
  table, preemptive snapshot, status parts and sound-emitter positions are
  pooled and cleared in place (`for k in pairs(pool) do pool[k] = nil end`);
  tick closures are hoisted to file-local functions. `PZ.t()` keeps the
  `_textCache` and no longer reaches `getCore()` per call (cached object).
  The FpsMeter EMA is the single dynamic benchmark (engine FPS getters are
  only a cold-start fallback); the mod contains no startup micro-benchmark
  or A/B testing code.
- `PZ.version` / `mod.info` bumped to 1.4.0; README A-LIFE section updated
  (manually disabling culling is no longer required).

## 1.3.4

### Fixed
- **Persisted internal settings mis-parsed.** The `internal.` ini prefix was
  stripped with `string.sub(k, 9)` instead of `10`, leaving a leading dot in the
  id; known internal ids are now parsed and restored correctly.
- **Duplicate `PZ.t` definition.** The v1.3.0 text-cache version silently
  overrode the v1.3.2 language-aware version, so the fallback ignored the game
  language. The dead definition is removed and the cache version now follows the
  game language (`PZ.L[PZ.uiLanguage()]` -> EN -> key).
- **Dead entity-culling fallback.** Removed the unused `isEntityCulled` /
  `__hyperionCulled` meta-flag (no hook ever read it); culling relies solely on
  `setUpdateOnlyWhenVisible` and is a graceful no-op when unavailable.
- Removed a redundant engine dirty-flag for internal settings in `setValue`.

### Changed
- luacheck clean: non-empty table idioms use `next(t) ~= nil`; targeted ignores
  for intentional test monkeypatches.
- Tests: internal-id parsing regression; language-robust fallback expectation.
- `PZ.version` / `mod.info` bumped to 1.3.4.

## 1.3.3

### Fixed
- **F8 / main-menu button did not open the UI** (regression from 45448c4):
  `coreObj()` is file-local to Core.lua and was nil in UI.lua. Added a
  Kahlua-safe local helper in UI.lua (commit 93a12c0b).
- **Settings could silently fail to persist.** `saveOptions()` and
  `saveConfig()` shared one dirty flag and one 15 s timer, so engine flushes
  starved config writes and the last preset/custom/adaptiveSaved changes were
  lost on exit. Flags and timers are now separate (`_optsDirty`/`_cfgDirty`,
  `_lastOptFlush`/`_lastCfgFlush`); a periodic `OnTick` flush and a forced flush
  on return to the main menu guarantee eventual persistence. `saveConfig(true)`
  / `saveOptions(true)` force an immediate write.
- `adaptiveTick` is now pcall-guarded in `OnTick` like the other tick handlers.
- FPS meter uses the wall clock (`os.time`) instead of `os.clock` (CPU time in
  standard Lua; Kahlua semantics undocumented).

### Changed
- Tests updated: 38 settings (Smart GC removed), inverted scroll direction,
  debounce-aware persistence checks; new `tests/persistence_test.lua` regression
  suite for the save-starvation bug and unknown-id filtering.
- Removed dead Smart GC strings and duplicate RU keys (Strings.lua, Translate).
- `ensureLoaded()` drops unknown setting ids from old configs.
- `.luacheckrc`: added `getSoundManager`.
- CI restored: GitHub Actions runs all Lua test suites on every push/PR.
- `PZ.version` and `mod.info` bumped to 1.3.3; settings count corrected to 38.

## 1.3.2

### Fixed
- **Settings list empty / individual settings unclickable.** On B42 the list
  child panel could end up nil or zero/negative-sized (`create()` runs before
  the parent has real dimensions), so the right column drew nothing and clicks
  fell through to the main panel. The list is now built/repaired lazily at
  render time (`UI:ensureList`), its size is synced every frame, and
  clicks/wheel over the list area are forwarded from the main panel as a
  fallback. Opening the window logs the list state
  (`UI opened v...: settings=... list=... rows=... listH=...`) for diagnostics.
- **UI language ignored the game language.** When the engine does not load the
  mod's Translate files, `PZ.t()` fell back to English only. The full RU string
  table is now bundled in `Strings.lua`, and the fallback follows the game
  language (`getCore():getOptionLanguage()`, cached, re-probed on window open).
- **Texture size presets rejected by the engine.** B42's
  `maxTextureSize`/`maxVehicleTextureSize` are 0..4 tier indices, not pixel
  sizes (`IntegerConfigOption.setValue() ... greater than max=4` in console).
  Values are now mapped both ways (256 * 2^index).
- **Remaining 2-3 s hitches.** Entity culling batch reduced 20 -> 8 zombies and
  interval 2 -> 3 s; sound emitter positions are snapshotted once per tick
  instead of re-scanned per zombie. Smart GC removed entirely.
- `PZ.version` and `mod.info` bumped to 1.3.2.

## 1.3.1

### Fixed
- **Frame hitching from synchronous disk writes.** `PZ.saveOptions()` and
  `PZ.saveConfig()` are now debounced: a shared `PZ._optsDirty` flag plus a
  15-second flush window (`PZ._lastFlushTime`) coalesce repeated saves instead
  of hitting the disk on every settings change. `PZ.setValue()` marks the flag
  on every successful change, and config-mutation sites (presets, custom
  values, originals snapshot, internal settings, adaptive persistence, UI
  toggles) mark it too, so no write is silently dropped by the gate.
- **Settings list missing from the mod menu.** `PZ.available()` now uses a
  double `pcall` probe, so a throwing getter can never abort the UI render
  closure on Build 42's Kahlua2.
- **Per-tick O(N) zombie scan.** `PZ.entityCullingTick()` now processes a
  rotating batch of 20 zombies per tick through a round-robin cursor
  (`PZ._cullCursor`) instead of scanning the entire zombie list every tick.
  Per-zombie distance/LOS/sound checks and the cull action are unchanged.
- **`IsoZombie:update()` Lua override removed.** `installCullingHook` and both
  of its install calls are deleted: overriding the per-zombie update in Lua
  added unacceptable overhead to every entity update. Culling still uses
  `setUpdateOnlyWhenVisible` when the engine exposes it.
- **Preemptive scaling gated to 1 Hz.** `PZ.preemptiveDowngrade` now runs at
  most once per second (`PZ._lastPreemptiveGate`) instead of every tick.
- `PZ.version` and `mod.info` bumped to 1.3.1.

## 1.2.4

### Fixed
- **Raw `IGUI_HyperionPZ_...` keys in the window (Build 42).** `PZ.t()` still
  tried `getTextOrNull` first. That global is gone from Build 42's Kahlua base
  library, so the lookup never succeeded and every label fell back to the key
  itself. `getTextOrNull` is no longer referenced anywhere in the mod:
  `PZ.t()` now goes through `getText()`, treats "returns the key itself" as
  "no translation" (PZ does exactly that for missing entries), then falls back
  to the ASCII English strings in `Strings.lua`, and only then to the raw key.
- **`Object tried to call nil in pcall` at `UI.lua:448`, dead bottom controls.**
  The current-preset line called the base global `next(PZ.cfg.custom)`; on
  Build 42's Kahlua2 that global is nil, so the render closure aborted right
  after the preset buttons and before the adaptive/auto-apply/restore regions
  were registered (`regions=6` instead of `9+`). All three controls are alive
  again; the same nil-safe helper replaced `next()` in `Adaptive.lua`
  (`adaptiveRestoreInterrupted`).
- **Preset click regions are registered first.** The preset drawing/region loop
  moved to the very top of `UI:render()`, immediately after `self.regions = {}`
  and `self.hoverTip = nil`, so the five preset buttons keep their click
  regions no matter what throws later in the frame.
- **Nil-call hardening in the header and footer.** `PZ.getMeasuredFPS`,
  `PZ.getMeasuredFrameTime`, `PZ.availableCount` and `PZ.adaptiveStatusText`
  are now existence-checked *and* wrapped in `pcall`; a missing/throwing helper
  degrades to `--` / `0` / an empty status line instead of killing the frame.
- `PZ.version` and `mod.info` bumped to 1.2.4.

## 1.2.3

### Fixed
- **"Object tried to call nil in pcall" at `UI.lua` (render loop).** On Kahlua2
  `pcall(nil, ...)` raises `java.lang.RuntimeException` inside `BaseLib.pcall`
  *before* it can protect anything, and `KahluaThread` dumps a full stack trace
  to `console.txt` on every frame. `PZ.t()` handed `getTextOrNull`/`getText`
  straight to `pcall`, `TextManager` methods were invoked as `tm:method()`, and
  FPS/status helpers were called without existence checks. Now every engine
  function is indexed and type-checked first; `measureX`, `wrapText`,
  `getFontHeight`, `getMeasuredFPS`, `getMeasuredFrameTime`, `availableCount`
  and `adaptiveStatusText` all have safe fallbacks (`MeasureStringX` missing →
  glyph-width estimate, `getFontHeight` missing → 12 px).
- **Preset buttons dead.** The render closure aborted at that nil call before it
  could rebuild `self.regions`, so `regionAt()` always saw an empty table and
  every click (presets, checkboxes, Apply) returned `false`. Keyboard/UI now
  keeps building regions even with a TextManager that exposes no methods; a
  regression test covers exactly this. Clicks are logged as
  `[HyperionPZ] Click at X,Y regions=N` for diagnostics.
- **Deprecated file I/O gone for good.** `Core.lua` still had
  `getFileReader`/`getFileWriter` in Build 41 fallback branches, which Build 42
  reported as `use getModStorage():reader(name) instead` at `Core.lua:381/414`.
  Both globals are now removed from the mod entirely; persistence goes only
  through `getModStorage()` (`reader` / `writer` / `appender`).
- **Smaller nil-call hardening:** `getCore()`/`getPerformance()` are
  existence-checked in `accessorObj`, `saveOptions`, `detectLang`,
  `readZoomStrings`, `setZoomLimit`; `PZ.cfg.orig`, adaptive `saved` table and
  `pendingRestart` are type-checked in `List:render`; `PZ.openUI()` prints a
  clear message instead of crashing when `Core.lua` did not load.

### Tests
- New `tests/kahlua_guard_test.lua`: renders the window with a TextManager that
  has no `MeasureStringX`/`getFontHeight`, with `getTextManager()` returning
  `nil`, and with the global missing — asserts zero pcall failures, that click
  regions are still built and that a preset click opens/applies the preview.
  Also asserts persistence works with no `getFileReader`/`getFileWriter` globals
  and that `PZ.t()` survives a missing `getTextOrNull`.

## 1.2.2

### Fixed
- **Deprecated file I/O removed (Build 42).** `Core.lua` used the legacy
  `getFileReader`/`getFileWriter` globals, which Build 42 reports as deprecated
  in `console.txt`. Persistence now goes through the per-mod `ModStorage`
  (`getModStorage():reader()` / `getModStorage():writer()`), i.e.
  `Zomboid/mod_storage/HyperionPZ/HyperionPZ.ini`. Every `ModStorage` member is
  indexed before it is called, so a build that lacks one of them cannot raise the
  Kahlua "Object tried to call nil" exception. The legacy globals remain only as
  a Build 41 / test-harness fallback and are never reached on Build 42.
  *Note:* settings saved by 1.2.1 and earlier stay in the old
  `Zomboid/Lua/HyperionPZ.ini` and are not migrated — re-apply your preset once.
- **Nil call in the render loop.** `UI:render` and `List:render` called
  `PZ.available`, `PZ.availableCount`, `PZ.valueLabel`, `PZ.adaptiveStatusText`,
  `TextManager:MeasureStringX`, `TextManager:getFontHeight` and the stencil
  methods directly. On a build where any of these is missing, Kahlua raises
  "Object tried to call nil" and logs a full stack trace on **every frame** — the
  `pcall` around `render` only prevents the crash, not the console spam. All of
  them are now reached through the nil-checked `callOr`/`measureX` helpers,
  `PZ.cfg.custom` is type-checked before `next()`, and a missing settings engine
  draws a single warning line instead of throwing on every frame.

### Tests
- `tests/harness.lua` provides a `getModStorage()` stub (`reader`/`writer`/
  `appender`, with `reader` returning `nil` for a missing file) so the Build 42
  persistence path is covered by the existing roundtrip tests.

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
