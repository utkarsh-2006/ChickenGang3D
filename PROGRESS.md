# Progress log
Dated history, oldest first. For the current state see `docs/IMPLEMENTATION_STATUS.md`.
- 2026-12-18: Planning done (see docs/GDD_v2.md). Decisions: ages 7+, Android first, free + parent-gated IAP, Godot 4, free CC0 assets.
- 2026-12-18: M0 project written: touch-move chicken (Chickensoft mascot, CC BY), greybox farm with Kenney Nature Kit props, 10 worms,
  HUD counter, pause, win + play again. NOT yet run in Godot - needs first test.
- Known placeholders: barn is a red box; no Hunter yet; no house/silo/animals; no audio.
- Next: run in Godot, fix issues, tune chicken scale/facing (player.gd TARGET_HEIGHT, MODEL_YAW_OFFSET), then Android export test.
- 2026-12-18 (first real run): Godot 4.6.2. Imported + ran headless: **0 script/scene errors, exit 0**. Then drove the real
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
- 2026-12-22: Full audit written: `docs/AUDIT_2026-12-22.md` (images in `docs/audit/`). No game code changed. Main measurements:
  - Bot steering by touch won 20/20 runs in 17-69 s (median about 30 s; GDD wants 2-4 min). Banking once beat banking often (25 s vs 36 s).
  - About 1M triangles drawn per frame; ten worms are 379k of the 466k source triangles (default high-detail spheres).
  - Bugs found, NOT fixed: (1) after a catch, a finger still held down is ignored until lifted; (2) Esc pauses but does not resume.
  - The Hunter often notices or chases while off-screen (16 of 20 runs). The barn roof is never visible from the yard.
  - Patch edges now verified directly: chicken just inside was never caught (8/8); Hunter stopped at the edge (6/6 clear approaches).
  - Blender is not installed. Godot-only test: scripted barn convincing, scripted sheep not good enough.
- 2026-12-22 (audit work, branch `audit-improvements`): details and numbers in `docs/AUDIT_FOLLOWUP_2026-12-22.md`.
  - Fixed: held finger after a catch; Esc resumes; dropped worms no longer re-collected during the slide; no more sticking on walls and corners.
  - Worms 378,880 -> 22,720 triangles. Yard view draws 151,631 with the new art, was 946,720 (shadows included).
  - Hunter never starts his warning off-screen; an edge marker shows him when he is a threat out of view. Range and speeds unchanged.
  - Barn moved north; the camera tilts back near the yard so the whole barn shows. Patches and orchard are placed by hand.
  - Blender 5.2.6 LTS (Microsoft Store). First models: sheep with grazing, barn, coop, fences, yard props. Pipeline: `art_src/README.md`.
  - Barn yard dressed in the real game, with new ground, grass and lighting. Edit it in `scenes/barn_yard.tscn`.
  - Gang prototype in `experiments/gang/` (separate; the win rule is unchanged). Promising, not proven.
  - QA: controls 31, fairness 14, hunter 48, gameplay 10, ui 16, gang 13, all passing. Bots won 40 of 40. No human playtest, no phone test.
- 2026-12-22 (team handover): published to GitHub. New: `README.md`, `docs/PROJECT_BRIEF.md`, `GAMEPLAY_LOGIC.md`, `ARCHITECTURE.md`, `IMPLEMENTATION_STATUS.md`,
  `BACKEND_HANDOFF.md`, `TEAM_WORKFLOW.md` (all in `docs/` except the README). No gameplay changes, and no backend work started.
- Next: settle the first decisions in `docs/BACKEND_HANDOFF.md`, play both modes with children, then the Hunter model and a phone build.
- Earlier next step (done): owner decisions listed at the end of the audit. Its proposed order (repair, prove the fun, prove the look) differs from `docs/ROADMAP.md`.
