# Menu and overlay audit

Date: 2026-12-24. Scope: `title.gd`, `expedition.gd`, `main.gd`
(battle), `homestead.gd`, `fusion_lab.gd`, `roster.gd`, against
`docs/ADDON_AUDIT.md`, the menu section of `docs/ART.md`, and the
Hero3D toolbox at `hero3d/addons` (109 addons). Game tree already
carries `ui_kit`, `fat_slider`, `fat_scrollbar`.

Method: static read of every Control, label, panel and button with
its coordinates, plus the scene-change graph. Coordinates below are
logical pixels in the 720x1280 portrait viewport
(`stretch/mode=canvas_items`, `aspect=expand`, orientation sensor).
Geometry claims are arithmetic on those coordinates; the render
walk at the end is how each claim gets eyes on it. Nothing here
was rendered for this audit, so treat overlap findings as
"rectangles intersect" and confirm visually before redesigning.

Bar, Micheal's words: sexy, intuitive. Painted indigo stone and
gold, one plain rule at a glance, no flat grey boxes, no floating
readable words in the 3D world, buttons tell the truth.

## Headline

The bones are good: every scene has a way out, order buttons tell
the truth, the objective guide reads real state, night report
names consequences. What is missing is one house system. Four
scenes use `ui_kit` buttons; two scenes (homestead, fusion lab)
hand-roll raw `Button.new()` with default Godot grey. Panels are
hand-rolled `StyleBoxFlat` everywhere, each scene inventing its
own indigo and gold. There is no modal discipline (no dim layer,
underlying buttons stay live), no global pause/settings/back, no
app icon, and almost every layout is fixed portrait coordinates,
so landscape leaves the UI huddled left while the 3D fills.

`ui_kit` already ships most of the cure and is barely used: it has
modal + dim layer, toast, tooltip, tabs, scroll area, progress,
badge, icon button, toggle, slider, dropdown, responsive
breakpoints, safe-area rect, focus chains and a 44px touch floor.
Adoption, not invention, is the main menu work. The genuinely
from-scratch list is at the end and is mostly art: painted icons,
card frame, hex terrain, look genome.

One supersede note: `docs/ADDON_AUDIT.md` rejects
`character_creator` as wrong-genre. `docs/ART.md` later locks the
walkable farm with a creator-built avatar. ART.md wins;
character_creator is in, for the avatar and creator screen only,
never for creature bodies.

## Navigation graph and dead ends

```
title --Continue/New Game--> expedition (map)
title --Watch Endgame-----> battle (demo, no pending)
map --Fight---------------> battle --Map/victory--> map
map --Farm----------------> homestead --Map--> map, --Lab--> lab
map --Lab-----------------> fusion lab --Map--> map, --Farm--> farm
map --Cards---------------> roster --Map--> map
```

Dead ends and traps, worst first:

1. **No way back to title, anywhere.** No scene offers Title,
   Settings, or Quit. A player who wants volume, a new empire, or
   out must kill the app. `pause_toolkit` plus a settings panel
   is the fix; title needs a settings door too.
2. **Battle Map button mid-fight is a silent abandon.**
   `_resolve_pending()` returns early when there is no winner, so
   tapping Map mid-battle leaves the pending fight unresolved
   with no confirm, no retreat cost, no message. Either label it
   Retreat with a confirm, or disable it until the fight ends.
   As-is it reads as navigation and acts as surrender.
3. **Watch Endgame battle exits to the map**, not back to title.
   A demo door that deposits a new player into their empire map
   mid-flow. Return to title when there was no pending battle.
4. **Roster is only reachable from the map** and only exits to
   the map. Cards are wanted from farm (who is working) and lab
   (who can fuse) too. Add Cards doors there, exit to origin.
   This is exactly the subpanel-origin problem `pause_toolkit`
   exists to own.
5. **No codex, pantry, or settings surface exists.** Lineage
   codex, full pantry, gambit catalog, and save management have
   data but no screen. Not dead ends today; they become menu
   debt the moment a player asks "where are my parents / meals".
