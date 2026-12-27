# Creature Empire: Bloodline & Fusion Schema

*v2 · December 24, 2026. Numbers are starting values and haven’t been playtested.*

Six bloodlines, four body slots, 21 fusion signatures. One set of tables drives the farm, the fights and the fusion lab.

## The loop

1. **Expedition:** break a beast’s poise, then net it or take the meat.
2. **Empire:** claimed nodes and worker creatures take chores off your hands.
3. **Fusion:** cooked meals bond the parents and pick which one leads.
4. **Spire:** Rival Warlords demand counter-squads and pay out the items that break fusion limits.

## What changed from the last draft

- Six signatures could do nothing if the creature lacked a certain part. Each now supplies its own.
- Stacked Shock and repeat poise breaks could stop an enemy from ever acting. Both are capped.
- Grafts clashed with the meal rule. The higher tier now always leads.
- Your hooks promised rare traits, both parents’ looks and both parents’ resistances. All three are rules now.
- Added the missing pieces: clock, damage, statuses, capture, gambits, upkeep, end-game rewards.

## Getting around and the clock

- **World:** HoMM style. Move a warband, claim nodes, press End Day.
- **Fights:** FFT drop-in on the ground where you met. They take no world time.
- **Homestead:** walk it. It’s the only on-foot space, and the clock runs live there. Skip FFVII free-roam.
- **One day is 720 game seconds** (`DayNight.cycle_seconds`), so wheat takes a day and a grown hen lays three eggs.
- **Skipped days run in 30-second steps.** One big jump yields a single batch, because nobody replants or empties the stations.

## Bloodlines

| Bloodline | In battle | Chores | Favorite meal |
| --- | --- | --- | --- |
| **Kiln** | Artillery, area damage | Cooks (oven, furnace) | Ember-pepper skewer* |
| **Briar** | Control and healing | Tills, sows, harvests | Turnip stew* |
| **Shell** | Wall, heavy hits | Hauls, mines | Bread |
| **Fang** | Burst and finishing | Guards nodes, hunts meat | Roast meat |
| **Gale** | Tempo and flight | Mill and sawmill | Omelet* |
| **Mire** | Poison and drain | Waters, feeds hens, brews | Elixir* |

\* Needs a new recipe (ember-pepper also needs a new crop). You can do any chore by hand until a creature takes it.

## Matchups

Kiln → Briar → Shell → Fang → Gale → Mire → Kiln. Each beats the next two, loses to the previous two and is even with its opposite.

Attacker on the left, defender across the top. ▲ strong, ▼ weak, – even.

| Attacks | K | B | S | F | G | M |
| --- | --- | --- | --- | --- | --- | --- |
| **Kiln** | – | ▲ | ▲ | – | ▼ | ▼ |
| **Briar** | ▼ | – | ▲ | ▲ | – | ▼ |
| **Shell** | ▼ | ▼ | – | ▲ | ▲ | – |
| **Fang** | – | ▼ | ▼ | – | ▲ | ▲ |
| **Gale** | ▲ | – | ▼ | ▼ | – | ▲ |
| **Mire** | ▲ | ▲ | – | ▼ | ▼ | – |

- Strong: ×1.25 damage, ×1.75 poise damage.
- Weak: ×0.75 damage, ×0.5 poise damage.

A good matchup breaks poise faster than it kills, so type advantage is how you capture.

Why it reads: Kiln burns Briar and cooks Shell. Briar roots split Shell and snare Fang. Shell breaks Fang’s teeth and shrugs off Gale. Fang snatches Gale from the air and stomachs Mire’s venom. Gale blows out Kiln and flies over Mire. Mire douses Kiln and rots Briar.

## Parts

|  | Head (attack, 100 CT) | Limbs (movement) | Hide (passive) | Tail (quick, 50 CT) |
| --- | --- | --- | --- | --- |
| **Kiln** | Ember Lob: arc shot, Burn | Blast Hop: leap, leaves fire | Char Skin: burns melee attackers | Smoke Veil: the veiled creature cannot be hit by ranged heads for 2 turns |
| **Briar** | Vine Lash: pull 1, Root | Rootstride: leaves briar | Sap Skin: regen | Pollen Puff: heal an ally and cleanse its harmful statuses |
| **Shell** | Ram: heavy poise, push 1 | Burrow: passes under units | Plating: less frontal damage | Upheave: raise a tile 1 level |
| **Fang** | Rend: Bleed, high crit | Pounce: leap onto a foe | Blood Scent: hurts wounded foes more | Mark: squad focuses target |
| **Gale** | Arc Beak: Shock | Wings: fly over anything | Slipstream: evasive after moving | Tailwind: ally +25 CT |
| **Mire** | Bile Spit: Poison | Slither: leaves bog | Ooze: shorter statuses | Siphon: drain a poisoned foe |

