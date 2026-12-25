# Overnight polish queue

Micheal plays Christmas Day like a new player. Watchdog every
30 minutes, one verified slice per run, suites before pipe,
hashes reported. Still working at wake is the sign.

## Landed

- 6ef0529 title screen, ui_kit buttons, objective guide.
- 160db9b overnight queue and repo index (INDEX.json).
- 1923240 new player nav: lab doors on map and farm, battle
  victory panel, workers recall.
- 73bbac2 meal chain reachable, lab parent picker, fuse confirm.
- 39d3bf9 objective feasibility, title cancel, continue details.
- f7a714c title indent fix. ef7f59d CI boots every scene.
- Order truth (this run): Head/Tail buttons name the acting
  creature's real parts and disable off-turn; Net shows count
  and enables only on a flagged, stunned foe via the core's
  net_ready_foe rule (same rule act() fires on); Keep needs a
  tapped wild and explains itself; hint line names the next
  useful tap; NETTED floater only on a real capture. Suites
  266 exact (93/52/34/40/21/26), CI floor raised to match.

## Queue

1. Night report panel: who ate a favorite (+bond), who went
   hungry, yields, raids, dens respawned (NEW_PLAYER_AUDIT 20).
2. Roster panel from the map: HP, bond, assignment, species;
   honest map status line (audit 12).
3. Map button clarity: "Craft Net (1 wood, 1 fiber)", Fight
   disabled off-node with reason, late resources hidden until
   owned (audit 13). Objective node marker (audit 11).
4. Battle audit remainder: divergences in BATTLE_AUDIT.md.
5. Addon audit integrations (ADDON_AUDIT.md): Hero3D toolbox
   where it fits, runtime addons only in the shipped game.
6. Animation depth: capture net arc, KO/stun transitions,
   signature tells, per-tail animation, map warband march.
7. Sound depth: per-part one-shots, UI clicks, map ambience.
8. Responsive battle/title layout (audit 18); farm teaching
   (audit 19); lab display names (audit 21 remainder).
9. Auto-farm patrol ceiling, then progression rationing.

## Rules

- Manual first, automation earned, ceiling then ration.
- Everything 3D, portrait, fill screen, no void.
- Suites green and no SCRIPT ERROR before any push.
- Pipe only, verify phone HEAD and CI after.
