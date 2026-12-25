# Addon audit: Hero3D toolbox into ForbiddenBloodlines

Date: 2026-12-24. Scope: title, expedition map, battle, homestead/farm,
fusion lab. Toolbox: `hero3d/addons` in GodotSpike, 109 addons.
Game already carries `ui_kit`, `fat_slider`, `fat_scrollbar`.

Evidence marks:

- **[README]** verified from the addon README.
- **[code]** verified by reading addon or game code / dependency grep.
- **[guess]** fit or cost judgement, not verified by integration.

Dependency lists below are from grepping `addons/<name>/` preload paths in
each addon's `.gd` files **[code]**. A dependency named only in prose or
duck-typed hooks is called out separately.

## Headline

Use the toolbox for presentation and plumbing. Do **not** replace the
game's pure cores with toolbox lookalikes. Battle CT, poise/stun gate,
synergy, statuses, clock, save shape, roster, and terrain generation are
already implemented and pinned in `src/` **[code]**; importing `turns`,
`stagger`, `stun_gate`, `synergy`, `status_effects`, `farming`, or
`procgen` as rule owners would create two sources of truth. Several are
still useful as reference or presentation.

Best next imports, in order: `title_border`, `hud_kit`, `fx`, `audio`,
`haptics`, `atomic_json` + `save_clean`, `recipe_panel`, `talk_bubble`,
`cc_visuals`, `ui_scale`, `pause_toolkit`. Most are zero-dependency,
one-folder copies **[README/code]**.

## Already in

| Addon | State | Notes |
|---|---|---|
| `ui_kit` | In, used for buttons in title/battle/map **[code]** | Factories for button/panel/label/modal/toast/scroll, themes, focus, 44px touch floor **[README]**. Deps `fat_slider`, `fat_scrollbar` **[code]**, both already copied. Remaining work is adoption, not import: gambit editor, homestead, and fusion lab still hand-roll controls **[code]**. Cost S per screen **[guess]**. |
| `fat_slider` | In as ui_kit dep **[code]** | Use directly for volume / zoom / speed sliders in settings. Runtime. |
| `fat_scrollbar` | In as ui_kit dep **[code]** | Use for roster, codex, gambit catalog, recipe lists. Runtime. |

## Priority order

Cost key: **S** = copy folder + a few call sites, no rule change.
**M** = one screen or system rewired, needs pins. **L** = data model or
multi-screen change; do not start overnight without a slice plan.

