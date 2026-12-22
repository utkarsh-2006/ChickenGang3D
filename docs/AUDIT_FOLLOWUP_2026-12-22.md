# Audit follow-up: what was done and what it showed

2026-12-22. Follows [AUDIT_2026-12-22.md](AUDIT_2026-12-22.md). The work was done on the branch `audit-improvements` and is now in `main`. This is a dated report; for the current state see [implementation status](IMPLEMENTATION_STATUS.md).
"Bot" means a script steering by touch position that knows where every worm is. **No person has playtested any of this**, and nothing has run on a phone.

## 1. Bugs

| Bug | Root cause | Fix |
|---|---|---|
| Held finger ignored after a catch | `get_caught()` called `release()`, which forgot the finger, so later drags were ignored | The finger is kept through the dizzy spell; a drag from an unknown finger is adopted; losing window focus releases it |
| Esc pauses but does not resume | `main.gd` handled Esc, but it is itself paused with the rest of the game | `scripts/pause_input.gd`, a small node that keeps running while paused |
| Dropped worms picked up again at once (found on the way) | The dizzy chicken slid through its own worms in 17 of 40 catches | Worms avoid the slide path; 0 of 40 afterwards |
| Chicken or Hunter could stop dead on walls and corners (found by bots in the new yard) | Godot's default 15 degree minimum slide angle, and the body scraping the ground | Slide angle 0, collision shape lifted 6 cm |

Regression tests: `tools/qa.gd`, mode `controls`.

## 2. The "1 million triangles"

The number was right but misleading: about 95% were shadow passes. The visible picture was 46,000 to 129,000. The biggest contributor was ten worms made of
default high-detail spheres: 378,880 of 465,791 source triangles.

Fixed: one shared low-poly worm mesh, lighter Hunter and star meshes, no shadows from flat discs, 2 shadow ranges instead of 4.

| Intel UHD, 1280 x 720, yard view | Before | After fixes, old art | Now, with new art |
|---|---|---|---|
| Source triangles in the scene | 465,791 | 61,814 | 133,264 |
| Drawn, with shadows | 946,720 | 60,703 | 151,631 |
| Drawn in the visible pass | 47,586 | 14,848 | 67,131 |
| Draw calls | 347 | 223 | 285 |
| GPU time | 2.84 ms | 2.00 ms | 2.72 ms |

Other views now draw 98,000 to 139,000. The yard is 1% over the GDD's 150,000 if shadows count, well under if they do not.
RTX 3050, yard: 0.67 ms before, 0.43 ms now. Frame time was never a problem on this PC; the saving matters only if a phone proves slow, which is untested.
Tool: `tools/perf.gd`.

## 3. Hunter fairness

Finding: 30 of 62 warnings began while he was off-screen, and he was an unseen threat for 29.8 s over 40 bot runs.

Change: his range, cone, speeds and timings are the same. If he spots the chicken from off-screen he walks over to look (new `SUSPICIOUS` state) and starts the
one-second warning only once he is on screen. A marker at the screen edge points to him whenever he is a threat outside the view.

| 40 bot runs each | Before | Now |
|---|---|---|
| Warnings begun off-screen | 30 of 62 | 0 of 61 |
| Unmarked off-screen threat | 29.8 s | 0.0 s |
| Chases | 40 | 41 |
| Catches | 16 | 17 |
| Median run | 28 s | 26 s |

So he is fairer and, for a bot, not easier. Runs are still far below the GDD's 2 to 4 minutes: **that problem is not solved.**

## 4. Barn and camera

The audit said moving the barn north would show its roof. **That was wrong on its own.** At a 55 degree tilt only the lowest 2 m or so of a building that close fits in view.
The barn did move north (it also used to hide the chicken), and the camera now eases to a 41 degree tilt near the yard and back to 55 degrees by 10 m away.
Tested: the barn front stays on screen from all over the yard (smallest margin 15 px), and the barn hides the chicken at 0 of 202 spots.

## 5. Gang prototype (separate, not merged)

