# The farm: a place you walk

Micheal, 2026-12-24: the farm needs tons of work and design.
He moves there. Size and shape matter. Animals wear skins.
Sexy and intuitive, eyes on.

This doc designs the homestead as the one on-foot space the
design always promised (docs/DESIGN.md: "Homestead: walk it.
It is the only on-foot space, and the clock runs live there").
It builds on docs/ART.md (painted, 40 by 30 terrace, avatar
from the character creator) and fixes what docs/MENU_AUDIT.md
found: twelve grey buttons covering the bottom third is a
spreadsheet wearing a farm. The farm is a place, not a
spreadsheet. Numbers live on cards and panels you open on
purpose.

## Where we honestly are

Core rules are real and pinned (`src/homestead.gd`): 16 plots,
4 hens, mill and oven, 720-second day, seasons off. Wheat and
turnip grow in one day watered, ember pepper in two, unwatered
at half rate. A hen lays every 240 game seconds, three eggs a
day. Mill 30 seconds, oven recipes 60 seconds, one oven tops
out at 12 bakes a day. Starter math as shipped: four unlocked
plots and 4 hens give 4 to 8 bread a cycle, 5 on average, and
10 to 12 meals counting omelets through the one oven; a squad
of 4 plus 5 workers eats 9. Bread alone averaging 10 needs
eight plots, earned by clearing four more for 8 wood. Worker jobs exist with real ranks: dominant
job rank equals tier, second bloodline one lower, Apex tier
plus 1; each rank covers 4 plots (hens count) or 2 stations.
Briar farms, Mire waters and collects eggs, Gale mills, Kiln
cooks, Shell hauls and harvests, Fang hunts one meat a day.
Hungry workers do half work and never die. Favorite meals
build bond: skewer, stew, bread, roast, omelet, elixir.

Presentation is the gap. `homestead.gd` is a fixed camera
diorama: 4 by 4 plot block at 1-meter spacing, hens in a row,
two station boxes, worker bodies standing frozen at job spots,
world rebuilt from scratch on every action, twelve hand-rolled
buttons, three lines of raw counts. Nobody walks. Nothing
moves except creature rigs breathing in place. This doc is
the rebuild spec. Rules stay in `src/homestead.gd`; nothing
here imports a farming addon as rule owner.

## Layout: size and shape

A walled yard on a gentle terrace, **40 by 30 meters**, long
axis north-south, portrait-friendly. One meter is one world
unit. Origin at yard center; north is negative Z, east is
positive X. The whole yard reads in one slow pan; no zone is
more than a 6-second walk from the gate. That is the size
law: big enough to feel like a place, small enough that a
chore round never feels like a commute.

```
        N  house + lab door        x -20..20, z -15
   +------------------------------------------+
   |  HOUSE        yard tree     REST MEADOW  |
   |  porch        (shade)       squad rest   |
   |                                          |
   |  FIELDS       main path     STATIONS     |
   |  16 plots     north-south   mill  oven   |
   |  4 x 4        3 m wide      workbench    |
   |  west                        silo        |
   |                                          |
   |  FIELDS       path          COOP + RUN   |
   |  (expansion   crossing      hens, nests  |
   |   terrace)                  pond SE      |
   |                                          |
   +------------ GATE ARCH -------------------+
        S  gate to expedition map   z +15
```

Zones, with dimensions:

- **Gate and path (south).** Painted gate arch at z +15,
  bloodline diamond carved over it, 4 meters wide opening.
  Main path 3 meters wide runs gate to house porch, packed
  earth with stone edging, worn lighter in the middle. One
  east-west cross path at z 0 splits fields from stations.
  Paths are where feet go: workers path on them, the avatar
  jogs faster on them (small, honest, felt).
- **House and lab door (north, z -15 to -10).** House west
  of the path end, porch with two steps, warm windows, a
  mirror by the door (character creator), a bell for End
  Day. Lab door east of the path end, indigo stone, etched
  ring over the lintel: walking through it is the fusion
  lab transition, same door language as the map's Lab button
  until the button dies. House roof carries the empire
  banner in dominant colors of your current squad.
- **Rest meadow (northeast).** Grass, one yard tree, shade
  ring, water trough, favorite-meal feeding bowls in a row.
  Marching squad creatures rest here, greet-hop when you
  pass, bond hearts over favorites at feeding. This is
  where you see who is marching without opening a menu.
- **Fields (west, x -18 to -6).** 16 plots in a 4 by 4
  block. Each plot 2 by 2 meters of soil with 0.6 meter
  path gaps, so the block is about 10 by 10 meters. Soil
  beds raised 0.25 meters with timber edging. A seed shed
  and watering trough at the field corner. South of the
  block, a second terrace shelf sits empty and fenced:
  the expansion field, visible from day one, unlocked by
  upgrade (below). Wanting it is the point.
- **Stations (east, x +6 to +18, z -8 to +2).** Mill north
  with turning wheel and flour dust, oven south of it with
  chimney smoke and warm door glow, workbench for nets,
  storage silo and pantry crates that fill visibly as the
  pantry grows. Station aprons are stone slabs so the work
  area reads at a glance. Queue pips float over each
  station as small painted icons, never numbers in a wall.
- **Coop and run (southeast, x +8 to +18, z +4 to +12).**
  Hen house on stilts with a ramp, fenced run with scratch
  dirt, dust bath hollow, three nest boxes visible from
  the fence, eggs appearing in nests. Gate in the run fence
  you walk through to collect.
- **Pond (southeast corner).** Mire water: still, teal,
  reeds, ripple rings, fireflies at dusk. Mire workers fill
  there. Decorative fish shadows. No fishing in v1; the
  pond is a place and a water source, not a minigame.
- **Boundary.** Fence and hedge all round, 1.2 meters,
  painted gate arch south. Beyond the fence: apron terrain
  to the horizon, hills and the Astral Spire silhouette far
  north, so the yard sits in the world the map shows. No
  void, same law as battle and map.

Terrace: fields sit 0.4 meters below the path, stations on
a 0.4 meter stone rise, house porch two steps up. Gentle
height everywhere, ramps on paths, so the diorama has
silhouette without blocking movement. Camera never clips a
roof: house and lab are facades with roofs, no interiors in
v1. Walking to a door is the interaction.

## Controls: sexy and intuitive

Three ways to move, one body, no mode confusion:

- **Virtual stick** bottom-left, appears where the thumb
  lands in the left half, fades when released. Push distance
  is speed: walk, then jog at full push. This is the phone
  primary.
- **ESDF** (Micheal's keys) with WASD fallback, Shift jog.
  Desktop and keyboard-case parity, same speeds.
- **Tap-to-walk:** tap ground, a small painted ring pulses
  there, avatar walks the path network to it. Tap a plot,
  station, hen, or creature and the avatar walks into
  interact range and does the chore on arrival. Tap-to-walk
  is how one thumb plays the whole farm; the stick is how
  it feels like a place. Both always live, last input wins,
  no toggle.

Camera: painted diorama angle, follows the avatar with
lookahead toward movement, clamped so the yard edge never
shows void. Pinch or wheel zoom between close (avatar fills
a third of frame height) and yard (whole 40 by 30 readable).
Drag with two fingers, or right-drag, pans within the yard
and eases back to the avatar on release. Portrait default;
landscape widens the view, same follow rules, HUD anchors
to edges instead of huddling left (MENU_AUDIT landscape
finding applies here first).

Avatar: built by the character creator
(`CharacterCreator.build(data, quality)`), feet at y 0,
limb_anim walk and jog, interact bend, carry pose when
hauling eggs or harvest. Creator at New Game and at the
house mirror; data saved in the empire save; CC1 code on
the character screen. Avatar speed: walk 3.2 m/s, jog
5.5 m/s, path bonus 10 percent. Collision is soft: fence,
buildings, stations, and plot beds block; creatures and
hens step aside. No jumping, no falling, no getting stuck:
if tap-to-walk cannot path, the ring shows red and nothing
happens. Intuitive means failure is visible and free.

Interact: one button, bottom-right, big, thumb-sized, only
visible when something is in range, labeled with the verb
and icon of the thing you face: Till, Sow wheat, Water,
Harvest, Collect eggs, Mill, Bake, Craft net, Feed, Talk.
The prompt also floats over the target in world space
(talk_bubble language, runic icon plus short verb). One
button does the next chore, same `tend` logic as now.
Holding the button repeats along a row: hold while walking
the field edge and each plot in range gets tended in turn.
That one gesture is the hand-farming feel.

## Chores: in world first, menus on purpose

Everything the twelve buttons did becomes a place:

- **Plots:** stand at a bed, button reads the next chore.
  Sow choice is the seed pouch: tap the pouch chip to cycle
  wheat, turnip, ember pepper, pouch shows seed counts as
  icons. The pouch is the only persistent farm chip besides
  the objective whisper.
- **Mill and oven:** stand at the station, button queues
  the sensible recipe (flour at the mill; at the oven, the
  recipe whose inputs you hold, cycling with a long-press
  recipe ring). Queue pips over the station show what is
  cooking; smoke, wheel, and door glow show it working.
  Full recipe choice lives in one Cook panel
  (`recipe_panel`, missing-material highlighting) opened
  from the station, not from a permanent button wall.
- **Eggs:** walk into the run, nests glow when eggs wait,
  one press collects all. Hens scatter, then forgive you.
- **Workbench:** craft nets standing there, wood and fiber
  icons on the bench show cost and stock.
- **Pantry:** silo and crates are the pantry. Tap them for
  the basket panel: meals, ingredients, seeds as painted
  icons with counts, favorite meals marked per bloodline.
  Numbers on purpose, opened on purpose.
- **Workers:** tap a creature for its monster card. Assign
  and recall live on the card and on the squad/worker
  trays, never a stateless toggle button. A worker tapped
  mid-chore shows its job, coverage, and hunger in one
  line over its head.
- **End Day:** walk to the house door or ring the porch
  bell; the moon chip top-right does the same for thumbs
  that do not want the walk. Night report card lists names
  and consequences, then morning light. No +1 hour dev
  button: time passes by walking and working, and the sun
  shows it. If a time-skip is needed for testing it stays
  behind the dev gate, never in player clothes.
- **Doors:** gate walks to the expedition map, lab door to
  fusion, house door ends the day. Map, Lab, Cards buttons
  remain as small door chips top-right during transition,
  then die when the doors prove themselves in play.

## Worker chore loops and paths

Workers are bodies on paths, not statues at spots. Each job
is a loop with waypoints on the path network, a work
animation at each stop, and a carry state between stops.
The loop the player watches is the coverage math made
visible: a rank 1 Briar works 4 plots and only 4; the
untended plots beyond its round are the argument for fusion.

- **Briar, farm:** walks its covered plots in order. At
  each: tendril till or sow or harvest animation matched
  to the plot state it fixes. Carries seed pouch, then
  harvest bundle to the silo when a plot pays out.
- **Mire, water and brew:** pond to field with a filled
  bubble sac, spray arc over each dry covered plot, sac
  visibly empties, back to the pond. Detours through the
  coop to collect eggs into a basket, eggs to pantry
  crates. A lone Briar field growing unwatered at half
  rate until a Mire joins is design, and now you can see
  the dry soil waiting.
- **Gale, mill:** wheat sacks from silo to mill hopper,
  wingbeat dusting flour off the stones, flour sacks to
  the oven apron. Wheel turns faster while it works.
- **Kiln, cook:** oven apron loop, ember throat brightens
  before each bake, pulls finished meals to the pantry
  shelf with a steam puff. Favorite meals get a heart
  pip: the cook knows who they are for.
- **Shell, haul:** slow, heavy, crate on its back, field
  to silo to stations to coop, harvests ready plots it
  passes, collects eggs. The empire's heartbeat made
  visible; you hear the plod before you see it.
- **Fang, guard and hunt:** patrols the fence line, ears
  up, pauses at the gate. Leaves through the gate at
  day start, returns at dusk with meat, drops it at the
  oven apron. One meat a day, and the return is a moment.
- **Hungry workers** move at half speed with drooped
  posture and an empty-bowl pip. Half work you can see.
  Never death, never drama, just slower.
- **Coverage honesty:** covered plots get a faint painted
  corner mark in the worker's bloodline color while it
  works them. Rank up through fusion and the round visibly
  grows. Green Thumb adds its two plots to the round.

Pathing: waypoint graph on paths plus station aprons and
field gaps; creatures yield to the avatar and each other
with a sidestep, never a traffic jam. Loops are cosmetic
truth: the sim steps in 30-second batches as now, bodies
interpolate between the states the sim already decided.
No new rules hide in the animation.

## Hens and animals: skins and behaviors

Hens are animals with skins, not white spheres with a red
dot. Four hens, four coats, seeded per empire so your flock
is yours: white, speckled brown, ember-red, indigo-black
with a green sheen. Lathe body, layered tail feathers, comb
and wattle, glossy eyes with blink, scaly legs, three-toe
scratch. Behaviors on a small state loop: peck ground,
scratch dirt backward, dust bath (roll, shake, feather
puff), wander to a new spot, follow the avatar briefly if
it carries seed, scatter from a jog, settle in a nest box
to lay with a soft cluck and an egg appearing. Eggs in
nests are the collect signal; a full nest (3) gets a gold
pip. At dusk hens file up the ramp into the house on their
own. Morning, they pour out. That one loop sells the farm
as alive more than any panel.

Other animals, in order of value: yard cat (sleeps on the
porch, follows sun patches, ignores you professionally),
pond frogs (Mire-adjacent, croak at dusk, hop from your
shadow), songbirds on the fence at dawn, fireflies over
the pond and fields at dusk. None are systems. All are
place. Worker and squad creatures are the real animals;
their skins, parts, and look genome already carry identity,
and the farm is where you watch them be themselves between
fights: rest meadow naps, trough drinks, greet hops,
favorite-meal hearts.

## Stations

- **Mill:** stone base, timber frame, turning wheel driven
  by a small stream channel from the pond side, hopper,
  flour dust motes in light, sacks that fill and empty
  with queue state. Wheel speed tells queue truth.
- **Oven:** brick dome, chimney smoke column (thin when
  idle, fat when baking), door glow breathing with heat,
  cooling shelf where finished meals appear with steam.
  Second oven, when built, mirrors it on the same apron.
- **Workbench:** nets half-woven on a frame, wood and
  fiber bundles, knife and twine. Crafting animates the
  shuttle; finished net hangs on a peg, count by pegs.
- **Silo and pantry:** silo with level window showing grain
  height, crates and shelves that fill with meals and
  ingredients. The pantry panel opens from here. A full
  silo and stacked crates at empire stage is the snowball
  you can see from the gate.

## Day cycle light

The 720-second day is the sun. Dawn gold at day start,
white-gold morning, warm afternoon, golden hour as the
house light (ART.md), indigo dusk, then End Day. Sun angle,
sky color, ambient, and shadow length all track
`clock.fraction()`; `daynight` presentation tint only,
never owns the clock. Oven glow, house windows, lab ring,
and gate lanterns take over as light falls; fireflies rise
over pond and fields in the last fifth of the day. Crops
sway, pond ripples, smoke drifts with a slow wind that
turns at midday. Weather is out of v1; light is enough.
Night itself is the report card and morning: no night
walking in v1, dusk is the signal to ring the bell.

## Growth stages, painted

Soil and crop tell state at a glance, no labels needed:

- **Bare:** pale packed earth, weeds at edges.
- **Tilled:** dark rows, furrow lines catching light.
- **Sown:** seed dots in rows, tiny marker stake with crop
  icon.
- **Sprout:** green shoots, height by growth fraction.
- **Growing:** crop silhouette forms. Wheat sheaves with
  heads, turnip tops over swelling roots, ember pepper
  bush with buds.
- **Thirsty:** leaves droop, soil pales. Watered soil is
  dark and glossy. The Mire gap reads from the gate.
- **Ready:** wheat gold and heavy, turnip shoulders out of
  the soil, ember peppers glowing fruit with ember motes.
  Ready plots get a soft gold shimmer, harvest is a
  satisfying burst of grain, roots, or peppers into the
  carry bundle.

Growth is continuous scale plus stage swaps at thirds, so
a field planted in a round ripples ripe in a round. Ember
pepper's two-day grow shows a woody second-day bush, so
the wait reads as investment, not stall.

## Upgrade buildings

Upgrades are places that appear, paid from empire resources,
each answering a bottleneck the math already names:

1. **Second oven** (first big upgrade, per DESIGN.md): one
   oven caps at 12 bread a day. Built on the station apron,
   doubles bake throughput, Kiln rank suddenly matters.
2. **Expansion field:** the south terrace shelf opens,
   8 more plots (24 total), fenced and watered by a channel
   from the pond. Briar and Mire ranks become the limit.
3. **Bigger coop:** 4 more hens (8 total), second nest row,
   run extends to the pond fence. Omelet economy opens.
4. **Silo upgrade:** pantry capacity and a meal shelf that
   auto-stages favorite meals for feeding; bond upkeep
   stops being hand work.
5. **Worker dormitory:** rest meadow gets creature dens by
   bloodline; workers start loops faster after End Day and
   hungry recovery is visible at the bowls.
6. **Gate watch post:** Fang patrol gains a tower; raid
   warning pips appear on the gate when a node is at risk.
   Information as architecture.
7. **Lab annex:** fusion preview turntable visible through
   the lab door glass; parents-to-result staging starts at
   the farm, finishes inside.

Each upgrade is one construction beat: scaffold and worker
bodies for a day, then the building. No instant pop-in;
the empire builds itself in front of you.

## Automation progression: manual to empire

The farm is the manual-to-automation doctrine in one yard:

- **Hands (day 1).** You till, sow, water, harvest, mill,
  bake, collect. Three starters rest in the meadow. The
  chore round teaches the loop by doing it, objective
  whisper guiding: plant wheat, water it, bake bread.
- **First capture, first worker.** A captured Briar takes
  4 plots off your hands. You still water. The gap teaches
  the Mire capture. Each assignment visibly deletes a
  chore from your round.
- **The five.** Briar, Mire, Gale, Kiln, Shell assigned:
  field, water, mill, oven, haul covered at rank 1, hens
  and eggs folded in, Fang bringing meat. Your round
  shrinks to seed choice, recipe choice, and watching.
  Starter math holds: about 10 bread a day against 9 eaten.
- **Fusion finishes automation.** Rank 2 and 3 workers
  (Apex tier 2 early: two wild Briars or two wild Mires)
  cover all 16 plots; second oven breaks the 12-bread cap;
  expansion field and bigger coop raise the ceiling.
  Favorite-meal production for bond becomes the real
  economy: skewers, stews, elixirs for the fusions you
  are planning.
- **Empire.** Claimed farmstead, sawmill, and mine pay in;
  workers run the yard; you walk it like an owner, tap a
  creature to check its card, ring the bell at dusk.
  Endgame teams auto-farm the map while the homestead
  feeds them. The yard at golden hour, everything moving,
  nobody waiting on your thumbs: that screenshot is the
  progression made visible.

At every stage the player can still do any chore by hand.
Automation is earned, never confiscated. Hands first is a
starting state, not a lockout.

## UI overlay: minimal

- Objective whisper top-center, gold, one line, fades when
  you are mid-chore.
- Seed pouch chip bottom-right above the interact button,
  icon plus count, tap cycles crop.
- Interact button bottom-right, verb plus icon, only when
  in range. Stick zone bottom-left, invisible until touched.
- Door chips top-right (Map, Lab, Cards) and moon chip,
  small, until doors prove out.
- Pantry basket panel, Cook panel, monster card: opened
  on purpose, ui_kit modal with dim, one at a time, close
  returns to walking. Night report card at End Day.
- No permanent counts wall. No twelve buttons. If a number
  matters every minute it becomes a thing in the world:
  queue pips, nest eggs, silo level, crate stacks, smoke.

## Build slices, in order, eyes-on each

One verified slice per run, suites and scene boots green
before pipe, render walk screenshots each slice, Micheal's
phone verdict closes it. Spoiler-light reports: hashes and
headlines.

1. **Yard and avatar.** 40 by 30 terrace, paths, fence,
   gate, house and lab facades, fields and stations placed
   to this layout, creator avatar walking with stick, ESDF,
   tap-to-walk, follow camera with zoom. No chores yet.
   Screenshot: avatar at the gate, yard readable, Spire on
   the horizon. Verify: movement speeds, no stuck spots on
   a full yard circuit, portrait and landscape framing.
2. **Chores by hand.** Interact prompt and button, tend
   plots, seed pouch, mill and oven queue from stations,
   egg collect in the run, workbench nets, pantry panel.
   Twelve buttons deleted. Screenshot: mid-chore-round,
   prompt over a ready plot. Verify: full day by hand
   produces bread; every old button action reachable in
   world; failures explain themselves in prompt text.
3. **Hens alive.** Four coats, behavior loop, nests and
   eggs, dusk ramp file-in, dawn pour-out. Screenshot:
   coop at golden hour, hens mid-scratch. Verify: egg
   timing unchanged in sim, collect counts match nests.
4. **Workers on loops.** Path graph, six job loops with
   carry states, coverage corner marks, hungry slowdown,
   squad rest meadow with greet hops. Screenshot: five
   workers mid-round, every zone busy. Verify: sim results
   identical with loops on or off; coverage marks match
   rank math; no traffic jams over a full day.
5. **Day light and growth paint.** Sun tracks the clock,
   dusk lanterns and fireflies, soil and crop stages,
   thirsty droop, ready shimmer. Screenshot: same field
   at dawn, noon, golden hour, dusk. Verify: stage reads
   at gate distance; light never hides a prompt.
6. **Stations dressed.** Mill wheel and dust, oven smoke
   and glow, workbench pegs, silo level, crate stacks,
   queue pips. Screenshot: stations busy, queues readable
   without numbers. Verify: pips match sim queues exactly.
7. **Upgrades.** Second oven first, then expansion field,
   bigger coop, silo, dormitory, watch post, lab annex,
   each with a construction day. Screenshot: scaffold at
   dawn, building at dusk. Verify: costs, caps, and math
   pinned in suites before the visual lands.
8. **Empire polish.** Yard cat, frogs, birds, banner in
   squad colors, door transitions replacing chips, creator
   mirror, CC1 code on character screen. Screenshot:
   Micheal standing in his farm at golden hour, everything
   moving. That is the verdict shot.

## Presentation rebuild, 2026-12-25

Micheal: delete the farm presentation and build it
correctly; dead green extension, menu UI mess. The
yard now builds from src/farm_yard.gd: textured
meadow past the fence to the plate horizon, no island
slab, no skirt, no light green mow lines. Zones read
by ground: dark field bed, packed path, stone station
apron, dirt coop run, pond bank, house terrace, gate
south. Locked land is dry grass with tufts and the
clear-cost sign, no border lines. Camera is a fixed
snap per orientation with pinch and clamped pan.
UI is one top objective panel and one bottom bar,
Sow, Kitchen, Creatures, Menu, icons beside words,
menu rows above the bar, no floating hint. Core truth
unchanged; phone verdict closes it.

## Laws

- Rules live in `src/homestead.gd`. Presentation never
  invents a number; loops and pips report the sim.
- Everything 3D, portrait first, landscape honest, fill
  the frame, no void.
- One button does the next chore. Failure visible and free.
- Automation earned, hands never confiscated.
- Sexy closes on Micheal's screenshot, not on this doc.

## True rebuild correction, 2026-12-25

Micheal, on the first rebuild: still dead green outside,
plastered over. He was right. That pass kept the yard
footprint and far diagonal camera, laid a lighter yard
rectangle over a huge outer meadow, and left empty green
quadrants inside the fence. Deleted: outer meadow, yard
grass rectangle, far camera. Zone ground now tiles fence
to fence (house yard, rest meadow, field bed, expansion
field, station apron, coop run, path), one narrow hedge
strip past the fence, closer frontal camera with wider
portrait field of view, farm fills the frame both
orientations. Silo, net workbench, and feeding bowls
joined the station and rest zones per the layout above.
Phone verdict closes it.

## Camera mechanism correction, 2026-12-25

Micheal, on the true rebuild: shallow, floating,
cannot zoom, not locked, background land offscreen
unreachable, water is not blue. Root causes, all
mechanism, no bandaid: the world node is scaled by
3 while camera target, offset, and pan clamp were
authored in yard-local units and applied raw, so the
camera sat three times too close and pan reached a
third of the yard; pinch relied on magnify gestures
alone; the pond disc sat below its solid bank disc,
so the water was buried; the pond swatch was
indigo-teal. Now src/farm_yard.gd owns one camera
spec in yard-local units (three-quarter elevation
about 41 degrees, azimuth about 12, zoom distance
multiplier 0.34 to 1.28, pan bounds that shrink as
zoom opens so the target can never leave the farm),
homestead.gd converts through WORLD_SCALE exactly
once, two raw touches pinch on the phone with
magnify and wheel as desktop paths, every named
zone is reachable by locked pan, the bank sits
below clear blue water visible in the default frame
both orientations, and backdrop ground is dressed
place (arrival path, south meadow tufts, forest
edge trees) carrying the farm to a thin plate strip.
Phone verdict closes it.

## Exterior boundary correction, 2026-12-25

Micheal: outside the fence should look outside the
fence, not part of the fields, and the fence does not
extend to the rest of the art. He was right on both.
The expansion field, its furrows, and the coop run
overshot the south fence, the ground past it wore
yard-family meadow with cone tufts in ranks, and the
fence was thin rails with no corner posts. Now every
cultivated tile ends at the fence. Past it is wild
country: dark forest floor, moss and bare patches,
brush, rocks, real trees and pines scattered, fallen
logs, and a rutted dirt road leaving the gate. A dark
ditch hugs the outside of the fence. The fence itself
is continuous: corner posts close every corner, posts
march every side, three rails run corner to corner,
and the gate is the only opening. Phone verdict
closes it.
