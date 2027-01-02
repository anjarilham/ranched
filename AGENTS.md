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
| Saving | `"$G" --headless --path . -s tests/run_save_tests.gd`, and `"$G" --path . -s tests/capture_save.gd -- <folder>` for the title | 1 s and 15 s |
| Old age | `"$G" --path . -s tests/capture_farewell.gd -- <folder>` (the rules are in the sim tests) | about 25 s |
| Fight rules | `"$G" --headless --path . -s tests/run_battle_tests.gd -- <part>` with part `rules` or a species, such as `Cragback` or `"Juggler Octopus"` | about 5 s each |
| City | `"$G" --path . -s tests/capture_city.gd -- <folder> <part>` with part `day`, `menus`, `lab` (buying creatures, and six on the ranch), `waking` (creatures from files, about 35 s), `combining`, `combining_six` (on a full ranch), `night` or `speed` | about 10 s each |
| Arena | `"$G" --path . -s tests/capture_arena.gd -- <folder> <part>` with part `bramble`, `cinder`, `tidecoil`, `juggler_octopus`, `cottage_crab`, `grumble_cloud`, `dough_pup`, `little_raptor`, `barn_chick`, `pond_frog`, `boxing_hare`, `blossom_tree`, `story_book`, `tea_pot`, `treasure_chest`, `grandfather_clock`, `fuse_ferret`, `reef_hood`, `tub_noodle`, `moves` (every move of each creature, or only of those named after it; split them over windows), `learned` (the move that comes with each part, or only of the givers named), `ailments`, `flow` or `speed`; a week after a creature picks the rival: 5 for Grit, 9 for Craglord | 15 to 45 s each |
| Creature shapes | `"$G" --headless --path . -s tools/bake_creatures.gd` after changing a sculpted one, then `"$G" --path . -s tests/capture_creatures.gd -- <folder>` | about 10 s each |
| Faces | `"$G" --path . -s tests/capture_faces.gd -- <folder> [creature ...]` | about 3 s each |
| Combined creatures | `"$G" --path . -s tests/capture_mixes.gd -- <folder> <part>` with part `sheet` (every pair) or `poses`, and bodies after it to do only those: two or three in each window | 30 s for three bodies |
| Ranch look | `"$G" --path . -- --capture-dir=<folder>` | a few seconds |

- The parts do not depend on each other. Start them in the background together and `wait`. Run `speed` alone, because other windows lower its FPS number. Open at most five windows at once: filmed fights depend on frame timing, and under heavy load one can end too soon for the "they roam" check.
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
- `sim/lab.gd`: the species the Lab sells, the price, and the names and natures it gives. `GameState.buy_creature` does it.
- `sim/waking.gd`: waking a creature from a file. `read` makes a fingerprint, `sleeper` turns it into a creature, `GameState.wake_creature` lets it move in. Ask every new question about a file through `pick` with its own word, so that the other answers stay the same. Never save or send anything of a file but the fingerprint.
- `sim/combining.gd`: two creatures become one. `child` decides everything and is also the preview, so it must not use chance. `GameState.combine` makes the change.
- `sim/save_file.gd`: saving and loading. **Anything new in `GameState` must be added to `pack` and `unpack`, and anything new in `MonsterData` to `to_dict` and `create`.** The save tests fail for what was forgotten. Old saves must stay readable: give new values a default, and raise `VERSION` only when that is not enough.
- `sim/retirement.gd`: who may retire, and the gift it leaves. `GameState.retire` makes the change; the gift waits in `gifts` for the next newcomer. A story scene for a retirement belongs there too.
- `scripts/farewell_screen.gd`: the goodbye on the ranch.
- `scripts/title_screen.gd`: the title and its menu.
- `scripts/main.gd`: connects the rules, the ranch, the HUD and the city. Keep it thin.
- `scripts/ranch_*.gd`: the 3D ranch. Positions are in `ranch_layout.gd`, shapes in `ranch_builder.gd`.
- `scripts/creature_rig.gd`: a creature's body and how it walks and rests. `scripts/creatures/`: what the creatures look like, one file each. `CreatureRig.SCULPTED` lists the detailed ones. The Lantern fox, the Drum hopper and the slim four-legged group in `light_beast.gd` are only shown in the capture scripts so far: they have no species, moves or place on the ranch yet.
- `scripts/creature_face.gd`: every feeling a face can show, for all creatures. On the ranch `MonsterData.mood()` picks it, in a fight `ArenaFighter.feeling()` does. Add a feeling to `FEELINGS` there.
- `scripts/city/`: the 3D city.
  - `city_layout.gd`: where everything stands, and the list of places. Start here to move or add something.
  - `city_kit.gd`: how each building is made. Extends `RanchBuilder` to reuse its tools.
  - `city_world.gd`: puts the city together, and owns its camera, people, smoke and light.
  - `city_screen.gd`: signs, menus, input and the trip from the ranch. The only city file that reads `GameState`.
  - `lab_room_screen.gd`: what the back rooms of the Lab share: the board with words and buttons, and Enter and Esc.
  - `combining_screen.gd` and `combining_room.gd`: where two become one. The room is the waking room with two stands.
  - `waking_screen.gd` and `waking_room.gd`: the Lab's back room, where files are woken. Files dropped on the window arrive in `main.gd`.