6. **Modals are not modal.** How to Play, New Game confirm,
   march popup, night report, gambit editor and victory panel
   all float over live buttons with no dim layer. Taps pass
   around them; two panels can stack (editor over victory,
   report over march popup). `ui_kit.modal` + `dim_layer` is
   already in the tree and unused.

## Per-scene inventory

### Title (`title.gd`, ui_kit buttons)

Overlays: How to Play panel (60,300, 600x640), New Game confirm
panel (80,520, 560x300). Buttons: Continue (400x84, only with
save, shows Day and creature count), New Game (400x84), How to
Play (400x72), Watch Endgame (300x60, ghost), Got it (300x72),
Yes new empire (480x76), Keep my empire (480x76). Labels: title,
subtitle, Merry Christmas line at y1210.

Findings:

- **Panel buttons live outside their panels.** Got it sits at
  y980, below the How panel's bottom edge (940). Yes/Cancel sit
  at y850/940, below the confirm panel's bottom (820). They are
  shown/hidden by `visibility_changed`, so they work, but
  visually the panel is a text box and its actions float over
  the menu buttons behind it. With a save, Got it (980-1052)
  overlaps New Game (924-1008) and How to Play (1028-1100)
  rectangles. Confirm buttons overlap How/Watch the same way.
  This is the single most broken-looking menu in the game.
- No dim layer: Continue/New Game stay tappable around both
  panels. A player can open How to Play and tap New Game
  through the gap.
- Button stack starts at fixed y820. With a save the stack ends
  at 1176, gift line 1210: fine in portrait, all left-of-center
  dead space in landscape, and the 3D arc is centered on the
  portrait frame, so landscape composition breaks first here.
- Watch Endgame is a dev/ceiling door wearing player clothes.
  Keep it (Micheal wants to watch the ceiling) but style it as
  a deliberate showcase door, and return to title after.
- Merry Christmas line is hardcoded seasonal text. Lovely for
  the present; it needs a date gate or removal before any
  wider build, and it is personal text in a shipped screen.
- No settings, no version, no credits, no save-slot info beyond
  Continue's label. Continue trusts file existence; a torn save
  still shows Continue (see `atomic_json` + `save_clean`).

Toolbox: `title_border` frame (S, first), `ui_kit.modal` for
both panels, `talk_bubble` runes over the arc creatures,
`audio` UI clicks, `fx` gold burst on confirm, `haptics` on
New Game. Character creator screen slots between New Game and
map when the farm avatar lands (ART.md), built on
`character_creator` install panel, which already uses ui_kit.

### Expedition map (`expedition.gd`, ui_kit buttons, hand panels)

Overlays: objective banner (30,72, 660x90), status label
(bottom-anchored, offsets -430..-200), resource bar panel
(bottom, -218..-154) with label, march popup (center-bottom,
500x190) with March/Cancel hand-rolled buttons, night report
panel (center, 620x680) with Morning button. Buttons, all
150x72 bottom-anchored: Fight, End day, Net, Farm (row -140),
Cards, Lab (row -230). World labels: node nameplates (Label3D,
no-depth-test).

Findings:

- **Bottom stack overlaps itself.** Status label runs to -200;
  resource bar starts at -218: 18px of status text under the
  bar. Cards/Lab row (-230..-158) sits on top of the resource
  bar (-218..-154) and the status label's lower lines. In
  portrait the resource text and two buttons fight for the
  same band. This needs one bottom dock layout, not four
  independent anchors.
- March popup (-640..-450) floats over the status label and
  the map center with no dim; map taps are guarded by a
  y-threshold (release above viewport-460), which in landscape
  or with the popup open is guesswork. Popup buttons are raw
  `Button.new()`, grey, unlike the ui_kit row below them.
- Resource bar is one long text line (Wood/Fiber/Stone/Nets/
  Cores/Catalysts/Day) at 30px in a full-width panel; the
  label itself is not right-anchored, so landscape stretches
  the panel and strands the text left. Day is duplicated in
  the title label. No icons; late resources (Cores, Catalysts)
  show as zeroes from minute one, teaching nothing.
