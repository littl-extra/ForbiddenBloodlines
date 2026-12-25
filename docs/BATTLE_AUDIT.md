# Forbidden Bloodlines: battle and creature audit

> Status 2026-12-25 (overnight reconciliation): most of this
> audit has landed since it was written. Root, bleed,
> foe_poised, Siphon poise, Slipstream flag, manual Tail side,
> and venom synergy are fixed with tests. Miasma, Raptor,
> trails, Wings/Burrow/Pounce, Grove/Blaze scope, high
> ground, and hex facing now match DESIGN, and the exact
> rules live there. Briar/bog/fire tiles render with owner
> rings, pips, and the Everburn crown; Upheave grows the hex.
> Status, hide, heat/shield/poison, and rare-trait tells read
> on the body; signature triggers announce themselves. Three
> species per bloodline carry a stat lean and body plan; tier
> scales the body. Squad cap, hungry speed, gambit catalog
> (37 conditions, 8 actions) and the tier+bond line cap are
> in. Per-part sound and effect geometry, locomotion per
> limbs, capture/KO/stun arcs are in. Marsh Gas, Septic Bite,
> Ironroot, Plaguebearer, and Smoke Veil exact rules are now
> recorded in DESIGN instead of hiding in code.
>
> Compound AND/NOT gambit lines have since landed (foe
> clause binds to the named foe, ally/self/squad clauses gate
> on the field). Battle music and movement sound have since
> landed too: a quiet pulse under the fight that turns tense
> under half HP, and per-limbs step sounds counted from hexes
> really walked. The second-bloodline torso blend has since
> landed: torso proportions and skin tint carry the second
> bloodline at the genome ratio, crest stays dominant.
> Still open from this audit: endgame teeth
> (adaptive counters, territory defense,
> Spire mutators) are candidate text only, to lock with
> Micheal before building.
> Everything below is the original audit, kept as evidence.

Audited 2026-12-24 against `docs/DESIGN.md` (schema v2),
`docs/DECISIONS.md`, `docs/GAMBITS.md`, `src/battle.gd`,
`src/bloodlines.gd`, `src/creatures.gd`, `src/creature_body.gd`,
`src/creature_rig.gd`, with `main.gd` checked only where art,
animation, and sound live. Farm, fusion internals, and expedition
were out of scope except where battle touches them.

Marks: **[code]** verified in source, **[doc]** promised in a doc
with no code behind it, **[diverges]** code does something other
than the doc says, **[bug]** code contradicts its own intent.

Headline: the schema's skeleton is honestly built. All six
bloodlines, all 24 parts, all 21 signatures, matchups, poise,
capture, CT, and gambits exist and mostly match the tables. The
gaps are concentrated in status plumbing (two statuses do not
work), tail-target semantics, synergy completion, species
variety, and presentation: every part has a silhouette, but
almost nothing has its own animation, effect, or sound yet.

## 1. Schema promises vs code

### Verified as promised [code]

- **Matchup wheel.** `bloodlines.gd:matchup` beats next two,
  loses to previous two, even opposite. Damage x1.25/x0.75,
  poise x1.75/x0.5, applied from the head part's bloodline
  against the defender's dominant only.
- **24 parts table.** Every head/limbs/hide/tail exists in
  `PARTS` with slot, bloodline, and reach (Ember Lob 4, Bile
  Spit 3, Vine Lash 2, Mark 5, tails 3). Weakness never comes
  from parts.
- **Second-bloodline immunity.** All six, including Shell
  push/pull immunity checked in both `_push` and `_pull`, Gale
  Shock immunity inside `_shock`, the rest in `apply_status`.
- **CT.** Ready at 100, head 100, tail/wait/Net 50,
  `shift_ct()` goes negative to a -50 floor, so Tar Pit and
  Shock penalties land in full after a turn. No action refunds
  its own cost (Tailwind +25, Alpha +20, Blood Furnace +40,
  Raptor +50 on a 100-cost head).
- **Base stats and wild rolls.** HP 67 / Power 24 / Guard 10 /
  Speed 10 / Poise 42; wild spawns roll each stat ±15%
  (`creatures.gd`), Speed included, and Speed never scales
  with tier anywhere in battle.
