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
- **Cinder** (*Embercrest*): Cheeky red squirrel with a bonfire for a tail and a glowing coal for an acorn. High Agility, mischievous.
- **Tidecoil** (*Streamwyrm*): Old, whiskered river dragon, coiled up half asleep under a floating pearl of water. Loves napping in the Rest Barn straw. High Wits, calm and observant.

## The Lab
Every new creature comes from the Lab, in what used to be the Old Library. It sells standard young creatures of all nineteen species for 30 coins each. They move in at once; the ranch holds six, and several may be of one species, each with its own name and nature. The week ends when all of them have acted. With nobody left on the ranch, the Lab gives one for free.
These species are only found there at first:
- **Pip** (*Juggler Octopus*): a showoff that never stops juggling. Quick and fairly sharp. Throws from mid range and afar, helpless up close.
- **Hobb** (*Cottage Crab*): house-proud, tough and slow, with a move for every distance. Its signature is to jump and land on you, house and all.
- **Drizzle** (*Grumble Cloud*): a tender grump. Strong and strong-willed, but soft. Thunder close and at mid range, nothing from afar.
- **Fizz** (*Fuse Ferret*): a masked troublemaker with a lit match, a fuse for a tail and a rack of rockets on its back. Quick but frail. Best from afar, and it passes on its rockets.
- **Coralie** (*Reef Hood*): a banded sea serpent that spreads a hood of fins when it means it. Fierce up close, nothing from afar. Passes on its crown of coral, with the two small fish that swim round it.
- **Soak** (*Tub Noodle*): a water dragon too lazy to leave its bath, so it hops along in the tub. Tough and gentle, helpless up close. Cannot be stunned, because it is half asleep already. Passes on its rubber duck in a heap of suds.

Ten of them are **basic creatures**, plain on purpose, so that the others stand out and a part from another reads clearly on them:
- **Waffle** (*Dough Pup*): a puppy the size of a cart. Loyal and sturdy. Barks, tackles, and flops on top of you.
- **Nip** (*Little Raptor*): a fast, fierce hunter that fights up close and holds on. Nothing from afar.
- **Peep** (*Barn Chick*): the tiniest of all, and never rattled. Kicks, slaps and throws itself at anything.
- **Lily** (*Pond Frog*): calm and fairly sharp. Keeps away with its tongue and water, then jumps the whole ring. Helpless up close.
- **Mitts** (*Boxing Hare*): a lanky hare with red boxing gloves for paws. Punches in turn, left and right, and is hard to stun. Nothing from afar.
- **Petal** (*Blossom Tree*): a small tree that got up and walked. Slow and very sturdy. Cannot be rooted, and falls on top of you.
- **Folio** (*Story Book*): a fat old book on short legs. The sharpest of all: from the first day it can be told which move to use. Throws its pages from afar, and shuts on whoever comes too near.
- **Steep** (*Tea Pot*): round, warm and quick to boil over. Its spout is its nose: it spits hot tea from any distance and hisses steam up close. Never burns.
- **Trove** (*Treasure Chest*): its lid is its mouth, with coins inside. Slow and hard to hurt. Bites, and throws its money at you from afar.
- **Tock** (*Grandfather Clock*): tall and dignified, with the hands of its dial for a moustache. Sharp enough to be told its moves. Slows others with its ticking, and nothing slows it. Nothing from afar.

---

**Sizes:** Barn chicks and Embercrests are the smallest, less than half as tall as Cragbacks, the biggest. Dough pups, Streamwyrms, Blossom Trees, Grandfather Clocks and Reef Hoods are big too; the others come between. Each creature is up to 8% larger or smaller than usual for its species, and a combined one has the size of its body parent. Size is only looks: it changes no stat, reach or speed. The Cup rivals grow from Cup to Cup, and Craglord is bigger than anyone.

---

