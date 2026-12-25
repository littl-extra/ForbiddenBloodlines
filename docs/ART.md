# Forbidden Bloodlines art direction

Drafted 2026-12-24 on Micheal's word: painted properly, monster
cards with stats and abilities and parts, all parts sexy with
eyes on, utilize the robust character creator, menus, icon,
UIs, character screens, a farm he can move in with size and
shape, animals and all the skins. This doc is the spec the
overnight build works from. Nothing here closes on a suite;
eyes on screenshots from Micheal's phone close it.

References stay the three he named: Jade Cocoon first (indigo
merge stage, creature center stage, roster side list, stat
deltas with arrows), FFT presentation (chunky height, terrain
fills frame, unit card, CT timeline), HoMM (painterly map,
hex battle, distinct structures, resource bar). Painted means
HoMM map painterliness carried into every screen, not flat
color primitives with good intentions.

## Painted style rules

### The one-sentence look

Hand-painted storybook creatures with real light on them:
warm key light, indigo shadow, saturated bloodline color worn
like heraldry, every surface carrying a procedural painted
texture so nothing reads as bare plastic.

### How painted is built here

Generated images are in scope since Micheal opened the Art
channel 2026-12-24: backgrounds, plates, and painted assets
render and review there, hand to main front confident, main
front lands and pipes. Procedural construction below remains
the creature and surface foundation.

- Surfaces come from the Hero3D skins addon textures
  (`addons/skins/textures.gd`): fur, scale, cloth, bark, leaf,
  stone, cobble, grass, dirt, thatch, plank, metal. Greyscale
  tileable patterns tinted by albedo, deterministic, triplanar,
  normal maps on structural kinds. A creature hide is fur or
  scale texture in bloodline color, never a flat sphere.
- Bodies move from raw primitives to the character creator's
  construction language: lathe/profile `ArrayMesh` parts with
  elliptical cross-sections and analytic smooth normals, PBR
  materials (roughness, metallic, clearcoat, rim, emissive).
  The creator proves the pipeline; creature parts adopt it
  socket by socket (Head, Limbs, Hide, Tail, Torso).
- Quality tiers follow the creator and skins pattern: normal
  shipped look, best tier for title, lab, and card portraits.
  Phone budget first; best tier is preview candy, not default.
- Rim light is the painted edge. Every creature material gets
  a soft rim in its accent color so silhouettes pop against
  terrain the way painted sprites pop against a painted map.

### Light

- One warm sun, low angle, long shadows: late afternoon on
  the farm and map, golden hour as the house light.
- Indigo ambient everywhere (Jade Cocoon): shadows go violet,
  never grey. Night and lab deepen the indigo, fire and
  windows answer warm.
- Battle keeps the sun but raises ambient so both squads read
  at phone size. Lab is a stage: indigo dark, one warm spot
  on the child, parents in cooler rim.
- Emissive is rationed: ember cores, eyes at night, Spire
  crystal, signature crowns, UI gold. If everything glows,
  nothing is forbidden.

### Silhouette law

- Read the animal before the nameplate. Dominant bloodline
  sets proportions and crest (already in creature_body.gd);
  species sets body plan; parts set the four readable shapes;
  tier sets size; signature sets ring and crown. Five layers,
  each legible alone at battle distance.
- One tile tall, filling its hex, never spilling two hexes
  except tier 4 and Warlord beasts, which earn the spill.
- Wings are two-segment with a membrane or feather fan, never
  flat plates. Tails have a tip shape that names the skill.
  Heads carry the weapon shape forward where the eye lands.

### Palette per bloodline

Dominant color is the body; second bloodline is accent trim,
ring, and rim. Each bloodline owns a base, a light, a deep,
and a signature accent. Current flat colors in
creature_body.gd are the seed; painted versions deepen the
shadow side toward indigo and warm the lit side.

| Bloodline | Base | Lit | Deep shadow | Accent | Material |
| --- | --- | --- | --- | --- | --- |
| Kiln | ember orange | molten gold | charcoal plum | white-hot core | charred scale, emissive cracks |
| Briar | leaf green | spring yellow-green | forest indigo-green | pollen pink, sap amber | bark and leaf, glossy sap |
| Shell | warm stone grey | sand | slate violet | moss, bronze rivets | stone and scale, matte |
| Fang | dusk violet | orchid | near-black plum | blood red, bone white | sleek fur, wet sheen |
| Gale | sky blue | cloud white-blue | storm indigo | lightning yellow | feather cloth, airy rim |
| Mire | bog green | algae chartreuse | peat brown-black | bile acid green, bubble pearl | ooze clearcoat, bubbles |

