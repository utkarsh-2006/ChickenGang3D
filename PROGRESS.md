# Progress log
- 2026-12-18: Planning done (see docs/GDD_v2.md). Decisions: ages 7+, Android first, free + parent-gated IAP, Godot 4, free CC0 assets.
- 2026-12-18: M0 project written: touch-move chicken (Chickensoft mascot, CC BY), greybox farm with Kenney Nature Kit props, 10 worms,
  HUD counter, pause, win + play again. NOT yet run in Godot - needs first test.
- Known placeholders: barn is a red box; no Hunter yet; no house/silo/animals; no audio.
- Next: run in Godot, fix issues, tune chicken scale/facing (player.gd TARGET_HEIGHT, MODEL_YAW_OFFSET), then Android export test.
- 2026-12-18 (first real run): Godot 4.6.2 found at `D:\Godot_v4.6.2-stable_win64.exe\Godot_v4.6.2-stable_win64_console.exe`
  (also 4.5.1 in `D:\Utkarsh\Godot_v4.5.1-stable_win64.exe\`). Imported + ran headless: **0 script/scene errors, exit 0**. Then drove the real
  windowed game with `tools/qa.gd` (see below). Verified: chicken faces its movement direction (MODEL_YAW_OFFSET = 0 is correct, beak = model +Z),
  mouse-hold moves it (emulated touch), worms collect and the counter updates, pause overlay + resume, win overlay + Play again (resets to 0/10).
  Fixes made:
  - Chicken rendered BLACK: the mascot's vertex colours are a colour mask (black body, red comb, green beak/feet, blue eyes). Added
    `assets/chicken/chicken.gdshader` (white body, red comb, orange beak/feet, dark eyes); player.gd uses it.
  - Kenney props were teal/washed-out (converted glbs have double-gamma colours; "leaf" colour is teal in the source). main.gd
    `_fix_prop_materials()` restores the palette, turns teal into leaf green, makes wheat gold.
  - Pause button was half off-screen (anchor preset ran before it had a size) - now explicit top-right offsets.
  - Scene was over-exposed: ambient 0.9 -> 0.45, sun 1.1 -> 0.95. PROP_SCALE 1.6 -> 2.0 so props read better next to the chicken.
  - `assets_src/.gdignore` added: Godot was importing ~1,600 source files from assets_src/ (slow, bloats .godot/).
  - `.tmp/` added to .gitignore.
- QA tooling: `tools/qa.gd` runs the real scene and saves screenshots. Run (not headless, needs a window):
  `Godot_console.exe --path . --resolution 1280x720 --script res://tools/qa.gd -- res://.tmp/qa-out`
  The "Unreferenced static string / leaked RID" lines at exit only appear with --script runs; the plain game run is clean.
- Known/not done: project.godot says `4.3` feature tag but was tested on 4.6.2 (editor will bump it on save). No house, silo, animals, audio (Hunter now exists as a placeholder, see below).
  Worms are random-placed each run (fine) but win is plain text + button (no confetti yet). Android export not tested.
- 2026-12-18 (Hunter + carry/bank, GDD sec 2 & 4): **58/58 QA checks pass** (two runs, different random farms).
  New: `scripts/hunter.gd`, `scripts/coin_icon.gd`. Changed: `player.gd`, `worm.gd`, `main.gd`, `tools/qa.gd`.
  - Hunter (placeholder capsule + big hat): PATROL (random waypoints, 2.4 m/s) -> NOTICE (yellow "!" billboard, 1.0 s, chicken can still run)
    -> CHASE (red "!", 6.3 m/s) -> GAVE_UP ("?", 1.5 s) -> PATROL with a 3 s cool-down before it can notice again. After a catch: LAUGH ("Ha!", 2 s).
    Notice needs range 9 m + a ~140 deg facing cone + clear line of sight (solid props AND hiding patches block it).
  - Speeds (constants): chicken base 5.5 < Hunter chase 6.3 < chicken upgraded max 7.5 (`Player.SPEED_UPGRADED_MAX`, via `speed_bonus`, upgrades come in M4).
  - Give-up: after 6.0 s of chasing (measured 6.02 s in QA), or 1.5 s after losing sight of the chicken, whichever is first.
  - Hiding patches (up to 8, radius 1.8, tall gold wheat on a darker green disc): chicken inside is invisible to the Hunter and cannot be caught;
    the Hunter also cannot walk in (blocker on physics layer 2, which the chicken ignores). Registered in `main.hiding_patches`.
  - Carried vs banked: collected worms are CARRIED (worm counter). Entering the barn yard (radius 4.5 around the spawn) banks them as COINS
    (coin counter `banked / 10`, "+N" pop-up). The run is won when banked == 10. 1 worm = 1 coin for now (golden worms later).
  - Caught: chicken drops all CARRIED worms (they pop out 2-4.5 m away, not collectable while in the air, never in the yard/water/solids),
    banked coins stay safe, plays `butt_slide` with dizzy stars for 2.2 s while sliding away from the Hunter, then 2 s of blinking invulnerability
    so it cannot be chain-caught. No game over, no overlay, nothing pauses.
  - `tools/qa.gd` now prints PASS/FAIL (exit code 1 on failure). Modes: `gameplay`, `hunter`, `ui` (diagnostic), `all` (default):
    `Godot_console.exe --path . --resolution 1280x720 --script res://tools/qa.gd -- res://.tmp/qa-out all`  (takes ~3 min, needs a window)
    Hunter tests cover: speed ordering, patrol movement, notice + icon + 1 s warning, chase speed, 6 s give-up, cool-down, patch line-of-sight,
    hidden chicken not catchable, Hunter blocked from patches, carry vs bank, catch -> drop + butt_slide + no game over + recovery.
    Screenshots land in the out folder (`10_`-`15_` are the Hunter ones).
  - Known limits: Hunter steers straight at its target and slides along walls (no navmesh yet) - fine in this open farm, a pathfinder is M3/M5 work.
    The chicken has no visual cue yet when hidden in a patch. The `ui` diagnostic's pause click just after Play again failed once more
    AFTER the script's reload-timing fix, then passed 4/4; cause unknown, still open.
    The two patch-edge checks (Hunter blocked, no catch at the edge) pass, but the Hunter never got near the patch (3.8 m), so they prove little.
- 2026-12-22: Added `PROJECT_CONTEXT.md` (full handover document). Corrected the QA notes above. No game code changed.
- 2026-12-22: Set up a local git repository (branch `main`, no remote) with `.gitattributes`; raw downloads and caches are ignored.
- Next: Phase B in `docs/ROADMAP.md` (map and art pass). Android export is deferred until Phases B-D feel playable.
