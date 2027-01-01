# Ranched — One-Page Design

**Title:** Ranched  
**Engine:** Godot 4 (3D Forward+, 60 FPS target on Windows)  
**Language:** English only  
**Visual Anchor:** Angled 3/4 diorama ranch (Grazing Meadow + Rest Barn + ponds on the left, stream + wooden bridge in the center, Training Grounds with dedicated physical stations on the right), paired with bold cel-shaded / black ink-outline creatures and props inspired by *Borderlands 2* comic shading. All monsters, names, art, and text are original.

---

## Core Loop (Weekly Schedule)
1. **Inspect the Ranch & Calendar:** Watch your creatures roam, nap in the Rest Barn, or hang out by the bridge and ponds. Compare your active creature's stats against the upcoming Cup rival, and check Tiredness, Bond, Coins, and weeks until the next Cup.
2. **Choose Weekly Food:**
   - **Plain (Free):** Standard upkeep, no bonus.
   - **Meat (20 coins):** +3 bonus to training gains this week.
   - **Berries (15 coins):** Reduces tiredness and builds extra Bond.
3. **Choose One Weekly Activity (every choice has a real tradeoff):**
   - **Might Training:** +Might, -Agility, +Tiredness.
   - **Agility Training:** +Agility, -Wits, +Tiredness.
   - **Wits Training:** +Wits, -Might, +Tiredness.
   - **Rest:** Major Tiredness recovery (-50) at the Rest Barn.
   - **Play / Bond:** Raises Bond and recovers a bit of Tiredness.
4. **Watch the Week Play Out:** The creature walks across the ranch to its chosen station, performs the drill or rests, and reports results (including Great Week breakthroughs and tiredness warnings).

---

## Original Starter Creatures (Step 1)
- **Bramble** (*Cragback*): Stocky moss-and-ochre armored horned beast. High Might, stubbornly loyal.
- **Cinder** (*Embercrest*): Lean rust-and-gold crested runner with a flaming tail plume. High Agility, mischievous.
- **Tidecoil** (*Streamwyrm*): Coiled slate-blue scaled serpent who loves napping in the Rest Barn straw. High Wits, calm and observant.

---

## Competitions & Future Steps
- **Coach / Sidelines Arena (Step 6):** Creatures act on their own while you call sideline orders. **Wits (Intelligence)** governs how accurately they understand the call, and **Bond** governs how loyally they follow it under pressure (producing distinct, funny reactions when either is low).
- **Classic Generations & Saving (Step 4):** Full aging stages, retirement legacy bonuses, new creature discovery, and save/load slots.
- **Architecture Rule:** All simulation rules live in `sim/` (pure GDScript `RefCounted` classes with zero graphics dependencies) and are tested headlessly before every push.
