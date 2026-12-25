# Forbidden Bloodlines: gambit catalog

Drafted 2026-12-24. Doctrine from `docs/DECISIONS.md`: manual
first, automation earned, gambits are progression like Final
Fantasy XII, and we build the ceiling first, then ration it.
This file is the ceiling: the full endgame catalog. Progression
gates are removals from this whole, never promises.

Status marks: **[code]** exists in `src/battle.gd` today,
**[draft]** catalog only, not yet implemented or not yet gated.

## How a gambit reads

One line is three parts:

```
IF <condition>  ->  DO <action>  [target rule]
```

Lines read top down. The first line whose condition finds a
target fires. If no line fires, the creature falls back to the
plain default under the lines: head attack on the preferred foe
**[code]**. A manual order always overrides the whole program
for that turn **[code: `act(actor, order)`]**.

Target preference inside a condition, unless the line says
otherwise **[code: `_preferred_foe`]**:

1. Keep-flagged foe first (capture intent).
2. Marked foe.
3. Lowest HP fraction (focus fire finishes targets).
4. Nearest.

Hard rules no gambit can break **[code]**:

- Once the Keep foe is stunned, the squad stops hurting it.
  Head lines retarget or wait. Only the Net line touches it.
- Nets only fire on a stunned Keep foe, only for the player
  team, only while nets remain. Warlord creatures refuse nets.
- Lock caps hold: Shock and Tar Pit land once between a
  victim's turns, a stunned creature gets one normal turn
  before its poise can fill again, no action refunds its cost.

## Line counts: tier and bond

Base lines come from tier, per the design doc: tier + 1
**[code: `default_gambits` slices to tier + 1]**.

| Creature | Base lines | With full bond (3) | Notes |
| --- | --- | --- | --- |
| Tier 1 wild/starter | 2 | 3 | Manual era. Lines exist, Auto does not. |
| Tier 2 fusion | 3 | 4 | First real program. |
| Tier 3 fusion | 4 | 5 | Needs Pristine Catalyst to make. |
| Tier 4 Apex/forbidden | 5 | 6 | Endgame program. Two tier 4s cannot fuse. |

Bond bonus **[code: `Battle.gambit_line_cap`]**: full bond
(3, the fusion threshold) adds one line. The creature trusts
you with one more standing order. Losing bond never deletes a
written line; it greys out in the editor and does not fire
until bond returns. The editor stops adding at the cap and
names what earns more: full bond, then fusion tier.

Squad size grows 4 to 6 (design doc), so an endgame team runs
up to 36 lines of standing orders. That is the program.

## Unlock ladder: manual to full program

Gates are earned in play. Exact earn sources are proposals to
lock with Micheal; the shape is the doctrine.

### Stage 0: Hands (game start)

- No Auto toggle. Every player turn waits for an order:
  Head, Tail, Net, Wait **[code]**.
- Keep flag available from the first fight: intent before
  automation. **[code]**
- The player learns poise, matchups, height, and the Net
  window by hand. Nothing is solved yet, so nothing is skipped.

### Stage 1: First standing order (first capture)

Unlocks the Auto toggle and one condition family:

- `always_nearest -> head` ("attack nearest") **[code]**
- `stunned_keep_foe -> net` ("net the Keep") **[code]**

This is the FFXII moment: the two lines every capture run
wants, earned by doing one capture by hand.

### Stage 2: Focus (first node claimed)

- `foe_weakest -> head` (focus fire) **[code]**
- `foe_weak_to_head -> head` (matchup hunting) **[code]**
- `foe_adjacent -> head/tail` (punish what reached you) **[code]**
- Action: `retreat` (move away, then wait) **[code]**

### Stage 3: Care (first worker assigned / first fusion)

- `ally_under_half -> tail` (heal, tailwind, veil) **[code]**
- `ally_under_quarter -> tail` **[code]**
- `self_under_half -> tail/retreat` **[code]**
- `ally_ko_risk -> tail` (ally poise near full) **[code]**

### Stage 4: Status play (first stronghold claimed)

- `foe_poisoned -> head/tail` (Siphon feeds here) **[code]**
- `foe_burning -> head` **[code]**
- `foe_rooted -> head` **[code]**
- `foe_bleeding -> head` **[code]**
- `foe_marked -> head` **[code]**
- `foe_unmarked -> tail` (Mark tail applies the focus) **[code]**
- `foe_unpoisoned -> head` (Bile Spit spreads instead of stacks) **[code]**
- `ally_statused -> tail` (Pollen Puff is the cleanse tail: heal plus every harmful status off) **[code]**

### Stage 5: Poise and capture craft (both strongholds / Spire open)

- `foe_poised -> head` (poise over 70%, finish the break) **[code]**
- `foe_stunned -> head` (punish a non-Keep stun) **[code]**
- `keep_foe_poised -> tail/wait` (hold damage, let the breaker work) **[code]**
- `keep_foe_healthy -> head` (work the Keep only while it can take it) **[code]**
- `no_nets_left -> head` (stop holding back, take the meat) **[code]**
- `rare_trait_foe -> mark/head` (hunt the 1-in-20) **[code]**