- **Damage and poise math.** Power x matchup x bonuses - Guard,
  minimum 1. Poise 20 per head hit, Ram 30, matchup-scaled,
  height-scaled. The 2-strong / 3-neutral / 5-weak break
  counts hold at base stats.
- **Height and facing.** Levels 0-3, +10% damage and poise per
  level above target capped at two levels, +25% from behind,
  Plating -25% from the front, Meteor doubles the height rate.
- **Crits.** 10% double damage, Rend 25%.
- **Passives.** Sap Skin 5%/turn, Pollen Puff 20%, Siphon
  heals what it deals, Blood Scent +25% under half HP,
  Slipstream -25% after moving (see stale-flag note below),
  Char Skin burns melee attackers, Ooze halves status
  durations rounded up.
- **Capture.** Filling hit cannot kill, stun loses the next
  turn, Net is quick at range 3 and sure, Warlord creatures
  refuse nets, hunter synergy extends the window to 2, own
  creatures KO for a day and wake at half HP. No permadeath.
- **Lock limits.** Shock and Tar Pit once between victim
  turns, one normal turn after a stun before poise refills
  (`stun_gate`), "once a round" implemented as once between
  the creature's own turns (Counterbite).
- **Gambit shape.** Tier + 1 lines read top down, Keep rule
  stops the squad hurting a stunned Keep, manual order
  overrides the program, result reports which line fired
  (`gambit_line`/`gambit_if`, shown by the think label).
- **Lookup, not storage.** Signature, immunity, jobs, and tags
  are derived from dominant/second/parts at read time.

### Broken or inert [bug]

1. **Root never blocks movement.** `act()` calls
   `_tick_statuses(u)` before moving, and the tick decrements
   Root 1 -> 0 and erases it. By the time `reachable()` checks
   for Root, it is gone. Vine Lash's control half does
   nothing; only its pull works. Fix: tick durations at end
   of the victim's turn, or exempt Root from the start tick.
   This also shortens every other status by a turn of
   presence (Mark and Smoke Veil lose their first victim
   turn of coverage the same way, less visibly).
2. **Bleed does nothing.** Rend applies it, Blood Furnace
   reads it, but no code deals the promised 10% on move.
   `move_unit` has no bleed check. Fang's head rider is a
   label until this lands.
3. **`foe_poised` reads a missing key.** `_gambit_target`
   uses `foe["max_poise"]`; the unit field is `poise_max`.
   Evaluating that condition errors. It sits in the Endgame
   watch program, so the ceiling demo hits it. One-word fix,
   needs a test.
4. **Siphon adds no poise.** Design promises 10 poise from
   the one damaging tail; `tail_skill` siphon deals HP
   damage and heals, no poise. Mire capture support is
   weaker than schema.
5. **Slipstream flag goes stale.** `moved_last_turn` is only
   written inside `move_unit`. A creature that moves, then
   next turn acts without `_move_toward` calling `move_unit`
   (already in reach), keeps the evasion forever. Reset the
   flag at the start of `act()`.
6. **Manual Tail order targets the wrong side.** `act(order)`
   sends "tail" at the preferred foe. Pollen Puff heals the
   foe, Tailwind feeds the foe CT, Smoke Veil protects the
   foe. Gambit ally lines route correctly; the player's own
   button does not. Tail needs a target-side table per part.
7. **Venom synergy is unwired.** 3 venom should tick poison
   twice; `_tick_statuses` has a `for i in range(1)` stub and
   a comment. `poison_source` tracking now exists (Plague-
   bearer uses it), so the blocker named in the comment is
   gone.

### Diverges from doc [diverges]

- **Miasma** spreads Poison on any head hit; doc says Shock
  spreads it. Current version is stronger and simpler; doc
  or code should concede.
- **Raptor** refunds 50 CT after a break; doc says "moves
  again." Close in tempo, not the same verb, and it stacks
  with a quick tail in a way a move would not.
- **Plaguebearer** spreads on any death while poisoned, not
  only poison kills. Probably fine, currently undocumented.
- **Marsh Gas / Septic Bite / Ironroot shield** numbers
  (10%/stack blast, 8%/stack pop, shield 10) are invented in
  code; the schema gives no numbers. They are balance values
  hiding in implementation.