### Waking creatures from files
In the Lab's back room a creature can be woken from any file on the computer, for 50 coins. Drop a file on the game window, or choose one.
- **The kind of file leans towards a species**, about 6 times in 10: music to the Juggler Octopus, pictures to Embercrest, documents to the Cottage Crab, programs to Cragback, videos to Streamwyrm, everything else to the Grumble Cloud.
- **Its contents decide the rest:** species, name, nature, two small swaps between stats, and its looks. Any of the nineteen may wear the colours and part of another, which the Lab does not sell: 361 looks. No kind of file leans towards a basic creature, but any file may hold one. Basic creatures pass on only their colours. Bramble passes on a crown of brambles, Cinder a small bonfire and Tidecoil its pearl; the Fuse Ferret, the Reef Hood and the Tub Noodle pass on rockets, a coral crown and a rubber duck.
- **Fair:** the same file gives the same creature on every computer, and works once per ranch. None gives a stronger one. Wits are never swapped, because they decide whether a creature can be told its moves.
- **Private:** files are only read, never changed or sent anywhere. Only a fingerprint is saved, not the file's name.
- Until the roster is final, a file may give something else after an update. Creatures already on the ranch never change.
- Ideas for later: a picture gives its own colours, and a few special files hide something rare.

---

## Old age
A creature is a Whelp, then in its Prime, a Veteran and at last an Elder, over 44 to 56 weeks. Overwork and burnout shorten its life. Elders learn slowly but understand orders best. Whelps are smaller, and elders walk slowly.
- **Retiring:** an elder can be retired whenever you like. After its last week it says farewell: it walks out along the road to live in peace in the hills, and nobody dies.
- **Its gift:** the elder leaves a free place, and a gift for the next creature you bring home, whatever its species: about an eighth of what it gained in each stat, some of its bond and the last good trait it earned (Devoted, Scholar or Steady). Each newcomer gets one gift, the oldest first.
- The Creature Hall remembers everyone who retired.
- Combining is something else: there both creatures vanish, at any age.

---

## Saving
One ranch, saved by itself after every finished activity, new creature and practice fight, and on closing. The title offers Continue, New game (asks first) and Quit; Esc brings it back. A creature still on its way when you close has not done its work yet, and its food is paid back.

---

## The City
Willowford is a 3D town in the same look as the ranch. Visiting is free and does not use up the week.
- **Open now:** Market Square (choose this week's food), Cup Arena (compare your creature with the next rival, and watch a practice fight), Creature Hall (see your own creatures and remember the retired), The Lab (buy new creatures, wake one from a file, or combine two), Ranch Road (home).
- **Closed for now:** Healer's Cottage, Carpenter, Tavern.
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

## Combining
Two monsters are combined into one new one, in the Lab. You pick who gives the body and who the colours and part, see the result in the tank, and are asked once more before it happens.
- **Decided:** the new monster has the body of the first, with the colours and the signature part of the second: a crab with a raincloud instead of its cottage, an octopus with the cottage for a hat. Both combined monsters vanish. This has nothing to do with retirement, which only comes with old age.
- **From the body parent:** species, three of its moves, inborn trait and how long it lives.
- **From the other:** the colours and part it shows. One with borrowed looks passes those on. If the child gets back the looks of its own kind, it is a plain one.
- **Head start:** the child starts young, with about an eighth of what each parent gained in each stat, some of their bond and the last good trait of each. That is what two elders' gifts would give, and it levels off over the generations too.
- **Price:** none but the two creatures. A full ranch may combine. The gifts of elders go on waiting for the next newcomer, and the combined are not remembered in the Creature Hall.
- **Basic creatures** have no part. They give their colours and a simple move, and the body keeps its own part: a green crab that still has its cottage.
- **The move of its part:** with the part comes one move, in place of a small one: the weakest at the same distance, or, if there is none, at the distance with the most small moves. So everyone keeps four moves and its signature, but may reach a distance it could not before.
  - Crown of brambles: Thorn Burst, close, may root. Bonfire: Bonfire Spark, far, may burn. Pearl: Pearl Splash, mid, may slow. Juggling balls: Spare Ball, far. Cottage: Hearth Smoke, far. Raincloud: Cloud Spark, mid.
  - Monsters woken from files have mixed looks but not the move, so that no file gives a stronger one. They do pass it on when combined.
- **Later:** a few secret pairs with a hand-made monster of their own.

---

## Competitions & Future Steps
- **Cup fights (Step 6):** The same live fights, with prizes and a place in the Cup. **Wits (Intelligence)** governs how accurately they understand the call, and **Bond** governs how loyally they follow it under pressure (producing distinct, funny reactions when either is low).
- **Classic Generations (Step 4):** New creature discovery.
- **Architecture Rule:** All simulation rules live in `sim/` (pure GDScript `RefCounted` classes with zero graphics dependencies) and are tested headlessly before every push.
