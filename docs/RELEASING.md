# Release policy

## GitHub labels
- **Latest** - exactly one release: the newest STABLE. This is what users download.
- **Pre-release** (yellow badge) - do-not-install channel: legacy builds, betas, release candidates. Never Latest.
- **No badge ("None")** - archived stable: a former Latest superseded by a newer stable. Kept as-is, never deleted.

## Versioning (MAJOR.MINOR.PATCH)
- **MAJOR (2.0.0)** - breaking change: migration to a new game build API (e.g. B43),
  breaking HyperionPZ.ini format change, removal/rename of user-facing settings,
  mod id change, or a new required dependency.
  Every MAJOR must be preceded by at least one RC tag `vX.0.0-rc.N` (pre-release).
- **MINOR (1.9.0)** - new features/subsystems, backward compatible.
- **PATCH (1.8.1)** - fixes only, no new features.

## Channels
- **Stable** - title suffix `[Stable]`, no tag suffix, prerelease=false. Criteria:
  1) CI green (all Lua suites + luacheck); 2) no known critical defects;
  3) default configuration path unchanged or verified in game;
  4) any risky new feature is opt-in, marked [E] in UI, and gated by a runtime
     probe with honest "unavailable" degradation.
  A MINOR may be stable immediately if all four hold (precedent: 1.8.0).
  Restorative fixes (returning a feature to its documented behavior, covered by
  regression tests) may ship stable as PATCH (precedent: 1.8.1). New behavior
  affecting the default path requires Beta first.
- **Beta** - tag suffix `-beta.N`, title `[Beta]`, prerelease=true. Use when the
  DEFAULT path changes in a way not yet verified in game.
- **RC** - tag suffix `-rc.N`, title `[RC]`, prerelease=true. Mandatory before MAJOR.
- **Promotion** beta/rc -> stable: edit flags/title only (never re-tag), append
  "Promoted to stable YYYY-MM-DD: <verification evidence>" to the notes.
- **Latest moves** only on stable publication; the previous stable loses Latest
  and keeps no badge.
- **Legacy**: all releases < 1.8.0 are marked pre-release with `[Legacy]` title
  prefix. Reasons: (a) entity culling was a protected no-op (raycastLOS /
  setUpdateOnlyWhenVisible are absent from the B42.23 API); (b) mod.info and
  workshop.txt field sets were swapped - mod.info had no `name`/`poster` and the
  mod ID fell back to the folder name, so renaming the folder lost the config.
  These builds ran, but are superseded; kept for history only. An empty `id` in
  workshop.txt is normal until the first Steam upload and is not a defect.

## In-game smoke checklist (before promoting or right after a stable ships)
1. console.txt contains `[HyperionPZ] virtualization API probe: OK` (or honest `unavailable`).
2. console.txt contains `[HyperionPZ] frame source: <event>` and the F8 header shows live FPS.
3. Preset applies; settings persist to Zomboid/mod_storage/HyperionPZ/HyperionPZ.ini.
4. Benchmark started in game completes (~45 s) with a before/after report; in the
   main menu it refuses with "Load a save first"; the running button cancels.
5. With A-Life active: `virtualization paused: Project A-LIFE active` appears.