| # | Addon | Where | Class | Deps | Cost | Why |
|---|---|---|---|---|---|---|
| 1 | `title_border` | Title | Runtime | none **[code]** | S | Procedural gold-vine/gem overlay frame, pure draw, no input, scales to aspect **[README]**. Instant title sexy. Recolor palette to indigo/gold **[guess]**. |
| 2 | `hud_kit` | Map, battle, farm | Runtime | none **[README/code]** | S-M | Bars, resource chips, timer, objective tracker, toast queue, banner, data-in/signals-out **[README]**. Replaces hand-rolled objective label, resource bar, day/move readout, capture/claim toasts. Keep `GameState.objective()` as the text source **[code]**. |
| 3 | `fx` | Battle, lab, map | Runtime | none **[code]** | S | `damage_number`, `burst`, `splat`, `slash_arc`, `wand_cast`, hitstop; one-shot, self-freeing **[README/code]**. Replaces hand-rolled `_floater` in `main.gd` **[code]** and adds capture burst, fusion flash, claim burst. Skip hero-specific `fan_of_knives`/`roundhouse_kick` **[guess]**. |
| 4 | `audio` | Everywhere | Runtime | none **[code]** | M | Sound bank + pooled manager, unknown id = silence, plus `synth.gd` procedural presets **[README/code]**. Replaces hand-rolled `_tone` pool in `main.gd` **[code]**; gives per-part one-shots, UI clicks, map ambience ids. Needs an id table and call-site swap in battle/title/map. |
| 5 | `haptics` | Battle, map | Runtime | none **[code]** | S | One node, `pulse(ms)`, wraps `Input.vibrate_handheld`, no-op headless **[README]**. Poise break, capture, KO, march confirm. Phone feel, zero risk. |
| 6 | `atomic_json` | Save | Runtime | none (leaf) **[README]**; grep hit for `save` is prose/example, not a preload **[guess]** | S | Crash-safe JSON write via tmp + rename **[README]**. `game_state.gd` save/load is hand-rolled **[code]**; swap the write/read seam only, keep save shape. |
| 7 | `save_clean` | Save load | Runtime | none **[code]** | S-M | Sanitizers for untrusted save fields: clamped ints, capped text, count maps, string lists **[README]**. Route roster/inventory/node fields through it on load. Protects Continue from a torn or hand-edited save. |
| 8 | `recipe_panel` | Farm, lab, net crafting | Runtime | none **[README/code]** | M | Recipe list + detail, craftable/search filters, missing-material highlighting, signals out **[README]**. Oven/mill recipes, net crafting, fusion costs all read as recipes **[guess]**. Data dicts in, no rule change. |
| 9 | `talk_bubble` | Farm, map, title | Runtime | none **[code]** | S | Runic speech bubbles with ?/!/mood, no readable floating words **[README]**. Workers and title creatures feel alive; respects no-floating-words law because nothing is readable **[guess]**. Caller ticks it. |
| 10 | `cc_visuals` | Battle | Runtime | none **[README/code]** | S-M | Stun stars, root vines, slow ring on the body, no word labels **[README]**. Battle currently spells status flags on nameplates **[code]**; body tells read faster. Needs meta clocks or a small adapter from battle statuses **[guess]**. |
| 11 | `ui_scale` | Everywhere | Runtime | none (leaf) **[README]** | S | Portrait 1x / landscape 2x rule plus clamped layout factor **[README]**. The game is portrait-first with expand stretch **[code]**; one shared scale rule stops per-screen font guessing. |
| 12 | `pause_toolkit` | Everywhere | Runtime | none **[README/code]** | M | Pause entries, subpanel origin tracking, settings surface host; game owns panels/scene changes **[README]**. Gives every screen the same pause/settings/back behavior instead of per-scene buttons. |
| 13 | `game_config` | Dev + settings | Dev-first, runtime-capable **[guess]** | none **[README]** | M | Declared knobs, live searchable panel **[README]**. Balance/feel tuning overnight (camera, tone, animation rates). Ship only behind a dev gate; player settings subset can graduate later **[guess]**. |
| 14 | `beam_stack_pips` | Battle | Runtime | none **[code]** | S | Pooled glowing orbs over a target, one per stack, self-hiding **[README]**. Poison stacks, Heat Sink stacks, poise pips. Bounded meshes. |
| 15 | `countdown_ring` | Battle, farm | Runtime | none **[code]** | S | Pure-draw ring fed by caller timer **[README]**. CT-to-act ring on next actor, station progress, day fraction. Cannot lie because caller feeds it. |
| 16 | `music_loop` | Title, map, battle | Runtime | none **[code]** | S | Looped scene music, one owner, bus creation, safe track swap **[README]**. Only useful once there are music files; no audio assets in tree today **[code]**. Import when a track exists. |
| 17 | `farm_status_panel` | Farm, map | Runtime | none **[code]** | S-M | Compact corner panel + roomy hub panel, data dict in, hooks out **[README]**. Homestead status / empire summary without hand-rolled labels. Palette is caller vars. |
| 18 | `cooking_stations` | Farm | Runtime | none **[code]** | M | Grill/cauldron/oven yard with hut, torches, idle fire, kind routing **[README]**. Presentation upgrade for mill/oven area; caller keeps economy/panels. Check scale against hex farm **[guess]**. |
| 19 | `bonds` | Farm/lab | Runtime | none **[README/code]** | M | Friendship points, tastes, once-per-day talk/gift, hearts, save dict **[README]**. Bond already exists in game state **[code]**; adopt only if its once-per-day/taste rules match design, else reference only **[guess]**. |
| 20 | `needs` | Farm | Runtime | none **[code]** | M | Decaying hunger/rest/mood bars, urgency, signals, manual tick **[README]**. Hunger already modeled in homestead **[code]**; useful if needs deepen beyond fed/hungry. Not a drop-in. |

## Screen by screen

### Title

- `title_border` (S): frame the arc scene. **[README]**
- `ui_kit` adoption (S): How to Play and confirm panels already kit-built
  in part; finish modal/toast usage. **[code/guess]**