- Fight and Net never disable. Fight off-node and Net without
  wood/fiber fail into the status message. Battle learned this
  lesson (order truth); the map has not. Net also does not say
  it crafts: same word as the battle throw. Rename to
  "Craft Net" with cost, disable with reason.
- Objective banner has no marker on the objective node and no
  panel behind the text; gold text over bright terrain is a
  contrast risk. `hud_kit` objective tracker plus a world
  marker (fx ring / beam) closes it.
- Night report is the best panel in the game (names, not
  counts) but hand-rolled twice: expedition and homestead each
  build their own copy. One shared report panel, ui_kit modal.
- Title label (Expedition Day Move) and objective both top-left
  fixed; landscape leaves the whole HUD in the left 720px.

Toolbox: `hud_kit` objective/resources/toasts/banner (S-M),
`ui_kit.modal` for march popup and night report, `haptics`
march/claim/raid, `fx` claim and Spire-unlock bursts,
`countdown_ring` for move/day fraction if wanted,
`transition_toolkit` only if map-to-battle hitches on phone
(measure first).

### Battle (`main.gd`, ui_kit buttons, hand panels)

Overlays: title label (30,24), CT timeline label (30,150,
660x60), think/hint label (30,196), unit card panel (356,716,
334x150) with label, log label (30,900, 660x220), gambit
editor panel (30,200, 660x560), victory panel (90,430,
540x320). Buttons 150x72: Gambits and Map (top row y24),
Head/Tail/Net/Auto (y1040), Pause and Keep (y1140). Editor
buttons hand-rolled: Next creature (190x52), per line
condition (380x56) and action (228x56), +Line/-Line/Done
(180x56). World: nameplates with HP/poise/status words,
damage floaters, target ring.

Findings:

- **Title label is under the top buttons.** Title starts at
  (30,24); Gambits button occupies (30,24,150x72) and Map
  (200,24). "Forbidden Bloodlines Nets N Turns N" renders
  behind/through both buttons. The title is also redundant:
  nets are on the Net button, turns belong on the timeline.
  Delete or move it; the top row is navigation.
- **Log label runs under the order row.** Log is y900..1120;
  orders are y1040..1112, Pause/Keep y1140. Seven log lines
  at 24px will slide behind the buttons. Log, card, think
  label and timeline are four separate text systems saying
  overlapping things; ART.md wants one compact monster card
  plus CT portraits plus a think line. The log can shrink to
  last-event toast (`hud_kit` / `ui_kit.toast`).
- Unit card is a text label in a grey-dark panel, right side
  mid-field, covering hexes. It is not the monster card
  (no portrait, parts, signature). Compact card per ART.md,
  bottom-left, is a build-from-scratch layout on ui_kit parts.
- Gambit editor: cycle-by-tap with no list, no locked lines,
  no earn sources, no reorder, raw grey buttons, 8px gaps
  between 56px rows, covers timeline/think/card, battle keeps
  running under it in Auto. It works and Micheal asked to tool
  with the ceiling, but it is the least sexy screen in the
  game. Needs ui_kit rows, a dropdown or picker per line
  (ui_kit has dropdown), drag reorder later, pause-or-dim
  while open, and locked-line goals when progression rations.
- Think label at y196 sits 4px above the editor's top edge and
  under the timeline; long hint sentences have no width cap or
  panel, so they run over the field. It is the most important
  teaching text in the game and the least housed.
- Victory panel overlaps editor and card if both open; no dim;
  Return to Map is the only exit and it is correct, but defeat
  and victory share one panel shape with no capture stamp,
  no loot/capture list. ART.md capture reveal is scratch work.
- Status is spelled as words on nameplates (KEEP/STUNNED/KO,
  poise blocks). Readable, but ART.md and the no-floating-words
  law want body tells: `cc_visuals` stun stars/root vines,
  `beam_stack_pips` for stacks/poise, keep name + HP only.
