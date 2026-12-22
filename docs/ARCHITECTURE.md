# Architecture

Where things are and how they talk to each other. For behaviour, see [gameplay logic](GAMEPLAY_LOGIC.md).

## The one thing to know first
`scenes/main.tscn` is a single node running `scripts/main.gd`, which builds almost everything in code when the game starts: farm, camera, lights, chicken, Hunter, worms and UI.
The scene therefore **looks empty in the editor** until you press Play. The barn yard is the exception: `scenes/barn_yard.tscn` can be edited normally.

## Folders

| Path | Contents |
|---|---|
| `project.godot` | Project settings. Main scene: `res://scenes/main.tscn` |
| `scenes/` | `main.tscn` (the game), `barn_yard.tscn` (the dressed yard) |
| `scripts/` | All main-game code |
| `assets/` | Files the game loads: `chicken/`, `kenney_nature/`, `models/` (our Blender exports), `materials/` (shaders) |
| `art_src/` | Blender sources and build scripts. Hidden from Godot |
| `experiments/gang/` | **Experimental** gang mode |
| `tools/` | Test and measurement scripts, not part of the game |
| `docs/` | Documentation. `docs/audit/` holds images and recordings |

## Scripts

| Script | Controls |
|---|---|
| `scripts/main.gd` | Builds the world and UI. Owns the run: worms, `carried`, `banked`, banking, winning, pausing, camera, hiding patches |
| `scripts/player.gd` | Chicken input, movement, animation, being caught |
| `scripts/hunter.gd` | Hunter states, sight, movement, placeholder look |
| `scripts/worm.gd` | One collectible worm |
| `scripts/barn_yard.gd` | Solid areas of the yard, sheep animation, grass and daisies |
| `scripts/hunter_marker.gd` | Marker at the screen edge for an unseen Hunter |
| `scripts/pause_input.gd` | Esc and the Android back button, even while paused |
| `scripts/worm_icon.gd`, `scripts/coin_icon.gd` | HUD icons drawn in code |
| `tools/qa.gd` | Plays the real game and reports PASS or FAIL |
| `tools/perf.gd` | Counts triangles and measures GPU time |
| `tools/compare_sheep.gd` | Renders the two sheep versions side by side |

`main.gd` is large and mixes game rules, world building and UI. It is the file most likely to cause merge conflicts, so [coordinate before editing it](TEAM_WORKFLOW.md#shared-files).

## How the parts communicate

```mermaid
flowchart LR
    Worm[worm.gd] -- collected --> Main[main.gd]
    Player[player.gd] -- caught --> Main
    PauseInput[pause_input.gd] -- toggle_requested --> Main
    Hunter[hunter.gd] -- "get_caught()" --> Player
    Hunter -- "is_hidden_from(), is_on_screen()" --> Main
    Marker[hunter_marker.gd] -- "reads state" --> Hunter
    Main -- "_update_counters()" --> HUD[HUD labels]
```

| Signal | Sent when | Listener in the main game |
|---|---|---|
| `worm.collected` | The chicken touches a worm | `main._on_worm_collected()` |
| `player.caught(from_pos)` | The Hunter catches the chicken | `main._on_player_caught()` |
| `pause_input.toggle_requested` | Esc or back is pressed | `main._toggle_pause()` |
| `hunter.state_changed(new_state)` | The Hunter changes state | None; only tests use it |

**There is no signal for a run starting, worms being banked, or a run being won.** Those are plain function calls inside `main.gd`. This matters for [backend integration](BACKEND_HANDOFF.md#5-integration-boundary).

## Shared state
- **No autoloads, managers or saved data exist.** All run state lives in variables on the `main.gd` node.
- **Play again** calls `reload_current_scene()`, which destroys that node. Anything that must outlive a run has to live elsewhere, such as an autoload.
- The game pauses with `get_tree().paused`, including on the win screen. A node that must keep working then needs `PROCESS_MODE_ALWAYS`.

## Art pipeline
Script in `art_src/` → Blender → `.blend` source plus `.glb` in `assets/models/` → Godot imports the `.glb`.
Steps, naming and warnings are in the [art pipeline guide](../art_src/README.md). Kenney's models are ready-made and get colour corrections in `main.gd` `_fix_prop_materials()`.

## Where to add things

| To add | Put it in |
|---|---|
| A new model | Build script in `art_src/`, export in `assets/models/`, entry in `docs/CREDITS.md` |
| Something in the barn yard | `scenes/barn_yard.tscn`. Any `StaticBody3D` with a box shape there becomes solid and is avoided by worms |
| Trees, patches, paths | `ORCHARD`, `PATCHES` and `PATHS` in `scripts/main.gd` |
| A gameplay rule | Its own script in `scripts/`, connected from `main.gd` by a signal |
| A new screen or menu | A scene of its own rather than more code in `main.gd`. Suggested: `scenes/ui/` (does not exist yet) |
| Saving or networking | Its own folder and autoloads, never inside gameplay scripts. See the [backend handoff](BACKEND_HANDOFF.md) |
| A risky gameplay idea | `experiments/<name>/` |

## Tests
`tools/qa.gd` needs a visible window and Godot's console program. Open the project in the editor once first, so the assets are imported. From the project folder:

```powershell
& "<path to Godot console exe>" --path . --resolution 1280x720 --script res://tools/qa.gd -- res://.tmp/qa all
```

- Modes: `controls`, `fairness`, `gameplay`, `hunter`, `ui`, or `all`. **`all` does not include `ui`**; run that separately.
- The exit code is 1 if any check fails.
- **Keep your mouse still while a test window is open.** Real mouse movement during a simulated click cancels that click, so `ui` checks can fail for no fault in the game.
- Gang mode has its own checks, which run without a window: `--headless --fixed-fps 60 --path . --script res://experiments/gang/test_gang.gd -- checks`.
