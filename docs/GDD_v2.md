# Chicken Gang 3D — Game Design Document v2 (draft)

**This is the intended design, and much of it is not built.** What the game does today: [gameplay logic](GAMEPLAY_LOGIC.md) and [implementation status](IMPLEMENTATION_STATUS.md).
The folders and singletons in section 9 are plans; how they could connect to a server is in the [backend handoff](BACKEND_HANDOFF.md).

Target: ages 7+, mobile first (Android, landscape), then Steam. Engine: Godot 4 (GDScript).
Business model: free to play + optional parent-gated IAP. Healthy retention, no dark patterns.

## 1. Pitch
Explore a cheerful 3D farm as a chicken, collect worms, dodge a clumsy Hunter, earn coins,
upgrade your chicken, and fill a collection book. Short runs (2-4 min), always something to unlock.

## 2. Core loop (one run)
1. Spawn at the coop in Sunny Barn Farm.
2. Run around (touch and hold; chicken moves toward finger).
3. Collect worms (carried count goes up). Golden worms are rarer and worth more.
4. Bank carried worms at the coop to turn them into coins. Reach the run goal -> celebration.
5. Hunter patrols/chases. If caught: you drop the worms you are CARRYING (banked coins are safe),
   get a short dizzy animation, and carry on. No game over, no timer pressure by default.
6. Spend coins on upgrades/cosmetics; start another run.

## 3. Meta progression (retention)
- Upgrades: speed, worm magnet radius, carry capacity, dash (short), sneak in hiding patches.
- Collection book: chicken outfits/hats, egg types, farm pets. Sets give small bonuses.
- Daily goals: 3 simple daily quests + a 7-day login streak that is forgiving (a missed day pauses, not resets).
- Goals/trophies: ~30 lasting achievements.
- Optional challenge modes unlocked after first win: Time Trial (best-time ghost), Hard Hunter.
- New content cadence: additional farms/seasonal events via later updates.

## 4. Hunter (7+ version)
Readable, fair AI: patrol -> notice (exclamation icon, 1s warning) -> chase (slower than the upgraded chicken,
slightly faster than the base chicken) -> give up after 6s. Hiding patches break line of sight.
Fairness rule: the warning never starts while he is off-screen (he walks over first), and an edge marker shows him when he is a threat out of view.
Funny, not scary: oversized hat, goofy animations, no violence.

## 5. Monetization (store-compliant for under-13 audiences)
- Free to play. IAP: cosmetic packs, extra farm, starter bundle. The game is fully playable free.
- Parental gate before any purchase screen. Clear prices, no countdown-pressure offers, no loot boxes or random paid rewards.
- Ads: none at launch. Optional later: rewarded ads from a Families-certified network only.
- Analytics/crash reporting: only COPPA/Families-compliant, no advertising IDs, no personal data.
- Privacy policy page required for stores. Age-rating questionnaires completed honestly.
- Steam version: paid or free with same content, cosmetics as DLC (decide later).

## 6. Controls & camera
One-finger touch-and-hold, chicken moves toward the finger, large forgiving dead zone.
3D camera at 55 deg tilt, easing to 41 deg near the barn yard so the barn is visible. Smooth follow, no player camera control.
Landscape, safe-area aware UI. Big worm icon + count; pause button; coin display.

## 7. World
Sunny Barn Farm (from the v1 concept): central barn/coop yard, NW house + vegetable garden, NE orchard,
SW pond, SE silo + meadow, looping dirt path, ~8 hiding crop patches. Worms spawn only on valid
navigation-mesh ground; never in water or solid objects. Farm animals are ambient only.

## 8. Art & audio direction
Bright low-poly, rounded shapes, saturated friendly colours, soft shadows.
Assets: CC0 packs (Kenney, Quaternius, etc.) downloaded by the owner into assets_src/, plus code-made
effects (particles, squash/stretch, UI animation). Audio: CC0 SFX/music, licence list kept in docs/CREDITS.md.

## 9. Technical plan
- Godot 4.x, Mobile renderer, GDScript, landscape, Android, 60 fps target on mid-range phones.
- Structure: scenes/ (farm, chicken, hunter, worm, ui), scripts/, data/ (upgrades, cosmetics, quests as Resources/JSON),
  autoload singletons: GameState, SaveSystem (local JSON), Audio, Quests, Store (IAP wrapper).
- Automated checks: headless script-load test, scene validation, gameplay logic tests.
- IAP via Godot Android billing plugin behind a Store interface (stubbed on desktop).
- Budget: < 150k triangles on screen, simple lighting, few draw calls.

## 10. Milestones
- M0 Setup: repo, project, Android export test (empty scene on your phone).
- M1 Prototype: chicken + touch control + camera + greybox farm, running on phone.
- M2 Core loop: worms, carry/bank, coins, Hunter AI, pause, win/replay.
- M3 Content: real farm map with art, hiding patches, ambient animals, audio.
- M4 Meta: upgrades, collection book, daily quests, save system.
- M5 Polish: animations, juice, UI pass, onboarding, performance.
- M6 Monetization & compliance: IAP, parental gate, privacy policy, store listing.
- M7 Closed beta on real devices, fixes.
- M8 Launch Android; Steam port after.
Roblox: separate Luau project, decide after mobile launch.

## 11. Open questions
- Final name / trademark check ("Chicken Gang" may already be in use).
- Chicken customization depth and number of outfits at launch.
- Steam pricing model.