- Floaters are hand-rolled Label3D tweens; `fx` replaces them
  and adds burst/slash/hitstop. Tones are a hand-rolled pool;
  `audio` replaces it. Both are pure adoption.

Toolbox: `fx`, `audio`, `haptics`, `cc_visuals`,
`beam_stack_pips`, `countdown_ring` (CT-to-act), `hud_kit`
toasts/banner, `ui_kit` modal/dropdown/scroll for the editor.
`hotbar` is a maybe for orders; check against the
round-action-button law first, orders may stay kit chips with
part icons. Do not import `turns`/`stagger`/`stun_gate`/
`synergy`/`status_effects` as rule owners (ADDON_AUDIT).

### Homestead / farm (`homestead.gd`, all hand-rolled)

Overlays: title (30,24), status label (30,120, 660x170),
night report panel (50,300, 620x680) with Morning button.
Buttons, all raw `Button.new()` 150x72, twelve of them:
Sow: wheat (30,24), Map (540,24), Stew/Roast/Skewer/Elixir
(y890), Mill/Bake/Omelet/Eggs (y980), +1 hour/End day/
Workers/Lab (y1070).

Findings:

- **Sow button sits on the title.** Both at (30,24); the title
  text renders behind the button. Same bug as battle, same fix:
  top row is navigation/state, title moves or dies.
- Twelve grey default buttons in three rows cover the bottom
  third of the screen (y890..1142). This is a spreadsheet
  wearing a farm. ART.md is explicit: the farm is a place,
  minimal HUD, chore prompt over the thing you stand near,
  pantry as a basket panel. Until the walkable farm lands,
  group cooking into one Cook panel (`recipe_panel`) and keep
  at most one row of doors.
- Every button always enabled; failures explain themselves in
  the status message, which is good, but disabled-with-reason
  plus cost on the button (recipe_panel does missing-material
  highlighting) is the intuitive bar battle already set.
- Workers button is a toggle that does not say its state:
  same label assigns and recalls. Rename by state
  (Assign workers / Recall workers) or show counts.
- Status label is three lines of counts (seed/wheat/flour/
  bread/eggs/meals, queues, workers) with no icons and no
  pantry view. `farm_status_panel` plus `hud_kit` chips.
- Report panel (y300..980) overlaps the cook row (y890) and
  has no dim; duplicate of the map's report panel.
- Fixed portrait coordinates throughout; landscape strands
  everything left and the farm diorama does not reframe.
- +1 hour is honest (30 game-seconds of a 720 day) but it is a
  dev-feeling time skip in player clothes. When the walkable
  farm lands, time passes by walking; until then label it as
  what it is or fold it into End day choices.

Toolbox: `recipe_panel` for oven/mill (M), `farm_status_panel`
(S-M), `hud_kit` chips, `talk_bubble` over workers, `ui_kit`
adoption for every button/panel (S), `cooking_stations` as
presentation for mill/oven area (M, check scale),
`character_creator` avatar + creator/mirror screens,
`skins` procedural textures for soil/crops/hen coats,
`daynight` presentation-only sun tint (never owns the clock).
Do not import `farming` as rules; seasons stay off.

### Fusion lab (`fusion_lab.gd`, all hand-rolled)

Overlays: title (30,24), Stored roster label (30,90, 300x300),
status/result label (30,830, 660x260). Buttons raw 150x72:
Map (540,24), Parent A / Parent B (320x72, y1040),
Meal/Feed/Fuse/Farm (y1140).

Findings:

- **Status label runs under the parent buttons.** Status is
  y830..1090; parent row is y1040..1112. The result text,
  delta arrows and cannot-fuse errors slide behind Parent
  A/B. The most important text in the lab is the least housed,
  same disease as battle's think label.
- Meal button never names the meal or who it makes lead.
  "Meal" cycles between two favorites invisibly; the status
  text says who leads, but the button should read
  "Meal: Bread (Shell leads)". One-glance rule.