Terrain palette answers the creatures: grass caps warm green,
cliff sides earth brown, bog teal-dark, briar deep green,
fire orange-white, road tan, river blue with painted sparkle.
UI indigo and gold sits over all of it without fighting.

### Materials per surface

- Hide by bloodline: Kiln charred scale with emissive crack
  lines; Briar bark plates with leaf fringe; Shell stone
  plating with bronze rivets; Fang short fur with sheen;
  Gale feather rows; Mire clearcoat ooze with bubbles.
- Eyes: glossy, catchlight dot, bloodline iris color, blink
  in idle. Eyes on means eyes alive, not two black beads.
- Bone, horn, beak, claw: warm ivory, roughness mid, never
  pure white. Metal only where earned: rivets, net weights,
  Spire trim, UI gold.

## The 24 parts: visual spec

Shape is the ability read. Color follows the part's own
bloodline, not the wearer's dominant, so a chimera shows its
recipe at a glance. Motion tell is the idle or wind-up cue
that says what the part does before it fires.

### Heads (attack, 100 CT)

- **Ember Lob (Kiln):** furnace throat, glowing coal visible
  in an open jaw, ember crest swept back. Tell: throat
  brightens and head rears before the lob arcs.
- **Vine Lash (Briar):** long prehensile vine tongue with a
  thorn hook tip, leaf frill behind the jaw. Tell: vine
  coils and uncoils, tip tasting the air toward foes.
- **Ram (Shell):** flat armored brow plate, curled horns,
  nostril steam. Tell: head lowers and paws ground; the
  whole body is the projectile.
- **Rend (Fang):** narrow muzzle, oversized fangs, jaw scar
  stripes in accent. Tell: lips curl, head weaves side to
  side, fangs catch light.
- **Arc Beak (Gale):** hooked golden beak with a lightning
  groove, crest fin. Tell: beak clicks, tiny arcs jump
  between tip and crest.
- **Bile Spit (Mire):** swollen throat sac, translucent acid
  green, dripping chin. Tell: sac pulses and inflates
  before the spit.

### Limbs (movement)

- **Blast Hop (Kiln):** piston hind legs, ember vents at the
  heel, scorched feet. Tell: crouch compresses, vents glow,
  hop leaves a fire kiss on the tile.
- **Rootstride (Briar):** root legs with toe tendrils, bark
  knees, leaves at the ankle. Tell: tendrils grip and
  release each step, briar sprouts in the footprint.
- **Burrow (Shell):** shovel claws, low wide stance, dirt
  skirt. Tell: claws churn, body sinks half a tile before
  passing under.
- **Pounce (Fang):** long digitigrade legs, dewclaw blades,
  coiled spine. Tell: hindquarters sway, tail stills, the
  freeze before the leap.
- **Wings (Gale):** two-segment wings, feather rows in
  accent gradient, strong chest. Tell: wings half-open at
  idle, beat hard on move, fold to land.
- **Slither (Mire):** no legs, long low body, fin ridge,
  wet trail. Tell: S-curve undulation, bog gloss left on
  tiles crossed.

### Hides (passive)

- **Char Skin (Kiln):** blackened plates, emissive cracks,
  heat shimmer at the edges. Tell: cracks brighten when a
  melee attacker closes in.
- **Sap Skin (Briar):** glossy amber-green shell, sap beads
  that swell and drip. Tell: a bead drops and the HP tick
  floats; regen you can see.
- **Plating (Shell):** overlapping stone plates, bronze
  rivets, moss in the seams. Tell: plates shift and clack
  when facing a foe; front is visibly the wall.
- **Blood Scent (Fang):** red dorsal spikes, scarred hide,
  nose always working. Tell: head turns toward the most
  wounded foe on the field.
- **Slipstream (Gale):** swept fins along the flanks,
  feather streamers. Tell: streamers flutter after moving;
  the evasive window reads as speed lines made flesh.
- **Ooze (Mire):** translucent gel coat, bubbles rising,
  drips that pull back in. Tell: statuses visibly slide off
  in drips as durations shorten.

### Tails (quick, 50 CT)

- **Smoke Veil (Kiln):** smokestack tail, drifting grey
  puffs with ember flecks. Tell: puffs thicken when ranged
  foes aim; veil is a cloud, not a stat.
