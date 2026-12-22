# Team workflow

We are building two sides of one game. **Utkarsh is responsible for how it looks and feels to the player. The backend developer is responsible for the systems that support it.** Neither takes over the other's area.

## Responsibilities

| Utkarsh: UI, graphics, visual direction | Backend developer: server side | Shared |
|---|---|---|
| Visual identity and art direction | Backend architecture and implementation | API contracts and data formats |
| UI/UX, menus, HUD, settings | API development | What belongs in the client or on the server |
| Typography, colour, layout | Database design and management | Integration and testing |
| 3D art, environment, characters | Accounts and authentication, if needed | Technical decisions affecting both |
| Effects, animation, presentation | Cloud saves and progress storage | |
| Player experience and polish | Leaderboards, statistics, achievements (data) | |
| | Server-side validation | |
| | Backend testing, deployment, maintenance | |

**To confirm:** gameplay code (movement, Hunter AI, game rules) was not explicitly assigned. Until we agree otherwise, treat it as Utkarsh's, because it shapes the player's experience.

## Ownership by folder

| Path | Primary owner | The other developer |
|---|---|---|
| `scenes/`, `assets/`, `art_src/` | Utkarsh | Please do not modify |
| `scripts/hunter_marker.gd`, `worm_icon.gd`, `coin_icon.gd`, `barn_yard.gd` | Utkarsh | Please do not modify |
| `scripts/player.gd`, `hunter.gd`, `worm.gd`, `pause_input.gd` | Utkarsh (to confirm) | Discuss first. The backend should not need these |
| `experiments/` | Utkarsh | Discuss first |
| `backend/` or a separate repository (not created yet) | Backend developer | Please do not modify |
| `services/`, the client's network layer (not created yet) | Backend developer | Use it, do not change it |
| Progress store (not created yet) | Shared | Agree on format changes |
| `scripts/main.gd`, `project.godot`, `tools/` | Shared | See below |
| `docs/` | Shared | Update what your change affects |

Ownership means "ask first", not "never touch". It can change as the project grows.

## Shared files
- **`scripts/main.gd`** mixes game rules, world building and UI. Tell the other person before editing it, and keep the change small. Backend work should need only the few signals described in the [handoff](BACKEND_HANDOFF.md#5-integration-boundary).
- **`project.godot`** changes when autoloads or settings are added. Godot may also rewrite it, so check the diff before committing.
- In the pull request, say which shared file changed and why.

## When work crosses the line

**A backend feature needs a screen.** The backend developer writes down what the screen must do, the data it gets, and its states: loading, offline, empty, error. Utkarsh designs and builds it.

**A screen needs backend data.** Utkarsh writes down the fields, types, an example, and what to show offline. The backend developer provides it. Until then, the screen uses example data.

**Use this for either case:**

```text
Feature:
What the player can do:
Data needed (name, type, example):
Actions the player can take:
States: loading / offline / empty / error
Now or later:
```

Backend tasks should not include visual styling, and backend changes should not replace scenes, layouts or assets.

## Working with Git
Suggested, not enforced yet:
1. `main` must always open and run.
2. Work on short branches such as `ui/main-menu` or `backend/run-summary`, then open a pull request into `main`.
3. The other person reviews anything touching a shared file or a contract.
4. Avoid editing the same `.tscn` or `.blend` at the same time; they are hard to merge.
5. Never commit passwords, API keys, `.env` files or Android signing keys. **This repository is public.**
6. Commit the `.import` and `.uid` files Godot creates next to assets and scripts. Do not commit `.godot/`.

## Before merging
- [ ] The project opens without errors and a full run can be won.
- [ ] The relevant [automated tests](ARCHITECTURE.md#tests) pass.
- [ ] UI changes were checked at 1280 x 720 and a wide phone shape such as 1560 x 720.
- [ ] Backend changes have their own tests, and the game still works **with the server switched off**.
- [ ] Contract changes were agreed by both, and older game versions were considered.
- [ ] [Implementation status](IMPLEMENTATION_STATUS.md) and the [progress log](../PROGRESS.md) are updated.
- [ ] New assets are listed in [CREDITS.md](CREDITS.md).