- **Blast Hop / Rootstride / Slither** leave their tile only
  on the hex they left, not the path or landing. Seedstorm
  interpolates a straight line in offset coordinates, which
  is not the hex path actually walked.
- **Pounce** has no leap-onto-foe mechanic; it is generic
  movement with taller legs. **Wings** cannot cross briar
  (`_passable` checks briar before limbs) and pay bog cost,
  against "fly over anything." Burrow pays bog too.
- **Smoke Veil** is a status on one creature that makes
  ranged heads miss it entirely; doc reads like a tile/zone
  that blocks shots. Current version is a hard ranged
  immunity for 2 turns, much stronger.
- **Grove synergy** boosts Pollen Puff only; Sap Skin,
  World-Root, and Ironroot healing ignore it. **Blaze**
  extends Ember Lob burn only, not Blast Hop fire-tile burn
  or Firestorm burn.
- **`high_ground_in_reach`** always finds a target (the
  preferred foe) whether or not high ground is reachable, so
  the condition name lies; `take_ground` just biases the
  move. As the default program's last line it also means the
  plain fallback rarely runs.
- **Facing is cardinal on a hex grid.** Six neighbor
  directions collapse to four facings, so behind/front reads
  are approximate on diagonal approaches.
- **DECISIONS.md contradicts itself**: "fights run on
  gambits, auto-battle is the default" is superseded by
  "manual first" later in the same file, and the code now
  defaults Auto off. The early entry should be marked
  superseded. DESIGN.md's build order (three bloodlines
  first) is likewise historical; all six are in.

### Promised, not built [doc]

- **Squad size 4 growing to 6.** No cap anywhere in battle;
  expedition sends every squad-assigned creature. Demo fields
  3. The growth gate does not exist.
- **Hungry fights at -2 Speed.** No hungry field reaches
  battle.
- **Bond line** (+1 gambit line at full bond) and all
  progression gating: editor allows 6 lines and every
  condition at tier 1. Correct under build-the-ceiling, but
  the rationing layer is entirely future work.
- **Gambit catalog remainder**: 14 of 32 conditions and 5 of
  8 actions in code. Missing retreat/hold/advance actions,
  bleeding/marked/unmarked/unpoisoned conditions, terrain and
  tempo conditions, compound AND, NOT, named targets, squad
  conditions, patrol orders. GAMBITS.md also claims two
  special cases that the refactor removed: `ally_under_half`
  no longer checks tail type (a Mark tail will mark the ally,
  Siphon will fail on an unpoisoned ally), and
  `foe_poisoned` no longer routes to Siphon. The doc is stale
  there, not the code.
- **Endgame teeth** (adaptive Ascension counters, territory
  defense, Spire mutators) are candidate text in DECISIONS,
  no code. Warlord squads exist on the expedition side;
  battle treats them as ordinary units with a net refusal.
- **Tireless** trait has no battle effect (farm-side only,
  unverified here). Green Thumb is farm-only by design.

## 2. Creatures and parts gaps

- **One species per bloodline.** Ember Pup, Thorn Hare, Crag
  Turtle, Dusk Cat, Squall Jay, Bog Toad are the whole wild
  roster. No species stat lean, no second species per
  bloodline, so capture choice is bloodline choice only. The
  46,656-build space is real in fusion, but the wild inputs
  are six identical-stat templates with ±15% rolls.
- **Wild creatures are pure**: own four parts, no second, no
  signature, tier 1, 1-in-20 trait. Matches doc [code], but
  means dens never surprise; rare-trait hunting is the only
  variance and traits are invisible on the body.
- **No tier presence.** A tier 4 Apex is the same size,
  stats aside, as a tier 1 wild. Nothing on the body shows
  tier, signature, trait, bond, or assignment. The nameplate
  carries HP and flags only; poise is not shown on the body
  at all, which is the capture game's main meter.
- **Part identity is silhouette-only.** All 24 parts have a
  distinct primitive attachment [code], but torso is one
  sphere for five bloodlines (slither stretches it), head is
  one sphere plus attachment, legs are identical cylinders
  at four heights. Briar and Mire body colors are close
  greens; at phone scale, dominant read relies on the
  attachment, not the body.
- **Second bloodline accent is partial.** Hide and some
  attachments take accent color; torso and head stay dominant
  with a lightened shade. A chimera reads as dominant plus
  hat, not two parents blended. Jade Cocoon reference wants
  more.
