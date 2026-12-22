# Chicken Gang 3D - Roadmap (draft, 2026-12-18; updated 2026-12-22)

Order of work. Item-by-item progress is in [implementation status](IMPLEMENTATION_STATUS.md); who does what is in [team workflow](TEAM_WORKFLOW.md).

Order decided with owner: build the full game and test inside Godot first; phone testing once it feels full and playable.
Risk to manage: sizes/readability on a phone screen. Mitigation: a phone-sized preview window mode (landscape, ~19.5:9, small size) used for all design checks.

Done: M0 prototype, Hunter (patrol/notice/chase/give up), carry-then-bank worms, hiding patches, QA script (tools/qa.gd).

## Before more Phase B art
- Playtest the current game and `experiments/gang/` with children aged 7+, and decide whether the gang mode joins the game. Results so far: `docs/AUDIT_FOLLOWUP_2026-12-22.md`.

## Phase B - Map and art pass (now)
- Done: barn yard (barn, coop, pen, sheep, paths, lighting), 8 placed patches, Blender pipeline. Left: Hunter model, house, silo, pond, matching trees, rocks and wheat.
- Find/choose assets: barn, house, silo, farm animals, Hunter character, UI art. One shared colour palette.
- Redo layout: dirt loop path, four distinct areas (NW house+garden, NE orchard, SW pond, SE silo+meadow), fences, 8 intentional hiding patches, better lighting.
- Gate: areas readable at a glance in the phone-sized preview.

## Phase C - Game feel and audio
- SFX, music, collect/win effects, animation polish, UI restyle, first-play hint for movement.

## Phase D - Retention systems
- Coin economy, upgrades, collection book + cosmetics, daily quests, forgiving streak, achievements, save system. Balance with real playtests (ages 7+).

## Backend track (alongside Phases C to E, nothing started)
- Agree on the open decisions and the first data contract, then build the server side separately. The game must keep working offline. See [backend handoff](BACKEND_HANDOFF.md).
- Local saving (Phase D) comes before cloud saving.

## Phase E - Monetization and store prep
- Parent-gated IAP (cosmetics/extra farm), privacy policy, compliant analytics decision, age ratings, icon, screenshots, trailer.

## Phase A (deferred) - Phone validation
- Android export and on-device test once Phases B-D feel playable. Then tune camera, touch, performance.

## Phase F - Beta
- Google Play closed testing (check current tester requirements for new developer accounts early).

## Phase G - Launch
- Android first. Steam port later (mouse/keyboard, Steamworks fee). Roblox = separate project, decide after launch.