- `talk_bubble` (S): title creatures mutter runes. **[guess]**
- `audio` + `music_loop` (M/S): UI clicks now, music when a track exists.
  **[README/code]**
- `fx` (S): gold burst on New Game confirm. **[guess]**

### Expedition map

- `hud_kit` (S-M): objective tracker, resource chips, day/move banner,
  claim/raid toasts. **[README]**
- `haptics` (S): march confirm, node claim, raid warning. **[guess]**
- `fx` (S): claim burst, capture return burst, Spire unlock burst.
  **[guess]**
- `transition_toolkit` (M): chunked build queue + countdown gate for
  scene changes; zero deps, caller owns reveal **[README]**. Worth it if
  map-to-battle builds hitch on phone; measure first **[guess]**.
- `transition` (M): stage cleanup/GC/hot-load prep **[README]**. Heavier,
  built for stage worlds; likely overkill for four scenes **[guess]**.
- `rivals` (M, later): seeded rival relationships, standings, spawn
  configs, JSON save **[README]**. Fits rival empires / Ascension teeth,
  not the current map. Runtime, zero deps **[code]**.
- `nemesis_toolkit` (M, later): arena-duel contract, once-only opening,
  premium reward state **[README]**. Fits Warlord/Spire duels when they
  get ceremony. Runtime, zero deps **[code]**.
- `endless_mode` (M, later): morning ladder, scale loop, spawn plans
  **[README]**. Reference for Ascension/Endless design; its act/morning
  assumptions are Scavenger-shaped **[guess]**.

### Battle

- `fx` (S), `audio` (M), `haptics` (S), `cc_visuals` (S-M),
  `beam_stack_pips` (S), `countdown_ring` (S): the feel stack above.
- `hotbar` (M): square slot row, counts, cooldowns, locks, tooltips,
  zero deps **[README/code]**. Candidate for manual orders / gambit line
  display. Check against round-action-button law before adopting
  **[guess]**; orders may stay kit buttons.
- `anim` (M): procedural lean/bob/squash/attack swing for capsule bodies
  **[README]**; deps `haptics`, `skins` by grep **[code]**. Game already
  has `creature_rig.gd` sockets/pivots/locomotion **[code]**. Reference
  for squash timing only; do not stack two rigs **[guess]**.
- `skins` (M): primitive body skins + procedural textures, visual only
  **[README]**. Possible part-surface variety later; creature bodies are
  already primitive-built **[code]**. Check palette clash **[guess]**.

### Homestead / farm

- `recipe_panel` (M), `farm_status_panel` (S-M),
  `cooking_stations` (M), `talk_bubble` (S), `hud_kit` (S).
- `hoe_tend_anim` / `watering_pose` (M each): phased tool pose math,
  pure, no game data **[README]**. Only if workers get tools in hand;
  current workers are creature bodies at chores **[code]**. Pose math
  assumes a humanoid holder **[guess]**.
- `schedule` (L): hour/activity/place follower walking a motor body
  **[README]**. Farm workers are assignment-driven, not schedule-driven
  **[code]**. Later, if workers visibly walk chores.
- `farming` (do not import as rules): plots/crops/seasons with inventory
  and loot seams, dep `daynight` **[README/code]**. Homestead core
  already owns this and seasons are off for v1 **[code]**. Reference for
  crop stage visuals only **[guess]**.

### Fusion lab

- `recipe_panel` (M): fusion preview as recipe detail, missing
  catalyst/core highlighting. **[guess]**
- `fx` (S): merge burst, forbidden-pair gold burst. **[guess]**
- `audio` (M): merge chime, forbidden sting. **[guess]**
- `choice_draft` (M, later): choice cards with rarity borders, reroll/
  skip/banish **[README]**. Fits part-choice or trait-choice moments if
  fusion ever offers a draft; current fusion is exact preview, no dice
  **[code]**, so do not force it.
- `draft_panels` (M, later): swap-at-cap / retain-one collection panels
  **[README]**. Fits relic/signature collection caps if they arrive.

## Plumbing worth taking