- A part keeps its own bloodline and attacks with that type. Weaknesses come only from the creature’s dominant bloodline.
- **New:** the second bloodline grants one immunity. Kiln: Burn. Briar: Root. Shell: being pushed or pulled. Fang: Bleed. Gale: Shock. Mire: Poison.

## Battle rules

**Turns.** A creature acts when its charge reaches 100. Every turn includes a move (3 tiles, Wings 4). A head attack costs 100. A tail skill or waiting costs 50.

**Tier-1 stats.** HP 67, Power 24, Guard 10, Speed 10, Poise 42, each rolled ±15% on wild spawns. Two tier-ups land close to your sample tier-3 sheet.

**Damage.** Power × matchup × bonuses − Guard, never below 1.

**Poise.** A head hit adds 20 (Ram 30) × matchup. Siphon, the one tail that hits, adds 10. At base stats an ordinary head breaks a wild creature in 2 strong, 3 neutral or 5 weak hits. Over-leveled attackers on a weak matchup can kill it first.

**Height and facing.** Tiles have levels 0 to 3. Each level above the target adds 10% damage and poise damage (max 20%). Hits from behind do +25% damage. Plating takes 25% less from the front.

**Crits.** 10% chance of double damage, as `crit_table.gd` does now. Rend: 25%.

Pounce leaps over bodies, enemy briar, and bog at normal move cost, but lands like a ground creature: never on a body, never in enemy thorns. Wings do the same from the air with 4 move.

**Reach.** Heads hit adjacent tiles, except Ember Lob (4), Bile Spit (3) and Vine Lash (2). Tail skills reach 3, Mark 5. Wings land to end a turn, so anyone can hit them.

**Passives and skills.** Sap Skin regains 5% HP a turn. Pollen Puff heals 20% and cleanses: every harmful status (burn, poison, bleed, root, mark) comes off the target, gifts like Smoke Veil stay. That is the cleanse tail the `ally_statused` gambit line points at; the condition and the cleanse read one shared list, so they cannot disagree. Siphon heals what it deals. Blood Scent is +25% against foes under half HP. Slipstream takes 25% less damage until its next turn, if it moved.

| Status | Effect | Victim’s turns |
| --- | --- | --- |
| Burn | 8% of max HP each turn | 2 |
| Poison | 3% per stack each turn, 3 stacks max | 3 |
| Bleed | 10% when it moves | 2 |
| Root | Can’t move | 1 |
| Shock | −20 CT | Instant |
| Mark | Gambits pick it first, +15% damage from your squad | 2 |

Status damage ignores matchups and stops at 1 HP on wild creatures. Ooze halves durations, rounded up.

**Tiles.** Fire Burns whoever ends a turn on it and spreads into briar: it ignites the whole connected briar patch it touches, except briar standing in bog, which is wet and breaks the chain; ignited fire is ordinary two-turn fire owned by the fire's maker, never permanent. Briar planted on or beside fire catches the same way. Bog doubles move cost and puts out fire: painting bog erases fire on its hex, Everburn included, and fire will not take on bogged ground. Briar stops enemies. A tile lasts two of its maker’s turns.

**Lock limits (new).**

- Shock and Tar Pit each land only once between a victim’s turns. Uncapped, five Arc Beaks can stop a same-speed foe from ever acting. Capped, Shock alone leaves it at least 83% of its turns.
- After a stun, a creature gets one normal turn before its poise can fill again (`stun_gate.gd` has this idea).
- No action gives any one creature as much CT as the action cost.
- “Once a round” means once between that creature’s own turns.

## Capture

1. Fill a wild creature’s poise bar. The hit that fills it can’t kill, signature rider damage included (a Septic pop or Marsh blast on that hit leaves the prey at 1 HP; Marsh neighbors still take theirs).
2. It loses its next turn. That’s your window (two turns with 2 hunter).
3. Throw a Net (a quick turn, range 3) for a sure capture, or keep hitting for meat and loot.

