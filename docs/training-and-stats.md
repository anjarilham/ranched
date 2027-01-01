# Ranched — Training & Monster Stats Proposal

All tunable gameplay numbers live in `sim/training_config.gd` and `sim/species_catalog.gd`, kept completely separate from the 3D visuals and HUD.

## 0. Weekly Turn Order (All 3 Monsters Act Concurrently Each Week)
- A week does **not** advance until **all 3 monsters** (Bramble, Cinder, Tidecoil) have each completed one action.
- You do **not** have to wait for one monster to finish walking or training before ordering the next: assigning an activity dispatches that monster right away, reserves its food cost, and immediately moves focus to the next unassigned monster so all 3 can walk and train around the ranch at the same time (even finishing in any order!).
- Pressing **Enter** skips all active walks at once; once the 3rd monster completes its activity, the calendar advances to the next week and all 3 monsters become ready again.

---

## 1. The 6 Monster Stats & 7 Weekly Activities
- **1 — Might** *(Might Station)*: Heavy power (+5 Might, +2 Guard, **-1 Agility**, +24 Tired, +8 Stress).
- **2 — Agility** *(Agility Station)*: Speed & dodge (+5 Agility, +2 Vigor, **-1 Wits**, +24 Tired, +8 Stress).
- **3 — Wits** *(Wits Maze)*: Intelligence & sideline order clarity (+5 Wits, +2 Will, **-1 Might**, +21 Tired, +9 Stress).
- **4 — Water** *(Water Course)*: Gentle endurance drill (+4 Vigor, +3 Agility, **no stat penalty**, +16 Tired, +3 Stress, +2 Bond).
- **5 — Spar** *(Sparring Ring)*: Poise & tactical composure (+4 Guard, +3 Will, +3 Bond, **no stat penalty**, +19 Tired, +5 Stress).
- **6 — Rest** *(Rest Barn)*: Major recovery (-50 Tired, -18 Stress, +1 Vigor).
- **7 — Play** *(Grazing Meadow)*: Bonding & stress relief (+9 Bond, -28 Stress, -18 Tired, +1 Will).

### Pair Training & Pack Play (Concurrent Synergy)
- Sending **2 or more monsters to the same Training Grounds station** in the same week triggers a **Pair Bonus** for each partner: **+1 primary stat, +1 secondary stat, +3 Bond, and -3 Stress**!
- Sending **2 or more monsters to Play** in the Grazing Meadow in the same week triggers **Pack Play**: **+3 extra Bond and -6 extra Stress**.

## 2. Living Conditions (Tiredness, Stress & Bond)
- **Tiredness (0–100):** Builds ~21–24 per hard drill.
  - **75+ (Overworked):** Training gains drop to 45%, Bond drops (-5), and the monster takes **+1 week of lifespan wear**.
  - **82+ (Injury Risk):** 35% chance of a **Minor Strain** (gain drops to +1, extra wear & stress).
- **Stress (0–100):** Builds +8–9 on hard drills, **+8 extra** if you repeat the exact same hard drill **3+ weeks in a row** (*Stale Routine*).
  - High Stress lowers sideline **order loyalty** and **Great Week %**; **80+ Stress** also adds lifespan wear.
  - **Play** is the best stress reliever (**-28 Stress**, **+9 Bond**, **-18 Tiredness**); **Rest** clears **-50 Tiredness** and **-18 Stress**.
- **Bond (0–100):** Raises **Great Week %** and sideline **Order Loyalty**.

## 3. Sideline Order Obedience (Wits × Bond)
- **Clarity (Understanding):** Driven by **Wits** + species bonus + **Veteran/Elder wisdom** (+8% / +12%).
- **Loyalty (Willingness):** Driven by **Bond** minus **Tiredness** and **Stress** penalties (and modified by traits like **Devoted** or **Spiteful**).
- Combined into 4 readable coaching states: *Sharp & Loyal*, *Eager but Confused*, *Smart but Stubborn*, and *Unpredictable*.

## 4. Species Growth Affinities & Favorite Foods
| Species | Starter | Best Growth | Favorite Food | Starting Trait | Lifespan |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Cragback** | Bramble | Might (1.24×), Guard (1.25×) | Meat | Ironhide (-4 Tiredness on Might) | 48 wks |
| **Embercrest** | Cinder | Agility (1.26×), Wits (1.06×) | Berries | Quickfoot (+4% Great Week) | 44 wks |
| **Streamwyrm** | Tidecoil | Wits (1.28×), Will (1.24×) | Berries | Deep Focus (+6% Order Clarity, +6 Rest) | 52 wks |

*(Also defined in `sim/species_catalog.gd` for future discovery: **Mossback**, **Galehorn**, and **Ashmaw**.)*

## 5. Drill Mastery, Life Stages & Emerging Traits
- **Drill Mastery (Lv. 1 → Lv. 4):** Practicing a station builds XP (`0 / 3 / 7 / 12`) granting `+0 / +1 / +2 / +4` bonus base gain at that station.
- **Classic Life Stages:**
  - **Whelp:** 0.92× training growth, +2 bonus Bond from Play.
  - **Prime:** **1.18× training growth** (the golden window!).
  - **Veteran:** 0.95× growth, **+8% order clarity**.
  - **Elder:** 0.72× growth, **+12% order clarity**.
- **Emerging Personality Traits:** Unlocked organically from how you raise each creature:
  - **Devoted** (Bond ≥ 65, Play ≥ 3, never overworked): +6% Loyalty, +4% Great Week.
  - **Scholar** (Wits ≥ 18, Wits Drill Lv. 2+): +5% Order Clarity.
  - **Steady** (6+ drills, 2+ rests, never overworked): +5% training gains.
  - **Spiteful** (Overworked 2+ times): -9% Order Loyalty.

## 6. Cup Benchmarks & Automated Balance Proof (80 Seasons Each)
- **Month 1 — Pebble Cup (Moss):** Might 14 / Agility 9 / Wits 8
- **Month 2 — River Cup (Grit):** Might 22 / Agility 16 / Wits 15
- **Month 3 — Summit Cup (Craglord):** Might 32 / Agility 24 / Wits 23

| Strategy (Bramble) | Power | M / A / W | Bond | Stress | Lifespan Wear | Cup Win % | Order Obey % |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| Reckless Might Spam | 59.3 | 63 / 1 / 6 | 1.8 | 100.0 | 16.4 wks | 1.3% | 30.5% |
| Balanced Rotation (Plain) | 87.9 | 28 / 23 / 11 | 47.4 | 10.9 | 0.0 wks | 5.4% | 56.3% |
| Play-Heavy Care (Plain) | 81.4 | 4 / 5 / 43 | 100.0 | 5.8 | 0.0 wks | 17.9% | 95.7% |
| Berries & Bond Plan | 99.6 | 28 / 2 / 43 | 100.0 | 2.4 | 0.0 wks | 55.4% | 96.1% |
| Meat Power Plan | 122.4 | 64 / 1 / 29 | 66.7 | 0.0 | 0.0 wks | 58.3% | 84.5% |
