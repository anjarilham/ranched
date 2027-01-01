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
| Fight rules | `"$G" --headless --path . -s tests/run_battle_tests.gd -- <part>` with part `rules`, `Cragback`, `Embercrest` or `Streamwyrm` | about 5 s each |
| City | `"$G" --path . -s tests/capture_city.gd -- <folder> <part>` with part `day`, `menus`, `night` or `speed` | about 10 s each |
| Arena | `"$G" --path . -s tests/capture_arena.gd -- <folder> <part>` with part `bramble`, `cinder`, `tidecoil`, `ailments`, `flow` or `speed` | 15 to 45 s each |
| Ranch look | `"$G" --path . -- --capture-dir=<folder>` | a few seconds |

- The parts do not depend on each other. Start them in the background together and `wait`. Run `speed` alone, because other windows lower its FPS number.
- The capture commands open a real window, so they do not work with `--headless`.
- **Look at the saved pictures after any visual change.** A passing script does not mean it looks right.
- Search the output for `ERROR` too. Godot prints script and drawing errors and still exits with 0.
- Save pictures outside the repository.

## Where things go

- `sim/`: the rules (`GameState`, `MonsterData`, `WeekResolver`). Plain `RefCounted` classes. No nodes, graphics or input here, ever.
  - `battle.gd`: a live fight, moved on by `step(delta)`. Orders go in through `give_order`, news comes out through `take_events`.
  - `battle_moves.gd`: every move and the fight numbers worth tuning. `battle_fighter.gd`: one creature's state.
  - `battle_ailments.gd`: stun, slow and the rest, with chances, immunities and what each trait does about them.
  - After any change to these, read the win rates the fight tests print. Good coaching must win clearly more than none, and bad coaching clearly less.
  - When a creature loses too often without orders, see which moves it uses and at which distance before changing any power. Stronger moves also help coached fights; better instincts mostly help the others.
- `scripts/main.gd`: connects the rules, the ranch, the HUD and the city. Keep it thin.
- `scripts/ranch_*.gd`: the 3D ranch. Positions are in `ranch_layout.gd`, shapes in `ranch_builder.gd`.
- `scripts/city/`: the 3D city.
  - `city_layout.gd`: where everything stands, and the list of places. Start here to move or add something.
  - `city_kit.gd`: how each building is made. Extends `RanchBuilder` to reuse its tools.
  - `city_world.gd`: puts the city together, and owns its camera, people, smoke and light.
  - `city_screen.gd`: signs, menus, input and the trip from the ranch. The only city file that reads `GameState`.
- `scripts/arena/`: shows a live `Battle` and passes on the player's orders. It never changes health, energy or distance itself.
  - `arena_screen.gd`: turns events into poses, camera shots and words, and holds the boards and keys.
  - `arena_camera.gd`: one entry per camera shot. Fights open on `ring`, then `swoop` to the side. The camera must never stand still, follows the pair round the ring, and keeps your creature on the left.
  - `arena_fighter.gd`: poses. `rival_rig.gd`: what the Cup rivals look like.
  - `arena_world.gd`: the building, crowd, light, shots, dust and sparks. Extends `CityKit`.
- `scripts/ui_skin.gd`: the carved-wood look. Use it for every menu instead of new styles.

The view may read the game state, but it changes it only through `GameState` methods. The city sends signals and `main.gd` makes the change.

## How the 3D look is made

There are no model files. Everything is built in code at start-up:

- Add shapes to a `MeshBatch` (`_box`, `_beam`, `_post`, `_rock`, `_batch.cylinder`). It merges them into one mesh per surface kind, which keeps drawing cheap. Do not add a `MeshInstance3D` for each small part.
- The surface kinds are in `RanchMaterials.PATTERNS`: `plain`, `wood`, `planks`, `shingle`, `stone`, `straw`, `leaves`, `glow`, and `flat` (no ink line). Ink outlines come with the kind.
- Use `_scatter` (a MultiMesh) for many copies: trees, grass, crowds.
- Layout positions are pixels in the opening view. `RanchLayout.at()` and `CityLayout.at()` turn them into world positions, so you can read a position off a screenshot of that view.
- Use a seeded random generator, so the scene is the same on every run.