- **Pollen Puff (Briar):** flower bud tail, pink petals,
  pollen motes. Tell: bud opens toward the hurt ally
  before the heal drifts over.
- **Upheave (Shell):** club tail ending in a stone block,
  cracked and mossy. Tell: tail drags a furrow, then slams;
  the tile rises under the blow.
- **Mark (Fang):** thin tail with a red stinger flag.
  Tell: tail points at the marked foe like a hunting dog;
  squad eyes follow it.
- **Tailwind (Gale):** three feather vanes fanned wide.
  Tell: vanes beat once and the ally's CT bar surges with
  visible wind lines.
- **Siphon (Mire):** tube tail with a bulb reservoir,
  translucent. Tell: bulb fills green as it drains a
  poisoned foe, then empties into the wearer.

## Species skins: 18

Species is the body plan under the parts. Each gets a skin:
proportion, coat pattern, face, and one signature feature.
Wild spawns wear species skin pure; fused children keep the
dominant parent's species plan with the second bloodline's
accent pattern bleeding in (stripes, spots, or gradient).

- **Ember Pup (Kiln, power):** stocky pup, oversized paws,
  ember freckles, flame-tip ears.
- **Cinder Boar (Kiln, HP):** barrel body, ash-grey bristles
  over ember hide, tusk pair, smoking snout.
- **Ash Fox (Kiln, speed):** slim fox, ash-white coat, ember
  socks and tail tip, tall ears.
- **Thorn Hare (Briar, speed):** long ears with thorn tips,
  spring legs, dappled leaf coat.
- **Moss Stag (Briar, HP):** tall stag, moss blanket back,
  antlers with hanging vines.
- **Bramble Badger (Briar, guard):** low wide badger,
  bramble stripe down the spine, digging claws.
- **Crag Turtle (Shell, guard):** domed crag shell with a
  peak, stone flippers, patient eyes.
- **Bastion Crab (Shell, poise):** fortress crab, wall
  claws, crenellated shell rim.
- **Pebble Goat (Shell, speed):** small goat, pebble
  clusters on the back, spring hooves.
- **Dusk Cat (Fang, speed):** sleek cat, dusk gradient coat,
  crescent ear marks, long tail.
- **Grave Wolf (Fang, power):** heavy wolf, gravestone-grey
  mane, scarred muzzle.
- **Night Ferret (Fang, poise):** long low ferret, mask
  markings, cannot be cornered posture.
- **Squall Jay (Gale, speed):** crested jay, storm-blue
  wings, white belly, cheek flashes.
- **Storm Kite (Gale, power):** raptor kite, forked tail,
  lightning-streak primaries.
- **Cloud Bat (Gale, HP):** round bat, cloud-fluff body,
  big ears, membrane wings with sky gradient.
- **Bog Toad (Mire, HP):** wide toad, lily pad on the back,
  bubble warts, throat bellows.
- **Silt Eel (Mire, speed):** ribbon eel, silt-brown to
  acid-green gradient, fin frill.
- **Fen Snail (Mire, poise):** spiral shell with fen
  carvings, eyestalks, slime trail that glistens.

Trait tells ride on top: Quickblood leg streamers,
Stonebelly wider torso with stone plates, Longstride longer
limbs, Far Voice throat sac or ear flare, Green Thumb leaf
hands, Tireless calm half-lidded eyes. Rare reads rare.

## Monster card anatomy

The card is the creature's portrait and papers in one. Used
in roster, battle unit card (compact), lab parents and
result, capture reveal, and codex. Jade Cocoon roster list
meets FFT unit card, painted.

- **Frame:** indigo stone panel, gold filigree corners,
  bloodline-colored top banner. Forbidden pairs get a gold
  crown notch on the frame; Apex gets a double banner.
- **Portrait:** the actual 3D body on an etched disc, slow
  turntable, rim light in accent. Not a flat icon; the card
  shows the creature you own, parts and all. Compact battle
  version freezes a three-quarter pose.
- **Nameplate:** name, species, tier pips (1 to 4), bond
  hearts (0 to 3), assignment badge (squad, worker job icon,
  KO moon).
- **Bloodline diamond:** dominant and second on the wheel,
  immunity named, signature name in gold under it.
- **Stats:** HP, Power, Guard, Speed, Poise as painted bars
  with numbers; species lean marked with a small arrow;
  fusion preview shows delta arrows green up, red down.
- **Parts row:** four part icons (head, limbs, hide, tail),
  each in its own bloodline color, tap or hover names the
  part and its effect in one plain line.
