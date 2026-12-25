# Forbidden Bloodlines: locked calls

Design source: `docs/DESIGN.md` (Creature Empire: Bloodline & Fusion
Schema v2, 2026-12-24, from Micheal's phone folder).

Calls locked 2026-12-24:

- **Fights run on gambits.** ~~Auto-battle is the default driver.~~ Superseded 2026-12-24 by manual-first below: hands first, automation earned.
  Pausing to give a direct order stays available on any turn, but
  the game is built gambits-first, not FFT-orders-first. (Micheal)
- **Seasons off for v1.** (Rook's call, delegated by Micheal.)
  The day clock runs (720 game seconds a day, End Day on the world
  map), but no season layer: wheat does not die in winter, turnips
  do not die in summer, and the starter food math stays true while
  workers and fusion come online. Seasons return as their own
  slice once automation is proven, with crop rules designed for
  them instead of inherited by accident.
- **Knockout is the sting. No permadeath.** (Micheal: "knockout is
  probably enough.") Your creatures are knocked out for a day,
  never lost. Fusion permanence and the lineage codex carry the
  weight instead.
- **Everything is 3D.** (Micheal, 2026-12-24.) Battles, homestead,
  expedition, fusion lab: 3D scenes and 3D creature bodies wearing
  their parts. The grid, clock, jobs and fusion cores are pure
  data underneath; presentation is never flat.

Build order follows the design doc: battle slice first (grid,
turns, poise, Net capture; Kiln, Shell, Gale), then homestead by
hand, jobs, fusion, the remaining bloodlines, Warlords and Spire.

## Portrait, hexes, and scale (2026-12-24, Micheal)

Portrait stays. Landscape was Rook's misread, not Micheal's ask.
Battle is a hex grid (odd-r offset, six neighbors, axial
distance), 9x12 hexes, real height tiers you can see. Monsters
fit inside their hex; scale is a standing issue to watch in
every scene, not a one-time fix.

## Gambits are progression (2026-12-24, Micheal)

Gambits work like Final Fantasy XII: something the player works
toward and builds up. Lines, conditions, and targets are earned
over time (tier, bond, nodes claimed, Warlords beaten), so a
creature's tactics grow with the empire. Early gambits are simple
(attack nearest, net the Keep), later ones are a real program
(poise thresholds, height, status, ally HP). The editor shows
locked lines as goals, not as missing UI.

## Manual first, automation earned (2026-12-24, Micheal)

In the beginning it is not auto-battle at all. The player gives
orders by hand. Automation is earned, system by system, for
everything: first gambit is "attack nearest", farm chores become
worker jobs, marching becomes patrol teams. End state: teams of
monsters auto-farming the map for resources and kills while the
player fuses favorites for farming and fighting. Nobody watches
a battle they have already solved.

Endgame needs a real reason, not completionism or vanity.
Candidate teeth, to lock with Micheal: Ascension Warlords that
adapt to your most-used bloodline and gambits, territory that
must be defended against rival empires, forbidden fusions that
open new mechanics instead of bigger numbers, and seasonal
Spire mutators that break last season's solved team.

## Build the ceiling, then ration it (2026-12-24, Micheal)

From our end we build the endgame first: the max of everything
that could possibly happen, auto-battle included, all systems
present and working. Then we take it away and add it back piece
by piece as progression. Every gate is a removal from a proven
whole, never a promise to build later. If a system cannot survive
being unlocked late, it was not designed, it was hoped.

## Random stays random, no save scumming (2026-12-25, Micheal)

"no save scumming. not everything needs to be deterministic
where random is the point." Dice sequences persist in the
save: expedition raid and spawn rolls and farm yield rolls
continue where they left off across Continue, never replay
from the seed. A save older than the field gets fresh random
dice on load, not the deterministic restart. Determinism is
for terrain and previews, where the player is promised the
same field and the exact child. Where chance is the mechanic,
chance stays chance.

## Portrait and landscape both (2026-12-25)

Supersedes "Portrait stays": both orientations were asked for on
Christmas Day. Portrait layouts are unchanged; landscape uses a
1280x720 canvas with per-control rects (ScreenScale.wide/fit).

## Not meant to win them all; gambits earned (2026-12-25, Micheal)

"I'm not meant to win them all, especially in the beginning.
I'm not even meant to have gambits yet. need to be smart to
win at first, ya know. shouldn't even have an auto play yet
even." Early fights are manual orders on a 16x14 field,
squads starting 13 hexes apart, so move and attack radius
and the terrain between the lines matter. The first capture
earns gambits and Auto together. Auto is a dumb pilot by
design; smart manual play is the early edge, and the demo
balance pin only asks Auto to win some seeds, not most.

## Progression before continuing (2026-12-25, Micheal)

Start small, grow from there. Whole loop handled in
docs/PROGRESSION.md: stages Hands, First capture,
Fusion, Territory, Spire/Ascension; gate table code
vs draft vs missing; open locks listed there. Farm
actor is tap-to-walk clicking (Rook call, Micheal
delegated); empty/plain is the farm enemy, density
landed 8dfaa62. Fight: 22x20 edge starts, manual
Move then Act, single CT bar, one bottom bar,
Auto/Gambits hidden until first capture. Map
200x200 filled then fogged. All 24 parts done.

## Homogenous UI (2026-12-25, Micheal)

One UI language every page: indigo stone panels,
gold borders, cream text, indigo/gold buttons,
one bottom bar, Menu dropdown for secondary doors,
Pause/settings corner where it belongs, text one
line where one line does it, popups dismiss outside
tap. Color direction indigo dawn/gold/cream with
bloodline accents. No page invents its own scheme.

## Proper stat identity (2026-12-25, Micheal)

"all creatures need a proper stat identity, a base,
then we roll for wilds." Bloodline base shape plus
species lean is the base; starters sit at species
base, wilds roll +-15% around their own species
base, fusion inherits dominant identity. Speed
identity rides the species lean only; bloodline
speed mods broke capture timing in sim and came out.
Existing saves keep their creatures; new captures
and new games carry identity.
