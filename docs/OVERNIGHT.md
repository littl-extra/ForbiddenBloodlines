# Overnight polish queue

Micheal plays Christmas Day like a new player. Watchdog every
10 minutes (Micheal retimed 2026-12-24), one verified slice per run, suites before pipe,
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
- Night report (audit 20): End Day on map and farm opens a
  panel naming who ate a favorite (+bond, meal named), who ate
  plain, who went hungry, node yields in words, raids, dens
  refilled, who woke. Core: expedition end_day now reports
  respawned/woke; game_state.night_report builds the text, no
  raw ids or dictionaries. Suites 273 exact (empire 28).
- Roster truth (audit 12): map status line now counts real
  states via game_state.roster_summary (marching / working /
  knocked out / hungry, only states that exist); cards name
  species and honest state via game_state.state_word (KO
  outranks assignment, job named, hungry flagged). Suites
  278 exact (empire 33).

- 93e1bc3 eyes-on menu fixes + MENU_AUDIT.md (parallel
  landing during this run, already piped).
- Map clarity (audit 11+13): pulsing gold objective ring and
  gold label on the node the objective names, one stage read
  shared by words and ring (game_state.objective_target);
  Fight disabled until a fight can start, status line names
  why it waits; Net button reads Craft Net with its cost;
  stone/cores/catalysts off the resource bar until first
  owned. Suites 284 exact (empire 39).

- Exit truth + title modals (menu audit 2,3,6): battle Map is
  now Retreat mid-fight with a confirm, resolved as driven off
  (netted stay yours, KO rests, nets spent count, no claim);
  finished fight reads Map; Watch Endgame demo exits to Title
  from both the top button and the victory panel. Title How to
  Play and New Game confirm are true modals: dim layer eats
  outside taps, panels never stack, buttons live inside their
  frames; How to Play now teaches march confirm and move.
  Suites 287 exact (empire 42), CI floor raised to match.

- Lab words (audit 21 remainder): Bloodlines.display_name +
  trait_line in core (meal/trait/immunity/job/item/part tables,
  unknown ids title-case); fusion missing-item errors and
  unstaffed warnings in words; lab status names meal, leading
  parent, immunity, trait with effect, stat deltas as HP 80
  (+13), fuse costs line; Meal button wide and labeled with the
  selected meal, Farm moved beside Map; Feed names every
  outcome (fed what, full bond, missing favorite and where to
  cook it). Suites 292 exact (fusion 39), CI floor raised.

- Terrain + smoke truth (battle audit 2 remainder): Upheave
  now grows the hex cliff and tile in place on refresh (was
  data-only, creature floated); body materials honor alpha,
  Smoke Veil status shows a translucent shell on the veiled
  creature; nameplate status flags read SMOKE VEIL, not raw
  ids. Suites 294 exact (battle 95), CI floor raised.

- Limbs + high ground truth (battle audit diverges): Wings
  fly over enemy briar and bog (still cannot land in enemy
  thorns, they land to end a turn); Burrow passes under bog
  at normal cost; ground limbs still pay both. The
  high_ground_in_reach gambit condition now names a real
  tile: reachable, higher than here, within head reach of a
  foe, so flat fields fall through to the plain fallback
  instead of firing take_ground every turn. take_ground
  picks the highest tile that still reaches. Suites 302
  exact (battle 103), CI floor raised to match.