| Addon | Class | Deps | Cost | Verdict |
|---|---|---|---|---|
| `atomic_json` | Runtime | none **[README]** | S | Take. Crash-safe save write. |
| `save_clean` | Runtime | none **[code]** | S-M | Take. Load sanitizers. |
| `ui_scale` | Runtime | none **[README]** | S | Take. One scale rule. |
| `game_clock` | Runtime | none **[code]** | S | Maybe. Pause-frozen cooldown clock **[README]**. Battle/farm already own time **[code]**; useful for UI timers/toasts that must pause. Low priority. |
| `daynight` | Runtime | none **[code]** | M | Maybe, presentation only. Moving sun, season clock, weather scripts in folder **[README/code]**. Seasons are off for v1 **[code]**; a day-fraction sun tint on farm/map could sell End Day. Do not let it own the clock **[guess]**. |
| `economy` | Runtime | `fat_scrollbar` by grep **[code]** (README says zero deps; likely UI file) | M | Later. Wallet/currencies/catalog validation **[README]**. Pantry is a shared dict today **[code]**; adopt only if currencies/shop arrive. |
| `inventory` | Runtime | `fat_scrollbar`, `ui`, `ui_scale` **[code]** | L | Later. Bag screen, stacks, pickups **[README]**. Pantry UI could use it, but item `.tres` model is a data migration. |
| `shop_assist` | Runtime | none **[code]** | M | Later. Full buy/sell shop **[README]**. No shop in game yet **[code]**; first choice when one is designed. |
| `services` | Runtime | `atomic_json` **[code]** | M | Later. Offline achievements/leaderboards with Play Games seam **[README]**. Post-launch shape. |
| `meta` | Runtime | none **[code]** | M | Later. Between-run sinks/prestige **[README]**. Ascension meta could borrow shapes; costs are baked consts **[README]**. |
| `progression` | Runtime | none **[code]** | M | Reference. XP curve/level signals **[README]**. Creatures grow by tier/fusion, not XP **[code]**; do not bolt on. |
| `quest` | Runtime | `ui_scale` **[code]** | M-L | Partial. Dialogue box, interactables, quest log **[README]**. Objective guide already reads real state **[code]**; take `dialogue_box` only if NPCs/warband talk arrives **[guess]**. Whole addon is walking-around shaped. |
| `roster_glue` | Runtime | none **[code]** | M | Reference. Roster staleness, archetype lookup, stat fold, slot tint **[README]**. Roster screen should read it before hand-rolling; game owns roster table either way. |
| `nav` | Runtime | none **[code]** | M | Later. Grid A* **[README]**. Map path cost is BFS over terrain **[code]**; battle movement is hex reachable **[code]**. Only if bodies pathfind in 3D space. |

## Do not import as rule owners

These duplicate pinned game cores. Importing them creates dual truth.

| Addon | Duplicates | Note |
|---|---|---|
| `turns` | Battle CT in `src/battle.gd` **[code]** | Charge-time queue, preview, save dict **[README]**. Its `preview(n)` idea is worth stealing for the CT timeline **[guess]**; the queue itself stays game-owned. |
| `stagger` | Poise in battle **[code]** | Poise meter, stun, bonus drop **[README]**. Game poise has capture rules stagger does not know. Reference only. |
| `stun_gate` | `stun_gate` flag in battle **[code]** | Freedom window after stun **[README]**. Same idea, already landed turn-based; addon is seconds/meta based. |
| `synergy` | Squad synergies in battle/bloodlines **[code]** | Tag counting/threshold buffs **[README]**. Game synergy effects are bespoke per tag. |
| `status_effects` | Battle statuses **[code]** | Poison/regen DoT node **[README]**. Battle statuses are turn-ticked with capture-safe floors. |
| `combat` | Battle core | Health/Attacker nodes; deps `fx`, `status_effects`, `synergy` **[code]**. Real-time body combat, wrong genre seam. Its `hit_feedback` idea is covered by `fx` + rig flash **[guess]**. |
| `farming` | Homestead core **[code]** | See farm section. |
| `procgen` | `Battle.generate_levels`, map gen **[code]** | Seeded platform/biome generation, deps `atomic_json`, `heightmap`, `skins` **[code]**. Built for 120m hero platforms **[README]**; hex fields are another shape. Biome sky/surface ideas only **[guess]**. |
| `heightmap` | Hex terrain **[code]** | Continuous heightfield, pads, slope gates **[README]**. Battle height is discrete tiers 0-3 **[code]**. No. |
| `actor` / `ai` / hero controllers | Creature bodies/rig **[code]** | Motor bodies pressing player controls; actor deps span 11 addons **[code]**. Wrong body plan for hex tactics. |
| `save` | `game_state.gd` save **[code]** | Hero/settings/quality slots **[README]**. Take `atomic_json`/`save_clean` seams instead; do not adopt hero save shape. |
| `ui` (whole) | `ui_kit` + screens | HUD/menus/hotbar/flow, deps `fat_scrollbar`, `fat_slider`, `ui_scale` **[code]**. Cherry-pick nothing until a named gap appears; ui_kit is the layer under it **[README]**. |
| `hud_toolkit` | `hud_kit` choice | Modular HUD/hotbar, dep `ui` **[code]**. Heavier and match-shaped; `hud_kit` is the cleaner fit **[guess]**. |
| `input` | Touch-first controls | Rebindable keyboard, dep chain incl. `hero_controller` **[code]**. ESDF law noted; revisit for desktop build. |

