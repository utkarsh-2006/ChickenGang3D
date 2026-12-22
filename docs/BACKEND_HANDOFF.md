# Backend handoff

For the developer building the server side.

- **You own** the backend: architecture, API, database, accounts, cloud saves, leaderboards, validation, deployment.
- **Utkarsh owns** UI/UX, graphics and visual direction, including any screen a backend feature needs.
- We agree together on data contracts and on what belongs in the client or on the server. Details: [team workflow](TEAM_WORKFLOW.md).

**Labels:** *Exists* means it is in the code today. *Proposed* means an idea for us to agree on. **Everything from section 2 onward is proposed unless it says otherwise.**

## 1. What exists today
- The game is **entirely local**. It has no network requests, API, database, accounts, analytics or server integration.
- **Nothing is saved**, not even on the device. There is no save file, settings file or autoload.
- The client expects nothing from a server and starts straight into a run.

| Data held during a run | Where | Lost when |
|---|---|---|
| Worms carried | `carried` in `scripts/main.gd` | Caught, or the run ends |
| Coins banked (0 to 10) | `banked` in `scripts/main.gd` | Play again, or closing the game |
| Hunter state, positions | `scripts/hunter.gd`, scene nodes | Same |

**Not recorded at all:** run time, number of catches, worms lost, runs played, best results. The client must start counting these before any statistic or leaderboard is possible.

## 2. Possible backend features
None is needed for the game to work today. "Needs first" lists missing **client** work.

### Cloud save and progression
1. **Why:** keep progress when a device is lost or changed.
2. **Client sends:** player ID, save version, and progress such as coins, upgrades and unlocks.
3. **Server returns:** the latest save, or a conflict to resolve.
4. **Connects to:** a future local save. Nothing to connect to yet.
5. **When:** later. **Needs first:** a coin economy and local saving.

### Player identity
1. **Why:** cloud saves and leaderboards must know whose data is whose.
2. **Client sends:** a randomly generated ID, or a platform sign-in token if we choose one.
3. **Server returns:** a session token.
4. **Connects to:** nothing today. There is no login screen.
5. **When:** together with the first feature that needs it. Prefer anonymous IDs; see section 6.

### Player statistics
1. **Why:** balancing the game, and showing players their totals.
2. **Client sends:** one summary per finished run.
3. **Server returns:** confirmation, and totals if we show them.
4. **Connects to:** the end of a run, `_show_win()`.
5. **When:** can wait, but it is the **smallest useful first slice**. **Needs first:** run time and catch counts.

### Leaderboards
1. **Why:** the design mentions a Time Trial mode, where comparing times makes sense.
2. **Client sends:** a run summary and the game version.
3. **Server returns:** ranked entries and the player's own rank.
4. **Connects to:** a Time Trial mode that does not exist.
5. **When:** later. Worms are placed randomly, so times are not comparable until everyone plays the same layout.

### Unlocks and achievements
1. **Why:** the design plans about 30 achievements, a collection book and daily goals.
2. **Client sends:** unlocked item or achievement IDs and when they were earned.
3. **Server returns:** the merged list.
4. **Connects to:** none of these systems exist yet.
5. **When:** later. They should work locally first and travel with the cloud save. Google Play and Steam also offer achievements, which may be enough.

### Game configuration
1. **Why:** adjust balance values or daily goals without an app update.
2. **Client sends:** its game version.
3. **Server returns:** a small versioned set of values.
4. **Connects to:** constants such as `WORM_TARGET` and `CHASE_SPEED`, which are fixed in code today.
5. **When:** later. It must fall back to built-in values and never change a run in progress.

### Purchase verification
1. **Why:** the design includes optional purchases. Checking receipts on a server resists fraud and helps restore purchases.
2. **Client sends:** the store's purchase token.
3. **Server returns:** which items the player owns.
4. **Connects to:** a store that does not exist yet.
5. **When:** before real purchases go live, not before.

**Not justified by the current design:** multiplayer, chat, friends, or running gameplay on the server.

## 3. What stays where

| Stays in the game, works offline | Belongs on the server |
|---|---|
| Movement, camera, collision, Hunter AI, worm placement | Storing and syncing progress |
| Winning, being caught, banking | Rankings |
| Rendering, audio, UI | Plausibility checks on submitted results |
| Settings such as volume | Purchase verification |
| A full local copy of progress | Published configuration |

Because runs happen on the device, a modified game can send false results. The server can reject impossible ones (wrong totals, impossible times) but cannot prove a run was honest. That is acceptable for a casual game; prizes or competition would need a rethink.

## 4. Client events
All of these happen inside `scripts/main.gd`. **Only `caught` and `collected` are signals today.**