- Trail + synergy truth (battle audit diverges): Blast Hop,
  Rootstride, and Slither paint every hex crossed, landing
  clean, along the Dijkstra path actually walked; Seedstorm
  sprouts that same walked hex path instead of a straight
  offset line. Grove healing +25% and Blaze burn +1 now run
  through single _heal/_apply_burn gates, so Sap Skin,
  Siphon, World-Root, Ironroot, Char Skin, Firestorm, Blood
  Furnace, and fire tiles (maker's squad) all count, not
  just Pollen Puff and Ember Lob. Suites 311 exact
  (battle 112), CI floor raised to match.

- Hex facing truth (battle audit diverges): facing is one
  of the six axial hex directions, not cardinal. A diagonal
  neighbor read front on even rows and side-on on odd rows;
  now front is the facing hemisphere and behind the opposite
  three on every row. Movement faces the last step walked,
  head/tail/net all face their target, body rotation comes
  from the core's facing_cartesian. Suites 318 exact
  (battle 119), CI floor raised to match.

- Miasma truth (battle audit diverges): poison spreads only
  when Shock actually lands, per DESIGN. _shock returns
  whether it landed; immunity and the once-between-turns lock
  both stop the spread, a plain head hit spreads nothing, and
  the spread now names itself in the log. Suites 322 exact
  (signatures 30), CI floor raised to match.

- Pounce + Raptor truth (battle audit diverges): Pounce
  leaps over bodies, enemy briar, and bog at normal cost,
  landing like a ground creature (never on a body, never
  in enemy thorns); one airborne rule shared with Wings,
  one bog step-cost rule for every limbs part. Raptor
  moves again after a poise break for real: a second move
  at once to the highest reachable tile nearest a foe, no
  CT refund; Root and bleed apply as on any move. Exact
  rules recorded in DESIGN. Suites 327 exact
  (battle 122, signatures 32), CI floors raised to match.

- Capture net arc (animation queue): the Net order now throws
  a visible gold ring-and-cords net on a real arc from thrower
  to prey, opening and spinning in flight, settling and fading
  on the catch; a failed net lands pale. The NETTED / NET
  FAILED verdict and its chime wait for the net to land instead
  of firing at the throw. Suites 330 exact (battle 125), CI
  floor raised to match.

- Per-part sound identity (sound queue): all twelve head and
  tail parts have their own pitch, length, slide and wave
  shape (Ram thud, Vine whip, Arc Beak zap, Rend noise slash,
  Smoke Veil hiss, Mark ping, Upheave rumble, Siphon drain),
  wired from the acting creature's real parts. Tone cache key
  now carries slide and wave; keying on pitch alone replayed
  the first cached slide. Denied orders buzz and Keep explains
  itself with a ping on flag, lower tone on clear, instead of
  silent taps. Suites 334 exact (battle 129), CI floor raised.

- Status body tells (battle audit 5/6 presentation): every
  status reads on the creature, not only the nameplate. Burn
  flames, poison bubbles, bleed drops, root vines on the legs,
  a spinning mark reticle overhead, stun/KO stars orbiting the
  head; shape and place differ so color is never the only
  signal. One apply_status_tells gate in creature_body owns
  the mapping (smoke shell included), rig animates each tell
  like its status, tells sit outside the rig so a KO fall
  never buries the stars. Suites 338 exact (battle 133), CI
  floor raised to match.

- Starter identity + jargon truth (audit 17+25): starters are
  their bloodline's first species by name with species/body
  plan set (Ember Pup, Crag Turtle, Squall Jay open the game;
  stats stay the even baseline, lean is a wild roll); title arc
  labels all six bloodlines under their creatures; battle strip
  reads Turn order with names only, unit card says Acts next,
  nameplate blocks labeled poise, log and synergy text say
  hurries/delays next turn instead of CT, How to Play teaches
  the turn order strip and Keep before Net. Suites 341 exact
  (battle 136), CI floor raised to match.

- Title route home + farm teaching (menu audit 1, audit 19):
  every scene now offers Title (map dock, farm bottom row,
  lab top row, cards top row); game_state.return_to_title
  saves first so Continue picks up exactly where the player
  left. Farm carries a persistent hint line (plot chores,
  workers, End day feeds) that action messages cannot
  overwrite. Suites 344 exact (empire 45), CI floor raised.

- Farm + lab kit truth (menu audit 2): homestead and fusion lab
  buttons now come from ui_kit like every other scene, no raw
  grey left in either. Farm station buttons print their cost
  (Stew / 2 Turnip) and disable when the pantry cannot pay, via
  core recipe_cost_line/can_queue_recipe, the same gate
  queue_recipe spends through. Eggs shows its count and disables
  at none waiting; Workers reads Assign/Recall workers by state.
  Lab status box stops above the parent row instead of sliding
  under it. Suites 354 exact (homestead 62), CI floor raised.

- Responsive battle + title (audit 18): stretch aspect is
  expand, so fixed pixels left void and ran text off-frame.
  Battle orders/pause/keep ride the bottom edge, victory,
  retreat and gambit panels center, card anchors bottom-right
  with its label inside, log sits on its own panel above the
  orders row (last four lines), title and hint wrap inside
  the frame (title fits right of the top buttons instead of
  starting mid-screen and overflowing). Title menu buttons
  center and ride the bottom, gift line anchors bottom,
  How to Play and confirm panels center. Identical layout at
  720x1280. Suites 359 exact (battle 141), CI floor raised.

- Responsive farm/lab/cards (audit 18 remainder): homestead
  station rows ride the bottom, right columns the right edge,
  night report centers with its label and Morning button
  anchored inside; lab orders and wide meal/parent buttons
  ride the bottom against their edges, status rides above
  them and wraps; monster card rides the bottom full width
  with its words and stat bars living inside the card (bar
  fill is a fraction of the track at any width), arrows and
  Map/Title ride the right, toggle centers on the bottom.
  Identical layout at 720x1280. Map title, objective, status and resource bar stretch with
  the frame and its right doors ride the right edge too, so
  no scene is left on fixed pixels. Suites 368 exact
  (homestead 65, fusion 41, expedition 42, empire 47),
  CI floors raised.

- Signature tells (battle audit 5/6, queue 3): a signature
  that actually did something now announces itself. Core
  records one event per creature per drain at every real
  trigger site (riders only when their condition lands,
  Heat Sink stack and spend, Meteor from height, Immovable
  front block, Raptor break, Counterbite, Seedstorm move,
  World-Root/Ironroot/Tar Pit end of turn, Plaguebearer
  spread); act() carries signature_events to the scene,
  which bursts an expanding ring in the second bloodline
  color, floats the signature name above the damage, and
  chimes. Conditional signatures that never fired stay
  silent. Suites 374 exact (signatures 38), CI floor raised.

- Map warband march (animation queue): the squad no longer
  teleports. Core path_to owns both the quoted cost and the
  road; move_to returns that path. The scene keeps the
  marching squad (squad assignment, awake, Fight's own gate)
  on a layer map rebuilds cannot respawn, lead walks the
  paid-for hexes facing travel, the file trails behind at
  fixed spacing and stands in that file at rest. Taps and
  Fight wait out the march. Suites 382 exact
  (expedition 50), CI floor raised, index rebuilt
  (56 files, 337 functions).

- Per-part effect geometry + tail cast animation (queue 3,
  battle audit 5): every head and tail part now shows itself,
  not only sounds like itself. Ember/Bile lob arcs, Vine and
  Arc Beak beams, Siphon beam drains target to actor, Ram/
  Smoke/Pollen bursts, Upheave ring, Mark ring drops on the
  prey, Rend slash cuts, Tailwind streaks. One part_effect
  table owns kind/color/dur; unknown parts throw nothing.
  Tails cast with their own rig motion (smoke crouch, pollen
  shake, upheave slam, mark point, tailwind lean, siphon
  pull) instead of the generic rear-up. Suites 388 exact
  (battle 147), CI floor raised to match.

- KO/stun transitions (queue 3): state changes are arcs, not
  teleports. One pure transition_pose in the rig owns them: KO
  staggers back, falls accelerating, lands with a squash and
  settle bounce, then slow shallow breathing with head and tail
  limp (down, not dead); waking pushes up with lift and a
  small overshoot; stun entry lurches and dips into the
  standing wobble; shaking a stun off is a decaying wiggle.
  Breathing scales with upright, re-asserting a state never
  restarts its clock. Sounds match the body: KO thud delayed
  to landing, stun wobble down, wake rise, shake-off ping, one
  pure state_tone table. Suites 153 battle, CI floor raised,
  index rebuilt (56 files, 343 functions).

- Capture struggle + victory hop (queue 3): captured prey no
  longer vanishes the instant the net is thrown. It stays on
  the field, quiet while the net flies, then thrashes against
  it with decaying strength (head and tail hardest, net ring
  holding then cinching shut, two rattle tones) and settles
  into a crouch before leaving; NETTED waits for the settle.
  Standing squad hops staggered on victory with a two-note
  fanfare; the knocked out rest. Pure capture_pose/victory_pose
  in the rig. Suites 398 exact (battle 157), CI floor raised,
  index rebuilt.

- Fusion reveal ceremony (queue 3): a confirmed fuse no
  longer swaps bodies in a blink. Parents step into the ring
  and fade as it flares gold, the preview child gathers small,
  then pops with spin, overshoot and hop through burst rings
  and motes in both bloodline colors, name overhead, rising
  arpeggio (extra gold note for a forbidden second bloodline).
  Orders lock during, child holds center stage after, first
  next order clears to a fresh pair and runs as tapped. Pure
  reveal_pose timeline. Also fixed a silent fuse failure:
  real fuse now requires the staged parents in the roster,
  and a refused confirm says why. Suites 406 exact
  (fusion 49), CI floor raised, index rebuilt
  (56 files, 353 functions).

- UI sound + map ambience (queue 4): one UiSound autoload
  hooks every Button as it enters the tree, so no scene
  wires its own click and no new button ships silent;
  disabled buttons stay quiet on their own. Backing-out
  words (Cancel/Back/Close/Retreat) click lower than
  moving-forward words. The expedition map breathes with
  sparse deterministic bird chirps under play; battle, lab
  and farm keep their own voices. Pure click_kind/
  click_tone/ambience_note tables, one press one click
  pinned. Suites 411 exact (empire 52), CI floor raised,
  index rebuilt.

- Locomotion per limbs + tier scale truth (queue 3, battle
  audit 5): all six limbs parts moved as one glide; now each
  owns its gait via one pure locomotion_pose in the rig.
  Wings hover always and lean in travelling, Blast Hop arcs
  and squashes on landing, Burrow stays low and waddles,
  Rootstride sways over planted steps, Pounce crouches then
  springs, Slither weaves with no bob. Also fixed a lying
  scale: tier and species-plan size sat on the Rig node and
  breathing overwrote it every frame, so an Apex idled at
  tier 1 size; base_scale is captured once and multiplied.
  Suites 415 exact (battle 161), CI floor raised, index
  rebuilt (57 files, 361 functions).

- Save hardening (addon audit 6+7): atomic_json and
  save_clean copied in from the toolbox. Saves write via
  temp file plus rename, so a crash mid-save leaves the old
  empire or the new one, never a torn file. Load parses
  safely and refuses torn or foreign saves without touching
  live state; junk fields (wrong-typed day, roster, inventory,
  explored, farm clock) fall back to fresh playable defaults
  or clamp, stations read as the name-to-record map they are.
  Suites 425 exact (empire 62), CI floor raised to match.

- Persistent state tells (battle audit 3): Heat Sink stacks
  and the Ironroot shield pool were invisible state; poison
  stacks were a word with no count. One apply_state_tells
  gate in creature_body owns them: ember pips orbit the
  shoulders, one per heat stack; a gold dome with a waist
  ring (not the grey smoke shell) sized by the shield pool
  and breathing in the rig; poison bubbles count stacks.
  Clamped to what the core can hold, hidden at zero.
  Nameplate agrees: SHIELD n, HEAT xn, POISON xn. Suites
  431 exact (battle 167), CI floor raised, index rebuilt
  (65 files, 367 functions).

- Hide passive tells (battle audit 5): the six hides were
  silent in the damage math; now each reads on the body while
  live. Core owns activation (battle.hide_passive_active):
  Slipstream only inside its evasion window, Blood Scent only
  while a living foe is under half (same threshold as the
  damage bonus), Char/Sap/Plating/Ooze only while standing.
  One apply_hide_tell gate; shape and place differ per hide
  (spine embers, rising sap motes, pale front guard on the
  side Plating protects, scent wisps reaching forward,
  translucent afterimage trailing behind, ooze drips at the
  flanks), rig animates each like its passive. Suites 440
  exact (battle 177), CI floor raised, index rebuilt
  (65 files, 368 functions).

- Tile tells (battle audit terrain remainder): painted hexes
  explain themselves. Core tile_tells lists every paint on a
  hex (fire, briar, bog can overlap; recolor used to hide all
  but one) with owner resolved through the maker; pure
  tile_tell_spec owns the read. Scene draws an owner ring per
  paint (gold yours, red theirs, shrinking so overlaps show),
  a glyph per kind (flame cone, thorn trio, bog disc and
  bubble), one pip per maker-turn left, and a tall crown on
  permanent Everburn fire instead of silent forever. How to
  Play teaches ring, pips, crown. Suites 446 exact
  (battle 182), CI floor raised, index rebuilt
  (65 files, 371 functions).

- Farm life (queue 3): workers work their chore instead of
  standing at it. One pure chore_pose in the rig: digging
  dips, pouring holds a lean and walks the row, milling
  pushes a circle, cooking stirs tight at the stove,
  hauling paces a line and turns at the ends, guarding
  scans planted. Hens peck in bursts and wander their spot,
  eggs stay put. The mill wheel turns only while grain is
  queued and oven smoke rises only while cooking, so motion
  means real work. Suites 456 exact (homestead 75), CI
  floor raised to match.

- Gambit catalog completion (battle audit 8): every drafted
  stage 3-6 condition now names a real target (ally KO risk,
  unmarked/unpoisoned, ally statused counting harm not the
  veil, Keep poised/healthy, no nets, rare trait, fire/briar
  tiles, acts-soon by turn counter, self on fire, warlord,
  only-Keep-left, outnumbered, ally down); 37 conditions,
  8 actions. Status and ally conditions pick the preferred
  foe / worst ally, not the first in list order. One
  tail_side table drives manual orders, gambit validation,
  and the editor: a line that cannot fire as written
  (mismatched tail, Siphon without poison, Net without a
  stunned Keep or nets) is skipped and the next line reads,
  think label stays honest, editor prints the warning under
  the lines. Retreat moves away from every foe and off fire,
  not just away from its named target. GAMBITS.md statuses
  corrected to match. Suites 477 exact (battle 203), CI
  floor raised to match.

- March preview + tap truth (new player audit 14): the march
  popup now says what a place holds before move is paid for
  it. One core read (expedition.node_preview) owns the words:
  den defenders with the Keep named, resource guards and
  daily yield, claimed/guarded/raided state, empty den
  respawn count, stronghold warlords with squad and first
  core prizes, Spire seal or pay, rough ground double cost.
  The fixed bottom 460px tap dead zone is gone: a tap is
  eaten only by a visible control actually under it
  (buttons, resource bar, popup, report panel), so lower
  map hexes march again. Suites 495 exact (expedition 68),
  CI floor raised to match.

- Tile + Tireless truth (battle audit terrain/trait remainder):
  DESIGN promised fire spreads into briar, bog puts out fire,
  and Tireless eats every other day; none of the three ran.
  One paint_tile gate now owns every tile paint (trails,
  Seedstorm, Ember Lob, Everburn, Wildfire, Overgrowth,
  World-Root): bog erases fire on its hex, Everburn included,
  fire will not take on bog, fire ignites the connected briar
  patch it touches except wet briar in bog, which breaks the
  chain, ignited fire is ordinary two-turn fire owned by the
  fire maker so the Everburn cap holds, briar planted beside
  fire catches. Exact rules recorded in DESIGN, How to Play
  teaches spread and dousing. Tireless rests the day after a
  day it actually ate: no meal, no bond, not hungry, meal
  freed for the next mouth, night report names the rest; a
  hungry Tireless stays due instead of resting empty, and
  hungry now slows every creature in battle, Tireless value
  is the skipped meal, not speed immunity. Suites 508 exact
  (battle 210, homestead 80, empire 63), CI floors raised.

- Gambit line cap truth (GAMBITS.md table vs editor): the
  editor let any creature write 6 lines while the design
  table says tier + 1, full bond +1. One core read
  (Battle.gambit_line_cap) now owns it: battle reads only
  earned lines, written lines past the cap stay, grey out
  locked in the editor, and do not fire; Add stops at the
  cap; the editor names the goal (full bond, fusion tier).
  Endgame demo carries full bond so its 6-line ceiling
  program is legal. Unlock ladder gates stay draft for
  Micheal to lock. Suites 513 exact (battle 215), CI floor
  raised.

- Trait tells + filling-hit truth (battle audit remainder):
  a rare trait was invisible until the card after capture;
  now each of the six reads on the body at all times (swept
  fins, stone belly plates, gold stride bands, voice rings,
  back sprout, pale crescent; shape and place differ), the
  battle plate names it, How to Play teaches the hunt. One
  apply_trait_tell gate; air-hung tells drift in the rig.
  Also a lying capture rule: Septic pop and Marsh blast
  rider damage could kill on the poise-filling hit, which
  DESIGN promises cannot kill. Riders now take a nonlethal
  gate on that hit (prey left at 1 HP, Marsh neighbors still
  take theirs). Marsh/Septic/Ironroot/Plaguebearer/Smoke
  Veil exact numbers recorded in DESIGN; BATTLE_AUDIT.md
  carries a reconciliation banner naming what landed and
  the still-open remainder (cleanse, compound gambits,
  endgame teeth, battle music/movement sound, torso blend).
  Suites 519 exact (battle 219, signatures 40), CI floors
  raised, index rebuilt (65 files, 385 functions).

- Cleanse tail (battle audit remainder): ally_statused
  gambit lines pointed at a cleanse that did not exist.
  Pollen Puff is now the cleanse tail: heal 20% plus every
  harmful status (burn, poison, bleed, root, mark) washed
  off, Smoke Veil kept. One HARMFUL_STATUSES list owns both
  the condition count and the cleanse, so they cannot
  disagree; CLEANSED floater and log line name it. DESIGN
  and GAMBITS record the exact rule; audit banner updated.
  Suites 523 exact (battle 223), CI floor raised.

- Compound gambit lines (battle audit remainder, stage 7):
  a line may carry one AND clause and one NOT clause. A foe
  clause binds to the very foe the line names (poisoned AND
  poised is one foe both, never two foes each half); ally,
  self, and squad clauses read the field as a gate. Editor
  clause row under each line (mode flips AND/NOT, tap cycles
  the clause condition and past the last removes it), think
  label reads the whole sentence via gambit_line_text, Siphon
  sound when the AND clause names poison, Mark warns on an
  AND-marked foe, unknown or always-true clauses warn plainly.
  Endgame demo program carries a compound line. Suites 534
  exact (battle 234), CI floor raised, index rebuilt.

- Battle pulse + movement sound (battle audit remainder):
  battles are no longer silent between part sounds. A quiet
  sixteen-step root pulse runs under the fight, stops on
  pause and the moment a winner is decided, and adds an
  off-beat ping when a squad member drops under half, so
  danger is audible. Movement sounds like the limbs doing
  it: wings flap, Blast Hop boings, Burrow scrapes,
  Rootstride knocks, Pounce springs, Slither hisses, one
  step per hex the core says was really walked (detours
  counted, shoves not steps, waiting silent), alternate
  steps lower. Advance and retreat finally have a voice.
  Suites 540 exact (battle 240), CI floor raised.

- Second-bloodline torso blend (battle audit remainder):
  a chimera's second bloodline read only as spots, belly,
  and accents on a purely dominant body. Torso proportions
  now lerp from the dominant build toward the second's at
  the look genome pattern_ratio (0.34), and skin tint lerps
  at half that ratio so neither color muddies past reading.
  Crest stays the dominant's alone; pure creatures keep the
  dominant build and color exactly; stray ratios clamp.
  One torso_scale and one body_tint gate in creature_body;
  exact rules recorded in FUSION_LOOK. Endgame teeth stay
  candidate text in DECISIONS, to lock with Micheal, not
  built unasked. Suites 546 exact (battle 246), CI floor
  raised, all six scenes boot clean.

- Title border + haptics (addon audit sequence 1-2):
  title_border and haptics copied verbatim from the Hero3D
  toolbox. The front door wears a gold vine frame with indigo
  gems over the arc, under every control and modal, eating no
  taps. The phone answers the big beats in the hand: crit
  ticks, poise break thumps, knockout lands heavier, netted
  capture is the longest buzz and lands with the verdict, not
  the throw; a confirmed march buzzes once, a refused march
  and ordinary hits stay silent. One pure haptic_ms ladder
  owns the durations. Suites 551 exact (battle 250,
  expedition 69), CI floors raised, index rebuilt.

- FX + hitstop (addon audit 3): the toolbox fx addon is in,
  hero shapes left behind. One _big_beat gate owns the big
  beats so hand, eye and clock cannot drift: crit, poise
  break and knockout buzz, burst in their floater colors,
  and catch time for 2/3/5 physics frames; break and
  knockout kick dust off the hex; the net verdict bursts
  green or pale with its buzz and never freezes over the
  capture ceremony. Pure hitstop_frames/burst_spec tables
  pinned beside haptic_ms. Guards the toolbox header named:
  freeze(0) cannot strand time_scale, leaving the tree
  mid-freeze restores it, splat rides the raised hex height
  it is given instead of burying under the tile, burst
  cleanup rides a tween bound to the burst. Suites 558
  exact (battle 257), CI floor raised, index rebuilt
  (78 files, 418 functions).

- Talk bubbles (addon audit 9): talk_bubble copied verbatim
  from the toolbox. The title arc and farm workers mutter
  runes, question and exclaim clusters, and mood emoji:
  nothing readable, so no floating words. One pure
  src/chatter scheduler owns who speaks: first line at
  1.2s, quiet of 3.5 to 7s between lines (always past a
  bubble's 2.2s life, so two never overlap), never the
  same voice twice running with company, a lone worker
  may mutter to itself, nobody there stays silent.
  Suites 563 exact (homestead 85), CI floor raised.

- Actor ring (new-player readability): whose turn it is
  read only in the turn strip and card. A breathing ring
  now sits under the acting creature, blue for yours (the
  move-range color), red for a wild, outside the gold
  target ring so actor and target share a hex and both
  read. It follows the same next_actor the order buttons
  read, rides the body glide, and hides when the fight is
  decided. Pure actor_ring_spec/pulse tables pinned.
  Checked cc_visuals (addon audit 10) first: status tells
  already read on the body in creature_body, so importing
  it would duplicate; skipped with reason. Suites 567
  exact (battle 261), CI floor raised, index rebuilt.
  Phone verdict owed: ring size and pulse on device.

- Map defenders patrol (queue 3, map life): a stocked den
  showed one frozen preview and every other hostile node
  showed nobody, so the map lied about where fights wait.
  Now the first defender paces a guard post in front of
  every hostile node (den Keep, resource lead guard,
  stronghold first warlord beast with real hybrid parts,
  bigger and slower), heading along travel, oval inside
  the hex, phases staggered by node. Presence mirrors
  can_fight exactly: empty dens and claimed nodes stand
  empty, raided nodes get their raiders back. Pure
  defender_shown/patrol_pose pinned. Suites 573 exact
  (expedition 75), CI floor raised, index rebuilt
  (83 files, 427 functions). Phone verdict owed: guard
  post placement against buildings on device.

- Farm + lab ambience (queue 4): sound means real work,
  same law as farm motion. One pure src/ambience schedule:
  hens cluck with a lower answer, the oven crackles only
  while it cooks, the mill creaks only while grain waits,
  an idle farm with no hens is silent; the lab ring bubbles
  under play and shimmers only while the staged preview can
  really fuse, and holds its clock through the ceremony so
  no note bursts out after it. Most steps are silence, all
  of it under play volume. Suites 583 exact (homestead 91,
  fusion 53), CI floors raised, index rebuilt.
  Phone verdict owed: cluck/crackle/creak/shimmer levels
  on device.

- Dawn banner (addon audit 2, hud_kit): hud_kit copied
  verbatim from the toolbox. End Day now queues a center
  banner that fires when the night report is dismissed, on
  map and farm alike, so it never hides behind the report:
  Day N, with a raid warning as subtitle when a node was
  raided in the night (it outranks and holds longer), else
  the objective restated. One pure src/dawn_banner gate owns
  the words; raided ids resolve to names, unknowns drop,
  day 1 stays silent, firing forgets the queue so a second
  Morning tap replays nothing. Toast deliberately unused:
  at 720x1280 its panel would sit on the resource bar.
  Suites 591 exact (expedition 83), CI floor raised, index
  rebuilt (89 files, 486 functions). Phone verdict owed:
  banner subtitle size on device.

- One sound bank (addon audit 4, audio): the toolbox audio
  addon is in verbatim (sound_bank, audio_manager, synth).
  Battle, lab, farm, and UI each hand-rolled a tone cache
  and player pool, three envelope shapes, and a slide that
  swept double what the tables said. Now the UiSound
  autoload owns one bank and a 16-player pool that outlives
  scene changes, so a capture verdict is never cut off by
  walking to the map. Scenes keep their note tables and ask
  in table words; one pure synth_params gate translates
  (Hz-per-second slide to end frequency, per-player dB
  folded into the baked sample at each scene's old
  amplitude, square scaled to its old 0.55, triangle reads
  sine). Scenes resolve the autoload by node path, the
  GameState house pattern, so headless suites compile.
  Suites 596 exact (empire 68), CI floor raised, index
  rebuilt. Phone verdict owed: part tones and lab chime
  under the new envelope, triangle parts softer.

- Kitchen recipe panel (addon audit 8): recipe_panel copied
  verbatim from the toolbox. Seven cost-only station buttons
  become one Kitchen door: the panel lists flour first (the
  chain bread needs), then every meal, with have against
  need, missing in red, station and time, queued work named
  in the output line, and whose favorite each meal is, so
  the bond rule is read before the tap, not learned at
  night. Flour says plainly it is not a meal. One pure
  recipe_rows builder in the homestead core owns the words;
  can_craft is the same gate queue_recipe spends on, and a
  craft tap refreshes rows in place so a spent pantry
  disables itself. Host theme lifts the addon's desktop
  fonts to phone size; the addon stays untouched. Suites
  605 exact (homestead 100), CI floor raised, index rebuilt
  (99 files, 540 functions). Phone verdict owed: panel
  height and list width on device.

- Sound settings + battle pause panel (addon audit 12,
  new-player gap): the game found its voice before its
  volume knob, and no scene could mute. pause_toolkit
  copied verbatim and hosts one settings panel from two
  doors: Sound top-right on title, and battle Pause,
  now a real panel (Resume / Sound) whose Sound close
  returns to pause, still paused, by toolkit origin.
  Settings live in their own file through atomic_json
  and save_clean, apart from the empire save, so a new
  empire never unmutes the phone; UiSound reads the
  same resource on every tone, so mute and volume land
  in the scene you stand in. Slider previews on release,
  unmute previews by hand, junk settings read honest.
  Also fixed restart unpausing under a Resume label:
  one _set_paused gate owns state, word, and panels.
  Eyes-on render caught slider labels wrapping one
  letter wide; floors set. Suites 616 exact (empire
  79), CI floor raised, index rebuilt. Phone verdict
  owed: slider thumb and preview level on device.

- One scale rule + portrait lock (addon audit 11):
  ui_scale copied verbatim; ScreenScale autoload owns
  the rule. Canvas short side is 720 at reference and
  on a tall phone, so factor is exact 1 there and the
  pinned look is untouched; a wider canvas grows text
  grow-only, capped 1.3, never below authored. Sweep
  runs deferred whenever a Control is added or the
  viewport resizes, scales from authored size in meta,
  shrinking back restores exactly, opt-out meta pins a
  control. Orientation was sensor (any rotation) while
  every layout is portrait; now sensor portrait, so
  rotation never strands a player sideways. Eyes-on
  renders at 720x1280, 720x1600, 960x1280 title and
  960x1280 battle: words inside frames, no clipping.
  Suites 621 exact (empire 84), CI floor raised, index
  rebuilt (108 files, 581 functions). Phone verdict
  owed: rotation stays portrait on device.

- Poise pips are geometry (queue 3 closed): the plate's
  block glyphs rendered as tofu under the default font, so
  the capture meter was invisible. Five real 3D pips now
  sit under the plate, filled tall and gold, empty flat
  and dark, green while stunned so the capture window
  reads at a glance; the plate keeps the word poise above
  them and How to Play teaches the row. Battle
  counter-rotates the row to the camera, so facing never
  turns it edge-on; other scenes never show it. Eyes-on
  render caught the first row hiding under the plate text,
  resized and lowered before shipping. Suites 626 exact
  (battle 266), CI floor raised, index rebuilt
  (108 files, 582 functions). Phone verdict owed: pip
  size at default zoom on device.

- Lab cost truth (menu/addon audit 8 remainder): fusion
  costs read as bare item counts, and a refused pair showed
  only "missing X" with no price at all. One pure
  Fusion.cost_rows/cost_line gate now prices every preview
  have/need against the same pantry preview and confirm
  spend through, missing named, meal first. The lab shows
  it on a legal preview, on a refused pair (what to go get,
  not only that something is short), and in the confirm
  arm before the forever tap. Short have/need wording so
  meal plus catalyst plus core still fits the status box.
  Suites 633 exact (fusion 60), CI floor raised.
  Phone verdict owed: cost line wrap in the status box.

- Defender legs work (animation queue 3): map defenders
  paced their oval at near-zero real speed, so the rig read
  them as standing and they glided with still legs. One
  pure moving_amount gate in the rig takes a scene-set
  gait floor; expedition sets it per kind through
  patrol_gait (den quickest, warlord slowest). Battle and
  the marching warband keep floor zero, speed tells truth.
  Suites 637 exact (battle 268, expedition 85), CI floors
  raised to match. Phone verdict owed: defender stride at
  map zoom.

- Warband idle life (queue 3, map life): the squad stood
  frozen in file between marches, breathing only. At rest
  the lead now watches a narrow arc while followers glance
  wider on their own phases, dwell at the extremes, and
  shift weight a few centimeters, never enough to read as
  steps; one pure warband_idle_pose owns it, visual only,
  hex and Fight never read it. The squad also mutters
  runes through the same chatter scheduler as title and
  farm, one bubble at a time, silent on the march.
  Suites 643 exact (expedition 91), CI floor raised,
  index rebuilt (108 files, 586 functions).
  Phone verdict owed: glance width and bubble height
  over the lead nameplate on device.

- Eyes live (queue 3, creature life): eyes were glossy but
  frozen, and a second black bead sat over each one hiding
  the bloodline iris the build promised. Each eye now hangs
  on a named pivot (white, iris, pupil, catchlight) and one
  pure eye_open in the rig owns the lid: idle blinks brief
  and rare on a per-creature clock (period and offset from
  phase, never lockstep), KO sleeps shut, stun flutters
  half-lidded, capture stares wide, victory squints. Eyes-on
  render: mire-green iris reads on a Gale body, shut eye is
  a clean slit. Suites 649 exact (battle 274), CI floor
  raised, index rebuilt. Phone verdict owed: blink rate at
  battle zoom.

- KO truth everywhere (audit 2, lying rules): knocked out
  only excluded a creature from marching and fighting. It
  could take a fresh work post and produce, fuse as a
  parent, and its card portrait stood idle spinning while
  the words said wakes tomorrow. Now one rule: assign_worker
  refuses a fresh post while down (a held post is kept
  through save restore, _step_workers pauses its work),
  fusion preview refuses a down parent by name, and
  CreatureBody.build settles a down creature on the ground
  with eyes shut and stars in every scene. Roster portrait
  rests instead of turning, toggle reads Knocked out and
  disables; farm KO worker does no chore motion and never
  mutters. Suites 656 exact (battle 276, homestead 104,
  fusion 61), CI floors raised, index rebuilt. Phone
  verdict owed: KO portrait rest on the card.

- Guard post truth (lying rule hunt): claimed nodes warned
  "Unguarded" and raided at 20% a night, but nothing in the
  game ever set guarded; only tests called set_guard, and
  Fang's Guard and Hunt job only hunted meat. Now the post
  is real: awake guard_hunt workers cover claimed, unraided
  resource nodes, one per job rank in map order, so fusion
  widens the watch; KO covers nothing, recall and fusion
  uncover, load re-derives instead of trusting disk. Preview
  names the guard or teaches the Fang post, How to Play step
  4 teaches raids, a steel ring marks a guarded node. Eyes-on
  render caught every map/lab/card torus ring standing on
  edge as an arch (TorusMesh already lies flat); guard,
  objective, pending, fusion, burst, and roster rings all
  flattened and re-rendered. Suites 671 exact (expedition
  99, empire 91), CI floors raised, index rebuilt.
  Phone verdict owed: guard ring read at map zoom.

- Objective truth (new player priority 1): the guide counted
  claims instead of reading state, so it lied in reachable
  spots. Netless on day one it said capture or craft with no
  wood or fiber in the game; now it routes to the node that
  pays the missing half, then to End Day for the pay, and a
  craftable net outranks End Day since crafting costs no
  march. A raided node counted as claimed and the guide
  walked past the regression; winning it back now outranks
  the next claim and rings itself. Order-free claims name
  only what is missing. Already fused, it stops asking for
  a fuse and rings the nearest stronghold; a full-bond pair
  is told to fuse in the Lab. Full KO says End Day, never
  recall nobody; empty dens say so and point at the
  farmstead meanwhile. Last stronghold is named. Suites
  683 exact (empire 103), CI floor raised, index rebuilt
  (108 files, 597 functions). Phone verdict owed: objective
  line length on the map at device width.

- Ironroot stillness truth (audit 2, lying rules): holding
  still healed and shielded only until the creature moved
  once. moved_last_turn was set on any move and never reset
  in act(), and hold/wait never call move_unit, so the flag
  stuck true for the whole fight and the gambit hold line
  the docs teach did nothing after turn one. Now the flag is
  moved_this_turn, reset with its sibling per-turn flags in
  act(), set only on a real move; wait, hold, and head in
  place all count still, a shove does not deny stillness.
  Regression drives act() move-then-hold, not the flag by
  hand. Suites 686 exact (signatures 43), CI floor raised,
  index rebuilt (108 files, 597 functions).
  Phone verdict owed: Ironroot hold after marching in a
  real fight, shield ring on the neighbor.

- Unique ids across save and load (Claude Christmas patch,
  audited and landed by main front 2026-12-25 morning,
  watchdog killed by Micheal): _capture_serial was not
  saved, so the first den fight after Continue reissued ids
  already on the roster; work orders hit the first twin and
  fusion refused both. Serial now saved, derived from held
  ids for old saves, duplicates already on disk renamed on
  load. Suites 689 exact (empire 106), index rebuilt
  (108 files, 600 functions). Claude flagged, not changed:
  expedition._rng state is not saved either, raid and spawn
  rolls restart from seed on every load. Micheal's call.
  One more Claude patch cooking.
- Random stays random (Micheal's ruling on Claude's flag,
  2026-12-25): expedition and homestead dice state saved
  as string, restored on load; old or junk saves get fresh
  random dice, never seed replay. No save scumming, no
  deterministic raids. Ruling in DECISIONS.md. Suites 691
  exact (empire 108), index 108 files, 601 functions.

- Landscape + one-tap input (Claude Christmas patch 2,
  Micheal's go, landed 2026-12-25): full sensor, canvas
  swaps 720x1280 / 1280x720, ScreenScale.wide/fit rects,
  portrait mostly unchanged, DECISIONS supersedes
  "Portrait stays". Double-fire taps killed: emulated
  mouse was on, touch plus mouse both fired; now one
  _unhandled_input mouse path, taps no longer fall
  through buttons/panels, fixed y cutoffs gone, desktop
  click selects, pinch zoom on. Suites 691 exact, six
  scenes boot clean, index 108 files, 606 functions.
  Phone verdict owed: landscape framing every scene,
  roster camera h_offset sign, farm landscape, touch
  feel, Craft Net font 18 in portrait too.
  Claude's not-done list, queued: export_presets/APK,
  save on pause/close, Android Back closes panel then
  goes up a screen, safe-area insets, shorter Craft Net
  label, button-bounds test at 720x1600/1600x720/960x720.

- Button-up slice 1 (Claude not-done list, Micheal go
  2026-12-25): save on pause/close for a live empire only
  (title pause invents no save; dice state saves, never
  replays), Android Back closes the open panel then goes
  up a screen, title root saves and quits,
  quit_on_go_back off, Craft Net label now "Net +1 /
  wood + fiber" at font 20. Suites 694 exact (empire
  111), six scenes boot clean, index 108 files, 613
  functions. Phone verdict owed: Back feel per scene,
  background-and-return keeps the day.

- Button-up slice 2 (2026-12-25): safe-area insets
  clamp declared rects and top-level buttons inside
  notch/gesture bounds, authored offsets restored
  before each clamp so rotation never strands a shift;
  button bounds/overlap suite test_layout at
  720x1600, 1600x720, 1280x960 canvas (39 checks, CI
  floor set, proven able to fail); export_presets.cfg
  Android Debug/Release, vibrate permission, tests and
  docs excluded. Suites 733 exact across seven suites,
  six scenes boot clean, index 110 files, 616
  functions. App icon still art-lane handover
  (app_icon_chimera master banked, not integrated).

- Art integration (art lane handover, landed main front
  2026-12-25): painted backdrop plates portrait+wide for
  title/battle/lab/farm, src/backdrop.gd cover + live
  orientation swap + sky fallback, BG_CANVAS behind 3D,
  ground trims, map/roster no plate pinned, emblems and
  card frame asset-ready, app icon masked and wired
  config/icon + launcher both presets, manifest hashes,
  test_backdrop 47. Suites 780 exact across eight,
  boots clean, index 114 files, 627 functions.
  Dressing gaps queued: hard stage edges vs plates,
  white HUD text over bright sky, title arc label crop
  portrait, landscape Continue over subtitle, farm
  portrait title clip. Next art task: species skins on
  painted materials.

- Title page pass (Micheal page-by-page, 2026-12-25):
  title is art. Creature arc, labels, disc, ring, and
  chatter removed; painted plate full frame, clean menu
  stack bottom-center portrait, left column landscape
  with the Spire clear on the right, subtitle clear of
  the title, gift line inside the border. ScreenScale
  sweep falls back to tree root when current_scene is
  null, so render walks stop lying about landscape.
  Suites 780 exact, renders eyes-checked both modes.

- Title logo art (Micheal: "art for the title of the
  game, not text", 2026-12-25): art channel painted
  gold lockup, alpha, spelling verified; main front
  wired TextureRect over the plate both orientations,
  subtitle stays text, Watch Endgame and the Merry
  Christmas line retired by his word same morning.
  Manifest 17 assets, backdrop floor 48, suites 781.
  Safe-area clamp intersects window with screen safe
  rect; desktop windows no longer drag buttons up.

- Map page pass (Micheal page-by-page, 2026-12-25):
  map 10x8 to 16x12, Ember and Crag dens added, east
  is real road, marching walks hex adjacency (was
  square steps). Camera starts on the warband, ground
  plane fills every edge, no sky void. Slow pop-up
  root: every tap rebuilt ~900 apron hexes plus
  structures and bodies; static ground builds once,
  fog repaints materials, dynamic layer rebuilds only
  on state change, tap/cancel/craft refresh words
  only. Pop-ups and night report dismiss on outside
  tap. Text trimmed: Day/Move header, one-line status
  and resources. Suites 781 exact, renders both modes.

- 200x200 map (Micheal, 2026-12-25: "I want like
  200 by 200 or something. filled in and then
  fogged"): 40,000 hexes of deterministic country,
  river winding through the middle, road east to the
  Spire, forest/bog/hill fill, 17 places spread west
  to east, move 30/day, reveal radius 7, A* marching.
  Rendering instanced: tiles, fog caps, decor cones
  one draw each; fog repaint is instance colors.
  Horizon plates behind it. Suites 786 exact.

## Queue

1. Battle audit still-open remainder (see banner in
   BATTLE_AUDIT.md): endgame teeth only, gated on
   Micheal's lock (DECISIONS candidate text).
2. Addon audit integrations (ADDON_AUDIT.md): Hero3D toolbox
   where it fits, runtime addons only in the shipped game.
   Next unlanded in audit order: countdown_ring
   (needs an honest timer to feed; battle is CT turns,
   farm is day-based, so it waits for a real clock).
3. Animation depth: map/farm creature life.
4. Auto-farm patrol ceiling, then progression rationing
   (unlock ladder gates are Micheal's to lock).

## Rules

- Manual first, automation earned, ceiling then ration.
- Everything 3D, portrait, fill screen, no void.
- Suites green and no SCRIPT ERROR before any push.
- Pipe only, verify phone HEAD and CI after.

## Toolbox brief (Godot Spike, 2026-12-24)
Clean repo round 93: 109 addons, 845 files, 3,118 functions, CI 76/3,364. Query hero3d/INDEX.json first, catalog in hero3d/ASSETS.md (11 categories). High-value here: ui_kit (in), character_creator, draft_panels, roster_glue, awareness, turns, synergy, stagger, needs, bonds, schedule, follower, shop_assist, quest/progression, skills/inventory/loot, status gates, game_clock, countdown_ring, input_buffer, radio/victrola, assets_compliance. Laws: catalog-first, use or extend generic, game-only needs waiver with reason, dev addons never ship, port guards not whole files where game law differs.
