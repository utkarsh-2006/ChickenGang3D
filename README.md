# Chicken Gang 3D

A cheerful 3D farm game for ages 7 and up. You are a chicken: collect worms, carry them home to the barn yard, and dodge a clumsy Hunter.

![The barn yard in the running game](docs/audit/slice_yard.jpg)

## The game
- **Collect** worms scattered around the farm.
- **Bank** them by running back to the barn yard. Each worm becomes one coin. Bank 10 to win the run.
- **Dodge** the Hunter. If he catches you, you drop the worms you are carrying. Banked coins are safe, and there is no game over.
- **Hide** in the tall wheat, where he cannot see or follow you.

## Status
Playable desktop prototype. It has no sound, saving, accounts or online features yet, and has never been run on a phone.
Automated tests pass; no person has formally playtested it. Details: [implementation status](docs/IMPLEMENTATION_STATUS.md).

## Technology
- [Godot 4.6.2](https://godotengine.org/download/archive/4.6.2-stable/) (standard edition), GDScript, Mobile renderer
- Blender 5.2 LTS for models. Only needed to change models, not to run the game.
- Target: Android first (landscape), Steam later

## Run it
1. Install Godot 4.6.2 and clone this repository.
2. In Godot's project list choose **Import** and select `project.godot`. The first opening takes a little longer while assets are imported.
3. Press **F5**.

To try the experimental gang mode, open `experiments/gang/gang.tscn` and press **F6**.

| Control | Action |
|---|---|
| Hold the left mouse button, or a finger | The chicken runs toward it |
| Esc, the Android back button, or the yellow button | Pause. Esc and back also resume |

## Documentation

| Read | For |
|---|---|
| [Project brief](docs/PROJECT_BRIEF.md) | The project in two minutes. **Start here.** |
| [Team workflow](docs/TEAM_WORKFLOW.md) | Who owns what, and how we work together |
| [Backend handoff](docs/BACKEND_HANDOFF.md) | What the backend may need to do and where it connects |
| [Gameplay logic](docs/GAMEPLAY_LOGIC.md) | How each system behaves |
| [Architecture](docs/ARCHITECTURE.md) | Which file does what, and where to add things |
| [Implementation status](docs/IMPLEMENTATION_STATUS.md) | What is finished and what is pending |
| [Game design](docs/GDD_v2.md), [roadmap](docs/ROADMAP.md) | Where the game is heading |
| [Project context](PROJECT_CONTEXT.md), [progress log](PROGRESS.md) | Background, decisions and history |
| [Art pipeline](art_src/README.md), [assets to do](docs/ASSETS_TODO.md) | Making and adding models |

## Credits and licences
Third-party assets are listed in [CREDITS.md](docs/CREDITS.md). The chicken model is by Chickensoft, created by Thibaud Goiffon, under CC BY 4.0, so its credit must be kept.
No licence has been chosen for this project's own code and art yet.
