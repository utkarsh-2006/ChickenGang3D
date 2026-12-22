# Chicken Gang 3D: Project Context

Snapshot: 2026-12-22. Background: how the design evolved, decisions, asset quirks and history.
New here? Start with the [project brief](docs/PROJECT_BRIEF.md). Current behaviour is in [gameplay logic](docs/GAMEPLAY_LOGIC.md), code layout in
[architecture](docs/ARCHITECTURE.md), progress in [implementation status](docs/IMPLEMENTATION_STATUS.md), responsibilities in
[team workflow](docs/TEAM_WORKFLOW.md), and server plans in the [backend handoff](docs/BACKEND_HANDOFF.md).

If documents disagree, trust them in this order: the code, `docs/GAMEPLAY_LOGIC.md`, `PROGRESS.md`, `docs/ROADMAP.md`, `docs/GDD_v2.md`, then the v1 concept.

## 1. At a glance

| | |
|---|---|
| Game | Cheerful 3D top-down farm game. You are a chicken: collect worms, bank them at the barn, dodge a clumsy Hunter. |
| Audience | Ages 7+ |
| Platform | Android first (landscape), Steam later. Roblox would be a separate project. |
| Business model | Free to play, optional parent-gated IAP. No loot boxes, no pressure offers, no ads at launch. |
| Engine | Godot 4.6.2, GDScript, Mobile renderer |
| Status | Playable prototype on desktop. Never exported to or tested on a phone. |
| Current phase | Phase B, map and art pass (`docs/ROADMAP.md`) |
| Version control | GitHub: `utkarsh-2006/ChickenGang3D` (public). `main` holds the current game. The original prototype is the first commit, `Initial commit`. |

## 2. How the design evolved

