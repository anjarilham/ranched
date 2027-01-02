# Ranched

A monster-raising game built in **Godot 4** (60 FPS on Windows).

## How to Run (Windows)
- **Easiest way:** Double-click `play_ranched.bat` in this folder.
- **Or via Godot 4:** Open Godot 4, click **Import**, choose `project.godot`, and press **F5**.

## Controls
- **1–5** (or click bottom buttons): Choose this week's activity (`Might`, `Agility`, `Wits`, `Rest`, `Play`)
- **F** (or click Food buttons): Switch weekly food (`Plain`, `Meat`, `Berries`)
- **Enter**: Skip creature walk animation
- **P**: Practice fight against the upcoming Cup rival (uses Wits + Bond for sideline orders)
- **Space / C / V**: Whole ranch view / Next camera angle / Toggle camera shuffle
- **Mouse drag or Arrow keys / WASD**: Pan the ranch camera
- **Scroll wheel**: Zoom in and out
- **Esc**: Menu, with a new game and quit
- **T**: Go to the city, and back

**P** starts a practice fight in the Cup Arena. During a fight, shout **Q** get closer, **W** take space, **E** attack or **R** save up. A creature with 10 Wits or more can also be told which move to use with **1–4**. **Enter** skips to the result; afterwards **Enter** fights again and **Esc** leaves.

In the city: click a place or press **1–5** to visit it, **Esc** to close a menu or go home, drag to look around, and scroll to zoom.

Creatures grow old. An elder can be retired with the button under **Practice fight**, and says farewell by itself after its last week. It leaves a gift for the next creature you bring home. New ones come from the Lab in the city; the ranch holds six. In the Lab you can also combine two creatures into a new one: the body of the first, with the colours and special part of the second. Both are gone for good. You can also wake one there from any file on your computer: drop it on the game window, or choose it in the Lab. Your file is only read, never changed or sent anywhere.

Your ranch is saved by itself after every activity, new creature and practice fight, and when you close the game. The file is `%APPDATA%\Godot\app_userdata\Ranched\ranch.json`.

## Project Layout
- `sim/` — Pure game rules (`MonsterData`, `WeekResolver`, `GameState`) kept completely separate from 3D graphics and UI.
- `scripts/` & `shaders/` & `scenes/` — Godot 4 hand-painted 3D ranch, original creatures, camera, and HUD.
  - `scripts/ranch_layout.gd` — where everything stands; `scripts/ranch_builder.gd` builds it.
  - `scripts/arena/` — practice fights: the ring, the fighters and the moving camera.
  - `scripts/city/` — the 3D city: its layout, buildings, camera and menus.
  - `scripts/ui_skin.gd` — the carved-wood menus and icons, painted in code.
- `ui/fonts/` — EB Garamond, the menu lettering (SIL Open Font License, see `LICENSE.txt`).
- `tests/` — Headless automated unit and long soak tests.
- `docs/design.md` — One-page game design.
- `AGENTS.md` — Guide for coding agents: quick checks, structure and known traps.