- **Smoke Veil alpha does nothing**: `_mat` never enables
  transparency, so the smoke spheres render opaque grey.

## 3. Signatures and statuses

All 21 signatures have code paths [code], which is ahead of
the schema's own build order. Verified shape per signature in
section 1; remaining concerns are the invented numbers, the
Miasma/Raptor/Plaguebearer divergences, and presentation:
no signature has a visual tell, a log prefix is the only
announcement, and several (Heat Sink stacks, Ironroot shield,
Everburn permanent tiles) have state the player cannot see.
Shield pool is not on the nameplate; heat stacks are nowhere.

Statuses: Burn, Poison (3 stacks, source-tracked), Mark,
Shock, Smoke Veil work [code]. Root and Bleed are broken
[bug, above]. No cleanse exists, so `ally_statused` gambits
and Warlord poison races have no answer except immunity and
killing faster; the schema never promised one, but GAMBITS.md
drafts around it. Status icons do not exist; the log and
nameplate flags (KEEP/STUNNED/KO) are the whole readout.
Status damage stops at 1 HP on wild [code]; on player
creatures burn/poison can KO, which interacts with the
knockout sting as intended.

## 4. Terrain

- Levels 0-3 with seeded procedural plateaus, spawn columns
  capped low, same seed same field [code]. Upheave raises a
  tile in data, but the scene only recolors fire tiles;
  the raised hex mesh does not grow until a rebuild, so the
  most terrain-y tail skill is invisible when it lands.
- Fire tiles render (recolor). **Briar and bog tiles are
  invisible** in the scene; only `fire_tiles()` is exposed.
  Rootstride, Slither, World-Root, Wildfire, Overgrowth, and
  Seedstorm all paint terrain the player cannot see, and
  briar blocks movement invisibly. This is the biggest
  readability gap in battle right now.
- Fire does not spread into briar; bog does not put out fire
  [doc]. No water, forest, obstacle, or line-of-sight tiles;
  ranged heads shoot through everything except Smoke Veil.
- Tile duration ticks on the maker's turns [code] but nothing
  shows remaining turns, maker, or team ownership of briar.

## 5. Art and animation needs, per part

Current state [code]: primitive composer, five sockets
(Torso/Hide/Head/Limbs/Tail) under a procedural rig:
breathing squash, head bob/look, tail wag, limbs rock, hide
pulse, stun wobble, KO fall, attack lunge, hit shake and
flash, glide between hexes, damage floaters, think label.
Sockets pivot at the ground origin, not at joints, so head
rotation swings around the feet and limbs rock through the
floor; acceptable at current scale, wrong once bodies grow.

Needs, in dependency order:

- **Joint pivots** for Head and Tail sockets, and per-leg
  pivots, before any walk cycle. Everything below assumes it.
- **Locomotion per limbs part**: Wings hover/flap cycle and
  landing, Blast Hop hop arc with fire trail, Burrow sink/
  surface, Rootstride root-step growth, Pounce crouch-leap,
  Slither sine undulation (currently a stretched sphere that
  glides). Today all six glide identically.
- **Head attack per head part**: Ember Lob arcing projectile,
  Vine Lash extending vine plus pull drag, Ram charge with
  head-down, Rend slash arcs, Arc Beak lightning snap, Bile
  Spit glob arc. Today every head is the same lunge; ranged
  heads lunge at empty air.
- **Tail cast per tail part**: Smoke Veil billow (with real
  transparency), Pollen Puff burst over ally, Upheave ground
  rise animation, Mark target reticle, Tailwind gust lines,
  Siphon drain beam. Today: same lunge, no effect geometry.
- **Hide passives**: Char Skin ember flicker and retaliation
  flare, Sap Skin drip/regen motes, Plating front flash on
  reduced hit, Blood Scent nose-up near wounded foes,
  Slipstream afterimage while evasive, Ooze drip and status
  shrug-off. None exist; passives are silent.
- **Signature tells**: one readable effect each is 21 items;
  minimum viable is a colored burst plus name floater on
  trigger, with persistent tells for Heat Sink stacks,
  Ironroot shield ring, Everburn permanent flame, Tar Pit
  drag lines, World-Root briar ring (needs briar rendering
  first).
