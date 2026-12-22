# Implementation status

Our development tracker. Update the row in the same change as the work.

**"Tested" means automated checks.** Nothing here has been verified by human playtesting or on a phone. How systems work: [gameplay logic](GAMEPLAY_LOGIC.md). Order of work: [roadmap](ROADMAP.md).

## Implemented and tested

| Feature/System | Status | Current implementation | Remaining work |
|---|---|---|---|
| Movement and touch input | Tested | One-finger run, `scripts/player.gd` | Feel on a real phone |
| Camera | Tested | Follows; tilts back near the yard | Check on phone screens |
| Worms | Tested | Ten per run at random reachable places | Golden worms; guard for the case where fewer than ten fit |
| Carry, bank, win, replay | Tested | Complete loop in `scripts/main.gd` | Longer runs; a real cost to greed |
| Being caught | Tested | Dizzy slide, worms drop, short safety | Check the penalty with players |
| Hunter AI | Tested | Six states, sight cone, off-screen fairness | Pathfinding if the map gets denser; balance |
| Hiding patches | Tested | Eight placed patches | A cue that the player is hidden |
| Collision | Tested | Sliding movement; worms avoid solid areas | None known |
| Pause | Tested | Button, Esc and back | Android back button on a device; one [rare unexplained test failure](GAMEPLAY_LOGIC.md#pause) |

## Implemented but needing polish

| Feature/System | Status | Current implementation | Remaining work |
|---|---|---|---|
| HUD | Works, basic look | Counters, pause button, Hunter marker | Visual design, phone cut-outs, translatable text |
| Pause and win screens | Works, basic look | Title and one button each | Design, celebration, run summary |
| Hunter look | Placeholder | Capsule with a hat, moved by code | Real model and animations |
| Chicken | Good | Third-party model with a recolour shader | More animations in use, outfits |
| Sheep | Good, decorative | Blender model that grazes | Walk cycle, better grazing reach |
| Lighting | Good on desktop | Warm sun, soft fill, shadows | Check on a phone |
| Performance | Measured on one PC only | Yard view: 151,631 triangles drawn with shadows, 2.7 ms on Intel UHD graphics | Measure on phones |

## In progress

| Feature/System | Status | Current implementation | Remaining work |
|---|---|---|---|
| Farm environment | Partly done | New barn yard, paths, grass | House, silo, pond water, matching trees, rocks and wheat |
| Art pipeline | Working | Scripts build models through Blender | Used so far for one animal and one set of buildings |
| Automated tests | Working | `tools/qa.gd` run by hand | Run automatically on GitHub |

## Not implemented

| Feature/System | Status | Current implementation | Remaining work |
|---|---|---|---|
| Audio | Not started | None | Sounds, music, volume settings |
| Main menu, settings, credits | Not started | The game opens straight into a run | All screens. **The chicken's licence requires a credit before release** |
| First-play hint | Not started | None | Show how to move |
| Saving | Not started | Coins reset every run | Local save first |
| Upgrades and shop | Not started | An unused `speed_bonus` variable | Design, economy, UI |
| Collection book and outfits | Not started | None | Everything |
| Daily goals, streak, achievements | Not started | None | Everything |
| Run statistics | Not started | Nothing recorded, not even run time | Count and keep them |
| Android | Not started | Mobile renderer and touch input chosen | Export setup, device testing |
| Purchases and parental gate | Not started | None | Everything, including store rules |
| Backend and online features | Not started | None | See the [backend handoff](BACKEND_HANDOFF.md) |
| Steam version | Not started | None | After Android |

## Experimental

| Feature/System | Status | Current implementation | Remaining work |
|---|---|---|---|
| Gang mode | Prototype, checks pass | Separate scene in `experiments/gang/` | Playtest with children, then keep, merge or drop |