- **Abilities:** signature effect one line, trait one line,
  favorite meal with meal icon, job rank and chore icon.
- **Gambit strip:** the creature's program as small
  condition-to-action chips, locked lines greyed with their
  earn source. The card is where the brain is read.
- **Lineage foot:** parents' names for fused creatures,
  codex number, capture day and den. A chimera carries its
  history on its card.

Capture reveal uses the full card with a stamp animation:
NETTED, then the card slides into the roster. Fusion result
card builds piece by piece as parts lock in.

## Icon set

Painted icons, one language: bold silhouette, bloodline or
gold on indigo chip, readable at 44px touch floor. Drawn
procedurally (shapes and gradients in code) until a painted
sheet exists; never emoji as UI.

- Bloodlines: flame, leaf-thorn, shell dome, fang, wing,
  droplet. Six, used everywhere type is named.
- Parts: 24 icons matching the part spec silhouettes.
- Stats: heart, sword-arm, shield, boot-wing, poise ring.
- Statuses: burn flame, poison bubbles, bleed drop, root
  vine, shock bolt, mark flag, stun stars, KO moon.
- Actions: head strike, tail swirl, net, wait hourglass,
  retreat arrow, advance arrow, hold shield, take ground
  flag on a peak.
- Resources and meals: wood, fiber, stone, net, wheat,
  flour, egg, bread, omelet, roast, stew, skewer, elixir,
  raw meat, Heirloom Core, Pristine Catalyst.
- Nodes: den paw, farmstead barn, sawmill saw, mine pick,
  stronghold wall, Spire crystal, homestead house.
- Jobs: till, water drop, mill wheel, oven flame, haul
  crate, hunt fang, guard shield.
- UI: march boot, fight crossed heads, end day moon-sun,
  gambit list, auto gear-eye, keep heart-net, objective
  banner, save quill, settings sliders.

## Menu and UI language

- **House style:** indigo stone panels, gold trim, parchment
  text, bloodline color as accent only. ui_kit factories
  carry it (dark preset tuned to indigo and gold); panels
  get stone texture from skins, buttons get a painted bevel
  and a pressed sink. No flat grey boxes anywhere a player
  looks.
- **Title:** painted key art composition in 3D: six starters
  in an arc on the etched disc, Spire behind, golden hour
  rim, title in gold serif with a bloodline diamond under
  it. title_border addon frames it. Continue shows day and
  roster count; New Game confirms with a Cancel.
- **Map:** HoMM painterly hexes, structures distinct, bottom
  resource bar with icons, objective banner top in gold,
  march popup as a parchment card with cost in boot icons.
- **Battle:** FFT unit card bottom-left (compact monster
  card), CT timeline portraits left edge using card
  portraits, order buttons as painted chips with part icons,
  think label naming the gambit line, victory panel as a
  stamped card.
- **Character screens:** roster grid of monster cards, tap
  to full card with gambit editor beside it; squad and
  worker assignment by dragging cards between two painted
  trays (Marching, Working). Lab keeps Jade Cocoon staging
  with parent cards flanking the result card.
- **Farm HUD:** minimal. Objective whisper top, chore prompt
  over the thing you stand near, pantry as a basket panel.
  The farm is a place, not a spreadsheet; numbers live on
  cards and panels you open on purpose.
- **Type:** one display serif for titles and card names, one
  clean sans for numbers and buttons. Numbers tabular.
  Text shadow indigo, never pure black.

## The farm: walkable, size and shape

Micheal moves there too. The homestead becomes the one
on-foot space the design always said: live clock, chores by
hand until workers take them, creatures visibly working.

- **Shape:** a walled yard on a gentle terrace, roughly
  40 by 30 meters, portrait-friendly camera. Long axis
  north-south: gate and path south, house and lab door
  north, fields west, stations and coop east, pond corner
  southeast for Mire water. Fence and hedge boundary, painted
  gate arch with the bloodline diamond.
- **Fields:** 16 plots in a 4 by 4 block west, each plot
  2 by 2 meters with path gaps, soil state painted (bare,
  tilled rows, sprout, grown, ready gold). Crop silhouettes
  per type: wheat sheaves, turnip tops, ember pepper bushes
  with glowing fruit.
- **Stations east:** mill with turning wheel and flour dust,
  oven with chimney smoke and warm door glow, workbench for
  nets, storage silo and pantry crates that fill visibly.