### Adding a fight move
1. Add it to its species in `BattleMoves.SETS`. Keep the signature move last. A set may leave a distance empty: that is what makes a creature a close or far fighter.
2. Pick a `look` that exists, or add one: shots are drawn in `ArenaWorld.make_shot`, other moves in `ArenaScreen._show_fighter`.

### Adding an ailment
1. Add it to `BattleAilments.ALL`, and give creatures or traits that resist it in `IMMUNE` or `SHAKES_OFF`.
2. Make it do something in `battle.gd` (search for `ailment ==`), and add `"ailment": "<id>"` to the moves that cause it.
3. Draw it: an icon in `UiSkin.icon` and the effect in `ArenaWorld.make_ailment`, both under the same id. Movement goes in `ArenaFighter.step`.
4. Keep them rare. The player finds frequent ailments annoying, and the fight tests fail when there are too many.

### Adding a city place
1. Add it to `CityLayout.PLACES`.
2. Add a function with the same name as its id to `city_kit.gd`. Build it with its front at z = 0 and its body towards negative z.
3. If it is open, add a `_fill_<id>` menu in `city_screen.gd` and call it from `_build_menu`.

## Known traps

- Never use a dictionary that changes as a key in another dictionary: the lookup fails once it has changed. Give it an id.
- `GameState.run_practice_spar` is the old one-roll fight. The balance tests still use it; the game plays `start_practice_battle`.
- `ranch_ground.gdshader` holds at most 64 stream points, 48 stretches of road and 16 bare patches. Anything past that is not drawn.
- The ranch and the city share shaders. Give a new setting a default that leaves the other scene unchanged.
- In the city, `_unhandled_key_input` keeps every key, so ranch shortcuts do not fire there. Keep it that way.
- The city is rebuilt when a Cup week starts or ends (`night`). That takes about half a second and is hidden by the trip screen.
- Commit the `.uid` file next to each new script or shader. If it is missing, other machines create their own and `git pull` stops.
- `ui/fonts/*.import` may show as changed when only its line endings differ. Leave it out of commits.

## What the player has asked for

Keep to these unless they say otherwise. The reasons and details are in `docs/design.md`.

- Everything outside menus is 3D and cel-shaded, in the ranch's style.
- Fights are filmed from above and from the side, never from a coach's seat, and the camera always moves.
- Creatures wander freely in a fight. Distance and energy decide which moves they can use, so "get closer" and "take space" must matter.
- Creatures start with 4 moves, and need not have one for every distance.
- Creatures with low Wits pick their own moves. Only sharp ones can be told which move to use.
- Ailments are rare, and a creature's traits matter.
- Fine balancing waits until the monster roster is final. Until then, only fix what is broken, and do not tune win rates between creatures. Known and left for later: coaching does not help Bramble against Grit.

## Working quickly

- Settle the numbers headlessly first. The fight tests play hundreds of fights in seconds; filming one takes most of a minute. Film only when the rules are right.
- Put the saved pictures together in one contact sheet and look at that, then open one or two at full size.
- To see something rare, set it up in the capture script, as the `ailments` part does, instead of waiting for it to happen.
- When you add a feature, add its check, its line in the tables above and any trap you fell into here.

## Working alongside other agents

- Run `git worktree list` and `git status` first. Another agent may be working in a sibling folder on its own branch.
- Do not switch branches in a folder someone else is using. Make your own worktree.
- Keep rule changes (`sim/`) and visual changes (`scripts/`, `shaders/`) in separate branches where you can, so they merge cleanly.
- Commit or push only when the user asks.
