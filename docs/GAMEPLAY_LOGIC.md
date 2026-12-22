# Gameplay logic

How the game behaves today, taken from the code. Values are constants at the top of each script; the code wins if this page disagrees.
Planned features are in the [game design](GDD_v2.md), and file responsibilities in [architecture](ARCHITECTURE.md).

**Words used in all our documents**

| Word | Meaning |
|---|---|
| Run | One game, from the start to 10 banked worms |
| Carried | Worms the chicken is holding. Lost when caught |
| Banked, or coins | Worms delivered to the barn yard. Safe |
| Barn yard | The 4.5 m circle around the starting point |
| Hiding patch | A circle of tall wheat |

**"Tested"** means automated checks pass. No system here has been judged by human players or run on a phone.

## Player movement and input
`scripts/player.gd`
- **What:** the chicken runs toward the finger or held mouse button.
- **How:** the screen point is projected onto the ground. Speed is 5.5 m/s, easing down when the finger is close, and it stops within 0.4 m. Only the first finger counts. The mouse is treated as a touch by a project setting.
- **Status:** tested, including a finger held through a catch and sliding along walls.
- **Limits:** no keyboard or gamepad movement. `speed_bonus` exists for upgrades (top speed 7.5) but nothing in the main game sets it.

## Camera
`scripts/main.gd`, `_process()`
- **What:** follows the chicken from above. The player cannot move it.
- **How:** tilted down 55 degrees, easing to 41 degrees near the barn yard so the whole barn shows. It stops following near the farm's edges.
- **Status:** tested. The barn front stays on screen throughout the yard and never hides the chicken.
- **Limits:** tuned on a desktop window, not on a phone.

## Worm spawning and collection
`scripts/main.gd` `_spawn_worms()`, `scripts/worm.gd`
- **What:** ten worms at new random places each run. Touching one picks it up.
- **How:** places inside the pond, buildings, fences, trees or right at the start are rejected, and worms start at least 5 m apart. A worm is an `Area3D` that emits `collected`.
- **Status:** tested. 3,000 random places were all reachable.
- **Limits:** if ten valid places were not found in 500 tries, the run would start with fewer worms and could not be won. Not seen in testing, but nothing guards against it. No golden worms, and worms do not respawn.

## Carrying and banking
`scripts/main.gd` `_on_worm_collected()`, `_bank()`
- **What:** worms are carried until the chicken enters the barn yard, then all become coins at once.
- **How:** two numbers, `carried` and `banked`. One worm is one coin. A "+N" floats up.
- **Status:** tested.
- **Limits:** no carrying limit, and carrying more costs nothing. Test scripts finish slightly faster by banking everything in one trip, so there is no real risk decision yet.

## Score and winning
`scripts/main.gd` `_show_win()`, `_play_again()`
- **What:** the run is won at 10 banked worms (`WORM_TARGET`).
- **How:** the game pauses and shows "Hooray!". **Play again** reloads the whole scene.
- **Status:** tested.
- **Limits:** coins reset every run. Time, catches and totals are not recorded.

## Being caught and recovering
`scripts/player.gd` `get_caught()`, `scripts/main.gd` `_on_player_caught()`
- **What:** the chicken slides away, dizzy, and its carried worms scatter.
- **How:** 2.2 s dizzy, then 2 s of blinking safety. Worms land 2 to 4.5 m away where possible, clear of the slide path. Coins are untouched.
- **Status:** tested.
- **Limits:** the penalty is small, since worms land close by.

## Hunter: states
`scripts/hunter.gd`

| State | What he does | What ends it |
|---|---|---|
| `PATROL` | Walks between random points at 2.4 m/s | Notices the chicken |
| `SUSPICIOUS` | Noticed the chicken while off-screen: walks over at 3.4 m/s with a "?" | He is on screen (goes to `NOTICE`), 5 s pass, or he loses sight for 1.5 s |
| `NOTICE` | Stands still for 1 s with a yellow "!" | Chases if he can still see the chicken, otherwise patrols |
| `CHASE` | Runs at 6.3 m/s with a red "!" | A catch, 6 s, or 1.5 s without seeing the chicken |
| `GAVE_UP` | Stands for 1.5 s with a "?" | Back to patrol |
| `LAUGH` | Hops for 2 s with "Ha!" after a catch | Back to patrol |

- After `GAVE_UP` or `LAUGH` he cannot notice the chicken for 3 s.
- **Status:** tested. His model is a **placeholder**.
- **Design rule:** his chase speed stays between the chicken's normal speed (5.5) and its fully upgraded speed (7.5).

## Hunter: seeing and catching
`scripts/hunter.gd` `can_notice()`, `can_see_player()`, `_do_chase()`
- **What:** decides when he spots, loses and catches the chicken.
- **How:** he notices within 9 m, inside a cone of about 70 degrees to each side, with a clear line of sight. While chasing he sees up to 14 m in any direction. A catch needs him within 1.05 m and able to see the chicken.
- **Fairness:** the "!" warning never starts while he is off-screen. `scripts/hunter_marker.gd` shows an edge marker whenever he is a threat out of view.
- **Status:** tested. No off-screen warnings in 67 test encounters.
- **Limits:** there is one Hunter and one difficulty.

## Hiding patches
`scripts/main.gd` `PATCHES`, `is_hidden_from()`
- **What:** eight wheat circles, 1.8 m in radius, where the chicken cannot be seen or caught.
- **How:** a patch also blocks his view when it stands between them. He cannot walk in.
- **Status:** tested at all eight patches.
- **Limits:** nothing on screen tells the player they are hidden.

## Collision and navigation
`scripts/main.gd` `_is_blocked()`, `scripts/barn_yard.gd` `blocks()`
- **What:** keeps characters out of solid things.
- **How:** both characters slide along walls. Layer 1 is the world and the chicken; layer 2 is the Hunter and the patch blockers, which the chicken ignores.
- **Status:** tested, including corners and fences.
- **Limits:** no pathfinding. The Hunter walks straight at his target and picks a new patrol point if stuck.

## Pause
`scripts/pause_input.gd`, `scripts/main.gd` `_set_paused()`
- **What:** Esc, the Android back button or the on-screen button pauses. Esc, back or "Keep playing" resumes.
- **How:** the whole scene tree is paused. The pause listener keeps running so it can resume.
- **Status:** tested on desktop. The back button has not been tried on a device.
- **Limits:** the game does not pause itself when its window loses focus. A click on pause straight after Play again failed twice in early test runs; it has not recurred, and the cause is unknown.

## Game over
There is none, by design. A run ends only by winning or closing the game.

## HUD and UI
`scripts/main.gd` `_build_hud()`, `scripts/worm_icon.gd`, `scripts/coin_icon.gd`
- **What:** carried and banked counters, pause button, Hunter marker, pause and win screens.
- **How:** all built in code. `_update_counters()` refreshes the two numbers.
- **Status:** works and tested; the look is basic.
- **Limits:** no main menu, settings, credits or first-play hint. English text is written directly in the code. Phone cut-outs are not handled.

## Audio
Not implemented. There are no sounds, music or audio code.

## Gang mode (experimental)
`experiments/gang/`
- **What:** worms tempt animals into a line behind the chicken. Bringing home n animals together scores 1+2+...+n, and 60 points wins.
- **How:** extends the main game's scripts and replaces some rules. A longer line slows the chicken and is seen from further away.
- **Status:** a separate experiment. Its 13 checks pass, but nobody has shown that it is more fun.
- **Limits:** placeholder animals, and careful play is barely rewarded over greedy play. Results are in the [audit follow-up](AUDIT_FOLLOWUP_2026-12-22.md).