### Stage 6: Terrain and tempo (first Warlord beaten)

- `high_ground_in_reach -> take_ground` **[code]**
- `foe_on_high_ground -> tail/retreat` (deny the height bonus) **[code]**
- `foe_on_fire_tile -> wait` (let the tile work) **[code]**
- `foe_in_briar -> head` (briar holds them, hit them) **[code]**
- `ally_next_turn_soon -> tail` (Tailwind into a combo) **[code]**
- `foe_next_turn_soon -> tail` (Shock/Mark before they act) **[code]**
- `self_on_fire_tile -> retreat` **[code]**

### Stage 7: Full program (Ascension)

- Compound conditions: one AND clause and one NOT clause per
  line (`foe_poisoned AND foe_poised -> tail`) **[code]**. A foe
  clause binds to the very foe the line names, never a second
  foe supplying the other half; ally, self, and squad clauses
  read the field as a gate. The editor writes the clause on
  its own row under the line, the think label reads the whole
  sentence, and Siphon is sound when the AND clause names
  poison. Unknown or always-true clauses warn in plain words.
- Named targets: a specific bloodline, signature, or role
  (`foe_is_gale -> head`) **[draft]**; `foe_is_warlord` **[code]**
- Squad conditions: `ally_count_down`, `foes_outnumber_us`,
  `only_keep_left -> wait` **[code]**
- Patrol orders (map layer, same editor): auto-farm teams
  march, fight dens, net Keeps, and come home on low HP or
  full bags without being watched **[draft]**

## Condition catalog

| Condition | Meaning | Status | Stage |
| --- | --- | --- | --- |
| `always_nearest` | Nearest living foe | code | 1 |
| `stunned_keep_foe` | Keep foe is poise-broken | code | 1 |
| `foe_weakest` | Preferred foe (Keep, Mark, lowest HP, nearest) | code | 2 |
| `foe_weak_to_head` | Foe weak to my head part's bloodline | code | 2 |
| `foe_adjacent` | Foe within 1 hex | code | 2 |
| `ally_under_half` | Ally below 50% HP | code | 3 |
| `ally_under_quarter` | Ally below 25% HP | code | 3 |
| `self_under_half` | I am below 50% HP | code | 3 |
| `ally_ko_risk` | Ally poise over 70% | code | 3 |
| `foe_poisoned` | Foe has Poison | code | 4 |
| `foe_burning` | Foe has Burn | code | 4 |
| `foe_rooted` | Foe has Root | code | 4 |
| `foe_bleeding` | Foe has Bleed | code | 4 |
| `foe_marked` | Foe has Mark | code | 4 |
| `foe_unmarked` | Foe without Mark | code | 4 |
| `foe_unpoisoned` | Foe without Poison | code | 4 |
| `ally_statused` | Ally carries a harmful status | code | 4 |
| `foe_poised` | Foe poise over 70% | code | 5 |
| `foe_stunned` | Any foe poise-broken | code | 5 |
| `keep_foe_poised` | Keep foe poise over 70% | code | 5 |
| `keep_foe_healthy` | Keep foe above 50% HP | code | 5 |
| `no_nets_left` | Net count is zero | code | 5 |
| `rare_trait_foe` | Foe carries a rare trait | code | 5 |
| `high_ground_in_reach` | Better tile reachable this move | code | 6 |
| `foe_on_high_ground` | Foe on a higher level than me | code | 6 |
| `foe_on_fire_tile` | Foe standing in fire | code | 6 |
| `foe_in_briar` | Foe standing in briar | code | 6 |
| `ally_next_turn_soon` | Ally acts within 25 CT | code | 6 |
| `foe_next_turn_soon` | Foe acts within 25 CT | code | 6 |
| `self_on_fire_tile` | I am standing in fire | code | 6 |
| compound AND / NOT | One AND and one NOT clause per line, foe clause binds to the named foe | code | 7 |
| named targets | Bloodline or role targets beyond warlord | draft | 7 |
| squad conditions | Counts, outnumbered, only Keep left | code | 7 |

## Action catalog

| Action | Meaning | CT | Status |
| --- | --- | --- | --- |
| `head` | Move into reach, head attack | 100 (50 if only advancing) | code |
| `tail` | Move into reach, tail skill | 50 | code |
| `net` | Move to range 3, throw Net | 50 | code |
| `take_ground` | Move preferring height, then head | as head | code |
| `wait` | Hold position, quick turn | 50 | code |
| `retreat` | Move away from foes, then wait | 50 | code |
| `hold` | Stay exactly here, wait (Ironroot stillness) | 50 | code |
| `advance` | Move toward target without attacking | 50 | code |