- Parent picker is cycle-only: no list, no card, no bond/tier
  on the button beyond name. ART.md wants parent cards
  flanking the result card, Jade Cocoon staging. Roster label
  top-left is a text list over the 3D stage, no scroll; a big
  roster overflows the 300px box silently.
- Fuse confirm is two-tap with the warning in the status
  label: good rule, weak housing. A ui_kit modal naming
  parents, child, signature and costs is the sexy version.
- No part picker UI: parts are chosen by the core default
  (head/hide dominant, limbs/tail other). The design says four
  chosen parts; the menu to choose them does not exist yet.
  This is the biggest missing menu in the game, and it is
  where fusion look/stats/abilities become player decisions.
  Build on ui_kit rows/tabs; `choice_draft` only if a draft
  moment is designed, fusion is exact-preview, no dice.
- Feed fails silently into a count; bond hearts, favorite meal
  icons and full-bond state belong on parent cards.

Toolbox: `ui_kit` adoption + modal + scroll, `recipe_panel`
shape for fusion costs (catalyst/core missing highlighting),
`fx` merge/forbidden burst, `audio` merge chime/sting,
`haptics` on fuse, `talk_bubble` over parents. Parent/result
cards are scratch layout reusing the roster card.

### Roster / monster cards (`roster.gd`, ui_kit buttons, hand card)

Overlays: card panel (36,560, 648x640) with hand-rolled labels
and stat bar panels, count label (320,500). Buttons: prev/next
(84x110, y300), Map (150x72), Squad/Work toggle (340x64,
y1210).

Findings:

- Toggle at y1210..1274 leaves 6px to the 1280 bottom edge:
  inside the phone gesture zone, no safe-area margin. ui_kit
  has a safe-area rect; nothing in the game uses it.
- Card labels are 620 wide starting at x64: right edge 684,
  exactly the card's right edge, no padding. Long names,
  signature + FORBIDDEN, and trait lines will kiss or cross
  the border. No autowrap on card labels.
- Parts label is four lines in a 60px label box; it renders
  past its rect into the trait line's band. Works by luck of
  spacing, breaks with longer part names or bigger text scale.
- Stat bars are recreated Panels each refresh; ui_kit progress
  factory exists. Bars have no lean arrow, no delta, no icons.
- Missing vs ART.md card anatomy: species is named (good),
  but no tier pips, bond hearts, bloodline diamond, immunity,
  signature effect line, favorite meal, job rank, gambit
  chips, lineage foot, part icons. The card is a stat sheet;
  the spec is papers and portrait. All scratch layout, ui_kit
  parts underneath.
- Prev/next are bare "<" ">" glyphs, no swipe, no grid. ART.md
  wants a roster grid with Marching/Working trays and drag
  assignment. Squad/Work toggle does not name the destination
  state or warn when it would leave nobody marching (the map
  Fight gate catches it later, far from the tap).
- Only exit is Map, only entry is map (see dead ends).

Toolbox: `ui_kit` progress/badge/scroll/grid/tabs, `fx` capture
stamp reveal, `audio` card flip, `roster_glue` as reference for
staleness/stat fold (game owns the roster table), `skins`
textures for card stone. Card frame art itself is scratch.

## Cross-cutting findings

### Overlaps, ranked

1. Title panel actions outside panels, over menu buttons.
2. Battle title under Gambits/Map buttons; homestead title
   under Sow button. Same bug, two scenes: title labels placed
   where navigation lives.
3. Map bottom stack: status, resource bar, Cards/Lab row all
   intersect.
4. Battle log under order row; lab status under parent row;
   roster parts text into trait band. Text boxes sized smaller
   than their text, saved by spacing luck.
5. Every modal floats without dim over live controls; panels
   can stack (editor/victory, report/popup, how/confirm).

### Touch sizes