- `scripts/arena/`: shows a live `Battle` and passes on the player's orders. It never changes health, energy or distance itself.
  - `arena_screen.gd`: turns events into poses, camera shots and words, and holds the boards and keys.
  - `arena_camera.gd`: one entry per camera shot. Fights open on `ring`, then `swoop` to the side. The camera must never stand still, follows the pair round the ring, and keeps your creature on the left.
  - `arena_fighter.gd`: poses. `rival_rig.gd`: what the Cup rivals look like.
  - `arena_world.gd`: the building, crowd, light, shots, dust and sparks. Extends `CityKit`.
- `scripts/ui_skin.gd`: the carved-wood look. Use it for every menu instead of new styles.

The view may read the game state, but it changes it only through `GameState` methods. The city sends signals and `main.gd` makes the change.

## How the 3D look is made

There are no hand-made model files. Scenery and simple creatures are built in code at start-up. Detailed creatures are also code, but are baked ahead into `models/creatures/`, because sculpting takes seconds:

- Add shapes to a `MeshBatch` (`_box`, `_beam`, `_post`, `_rock`, `_batch.cylinder`). It merges them into one mesh per surface kind, which keeps drawing cheap. Do not add a `MeshInstance3D` for each small part.
- The surface kinds are in `RanchMaterials.PATTERNS`: `plain`, `wood`, `planks`, `shingle`, `stone`, `straw`, `leaves`, `glow`, and `flat` (no ink line). Ink outlines come with the kind.
- Use `_scatter` (a MultiMesh) for many copies: trees, grass, crowds.
- Layout positions are pixels in the opening view. `RanchLayout.at()` and `CityLayout.at()` turn them into world positions, so you can read a position off a screenshot of that view.
- Use a seeded random generator, so the scene is the same on every run.

### Sculpting a detailed creature
Bramble is the example. The look to aim for is an inked comic: painted colour, black in the folds, tapering pen strokes, hatched shadow edges.
1. Write `scripts/creatures/<name>_shape.gd` like `bramble_shape.gd`: `bones()`, then `sculpt()` with soft shapes (`limb`, `ball`, `box`, and `cut` for mouths and sockets) and hard bits (`spike`, `plate_on`, `orb`). `plate_on` and `spike_on` find the skin themselves, so add them after the soft shapes.
2. Keep the bone names `head`, `jaw`, `lid_l`, `lid_r`, `tail`, `tail_tip`, `leg_fl` and `shin_fl` (and `fr`, `bl`, `br`): `sculpted_body.gd` moves them. `low_`, `eye_`, `pupil_`, `brow_` and `lip_` bones (each `l` and `r`) are optional and give it more expression. For arms instead of front legs, set `has_arms` in `creature_rig.gd`: the elbows then fold forward and attacks raise both fists. A creature without four limbs has a `PLAN` instead: see "A creature that can be combined".
3. A small `k` leaves a crease where two shapes meet, and creases fill with ink. A small `soft` stops a bone from pulling its neighbours: use it for the head and jaw. Set `fur = 1.0` on furry shapes, or they get pebbled skin.
4. Add it to `SHAPES` in `tools/bake_creatures.gd` and `SCULPTED` in `creature_rig.gd`, and bake with `-- <name>`. For a jumper set `hops` there; `CreatureFace.nature` gives a creature its own resting face. `ear_l`, `ear_r` and `lantern` bones swing by themselves. Never edit the `.res` file; commit it with the shape.
5. The ink, hatching and wear are in `shaders/beast.gdshader` and are the same for every creature.

