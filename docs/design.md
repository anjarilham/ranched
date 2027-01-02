# Ranched — One-Page Design

**Title:** Ranched  
**Engine:** Godot 4 (3D Forward+, 60 FPS target on Windows)  
**Language:** English only  
**Visual Anchor:** Angled 3/4 diorama ranch (Grazing Meadow + Rest Barn + ponds on the left, stream + wooden bridge in the center, Training Grounds with dedicated physical stations on the right), painted as a warm storybook ranch: soft daylight, wooden buildings, thin ink outlines and carved-wood menus. All monsters, names, art, and text are original.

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
- **Bramble** (*Cragback*): Stone-fisted ape that walks on its knuckles, with a mane of bramble leaves, thorns and berries. High Might, stubbornly loyal.
- **Cinder** (*Embercrest*): Lean rust-and-gold crested runner with a flaming tail plume. High Agility, mischievous.
- **Tidecoil** (*Streamwyrm*): Coiled slate-blue scaled serpent who loves napping in the Rest Barn straw. High Wits, calm and observant.

## Creatures at the Creature Hall
Three more wait in Willowford for a home, 30 coins each. They move in at once and work like the others, so the ranch holds up to six. The week ends when all of them have acted.
- **Pip** (*Juggler Octopus*): a showoff that never stops juggling. Quick and fairly sharp. Throws from mid range and afar, helpless up close.
- **Hobb** (*Cottage Crab*): house-proud, tough and slow, with a move for every distance. Its signature is to jump and land on you, house and all.
- **Drizzle** (*Grumble Cloud*): a tender grump. Strong and strong-willed, but soft. Thunder close and at mid range, nothing from afar.

---

## Saving
One ranch, saved by itself after every finished activity, adoption and practice fight, and on closing. The title offers Continue, New game (asks first) and Quit; Esc brings it back. A creature still on its way when you close has not done its work yet, and its food is paid back.

---

## The City
Willowford is a 3D town in the same look as the ranch. Visiting is free and does not use up the week.
- **Open now:** Market Square (choose this week's food), Cup Arena (compare your creature with the next rival, and watch a practice fight), Creature Hall (take in new creatures, which wait outside it, and see your own), Ranch Road (home).
- **Closed for now:** Healer's Cottage, Carpenter, Old Library, Tavern.
- **Cup weeks:** the city is shown at night, with lit windows and a full arena.

---

## Fights
Creatures roam the ring by themselves in real time, for about a minute. You shout orders, at most one every 3 seconds, and time slows briefly when your voice returns.
- **Distance decides what:** every move works only close (under 3.5 m), at mid range or far (over 7 m). Each creature starts with 4 moves, and not every creature has a move for every distance. Bramble has nothing far, Tidecoil nothing close, Cinder and Hobb something everywhere, Pip nothing close, and Drizzle nothing far. Among the rivals, Moss has nothing far, Grit nothing close, and Craglord is dangerous anywhere.
- **Energy decides when:** it refills over time, slower while rushing. Every move costs some, even when it misses. Running dry leaves a creature winded and open.
- **Orders:** get closer, take space, attack (the best move possible right now), save up. Each creature's signature move is worth saving for.
- **Wits and Bond:** Wits decide whether an order is understood, Bond whether it is followed. From 10 Wits a creature can be told exactly which move to use; below that it chooses for itself.
- **The fence:** being knocked into it hurts more, and there is no more space to take.
- **Ailments:** some hits leave one behind: Slowed, Rooted (cannot walk, charge or dodge), Stunned, Burning, or Rattled (mishears orders and acts at random). They are rare: a small chance on a few small moves, a good chance on signature moves, one at a time, and a 5 second rest after each. Saving up shakes them off twice as fast.
- **Nature and traits:** Bramble's Ironhide cannot be stunned, Cinder never burns, and Tidecoil's Deep Focus cannot be rattled and makes it keep to its own distance: it backs off briskly and wastes less energy on moves along the way. Quickfoot halves Slowed and Rooted. Pip is too Slippery to be slowed, Drizzle is Weightless and cannot be rooted, and Hobb, a Homebody, shakes off everything sooner. Traits earned on the ranch help too: Devoted and Scholar against Rattled, Steady against everything.
- **Stats:** Might is damage, Agility speed and dodging, Wits accuracy, Vigor health and energy, Guard less damage and knock-back, Will quicker recovery. Tired creatures start with less energy.
- Practice fights have no prizes. Cup fights are not open yet.

---

## Combining (looks built, rules not yet)
Two monsters are combined into one new one.
- **Decided:** the new monster has the body of the first, with the colours and the signature part of the second: a crab with a raincloud instead of its cottage, an octopus with the cottage for a hat. Both combined monsters vanish. This has nothing to do with retirement, which only comes with old age.
- **Suggested, not decided:** the body parent also gives the species, movement and most moves; the other gives one move and perhaps its trait. The child starts young, with a small bonus from both parents' stats. It happens in a city building, with a preview before you confirm.
- **Later:** a few secret pairs with a hand-made monster of their own.

---

## Competitions & Future Steps
- **Cup fights (Step 6):** The same live fights, with prizes and a place in the Cup. **Wits (Intelligence)** governs how accurately they understand the call, and **Bond** governs how loyally they follow it under pressure (producing distinct, funny reactions when either is low).
- **Classic Generations & Saving (Step 4):** Full aging stages, retirement legacy bonuses, and new creature discovery.
- **Architecture Rule:** All simulation rules live in `sim/` (pure GDScript `RefCounted` classes with zero graphics dependencies) and are tested headlessly before every push.