Tail skills by bloodline (design doc): Smoke Veil (Kiln),
Pollen Puff heal and cleanse (Briar), Upheave (Shell), Mark (Fang),
Tailwind +25 CT (Gale), Siphon drain (Mire). A tail line only
makes sense with the tail that serves it; the editor should
warn, not block, when a line and a tail disagree. The editor
shows the core's `gambit_line_warning` under the lines, and
`act()` skips a line that cannot fire as written (mismatched
tail side, Siphon without poison, Net without a stunned Keep)
and reads on, so a bad line never heals a foe, marks an ally,
or claims the think label for a fallback **[code]**. Compound
AND and NOT clauses landed as above **[code]**; patrol orders
remain **[draft]**; named and squad
conditions landed as `foe_is_warlord`, `only_keep_left`,
`foes_outnumber_us`, and `ally_count_down` **[code]**.

## Default program today

What a creature ships with before the player edits anything
**[code: `default_gambits`, sliced to tier + 1]**:

1. `stunned_keep_foe -> net`
2. `foe_weak_to_head -> head`
3. `ally_under_half -> tail`
4. `foe_poisoned -> head`
5. `high_ground_in_reach -> take_ground`

Fallback under the lines: `head` on the preferred foe.

## Example endgame programs

### Capture team (net the rare one, hurt nothing you keep)

Breaker (Shell/Fang, Ram head, Mark tail), tier 3, full bond:

1. `stunned_keep_foe -> net`
2. `rare_trait_foe -> tail` (Mark the prize)
3. `keep_foe_poised -> head` (finish the break personally)
4. `foe_weak_to_head -> head`
5. `foe_weakest -> head`

Holder (Briar/Mire, Vine Lash, Pollen Puff), tier 3:

1. `stunned_keep_foe -> net`
2. `keep_foe_poised -> wait` (do not steal the break, do not kill)
3. `ally_under_half -> tail`
4. `foe_rooted -> head`
5. `foe_weakest -> head`

Netter (Gale, Wings, Tailwind), tier 2:

1. `stunned_keep_foe -> net`
2. `ally_next_turn_soon -> tail` (feed the breaker CT)
3. `foe_weak_to_head -> head`
4. `always_nearest -> head`

The hard Keep rule backs all of this up: even a badly written
program cannot kill a stunned Keep.

### Farming team (patrol, unwatched)

Patrol orders **[draft]** wrap the battle program: march the
den circuit, fight what respawned, net Keeps, return home when
any member drops under a third HP or nets run out. Battle
lines stay simple because nobody is watching:

Fang/Gale hunter, tier 3:

1. `stunned_keep_foe -> net`
2. `foe_weakest -> head` (meat and loot, fast)
3. `foe_bleeding -> head` (Blood Scent finish)
4. `self_under_half -> retreat`
5. `always_nearest -> head`

Mire/Briar sustainer, tier 3:

1. `stunned_keep_foe -> net`
2. `ally_under_quarter -> tail`
3. `foe_unpoisoned -> head` (spread Bile Spit)
4. `foe_poisoned -> tail` (Siphon)
5. `foe_weakest -> head`

Speed is the point: quick tails, focus fire, no terrain
dithering. A farming team that needs watching has failed.

### Warlord counter team (the puzzle fight)

Against the aerial poison swarm (Gale/Mire Warlords): bring
Fang and Kiln heads, deny tempo, cleanse the poison race.

Kiln/Shell artillery, tier 4, full bond:

1. `foe_next_turn_soon -> head` (Ember Lob the one about to act)
2. `foe_above_me -> tail` (Smoke Veil against ranged)
3. `high_ground_in_reach -> take_ground`
4. `foe_weak_to_head -> head`
5. `foe_burning -> head`
6. `foe_weakest -> head`

Fang/Gale interceptor, tier 4:

1. `foe_is_gale -> head` (named target, stage 7)
2. `foe_stunned -> head`
3. `foe_poised -> head`
4. `ally_under_quarter -> tail`
5. `foe_marked -> head`
6. `always_nearest -> head`

Briar/Shell anchor, tier 3:

1. `ally_statused -> tail`
2. `ally_under_half -> tail`
3. `foe_adjacent -> head` (Vine Lash pull off the artillery)
4. `foe_rooted -> head`
5. `hold` (Ironroot stillness, shield the neighbors)

Warlord creatures cannot be netted, so capture lines come out
and tempo lines go in. Rewriting the program for the boss is
the gameplay; the fusion grind is how you earn the lines.

## Editor notes **[draft]**

- Locked lines show greyed with their earn source named
  **[code]**; locked conditions and actions wait on the
  unlock ladder above. Goals, not missing UI.
- One screen per creature: lines top down, drag to reorder,
  tap a line to change condition, action, or target rule.
- A "watch it think" replay: step a finished battle and see
  which line fired each turn. Debugging a program you wrote is
  the fun; the game should help you read it.
- Programs save per creature and can be copied to a sibling
  fusion, trimmed to that creature's line count.
