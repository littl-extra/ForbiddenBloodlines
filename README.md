# Forbidden Bloodlines

Six bloodlines, four body slots, 21 fusion signatures. Break a
beast's poise and net it, put workers on the farm chores, fuse
parents through cooked meals, and take counter-squads up the Spire.

Vision: [docs/VISION.md](docs/VISION.md). Design:
[docs/DESIGN.md](docs/DESIGN.md). Locked calls:
[docs/DECISIONS.md](docs/DECISIONS.md). In short: fights run on
gambits, seasons are off for v1, knockout for a day is the sting,
no permadeath, and everything is 3D.

## State

Slice 1, the battle core, is what stands here now:

- Tile grid with levels 0 to 3, height and facing bonuses.
- Charge-time turns with `shift_ct()` (Shock, Tailwind and kin
  move the counter directly, negative included, floored at -50).
- The matchup wheel: each bloodline beats the next two, loses to
  the previous two, even with its opposite. Strong hits break
  poise faster than they kill, so type advantage is how you capture.
- Poise breaks stun, the filling hit cannot kill, and a Net thrown
  into the window captures for sure. Flag a wild foe Keep and the
  squad stops hurting it and nets it instead.
- Gambits drive every creature: tier + 1 lines, read top down.
- Kiln, Shell and Gale fielded with their 12 parts and 6
  signatures. The other three bloodlines, homestead, jobs, fusion
  screen and Warlords follow the design doc's build order.
- Your creatures are knocked out for a day, never lost.

The main scene is a watchable auto-battle on that core: three of
yours against three wild, one wild flagged Keep so the Net comes
out. Pause, step, restart, and toggle Keep from the buttons. Every
restart reseeds, so each round is a new fight. Across 100 varied
seeds the squad wins about 72 and nets the Keep foe about 92.

Slice 2 stands beside it: the homestead by hand. Sixteen plots,
four hens, one mill, one oven, on the 720-second day clock with
seasons off. Tap a plot to till, sow, water, harvest. Wheat yields
1 to 2 grain plus its seed back; turnips return seed too, so no
field stalls. A bake takes 60 game seconds, so one oven tops out
at 12 bread a day, and the starter setup (8 wheat plots, 4 hens)
lands 8 to 12 bread a day, averaging 10. Favorite meals build
bond; a hungry creature never dies.

Worker jobs stand now too: assign a creature and its bloodline
chore leaves your hands. Briar farms, Mire waters and collects,
Gale mills, Kiln cooks, Shell hauls and harvests, Fang hunts meat.
Dominant job rank equals tier, second job one lower, Apex tier
plus one; each rank covers 4 plots or 2 stations, and a hungry
worker does half work. The Workers button on the farm screen
assigns a demo crew. Vision: [docs/VISION.md](docs/VISION.md).

Fusion stands in the lab, in 3D: two bonded parents, the meal
decides who leads, the child preview stands between them wearing
its chosen parts. Exact preview, no dice. Grafts keep the higher
tier, Forbidden pairs cost an Heirloom Core, two tier 3s cost a
Pristine Catalyst, parents stay in the lineage codex, and fusion
locks when you own only two creatures. Lab button on the battle
screen.

The expedition map joins the stages, in 3D: march the warband,
stand on a den or node and Fight, gambits run the battle,
captures join the roster, wins claim farmsteads, sawmills and
mines that pay daily yields. Nets craft from wood and fiber.
Unguarded nodes risk raids and stop producing until won back;
dens respawn. Two Warlord strongholds, the aerial poison swarm
and the high-ground artillery wall, gate the Astral Spire; the
first pays your first Heirloom Core, Spire wins pay a Pristine
Catalyst and a Core. Warlord beasts cannot be netted. Map button
on the battle and farm screens.

One empire state joins it all: a single roster and pantry across
map, farm and lab, saved between sessions. A capture on the map
can work the farm that evening; End Day pays node yields, runs
the farm clock, feeds everyone and grows bond on favorite meals;
the lab fuses roster parents and keeps the lineage codex.

All 21 fusion signatures fight now: Everburn permanent fire,
Heat Sink stacking, Thunderhead chain shock, Septic Bite poison
pops, Marsh Gas detonations, Blood Furnace CT refunds, Tar Pit
drag, Seedstorm briar trails, Counterbite, Plaguebearer spread,
and the rest, each supplying its own effect with no part needed.

## Run

Godot 4.8-stable. Open the project and run, or headless:

```bash
godot --headless --import
godot --headless --fixed-fps 60 -s tests/test_battle_slice.gd
godot --headless --fixed-fps 60 -s tests/test_homestead.gd
godot --headless --fixed-fps 60 -s tests/test_fusion.gd
godot --headless --fixed-fps 60 -s tests/test_expedition.gd
godot --headless --fixed-fps 60 -s tests/test_empire.gd
godot --headless --fixed-fps 60 -s tests/test_signatures.gd
```

Tests print PASS/FAIL per check and exit non-zero on any FAIL.