### A creature that can be combined
Two creatures make a new one: the body of the first in the colours of the second, carrying the second's signature part. `CreatureRig.mixed_with`, set before `setup`, shows one. `cottage_crab_shape.gd` is the example. Build every new creature this way; the fox and the hopper still have to be converted. `bramble_shape.gd` shows it for a creature on four ordinary legs: its `PLAN` only says where a part is worn.
1. `PALETTE`: its main, second and accent colour. Call `c.paint_as(1)`, `(2)` or `(3)` before the shapes in those colours and `(0)` before what never changes: eyes, mouth, teeth. Lighter and darker shades of them are carried over too.
2. `GIFT`, `gift_bones()` and `gift()`: the part it is known for, made around its own origin with its floor at y = 0. `worn` sits on the body, `above` floats over it, `juggled` flies between the hands. In a gift, `puff_` bones rise, `moon_` and `fish_` bones circle (fish look where they swim) and `spark` flashes. The plain creature wears its own part the same way, unless its plan says `bare`.
3. `PLAN`: how it moves and where a part is worn (`top`: bone, place, size, tilt). The keys and the bone names that move by themselves (`foot_`, `arm_`, `hand_`, `nip_`, `dangle_`, `drop_`) are listed at the top of `sculpted_body.gd`. Every body needs `hand_l` and `hand_r`, or it cannot juggle.
   It may be worn on the back instead of the head: give `top` the bone `body`, as the Fuse ferret does.
4. `clean` in the plan is the bright paint without wear and cracks, for cheerful creatures. Without it, a creature is inked like Bramble. The part takes the style of its wearer.
5. Cheerful creatures use `drawn_face.gd`: dots for eyes and a mouth that bends and opens. Give the places of eye, brow, mouth and chin on the skin in `bones()`, and the same x and y in `sculpt()`.
6. Look at the whole `sheet`: a part must sit well on every other body.

### A basic creature
Plain on purpose: one clear outline, two or three colours, no props. The Dough pup, Little raptor, Barn chick and Pond frog are the examples. Things can be creatures too: the Blossom tree, the Story book, the Tea pot, the Treasure chest and the Grandfather clock.
1. Leave out `GIFT`, `gift_bones()` and `gift()`, and give it `""` in `SpeciesCatalog.PARTS`. It still needs `PALETTE`, `PLAN` with a `top`, and a move in `BattleMoves.PART_MOVES`.
2. When combined it gives its colours and that move, and the body it is combined with keeps its own part.
3. For a beak or a real jaw, leave the mouth out of `DrawnFace.add_bones` and make a `jaw` bone.
4. Keep `clean` on. Ink cracks and hatching make a plain creature busy.
5. In a fight the camera sees the creature's -x side. Put there what it is known by: the book shows its pages, not its spine.
6. Keep a face out of the shadow of what hangs over it, and on a colour light enough for its eyes to show.
7. `boxes` in the plan makes arms of two parts, with the fists up, that punch in turn. `hood_l` and `hood_r` are fins that fold back at rest. A `hatch` bone is a lid that opens upwards with the `jaw`, and a `pendulum` swings.
8. To part two halves that open, `cut` a gap of at least 4 cm right through: with a thinner one, skin stretches across the opening.