Good news: almost everything is 72 logical px tall, editor rows
56, smallest target is editor Next creature at 52 and Watch
Endgame at 60. All clear ui_kit's 44px floor with room. Gaps
are 18-28px between columns, 8px between editor rows: editor
rows are the only fat-finger risk. Real risks are placement,
not size: roster toggle in the gesture zone, top-row buttons
at y24 under status-bar/notch territory with no safe-area
inset, and prev/next arrows at the screen edges. Adopt
ui_kit safe-area rect on every scene.

### Portrait / landscape

Viewport is 720x1280, stretch canvas_items, aspect expand,
orientation sensor. Expand means landscape widens the logical
frame; fixed-coordinate UI stays in the left 720px while 3D
fills. Only the expedition bottom dock even tries anchors, and
its x positions are still fixed. Title, battle, farm, lab and
roster are portrait layouts that happen to render in
landscape. Micheal plays portrait; landscape is a supported
accident, not a designed layout. Decide per scene: anchor
docks to corners (map, battle orders), center panels with
anchors (modals, card), and let ui_kit breakpoints/scale rule
(`ui_scale` addon or ui_kit's own) own the factor. Do not
hand-tune two layouts per scene.

### Language consistency

- End day (buttons) vs End Day (objective, how-to). Pick one;
  buttons are sentence case elsewhere, so "End day" wins or
  everything goes Title Case. Currently mixed.
- Net means craft on the map, throw in battle. "Craft Net"
  vs "Net x3" fixes it.
- Cards (map button) vs roster (everywhere else) vs Stored
  (lab label). One word for the creature list: Cards is the
  player word, keep it everywhere.
- Farm (buttons) vs Homestead (farm title) vs Expedition
  (map title) vs Map (buttons). Doors should name the place
  the title confirms: Farm, Lab, Map, Cards as doors; titles
  can keep flavor if they match the door word first.
- Keep/Unkeep, Morning (dismiss), +1 hour, Meal, Workers,
  Squad / Work: toggles and dismissals that do not name their
  resulting state. Rule: a button reads as the thing that
  will happen, with cost or count when it has one.
- Jargon on first contact: CT, poise, gambit, tier, bond,
  catalyst, core. How to Play explains poise and gambits;
  CT is never explained in UI text. Think label and timeline
  should say "turn order" once, plainly.
- Raw ids: audit found `p_kiln`-style leaks earlier; current
  screens name species and states honestly. Keep the rule:
  no raw id, meal id, or dictionary ever reaches a label.

### Consistency of construction

- ui_kit buttons: title, map, battle, roster. Raw grey
  buttons: homestead (12), lab (7), march popup (2), editor
  (up to 15), report Morning buttons (2). A player can see
  exactly which screens got the kit. Finish adoption; it is
  the cheapest sexy available.
- Panel styleboxes are re-invented per scene with near-identical
  indigo/gold values that drift (0.08/0.10/0.20 vs 0.09/0.09/
  0.20 vs 0.10/0.12/0.20, borders 3 vs 4, radii 14/18/22).
  One theme token set in ui_kit, tuned indigo/gold per ART.md,
  ends the drift.
- Fonts: default font everywhere, sizes 24-74 hand-picked per
  label. ART.md wants display serif + clean sans, tabular
  numbers. No font assets in tree; ui_kit type scale first,
  font files are scratch/asset work.
- No app icon in project.godot, no icon files in tree. The
  home-screen icon is a menu too, and it is currently Godot's.

## Toolbox mapping: what should power each surface

Already in: `ui_kit` (+ `fat_slider`, `fat_scrollbar` deps).
Adoption gaps are listed per scene above.

| Surface | Addon(s) | Cost | Notes |
|---|---|---|---|
| Every panel/modal/toast | `ui_kit` modal, dim, toast, tooltip, tabs, scroll, progress, badge | S/screen | Already imported. This is the house system. |
| Title frame | `title_border` | S | Pure draw, scales to aspect, recolor indigo/gold. |
| Map objective/resources | `hud_kit` | S-M | Tracker, chips, banner, toast queue. GameState.objective stays text source. |
| Battle feel | `fx`, `audio`, `haptics` | S/M/S | Replace hand floaters and tone pool; pulse on poise break/capture/KO. |
| Battle status tells | `cc_visuals`, `beam_stack_pips`, `countdown_ring` | S-M | Body tells over word flags; stacks as orbs; CT ring caller-fed. |
| Farm cooking | `recipe_panel` | M | Oven/mill/net recipes, missing-material highlighting. |
| Farm status | `farm_status_panel`, `hud_kit` | S-M | Corner/hub panel, data dict in. |
| Farm avatar + creator | `character_creator`, `skins` | M-L | Avatar build, creator/mirror screens, CC1 code. Supersedes ADDON_AUDIT rejection per ART.md. |
| Lab costs | `recipe_panel` shape | M | Catalyst/core as recipe inputs with missing highlighting. |
| Creature life | `talk_bubble` | S | Runic, no readable words; title arc, workers, parents. |
| Global pause/settings/back | `pause_toolkit`, `ui_scale`, `fat_slider` | M | One back behavior, origin tracking, volume/zoom sliders. |
| Save safety | `atomic_json`, `save_clean` | S/S-M | Crash-safe write, sanitized load; Continue stops trusting file existence. |
| Scene changes | `transition_toolkit` | M | Only if phone hitches measured; caller owns reveal. |
| Roster logic reference | `roster_glue` | ref | Staleness/stat fold shapes; game owns roster. |
| Later systems | `rivals`, `nemesis_toolkit`, `endless_mode`, `shop_assist`, `economy`, `inventory`, `services`, `meta` | M-L | When rival empires, Warlord ceremony, Ascension, shop, currencies arrive. Not menu work today. |
| Dev only, never ship | `game_config`, `save_inspector`, `art_pipeline`, `assets_compliance`, `dev_portal`, `project_doctor`, `perf_recorder`, `economy_matrix` | - | Tuning knobs, save inspection, palette checks, packaging scans. Behind dev gate or out of tree. |

Do not import as rule owners (dual truth with pinned cores):
`turns`, `stagger`, `stun_gate`, `synergy`, `status_effects`,
`combat`, `farming`, `procgen`, `heightmap`, `actor`/`ai`/hero
controllers for creatures, `save` hero shape, whole `ui`,
`hud_toolkit`. Steal ideas only: `turns.preview(n)` for the CT
timeline, `anim` squash timing, `bonds`/`needs` shapes if bond
and hunger deepen.

## Integration order

1. **Modal discipline + panel actions inside panels** (title
   first, then march/report/editor/victory). ui_kit modal+dim.
   Fixes the worst-looking overlaps with zero new imports.
2. **ui_kit adoption sweep**: homestead, lab, editor, popup,
   report buttons; one indigo/gold token set. Cheapest sexy.
3. **Title overlap + top-row rule**: no title label under
   navigation in battle/farm; delete or relocate both titles.
4. **`title_border`** on title. S, visible immediately.
5. **Map bottom dock**: one anchored dock for status, resources,
   doors; Fight/Net disable-with-reason; Craft Net rename;
   objective marker. `hud_kit` here.
6. **`fx` + `haptics`** in battle; delete hand floaters.
7. **`audio`** id table; swap tone pool; UI clicks everywhere.
8. **Global pause/settings/back** (`pause_toolkit`, `ui_scale`,
   safe-area adoption, roster toggle out of gesture zone).
9. **`atomic_json` + `save_clean`** under save/load.
10. **`recipe_panel`** farm cooking + lab costs;
    `farm_status_panel` on farm.
11. **Lab part picker + parent cards** (scratch layout, kit
    parts); Meal button names meal and leader.
12. **Card anatomy pass** (scratch layout): pips, hearts,
    diamond, part icons, gambit chips, lineage foot; roster
    grid + trays after.
13. **`cc_visuals` + `beam_stack_pips` + `countdown_ring`**
    battle tells; nameplates shrink to name + HP.
14. **`talk_bubble`** title/workers/parents; `skins` textures
    on panels, soil, coats.
15. **Walkable farm + creator avatar** (`character_creator`),
    chore prompts replace the twelve-button wall.
16. **Painted icon set + app icon + fonts** (scratch, below).

Each step: suites green, no SCRIPT ERROR, scene boots, render
walk screenshot, then pipe. If an addon needs a rule change to
fit, stop and write the gap down.

## BUILD FROM SCRATCH

No addon fits these; they are ours to make. Marking them so
nobody burns a night looking for a toolbox answer.

- **Painted icon set**: 6 bloodlines, 24 parts, stats,
  statuses, actions, resources/meals, nodes, jobs, UI (ART.md
  list). Procedural shapes/gradients in code first, painted
  sheet later. Never emoji as UI.
- **App icon**: bloodline diamond on indigo, gold ring. No
  icon exists in the project today.
- **Monster card frame art**: indigo stone, gold filigree
  corners, bloodline banner, forbidden crown notch, Apex
  double banner. Layout on ui_kit, art is ours.
- **Compact battle unit card + CT portraits**: card portrait
  reuse in timeline; no addon does creature-paper UI.
- **Gambit editor UX**: line picker, locked lines with earn
  sources, drag reorder, program copy between fusions. ui_kit
  dropdown/scroll underneath, the editor itself is scratch.
- **Fusion part picker**: four slots, parent-sourced choices,
  look/stats/ability preview per choice. The missing menu.
- **Parent/result cards and capture reveal**: Jade Cocoon
  staging, NETTED stamp, card slides to roster.
- **Hex terrain and map painting**: gapless pointy-top hexes,
  plateau tiers, apron, painterly node structures. `heightmap`
  and `procgen` are the wrong shape, confirmed in ADDON_AUDIT.
- **Look genome**: merge-slot appearance inheritance, pattern
  bleed, iris, posture blend (docs/FUSION_LOOK.md). No addon
  knows our bloodlines.
- **Creature part silhouettes and species skins**: 24 parts,
  18 species, trait tells, lathe-profile construction borrowed
  from character_creator technique, bodies are ours.
- **Objective world marker**: ring/beam on the objective node,
  styled to the map. fx can burst it; the marker is scratch.
- **Night report content**: names and consequences text is
  game logic; only the panel housing comes from ui_kit.
- **Fonts**: display serif + clean sans with tabular numbers,
  licensed or open, imported as assets. No addon ships type.
- **Music**: `music_loop` can play it; no tracks exist. Compose
  or commission; audio addon synth covers one-shots only.
- **Walkable farm layout**: 40x30 terraced yard, chore prompt
  placement, hen skins and peck cycles (ART.md). Avatar and
  textures come from addons; the place is ours.

## Render walk: eyes-on checklist

Static geometry found the overlaps; only renders close them.
Walk every menu and button on the phone, portrait and
landscape, screenshot each, in this order:

1. Title fresh (no save) and with save; How to Play open;
   New Game confirm open. Check panel actions inside panels,
   nothing tappable through dim.
2. Map minute one; march popup near and too-far; night report
   after End day. Check bottom dock bands, resource line,
   objective contrast over bright terrain.
3. Battle first player turn; gambit editor open with 6 lines;
   victory and defeat panels. Check title/buttons, log vs
   orders, think label housing, editor row gaps with a thumb.
4. Farm all twelve buttons; report open. Check Sow/title,
   button wall coverage, status readability.
5. Lab with 2 and with 8+ roster; cannot-fuse state; fuse
   confirm armed. Check status vs parent row, roster overflow.
6. Cards first creature, fused forbidden creature, long name.
   Check card padding, parts/trait bands, toggle gesture zone.
7. Landscape pass on all six scenes. Check left-huddle,
   centered modals, dock anchoring, 3D framing.
8. Thumb pass: every button tapped once, every toggle state
   read aloud. If a button does not say what will happen,
   it fails intuitive even if it works.

Sexy closes on Micheal's screenshot verdict, not on this doc.