Nets are crafted from what your nodes produce, and `data/weapons/net.tres` is a starting point. Warlords’ creatures can’t be netted. Your own creatures are knocked out for a day, never lost.
Knocked out means down everywhere, not only out of the fight:
no marching, no fresh work post, no fusion parent, and a
worker who holds a post does no work until it wakes. The
post itself is kept, so waking resumes the day it left. Its
body lies settled with eyes shut and stars wherever it is
shown, card, farm, or lab.

## Auto-Battle

Each creature gets tier + 1 gambit lines, read top down, so fusion makes smarter fighters.

- **If:** a foe is stunned, a foe is weak to my head, an ally is under half HP, a foe is poisoned, high ground is in reach.
- **Do:** head, tail, take that ground, retreat, wait.

Flag a wild foe **Keep** and, once it’s stunned, your squad stops hurting it and throws the Net. You can pause and give orders on any turn.

## Squad synergies

The squad starts at 4 and grows to 6. Tags count creatures, not parts.

| Tag | From | Squad bonus |
| --- | --- | --- |
| 2 heavy | Ram, Plating | 25% less poise damage taken |
| 3 aerial | Wings | Open battle with +25 CT |
| 3 venom | Bile Spit, Siphon | Poison ticks twice |
| 2 hunter | Rend, Pounce, Mark | Capture window lasts 1 turn longer |
| 2 blaze (new) | Ember Lob, Blast Hop | Burn lasts 1 turn longer |
| 2 grove (new) | Rootstride, Pollen Puff | Healing +25% |

## Wild creatures and rare traits

A wild creature is tier 1: one bloodline, that bloodline’s four parts, no second, no signature, one job at rank 1.

About 1 in 20 shows a rare trait. A creature holds one, and a child may keep one from either parent. Speed never scales with tier, so a fast wild is worth hunting too. The trait reads on the body at all times and names itself on the battle plate, so the hunt is a decision before the Net: swept fins (Quickblood), stone belly plates (Stonebelly), gold stride bands (Longstride), voice rings (Far Voice), a back sprout (Green Thumb), a pale crescent (Tireless).

| Trait | Effect |
| --- | --- |
| Quickblood | +1 Speed |
| Stonebelly | +25% poise |
| Longstride | +1 move |
| Far Voice | Tail skills reach 2 farther |
| Green Thumb | Works 2 extra plots |
| Tireless | Eats every other day |

A child visibly wears its four parts, colored by its dominant bloodline with accents from its second.

## Fusion signatures

The pair of bloodlines sets the signature, and the same one twice makes an Apex. ★ marks a Forbidden pair (opposites on the wheel), which needs an Heirloom Core.

| Pair | Signature | Effect |
| --- | --- | --- |
| Kiln Apex | Everburn | Its head attacks leave fire that never burns out (4 tiles max) |
| Briar Apex | World-Root | Ends each turn ringed in briar; allies on it heal |
| Shell Apex | Immovable | No knockback or frontal poise damage |
| Fang Apex | Alpha | Its kills give adjacent allies +20 CT |
| Gale Apex | Thunderhead | Its head attacks Shock, and its Shock hits adjacent foes |
| Mire Apex | Plaguebearer | When a creature poisoned by it goes down, for any reason, its poison spreads to adjacent foes |
| Kiln + Briar | Wildfire | Its head attacks leave burning briar |
| Kiln + Shell | Heat Sink | Each hit taken adds 20% to its next attack, up to 3 times |
| Kiln + Gale | Firestorm | Its head attacks Burn and shove 1 tile |
| Kiln + Mire | Marsh Gas | Its head hit detonates the target's Poison: blast of 10% max HP per stack on the target and adjacent foes, poison consumed |
| Briar + Shell | Ironroot | Holding still: heals 5% max HP and shields adjacent allies for 10 |
| Briar + Fang | Snare Hunter | +50% poise damage on Rooted foes |
| Briar + Mire | Overgrowth | Its head attacks leave poison briar |
| Shell + Fang | Counterbite | Strikes back when a neighbor is hit, once a round |
| Shell + Gale | Meteor | Doubles its height bonus |
| Fang + Gale | Raptor | From above, ignores Char Skin and Counterbite; after a poise break it moves again at once, to the highest reachable tile nearest a foe (no CT refund) |
| Fang + Mire | Septic Bite | Crits pop all Poison at once: 8% max HP per stack, poison consumed |
| Gale + Mire | Miasma | Shock spreads the target’s Poison |
| ★ Kiln + Fang | Blood Furnace | Bleeding foes also Burn; a kill refunds 40 CT |
| ★ Briar + Gale | Seedstorm | Every tile it crosses sprouts briar |
| ★ Shell + Mire | Tar Pit | Foes ending a turn beside it lose 25 CT |