- **Coop:** hen house with ramp, hens pecking and wandering
  a fenced run, eggs appearing in nests. Hens are animals
  with skins too: white, speckled, ember-red, each with a
  peck and scratch cycle.
- **Animals:** workers at their chores with job animation
  (Briar tilling, Mire watering with spray, Gale at the mill,
  Kiln at the oven, Shell hauling crates, Fang returning
  with meat at day end). Squad creatures rest near the
  house, bond hearts over favorites at feeding.
- **Player avatar:** built by the character creator
  (`CharacterCreator.build(data, quality)`), feet at y=0,
  limb_anim poses. Creator screen at New Game and a mirror
  in the house: body, face, hair, outfit in empire colors,
  signature accessory. Data saved in the empire save;
  shareable CC1 code shown on the character screen.
  Movement: virtual stick plus ESDF/WASD, walk and jog,
  camera follows at a painted diorama angle, pinch zoom.
  Interact prompt over plots, stations, hens, creatures:
  one button does the next chore, same tend logic as now.
- **Day feel:** sun tracks the 720-second day, golden hour
  to indigo dusk, oven and window light take over, fireflies
  over the pond. End Day is walking to the house door or the
  moon button; night report card lists names, not counts.

## Animation list

Procedural rig already breathes, bobs, wags, flaps, lunges.
Painted pass adds intention:

- Idle per bloodline: Kiln ember pulse, Briar sway, Shell
  slow blink and settle, Fang ear twitch and scan, Gale
  wing shuffle, Mire bubble rise.
- Locomotion per limbs part: hop arc with squash, rootstride
  tendril steps, burrow sink and surface, pounce coil and
  leap, wing beat and glide, slither undulation. Walk bob
  and leg swing exist; gaits make them species-true.
- Attacks per head part (exists in first form): lob rear and
  spit arc, vine stretch, ram charge, rend twist, beak
  double-peck, bile inflate and spray. Projectile and trail
  per type: ember arc, vine line, shock bolt, bile glob.
- Tail skills: veil puff, pollen drift, upheave slam and
  tile rise, mark point, tailwind gust, siphon drain fill.
- Reactions: hit recoil and flash (exists), poise crack
  shake, stun stars orbit, KO fall and Z drift, capture net
  arc and wrap, Keep heart pulse.
- Signature moments: crown glint, ring flare on trigger,
  Everburn tile ignite, World-Root ring sprout, Tar Pit
  drag lines. One readable beat per signature.
- Farm life: chore loops per job, hen peck/scratch/lay,
  mill wheel, oven smoke, crop sway, pond ripple, avatar
  walk/jog/interact bend, creature greet hop when you pass.
- UI motion: card slide and stamp, delta arrows pop, panel
  rise, button sink, objective banner unfurl. Fast, never
  blocking input.

## Overnight build order

One verified slice per watchdog run, suites and scene boots
green before pipe, screenshot from the phone is the verdict.
Order is dependency-first: materials make everything painted
at once, cards make creatures collectible, farm makes it a
place.

1. **Painted materials:** copy skins addon, creature hides
   and terrain wear fur/scale/stone/grass textures, rim
   accent, eye catchlights and blink. Screenshot: battle.
2. **Part silhouettes:** lathe/profile heads and tails per
   spec, two-segment wings with feather rows, tip shapes.
   Screenshot: six starters lineup on title.
3. **Species skins:** 18 body plans with coat patterns and
   signature features, trait tells. Screenshot: roster of
   wild captures, all six bloodlines.
4. **Monster card:** full card scene, compact battle card,
   capture reveal stamp, roster grid. Screenshot: card of a
   fused chimera with parts row and gambit chips.
5. **Icon set:** procedural painted icons wired into map
   resource bar, battle orders, status flags, node labels.
   Screenshot: battle and map HUDs.
6. **Menus:** title_border frame, indigo stone panels,
   character screen with squad/worker trays, lab parent
   cards. Screenshot: title, roster, lab.
7. **Farm walkable:** terrace layout 40 by 30, avatar from
   character creator, stick and ESDF movement, interact
   prompts, hens and worker chore loops, day light track.
   Screenshot: Micheal standing in his farm at golden hour.
8. **Animation depth:** gaits per limbs, signature beats,
   net arc, stun stars, farm life loops. Screenshot: video
   frames or burst stills from play.

Verification each slice: six suites exact, five scene boots
clean, CI green, phone synced, then Micheal's eyes. A slice
that reads flat or blobby in his screenshot is not done,
whatever the suite says. Painted properly is a verdict he
gives, not a claim we make.