Open `experiments/gang/gang.tscn` and press F6. Worms are bait; animals join a line; bringing n home together scores 1+2+...+n; first to 60.
A longer line is slower, is seen from 14 m instead of 9 m, and its tail can be grabbed. If the chicken is caught, all scatter but stay on the farm.
Its 13 checks pass. Followers used to pass through each other when the chicken doubled back; they now step aside (overlap 4.3% of samples down to 1.1%).

| Bot goes home with | Runs | Median time | Middle half | Animals lost per run |
|---|---|---|---|---|
| 3 | 18 | 130 s | 120-138 s | 6.3 |
| 5 | 22 | 108 s | 84-125 s | 9.4 |
| 7 | 21 | 106 s | 84-123 s | 13.3 |
| 9 | 20 | 98 s | 79-123 s | 13.4 |

| | Existing game | Gang prototype |
|---|---|---|
| Median bot run | 26 s | 98-130 s |
| Is greed punished? | No. Banking all ten at once is quicker (about 24 s against 30 s) | Barely. Losses double, but going home with 5, 7 or 9 takes about the same time |
| Clarity | Understood at once | Needs a hint: animal prices, line score, slowing |
| Spectacle | Low | A visible line, and a visible disaster |
| Risk | Thin content | More to balance; frustration when a line scatters |

**Verdict: promising, not proven.** Run length is partly just the chosen goal of 60. An early test of 5 to 6 runs suggested a best line length in the middle; about
20 runs per setting did not support it. The two can coexist: worms stay collectable and double as bait. Keep them separate until children have tried both.

Recordings, both played by bots, no sound: [game](audit/game_run.mp4), [gang](audit/gang_run.mp4).

## 6. Blender and the sheep

Blender 5.2.6 LTS is installed from the Microsoft Store (signed, so Smart App Control stays on). The MSI version was blocked by Smart App Control and was removed.
Background Python and GLB export work. The Blender window itself was not opened.

![Left: Godot only. Right: Blender.](audit/sheep_comparison.jpg)

Same size, camera and light. Godot-only is on the left, Blender on the right.

| | Godot only | Blender |
|---|---|---|
| Shape | Joined balls and tubes; bald, egg-like body | One fleece surface, separate neck, muzzle and ears |
| Grazing | Head sinks into the chest | Neck bends to the ground on a weighted rig |
| Source file | Script only | `.blend` plus build script |
| Cost | No extra tool | An extra tool; 5,272 triangles |

**Blender is better for animals.** At the [game camera](audit/sheep_comparison_game_camera.jpg) the gap is smaller, but the fleece and dark face still read more clearly as a sheep.
Weak spots: the grazing head tucks in close to the front legs, and there is no walk cycle.

## 7. Barn-yard slice

![The yard in the running game](audit/slice_yard.jpg)

Modelled barn, coop, fences, bales, crate, barrels, trough and animated sheep, with painted dirt paths, grass, daisies and new lighting, all in the real game.
[Other areas](audit/slice_views.jpg), [the yard before the art](audit/barn_visible_placeholder.jpg), [Hunter marker](audit/hunter_marker.jpg).
Not finished: the Hunter is still a placeholder, the pond is flat blue, and wheat, rocks and trees are still the older Kenney style.

## 8. Test results, final code

| Suite | Result |
|---|---|
| controls | 31 of 31 |
| fairness | 14 of 14 |
| hunter | 48 of 48, four runs in a row |
| gameplay, ui | 10 of 10, 16 of 16 |
| Main-game bots | 40 of 40 won |
| Gang checks | 13 of 13 |

Failures met on the way: the hunter suite failed in several runs with varying checks. Causes were tests placing him across a fence, using a worm inside the yard, and measuring by
wall clock, plus one game flaw: he counted as off-screen when only his icon was cut off, so he would walk up without a warning. All fixed.
One `controls` run also failed the held-finger check because the chicken ran into scenery; that test now uses open ground.
The old "pause click just after Play again" flake came back later that day and was traced: real mouse movement over the test window cancels a simulated click. The test is at fault, not the pause button.

## 9. Still open

1. No child, or any person, has played either mode.
2. Never run on a phone. Needs Android export templates and the Android SDK.
3. Runs are too short and greed has no cost in the main game.
4. Hunter model, sound, saving, credits screen.
5. ~~The project has no backup outside this computer.~~ Published to GitHub on 2026-12-22.