## Permanent fusion

1. Both parents need full bond, about 3 days of favorite meals. The fusion meal is separate from the daily gift, because `bonds.gd` allows one gift a day.
2. **Same tier:** the meal picks the dominant parent (the favorite of its dominant bloodline; if both share it, you choose). The child goes up a tier.
3. **Graft (mixed tiers):** the higher tier is always dominant and keeps its tier. Grafting is how you respec.
4. The child takes the dominant parent’s bloodline. For its second, pick either of the other parent’s.
5. Choose four parts, at least two from the dominant parent. A tier-up child also takes at least one from the other.
6. Stats start as the dominant parent’s. A tier-up adds 20% to all but Speed, rounded down. Then take one stat from the other parent if it’s higher.
7. Keep at most one trait.
8. The dominant job’s rank equals the tier and the second is one lower. An Apex has one job at tier + 1. A worker does one job at a time.
9. Two tier 3s need a Pristine Catalyst to fuse. Tier 4 is the cap, so two tier 4s can’t fuse.
10. A Forbidden pair costs one Core, when a creature first gets it.

Because it’s permanent:

- You see the exact result before confirming, with no dice.
- You get a warning if a station would be left unstaffed.
- Both parents stay in a lineage codex, and wild species respawn.
- Fusion locks when you own only two creatures.

## A breeding tree

Goal: a Fang hunter that flies and heals itself.

```
T3 Fang/Mire + Wings
├─ T2 Fang/Gale (dominant)
│  ├─ Dusk Cat   (Fang)
│  └─ Squall Jay (Gale) → Wings
└─ T2 Fang/Mire
   ├─ Dusk Cat   (Fang)
   └─ Bog Toad   (Mire) → Siphon
```

You need two Dusk Cats. The result has Septic Bite, its grandparent’s wings and Poison immunity. Give it a Bile Spit teammate, since Siphon only heals off a poisoned foe. Across all bloodlines and parts there are 46,656 possible builds (6 dominant × 6 second × 6⁴ part loadouts).

## Farm, workers and food

- A creature is either marching or working.
- Each job rank covers 4 plots (hens count) or 2 stations.
- Every creature eats 1 meal a day. A hungry one does half the work (or fights at −2 Speed) and never dies.
- An unguarded node can be raided, and stops producing until you win it back. A Fang on Guard and Hunt work guards claimed resource nodes (farmstead, sawmill, mine), one node per job rank in map order, so fusion widens the watch; a knocked out guard covers nothing until it wakes, and a raided node must be won back before the watch stands on it again. A steel ring marks a guarded node on the map.

**Starter math.** As shipped day one is four unlocked plots and 4 hens: 4 to 8 bread a cycle (5 on average), 10 to 12 meals counting omelets through the one oven. Eight wheat plots (four more cleared for 8 wood) with one mill and one oven give 8 to 12 bread a day (10 on average). A squad of 4 plus 5 workers eats 9.

Those 5 workers (Briar, Mire, Gale, Kiln, Shell) can cover every homestead chore only if Briar and Mire are rank 3. A tier-2 Apex gets there early: two wild Briars, or two wild Mires. **Fusion is what finishes your automation.** One oven tops out at 12 bread a day, so a second oven is the first big upgrade.

**Fix in your data:**

- Turnip harvests return no seed, so an automated turnip field stalls. Add a seed drop.
- With seasons on, wheat dies in winter and turnips in summer and winter. Leave seasons off in v1.
- Cooked meat is an instant hand craft that needs a torch. Give it a station recipe so a Kiln can cook it.

## Warlords and end game