## Dev-only: use, never ship

Classification from README where stated; otherwise **[guess]** by purpose.
Keep these out of the shipped game tree or behind a dev gate with one
removable line, per toolbox law.

| Addon | Use here |
|---|---|
| `save_inspector` | Inspect/backup/restore the empire save while debugging Continue. README: development tool, never ships **[README]**. |
| `art_pipeline` | Palette/contrast checks for bloodline colors, contact sheets of creature bodies. README: panel never ships **[README]**. |
| `assets_compliance` | Check the game is actually using toolbox assets vs greenfield. README: dev toolbox, never ships **[README]**. |
| `dev_portal` | God mode / time scale / teleport panel for playtest builds **[README]**. Dev gate only. |
| `project_doctor` | Read-only scan for export/runtime breakage **[README]**. Run before packaging; do not ship. |
| `perf_recorder` | Frame-time percentiles on phone builds, battle/map marks **[README]**. Dev builds. |
| `game_config` | Live balance/feel knobs overnight **[README]**. Dev gate; graduate a player settings subset later **[guess]**. |
| `economy_matrix` | Simulate pantry/node economy before changing yields **[README]**. Data/sim tool, not runtime UI **[guess]**. |
| `release_gate` | Hide unwired billing/ads/sign-in surfaces in release builds **[README]**. Runtime-shaped but only matters at store time; classify release plumbing, not gameplay. |

## Rejected for this game

- Hero-body stack: `hero_controller`, `hero_controller_2d`, `actor`,
  `ai`, `armor_toolkit`, `held_weapon`, `blink_toolkit`, `orbitals`,
  `skyhook_toolkit`, `slope_plant`, `floor_clamp`, `character_creator`,
  `cc_visuals` excepted above as status tells. **[guess]** Wrong genre:
  no walking hero in v1; farm walking is undecided.
- Arcade/cartridge stack: `arcade`, `match`, `lobby`, `net`,
  `scoreboard`, `scoreboard_toolkit`, `countdown_ring` excepted above,
  `beam_stack_pips` excepted above. **[guess]**
- Scavenger-shaped: `crafting_hotbar_toolkit`, `loot_chest_toolkit`,
  `premium_catalog`, `victrola`, `radio`, `fishing_pose`,
  `neutral_engage`, `contact_gate`, `awareness`, `spawn`,
  `placeables`, `triggers`, `difficulty`, `cleanse`, `slow_toolkit`.
  Some contain reusable math **[guess]**; none beats a named need today.
- `localization`: later, when strings freeze. **[guess]**

## Suggested overnight sequence

1. `title_border` on title. S, visible immediately.
2. `fx` + `haptics` in battle; delete hand-rolled floater. S.
3. `hud_kit` objective/resources/toasts on map. S-M.
4. `audio` id table; swap `_tone` call sites; UI clicks. M.
5. `atomic_json` + `save_clean` under save/load; pin corrupt-save load.
   S-M.
6. `ui_scale` + `pause_toolkit` across screens. M.
7. `recipe_panel` for oven/mill/nets; `farm_status_panel` on farm. M.
8. `talk_bubble` workers/title; `cc_visuals` battle status tells. S-M.
9. Dev-only, not shipped: `game_config` knobs, `save_inspector`,
   `project_doctor` before packaging.

Each import: copy folder, one preload line, suites green, no SCRIPT
ERROR, then pipe. If an addon needs a rule change to fit, stop and
write the gap down instead of bending the game to the addon.