- **Status presentation**: burn flames, poison bubbles, bleed
  drip, root vines on legs, shock arcs, mark reticle, smoke
  shell, stun stars. Plus poise bar over wild creatures and
  shield/stack pips on the nameplate.
- **Body plans**: at least torso/head variation per
  bloodline so species reads before attachments; tier scale
  or ornament; trait tell (Quickblood lean, Stonebelly
  bulk); second-bloodline blend on torso pattern, not only
  accent attachments.
- **Capture/KO beats**: net mesh throw and wrap, captured
  shrink/hop, KO stars and day-count, poise-break shatter
  moment. The Net currently is a tone and a NETTED floater.

## 6. Sound needs, per action

Current state [code]: one `AudioStreamPlayer`, three
synthesized sine tones in `main.gd`: head (low drop), tail
(rising), net (high rise). No music, ambience, UI sounds, or
per-part identity; one player means simultaneous events cut
each other off.

Needs:

- **Per head part**: Ember Lob launch and splash, Vine Lash
  whip, Ram thud, Rend slash, Arc Beak zap, Bile Spit splat.
  Crit variant and poise-break crack on top.
- **Per tail part**: veil hush, pollen chime, upheave rumble,
  mark ping, tailwind whoosh, siphon drain.
- **Movement per limbs**: wing flaps, hop boing-burn, burrow
  dig, root creak, pounce spring, slither slide. Quiet, but
  locomotion is half the life read.
- **Reactions**: hit thud by damage size, shield absorb,
  char-skin flare, counterbite snap, status ticks (burn
  crackle, poison bubble), stun wobble, KO fall, capture
  net whoosh plus success sting, Keep-flag set.
- **Turn/UI**: actor-ready tick, gambit line fire (subtle,
  pairs with think label), manual order confirm, editor
  tap, march popup, End Day, fusion confirm. Battle ambience
  and a music loop are absent entirely; decide if the
  ceiling includes them before rationing.
- **Plumbing**: polyphonic playback (player pool), volume
  and mute setting, and a sound-event hook in the battle
  result dictionary. Today `act()` returns kind/target/
  damage only; crit, miss, break, heal amount, and status
  applied are computed and thrown away, so the scene cannot
  sonify or animate them without re-deriving.

## 7. Prioritized build order

1. **Fix the lying rules** (small, high trust): Root tick
   timing, Bleed on move, `foe_poised` key, Siphon poise,
   Slipstream flag reset, manual Tail target side, venom
   synergy. Add a regression test per fix; current suites
   (battle 84 checks, signatures 27) cover none of these.
2. **Make state visible**: briar/bog tile rendering, upheave
   mesh growth, poise bar on wild, status icons, shield and
   heat-stack pips. Battle cannot be perfected while its
   main meter and two terrain types are invisible.
3. **Result dictionary as event stream**: crit, miss, break,
   heal, statuses applied, signature fired, tiles changed.
   Animation and sound both key off this; build it before
   either.
4. **Joint pivots, then locomotion** per limbs part, then
   head/tail attack geometry per part. This is the lifelike
   pass Micheal named; it is also the largest art block.
5. **Sound pool and per-part one-shots**, keyed to the event
   stream, plus UI/turn sounds. Synth tones are a fine
   placeholder timbre; identity per part is the gap.
6. **Signature and status presentation**: trigger burst plus
   name floater for all 21, persistent tells for stateful
   ones, status body effects.
7. **Species and body plans**: second species per bloodline
   with a stat lean, torso/head variation, tier ornament,
   trait tells, second-bloodline torso blend.
8. **Gambit catalog completion** in GAMBITS.md stage order
   (retreat/hold first, they unblock care lines), editor
   tail-mismatch warnings, and fixing the stale special-case
   claims in that doc.
9. **Squad cap and growth gate, hungry speed penalty**,
   when expedition progression is ready to ration them.
10. **Doc hygiene**: mark superseded DECISIONS entries,
    record invented signature numbers in DESIGN, decide
    Miasma/Raptor/Plaguebearer as designed or fix code.

Items 1-3 are correctness and readability; nothing visual
closes on top of rules that lie. Items 4-6 are the art and
sound ceiling. Items 7-9 are content depth. Item 10 keeps
the next audit shorter than this one.