| Fight | Reward |
| --- | --- |
| First stronghold boss | Your first Heirloom Core, so Forbidden pairs arrive mid-game |
| Each Spire Warlord | A Pristine Catalyst and a Core |
| Endless Ascension | More of both; each rematch adds a counter to your most-used bloodline |

Your two sample Warlords both have answers:

- **Aerial poison swarm (Gale/Mire):** Fang hits it hard and resists both attack types. The poison still ticks, so bring a Mire second for immunity.
- **High-ground artillery wall (Shell/Kiln):** Kiln cracks it and shrugs off its rams. Briar works too, but burns. Get behind the Plating.

## Stress test

| Tempting version | What breaks | Fix |
| --- | --- | --- |
| 8 to 10 types | 28 to 45 pairs to write and balance | 6 types, 15 pairs |
| Both bloodlines defend, multiplied | Neighbor pairs take about 3× poise damage from some types; opposites have no weakness | Dominant only, plus one immunity |
| Speed grows with tier | High tiers lap everyone | Speed never scales |
| Meal only biases the result | A bad roll burns two creatures | Meal decides |
| Meal decides grafts too | A tier 1 could lead and swallow your tier 3 | Higher tier always leads |
| Uncapped Shock and poise breaks | Enemies never act | Once per turn; a free turn after a stun |
| Signatures that need a part | Six can do nothing | Each supplies its own |

## What the addons really do

Checked against your index, which has doc notes and function names but not the source. Nothing here blocks you. It’s the build list.

| Your notes assume | The index shows | To build |
| --- | --- | --- |
| Workers farm via ScheduleFollower and Needs | ScheduleFollower only walks a body somewhere | A job system, the biggest new piece |
| Gambits drive Auto-Battle | `meta/gambit.gd` pays run shards | Battle gambits |
| `heirlooms.gd` gives Heirloom Cores | It tracks weapon keepsakes | The Core item (maybe rename it) |
| Skins blend two parents | `skin.gd` builds one body per id; `character_creator.gd` builds people | Creature parts and a composer |
| `nav_grid` + `heightmap` are the tactics grid | Walkable terrain and pathfinding | Tile levels, occupancy, facing, tile effects |
| Poise break opens a capture window | `stagger.gd` stuns and arms a one-time loot drop, timed in seconds | Feed it turns instead; add capture |
| Turn scheduler handles CT tricks | No call to add CT; a negative cost reads as 100 | `shift_ct()`. `end_turn(ally, -25)` would take 100 away |
| Statuses are covered | `status_effects.gd` does poison and regen in real time | Turn-based ticks and the other statuses |

Also check whether the scheduler keeps a negative counter. If it floors at zero, a penalty right after a full turn (Tar Pit) mostly vanishes.

Good starting points: `farm_plots.gd` (hens already work), `station.gd`, `bonds.gd`, `synergy.gd`, `day_night.gd` with `auto_tick` off, `needs.gd`, and the per-kind damage multipliers in `health.gd`. I found nothing for capture, fusion or a creature collection.

## Build order

1. Battle slice: grid, turns, poise and Net capture, with Kiln, Shell and Gale (12 parts, 6 signatures, their own rock-paper-scissors).
2. Homestead by hand: wheat, hens, mill, oven.
3. Jobs for hauling, milling and baking. Sowing and watering stay hand chores until Briar and Mire.
4. Fusion screen, part composer, lineage codex.
5. Briar, Mire and Fang.
6. Strongholds, Warlords and the Spire.

Your first fusion needs three creatures: your starter plus two captures.

## Data shape

```json
{
  "id": "chimera_0142",
  "tier": 3,
  "dominant": "fang",
  "second": "mire",
  "parts": { "head": "rend", "limbs": "wings", "hide": "blood_scent", "tail": "siphon" },
  "trait": null,
  "stats": { "hp": 96, "power": 34, "guard": 15, "speed": 11, "poise": 60 },
  "bond": 0,
  "assignment": "squad",
  "lineage": ["chimera_0098", "chimera_0117"]
}
```

Wild creatures have `"second": null` and an empty lineage. Signature, immunity, jobs and tags are looked up from these fields rather than stored, so a balance change updates every creature.

## Your call

- Fights: mostly your orders, like FFT, or mostly gambits?
- Seasons: off for v1, as suggested?
- Is a knock-out enough sting, or do you want permadeath somewhere?
