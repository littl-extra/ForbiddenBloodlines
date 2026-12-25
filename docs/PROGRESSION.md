# Forbidden Bloodlines: progression

Micheal, 2026-12-25: start small, grow from there. Get a
handle on progression before continuing, whole loop.
This doc is the one map. VISION says why, DESIGN says
what, DECISIONS says locked calls, GAMBITS/FARM say
their systems. This says in what order the player
earns them, what is code, what is draft, what is
missing. Update it when a gate lands or moves.

## The loop

Capture by hand. Feed what you caught. Put workers on
chores. Claim nodes that pay daily. Fuse bloodlines
into stronger tiers. Beat Warlords, climb the Spire.
Every stage hands one manual job to automation and
opens one new manual job. Nobody watches a battle
they have already solved; nobody is handed a system
they have not earned.

## Stages

### Stage 0: Hands (day one)

Three starters, manual Move then Act, tap blue tile,
tap foe, Head/Tail/Keep/Net/Wait. No gambits, no
Auto. Farm by hand: walk the actor, tend plots,
collect eggs, queue Kitchen. Map: march by hand,
fog, nearest den, three nets in pantry, craft more. Not meant to win
them all; smart positioning is the edge.
Code: gambits/Auto hidden until first capture,
manual move, walkable farm, 200x200 fogged map.

### Stage 1: First capture, first worker

Capture joins roster: gambits and Auto unlock
(FFXII shape, ON/OFF lines, priority reorder).
Assign workers: chores leave your hands one job at
a time (Briar farms, Mire waters, Gale mills, Kiln
cooks, Shell hauls, Fang hunts/guards). Claim first
farmstead/sawmill/mine: daily yields, raids if
unguarded. Bond grows by feeding favorites.
Code: unlock, jobs, nodes, raids, guarding, bond.
Draft: gambit condition/action earn sources beyond
line cap (tier + 1, +1 full bond).

### Stage 2: Fusion

Full-bond pair fuses: meal picks dominant, parts
chosen, exact preview, lineage codex. Tier 2, second
bloodline, signature. Forbidden pairs need Heirloom
Core. Squad cap grows with strongholds (4, +1 each,
max 6). Deeper gambits: compound AND/NOT clauses.
Code: fusion, signatures 21, squad cap, compound.
Missing: fusion part picker UI, condition/action
gating in editor (catalog open once unlocked).

### Stage 3: Territory

Both strongholds claimed, Spire unlocked. Warlord
squads (swarm, artillery wall) cannot be netted.
Guard coverage matters at distance. Auto-farm
patrol teams: march/fight unwatched, report
resources/kills/captures, stop on KO/nets/food.
Code: strongholds, Spire gate, guarding.
Missing: patrol/auto-farm ceiling system, then
ration it. Travel days at 200x200 are the cost.

### Stage 4: Spire and Ascension

Spire win pays Pristine Catalyst + Heirloom Core,
Ascension count rises. Tier 3/4 fusion, Apex and
forbidden signatures, six-line gambit programs.
Endgame teeth, gated on Micheal's lock: adaptive
Warlords, territory defense, forbidden fusions
opening mechanics, seasonal mutators. Not built
unasked.
Code: Spire rewards, tier math, line cap 6.
Missing: teeth. This is the lock that matters most.

## Gate table

| System | Earned by | State |
|---|---|---|
| Gambits + Auto | first capture | code |
| Gambit lines | tier + 1, +1 full bond | code |
| Compound clauses | (open) | code, ungated |
| Conditions/actions catalog | (open) | code, ungated |
| Worker jobs | roster beyond squad | code |
| Node yields | claim node | code |
| Guarding | Fang worker post | code |
| Fusion | full bond pair | code |
| Forbidden fusion | Heirloom Core | code |
| Squad cap 5/6 | strongholds | code |
| Spire | both strongholds | code |
| Patrol auto-farm | ? | missing |
| Endgame teeth | Ascension | unbuilt, Micheal lock |
| Seasons | after automation proven | off v1, locked |

## Start small rules

- UI shows only earned systems. Locked reads as a
  goal with its earn source, never dead buttons.
- Farm starts a yard, grows to empire: plots,
  stations, workers, then territory pays it.
- Map starts fog and one den in reach; continent
  reveals by marching.
- Fight starts hands and positioning; programs
  come later.
- Every gate is a removal from a proven whole
  (build ceiling, then ration), never a promise.

## Audit gaps (failure log FB-20..24, 2026-12-25)

- FB-20 P0: gambit catalog ungated at first capture,
  37 conditions/8 actions/AND-NOT all editable.
  Micheal lock: ladder or open catalog.
- FB-21 fixed: workers were assignable day one,
  now gated behind first capture.
- FB-22: farm full-size day one, no growth gates.
  Open lock 4.
- FB-23: Lab/Cards/Farm doors open fresh, nodes
  claimable any order reach allows, objective is
  advice not gate. Only Spire hard-gated.
- FB-24: stale docs being corrected.

## Open locks for Micheal

1. Gambit condition/action earn sources (GAMBITS.md
   draft ladder) or keep catalog open after unlock.
2. Patrol auto-farm earn point and stop rules.
3. Endgame teeth pick.
4. Farm growth gates: plot/station expansion costs.

## Visual progression (art lane, 2026-12-25)

Beauty is not rationed, prestige is. Title plate,
logo, painted skins, 24 part silhouettes show full
quality minute one: hook and identity. Rationed:
gold on creatures, crowns, apex marks, emblem
density, farm dressing, map reveal, weather
richness, icon density, emissive. Destination
always visible (Spire on every horizon, finished
homestead beyond the fence, lab ring) while the
player owns only the small version. Aspiration
visible, ownership earned. Small farm in front of
big painted farm, small creature under big Spire,
sparse UI under rich logo.

- Minute one: no gold except logo/UI trim, no
  forbidden/apex marks. They must mean something
  when they first appear.
- First capture: card frame and emblem are the
  first earned surface, not HUD spray.
- Farm: dressing grows with buildings, stage edge
  expands, workers visible is progression watched.
- Map: fog is progression visible, explored
  saturates, unexplored stays darkest.
- Fusion: foreign parts own colors, pattern bleed
  by ratio, tier reads size then material,
  forbidden gold is midgame prestige spike, apex
  double ring endgame only.
- Automation: UI density grows with systems,
  sparse manual early, dense automated late.
- Weather rationed late/per region, early air
  clean for readability.
- Spire: silhouette becomes destination, indigo
  deepens, gold dominates, richest dressing.

Creature progression, three tracks: XP/level 1-10
(fights pay, +3% stats per level, speed never
scales, code 2026-12-25), bond 0-3 (feeding
favorites, gates fusion), tier 1-4 (fusion, gates
gambit lines and job rank). Level is the daily
track, bond the relationship track, tier the
bloodline track.
