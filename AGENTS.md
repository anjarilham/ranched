# Working on Ranched

A monster-raising game in Godot 4.8, GDScript only. This file is for coding agents: how to check work quickly, where things go, and what has gone wrong before. The game design is in `docs/design.md`, the controls are in `README.md`.

## Check your work

Godot is often not on `PATH`. On Windows with a winget install (Git Bash):

```bash
G=$(ls "$LOCALAPPDATA"/Microsoft/WinGet/Packages/GodotEngine*/*console.exe)
```

**After adding a script with a `class_name`, or a font or image, import first.** Otherwise Godot reports that the class does not exist.

```bash
"$G" --headless --import --path .
```

| What you changed | Run | Takes |
|---|---|---|
| `sim/` | `"$G" --headless --path . -s tests/run_sim_tests.gd` and `tests/run_long_tests.gd` | under 1 s each |
| City | `"$G" --path . -s tests/capture_city.gd -- <folder> <part>` with part `day`, `menus`, `night` or `speed` | about 10 s each |
| Arena | `"$G" --path . -s tests/capture_arena.gd -- <folder> <part>` with part `clean`, `post`, `stare`, `sniff`, `flow` or `speed` | about 40 s each |
| Ranch look | `"$G" --path . -- --capture-dir=<folder>` | a few seconds |

- The parts do not depend on each other. Start them in the background together and `wait`. Run `speed` alone, because other windows lower its FPS number.
- The capture commands open a real window, so they do not work with `--headless`.
- **Look at the saved pictures after any visual change.** A passing script does not mean it looks right.
- Search the output for `ERROR` too. Godot prints script and drawing errors and still exits with 0.
- Save pictures outside the repository.

## Where things go

- `sim/`: the rules (`GameState`, `MonsterData`, `WeekResolver`). Plain `RefCounted` classes. No nodes, graphics or input here, ever.
- `scripts/main.gd`: connects the rules, the ranch, the HUD and the city. Keep it thin.
- `scripts/ranch_*.gd`: the 3D ranch. Positions are in `ranch_layout.gd`, shapes in `ranch_builder.gd`.
- `scripts/city/`: the 3D city.
  - `city_layout.gd`: where everything stands, and the list of places. Start here to move or add something.
  - `city_kit.gd`: how each building is made. Extends `RanchBuilder` to reuse its tools.
  - `city_world.gd`: puts the city together, and owns its camera, people, smoke and light.
  - `city_screen.gd`: signs, menus, input and the trip from the ranch. The only city file that reads `GameState`.
- `scripts/arena/`: the practice fight, acted out after the rules have decided it. It never changes the result.
  - `arena_screen.gd`: the order of events, the boards and the keys. `_fight` is the whole script of a fight.
  - `arena_camera.gd`: one entry per camera shot. Fights open on `ring`, then `swoop` to the side. The camera must never stand still, and keeps to the near side so your creature stays on the left.
  - `arena_fighter.gd`: poses. `rival_rig.gd`: what the Cup rivals look like.
  - `arena_world.gd`: the building, crowd, light, dust and sparks. Extends `CityKit`.
- `scripts/ui_skin.gd`: the carved-wood look. Use it for every menu instead of new styles.

The view may read the game state, but it changes it only through `GameState` methods. The city sends signals and `main.gd` makes the change.

## How the 3D look is made

There are no model files. Everything is built in code at start-up:

- Add shapes to a `MeshBatch` (`_box`, `_beam`, `_post`, `_rock`, `_batch.cylinder`). It merges them into one mesh per surface kind, which keeps drawing cheap. Do not add a `MeshInstance3D` for each small part.
- The surface kinds are in `RanchMaterials.PATTERNS`: `plain`, `wood`, `planks`, `shingle`, `stone`, `straw`, `leaves`, `glow`, and `flat` (no ink line). Ink outlines come with the kind.
- Use `_scatter` (a MultiMesh) for many copies: trees, grass, crowds.
- Layout positions are pixels in the opening view. `RanchLayout.at()` and `CityLayout.at()` turn them into world positions, so you can read a position off a screenshot of that view.
- Use a seeded random generator, so the scene is the same on every run.

### Adding a city place
1. Add it to `CityLayout.PLACES`.
2. Add a function with the same name as its id to `city_kit.gd`. Build it with its front at z = 0 and its body towards negative z.
3. If it is open, add a `_fill_<id>` menu in `city_screen.gd` and call it from `_build_menu`.

## Known traps

- `ranch_ground.gdshader` holds at most 64 stream points, 48 stretches of road and 16 bare patches. Anything past that is not drawn.
- The ranch and the city share shaders. Give a new setting a default that leaves the other scene unchanged.
- In the city, `_unhandled_key_input` keeps every key, so ranch shortcuts do not fire there. Keep it that way.
- The city is rebuilt when a Cup week starts or ends (`night`). That takes about half a second and is hidden by the trip screen.
- Commit the `.uid` file next to each new script or shader. If it is missing, other machines create their own and `git pull` stops.
- `ui/fonts/*.import` may show as changed when only its line endings differ. Leave it out of commits.

## Working alongside other agents

- Run `git worktree list` and `git status` first. Another agent may be working in a sibling folder on its own branch.
- Do not switch branches in a folder someone else is using. Make your own worktree.
- Keep rule changes (`sim/`) and visual changes (`scripts/`, `shaders/`) in separate branches where you can, so they merge cleanly.
- Commit or push only when the user asks.