1. **v1 concept** (`Chicken_Gang_Game_Concept.md`, kept in the owner's Downloads folder, not in this project): a 2D-tile game for
   ages 3+. The Hunter could never stun the chicken or take worms, and a round ended when enough worms were collected.
2. **GDD v2** (`docs/GDD_v2.md`): the current design. 3D, ages 7+, a Hunter that chases, carry-then-bank worms, coins, upgrades.

**v2 replaces v1's Hunter rules.** Being caught now costs the carried worms and a short dizzy spell. These v1 ideas still hold:
no game over, no timer pressure, one-finger control, funny rather than scary, and the Sunny Barn Farm layout.

### Decisions already made
- Ages 7+, Android first, free with parent-gated IAP, free CC0 or permissively licensed assets.
- Build the full game and test inside Godot first. Phone testing is deliberately deferred until Phases B to D feel playable.
- To manage that risk, check designs in a phone-sized landscape preview (about 19.5:9). That preview mode is not built yet.
- The Hunter stays a placeholder capsule for now.
- Blender 5.2 LTS makes the animals and buildings (`art_src/README.md`). The gang mode stays a separate experiment until people have played it.

### Open questions (GDD section 11)
- Final name and trademark check ("Chicken Gang" may already be in use).
- How many outfits at launch, and how deep customisation goes.
- Steam pricing.

## 3. Running it

Use Godot 4.6.2. The Windows download holds the normal exe and a `_console.exe` that prints logs. Run these from the project folder.

Run the game:

```powershell
& "<path to Godot exe>" --path .
```

Open the editor (then press F5 to play):

```powershell
& "<path to Godot exe>" --editor --path .
```

If the project is missing from Godot's project list, click **Import** and choose `project.godot`.

**Controls:** hold the left mouse button (or a finger) and the chicken runs toward it. Esc or the top-right button pauses and resumes.

**Gang experiment:** open `experiments/gang/gang.tscn` and press F6.

## 4. How the game plays today

1. The chicken starts in the dirt yard in front of the barn. Ten worms are scattered at random.
2. Touching a worm **carries** it (worm counter).
3. Entering the barn yard **banks** all carried worms as coins (coin counter, "+N" pop-up). One worm is one coin.
4. Banking 10 wins the run: "Hooray!" and a Play again button.
5. If the Hunter catches the chicken, carried worms scatter nearby and can be collected again. Banked coins are safe.

Coins reset on Play again. There is no save system and nothing to spend them on yet.

### Hunter states

| State | Icon | What happens | Leaves when |
|---|---|---|---|
| PATROL | none | Walks between random points at 2.4 m/s | It notices the chicken |
| SUSPICIOUS | none | Saw the chicken from off-screen: walks over at 3.4 m/s, no warning yet | On screen: notice. After 5 s: patrol |
| NOTICE | yellow `!` | Stands and stares; the chicken can still run | After 1.0 s: chase if still visible, otherwise patrol |
| CHASE | red `!` | Runs at 6.3 m/s | A catch, 6.0 s of chasing, or 1.5 s without seeing the chicken |
| GAVE_UP | `?` | Stands for 1.5 s | Patrol, with a 3 s cool-down before noticing again |
| LAUGH | `Ha!` | Hops for 2.0 s after a catch | Patrol, with the same 3 s cool-down |

- **To notice**, it needs the chicken within 9 m, inside a cone of about 140 degrees, with clear line of sight. While chasing it tracks up to 14 m.
- **Line of sight** is blocked by solid props (barn, trees, rocks) and by hiding patches.
- **Hiding patches:** 8 hand-placed wheat patches, radius 1.8 m. A chicken inside is invisible and cannot be caught. The Hunter is physically blocked from entering.
- **Caught:** `butt_slide` animation with dizzy stars for 2.2 s, then 2 s of blinking safety. Nothing pauses and there is no game over.

### Tuning values

| Value | Now | Where |
|---|---|---|
| Chicken base speed | 5.5 | `player.gd` `SPEED_BASE` |
| Chicken fully upgraded speed | 7.5 | `player.gd` `SPEED_UPGRADED_MAX` |
| Hunter chase speed | 6.3 (keep it between the two above) | `hunter.gd` `CHASE_SPEED` |
| Hunter catch distance | 1.05 m | `hunter.gd` `CATCH_DIST` |
| Stun, then safe period | 2.2 s, 2.0 s | `player.gd` `STUN_TIME`, `INVULN_TIME` |
| Run goal | 10 worms | `main.gd` `WORM_TARGET` |
| Barn yard radius | 4.5 m | `main.gd` `YARD_RADIUS` |
| Hiding patch radius | 1.8 m | `main.gd` `HIDE_RADIUS` |
| Farm size | 48 x 36 m | `main.gd` `ARENA` |
| Prop scale | 2.0 | `main.gd` `PROP_SCALE` |
| Camera | 55 degree tilt, 45 FOV; 41 degrees near the yard | `main.gd` `CAM_*`, `YARD_CAM_*` |

## 5. Code map

`scenes/main.tscn` is a single node running `main.gd`. **Everything else is built in code**, except the barn yard (`scenes/barn_yard.tscn`, editable), so the farm looks empty in the
editor's 3D view until you press Play.

| File | Job |
|---|---|
| `scripts/main.gd` | Builds the farm, camera, lighting and HUD. Owns worms, carry/bank, dropping, hiding patches, pause and win. |
| `scripts/player.gd` | Chicken: touch input, movement, animation, stun and safe period. Emits `caught`. |
| `scripts/hunter.gd` | Hunter state machine, senses, movement, placeholder visuals. |
| `scripts/worm.gd` | Collectible worm. Emits `collected`. `drop_to()` pops it out in an arc. |
| `scripts/worm_icon.gd`, `scripts/coin_icon.gd` | HUD icons drawn in code. |
| `assets/chicken/chicken.gdshader` | Recolours the chicken (see section 6). |
| `scripts/barn_yard.gd` | Barn-yard scene: solid areas and sheep animation. |
| `scripts/hunter_marker.gd` | Edge-of-screen marker for the Hunter. |
| `scripts/pause_input.gd` | Esc and back button, also while paused. |
| `tools/perf.gd`, `tools/compare_sheep.gd` | Triangle and GPU measurements; sheep comparison. |
| `experiments/gang/` | Gang prototype and its checks. |
| `art_src/` | Blender sources and build scripts. |
| `tools/qa.gd` | Automated play-through and checks (section 7). |

**Catch flow:** the Hunter gets within 1.05 m, calls `player.get_caught()`, the player emits `caught`, and `main._on_player_caught()` drops the worms.

**Physics layers:** layer 1 is the world and the chicken. Layer 2 is the Hunter and the patch blockers. The chicken ignores layer 2,
so it walks through wheat and the Hunter never shoves it.

**Other folders:** `docs/` design documents; `assets/` files the game uses; `assets_src/` raw downloads, hidden from Godot by
`.gdignore` and not in the repository; `.tmp/` test output (git-ignored).

## 6. Assets, licences and quirks

| Asset | Licence | Note |
|---|---|---|
| Sheep, barn, coop, yard props | Own work | Built by `art_src/` |
| Kenney Nature Kit (36 models in use folder) | CC0 | No attribution needed |
| Chickensoft Mascot, by Thibaud Goiffon (Tibo) | CC BY 4.0 (animations CC0) | **Attribution is required in an in-game credits screen, which does not exist yet** |

Record every new asset in `docs/CREDITS.md`. Places to look are in `docs/ASSETS_TODO.md`.

- **Chicken colours:** its vertex colours are a mask (black body, red comb, green beak and feet, blue eyes). Without the shader it is a black bird.
  To change its look, edit the shader's colour settings. This is also a cheap route to colour variants.
- **Chicken direction:** the beak points along the model's +Z, so `MODEL_YAW_OFFSET = 0` is correct.
- **Chicken animations available:** beak_speak, blink, butt_slide, butt_slide_lean_L/R, fall, idle, jump, run, walk, walk_lean_L/R, walk_strafe_L/R.
- **Kenney colours:** the converted models are too pale, and their leaves are teal in the source files. `_fix_prop_materials()` in `main.gd`
  corrects this as props load. Models from other packs should probably not go through it.

## 7. Testing

`tools/qa.gd` plays the real game in a window, saves screenshots and prints PASS or FAIL. It exits with code 1 on failure and takes about 3 minutes.

```powershell
& "<path to Godot console exe>" --path . --resolution 1280x720 --script res://tools/qa.gd -- res://.tmp/qa-out all
```

Modes: `all` (everything except `ui`), `controls`, `fairness`, `gameplay`, `hunter`, `ui`. "Unreferenced static string" and "leaked RID" lines at exit appear with these script runs
and not in a normal run.

**Last result (2026-12-22):** controls 31, fairness 14, hunter 48, gameplay 10, ui 16, all passed, run mode by mode.

### What the tests do not prove
- **Pause click just after Play again.** One `ui` run failed this check *after* the script's reload-timing fix. The next four `ui` runs and both full
  runs passed. The cause was not found, so treat it as an open, rare flake that could be in the test or the game.
- **Fun, difficulty and readability** have not been judged by any player, and nothing has been measured on a phone.

## 8. What we did

**2026-12-18, before the first run:** GDD v2 written, assets gathered, M0 prototype coded but never run.

**2026-12-18, first run and fixes**
- Ran headless in Godot 4.6.2 with no script errors.
- Black chicken: added the colour shader.
- Teal, washed-out props: corrected colours on load, wheat turned gold.
- Pause button half off-screen: given fixed top-right offsets.
- Over-bright scene: ambient light 0.9 to 0.45, sun 1.1 to 0.95. Prop scale 1.6 to 2.0.
- Slow import: `assets_src/` excluded from Godot (about 1,600 files).
- Wrote the first version of `tools/qa.gd`.

**2026-12-18, Hunter and banking**
- Added the Hunter, hiding patches, carry-then-bank, coins, and the caught reaction.
- Winning now needs 10 worms *banked*, not just collected.
- Turned the QA script into PASS/FAIL checks.

**Afterwards:** `docs/ROADMAP.md` was added with the agreed phase order. The project was opened in the 4.6.2 editor, which updated
`project.godot` from the 4.3 tag to 4.6.

**2026-12-22, audit work:** two control bugs, wall sticking, triangle cost, Hunter fairness, barn and camera, Blender pipeline, barn-yard art,
gang prototype. See `docs/AUDIT_FOLLOWUP_2026-12-22.md`.

## 9. Known gaps

**Placeholder or missing**
- Hunter is a capsule. No house or silo. Pond, wheat, rocks and trees do not match the new yard art yet.
- No sound or music. The win screen is only text and a button.
- No cue that the chicken is hidden while inside a patch.
- No golden worms, upgrades, dash, magnet, collection book, quests, save system or credits screen.

**Technical**
- The Hunter has no pathfinding. It walks straight at its target and slides along walls.
- Scenery and hiding patches use a fixed random seed, so they are the same each run. Worms and the Hunter's start position change each run.
- The HUD does not yet account for phone cut-outs (safe area), which the GDD asks for.
- `assets_src/` and the raw downloads in the owner's project folder are not in the repository. The game does not need them.

## 10. Roadmap

Full version in `docs/ROADMAP.md`. Order: B, C, D, E, then A, F, G.

| Phase | Content |
|---|---|
| **B, now** | Real barn, house, silo, animals and Hunter model. One colour palette. Loop path, four distinct areas, fences, 8 deliberately placed patches, better lighting. Done when each area is readable at a glance in the phone-sized preview. |
| C | Sound, music, collect and win effects, animation polish, UI restyle, first-play hint |
| D | Local saving, coin economy, upgrades, collection book, daily quests, forgiving streak, achievements. Playtests with ages 7+. |
| E | Parent-gated IAP, privacy policy, age ratings, store materials |
| A, deferred | Android export and on-device tuning |
| F | Google Play closed testing |
| G | Android launch, then the Steam port |

### Rules to keep
- No game over and no punishment beyond dropping carried worms. Funny, never scary.
- One-finger control only.
- Hunter chase speed stays between the chicken's base and fully upgraded speeds.
- Worms never spawn in water or inside solid objects.
- Any purchase screen sits behind a parental gate. No advertising IDs or personal data.
- Keep `PROGRESS.md` updated after each piece of work.