### How big a creature is
`CreatureRig.SIZES` has one number for each body, 1 being as wide as the fight rules think everybody is. `MonsterData.stature` adds up to 8% either way. Both are only looks: reach, speed and stats never depend on them.
- Sculpt every creature at the same size, about 2 m tall, and give it its size there. The close-up scripts set `scale` to `CreatureRig.GROWN` to look at all of them equally large; `capture_creatures.gd` saves the real ones as `sizes`.
- Show a creature with `rig.look_like(monster)` before `setup`. To ask how big it stands, use `rig.size()`, and multiply every height or width you place beside it.
- In the ring `ArenaScreen._spot` moves the small in and the big back, so that they touch. Use it, not `_ground`, for anything drawn at a fighter.
- The rivals' sizes are in `RivalRig.LOOKS`. Craglord stays the biggest.

### Adding a creature's simple shape
1. Find its body plan: heavy four-legged, light four-legged, two-legged runner, serpent, winged or low crawler. Creatures with the same plan share a file and its legs.
2. Build it facing +z from `_part`, `_sphere`, `_box` and `_cyl`. Fill in `head_node`, `tail_node` and `legs`: the walk and the fight poses move those. Hang legs from the hip, with opposite corners on the same beat.
3. Start material keys with its name, such as `fox_dusk`. `mats.cel` returns the old colour when a key is used twice.
4. Look at it from the side: it must be recognisable by its outline alone.

### Making a creature playable
Its species names its body in `CreatureRig` (`"body"` in `SpeciesCatalog`), which is also the name of its icon.
1. Rules: stats and trait in `SpeciesCatalog.SPECIES`, 4 moves and a `FAVOURITE_BAND` in `battle_moves.gd`, what its trait resists in `battle_ailments.gd`, and an entry in `Lab.STOCK` with a note and at least six names.
2. View: an icon in `UiSkin.icon` and a size in `CreatureRig.SIZES`. Optional: `TRAILS` in `arena_screen.gd`, and a place in `CityLayout.LAB_YARD`. Places on the ranch are not tied to species: whoever comes takes the first free one of `PLACES` in `main.gd`.
3. Checks: add the species to `_species` in `run_battle_tests.gd` and a part to `capture_arena.gd`.
4. Most of a fight is spent at mid range. A creature with nothing there, or a slow one whose signature move only works close, loses however well it is coached.
5. The menu bar on the ranch is full with six names. A seventh needs another layout, a place in `PLACES`, and a higher `Lab.MAX_CREATURES`.

### Adding a fight move
1. Add it to its species in `BattleMoves.SETS`. Keep the signature move last. A set may leave a distance empty: that is what makes a creature a close or far fighter.
   Name it after what the creature's body can do: no horn moves for a creature without horns.
2. Pick a `look` that exists, or add one: shots are drawn in `ArenaWorld.make_shot`, other moves in `ArenaScreen._show_fighter`.

A part that is passed on by combining brings its own move: `BattleMoves.PART_MOVES`, one for each body in `SpeciesCatalog.PARTS`. Keep it about as strong as a small move. `BattleMoves.swap` decides which one it replaces, and the fight tests try every pair. Only `Combining` gives it (`MonsterData.learned_move`): creatures woken from files have the looks without the move, because no file may give a stronger one. Always ask `BattleMoves.moves_of` for a creature's moves, never `SETS`.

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

