# Art pipeline

Blender sources and build scripts. Godot ignores this folder (`.gdignore`); the game uses only the exported files in `assets/models/`.

1. Edit or add a build script (`characters/build_sheep.py`, `buildings/build_barn.py`, `buildings/build_yard.py`). Shared helpers are in `_lib/common.py`.
2. Rebuild from the project folder: `python art_src/build.py sheep barn yard`. Each writes a `.blend` here and `.glb` files to `assets/models/`. Logs: `.tmp/build_<name>.log`.
3. Open Godot once so it imports the result, then judge it from the game camera, not close up.

- **Hand edits to a `.blend` are overwritten by the next rebuild.** Once a model is edited by hand, stop rebuilding it and export the GLB from Blender.
- `make_yard_scene.py` wrote the first `scenes/barn_yard.tscn`. Edit that scene in Godot from now on; `--force` overwrites it.
- Blender is the Microsoft Store edition, started through `blender-launcher.exe`, which prints nothing; hence the log files. Set the `BLENDER` environment variable to use another copy.
- Names: `SK_` has a skeleton, `SM_` does not. 1 unit = 1 m, the origin is on the ground, characters face +Z in Godot.
- Colour and soft shading are stored in vertex colours, so there are no textures.
- Current size: sheep 5,272 triangles, barn 9,878, coop 2,825, small props 33 to 1,100.
- Compare with the Godot-only sheep: `tools/compare_sheep.gd`.