| Event | Happens in | Useful to the backend? |
|---|---|---|
| Run started | `_ready()` | Only to time the run locally |
| Worm collected | `_on_worm_collected()` | No, count locally |
| Worms banked | `_bank()` | No, count locally |
| Chicken caught | `_on_player_caught()` | No, count locally |
| **Run won** | `_show_win()` | **Yes: send one summary** |
| Play again | `_play_again()` | No |
| Run abandoned | Nothing detects this | Only if we want that statistic |

**Never send** positions, finger input, frame-by-frame data, Hunter states, or personal information. Send a summary per run, not a stream.

## 5. Integration boundary
**The boundary is a local progress store.** Gameplay writes to it, the UI reads from it, and only the backend layer talks to the network.

```mermaid
flowchart LR
    G["Gameplay<br/>main.gd (exists)"] -- "run finished" --> S["Progress store<br/>saved on device (proposed)"]
    S -- "data changed" --> U["UI screens<br/>(Utkarsh)"]
    S <-- "queue and sync" --> B["Backend service<br/>in the client (proposed)"]
    B <-- "HTTPS, JSON" --> A["Server<br/>(backend developer)"]
```

- **Gameplay** never calls the network. It needs one small addition: signals such as "run started" and "run finished", agreed once in `main.gd`.
- **Progress store:** an autoload holding progress and saving it on the device. The [game design](GDD_v2.md) already plans `GameState` and `SaveSystem` autoloads for this.
- **Backend service:** one autoload that owns every request. Suggested folder: `services/`. Swapping servers, or having none, must not affect anything else.
- **UI** shows what the store holds and never waits for a request.

Rules for the communication layer:
1. **Offline first.** Every feature copes with no connection, a slow one, or a server error.
2. **Safe to repeat.** Each run summary carries its own unique ID, so sending it twice counts once.
3. **Versioned.** Requests carry a data version and game version. Older installed games will exist.
4. **Clear results.** The service reports success, offline, rejected or conflict. The UI decides how to show it.
5. **No secrets in the client.** Anything shipped in the game can be read by players.

You can build and test the server against agreed example JSON, and a small fake client, without opening Godot.

**Godot details that will catch you out**
- Play again reloads the scene, so a request node inside it would be destroyed mid-request. Use an autoload.
- The win screen pauses the game. The service needs `PROCESS_MODE_ALWAYS`, or requests will stall at exactly the moment a run ends.
- The Android export will need the Internet permission. No export setup exists yet.

## 6. Children's privacy comes first
The audience is ages 7 and up and the design forbids advertising IDs and personal data. Laws such as COPPA and GDPR, and Google's Families policy, may apply. **We need to check the current rules before collecting anything.** Until then:
- Prefer an anonymous random ID to names, emails or passwords.
- No free-text names on leaderboards; pick from generated ones.
- Collect only what a feature needs, and plan how data is deleted on request.

## 7. Draft data models
Starting points for discussion, not a database schema.

| Model | Likely contents | Available in the client today? |
|---|---|---|
| Player | Anonymous ID, created date | No |
| Run summary | Run ID, game version, mode, duration, coins, times caught | Only coins |
| Progress | Save version, coins, upgrades, unlocked items, last updated | No |
| Achievement | Achievement ID, date earned | No |
| Leaderboard entry | Player ID, display name, board, result, run ID | No |
| Configuration | Version, named values | Values exist as constants |
| Ownership | Player ID, item ID, store, verified date | No |

## 8. Decisions we need to make

| # | Decision | Suggestion |
|---|---|---|
| 1 | Does the first release need a backend at all? | Perhaps not. Local saving comes first either way |
| 2 | Which feature is first? | Run statistics, then cloud save |
| 3 | Anonymous ID, platform sign-in, or accounts? | Anonymous, with platform sign-in later |
| 4 | Who builds the local progress store? | Backend developer, to a format we agree together |
| 5 | How are save conflicts resolved? | Decide before cloud save starts. Never silently lose progress |
| 6 | Language, database, hosting and budget? | Backend developer proposes, both agree |
| 7 | Same repository or a separate one? | Same, in `backend/` with a `.gdignore` file so Godot skips it |
| 8 | Which privacy rules apply, and in which countries do we launch? | Settle before any data is collected |
| 9 | Will gang mode join the game? | Do not design data around it until playtests decide |
| 10 | Does Steam share progress with Android? | Affects identity, so decide with number 3 |

## 9. Good first steps
1. Run the game, then read [architecture](ARCHITECTURE.md).
2. Settle decisions 1 to 4 together.
3. Agree on the run summary as example JSON.
4. Build and test the server side against it. Connect the game last.