- A creature's `id` is only its name tag in the game's lists. Its body and icon come from its species: `MonsterData.body()`. Several of one species can live on the ranch, so never look a creature up by its body.
- A creature may wear another's looks: `MonsterData.mixed_with`. Hand it to `CreatureRig.mixed_with` before `setup` wherever a creature is shown. Which bodies can mix is in `SpeciesCatalog.PARTS`.
- A new species, name or nature changes what files give. That is fine until the roster is final; the sim tests pin one file so that it never happens unnoticed.
- `MeshBatch.cylinder` stands upright and `torus` faces +z: only the cylinder needs a pitch of 90 to face the camera.
- The ranch can be empty: `get_active_monster()` is then null and `active_monster_id` "". Check for it in everything that can be reached from the ranch or the city.
- A creature can leave the ranch in two ways, retiring and combining. `GameState._forget` takes it off every list of the rules; `main.gd` must take it out of `creatures`, `_places` and `_newcomers` (it may have been bought the same day).
- A week ends in two ways: the last one comes home from work, or the last one still to work retires. Both go through `_begin_next_week`.
- Never let a check touch the player's save. `main.gd` only loads and saves when it is the running game itself. A script that adds the scene gets `save_path` "", and no title; set `save_path` to a test file to check saving.
- `touch` and `spot` meet the first thing on their line, so aim from where nothing is in the way (a line to the crab's shell met its claws). When they meet nothing, the point flies off and the baking tool reports it.
- The ink line has the same width at any size: something shrunk to nothing leaves a black dot. Hide it inside another shape instead.
- Old logs and pictures in a folder look like new results. Save each run in a new one.
- White things that are not flares, such as foam, still fail the white flare check: paint them a little darker. The check cannot work on a white creature. `capture_creatures.gd` looks at the cloud in another's colours.
- A new creature's main colour must be far from all others, or combined ones look alike: add up the differences in red, green and blue with every other `MAIN` and keep that above 0.4. When two stay too close, put more of the accent colour on it, like the ferret's bandana. Near black, dot eyes disappear.
- Brows that are lowered on a round forehead sink into it, and long tufts above an eye hide it. Check `capture_faces.gd` for every feeling, not only the calm one.
- A pose that leans the whole body pushes long necks and hopping feet into the ground. `ArenaFighter.step` treats `glides` and `hops` apart.
- White flares on a model mean a shader took a power of a negative number: colours run slightly out of range at triangle edges. Clamp first. `capture_creatures.gd` checks for it.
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
- Creatures differ clearly in size: Cinder is tiny, Bramble huge. The player chose the bolder of two proposals.
- Creatures show expressions that change with mood and action. Keep the eyes small and set into the head: the player rejected big, bulging, white cartoon eyes. Choose one of the four kinds in `scripts/creatures/creature_eyes.gd` by character; some creatures may have none. Bramble has `brown`.
- Combining: body of one, colours and signature part of the other. Both combined creatures vanish. Retirement is separate and only comes with old age.
- New creatures come from the Lab: bought, or woken from any file on the player's computer. The type of file leans towards a species, its contents decide the rest. The same file always gives the same creature, no file gives a stronger one, each works once per ranch and costs coins, and files are only read, never changed or sent anywhere.
- Monster Rancher is an inspiration for the roster: one clear outline and idea per creature, small eyes, funny and fierce ones side by side. Never copy its creatures.
- Things that are not alive may be creatures, such as the book. The player would like more of them.
- Some creatures must be basic: no ornaments, parts or accessories. Keep a share of the roster that way. The Dough pup is big; the player asked for it.
- The roster will have about 30 species. Pictures the player makes are concepts: build them in the ranch's style.
- All creature models, old and new, are first versions. More detail comes later, in one pass over all of them. Bramble has been done first, as the example (a stone-fisted ape; the player rejected a horned, plated version): inked and painted, in the spirit of Borderlands, without copying its creatures.
- Fine balancing waits until the monster roster is final. Until then, only fix what is broken, and do not tune win rates between creatures. Known and left for later: coaching does not help Bramble against Grit.

## Working quickly

- Settle the numbers headlessly first. The fight tests play hundreds of fights in seconds; filming one takes most of a minute. Film only when the rules are right.
- For a new creature, sculpt two to four rough drafts outside the repository and let the player choose before finishing one. They like to see ideas as pictures.
- Put the saved pictures together in one contact sheet and look at that, then open one or two at full size.
- To see something rare, set it up in the capture script, as the `ailments` part does, instead of waiting for it to happen.
- When you add a feature, add its check, its line in the tables above and any trap you fell into here.

## Working alongside other agents

- Run `git worktree list` and `git status` first. Another agent may be working in a sibling folder on its own branch.
- Do not switch branches in a folder someone else is using. Make your own worktree.
- Keep rule changes (`sim/`) and visual changes (`scripts/`, `shaders/`) in separate branches where you can, so they merge cleanly.
- Commit or push only when the user asks.
