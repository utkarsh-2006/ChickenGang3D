# Project brief

A two-minute introduction to Chicken Gang 3D.

## What it is
A bright, funny 3D farm game for ages 7 and up. It is planned for Android first and Steam later, free to play, with optional purchases behind a parental gate.

## What the player does
You are a chicken. Hold a finger on the screen (or the mouse button) and the chicken runs toward it. That is the only control.

One run:
1. Start in the yard in front of the barn.
2. Run around the farm and pick up worms.
3. Bring them back to the yard, where each worm becomes a coin.
4. Avoid the Hunter. He patrols, warns you with a "!", then chases. Hide in tall wheat or outlast him.
5. Bank 10 worms to win, then play again.

Getting caught is silly rather than sad: the chicken slides on its bottom and drops its worms, which you can pick up again.

## What makes it interesting
- One-finger control that anyone can pick up.
- A threat that is fair and funny: he always warns you, and never starts a chase from out of sight.
- The hope for something more memorable: a **gang mode**, where animals follow you in a growing line. It exists only as an experiment.

## What it is built with
Godot 4.6.2 and its GDScript language, with models made in Blender. There is no server; everything runs on the player's device.

## What exists
- The complete loop: move, collect, bank, get chased, hide, win, replay.
- A farm with a detailed barn yard, grazing sheep, pond, garden and orchard.
- Basic counters, a pause screen and a win screen.
- Automated tests that play the real game.
- The separate gang experiment.

## What is being worked on
- Art: the Hunter is still a simple placeholder, and parts of the farm do not match the new barn yard yet.
- Deciding whether the gang mode belongs in the game. That needs real children playing it.

## What is left
- Sound and music, menus, settings and a credits screen.
- Reasons to come back: upgrades, a collection book, daily goals, achievements.
- Saving. Today every coin is lost at the end of a run.
- Any online features. None exist; see the [backend handoff](BACKEND_HANDOFF.md).
- A phone version. The game has never run on a phone.

**Known weakness:** a run is short. Test scripts that know where every worm is finish in about 26 seconds, against a goal of 2 to 4 minutes.

## Who does what
Utkarsh owns UI, graphics and visual direction. The backend developer owns everything on the server side. See [team workflow](TEAM_WORKFLOW.md).

Next: [backend handoff](BACKEND_HANDOFF.md) for server work, or [gameplay logic](GAMEPLAY_LOGIC.md) for how the game behaves.
