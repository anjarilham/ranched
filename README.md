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

## Project Layout
- `sim/` — Pure game rules (`MonsterData`, `WeekResolver`, `GameState`) kept completely separate from 3D graphics and UI.
- `scripts/` & `shaders/` & `scenes/` — Godot 4 hand-painted 3D ranch, original creatures, camera, and HUD.
  - `scripts/ranch_layout.gd` — where everything stands; `scripts/ranch_builder.gd` builds it.
  - `scripts/ui_skin.gd` — the carved-wood menus and icons, painted in code.
- `ui/fonts/` — EB Garamond, the menu lettering (SIL Open Font License, see `LICENSE.txt`).
- `tests/` — Headless automated unit and long soak tests.
- `docs/design.md` — One-page game design.
